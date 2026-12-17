import 'package:flutter/material.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';

class PhotoVaultScreen extends StatefulWidget {
  const PhotoVaultScreen({super.key});

  @override
  State<PhotoVaultScreen> createState() => _PhotoVaultScreenState();
}

class _PhotoVaultScreenState extends State<PhotoVaultScreen> {
  String? _selectedMemberFilter;

  final List<Map<String, String>> _allPhotos = [
    {
      'url': 'https://images.unsplash.com/photo-1511895426328-dc8714191300?w=600',
      'member': 'All Family',
      'caption': 'Family Dinner Celebration',
    },
    {
      'url': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=600',
      'member': 'Abdul Kareem',
      'caption': 'Dad at the Park',
    },
    {
      'url': 'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=600',
      'member': 'Asma',
      'caption': 'Mom\'s Birthday Morning',
    },
    {
      'url': 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=600',
      'member': 'Rashid',
      'caption': 'Rashid Graduation Day',
    },
    {
      'url': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=600',
      'member': 'Vrishitha',
      'caption': 'Weekend Trip',
    },
    {
      'url': 'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=600',
      'member': 'Amina',
      'caption': 'Amina Smiling',
    },
    {
      'url': 'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?w=600',
      'member': 'Ibrahim',
      'caption': 'Grandpa with stories',
    },
  ];

  void _simulateUpload() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Upload to Unlimited Photo Vault',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Photos are auto-compressed to WebP (6MB -> 180KB) and synced to Cloudflare R2 object storage with zero egress costs.',
              style: TextStyle(fontSize: 13, color: AppTheme.textGray),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined,
                  color: AppTheme.primaryPurple),
              title: const Text('Take a Photo'),
              onTap: () {
                Navigator.pop(context);
                _addNewSamplePhoto('Camera Capture');
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined,
                  color: AppTheme.primaryPurple),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(context);
                _addNewSamplePhoto('Gallery Upload');
              },
            ),
          ],
        ),
      ),
    );
  }

  void _addNewSamplePhoto(String source) {
    setState(() {
      _allPhotos.insert(0, {
        'url': 'https://images.unsplash.com/photo-1492562080023-ab3db95bfbce?w=600',
        'member': 'Family Crew',
        'caption': 'New Memory ($source)',
      });
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Photo compressed & added to Cloud Vault! 📸'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppState();
    final members = appState.members;

    final displayedPhotos = _selectedMemberFilter == null
        ? _allPhotos
        : _allPhotos
            .where((p) =>
                p['member'] == _selectedMemberFilter ||
                p['member'] == 'All Family')
            .toList();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Photo Vault'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _simulateUpload,
        backgroundColor: AppTheme.primaryPurple,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_a_photo_outlined),
        label: const Text('Upload Photo'),
      ),
      body: Column(
        children: [
          // Storage Architecture Banner
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFEDE8F9), Color(0xFFF3F1FA)],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.primaryLight.withOpacity(0.4)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: AppTheme.primaryPurple,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.cloud_done_rounded,
                      color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Unlimited Vault Active',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryDark,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Zero-egress object storage + WebP compression saves 96% space.',
                        style: TextStyle(fontSize: 11, color: AppTheme.textGray),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Member Filter Pills ("Categorize by family")
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Row(
              children: [
                _buildFilterPill(
                  label: 'All Memories',
                  isSelected: _selectedMemberFilter == null,
                  onTap: () => setState(() => _selectedMemberFilter = null),
                ),
                const SizedBox(width: 8),
                ...members.map((m) {
                  final isSelected = _selectedMemberFilter == m.fullName;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: _buildFilterPill(
                      label: m.fullName.split(' ').first,
                      isSelected: isSelected,
                      onTap: () =>
                          setState(() => _selectedMemberFilter = m.fullName),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Photos Grid
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 80),
              itemCount: displayedPhotos.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 0.85,
              ),
              itemBuilder: (context, idx) {
                final photo = displayedPhotos[idx];
                return _buildPhotoCard(photo);
              },
            ),
          ),
        ],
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

  Widget _buildPhotoCard(Map<String, String> photo) {
    return ClipRRect(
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
                    photo['url']!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: AppTheme.softLavender,
                      child: const Icon(Icons.broken_image_outlined,
                          color: AppTheme.textGray),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.55),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        photo['member']!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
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
                photo['caption']!,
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
    );
  }
}

