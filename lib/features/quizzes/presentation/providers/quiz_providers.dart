import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/supabase_quiz_repository.dart';
import '../../domain/entities/live_session.dart';
import '../../domain/entities/quiz.dart';
import '../../domain/repositories/quiz_repository.dart';

/// Where the QR codes point: the web version, so anyone can join from the
/// phone's camera without installing anything.
const quizWebAppUrl = 'https://davmanz99.github.io/vivomanantial/';

/// The drawings anyone can put on a question, kept in `web/quiz/` so every
/// version of the app shows them without carrying them.
const quizDrawings = {
  'angel': 'Ángel',
  'arbol': 'Árbol',
  'arpa': 'Arpa',
  'camellos': 'Camellos',
  'cantaro': 'Cántaro',
  'casa': 'Casa',
  'cofres': 'Cofres',
  'columnas': 'Columnas',
  'corona': 'Corona',
  'cuervo': 'Cuervos',
  'espigas': 'Espigas',
  'hombre': 'Hombre',
  'lampara': 'Lámpara',
  'langosta': 'Langosta',
  'libro': 'Libro',
  'mudo': 'Mudo',
  'mujer': 'Mujer',
  'ovejas': 'Ovejas',
  'pesebre': 'Pesebre',
  'pregunta': 'Pregunta',
  'pueblo': 'Pueblo',
  'rollo': 'Rollo',
  'templo': 'Templo',
  'tunica': 'Túnica',
  'viaje': 'Viaje',
  'zarza': 'Zarza',
};

String quizDrawingUrl(String name) => '${quizWebAppUrl}quiz/$name.webp';

String quizJoinRoute(String code) => '/unirse?codigo=${Uri.encodeQueryComponent(code)}';

String quizJoinUrl(String code) => '$quizWebAppUrl#${quizJoinRoute(code)}';

/// Null when Supabase isn't set up (tests, or a build without its keys).
final quizRepositoryProvider = Provider<QuizRepository?>((ref) {
  if (!ref.watch(supabaseReadyProvider)) return null;
  return SupabaseQuizRepository(Supabase.instance.client);
});

final liveSessionRepositoryProvider = Provider<LiveSessionRepository?>((ref) {
  if (!ref.watch(supabaseReadyProvider)) return null;
  return SupabaseLiveSessionRepository(Supabase.instance.client);
});

QuizRepository _quizzes(Ref ref) {
  final repository = ref.watch(quizRepositoryProvider);
  if (repository == null) throw const QuizFailure('Los quizzes necesitan conexión.');
  return repository;
}

LiveSessionRepository _live(Ref ref) {
  final repository = ref.watch(liveSessionRepositoryProvider);
  if (repository == null) throw const QuizFailure('Los quizzes necesitan conexión.');
  return repository;
}

/// Reloaded whenever someone else signs in on this device.
final myQuizzesProvider = FutureProvider.autoDispose<List<Quiz>>((ref) {
  ref.watch(authUserProvider.select((user) => user?.id));
  return _quizzes(ref).myQuizzes();
});

final allQuizzesProvider = FutureProvider.autoDispose<List<Quiz>>((ref) {
  ref.watch(authUserProvider.select((user) => user?.id));
  return _quizzes(ref).allQuizzes();
});

final isQuizAdminProvider = FutureProvider.autoDispose<bool>((ref) async {
  final userId = ref.watch(authUserProvider.select((user) => user?.id));
  final repository = ref.watch(quizRepositoryProvider);
  if (userId == null || repository == null) return false;
  try {
    return await repository.isAdmin();
  } on QuizFailure {
    return false;
  }
});

final quizProvider = FutureProvider.autoDispose.family<Quiz, String>((ref, id) {
  return _quizzes(ref).load(id);
});

final liveSessionProvider =
    StreamProvider.autoDispose.family<LiveSession?, String>((ref, sessionId) {
  return _live(ref).watch(sessionId);
});

final livePlayersProvider =
    StreamProvider.autoDispose.family<List<LivePlayer>, String>((ref, sessionId) {
  return _live(ref).watchPlayers(sessionId);
});
