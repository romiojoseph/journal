import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../config/app_config.dart';
import '../models/journal.dart';
import 'database_providers.dart';

enum DiaryTab { diary, checkIns, all }

class JournalFilter {
  final DiaryTab tab;
  final String searchTerm;
  final List<String> selectedMoods;
  final List<String> selectedConnectors;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool bookmarkedOnly;
  final bool hasFollowUps;
  final bool hasQuotes;

  const JournalFilter({
    this.tab = DiaryTab.diary,
    this.searchTerm = '',
    this.selectedMoods = const [],
    this.selectedConnectors = const [],
    this.startDate,
    this.endDate,
    this.bookmarkedOnly = false,
    this.hasFollowUps = false,
    this.hasQuotes = false,
  });

  bool get hasAdvancedFilters =>
      selectedMoods.isNotEmpty ||
      selectedConnectors.isNotEmpty ||
      startDate != null ||
      endDate != null ||
      bookmarkedOnly ||
      hasFollowUps ||
      hasQuotes;

  JournalFilter copyWith({
    DiaryTab? tab,
    String? searchTerm,
    List<String>? selectedMoods,
    List<String>? selectedConnectors,
    DateTime? startDate,
    DateTime? endDate,
    bool? bookmarkedOnly,
    bool? hasFollowUps,
    bool? hasQuotes,
    bool clearDates = false,
  }) {
    return JournalFilter(
      tab: tab ?? this.tab,
      searchTerm: searchTerm ?? this.searchTerm,
      selectedMoods: selectedMoods ?? this.selectedMoods,
      selectedConnectors: selectedConnectors ?? this.selectedConnectors,
      startDate: clearDates ? null : (startDate ?? this.startDate),
      endDate: clearDates ? null : (endDate ?? this.endDate),
      bookmarkedOnly: bookmarkedOnly ?? this.bookmarkedOnly,
      hasFollowUps: hasFollowUps ?? this.hasFollowUps,
      hasQuotes: hasQuotes ?? this.hasQuotes,
    );
  }
}

class JournalState {
  final List<Journal> allJournals;
  final List<Journal> filteredJournals;
  final JournalFilter filter;
  final int visibleCount;
  final bool isLoading;
  final String? error;
  final int diaryCount;
  final int checkInsCount;
  final int allCount;

  const JournalState({
    this.allJournals = const [],
    this.filteredJournals = const [],
    this.filter = const JournalFilter(),
    this.visibleCount = AppConfig.diaryPageSize,
    this.isLoading = false,
    this.error,
    this.diaryCount = 0,
    this.checkInsCount = 0,
    this.allCount = 0,
  });

  List<Journal> get displayedJournals =>
      filteredJournals.take(visibleCount).toList();

  bool get hasMore => visibleCount < filteredJournals.length;

  JournalState copyWith({
    List<Journal>? allJournals,
    List<Journal>? filteredJournals,
    JournalFilter? filter,
    int? visibleCount,
    bool? isLoading,
    String? error,
    int? diaryCount,
    int? checkInsCount,
    int? allCount,
  }) {
    return JournalState(
      allJournals: allJournals ?? this.allJournals,
      filteredJournals: filteredJournals ?? this.filteredJournals,
      filter: filter ?? this.filter,
      visibleCount: visibleCount ?? this.visibleCount,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      diaryCount: diaryCount ?? this.diaryCount,
      checkInsCount: checkInsCount ?? this.checkInsCount,
      allCount: allCount ?? this.allCount,
    );
  }
}

class JournalNotifier extends StateNotifier<JournalState> {
  final Ref _ref;

  JournalNotifier(this._ref) : super(const JournalState()) {
    loadJournals();
  }

  Future<void> loadJournals() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(journalRepositoryProvider);
      final list = await repo.getAllJournals(
        bookmarkedOnly: state.filter.bookmarkedOnly,
      );
      final (filtered, diaryCount, checkInsCount, allCount) =
          _applyFilterWithCounts(list, state.filter);

      state = state.copyWith(
        allJournals: list,
        filteredJournals: filtered,
        diaryCount: diaryCount,
        checkInsCount: checkInsCount,
        allCount: allCount,
        isLoading: false,
        visibleCount: AppConfig.diaryPageSize,
      );
    } catch (e, st) {
      debugPrint('Error loading journals: $e\n$st');
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setSearchTerm(String term) {
    setFilter(state.filter.copyWith(searchTerm: term));
  }

  void setFilter(JournalFilter filter) {
    final (filtered, diaryCount, checkInsCount, allCount) =
        _applyFilterWithCounts(state.allJournals, filter);
    state = state.copyWith(
      filter: filter,
      filteredJournals: filtered,
      diaryCount: diaryCount,
      checkInsCount: checkInsCount,
      allCount: allCount,
      visibleCount: AppConfig.diaryPageSize,
    );
  }

  void setTab(DiaryTab tab) {
    setFilter(state.filter.copyWith(tab: tab));
  }

  void clearFilters() {
    final newFilter = JournalFilter(
      tab: state.filter.tab,
      searchTerm: state.filter.searchTerm,
      bookmarkedOnly: state.filter.bookmarkedOnly,
    );
    setFilter(newFilter);
  }

  void clearAllFilters() {
    final wasBookmarked = state.filter.bookmarkedOnly;
    final newFilter = JournalFilter(tab: state.filter.tab);
    setFilter(newFilter);
    if (wasBookmarked) {
      loadJournals();
    }
  }

  void loadMore() {
    if (state.hasMore) {
      state = state.copyWith(
        visibleCount: state.visibleCount + AppConfig.diaryPageSize,
      );
    }
  }

  void updateFollowUpCount(String journalId, int delta) {
    final updatedAll = state.allJournals.map((j) {
      if (j.id == journalId) {
        final newCount = (j.followUpCount + delta).clamp(0, 999999);
        return j.copyWith(followUpCount: newCount);
      }
      return j;
    }).toList();

    final (filtered, diaryCount, checkInsCount, allCount) =
        _applyFilterWithCounts(updatedAll, state.filter);

    state = state.copyWith(
      allJournals: updatedAll,
      filteredJournals: filtered,
      diaryCount: diaryCount,
      checkInsCount: checkInsCount,
      allCount: allCount,
    );
  }

  Future<void> toggleBookmark(String id) async {
    try {
      final repo = _ref.read(journalRepositoryProvider);
      await repo.toggleBookmark(id);

      final updated = state.allJournals.map((j) {
        if (j.id == id) {
          return j.copyWith(isBookmarked: !j.isBookmarked);
        }
        return j;
      }).toList();

      final (filtered, diaryCount, checkInsCount, allCount) =
          _applyFilterWithCounts(updated, state.filter);
      state = state.copyWith(
        allJournals: updated,
        filteredJournals: filtered,
        diaryCount: diaryCount,
        checkInsCount: checkInsCount,
        allCount: allCount,
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> deleteJournal(String id) async {
    try {
      final repo = _ref.read(journalRepositoryProvider);
      await repo.deleteJournal(id);

      final updated = state.allJournals.where((j) => j.id != id).toList();
      final (filtered, diaryCount, checkInsCount, allCount) =
          _applyFilterWithCounts(updated, state.filter);
      state = state.copyWith(
        allJournals: updated,
        filteredJournals: filtered,
        diaryCount: diaryCount,
        checkInsCount: checkInsCount,
        allCount: allCount,
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  (List<Journal>, int, int, int) _applyFilterWithCounts(
    List<Journal> journals,
    JournalFilter filter,
  ) {
    final base = _filterWithoutTab(journals, filter);
    final diaryCount = base.where((j) => j.content.trim().isNotEmpty).length;
    final checkInsCount = base.length - diaryCount;
    final allCount = base.length;

    List<Journal> result;
    switch (filter.tab) {
      case DiaryTab.diary:
        result = base.where((j) => j.content.trim().isNotEmpty).toList();
        break;
      case DiaryTab.checkIns:
        result = base.where((j) => j.content.trim().isEmpty).toList();
        break;
      case DiaryTab.all:
        result = base;
        break;
    }

    return (result, diaryCount, checkInsCount, allCount);
  }

  List<Journal> _filterWithoutTab(
    List<Journal> journals,
    JournalFilter filter,
  ) {
    return journals.where((journal) {
      if (filter.bookmarkedOnly && !journal.isBookmarked) {
        return false;
      }

      final search = filter.searchTerm.trim().toLowerCase();
      if (search.isNotEmpty) {
        final matchesContent = journal.content.toLowerCase().contains(search);
        final matchesFollowUps = journal.followUpsConcat.toLowerCase().contains(
          search,
        );
        if (!matchesContent && !matchesFollowUps) {
          return false;
        }
      }

      if (filter.startDate != null) {
        final start = DateTime(
          filter.startDate!.year,
          filter.startDate!.month,
          filter.startDate!.day,
          0,
          0,
          0,
        );
        if (journal.createdAt.isBefore(start)) return false;
      }

      if (filter.endDate != null) {
        final endExclusive = DateTime(
          filter.endDate!.year,
          filter.endDate!.month,
          filter.endDate!.day,
        ).add(const Duration(days: 1));
        if (!journal.createdAt.isBefore(endExclusive)) return false;
      }

      if (filter.selectedMoods.isNotEmpty) {
        final journalMoods = journal.tags
            .where((t) => t.type == 'mood')
            .map((t) => t.name)
            .toSet();
        if (!filter.selectedMoods.every((m) => journalMoods.contains(m))) {
          return false;
        }
      }

      if (filter.selectedConnectors.isNotEmpty) {
        final journalConnectors = journal.tags
            .where((t) => t.type != 'mood')
            .map((t) => t.name)
            .toSet();
        if (!filter.selectedConnectors.every(
          (c) => journalConnectors.contains(c),
        )) {
          return false;
        }
      }

      if (filter.hasFollowUps) {
        final hasFu = journal.followUpCount > 0 || journal.followUps.isNotEmpty;
        if (!hasFu) return false;
      }

      if (filter.hasQuotes) {
        final hasQuote =
            journal.quoteCount > 0 ||
            journal.quotedJournalId != null ||
            journal.quotedFollowUpId != null ||
            journal.quotedJournal != null ||
            journal.quotedFollowUp != null;
        if (!hasQuote) return false;
      }

      return true;
    }).toList();
  }
}

final journalProvider = StateNotifierProvider<JournalNotifier, JournalState>((
  ref,
) {
  return JournalNotifier(ref);
});

final bookmarkedJournalsProvider = Provider<List<Journal>>((ref) {
  final journalState = ref.watch(journalProvider);
  return journalState.allJournals.where((j) => j.isBookmarked).toList();
});

final journalDetailProvider = FutureProvider.family<Journal?, String>((
  ref,
  id,
) async {
  ref.watch(journalProvider);
  final repo = ref.watch(journalRepositoryProvider);
  return repo.getJournalById(id);
});
