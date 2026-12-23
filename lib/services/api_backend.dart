import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/event_item.dart';
import '../models/family_member.dart';
import '../models/photo_item.dart';
import '../models/user_profile.dart';

/// REST API client that connects the Flutter app to the Django + PostgreSQL backend.
class ApiBackend {
  ApiBackend._();

  static final ApiBackend instance = ApiBackend._();
  static const String _profileIdKey = 'family_crew_profile_id';
  static const String _localProfileKey = 'family_crew_local_profile';
  static const String _cachedMembersKey = 'family_crew_cached_members';
  static const String _cachedEventsKey = 'family_crew_cached_events';

  String _baseUrl = '';
  String? _profileId;
  bool _isAvailable = false;

  bool get isAvailable => _isAvailable;
  String get baseUrl => _baseUrl;

  Future<void> initialize() async {
    const configuredUrl = String.fromEnvironment('API_BASE_URL');
    final trimmed = configuredUrl.trim().replaceAll(RegExp(r'/+$'), '');

    final prefs = await SharedPreferences.getInstance();
    _profileId = prefs.getString(_profileIdKey);

    if (trimmed.isNotEmpty) {
      _baseUrl = trimmed;
      _isAvailable = true;
      return;
    }

    // Auto-detect a locally running Django server when API_BASE_URL wasn't passed.
    final candidates = (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
        ? const ['http://10.0.2.2:8000', 'http://127.0.0.1:8000']
        : const ['http://127.0.0.1:8000'];

    for (final candidate in candidates) {
      if (await _checkHealth(candidate)) {
        _baseUrl = candidate;
        _isAvailable = true;
        debugPrint('Connected to PostgreSQL API at $_baseUrl');
        return;
      }
    }

    debugPrint(
      'PostgreSQL API is not reachable. Running in local device mode. '
      'Start backend with "python manage.py runserver 0.0.0.0:8000" or pass '
      '--dart-define=API_BASE_URL=http://<YOUR_PC_IP>:8000.',
    );
  }

  Future<bool> _checkHealth(String url) async {
    try {
      final response = await http
          .get(Uri.parse('$url/api/health/'))
          .timeout(const Duration(seconds: 2));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<void> saveLocalProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localProfileKey, jsonEncode(profile.toJson()));
  }

  Future<UserProfile?> loadLocalProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localProfileKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearSession() async {
    _profileId = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_profileIdKey);
    await prefs.remove(_localProfileKey);
    await prefs.remove(_cachedMembersKey);
    await prefs.remove(_cachedEventsKey);
  }

  Future<void> saveCachedMembers(List<FamilyMember> members) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _cachedMembersKey,
      jsonEncode(members.map((m) => m.toJson()).toList()),
    );
  }

  Future<List<FamilyMember>> loadCachedMembers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cachedMembersKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final rows = jsonDecode(raw) as List<dynamic>;
      return rows
          .map((row) => FamilyMember.fromJson(row as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCachedEvents(List<EventItem> events) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _cachedEventsKey,
      jsonEncode(events.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<EventItem>> loadCachedEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cachedEventsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final rows = jsonDecode(raw) as List<dynamic>;
      return rows
          .map((row) => EventItem.fromJson(row as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<UserProfile?> loadUserProfile() async {
    if (!_isAvailable) {
      return loadLocalProfile();
    }
    if (_profileId == null || _profileId!.isEmpty) {
      return null;
    }

    final response = await http
        .get(_uri('/api/profiles/$_profileId/'))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 404) {
      await clearSession();
      return null;
    }
    _ensureOk(response);

    final row = jsonDecode(response.body) as Map<String, dynamic>;
    final profile = _profileFromRow(row);
    await saveLocalProfile(profile);
    return profile;
  }

  Future<UserProfile> saveUserProfile({
    required String fullName,
    required DateTime dateOfBirth,
    String familyCode = '',
  }) async {
    final payload = <String, dynamic>{
      if (_profileId != null && _profileId!.isNotEmpty) 'id': _profileId,
      'full_name': fullName,
      'date_of_birth': _dateOnly(dateOfBirth),
      if (familyCode.trim().isNotEmpty)
        'family_code': familyCode.trim().toUpperCase(),
    };

    final response = await http
        .post(
          _uri('/api/profiles/'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 15));
    _ensureOk(response);

    final row = jsonDecode(response.body) as Map<String, dynamic>;
    final profile = _profileFromRow(row);
    _profileId = profile.id;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileIdKey, profile.id);
    await saveLocalProfile(profile);
    return profile;
  }

  Future<List<FamilyMember>> loadMembers() async {
    final ownerId = _profileId;
    if (!_isAvailable || ownerId == null || ownerId.isEmpty) {
      return loadCachedMembers();
    }

    final response = await http
        .get(_uri('/api/members/', {'owner_id': ownerId}))
        .timeout(const Duration(seconds: 10));
    _ensureOk(response);

    final rows = jsonDecode(response.body) as List<dynamic>;
    final members = rows
        .map((row) => _memberFromRow(row as Map<String, dynamic>))
        .toList();
    await saveCachedMembers(members);
    return members;
  }

  Future<void> saveMember(FamilyMember member) async {
    final ownerId = _requireProfileId();
    final response = await http
        .post(
          _uri('/api/members/'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'id': member.id,
            'owner_id': ownerId,
            'full_name': member.fullName,
            'relationship': member.relationship,
            'category': member.category.name,
            'family_group': member.familyGroup,
            'date_of_birth': _dateOnly(member.dateOfBirth),
            'phone_number': member.phoneNumber,
            'instagram_handle': member.instagramHandle,
            'avatar_url': member.avatarUrl,
            'generation': member.generation,
            'spouse_id': member.spouseId,
            'parent_ids': member.parentIds,
            'google_photos_album_url': member.googlePhotosAlbumUrl,
          }),
        )
        .timeout(const Duration(seconds: 15));
    _ensureOk(response);
  }

  Future<void> deleteMember(String memberId) async {
    final response = await http
        .delete(_uri('/api/members/$memberId/'))
        .timeout(const Duration(seconds: 10));
    _ensureOk(response);
  }

  Future<List<EventItem>> loadEvents() async {
    final ownerId = _profileId;
    if (!_isAvailable || ownerId == null || ownerId.isEmpty) {
      return loadCachedEvents();
    }

    final response = await http
        .get(_uri('/api/events/', {'owner_id': ownerId}))
        .timeout(const Duration(seconds: 10));
    _ensureOk(response);

    final rows = jsonDecode(response.body) as List<dynamic>;
    final events = rows
        .map((row) => _eventFromRow(row as Map<String, dynamic>))
        .toList();
    await saveCachedEvents(events);
    return events;
  }

  Future<void> saveEvent(EventItem event) async {
    final ownerId = _requireProfileId();
    final response = await http
        .post(
          _uri('/api/events/'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'id': event.id,
            'owner_id': ownerId,
            'title': event.title,
            'subtitle': event.subtitle,
            'event_date': _dateOnly(event.date),
            'event_type': event.type.name,
            'member_id': event.memberId,
          }),
        )
        .timeout(const Duration(seconds: 15));
    _ensureOk(response);
  }

  Future<List<PhotoItem>> loadPhotos() async {
    final ownerId = _profileId;
    if (!_isAvailable || ownerId == null || ownerId.isEmpty) return [];

    final response = await http
        .get(_uri('/api/photos/', {'owner_id': ownerId}))
        .timeout(const Duration(seconds: 10));
    _ensureOk(response);

    final rows = jsonDecode(response.body) as List<dynamic>;
    return rows
        .map((row) => PhotoItem.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<PhotoItem> uploadPhoto({
    required String memberId,
    required Uint8List bytes,
    required String fileName,
    String caption = '',
  }) async {
    final ownerId = _requireProfileId();
    final request = http.MultipartRequest('POST', _uri('/api/photos/'))
      ..fields['owner_id'] = ownerId
      ..fields['member_id'] = memberId
      ..fields['caption'] = caption
      ..files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: fileName),
      );

    final streamed = await request.send().timeout(const Duration(seconds: 30));
    final response = await http.Response.fromStream(streamed);
    _ensureOk(response);

    final row = jsonDecode(response.body) as Map<String, dynamic>;
    return PhotoItem.fromJson(row);
  }

  Future<void> deletePhoto(String photoId) async {
    final response = await http
        .delete(_uri('/api/photos/$photoId/'))
        .timeout(const Duration(seconds: 10));
    _ensureOk(response);
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = Uri.parse(_baseUrl);
    return base.replace(path: '${base.path}$path', queryParameters: query);
  }

  String _requireProfileId() {
    final ownerId = _profileId;
    if (ownerId == null || ownerId.isEmpty) {
      throw StateError('No registered profile ID found on this device.');
    }
    return ownerId;
  }

  void _ensureOk(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String detail = response.body;
      try {
        final parsed = jsonDecode(response.body);
        if (parsed is Map<String, dynamic> && parsed['detail'] != null) {
          detail = parsed['detail'].toString();
        }
      } catch (_) {}
      throw HttpException(detail);
    }
  }

  UserProfile _profileFromRow(Map<String, dynamic> row) => UserProfile.fromJson({
        'id': row['id'],
        'fullName': row['full_name'],
        'dateOfBirth': row['date_of_birth'],
        'role': row['role'],
        'familyCode': row['family_code'] ?? '',
        'avatarUrl': row['avatar_url'] ?? '',
      });

  FamilyMember _memberFromRow(Map<String, dynamic> row) => FamilyMember(
        id: row['id'] as String,
        fullName: row['full_name'] as String,
        relationship: row['relationship'] as String,
        category: MemberCategory.values.firstWhere(
          (value) => value.name == row['category'],
          orElse: () => MemberCategory.family,
        ),
        familyGroup: (row['family_group'] as String?)?.trim().isNotEmpty == true
            ? (row['family_group'] as String).trim()
            : 'My Family',
        dateOfBirth: DateTime.parse(row['date_of_birth'] as String),
        phoneNumber: row['phone_number'] as String? ?? '',
        instagramHandle: row['instagram_handle'] as String? ?? '',
        avatarUrl: row['avatar_url'] as String? ?? '',
        generation: row['generation'] as int? ?? 0,
        spouseId: row['spouse_id'] as String?,
        parentIds: List<String>.from(row['parent_ids'] as List? ?? const []),
        googlePhotosAlbumUrl: row['google_photos_album_url'] as String? ?? '',
      );

  EventItem _eventFromRow(Map<String, dynamic> row) => EventItem(
        id: row['id'] as String,
        title: row['title'] as String,
        subtitle: row['subtitle'] as String? ?? '',
        date: DateTime.parse(row['event_date'] as String),
        type: EventType.values.firstWhere(
          (value) => value.name == row['event_type'],
          orElse: () => EventType.other,
        ),
        memberId: row['member_id'] as String?,
      );

  String _dateOnly(DateTime value) => value.toIso8601String().substring(0, 10);
}

class HttpException implements Exception {
  final String message;
  const HttpException(this.message);

  @override
  String toString() => message;
}
