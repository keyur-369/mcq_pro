import 'package:flutter/material.dart';
import 'package:mcq_test_app/models/study_material.dart';

enum StudyResourceType {
  youtube('YouTube', 'YouTube Links', Icons.smart_display_rounded),
  drive('Google Drive', 'Google Drive Files', Icons.change_history_rounded),
  other('Other Links', 'Other Links', Icons.open_in_new_rounded);

  const StudyResourceType(this.label, this.statLabel, this.icon);

  final String label;
  final String statLabel;
  final IconData icon;

  static StudyResourceType of(StudyMaterial material) {
    if (material.isYouTube) return youtube;
    if (material.isDrive) return drive;
    return other;
  }
}

enum MaterialScope {
  standard('Standard', 'All Standards'),
  subject('Subject', 'All Subjects'),
  institution('Institution', 'All Institutions'),
  division('Division', 'All Divisions'),
  medium('Medium', 'All Mediums'),
  group('Student group', 'All Student Groups'),
  teacher('Teacher', 'All Teachers'),
  year('Academic year', 'All Academic Years');

  const MaterialScope(this.label, this.allLabel);

  final String label;
  final String allLabel;

  String value(StudyMaterial material) => switch (this) {
    standard => material.standard.trim(),
    subject => material.subject.trim(),
    institution => material.institution.trim(),
    division => material.division.trim(),
    medium => material.medium.trim(),
    group => material.studentGroup.trim(),
    teacher =>
      material.teacherId.trim().isEmpty
          ? material.teacherName.trim()
          : material.teacherId,
    year => material.academicYear.trim(),
  };

  String display(String value) => switch (this) {
    standard => 'Standard $value',
    division => 'Division $value',
    group when value.toLowerCase() == 'all' => 'Any student group',
    _ => value,
  };
}

enum MaterialSort {
  newest('Newest First'),
  oldest('Oldest First'),
  titleAscending('Title A–Z'),
  titleDescending('Title Z–A'),
  teacher('Teacher Name');

  const MaterialSort(this.label);

  final String label;

  int compare(StudyMaterial a, StudyMaterial b) {
    int byText(String first, String second) =>
        first.toLowerCase().compareTo(second.toLowerCase());

    final result = switch (this) {
      newest => b.createdAt.compareTo(a.createdAt),
      oldest => a.createdAt.compareTo(b.createdAt),
      titleAscending => byText(a.title, b.title),
      titleDescending => byText(b.title, a.title),
      teacher => byText(a.teacherName, b.teacherName),
    };
    return result == 0 ? a.id.compareTo(b.id) : result;
  }
}

class MaterialFilters {
  const MaterialFilters({this.type, this.scopes = const {}});

  final StudyResourceType? type;
  final Map<MaterialScope, String> scopes;

  int get count => scopes.length + (type == null ? 0 : 1);

  MaterialFilters withScope(MaterialScope scope, String? value) {
    final next = Map<MaterialScope, String>.of(scopes);
    if (value == null) {
      next.remove(scope);
    } else {
      next[scope] = value;
    }
    return MaterialFilters(type: type, scopes: next);
  }

  bool matches(StudyMaterial material, String query) {
    if (type != null && StudyResourceType.of(material) != type) return false;
    if (!scopes.entries.every(
      (entry) => entry.key.value(material).toLowerCase() == entry.value,
    )) {
      return false;
    }
    return query.isEmpty ||
        [
          material.title,
          material.teacherName,
          material.description ?? '',
          material.subject,
        ].any((field) => field.toLowerCase().contains(query));
  }
}

Map<MaterialScope, Map<String, String>> materialScopeOptions(
  List<StudyMaterial> materials,
) {
  return {
    for (final scope in MaterialScope.values)
      scope: {
        if (scope == MaterialScope.standard) ...{
          '11': 'Standard 11',
          '12': 'Standard 12',
        },
        if (scope == MaterialScope.subject)
          for (final subject in [
            'Physics',
            'Chemistry',
            'Biology',
            'Mathematics',
          ])
            subject.toLowerCase(): subject,
        for (final material in materials)
          if (scope.value(material).isNotEmpty)
            scope.value(material).toLowerCase(): scope == MaterialScope.teacher
                ? material.teacherName.trim()
                : scope.display(scope.value(material)),
      },
  };
}
