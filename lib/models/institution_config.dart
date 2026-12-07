class InstitutionConfig {
  final String id;
  final String name;
  final List<String> standards;
  final List<String> divisions;
  final List<String> mediums;
  final bool isActive;

  const InstitutionConfig({
    this.id = '',
    required this.name,
    this.standards = const ['11', '12'],
    this.divisions = const ['A', 'B', 'C'],
    this.mediums = const ['English', 'Gujarati'],
    this.isActive = true,
  });

  static const List<InstitutionConfig> defaultInstitutions = [
    InstitutionConfig(
      name: 'Sharda Mandir',
      standards: ['11', '12'],
      divisions: ['A', 'B', 'C'],
      mediums: ['English', 'Gujarati'],
    ),
    InstitutionConfig(
      name: 'Tuition ACC',
      standards: ['11', '12'],
      divisions: ['ACC'],
      mediums: ['English', 'Gujarati'],
    ),
  ];

  factory InstitutionConfig.fromMap(Map<String, dynamic> map) {
    List<String> parseList(dynamic val, List<String> fallback) {
      if (val is List) {
        final items = val
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (items.isNotEmpty) return items;
      }
      return fallback;
    }

    return InstitutionConfig(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString().trim() ?? 'Sharda Mandir',
      standards: parseList(map['standards'], const ['11', '12']),
      divisions: parseList(map['divisions'], const ['A', 'B', 'C']),
      mediums: parseList(map['mediums'], const ['English', 'Gujarati']),
      isActive: map['is_active'] is bool ? map['is_active'] as bool : true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name.trim(),
      'standards': standards,
      'divisions': divisions,
      'mediums': mediums,
      'is_active': isActive,
    };
  }
}
