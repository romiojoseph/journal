import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../models/letter.dart';
import 'database_providers.dart';

class LetterState {
  final List<Letter> letters;
  final bool isLoading;
  final String? error;

  const LetterState({
    this.letters = const [],
    this.isLoading = false,
    this.error,
  });

  LetterState copyWith({
    List<Letter>? letters,
    bool? isLoading,
    String? error,
  }) {
    return LetterState(
      letters: letters ?? this.letters,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class LetterNotifier extends StateNotifier<LetterState> {
  final Ref _ref;

  LetterNotifier(this._ref) : super(const LetterState()) {
    loadLetters();
  }

  Future<void> loadLetters() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(letterRepositoryProvider);
      final list = await repo.getAllLetters();
      state = state.copyWith(letters: list, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<Letter?> createLetter({required String title, required String body}) async {
    try {
      final repo = _ref.read(letterRepositoryProvider);
      final letter = await repo.createLetter(title: title, body: body);
      await loadLetters();
      return letter;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return null;
    }
  }

  Future<void> updateLetter(String id, {required String title, required String body}) async {
    try {
      final repo = _ref.read(letterRepositoryProvider);
      await repo.updateLetter(id, title: title, body: body);
      await loadLetters();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> deleteLetter(String id) async {
    try {
      final repo = _ref.read(letterRepositoryProvider);
      await repo.deleteLetter(id);
      await loadLetters();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
}

final letterProvider = StateNotifierProvider<LetterNotifier, LetterState>((ref) {
  return LetterNotifier(ref);
});

final letterDetailProvider = FutureProvider.family<Letter?, String>((ref, id) async {
  final repo = ref.watch(letterRepositoryProvider);
  return repo.getLetterById(id);
});
