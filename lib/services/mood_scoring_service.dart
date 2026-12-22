import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import '../models/tag.dart';

class MoodSentenceItem {
  final String id;
  final String text;
  final Map<String, double> weights;

  const MoodSentenceItem({
    required this.id,
    required this.text,
    required this.weights,
  });

  factory MoodSentenceItem.fromJson(Map<String, dynamic> json) {
    final weightsMap = (json['weights'] as Map<String, dynamic>? ?? {})
        .map((k, v) => MapEntry(k, (v as num).toDouble()));
    return MoodSentenceItem(
      id: json['id'] as String,
      text: json['text'] as String,
      weights: weightsMap,
    );
  }
}

class MoodScoringService {
  MoodScoringService._();
  static final MoodScoringService instance = MoodScoringService._();

  List<MoodSentenceItem>? _cachedSentences;

  Future<List<MoodSentenceItem>> _loadSentences() async {
    if (_cachedSentences != null) return _cachedSentences!;
    try {
      final jsonString = await rootBundle.loadString('assets/data/sentence.json');
      final data = jsonDecode(jsonString) as Map<String, dynamic>;
      final list = (data['sentences'] as List<dynamic>? ?? [])
          .map((item) => MoodSentenceItem.fromJson(item as Map<String, dynamic>))
          .toList();
      _cachedSentences = list;
      return list;
    } catch (e) {
      return [];
    }
  }

  double _calculateDistance(Map<String, double> v1, Map<String, double> v2) {
    const keys = ['chill', 'happy', 'stress', 'tired'];
    double sum = 0;
    for (final key in keys) {
      final diff = (v1[key] ?? 0.0) - (v2[key] ?? 0.0);
      sum += diff * diff;
    }
    return sqrt(sum);
  }

  /// Finds the closest mood sentence for a given list of tags
  Future<String?> getClosestMoodSentence({
    required List<Tag> tags,
    required List<Tag> allTags,
    String journalId = '',
  }) async {
    final sentences = await _loadSentences();
    if (sentences.isEmpty) return null;

    final moodTags = tags.where((t) => t.type == 'mood').toList();
    if (moodTags.isEmpty) return null;

    final parentMoods = allTags.where((t) => t.type == 'mood' && t.parentMoodId == null).toList();
    final parentIdMap = {for (final p in parentMoods) p.id: p.name.toLowerCase()};
    final parentNameMap = {for (final p in parentMoods) p.name.toLowerCase(): p.name.toLowerCase()};

    final counts = {'chill': 0.0, 'happy': 0.0, 'stress': 0.0, 'tired': 0.0};
    double total = 0;

    for (final tag in moodTags) {
      String? category;
      final tagNameLower = tag.name.toLowerCase();
      if (parentNameMap.containsKey(tagNameLower)) {
        category = tagNameLower;
      } else if (tag.parentMoodId != null && parentIdMap.containsKey(tag.parentMoodId)) {
        category = parentIdMap[tag.parentMoodId];
      } else {
        // Look up parent from allTags
        final matchingParent = allTags.firstWhere(
          (t) => t.id == tag.parentMoodId,
          orElse: () => tag,
        );
        if (matchingParent.parentMoodId == null && matchingParent.type == 'mood') {
          category = matchingParent.name.toLowerCase();
        }
      }

      if (category != null && counts.containsKey(category)) {
        counts[category] = (counts[category] ?? 0) + 1;
        total++;
      }
    }

    if (total == 0) return null;

    final userVector = {
      'chill': (counts['chill'] ?? 0) / total,
      'happy': (counts['happy'] ?? 0) / total,
      'stress': (counts['stress'] ?? 0) / total,
      'tired': (counts['tired'] ?? 0) / total,
    };

    List<MoodSentenceItem> matches = [];
    double minDistance = double.infinity;

    for (final sentence in sentences) {
      final distance = _calculateDistance(userVector, sentence.weights);
      if ((distance - minDistance).abs() < 0.05) {
        matches.add(sentence);
      } else if (distance < minDistance) {
        minDistance = distance;
        matches = [sentence];
      }
    }

    if (matches.isEmpty) return null;

    // Stable selection based on journalId
    int hash = 0;
    final str = journalId.isNotEmpty ? journalId : 'default';
    for (int i = 0; i < str.length; i++) {
      hash = ((hash << 5) - hash) + str.codeUnitAt(i);
      hash &= 0xFFFFFFFF;
    }

    final index = hash.abs() % matches.length;
    return matches[index].text;
  }
}
