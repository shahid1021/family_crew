import 'package:flutter/material.dart';
import '../../models/family_member.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/photo_actions.dart';
import '../family/add_member_dialog.dart';
import '../family/member_detail_screen.dart';

class FamilyTreeScreen extends StatefulWidget {
  const FamilyTreeScreen({super.key});

  @override
  State<FamilyTreeScreen> createState() => _FamilyTreeScreenState();
}

class _FamilyTreeScreenState extends State<FamilyTreeScreen> {
  static const double _nodeWidth = 104;
  static const double _spouseGap = 24;
  static const double _unitGap = 16;

  final TransformationController _transController = TransformationController();

  void _resetZoom() {
    _transController.value = Matrix4.identity();
  }

  void _openAddMemberDialog() {
    showDialog(
      context: context,
      builder: (_) => const AddMemberDialog(),
    );
  }

  @override
  void dispose() {
    _transController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppState();

    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final members = appState.members;
        final currentUserName =
            appState.currentUser?.fullName.trim().toLowerCase();

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            title: const Text('Family Tree'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              if (appState.isAdmin)
                IconButton(
                  icon: const Icon(Icons.person_add_alt_1_outlined,
                      color: AppTheme.primaryPurple),
                  tooltip: 'Add Family Member',
                  onPressed: _openAddMemberDialog,
                )
              else
                IconButton(
                  icon: const Icon(Icons.lock_outline_rounded,
                      color: AppTheme.textGray),
                  tooltip: 'Unlock Admin Mode to add members',
                  onPressed: () => showAdminPinDialog(context),
                ),
              IconButton(
                icon: const Icon(Icons.fullscreen_rounded,
                    color: AppTheme.textDark),
                tooltip: 'Reset Zoom',
                onPressed: _resetZoom,
              ),
            ],
          ),
          body: members.isEmpty
              ? _buildEmptyState(appState.isAdmin)
              : _buildInteractiveTree(members, currentUserName),
        );
      },
    );
  }

  Widget _buildEmptyState(bool isAdmin) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppTheme.borderLight),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryPurple.withValues(alpha: 0.05),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: AppTheme.softLavender,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.account_tree_outlined,
                  size: 36,
                  color: AppTheme.primaryPurple,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'No Family Members Yet',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isAdmin
                    ? 'Add your parents, siblings, or relatives to see your interactive family tree.'
                    : 'Unlock Admin Mode to add family members to the tree.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppTheme.textGray),
              ),
              const SizedBox(height: 22),
              ElevatedButton.icon(
                onPressed: isAdmin
                    ? _openAddMemberDialog
                    : () => showAdminPinDialog(context),
                icon: Icon(isAdmin ? Icons.add : Icons.lock_open_rounded),
                label: Text(isAdmin ? 'Add First Member' : 'Unlock Admin Mode'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInteractiveTree(
    List<FamilyMember> members,
    String? currentUserName,
  ) {
    final generationMap = <int, List<FamilyMember>>{};
    for (final member in members) {
      generationMap.putIfAbsent(member.generation, () => []).add(member);
    }
    final sortedGenerations = generationMap.keys.toList()..sort();

    final tierWidgets = <Widget>[];
    for (int i = 0; i < sortedGenerations.length; i++) {
      final gen = sortedGenerations[i];
      final units = _pairSpouses(generationMap[gen]!);

      if (i > 0) {
        tierWidgets.add(_buildGenerationConnector(units));
      }

      tierWidgets.add(
        _buildGenerationRow(units, currentUserName),
      );
    }

    return InteractiveViewer(
      transformationController: _transController,
      boundaryMargin: const EdgeInsets.all(80),
      minScale: 0.4,
      maxScale: 2.5,
      child: Center(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...tierWidgets,
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Groups members within the same generation into single nodes or married pairs.
  List<List<FamilyMember>> _pairSpouses(List<FamilyMember> tierMembers) {
    final byId = {for (final m in tierMembers) m.id: m};
    final visited = <String>{};
    final units = <List<FamilyMember>>[];

    for (final member in tierMembers) {
      if (visited.contains(member.id)) continue;
      visited.add(member.id);

      final spouseId = member.spouseId;
      if (spouseId != null &&
          byId.containsKey(spouseId) &&
          !visited.contains(spouseId)) {
        visited.add(spouseId);
        units.add([member, byId[spouseId]!]);
      } else {
        units.add([member]);
      }
    }
    return units;
  }

  double _unitWidth(List<FamilyMember> unit) =>
      unit.length == 2 ? (_nodeWidth * 2 + _spouseGap) : _nodeWidth;

  double _tierTotalWidth(List<List<FamilyMember>> units) {
    if (units.isEmpty) return 0;
    double total = 0;
    for (int i = 0; i < units.length; i++) {
      total += _unitWidth(units[i]);
      if (i < units.length - 1) total += _unitGap;
    }
    return total;
  }

  Widget _buildGenerationRow(
    List<List<FamilyMember>> units,
    String? currentUserName,
  ) {
    final children = <Widget>[];
    for (int i = 0; i < units.length; i++) {
      final unit = units[i];
      if (unit.length == 2) {
        children.add(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildMemberNode(
                unit[0],
                isMe: _isCurrentUserNode(unit[0], currentUserName),
              ),
              _buildSpouseConnector(),
              _buildMemberNode(
                unit[1],
                isMe: _isCurrentUserNode(unit[1], currentUserName),
              ),
            ],
          ),
        );
      } else {
        children.add(
          _buildMemberNode(
            unit[0],
            isMe: _isCurrentUserNode(unit[0], currentUserName),
          ),
        );
      }

      if (i < units.length - 1) {
        children.add(const SizedBox(width: _unitGap));
      }
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }

  Widget _buildGenerationConnector(List<List<FamilyMember>> lowerUnits) {
    if (lowerUnits.length <= 1) {
      return _buildVerticalLine(height: 36);
    }

    final totalWidth = _tierTotalWidth(lowerUnits);
    final unitCenters = <double>[];
    double cursor = 0;
    for (int i = 0; i < lowerUnits.length; i++) {
      final w = _unitWidth(lowerUnits[i]);
      unitCenters.add(cursor + w / 2);
      cursor += w + _unitGap;
    }

    return SizedBox(
      width: totalWidth,
      height: 38,
      child: CustomPaint(
        painter: _BranchConnectorPainter(
          unitCenters: unitCenters,
          color: AppTheme.primaryLight,
        ),
      ),
    );
  }

  bool _isCurrentUserNode(FamilyMember member, String? currentUserName) {
    if (member.relationship.trim().toLowerCase() == 'me') return true;
    if (currentUserName != null &&
        currentUserName.isNotEmpty &&
        member.fullName.trim().toLowerCase() == currentUserName) {
      return true;
    }
    return false;
  }

  Widget _buildMemberNode(FamilyMember member, {bool isMe = false}) {
    final hasAvatar = member.avatarUrl.trim().isNotEmpty;
    final relationText = isMe && member.relationship.toLowerCase() != 'me'
        ? '${member.relationship} (Me)'
        : member.relationship;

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
        width: _nodeWidth,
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
                  ? AppTheme.primaryPurple.withValues(alpha: 0.18)
                  : AppTheme.primaryPurple.withValues(alpha: 0.04),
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
              backgroundImage:
                  hasAvatar ? NetworkImage(member.avatarUrl) : null,
              onBackgroundImageError: hasAvatar ? (_, __) {} : null,
              child: !hasAvatar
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
              relationText,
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
      width: _spouseGap,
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

class _BranchConnectorPainter extends CustomPainter {
  final List<double> unitCenters;
  final Color color;

  const _BranchConnectorPainter({
    required this.unitCenters,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (unitCenters.isEmpty) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final midY = size.height / 2;
    final topCenterX = size.width / 2;

    // Drop from upper tier center to horizontal branch bar.
    canvas.drawLine(Offset(topCenterX, 0), Offset(topCenterX, midY), paint);

    // Horizontal branch bar spanning first unit to last unit.
    canvas.drawLine(
      Offset(unitCenters.first, midY),
      Offset(unitCenters.last, midY),
      paint,
    );

    // Vertical drops down to each unit in the lower tier.
    for (final cx in unitCenters) {
      canvas.drawLine(Offset(cx, midY), Offset(cx, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BranchConnectorPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.unitCenters.length != unitCenters.length;
  }
}
