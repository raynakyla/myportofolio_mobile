import 'package:json_annotation/json_annotation.dart';
import 'package:myportofolio_mobile/models/experience_data.dart';

part 'experience.g.dart';

/// The Django Experience response and its writable fields.
@JsonSerializable(
  fieldRename: FieldRename.snake,
  checked: true,
  dateTimeUtc: true,
)
class Experience {
  const Experience({
    this.id,
    required this.title,
    required this.description,
    this.category = ExperienceCategory.career,
    this.thumbnail,
    this.startedAt,
    this.endedAt,
    this.starCount = 0,
    this.isStarred = false,
  });

  @JsonKey(includeToJson: false)
  final String? id;

  Experience.fromDraft(ExperienceDraft draft)
    : this(
        title: draft.title,
        description: draft.description,
        category: draft.category,
        thumbnail: draft.thumbnail,
        startedAt: draft.startedAt,
        endedAt: draft.endedAt,
      );

  final String title;
  final String description;

  @JsonKey(disallowNullValue: true)
  final ExperienceCategory category;

  final String? thumbnail;
  final DateTime? startedAt;
  final DateTime? endedAt;

  @JsonKey(includeToJson: false)
  final int starCount;

  @JsonKey(includeToJson: false)
  final bool isStarred;

  bool get isOngoing => endedAt == null;

  factory Experience.fromJson(Map<String, dynamic> json) =>
      _$ExperienceFromJson(json);

  Map<String, dynamic> toJson() => _$ExperienceToJson(this);
}
