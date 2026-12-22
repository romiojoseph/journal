import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../models/tag.dart';
import 'database_providers.dart';

class TagState {
  final TagCollection collection;
  final bool isLoading;
  final String? error;

  const TagState({
    this.collection = const TagCollection(),
    this.isLoading = false,
    this.error,
  });

  TagState copyWith({
    TagCollection? collection,
    bool? isLoading,
    String? error,
  }) {
    return TagState(
      collection: collection ?? this.collection,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class TagNotifier extends StateNotifier<TagState> {
  final Ref _ref;

  TagNotifier(this._ref) : super(const TagState()) {
    loadTags();
  }

  Future<void> loadTags() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(tagRepositoryProvider);
      final collection = await repo.getTagCollection();
      state = state.copyWith(collection: collection, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<Tag?> createTag({
    required String name,
    required String type,
    String? description,
    String? color,
    String? parentMoodId,
  }) async {
    try {
      final repo = _ref.read(tagRepositoryProvider);
      final tag = await repo.createTag(
        name: name,
        type: type,
        description: description,
        color: color,
        parentMoodId: parentMoodId,
      );
      await loadTags();
      return tag;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return null;
    }
  }

  Future<bool> updateTag(Tag tag) async {
    try {
      final repo = _ref.read(tagRepositoryProvider);
      await repo.updateTag(tag);
      await loadTags();
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<void> moveEmotionTag(String emotionTagId, String targetParentMoodId) async {
    try {
      final repo = _ref.read(tagRepositoryProvider);
      await repo.moveEmotionTag(emotionTagId, targetParentMoodId);
      await loadTags();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> mergeEmotionTags(String sourceTagId, String targetTagId) async {
    try {
      final repo = _ref.read(tagRepositoryProvider);
      await repo.mergeEmotionTags(sourceTagId, targetTagId);
      await loadTags();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> deleteTag(String id) async {
    try {
      final repo = _ref.read(tagRepositoryProvider);
      await repo.deleteTag(id);
      await loadTags();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
}

final tagProvider = StateNotifierProvider<TagNotifier, TagState>((ref) {
  return TagNotifier(ref);
});
