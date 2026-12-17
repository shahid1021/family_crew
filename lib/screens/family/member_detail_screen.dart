import 'package:flutter/material.dart';
import '../../models/family_member.dart';
import '../../theme/app_theme.dart';

class MemberDetailScreen extends StatefulWidget {
  final FamilyMember member;
  const MemberDetailScreen({super.key, required this.member});

  @override
  State<MemberDetailScreen> createState() => _MemberDetailScreenState();
}

class _MemberDetailScreenState extends State<MemberDetailScreen> {
  late List<String> _photos;

  @override
  void initState() {
    super.initState();
    _photos = List.from(widget.member.photos);
  }

  void _triggerWhatsAppGreeting() {
    final name = widget.member.fullName;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: const [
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
                border: Border.all(color: AppTheme.accentGreen.withOpacity(0.3)),
              ),
              child: Text(
                '🎂 Wishing a very Happy Birthday to our beloved $name! 🎉\nMay your year be filled with blessings, laughter, and happiness! ❤️\n\n— Sent from Family Crew App',
                style: const TextStyle(fontSize: 13, color: Color(0xFF1B5E20)),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.photo_outlined, size: 16, color: AppTheme.textGray),
                const SizedBox(width: 6),
                Text(
                  'Latest Photo Attached (${widget.member.fullName})',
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
                      'Dispatched to Family WhatsApp Group for $name! 🚀'),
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

  void _simulateUploadPhoto() {
    setState(() {
      _photos.add('https://images.unsplash.com/photo-1511895426328-dc8714191300?w=500');
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
            'New photo compressed with WebP & saved to Unlimited Cloud Vault! 📸'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.member;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(member.fullName),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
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
                    color: AppTheme.primaryPurple.withOpacity(0.04),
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
                    backgroundImage: NetworkImage(member.avatarUrl),
                    onBackgroundImageError: (_, __) {},
                    child: member.avatarUrl.isEmpty
                        ? const Icon(Icons.person,
                            size: 54, color: AppTheme.primaryPurple)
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
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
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
                  // Birthday & Age info
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildInfoColumn(
                        'Date of Birth',
                        '${member.dateOfBirth.day}/${member.dateOfBirth.month}/${member.dateOfBirth.year}',
                      ),
                      Container(height: 30, width: 1, color: AppTheme.borderLight),
                      _buildInfoColumn('Age', '${member.age} yrs'),
                      Container(height: 30, width: 1, color: AppTheme.borderLight),
                      _buildInfoColumn(
                        'Next Birthday',
                        '${member.daysUntilBirthday} days',
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // Action buttons: WhatsApp & Phone
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _triggerWhatsAppGreeting,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.accentGreen,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          icon: const Icon(Icons.chat_bubble_outline_rounded,
                              size: 18),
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
                                content: Text('Calling ${member.phoneNumber}... 📞'),
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.primaryPurple,
                            side: const BorderSide(color: AppTheme.primaryPurple),
                            padding: const EdgeInsets.symmetric(vertical: 14),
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
            const SizedBox(height: 24),

            // Photos Vault Section for this Member
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${member.fullName.split(' ').first}\'s Photo Vault (${_photos.length})',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
                TextButton.icon(
                  onPressed: _simulateUploadPhoto,
                  icon: const Icon(Icons.add_photo_alternate_outlined,
                      size: 18, color: AppTheme.primaryPurple),
                  label: const Text('Upload'),
                ),
              ],
            ),
            const SizedBox(height: 12),

            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _photos.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1,
              ),
              itemBuilder: (context, idx) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        _photos[idx],
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: AppTheme.softLavender,
                          child: const Icon(Icons.image_not_supported_outlined,
                              color: AppTheme.textGray),
                        ),
                      ),
                      Positioned(
                        bottom: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Cloud Vault',
                            style: TextStyle(color: Colors.white, fontSize: 10),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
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

