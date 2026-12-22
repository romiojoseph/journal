class Tag {
  final String id;
  final String name;
  final String type; // 'mood', 'activity', 'people', 'place'
  final String? description;
  final String? color;
  final String? parentMoodId;

  const Tag({
    required this.id,
    required this.name,
    required this.type,
    this.description,
    this.color,
    this.parentMoodId,
  });

  factory Tag.fromMap(Map<String, dynamic> map) {
    return Tag(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      type: map['type']?.toString() ?? '',
      description: map['description']?.toString(),
      color: map['color']?.toString(),
      parentMoodId: map['parent_mood_id']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'description': description,
      'color': color,
      'parent_mood_id': parentMoodId,
    };
  }

  Tag copyWith({
    String? id,
    String? name,
    String? type,
    String? description,
    String? color,
    String? parentMoodId,
  }) {
    return Tag(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      description: description ?? this.description,
      color: color ?? this.color,
      parentMoodId: parentMoodId ?? this.parentMoodId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Tag &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class MoodCategory {
  final String id;
  final String name;
  final String? description;
  final String? color;
  final List<Tag> childTags;

  const MoodCategory({
    required this.id,
    required this.name,
    this.description,
    this.color,
    this.childTags = const [],
  });

  MoodCategory copyWith({
    String? id,
    String? name,
    String? description,
    String? color,
    List<Tag>? childTags,
  }) {
    return MoodCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      color: color ?? this.color,
      childTags: childTags ?? this.childTags,
    );
  }
}

class TagCollection {
  final List<MoodCategory> moods;
  final List<Tag> activities;
  final List<Tag> people;
  final List<Tag> places;
  final List<Tag> rawTags;

  const TagCollection({
    this.moods = const [],
    this.activities = const [],
    this.people = const [],
    this.places = const [],
    this.rawTags = const [],
  });
}
