import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';
import '../models/family_member.dart';
import '../models/event_item.dart';
import '../models/photo_item.dart';
import 'api_backend.dart';

class AppState extends ChangeNotifier {
  // Singleton pattern for easy global access across screens
  static final AppState _instance = AppState._internal();
  factory AppState() => _instance;
  AppState._internal() {
    _initDefaultData();
  }

  static const String _adminPinKey = 'family_crew_admin_pin';
  static const String _isAdminKey = 'family_crew_is_admin';

  final ApiBackend _backend = ApiBackend.instance;

  UserProfile? _currentUser;
  UserProfile? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;

  bool _isAdmin = false;
  bool get isAdmin => _isAdmin;
  String _adminPin = '1234';
  bool get isUsingDefaultPin => _adminPin == '1234';

  List<FamilyMember> _members = [];
  List<FamilyMember> get members => _members;

  List<EventItem> _events = [];
  List<EventItem> get events => _events;

  List<PhotoItem> _photos = [];
  List<PhotoItem> get photos => _photos;

  List<PhotoItem> photosForMember(String memberId) =>
      _photos.where((p) => p.memberId == memberId).toList();

  // Registered filter tab
  MemberCategory? _selectedCategory;
  MemberCategory? get selectedCategory => _selectedCategory;

  void setCategoryFilter(MemberCategory? category) {
    _selectedCategory = category;
    notifyListeners();
  }

  List<FamilyMember> get filteredMembers {
    if (_selectedCategory == null) return _members;
    return _members.where((m) => m.category == _selectedCategory).toList();
  }

  void registerUser({required String fullName, required DateTime dateOfBirth}) {
    _currentUser = UserProfile(
      id: 'usr_me',
      fullName: fullName,
      dateOfBirth: dateOfBirth,
      role: 'Me',
      avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150',
    );
    notifyListeners();
  }

  Future<void> registerUserAndSync({
    required String fullName,
    required DateTime dateOfBirth,
  }) async {
    if (_backend.isAvailable) {
      final isFirstSetup = _currentUser == null;
      _currentUser = await _backend.saveUserProfile(
        fullName: fullName,
        dateOfBirth: dateOfBirth,
      );
      if (isFirstSetup) {
        _members = await _backend.loadMembers();
        _events = await _backend.loadEvents();
        _photos = await _backend.loadPhotos();
      }
    } else {
      registerUser(fullName: fullName, dateOfBirth: dateOfBirth);
      await _backend.saveLocalProfile(_currentUser!);
      return;
    }
    notifyListeners();
  }

  Future<void> loadFromBackend() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _adminPin = prefs.getString(_adminPinKey) ?? '1234';
      _isAdmin = prefs.getBool(_isAdminKey) ?? false;

      final profile = await _backend.loadUserProfile();
      if (profile == null) {
        notifyListeners();
        return;
      }
      _currentUser = profile;
      if (_backend.isAvailable) {
        _members = await _backend.loadMembers();
        _events = await _backend.loadEvents();
        _photos = await _backend.loadPhotos();
      }
      notifyListeners();
    } catch (error) {
      debugPrint('Failed to load state from backend: $error');
    }
  }

  Future<bool> unlockAdmin(String pin) async {
    if (pin.trim() != _adminPin) return false;
    _isAdmin = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isAdminKey, true);
    notifyListeners();
    return true;
  }

  Future<void> lockAdmin() async {
    _isAdmin = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isAdminKey, false);
    notifyListeners();
  }

  Future<void> updateAdminPin(String newPin) async {
    final clean = newPin.trim();
    if (clean.length < 4) return;
    _adminPin = clean;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_adminPinKey, clean);
    notifyListeners();
  }

  void resetUserForTesting() {
    _currentUser = null;
    _backend.clearSession();
    _initDefaultData();
    notifyListeners();
  }

  void addMember(FamilyMember member) {
    _members.add(member);
    // Automatically add birthday to events
    _events.add(EventItem(
      id: 'evt_${member.id}_bday',
      title: "${member.fullName.split(' ').first}'s Birthday",
      subtitle: "${member.dateOfBirth.day}/${member.dateOfBirth.month}",
      date: member.dateOfBirth,
      type: EventType.birthday,
      memberId: member.id,
    ));
    notifyListeners();
  }

  Future<void> addMemberAndSync(FamilyMember member) async {
    addMember(member);
    if (_backend.isAvailable) {
      await _backend.saveMember(member);
      final birthdayEvent = _events.lastWhere(
        (event) =>
            event.memberId == member.id && event.type == EventType.birthday,
      );
      await _backend.saveEvent(birthdayEvent);
    }
  }

  Future<void> updateMemberAndSync(FamilyMember updated) async {
    final idx = _members.indexWhere((m) => m.id == updated.id);
    if (idx != -1) {
      _members[idx] = updated;
      // Keep matching birthday event title/date in sync when edited.
      final evtIdx = _events.indexWhere(
        (e) => e.memberId == updated.id && e.type == EventType.birthday,
      );
      if (evtIdx != -1) {
        _events[evtIdx] = EventItem(
          id: _events[evtIdx].id,
          title: "${updated.fullName.split(' ').first}'s Birthday",
          subtitle: "${updated.dateOfBirth.day}/${updated.dateOfBirth.month}",
          date: updated.dateOfBirth,
          type: EventType.birthday,
          memberId: updated.id,
        );
      }
      notifyListeners();
    }
    if (_backend.isAvailable) {
      await _backend.saveMember(updated);
      final evtIdx = _events.indexWhere(
        (e) => e.memberId == updated.id && e.type == EventType.birthday,
      );
      if (evtIdx != -1) {
        await _backend.saveEvent(_events[evtIdx]);
      }
    }
  }

  Future<void> deleteMemberAndSync(String memberId) async {
    _members.removeWhere((m) => m.id == memberId);
    _events.removeWhere((e) => e.memberId == memberId);
    _photos.removeWhere((p) => p.memberId == memberId);
    notifyListeners();
    if (_backend.isAvailable) {
      await _backend.deleteMember(memberId);
    }
  }

  List<FamilyMember> get todaysBirthdays {
    final now = DateTime.now();
    return _members
        .where(
          (m) =>
              m.dateOfBirth.month == now.month && m.dateOfBirth.day == now.day,
        )
        .toList();
  }

  Future<PhotoItem?> uploadPhotoAndSync({
    required String memberId,
    required Uint8List bytes,
    required String fileName,
    String caption = '',
  }) async {
    if (_backend.isAvailable) {
      final uploaded = await _backend.uploadPhoto(
        memberId: memberId,
        bytes: bytes,
        fileName: fileName,
        caption: caption,
      );
      _photos.insert(0, uploaded);
      notifyListeners();
      return uploaded;
    }

    // Offline local demo fallback
    final demoPhoto = PhotoItem(
      id: 'local_${DateTime.now().millisecondsSinceEpoch}',
      memberId: memberId,
      url: 'https://images.unsplash.com/photo-1511895426328-dc8714191300?w=600',
      caption: caption.isEmpty ? fileName : caption,
      createdAt: DateTime.now(),
    );
    _photos.insert(0, demoPhoto);
    notifyListeners();
    return demoPhoto;
  }

  Future<void> deletePhotoAndSync(String photoId) async {
    _photos.removeWhere((p) => p.id == photoId);
    notifyListeners();
    if (_backend.isAvailable && !photoId.startsWith('local_')) {
      await _backend.deletePhoto(photoId);
    }
  }

  void addEvent(EventItem event) {
    _events.add(event);
    notifyListeners();
  }

  Future<void> addEventAndSync(EventItem event) async {
    addEvent(event);
    if (_backend.isAvailable) await _backend.saveEvent(event);
  }

  void _initDefaultData() {
    _members = [
      FamilyMember(
        id: 'mem_ibrahim',
        fullName: 'Ibrahim',
        relationship: 'Grandfather',
        category: MemberCategory.family,
        dateOfBirth: DateTime(1948, 4, 18),
        phoneNumber: '+1 555-0101',
        generation: -1,
        spouseId: 'mem_fathima',
        avatarUrl: 'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?w=150',
        photos: [
          'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?w=500',
          'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=500',
        ],
      ),
      FamilyMember(
        id: 'mem_fathima',
        fullName: 'Fathima',
        relationship: 'Grandmother',
        category: MemberCategory.family,
        dateOfBirth: DateTime(1952, 9, 22),
        phoneNumber: '+1 555-0102',
        generation: -1,
        spouseId: 'mem_ibrahim',
        avatarUrl: 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=150',
        photos: [
          'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=500',
        ],
      ),
      FamilyMember(
        id: 'mem_abdul',
        fullName: 'Abdul Kareem',
        relationship: 'Father',
        category: MemberCategory.family,
        dateOfBirth: DateTime(1972, 8, 14),
        phoneNumber: '+1 555-0103',
        generation: 0,
        parentIds: ['mem_ibrahim', 'mem_fathima'],
        spouseId: 'mem_asma',
        avatarUrl: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=150',
        photos: [
          'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=500',
          'https://images.unsplash.com/photo-1492562080023-ab3db95bfbce?w=500',
        ],
      ),
      FamilyMember(
        id: 'mem_asma',
        fullName: 'Asma',
        relationship: 'Mother',
        category: MemberCategory.family,
        dateOfBirth: DateTime(1976, 11, 12),
        phoneNumber: '+1 555-0104',
        generation: 0,
        spouseId: 'mem_abdul',
        avatarUrl: 'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=150',
        photos: [
          'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=500',
        ],
      ),
      FamilyMember(
        id: 'mem_rashid',
        fullName: 'Rashid',
        relationship: 'Brother',
        category: MemberCategory.family,
        dateOfBirth: DateTime(1999, 3, 29),
        phoneNumber: '+1 555-0105',
        generation: 1,
        parentIds: ['mem_abdul', 'mem_asma'],
        avatarUrl: 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=150',
        photos: [
          'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=500',
        ],
      ),
      FamilyMember(
        id: 'mem_vrishitha',
        fullName: 'Vrishitha',
        relationship: 'Me',
        category: MemberCategory.family,
        dateOfBirth: DateTime(2001, 5, 14),
        phoneNumber: '+1 555-0106',
        generation: 1,
        parentIds: ['mem_abdul', 'mem_asma'],
        avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150',
        photos: [
          'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=500',
        ],
      ),
      FamilyMember(
        id: 'mem_amina',
        fullName: 'Amina',
        relationship: 'Sister',
        category: MemberCategory.family,
        dateOfBirth: DateTime(2005, 10, 5),
        phoneNumber: '+1 555-0107',
        generation: 1,
        parentIds: ['mem_abdul', 'mem_asma'],
        avatarUrl: 'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=150',
        photos: [
          'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=500',
        ],
      ),
    ];

    _events = [
      EventItem(
        id: 'evt_1',
        title: "Amma's Birthday",
        subtitle: 'Nov 12, 2026',
        date: DateTime(2026, 11, 12),
        type: EventType.birthday,
        memberId: 'mem_asma',
      ),
      EventItem(
        id: 'evt_2',
        title: "Parents Anniversary",
        subtitle: 'Nov 25, 2026',
        date: DateTime(2026, 11, 25),
        type: EventType.anniversary,
        memberId: 'mem_abdul',
      ),
      EventItem(
        id: 'evt_3',
        title: "Grandpa Ibrahim's Birthday",
        subtitle: 'Apr 18, 2027',
        date: DateTime(2027, 4, 18),
        type: EventType.birthday,
        memberId: 'mem_ibrahim',
      ),
      EventItem(
        id: 'evt_4',
        title: "Family Winter Reunion",
        subtitle: 'Dec 24, 2026',
        date: DateTime(2026, 12, 24),
        type: EventType.other,
      ),
    ];
  }
}
