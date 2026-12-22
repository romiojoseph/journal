import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/stats.dart';
import 'database_providers.dart';
import 'journal_provider.dart';
import 'tag_provider.dart';

final statsProvider = FutureProvider<JournalStats>((ref) async {
  // Invalidate when journals change
  ref.watch(journalProvider.select((s) => s.allJournals.length));
  final tagCollection = ref.watch(tagProvider).collection;
  final repo = ref.watch(journalRepositoryProvider);
  return repo.getStats(tagCollection);
});
