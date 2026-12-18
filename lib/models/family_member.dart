enum MemberCategory {
  family,
  relatives,
  others,
}

class FamilyMember {
  final String id;
  final String fullName;
  final String relationship;
  final MemberCategory category;
  final String familyGroup;
  final DateTime dateOfBirth;
  final String phoneNumber;
  final String instagramHandle;
  final String avatarUrl;
  final int generation; // -1: Grandparents, 0: Parents, 1: Siblings/Children
  final String? spouseId;
  final List<String> parentIds;
  final String googlePhotosAlbumUrl;
  final List<String> photos;

  FamilyMember({
    required this.id,
    required this.fullName,
    required this.relationship,
    this.category = MemberCategory.family,
    this.familyGroup = 'My Family',
    required this.dateOfBirth,
    this.phoneNumber = '',
    this.instagramHandle = '',
    this.avatarUrl = '',
    this.generation = 0,
    this.spouseId,
    this.parentIds = const [],
    this.googlePhotosAlbumUrl = '',
    this.photos = const [],
  });

  FamilyMember copyWith({
    String? fullName,
    String? relationship,
    MemberCategory? category,
    String? familyGroup,
    DateTime? dateOfBirth,
    String? phoneNumber,
    String? instagramHandle,
    String? avatarUrl,
    int? generation,
    String? spouseId,
    bool clearSpouse = false,
    List<String>? parentIds,
    String? googlePhotosAlbumUrl,
    List<String>? photos,
  }) {
    return FamilyMember(
      id: id,
      fullName: fullName ?? this.fullName,
      relationship: relationship ?? this.relationship,
      category: category ?? this.category,
      familyGroup: familyGroup ?? this.familyGroup,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      instagramHandle: instagramHandle ?? this.instagramHandle,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      generation: generation ?? this.generation,
      spouseId: clearSpouse ? null : (spouseId ?? this.spouseId),
      parentIds: parentIds ?? this.parentIds,
      googlePhotosAlbumUrl: googlePhotosAlbumUrl ?? this.googlePhotosAlbumUrl,
      photos: photos ?? this.photos,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'relationship': relationship,
        'category': category.name,
        'familyGroup': familyGroup,
        'dateOfBirth': dateOfBirth.toIso8601String(),
        'phoneNumber': phoneNumber,
        'instagramHandle': instagramHandle,
        'avatarUrl': avatarUrl,
        'generation': generation,
        'spouseId': spouseId,
        'parentIds': parentIds,
        'googlePhotosAlbumUrl': googlePhotosAlbumUrl,
        'photos': photos,
      };

  factory FamilyMember.fromJson(Map<String, dynamic> json) => FamilyMember(
        id: json['id'] as String,
        fullName: json['fullName'] as String,
        relationship: json['relationship'] as String,
        category: MemberCategory.values.firstWhere(
          (value) => value.name == json['category'],
          orElse: () => MemberCategory.family,
        ),
        familyGroup: json['familyGroup'] as String? ?? 'My Family',
        dateOfBirth: DateTime.parse(json['dateOfBirth'] as String),
        phoneNumber: json['phoneNumber'] as String? ?? '',
        instagramHandle: json['instagramHandle'] as String? ?? '',
        avatarUrl: json['avatarUrl'] as String? ?? '',
        generation: json['generation'] as int? ?? 0,
        spouseId: json['spouseId'] as String?,
        parentIds: List<String>.from(json['parentIds'] as List? ?? const []),
        googlePhotosAlbumUrl: json['googlePhotosAlbumUrl'] as String? ?? '',
        photos: List<String>.from(json['photos'] as List? ?? const []),
      );

  int get age {
    final now = DateTime.now();
    int age = now.year - dateOfBirth.year;
    if (now.month < dateOfBirth.month ||
        (now.month == dateOfBirth.month && now.day < dateOfBirth.day)) {
      age--;
    }
    return age;
  }

  int get daysUntilBirthday {
    final now = DateTime.now();
    DateTime nextBday = DateTime(now.year, dateOfBirth.month, dateOfBirth.day);
    if (nextBday.isBefore(DateTime(now.year, now.month, now.day))) {
      nextBday = DateTime(now.year + 1, dateOfBirth.month, dateOfBirth.day);
    }
    return nextBday.difference(DateTime(now.year, now.month, now.day)).inDays;
  }
}
