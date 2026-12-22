import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import '../models/tag.dart';

class QuoteItem {
  final String quote;
  final String author;

  const QuoteItem({
    required this.quote,
    required this.author,
  });

  factory QuoteItem.fromJson(Map<String, dynamic> json) {
    return QuoteItem(
      quote: json['quote'] as String? ?? json['text'] as String? ?? '',
      author: json['author'] as String? ?? 'Unknown',
    );
  }
}

class QuoteService {
  QuoteService._();
  static final QuoteService instance = QuoteService._();

  final Map<String, List<QuoteItem>> _cache = {};

  Future<QuoteItem?> getRandomQuote(String mood) async {
    final normalizedMood = mood.toLowerCase();
    final fileName = switch (normalizedMood) {
      'chill' => 'chill.json',
      'tired' => 'tired.json',
      'stress' || 'stressed' => 'stressed.json',
      _ => 'happy.json',
    };

    if (!_cache.containsKey(fileName)) {
      try {
        final jsonString = await rootBundle.loadString('assets/quotes/$fileName');
        final list = jsonDecode(jsonString) as List<dynamic>;
        _cache[fileName] = list
            .map((item) => QuoteItem.fromJson(item as Map<String, dynamic>))
            .toList();
      } catch (e) {
        return null;
      }
    }

    final quotes = _cache[fileName];
    if (quotes == null || quotes.isEmpty) return null;

    final random = Random();
    return quotes[random.nextInt(quotes.length)];
  }

  /// Resolves the dominant mood category (quote file key) for a set of mood
  /// tags, mirroring the original app: each entry's mood tags are rolled up
  /// to their parent mood category and the most frequent one wins.
  ///
  /// Returns a lowercase key accepted by [getRandomQuote] ('happy', 'chill',
  /// 'tired', 'stressed') or null when no mood tag is present.
  static String? resolveDominantMoodKey(List<Tag> moodTags, {List<MoodCategory> moods = const []}) {
    if (moodTags.isEmpty) return null;

    final counts = <String, int>{};
    for (final tag in moodTags) {
      String? category;
      for (final mood in moods) {
        if (mood.name.toLowerCase() == tag.name.toLowerCase() ||
            mood.childTags.any((c) => c.id == tag.id)) {
          category = mood.name;
          break;
        }
      }
      // Fall back to the raw tag name when the taxonomy lookup fails.
      category ??= tag.name;
      final key = category.toLowerCase();
      counts[key] = (counts[key] ?? 0) + 1;
    }

    String? winner;
    int maxCount = -1;
    counts.forEach((key, count) {
      if (count > maxCount) {
        maxCount = count;
        winner = key;
      }
    });

    if (winner == null) return null;
    return switch (winner) {
      'stress' || 'stressed' => 'stressed',
      _ => winner,
    };
  }
}
