import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/event_item.dart';
import '../models/family_member.dart';
import '../models/user_profile.dart';

class SupabaseBackend {
  SupabaseBackend._();

  static final SupabaseBackend instance = SupabaseBackend._();
  bool _isAvailable = false;

  bool get isAvailable => _isAvailable;

  Future<void> initialize() async {
    const url = String.fromEnvironment('SUPABASE_URL');
    const publishableKey =
        String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

    if (url.isEmpty || publishableKey.isEmpty) {
      debugPrint(
        'Supabase is not configured. Start with SUPABASE_URL and '
        'SUPABASE_PUBLISHABLE_KEY dart defines.',
      );
      return;
    }

    try {
      await Supabase.initialize(url: url, anonKey: publishableKey);
      _isAvailable = true;
    } on AuthException catch (error, stackTrace) {
      debugPrint('Supabase authentication setup failed: ${error.message}');
      debugPrintStack(stackTrace: stackTrace);
    } on PostgrestException catch (error, stackTrace) {
      debugPrint('Supabase database setup failed: ${error.message}');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<UserProfile?> loadUserProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final row = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();
    if (row == null) return null;
    return UserProfile.fromJson({
      'id': row['id'],
      'fullName': row['full_name'],
      'dateOfBirth': row['date_of_birth'],
      'role': row['role'],
      'avatarUrl': row['avatar_url'] ?? '',
    });
  }

  Future<UserProfile> saveUserProfile({
    required String fullName,
    required DateTime dateOfBirth,
  }) async {
    final user = await _ensureSignedIn();
    final profile = UserProfile(
      id: user.id,
      fullName: fullName,
      dateOfBirth: dateOfBirth,
      role: 'Me',
    );
    await _client.from('profiles').upsert({
      'id': user.id,
      'full_name': fullName,
      'date_of_birth': _dateOnly(dateOfBirth),
      'role': profile.role,
    });
    return profile;
  }

  Future<List<FamilyMember>> loadMembers() async {
    final rows = await _client.from('family_members').select();
    return rows.map(_memberFromRow).toList();
  }

  Future<void> saveMember(FamilyMember member) async {
    final user = await _ensureSignedIn();
    await _client.from('family_members').upsert({
      'id': member.id,
      'owner_id': user.id,
      'full_name': member.fullName,
      'relationship': member.relationship,
      'category': member.category.name,
      'date_of_birth': _dateOnly(member.dateOfBirth),
      'phone_number': member.phoneNumber,
      'avatar_url': member.avatarUrl,
      'generation': member.generation,
      'spouse_id': member.spouseId,
      'parent_ids': member.parentIds,
    });
  }

  Future<List<EventItem>> loadEvents() async {
    final rows = await _client.from('events').select();
    return rows.map(_eventFromRow).toList();
  }

  Future<void> saveEvent(EventItem event) async {
    final user = await _ensureSignedIn();
    await _client.from('events').upsert({
      'id': event.id,
      'owner_id': user.id,
      'title': event.title,
      'subtitle': event.subtitle,
      'event_date': _dateOnly(event.date),
      'event_type': event.type.name,
      'member_id': event.memberId,
    });
  }

  Future<String> uploadPhoto({
    required String memberId,
    required Uint8List bytes,
    required String fileName,
  }) async {
    final user = await _ensureSignedIn();
    final path = '${user.id}/$memberId/$fileName';
    await _client.storage.from('family-photos').uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(upsert: true),
        );
    await _client.from('photos').insert({
      'owner_id': user.id,
      'member_id': memberId,
      'storage_path': path,
    });
    return _client.storage.from('family-photos').createSignedUrl(path, 3600);
  }

  SupabaseClient get _client => Supabase.instance.client;

  Future<User> _ensureSignedIn() async {
    final currentUser = _client.auth.currentUser;
    if (currentUser != null) return currentUser;
    final response = await _client.auth.signInAnonymously();
    final user = response.user;
    if (user == null) {
      throw StateError('Supabase anonymous sign-in returned no user.');
    }
    return user;
  }

  FamilyMember _memberFromRow(Map<String, dynamic> row) => FamilyMember(
        id: row['id'] as String,
        fullName: row['full_name'] as String,
        relationship: row['relationship'] as String,
        category: MemberCategory.values.firstWhere(
          (value) => value.name == row['category'],
          orElse: () => MemberCategory.family,
        ),
        dateOfBirth: DateTime.parse(row['date_of_birth'] as String),
        phoneNumber: row['phone_number'] as String? ?? '',
        avatarUrl: row['avatar_url'] as String? ?? '',
        generation: row['generation'] as int? ?? 0,
        spouseId: row['spouse_id'] as String?,
        parentIds: List<String>.from(row['parent_ids'] as List? ?? const []),
      );

  EventItem _eventFromRow(Map<String, dynamic> row) => EventItem(
        id: row['id'] as String,
        title: row['title'] as String,
        subtitle: row['subtitle'] as String,
        date: DateTime.parse(row['event_date'] as String),
        type: EventType.values.firstWhere(
          (value) => value.name == row['event_type'],
          orElse: () => EventType.other,
        ),
        memberId: row['member_id'] as String?,
      );

  String _dateOnly(DateTime value) =>
      value.toIso8601String().substring(0, 10);
}
