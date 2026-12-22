import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../models/follow_up.dart';
import '../models/journal.dart';
import '../models/tag.dart';
import '../utils/app_date_format.dart';

/// File export helpers. Mirrors the original app's download behavior:
///
/// - Journals → Markdown with YAML-style frontmatter of mood categories and
///   connectors, an Obsidian-style quote link, and a follow-ups section.
/// - Letters  → Markdown file named after the letter.
class ExportService {
  ExportService._();
  static final ExportService instance = ExportService._();

  /// Opens a native "Save file" dialog and writes [content] to the chosen
  /// path. Returns the written path, or null when the user cancelled.
  Future<String?> saveTextFile({
    required String defaultFileName,
    required String content,
    String extension = 'md',
  }) async {
    final bytes = Uint8List.fromList(utf8.encode(content));
    final uri = await FilePicker.saveFile(
      fileName: defaultFileName,
      bytes: bytes,
    );
    if (uri == null) return null;
    return uri.scheme == 'file' ? uri.toFilePath() : uri.toString();
  }

  /// Builds the Markdown representation of a journal entry, matching the
  /// original app's per-entry `.md` download.
  ///
  /// Frontmatter mood keys are derived from the live mood taxonomy rather
  /// than hardcoded category names.
  String buildJournalMarkdown({
    required Journal journal,
    List<FollowUp> followUps = const [],
    required List<MoodCategory> moods,
  }) {
    final frontMoodKeys = <String>[for (final m in moods) m.name];
    final Map<String, List<String>> frontmatter = {
      for (final key in frontMoodKeys) key: <String>[],
      'Activities': <String>[],
      'People': <String>[],
      'Places': <String>[],
    };

    for (final tag in journal.tags) {
      if (tag.type == 'mood') {
        MoodCategory? parent;
        for (final m in moods) {
          if (m.name.toLowerCase() == tag.name.toLowerCase() ||
              m.childTags.any((c) => c.id == tag.id)) {
            parent = m;
            break;
          }
        }
        if (parent != null && frontmatter.containsKey(parent.name)) {
          frontmatter[parent.name]!.add(tag.name);
        }
      } else {
        switch (tag.type) {
          case 'activity':
            frontmatter['Activities']!.add(tag.name);
            break;
          case 'people':
            frontmatter['People']!.add(tag.name);
            break;
          case 'place':
            frontmatter['Places']!.add(tag.name);
            break;
        }
      }
    }

    final buffer = StringBuffer('---\n');
    frontmatter.forEach((key, value) {
      if (value.isNotEmpty) buffer.writeln('$key: [${value.join(', ')}]');
    });
    buffer.writeln('---');
    buffer.writeln();

    if (journal.quotedJournal != null) {
      final qj = journal.quotedJournal!;
      final timestamp =
          qj.createdAt.toUtc().toIso8601String().replaceAll(':', '-').substring(0, 19);
      buffer.writeln('> Quoting: [[${timestamp}_${qj.id}]]');
      buffer.writeln();
    }

    buffer.writeln(journal.content);
    buffer.writeln();
    buffer.writeln(
        '**Created:** ${AppDateFormat.timestampWithSeconds(journal.createdAt)}');
    if (journal.updatedAt.isAfter(journal.createdAt)) {
      buffer.writeln(
          '**Modified:** ${AppDateFormat.timestampWithSeconds(journal.updatedAt)}');
    }

    if (followUps.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('## Follow-ups');
      buffer.writeln();
      for (final f in followUps) {
        buffer.writeln(f.content);
        buffer.writeln();
        buffer.writeln('**Written:** ${AppDateFormat.timestampWithSeconds(f.createdAt)}');
        buffer.writeln();
        buffer.writeln('---');
      }
    }

    return buffer.toString();
  }

  /// Default file name for a journal export (matches original scheme).
  String journalFileName(DateTime createdAt) {
    return '${createdAt.toUtc().toIso8601String().replaceAll(':', '-').substring(0, 19)}.md';
  }
}
