import 'follow_up.dart';
import 'tag.dart';

class Journal {
  final String id;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final bool isBookmarked;
  final String? quotedJournalId;
  final String? quotedFollowUpId;
  final List<Tag> tags;
  final List<FollowUp> followUps;
  final int followUpCount;
  final int quoteCount;
  final Journal? quotedJournal;
  final FollowUp? quotedFollowUp;
  final String? moodSentence;
  final String? moodSentenceId;
  final String followUpsConcat;

  const Journal({
    required this.id,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.isBookmarked = false,
    this.quotedJournalId,
    this.quotedFollowUpId,
    this.tags = const [],
    this.followUps = const [],
    this.followUpCount = 0,
    this.quoteCount = 0,
    this.quotedJournal,
    this.quotedFollowUp,
    this.moodSentence,
    this.moodSentenceId,
    this.followUpsConcat = '',
  });

  factory Journal.fromMap(Map<String, dynamic> map, {
    List<Tag> tags = const [],
    List<FollowUp> followUps = const [],
    int followUpCount = 0,
    int quoteCount = 0,
    Journal? quotedJournal,
    FollowUp? quotedFollowUp,
    String? moodSentence,
  }) {
    return Journal(
      id: map['id']?.toString() ?? '',
      content: map['content']?.toString() ?? '',
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? DateTime.tryParse(map['updatedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      deletedAt: map['deletedAt'] != null
          ? DateTime.tryParse(map['deletedAt'].toString())
          : null,
      isBookmarked: map['isBookmarked'] == 1 || map['isBookmarked'] == true || map['isBookmarked'] == '1',
      quotedJournalId: map['quoted_journal_id']?.toString(),
      quotedFollowUpId: map['quoted_follow_up_id']?.toString(),
      tags: tags,
      followUps: followUps,
      followUpCount: followUpCount != 0
          ? followUpCount
          : ((map['followUpCount'] as num?)?.toInt() ??
              (map['follow_up_count'] as num?)?.toInt() ??
              0),
      quoteCount: quoteCount != 0
          ? quoteCount
          : ((map['quoteCount'] as num?)?.toInt() ??
              (map['quote_count'] as num?)?.toInt() ??
              0),
      quotedJournal: quotedJournal,
      quotedFollowUp: quotedFollowUp,
      moodSentence: moodSentence,
      moodSentenceId: map['mood_sentence_id']?.toString(),
      followUpsConcat: map['followups_concat']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'content': content,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'deletedAt': deletedAt?.toIso8601String(),
      'isBookmarked': isBookmarked ? 1 : 0,
      'quoted_journal_id': quotedJournalId,
      'quoted_follow_up_id': quotedFollowUpId,
      'mood_sentence_id': moodSentenceId,
    };
  }

  Journal copyWith({
    String? id,
    String? content,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool? isBookmarked,
    String? quotedJournalId,
    String? quotedFollowUpId,
    List<Tag>? tags,
    List<FollowUp>? followUps,
    int? followUpCount,
    int? quoteCount,
    Journal? quotedJournal,
    FollowUp? quotedFollowUp,
    String? moodSentence,
    String? moodSentenceId,
    String? followUpsConcat,
  }) {
    return Journal(
      id: id ?? this.id,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      quotedJournalId: quotedJournalId ?? this.quotedJournalId,
      quotedFollowUpId: quotedFollowUpId ?? this.quotedFollowUpId,
      tags: tags ?? this.tags,
      followUps: followUps ?? this.followUps,
      followUpCount: followUpCount ?? this.followUpCount,
      quoteCount: quoteCount ?? this.quoteCount,
      quotedJournal: quotedJournal ?? this.quotedJournal,
      quotedFollowUp: quotedFollowUp ?? this.quotedFollowUp,
      moodSentence: moodSentence ?? this.moodSentence,
      moodSentenceId: moodSentenceId ?? this.moodSentenceId,
      followUpsConcat: followUpsConcat ?? this.followUpsConcat,
    );
  }
}
