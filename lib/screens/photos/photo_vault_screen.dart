import 'package:flutter/material.dart';

import '../../models/family_member.dart';
import '../../models/photo_item.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/photo_actions.dart';

class PhotoVaultScreen extends StatefulWidget {
  const PhotoVaultScreen({super.key});

  @override
  State<PhotoVaultScreen> createState() => _PhotoVaultScreenState();
}

class _PhotoVaultScreenState extends State<PhotoVaultScreen> {
  String? _selectedMemberId;

  FamilyMember? _findMember(List<FamilyMember> members, String id) {
    for (final m in members) {
      if (m.id == id) return m;
    }
    return null;
  }

  Future<void> _handleAdminUpload(
    BuildContext context,
    List<FamilyMember> members,
  ) async {
    if (members.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add a family member first before uploading photos.'),
        ),
      );
      return;
    }

    FamilyMember? target =
        _selectedMemberId != null ? _findMember(members, _selectedMemberId!) : null;

    target ??= await showModalBottomSheet<FamilyMember>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Choose Family Member',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Pick which person these local photos belong to:',
                style: TextStyle(fontSize: 13, color: AppTheme.textGray),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: members.length,
                  itemBuilder: (_, index) {
                    final m = members[index];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppTheme.softLavender,
                        child: Text(
                          m.fullName.isNotEmpty ? m.fullName[0] : '?',
                          style: const TextStyle(color: AppTheme.primaryPurple),
                        ),
                      ),
                      title: Text(m.fullName),
                      subtitle: Text(m.relationship),
                      onTap: () => Navigator.pop(ctx, m),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (target == null || !context.mounted) return;
    await pickAndUploadMemberPhotos(context, member: target);
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppState();

    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final members = appState.members;
        final isAdmin = appState.isAdmin;
        final selectedMember = _selectedMemberId != null
            ? _findMember(members, _selectedMemberId!)
            : null;

        final displayedPhotos = _selectedMemberId == null
            ? appState.photos
            : appState.photos
                .where((p) => p.memberId == _selectedMemberId)
                .toList();

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            title: const Text('Photo Vault'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              IconButton(
                icon: Icon(
                  isAdmin
                      ? Icons.admin_panel_settings_rounded
                      : Icons.lock_outline_rounded,
                  color: isAdmin ? AppTheme.primaryPurple : AppTheme.textGray,
                ),
                tooltip: isAdmin ? 'Admin Mode Active' : 'Unlock Admin Mode',
                onPressed: () => showAdminPinDialog(context),
              ),
            ],
          ),
          floatingActionButton: isAdmin
              ? FloatingActionButton.extended(
                  onPressed: () => _handleAdminUpload(context, members),
                  backgroundColor: AppTheme.primaryPurple,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: const Text('Upload Photos'),
                )
              : null,
          body: Column(
            children: [
              // Status / Google Photos Banner
              _buildTopBanner(context, isAdmin, selectedMember),

              // Member Filter Pills ("Categorize by family")
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: Row(
                  children: [
                    _buildFilterPill(
                      label: 'All Memories',
                      isSelected: _selectedMemberId == null,
                      onTap: () => setState(() => _selectedMemberId = null),
                    ),
                    const SizedBox(width: 8),
                    ...members.map((m) {
                      final isSelected = _selectedMemberId == m.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: _buildFilterPill(
                          label: m.fullName.split(' ').first,
                          isSelected: isSelected,
                          onTap: () => setState(() => _selectedMemberId = m.id),
                        ),
                      );
                    }),
                  ],
                ),
              ),

              // Google Photos Album Shortcuts (when viewing All or selected member)
              if (selectedMember != null)
                _buildSelectedMemberAlbumBar(context, selectedMember, isAdmin)
              else if (members.any((m) => m.googlePhotosAlbumUrl.isNotEmpty))
                _buildAlbumShortcutsStrip(context, members),

              const SizedBox(height: 8),

              // Photos Grid
              Expanded(
                child: displayedPhotos.isEmpty
                    ? _buildEmptyPhotosState(context, isAdmin, selectedMember, members)
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 90),
                        itemCount: displayedPhotos.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          childAspectRatio: 0.85,
                        ),
                        itemBuilder: (context, idx) {
                          final photo = displayedPhotos[idx];
                          final owner = _findMember(members, photo.memberId);
                          return _buildPhotoCard(
                            context,
                            photo,
                            owner?.fullName ?? 'Family Crew',
                            isAdmin,
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTopBanner(
    BuildContext context,
    bool isAdmin,
    FamilyMember? selectedMember,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEDE8F9), Color(0xFFF3F1FA)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.primaryLight.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isAdmin ? AppTheme.primaryPurple : AppTheme.primaryLight,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isAdmin ? Icons.admin_panel_settings_rounded : Icons.photo_library_outlined,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAdmin ? 'Admin Mode Active' : 'Family Photo Vault',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isAdmin
                      ? 'Select local photos (auto-compressed to WebP) or link Google Photos albums.'
                      : 'Browse photos by name or tap an album to open in Google Photos.',
                  style: const TextStyle(fontSize: 11, color: AppTheme.textGray),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => showAdminPinDialog(context),
            child: Text(isAdmin ? 'Manage' : 'Admin'),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedMemberAlbumBar(
    BuildContext context,
    FamilyMember member,
    bool isAdmin,
  ) {
    final hasLink = member.googlePhotosAlbumUrl.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderLight),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.photo_album_outlined,
              color: AppTheme.primaryPurple,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                hasLink
                    ? '${member.fullName.split(' ').first}\'s Google Photos Album'
                    : 'No Google Photos album linked yet',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textDark,
                ),
              ),
            ),
            if (hasLink)
              TextButton(
                onPressed: () => openGooglePhotosAlbum(
                  context,
                  member.googlePhotosAlbumUrl,
                ),
                child: const Text('Open'),
              ),
            if (isAdmin)
              IconButton(
                icon: const Icon(Icons.link_rounded, color: AppTheme.primaryPurple),
                tooltip: 'Link Google Photos Album',
                onPressed: () => showEditGooglePhotosLinkDialog(context, member),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlbumShortcutsStrip(
    BuildContext context,
    List<FamilyMember> members,
  ) {
    final linkedMembers =
        members.where((m) => m.googlePhotosAlbumUrl.trim().isNotEmpty).toList();
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        itemCount: linkedMembers.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final m = linkedMembers[idx];
          return ActionChip(
            avatar: const Icon(
              Icons.open_in_new_rounded,
              size: 16,
              color: AppTheme.primaryPurple,
            ),
            label: Text('${m.fullName.split(' ').first} (Google Photos)'),
            backgroundColor: Colors.white,
            side: const BorderSide(color: AppTheme.borderLight),
            onPressed: () => openGooglePhotosAlbum(context, m.googlePhotosAlbumUrl),
          );
        },
      ),
    );
  }

  Widget _buildEmptyPhotosState(
    BuildContext context,
    bool isAdmin,
    FamilyMember? selectedMember,
    List<FamilyMember> members,
  ) {
    final name = selectedMember?.fullName.split(' ').first;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.photo_library_outlined,
              size: 56,
              color: AppTheme.primaryLight,
            ),
            const SizedBox(height: 14),
            Text(
              name != null
                  ? 'No local photos uploaded for $name yet'
                  : 'No photos in your vault yet',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isAdmin
                  ? 'Tap "Upload Photos" below to select images from your phone.'
                  : 'Unlock Admin Mode (top right) to upload photos or link Google Photos albums.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppTheme.textGray),
            ),
            if (selectedMember != null &&
                selectedMember.googlePhotosAlbumUrl.trim().isNotEmpty) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => openGooglePhotosAlbum(
                  context,
                  selectedMember.googlePhotosAlbumUrl,
                ),
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: Text('Open $name in Google Photos'),
              ),
            ],
            if (!isAdmin) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => showAdminPinDialog(context),
                icon: const Icon(Icons.lock_open_rounded, size: 18),
                label: const Text('Unlock Admin Mode'),
              ),
            ] else if (members.isNotEmpty) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => _handleAdminUpload(context, members),
                icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                label: const Text('Upload Local Photos'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFilterPill({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryPurple : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppTheme.primaryPurple : AppTheme.borderLight,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : AppTheme.textGray,
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoCard(
    BuildContext context,
    PhotoItem photo,
    String ownerName,
    bool isAdmin,
  ) {
    return InkWell(
      onTap: () => showFullscreenPhotoDialog(context, photo, ownerName),
      borderRadius: BorderRadius.circular(18),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          color: Colors.white,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      photo.url,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: AppTheme.softLavender,
                        child: const Icon(
                          Icons.broken_image_outlined,
                          color: AppTheme.textGray,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          ownerName.split(' ').first,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    if (isAdmin)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: InkWell(
                          onTap: () => AppState().deletePhotoAndSync(photo.id),
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.55),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      )
                    else
                      Positioned(
                        top: 4,
                        right: 4,
                        child: InkWell(
                          onTap: () => downloadPhotoToDevice(
                            context,
                            photo,
                            ownerName,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.55),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.download_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10.0),
                child: Text(
                  photo.caption.isNotEmpty ? photo.caption : ownerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
