import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/live_session.dart';
import '../../domain/entities/quiz.dart';
import '../../domain/repositories/quiz_repository.dart';

/// Turns whatever Supabase throws into a [QuizFailure].
///
/// The database functions raise their own errors in Spanish, written for the
/// player ("Se acabó el tiempo"), so those pass through as they are; anything
/// else gets a generic line and goes to the log.
Future<T> _guard<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on PostgrestException catch (error) {
    if (error.code == 'P0001') throw QuizFailure(error.message);
    debugPrint('Error de Supabase en quizzes: ${error.code} ${error.message}');
    throw const QuizFailure('No se pudo completar. Revisa tu conexión e inténtalo de nuevo.');
  } on AuthException {
    throw const QuizFailure('Tu sesión expiró. Vuelve a entrar con tu cuenta.');
  } on QuizFailure {
    rethrow;
  } catch (error) {
    debugPrint('Error en quizzes: $error');
    throw const QuizFailure('No se pudo completar. Revisa tu conexión e inténtalo de nuevo.');
  }
}

/// The `quizzes`, `quiz_questions` and `profiles` tables (see
/// `supabase/migrations/20261208000000_quizzes.sql`). Row-level security
/// there decides who sees what; the filters here only say what is wanted.
class SupabaseQuizRepository implements QuizRepository {
  SupabaseQuizRepository(this._client);

  final SupabaseClient _client;

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const QuizFailure('Entra con tu cuenta para usar los quizzes.');
    return id;
  }

  // Only the positions, to count the questions without loading them.
  static const _listColumns = '*, quiz_questions(position)';

  @override
  Future<List<Quiz>> myQuizzes() => _guard(() async {
        final rows = await _client
            .from('quizzes')
            .select(_listColumns)
            .eq('owner_id', _userId)
            .order('updated_at', ascending: false);
        return rows.map(Quiz.fromRow).toList();
      });

  @override
  Future<List<Quiz>> allQuizzes() => _guard(() async {
        final rows = await _client
            .from('quizzes')
            .select(_listColumns)
            .order('updated_at', ascending: false);
        return rows.map(Quiz.fromRow).toList();
      });

  @override
  Future<Quiz> load(String id) => _guard(() async {
        final row =
            await _client.from('quizzes').select('*, quiz_questions(*)').eq('id', id).single();
        return Quiz.fromRow(row);
      });

  @override
  Future<String> save(Quiz quiz) => _guard(() async {
        final fields = {
          'title': quiz.title.trim(),
          'description': quiz.description.trim(),
          'church': quiz.church.trim(),
          'seconds_per_question': quiz.secondsPerQuestion,
          'status': quiz.status.id,
        };
        final String id;
        if (quiz.id == null) {
          final row = await _client
              .from('quizzes')
              .insert({...fields, 'owner_id': _userId})
              .select('id')
              .single();
          id = row['id'] as String;
        } else {
          id = quiz.id!;
          await _client.from('quizzes').update(fields).eq('id', id);
        }
        await _client.rpc('save_quiz_questions', params: {
          'p_quiz_id': id,
          'p_questions': [for (final item in quiz.questions) item.toJson()],
        });
        return id;
      });

  @override
  Future<void> delete(String id) => _guard(() async {
        await _client.from('quizzes').delete().eq('id', id);
      });

  @override
  Future<void> setHidden(String id, bool hidden) => _guard(() async {
        await _client.from('quizzes').update({'hidden': hidden}).eq('id', id);
      });

  @override
  Future<bool> isAdmin() => _guard(() async {
        if (_client.auth.currentUser == null) return false;
        return await _client.rpc('is_admin') as bool? ?? false;
      });

  @override
  Future<String?> myChurch() => _guard(() async {
        final row =
            await _client.from('profiles').select('church').eq('user_id', _userId).maybeSingle();
        return row?['church'] as String?;
      });

  @override
  Future<void> saveChurch(String church) => _guard(() async {
        final userId = _userId;
        final values = {
          'church': church.trim(),
          'updated_at': DateTime.now().toUtc().toIso8601String()
        };
        // Update first, insert only when there is no profile yet: an upsert
        // would try to rewrite `user_id`, which the app isn't allowed to.
        final updated =
            await _client.from('profiles').update(values).eq('user_id', userId).select('user_id');
        if (updated.isEmpty) {
          await _client.from('profiles').insert({...values, 'user_id': userId});
        }
      });
}

/// The live games, moved along through the database functions so the
/// answers and the points never depend on what a phone says.
class SupabaseLiveSessionRepository implements LiveSessionRepository {
  SupabaseLiveSessionRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<LiveSession> start(String quizId) => _guard(() async {
        final row = await _client.rpc('start_quiz_session', params: {'p_quiz_id': quizId});
        return LiveSession.fromRow(Map<String, dynamic>.from(row as Map));
      });

  @override
  Future<String> join(String code, String nickname) => _guard(() async {
        final id = await _client.rpc('join_quiz_session', params: {
          'p_code': code.trim().toUpperCase(),
          'p_nickname': nickname.trim(),
        });
        return id as String;
      });

  @override
  Stream<LiveSession?> watch(String sessionId) => _client
      .from('quiz_sessions')
      .stream(primaryKey: ['id'])
      .eq('id', sessionId)
      .map((rows) => rows.isEmpty ? null : LiveSession.fromRow(rows.first));

  @override
  Stream<List<LivePlayer>> watchPlayers(String sessionId) => _client
      .from('session_players')
      .stream(primaryKey: ['session_id', 'user_id'])
      .eq('session_id', sessionId)
      .order('joined_at', ascending: true)
      .map((rows) => rows.map(LivePlayer.fromRow).toList());

  @override
  Future<LiveQuestion?> currentQuestion(String sessionId) => _guard(() async {
        final json = await _client.rpc('quiz_session_question', params: {'p_session': sessionId});
        if (json == null) return null;
        return LiveQuestion.fromJson(Map<String, dynamic>.from(json as Map));
      });

  @override
  Future<void> answer(String sessionId, int index, int choice) => _guard(() async {
        await _client.rpc('answer_quiz_question', params: {
          'p_session': sessionId,
          'p_index': index,
          'p_choice': choice,
        });
      });

  @override
  Future<int> answerCount(String sessionId, int index) => _guard(() async {
        final rows = await _client
            .from('session_answers')
            .select('user_id')
            .eq('session_id', sessionId)
            .eq('question_index', index);
        return rows.length;
      });

  @override
  Future<LiveSession> advance(String sessionId) => _guard(() async {
        final row = await _client.rpc('advance_quiz_session', params: {'p_session': sessionId});
        return LiveSession.fromRow(Map<String, dynamic>.from(row as Map));
      });

  @override
  Future<LiveSession> askPlayer(String sessionId, String userId) => _guard(() async {
        final row = await _client.rpc('ask_quiz_player', params: {
          'p_session': sessionId,
          'p_player': userId,
        });
        return LiveSession.fromRow(Map<String, dynamic>.from(row as Map));
      });

  @override
  Future<void> finish(String sessionId) => _guard(() async {
        await _client.rpc('finish_quiz_session', params: {'p_session': sessionId});
      });
}
