import 'package:flutter/material.dart';

import '../../models/family_member.dart';
import '../../models/photo_item.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/photo_actions.dart';

class MemberDetailScreen extends StatefulWidget {
  final FamilyMember member;
  const MemberDetailScreen({super.key, required this.member});

  @override
  State<MemberDetailScreen> createState() => _MemberDetailScreenState();
}

class _MemberDetailScreenState extends State<MemberDetailScreen> {
  void _triggerWhatsAppGreeting(FamilyMember member) {
    final name = member.fullName;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.chat_bubble_outline_rounded, color: AppTheme.accentGreen),
            SizedBox(width: 8),
            Text('WhatsApp Dispatch'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pre-composed Family Group Greeting:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFE7FCE8),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.accentGreen.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                'Wishing a very Happy Birthday to our beloved $name! May your year be filled with blessings, laughter, and happiness!\n\n— Sent from Family Crew App',
                style: const TextStyle(fontSize: 13, color: Color(0xFF1B5E20)),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.photo_outlined,
                  size: 16,
                  color: AppTheme.textGray,
                ),
                const SizedBox(width: 6),
                Text(
                  'Latest Photo Attached (${member.fullName})',
                  style: const TextStyle(fontSize: 12, color: AppTheme.textGray),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentGreen,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: AppTheme.accentGreen,
                  content: Text(
                    'Dispatched to Family WhatsApp Group for $name!',
                  ),
                ),
              );
            },
            icon: const Icon(Icons.send_rounded, size: 18),
            label: const Text('Send to Group'),
          ),
        ],
      ),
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
                              onPressed: () => _triggerWhatsAppGreeting(member),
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
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content:
                                        Text('Calling ${member.phoneNumber}...'),
                                  ),
                                );
                              },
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
                    ],
                  ),
                ),
                const SizedBox(height: 16),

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
