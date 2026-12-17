import 'package:flutter/material.dart';
import '../../models/family_member.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../family/member_detail_screen.dart';

class FamilyTreeScreen extends StatefulWidget {
  const FamilyTreeScreen({super.key});

  @override
  State<FamilyTreeScreen> createState() => _FamilyTreeScreenState();
}

class _FamilyTreeScreenState extends State<FamilyTreeScreen> {
  final TransformationController _transController =
      TransformationController();

  void _resetZoom() {
    _transController.value = Matrix4.identity();
  }

  @override
  void dispose() {
    _transController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppState();
    final members = appState.members;

    // Retrieve specific members by role/id
    final ibrahim = members.firstWhere((m) => m.id == 'mem_ibrahim',
        orElse: () => members[0]);
    final fathima = members.firstWhere((m) => m.id == 'mem_fathima',
        orElse: () => members[1]);
    final abdul = members.firstWhere((m) => m.id == 'mem_abdul',
        orElse: () => members[2]);
    final asma = members.firstWhere((m) => m.id == 'mem_asma',
        orElse: () => members[3]);
    final rashid = members.firstWhere((m) => m.id == 'mem_rashid',
        orElse: () => members[4]);
    final vrishitha = members.firstWhere((m) => m.id == 'mem_vrishitha',
        orElse: () => members[5]);
    final amina = members.firstWhere((m) => m.id == 'mem_amina',
        orElse: () => members[6]);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Family Tree'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: AppTheme.textDark),
            tooltip: 'Edit Tree',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Tap any member card to view or edit.')),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.fullscreen_rounded, color: AppTheme.textDark),
            tooltip: 'Reset Zoom',
            onPressed: _resetZoom,
          ),
        ],
      ),
      body: InteractiveViewer(
        transformationController: _transController,
        boundaryMargin: const EdgeInsets.all(80),
        minScale: 0.5,
        maxScale: 2.5,
        child: Center(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // --- TIER 1: GRANDPARENTS ---
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildMemberNode(ibrahim),
                      _buildSpouseConnector(),
                      _buildMemberNode(fathima),
                    ],
                  ),

                  // Vertical Line down from Grandparents
                  _buildVerticalLine(height: 36),

                  // --- TIER 2: PARENTS ---
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildMemberNode(abdul),
                      _buildSpouseConnector(),
                      _buildMemberNode(asma),
                    ],
                  ),

                  // Vertical Line down from Parents
                  _buildVerticalLine(height: 36),

                  // Horizontal Branch Bar to 3 Children
                  Container(
                    width: 280,
                    height: 2,
                    color: AppTheme.primaryLight,
                  ),

                  // Vertical drops to each child
                  SizedBox(
                    width: 320,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildVerticalLine(height: 20),
                        _buildVerticalLine(height: 20),
                        _buildVerticalLine(height: 20),
                      ],
                    ),
                  ),

                  // --- TIER 3: SIBLINGS / CHILDREN ---
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildMemberNode(rashid),
                      const SizedBox(width: 14),
                      _buildMemberNode(vrishitha, isMe: true),
                      const SizedBox(width: 14),
                      _buildMemberNode(amina),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMemberNode(FamilyMember member, {bool isMe = false}) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MemberDetailScreen(member: member),
          ),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 100,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isMe ? AppTheme.primaryPurple : AppTheme.borderLight,
            width: isMe ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isMe
                  ? AppTheme.primaryPurple.withOpacity(0.18)
                  : AppTheme.primaryPurple.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: AppTheme.softLavender,
              backgroundImage: NetworkImage(member.avatarUrl),
              onBackgroundImageError: (_, __) {},
              child: member.avatarUrl.isEmpty
                  ? const Icon(Icons.person, color: AppTheme.primaryPurple)
                  : null,
            ),
            const SizedBox(height: 8),
            Text(
              member.fullName,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              isMe ? '${member.relationship} (Me)' : member.relationship,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: isMe ? AppTheme.primaryPurple : AppTheme.textGray,
                fontWeight: isMe ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpouseConnector() {
    return Container(
      width: 28,
      height: 2,
      color: AppTheme.primaryLight,
    );
  }

  Widget _buildVerticalLine({required double height}) {
    return Container(
      width: 2,
      height: height,
      color: AppTheme.primaryLight,
    );
  }
}

