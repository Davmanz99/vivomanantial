import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/expositor_local_data_source.dart';
import '../../data/repositories/expositor_repository_impl.dart';
import '../../domain/entities/expositor_class.dart';
import '../../domain/repositories/expositor_repository.dart';

final expositorRepositoryProvider = Provider<ExpositorRepository>((ref) {
  return ExpositorRepositoryImpl(ExpositorLocalDataSource());
});

final expositorListProvider = FutureProvider<List<ExpositorClass>>((ref) {
  return ref.watch(expositorRepositoryProvider).getAll();
});

/// Resolves a class from its stable id, so a route, a saved item or a link
/// can reach one without the sender having to hand over the whole object.
/// Returns `null` when nothing matches — a saved class that a later
/// curriculum dropped should show "no longer available", not crash.
final expositorByIdProvider = FutureProvider.family<ExpositorClass?, String>((ref, id) async {
  final classes = await ref.watch(expositorListProvider.future);
  for (final expositorClass in classes) {
    if (expositorClass.id == id) return expositorClass;
  }
  return null;
});
