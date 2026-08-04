import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/hymn_local_data_source.dart';
import '../../data/repositories/hymn_repository_impl.dart';
import '../../domain/entities/hymn.dart';
import '../../domain/repositories/hymn_repository.dart';

final hymnRepositoryProvider = Provider<HymnRepository>((ref) {
  return HymnRepositoryImpl(HymnLocalDataSource());
});

final hymnListProvider = FutureProvider<List<Hymn>>((ref) {
  return ref.watch(hymnRepositoryProvider).getAll();
});
