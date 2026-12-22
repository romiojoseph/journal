import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/follow_up.dart';
import 'database_providers.dart';

final followUpsForJournalProvider = FutureProvider.family<List<FollowUp>, String>((ref, journalId) async {
  final repo = ref.watch(followUpRepositoryProvider);
  return repo.getFollowUpsForJournal(journalId);
});
