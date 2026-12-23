import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import '../../models/family_member.dart';
import '../../services/api_backend.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';

class AddMemberDialog extends StatefulWidget {
  final FamilyMember? existingMember;
  final int? initialGeneration;
  final List<String> initialParentIds;
  final String? initialSpouseId;
  final String? initialFamilyGroup;

  const AddMemberDialog({
    super.key,
    this.existingMember,
    this.initialGeneration,
    this.initialParentIds = const [],
    this.initialSpouseId,
    this.initialFamilyGroup,
  });

  @override
  State<AddMemberDialog> createState() => _AddMemberDialogState();
}

class _AddMemberDialogState extends State<AddMemberDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _relationController;
  late final TextEditingController _familyGroupController;
  late final TextEditingController _phoneController;
  late final TextEditingController _instagramController;
  late final TextEditingController _albumUrlController;
  late DateTime _dob;
  late MemberCategory _category;
  late int _generation;
  bool _generationEditedManually = false;
  bool _isSaving = false;
  Uint8List? _pickedAvatarBytes;
  String? _pickedAvatarFileName;

  bool get _isEditing => widget.existingMember != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingMember;
    _nameController = TextEditingController(text: existing?.fullName ?? '');
    _relationController =
        TextEditingController(text: existing?.relationship ?? '');
    _familyGroupController = TextEditingController(
      text: existing?.familyGroup ?? widget.initialFamilyGroup ?? 'My Family',
    );
    _phoneController =
        TextEditingController(text: existing?.phoneNumber ?? '');
    _instagramController =
        TextEditingController(text: existing?.instagramHandle ?? '');
    _albumUrlController =
        TextEditingController(text: existing?.googlePhotosAlbumUrl ?? '');
    _dob = existing?.dateOfBirth ?? DateTime(1995, 1, 1);
    _category = existing?.category ?? MemberCategory.family;
    _generation = existing?.generation ?? widget.initialGeneration ?? 1;
    _generationEditedManually =
        existing != null || widget.initialGeneration != null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _relationController.dispose();
    _familyGroupController.dispose();
    _phoneController.dispose();
    _instagramController.dispose();
    _albumUrlController.dispose();
    super.dispose();
  }

  void _onRelationshipChanged(String value) {
    if (_generationEditedManually) return;
    final lower = value.trim().toLowerCase();
    int? inferred;
    if (lower.contains('grand')) {
      inferred = -1;
    } else if (lower.contains('father') ||
        lower.contains('mother') ||
        lower.contains('dad') ||
        lower.contains('mom') ||
        lower.contains('amma') ||
        lower.contains('abba') ||
        lower.contains('uncle') ||
        lower.contains('aunt')) {
      inferred = 0;
    } else if (lower.contains('brother') ||
        lower.contains('sister') ||
        lower.contains('cousin') ||
        lower.contains('son') ||
        lower.contains('daughter') ||
        lower.contains('child') ||
        lower.contains('spouse') ||
        lower.contains('husband') ||
        lower.contains('wife') ||
        lower == 'me') {
      inferred = 1;
    }
    if (inferred != null && inferred != _generation) {
      setState(() => _generation = inferred!);
    }
  }

  Future<void> _pickAvatar() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 92,
    );
    if (picked == null) return;

    Uint8List bytes;
    String fileName = picked.name.isNotEmpty ? picked.name : 'avatar.jpg';

    if (!kIsWeb) {
      final cropped = await ImageCropper().cropImage(
        sourcePath: picked.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        compressQuality: 88,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Profile Photo',
            toolbarColor: AppTheme.primaryPurple,
            toolbarWidgetColor: Colors.white,
            activeControlsWidgetColor: AppTheme.primaryPurple,
            cropStyle: CropStyle.circle,
            lockAspectRatio: true,
          ),
          IOSUiSettings(
            title: 'Crop Profile Photo',
            cropStyle: CropStyle.circle,
            aspectRatioLockEnabled: true,
          ),
        ],
      );
      if (cropped == null) return;
      bytes = await cropped.readAsBytes();
      fileName = fileName.contains('.') ? fileName : 'avatar.jpg';
    } else {
      bytes = await picked.readAsBytes();
    }

    if (!mounted) return;
    setState(() {
      _pickedAvatarBytes = bytes;
      _pickedAvatarFileName = fileName;
    });
  }

  Future<void> _pickDob() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _dob = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    setState(() => _isSaving = true);

    final familyGroup = _familyGroupController.text.trim().isNotEmpty
        ? _familyGroupController.text.trim()
        : 'My Family';
    final existing = widget.existingMember;
    final memberId = existing?.id ?? const Uuid().v4();

    try {
      final appState = AppState();
      String avatarUrl = existing?.avatarUrl ?? '';
      if (_pickedAvatarBytes != null && ApiBackend.instance.isAvailable) {
        final uploaded = await appState.uploadPhotoAndSync(
          memberId: memberId,
          bytes: _pickedAvatarBytes!,
          fileName: _pickedAvatarFileName ?? 'avatar.jpg',
          caption: '${_nameController.text.trim()} Profile Photo',
        );
        if (uploaded != null && uploaded.url.isNotEmpty) {
          avatarUrl = uploaded.url;
        }
      }

      final member = existing != null
          ? existing.copyWith(
              fullName: _nameController.text.trim(),
              relationship: _relationController.text.trim(),
              category: _category,
              familyGroup: familyGroup,
              dateOfBirth: _dob,
              phoneNumber: _phoneController.text.trim(),
              instagramHandle: _instagramController.text.trim(),
              avatarUrl: avatarUrl,
              generation: _generation,
              googlePhotosAlbumUrl: _albumUrlController.text.trim(),
            )
          : FamilyMember(
              id: memberId,
              fullName: _nameController.text.trim(),
              relationship: _relationController.text.trim(),
              category: _category,
              familyGroup: familyGroup,
              dateOfBirth: _dob,
              phoneNumber: _phoneController.text.trim(),
              instagramHandle: _instagramController.text.trim(),
              avatarUrl: avatarUrl,
              generation: _generation,
              parentIds: widget.initialParentIds,
              spouseId: widget.initialSpouseId,
              googlePhotosAlbumUrl: _albumUrlController.text.trim(),
            );

      if (_isEditing) {
        await appState.updateMemberAndSync(member);
      } else {
        await appState.addMemberAndSync(member);
        if (widget.initialSpouseId != null &&
            widget.initialSpouseId!.isNotEmpty) {
          await appState.connectTreeMembers(
            member: member,
            generation: _generation,
            parentIds: widget.initialParentIds,
            spouseId: widget.initialSpouseId,
          );
        }
      }
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? '${member.fullName} updated!'
                : '${member.fullName} added to $familyGroup!',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save member: $error')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final existingGroups = {
      'My Family',
      'Family',
      ...AppState().familyGroups,
    }.toList();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(22.0),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        _isEditing ? 'Edit Family Member' : 'Add Family Member',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDark,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppTheme.textGray),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Avatar Photo Picker Preview
                Center(
                  child: Column(
                    children: [
                      InkWell(
                        onTap: _isSaving ? null : _pickAvatar,
                        borderRadius: BorderRadius.circular(44),
                        child: Stack(
                          children: [
                            CircleAvatar(
                              radius: 40,
                              backgroundColor: AppTheme.softLavender,
                              backgroundImage: _pickedAvatarBytes != null
                                  ? MemoryImage(_pickedAvatarBytes!)
                                  : ((widget.existingMember?.avatarUrl
                                              .trim()
                                              .isNotEmpty ??
                                          false)
                                      ? NetworkImage(
                                          widget.existingMember!.avatarUrl,
                                        ) as ImageProvider
                                      : null),
                              child: (_pickedAvatarBytes == null &&
                                      (widget.existingMember?.avatarUrl
                                              .trim()
                                              .isEmpty ??
                                          true))
                                  ? const Icon(
                                      Icons.person,
                                      size: 40,
                                      color: AppTheme.primaryPurple,
                                    )
                                  : null,
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  color: AppTheme.primaryPurple,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.camera_alt_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextButton(
                        onPressed: _isSaving ? null : _pickAvatar,
                        child: Text(
                          _pickedAvatarBytes != null
                              ? 'Change Avatar Photo'
                              : 'Set Avatar Photo',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Full Name',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter name' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _relationController,
                  onChanged: _onRelationshipChanged,
                  decoration: InputDecoration(
                    labelText: 'Relationship (e.g. Father, Uncle, Cousin)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Enter relationship'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _familyGroupController,
                  decoration: InputDecoration(
                    labelText: 'Family Group Name (e.g. My Family, Uncle\'s Family)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: existingGroups.map((grp) {
                    return ActionChip(
                      label: Text(grp, style: const TextStyle(fontSize: 11)),
                      backgroundColor: AppTheme.softLavender,
                      onPressed: () =>
                          setState(() => _familyGroupController.text = grp),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Phone Number (with country code)',
                    hintText: '+91 9876543210',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _instagramController,
                  decoration: InputDecoration(
                    labelText: 'Instagram Username (optional)',
                    hintText: '@username',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _albumUrlController,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    labelText: 'Google Photos Album Link (optional)',
                    hintText: 'https://photos.app.goo.gl/...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Date of Birth'),
                  subtitle: Text('${_dob.day}/${_dob.month}/${_dob.year}'),
                  trailing: const Icon(
                    Icons.calendar_today_outlined,
                    color: AppTheme.primaryPurple,
                  ),
                  onTap: _pickDob,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<MemberCategory>(
                  initialValue: _category,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: MemberCategory.family,
                      child: Text('Immediate Family'),
                    ),
                    DropdownMenuItem(
                      value: MemberCategory.relatives,
                      child: Text('Family'),
                    ),
                    DropdownMenuItem(
                      value: MemberCategory.others,
                      child: Text('Others'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _category = v);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  key: ValueKey(_generation),
                  initialValue: _generation,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Tree Generation Tier',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: -1,
                      child: Text('Tier 1 (Top / Grandparents)'),
                    ),
                    DropdownMenuItem(
                      value: 0,
                      child: Text('Tier 2 (Parents)'),
                    ),
                    DropdownMenuItem(
                      value: 1,
                      child: Text('Tier 3 (Children)'),
                    ),
                    DropdownMenuItem(
                      value: 2,
                      child: Text('Tier 4 (Grandchildren)'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _generation = v;
                        _generationEditedManually = true;
                      });
                    }
                  },
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _save,
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(_isEditing ? 'Save Changes' : 'Add Member'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
