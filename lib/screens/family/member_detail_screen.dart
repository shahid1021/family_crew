import 'package:flutter/material.dart';

import '../../models/family_member.dart';
import '../../models/photo_item.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/communication_actions.dart';
import '../../utils/photo_actions.dart';
import 'add_member_dialog.dart';

class MemberDetailScreen extends StatefulWidget {
  final FamilyMember member;
  const MemberDetailScreen({super.key, required this.member});

  @override
  State<MemberDetailScreen> createState() => _MemberDetailScreenState();
}

class _MemberDetailScreenState extends State<MemberDetailScreen> {
  Future<void> _confirmDeleteMember(FamilyMember member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Remove Family Member?'),
        content: Text(
          'Remove ${member.fullName} and their events/photos from Family Crew?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await AppState().deleteMemberAndSync(member.id);
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${member.fullName} removed.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppState();

    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final member = appState.members.firstWhere(
          (m) => m.id == widget.member.id,
          orElse: () => widget.member,
        );
        final isAdmin = appState.isAdmin;
        final uploadedPhotos = appState.photosForMember(member.id);
        final hasAvatar = member.avatarUrl.trim().isNotEmpty;
        final hasAlbumLink = member.googlePhotosAlbumUrl.trim().isNotEmpty;

        // Combine backend-synced photos with any legacy sample URLs on the member.
        final allPhotoItems = <PhotoItem>[
          ...uploadedPhotos,
          ...member.photos.map(
            (url) => PhotoItem(
              id: 'sample_$url',
              memberId: member.id,
              url: url,
              caption: member.fullName,
              createdAt: DateTime.now(),
            ),
          ),
        ];

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            title: Text(member.fullName),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              if (isAdmin) ...[
                IconButton(
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppTheme.primaryPurple,
                  ),
                  tooltip: 'Edit Member Details',
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => AddMemberDialog(existingMember: member),
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.redAccent,
                  ),
                  tooltip: 'Delete Member',
                  onPressed: () => _confirmDeleteMember(member),
                ),
              ],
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
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                // Avatar and Identity Card
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppTheme.borderLight),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryPurple.withValues(alpha: 0.04),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 54,
                        backgroundColor: AppTheme.softLavender,
                        backgroundImage:
                            hasAvatar ? NetworkImage(member.avatarUrl) : null,
                        onBackgroundImageError: hasAvatar ? (_, __) {} : null,
                        child: !hasAvatar
                            ? const Icon(
                                Icons.person,
                                size: 54,
                                color: AppTheme.primaryPurple,
                              )
                            : null,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        member.fullName,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.softLavender,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              member.relationship,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.primaryPurple,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.background,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppTheme.borderLight),
                            ),
                            child: Text(
                              member.familyGroup,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.textGray,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (member.phoneNumber.trim().isNotEmpty ||
                          member.instagramHandle.trim().isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 14,
                          runSpacing: 6,
                          alignment: WrapAlignment.center,
                          children: [
                            if (member.phoneNumber.trim().isNotEmpty)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.phone_outlined,
                                    size: 15,
                                    color: AppTheme.textGray,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    member.phoneNumber,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppTheme.textDark,
                                    ),
                                  ),
                                ],
                              ),
                            if (member.instagramHandle.trim().isNotEmpty)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.camera_alt_outlined,
                                    size: 15,
                                    color: Colors.pinkAccent,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    member.instagramHandle,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppTheme.textDark,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildInfoColumn(
                            'Date of Birth',
                            '${member.dateOfBirth.day}/${member.dateOfBirth.month}/${member.dateOfBirth.year}',
                          ),
                          Container(
                            height: 30,
                            width: 1,
                            color: AppTheme.borderLight,
                          ),
                          _buildInfoColumn('Age', '${member.age} yrs'),
                          Container(
                            height: 30,
                            width: 1,
                            color: AppTheme.borderLight,
                          ),
                          _buildInfoColumn(
                            'Next Birthday',
                            '${member.daysUntilBirthday} days',
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => showWhatsAppBirthdayDialog(
                                context,
                                displayName: member.fullName,
                                member: member,
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.accentGreen,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              icon: const Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 18,
                              ),
                              label: const Text(
                                'WhatsApp',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => callPhoneNumber(
                                context,
                                name: member.fullName,
                                phoneNumber: member.phoneNumber,
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.primaryPurple,
                                side: const BorderSide(
                                  color: AppTheme.primaryPurple,
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              icon: const Icon(Icons.phone_rounded, size: 18),
                              label: const Text(
                                'Call',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (member.instagramHandle.trim().isNotEmpty) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => openInstagram(
                              context,
                              name: member.fullName,
                              handleOrUrl: member.instagramHandle,
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.pinkAccent,
                              side: const BorderSide(color: Colors.pinkAccent),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            icon: const Icon(
                              Icons.camera_alt_outlined,
                              size: 18,
                            ),
                            label: Text(
                              'Instagram (${member.instagramHandle})',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Admin: Give App Access Card
                if (isAdmin) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: const BoxDecoration(
                            color: AppTheme.softLavender,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.vpn_key_outlined,
                            color: AppTheme.primaryPurple,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Member App Access',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textDark,
                                ),
                              ),
                              Text(
                                'Share login Name, DOB & Family Code with ${member.fullName.split(' ').first}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textGray,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            minimumSize: Size.zero,
                          ),
                          onPressed: () =>
                              showGiveMemberAccessDialog(context, member),
                          child: const Text(
                            'Give Access',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Google Photos Album Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: const BoxDecoration(
                          color: AppTheme.softLavender,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.photo_album_outlined,
                          color: AppTheme.primaryPurple,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Google Photos Album',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textDark,
                              ),
                            ),
                            Text(
                              hasAlbumLink
                                  ? 'Tap Open to view ${member.fullName.split(' ').first}\'s Google Photos album'
                                  : 'Not linked yet',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textGray,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (hasAlbumLink)
                        TextButton(
                          onPressed: () => openGooglePhotosAlbum(
                            context,
                            member.googlePhotosAlbumUrl,
                          ),
                          child: const Text('Open'),
                        ),
                      if (isAdmin)
                        IconButton(
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: AppTheme.primaryPurple,
                          ),
                          tooltip: 'Set Google Photos Album Link',
                          onPressed: () =>
                              showEditGooglePhotosLinkDialog(context, member),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Photos Vault Section for this Member
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${member.fullName.split(' ').first}\'s Photos (${allPhotoItems.length})',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    if (isAdmin)
                      TextButton.icon(
                        onPressed: () => pickAndUploadMemberPhotos(
                          context,
                          member: member,
                        ),
                        icon: const Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 18,
                          color: AppTheme.primaryPurple,
                        ),
                        label: const Text('Upload'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                if (allPhotoItems.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.photo_library_outlined,
                          size: 36,
                          color: AppTheme.primaryLight,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isAdmin
                              ? 'Tap Upload above to select local photos for ${member.fullName}.'
                              : 'No local photos uploaded for ${member.fullName} yet.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textGray,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: allPhotoItems.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1,
                    ),
                    itemBuilder: (context, idx) {
                      final item = allPhotoItems[idx];
                      final canDelete =
                          isAdmin && !item.id.startsWith('sample_');
                      return InkWell(
                        onTap: () => showFullscreenPhotoDialog(
                          context,
                          item,
                          member.fullName,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.network(
                                item.url,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  color: AppTheme.softLavender,
                                  child: const Icon(
                                    Icons.image_not_supported_outlined,
                                    color: AppTheme.textGray,
                                  ),
                                ),
                              ),
                              if (canDelete)
                                Positioned(
                                  top: 6,
                                  right: 6,
                                  child: InkWell(
                                    onTap: () =>
                                        AppState().deletePhotoAndSync(item.id),
                                    child: Container(
                                      padding: const EdgeInsets.all(5),
                                      decoration: BoxDecoration(
                                        color: Colors.black
                                            .withValues(alpha: 0.55),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                                ),
                              Positioned(
                                bottom: 6,
                                right: 6,
                                child: InkWell(
                                  onTap: () => downloadPhotoToDevice(
                                    context,
                                    item,
                                    member.fullName,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.black.withValues(alpha: 0.55),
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
                      );
                    },
                  ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoColumn(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppTheme.textDark,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppTheme.textGray,
          ),
        ),
      ],
    );
  }
}
