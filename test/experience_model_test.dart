import 'package:flutter_test/flutter_test.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/models/experience_data.dart';

void main() {
  const requiredFields = {
    'title': 'Campus Design Studio',
    'description': 'Built a design system for student events.',
  };
  const response = {
    ...requiredFields,
    'id': 'aaad6faa-09d7-456b-a0ce-117788d2c44b',
    'category': 'personal-project',
    'thumbnail': 'https://example.com/studio.png',
    'started_at': '2025-01-01T09:00:00Z',
    'ended_at': '2025-06-01T12:30:00Z',
    'star_count': 3,
    'is_starred': true,
  };

  test('reads the complete Django Experience response', () {
    final experience = Experience.fromJson(response);

    expect(experience.id, response['id']);
    expect(experience.title, response['title']);
    expect(experience.description, response['description']);
    expect(experience.category, ExperienceCategory.personalProject);
    expect(experience.thumbnail, response['thumbnail']);
    expect(experience.startedAt, DateTime.utc(2025, 1, 1, 9));
    expect(experience.endedAt, DateTime.utc(2025, 6, 1, 12, 30));
    expect(experience.starCount, 3);
    expect(experience.isStarred, isTrue);
    expect(experience.isOngoing, isFalse);
  });

  test('writes exactly the snake-case writable fields', () {
    expect(Experience.fromJson(response).toJson(), {
      ...requiredFields,
      'category': 'personal-project',
      'thumbnail': response['thumbnail'],
      'started_at': '2025-01-01T09:00:00.000Z',
      'ended_at': '2025-06-01T12:30:00.000Z',
    });
  });

  test('preserves explicit null dates, ID, and thumbnail', () {
    final experience = Experience.fromJson({
      ...response,
      'id': null,
      'thumbnail': null,
      'started_at': null,
      'ended_at': null,
    });

    expect(experience.id, isNull);
    expect(experience.thumbnail, isNull);
    expect(experience.startedAt, isNull);
    expect(experience.endedAt, isNull);
    expect(experience.isOngoing, isTrue);
    expect(experience.toJson(), {
      ...requiredFields,
      'category': 'personal-project',
      'thumbnail': null,
      'started_at': null,
      'ended_at': null,
    });
  });

  test('defaults omitted category and star metadata', () {
    final experience = Experience.fromJson(requiredFields);

    expect(experience.id, isNull);
    expect(experience.category, ExperienceCategory.career);
    expect(experience.thumbnail, isNull);
    expect(experience.startedAt, isNull);
    expect(experience.endedAt, isNull);
    expect(experience.isOngoing, isTrue);
    expect(experience.starCount, 0);
    expect(experience.isStarred, isFalse);
  });

  const categoryValues = {
    ExperienceCategory.career: 'career',
    ExperienceCategory.organizations: 'organizations',
    ExperienceCategory.community: 'community',
    ExperienceCategory.competition: 'competition',
    ExperienceCategory.personalProject: 'personal-project',
    ExperienceCategory.certification: 'certification',
  };
  for (final entry in categoryValues.entries) {
    test('round-trips category ${entry.value}', () {
      final experience = Experience.fromJson({
        ...requiredFields,
        'category': entry.value,
      });

      expect(experience.category, entry.key);
      expect(experience.toJson()['category'], entry.value);
    });
  }

  test('normalizes offset input and local DateTime values to UTC', () {
    final decoded = Experience.fromJson({
      ...requiredFields,
      'started_at': '2025-01-01T16:00:00+07:00',
      'ended_at': '2025-01-02T06:00:00-03:00',
    });

    expect(decoded.startedAt, DateTime.utc(2025, 1, 1, 9));
    expect(decoded.endedAt, DateTime.utc(2025, 1, 2, 9));
    expect(decoded.startedAt!.isUtc, isTrue);
    expect(decoded.endedAt!.isUtc, isTrue);

    final localDate = DateTime(2025, 1, 1, 16);
    final created = Experience(
      title: 'Campus Design Studio',
      description: 'Built a design system.',
      startedAt: localDate,
    );

    expect(created.toJson()['started_at'], localDate.toUtc().toIso8601String());
    expect(created.isOngoing, isTrue);
  });

  test('rejects missing, null, and mistyped required fields', () {
    for (final field in requiredFields.keys) {
      final missing = Map<String, dynamic>.of(requiredFields)..remove(field);
      for (final input in [
        missing,
        {...requiredFields, field: null},
        {...requiredFields, field: 42},
      ]) {
        expect(
          () => Experience.fromJson(input),
          throwsA(isA<CheckedFromJsonException>()),
          reason: field,
        );
      }
    }
  });

  test('rejects invalid category, ID type, and timestamp', () {
    for (final invalid in [
      {'category': 'personalProject'},
      {'category': null},
      {'id': 123},
      {'started_at': 'not-a-timestamp'},
    ]) {
      expect(
        () => Experience.fromJson({...response, ...invalid}),
        throwsA(isA<CheckedFromJsonException>()),
        reason: invalid.keys.single,
      );
    }
  });
}
