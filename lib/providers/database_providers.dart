import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/database_service.dart';
import '../database/encryption_service.dart';
import '../repositories/follow_up_repository.dart';
import '../repositories/journal_repository.dart';
import '../repositories/letter_repository.dart';
import '../repositories/settings_repository.dart';
import '../repositories/tag_repository.dart';
import '../services/mood_scoring_service.dart';
import '../services/quote_service.dart';

final databaseServiceProvider = Provider<DatabaseService>((ref) {
  return DatabaseService.instance;
});

final encryptionServiceProvider = Provider<EncryptionService>((ref) {
  return EncryptionService.instance;
});

final moodScoringServiceProvider = Provider<MoodScoringService>((ref) {
  return MoodScoringService.instance;
});

final quoteServiceProvider = Provider<QuoteService>((ref) {
  return QuoteService.instance;
});

final tagRepositoryProvider = Provider<TagRepository>((ref) {
  return TagRepository(ref.watch(databaseServiceProvider));
});

final followUpRepositoryProvider = Provider<FollowUpRepository>((ref) {
  return FollowUpRepository(
    dbService: ref.watch(databaseServiceProvider),
    cryptoService: ref.watch(encryptionServiceProvider),
  );
});

final letterRepositoryProvider = Provider<LetterRepository>((ref) {
  return LetterRepository(
    dbService: ref.watch(databaseServiceProvider),
    cryptoService: ref.watch(encryptionServiceProvider),
  );
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(
    dbService: ref.watch(databaseServiceProvider),
    cryptoService: ref.watch(encryptionServiceProvider),
  );
});

final journalRepositoryProvider = Provider<JournalRepository>((ref) {
  return JournalRepository(
    dbService: ref.watch(databaseServiceProvider),
    cryptoService: ref.watch(encryptionServiceProvider),
    moodScoringService: ref.watch(moodScoringServiceProvider),
  );
});
