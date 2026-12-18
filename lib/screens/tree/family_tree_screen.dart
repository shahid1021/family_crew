import 'dart:math' as math;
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
  static const double _nodeWidth = 108;
  static const double _nodeHeight = 114;
  static const double _spouseGap = 28;
  static const double _unitGap = 20;
  static const double _tierGap = 76;
  static const double _canvasPadding = 32;

  final TransformationController _transController = TransformationController();
  Size? _lastViewportSize;
  Size? _lastCanvasSize;

  void _fitToScreen() {
    final viewport = _lastViewportSize;
    final canvas = _lastCanvasSize;
    if (viewport == null ||
        canvas == null ||
        viewport.width <= 0 ||
        viewport.height <= 0 ||
        canvas.width <= 0 ||
        canvas.height <= 0) {
      return;
    }

    final scale = math
        .min(viewport.width / canvas.width, viewport.height / canvas.height)
        .clamp(0.2, 1.0);
    final dx = (viewport.width - canvas.width * scale) / 2;
    final dy = (viewport.height - canvas.height * scale) / 2;

    _transController.value = Matrix4.diagonal3Values(scale, scale, 1.0)
      ..setTranslationRaw(dx, dy, 0.0);
  }

  void _openAddMemberDialog({
    int? initialGeneration,
    List<String> initialParentIds = const [],
    String? initialSpouseId,
  }) {
    showDialog(
      context: context,
      builder: (_) => AddMemberDialog(
        initialGeneration: initialGeneration,
        initialParentIds: initialParentIds,
        initialSpouseId: initialSpouseId,
      ),
    );
  }

  Future<void> _openConnectLinesPicker(List<FamilyMember> members) async {
    if (members.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add at least 2 members to connect lines between them.'),
        ),
      );
      return;
    }

    final selected = await showModalBottomSheet<FamilyMember>(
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
                'Connect Lines for Member',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Pick a family member to connect their spouse or parents:',
                style: TextStyle(fontSize: 13, color: AppTheme.textGray),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: members.length,
                  itemBuilder: (_, idx) {
                    final m = members[idx];
                    return ListTile(
                      leading: const Icon(
                        Icons.link_rounded,
                        color: AppTheme.primaryPurple,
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

    if (selected == null || !mounted) return;
    await _showConnectLinesDialog(selected, members);
  }

  Future<void> _showConnectLinesDialog(
    FamilyMember member,
    List<FamilyMember> allMembers,
  ) async {
    final others = allMembers.where((m) => m.id != member.id).toList();
    int generation = member.generation;
    String? spouseId = others.any((m) => m.id == member.spouseId)
        ? member.spouseId
        : null;
    final selectedParents = member.parentIds
        .where((pid) => others.any((m) => m.id == pid))
        .toList();
    bool saving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text('Connect Lines: ${member.fullName}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: generation,
                  decoration: InputDecoration(
                    labelText: 'Tree Tier',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: -1,
                      child: Text('Top Tier (Root Couple)'),
                    ),
                    DropdownMenuItem(
                      value: 0,
                      child: Text('Parents Tier'),
                    ),
                    DropdownMenuItem(
                      value: 1,
                      child: Text('My Generation'),
                    ),
                    DropdownMenuItem(
                      value: 2,
                      child: Text('Children Tier'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => generation = v);
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String?>(
                  initialValue: spouseId,
                  decoration: InputDecoration(
                    labelText: 'Spouse / Partner Line',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('None'),
                    ),
                    ...others.map(
                      (m) => DropdownMenuItem<String?>(
                        value: m.id,
                        child: Text('${m.fullName} (${m.relationship})'),
                      ),
                    ),
                  ],
                  onChanged: (v) => setDialogState(() => spouseId = v),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Connect Parent Lines (up to 2):',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: others
                      .where((m) => m.id != spouseId)
                      .map((candidate) {
                    final isSelected = selectedParents.contains(candidate.id);
                    return FilterChip(
                      label: Text(
                        candidate.fullName,
                        style: const TextStyle(fontSize: 12),
                      ),
                      selected: isSelected,
                      selectedColor: AppTheme.softLavender,
                      checkmarkColor: AppTheme.primaryPurple,
                      onSelected: (checked) {
                        setDialogState(() {
                          if (checked) {
                            if (selectedParents.length >= 2) {
                              selectedParents.removeAt(0);
                            }
                            selectedParents.add(candidate.id);
                          } else {
                            selectedParents.remove(candidate.id);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      setDialogState(() => saving = true);
                      try {
                        await AppState().connectTreeMembers(
                          member: member,
                          generation: generation,
                          parentIds: selectedParents,
                          spouseId: spouseId,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                      } catch (error) {
                        if (ctx.mounted) {
                          setDialogState(() => saving = false);
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text('Save failed: $error')),
                          );
                        }
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Save Lines'),
            ),
          ],
        ),
      ),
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
        final isAdmin = appState.isAdmin;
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
              if (isAdmin) ...[
                IconButton(
                  icon: const Icon(
                    Icons.link_rounded,
                    color: AppTheme.primaryPurple,
                  ),
                  tooltip: 'Connect Tree Lines',
                  onPressed: () => _openConnectLinesPicker(members),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.person_add_alt_1_outlined,
                    color: AppTheme.primaryPurple,
                  ),
                  tooltip: 'Add Family Member',
                  onPressed: () => _openAddMemberDialog(),
                ),
              ] else
                IconButton(
                  icon: const Icon(
                    Icons.lock_outline_rounded,
                    color: AppTheme.textGray,
                  ),
                  tooltip: 'Unlock Admin Mode to edit tree',
                  onPressed: () => showAdminPinDialog(context),
                ),
              IconButton(
                icon: const Icon(
                  Icons.fit_screen_rounded,
                  color: AppTheme.textDark,
                ),
                tooltip: 'Fit Tree to Screen',
                onPressed: _fitToScreen,
              ),
            ],
          ),
          body: (members.isEmpty && !isAdmin)
              ? _buildMemberEmptyState()
              : _buildInteractiveTree(members, currentUserName, isAdmin),
        );
      },
    );
  }

  Widget _buildMemberEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppTheme.borderLight),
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
                'Family Tree Not Set Up Yet',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Ask your Family Admin to set up the family tree or unlock Admin Mode.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppTheme.textGray),
              ),
              const SizedBox(height: 22),
              ElevatedButton.icon(
                onPressed: () => showAdminPinDialog(context),
                icon: const Icon(Icons.lock_open_rounded),
                label: const Text('Unlock Admin Mode'),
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
    bool isAdmin,
  ) {
    final generationMap = <int, List<FamilyMember>>{};
    for (final m in members) {
      generationMap.putIfAbsent(m.generation, () => []).add(m);
    }

    // Ensure a top root tier (-1) exists when Admin is setting up the tree.
    if (isAdmin && !generationMap.containsKey(-1) && members.isEmpty) {
      generationMap[-1] = [];
    }

    final sortedTiers = generationMap.keys.toList()..sort();
    final topTier = sortedTiers.isNotEmpty ? sortedTiers.first : -1;
    final topMembers = generationMap[topTier] ?? [];

    // Build rows of visual units (a unit is either a member, spouse pair, or Admin placeholder).
    final tierLayouts = <_TierLayout>[];
    double maxRowWidth = 0;

    for (final tier in sortedTiers) {
      final tierMembers = generationMap[tier]!;
      final units = _pairSpouses(tierMembers);

      // Admin Setup: ensure the top row starts with 2 bubble slots.
      int emptyTopSlots = 0;
      if (isAdmin && tier == topTier && tierMembers.length < 2) {
        emptyTopSlots = 2 - tierMembers.length;
      }

      double rowWidth = 0;
      final itemCount = units.length + emptyTopSlots;
      for (int i = 0; i < units.length; i++) {
        rowWidth += units[i].length == 2
            ? (_nodeWidth * 2 + _spouseGap)
            : _nodeWidth;
      }
      rowWidth += emptyTopSlots * _nodeWidth;
      if (itemCount > 1) {
        rowWidth += (itemCount - 1) * _unitGap;
      }

      maxRowWidth = math.max(maxRowWidth, rowWidth);
      tierLayouts.add(
        _TierLayout(
          tier: tier,
          units: units,
          emptyTopSlots: emptyTopSlots,
          rowWidth: rowWidth,
        ),
      );
    }

    final adminControlsHeight = isAdmin ? 68.0 : 0.0;
    final canvasWidth = math.max(maxRowWidth + _canvasPadding * 2, 340.0);
    final canvasHeight = _canvasPadding * 2 +
        tierLayouts.length * _nodeHeight +
        math.max(0, tierLayouts.length - 1) * _tierGap +
        adminControlsHeight;

    // Calculate exact Rects for every rendered node.
    final nodeRects = <String, Rect>{};
    final positionedWidgets = <Widget>[];
    double currentY = _canvasPadding;

    for (int tIdx = 0; tIdx < tierLayouts.length; tIdx++) {
      final layout = tierLayouts[tIdx];
      double cursorX = (canvasWidth - layout.rowWidth) / 2;

      for (final unit in layout.units) {
        if (unit.length == 2) {
          final leftRect = Rect.fromLTWH(
            cursorX,
            currentY,
            _nodeWidth,
            _nodeHeight,
          );
          nodeRects[unit[0].id] = leftRect;
          positionedWidgets.add(
            Positioned.fromRect(
              rect: leftRect,
              child: _buildMemberNode(
                unit[0],
                allMembers: members,
                isAdmin: isAdmin,
                isMe: _isCurrentUserNode(unit[0], currentUserName),
              ),
            ),
          );

          final rightX = cursorX + _nodeWidth + _spouseGap;
          final rightRect = Rect.fromLTWH(
            rightX,
            currentY,
            _nodeWidth,
            _nodeHeight,
          );
          nodeRects[unit[1].id] = rightRect;
          positionedWidgets.add(
            Positioned.fromRect(
              rect: rightRect,
              child: _buildMemberNode(
                unit[1],
                allMembers: members,
                isAdmin: isAdmin,
                isMe: _isCurrentUserNode(unit[1], currentUserName),
              ),
            ),
          );

          cursorX += (_nodeWidth * 2 + _spouseGap) + _unitGap;
        } else {
          final rect = Rect.fromLTWH(
            cursorX,
            currentY,
            _nodeWidth,
            _nodeHeight,
          );
          nodeRects[unit[0].id] = rect;
          positionedWidgets.add(
            Positioned.fromRect(
              rect: rect,
              child: _buildMemberNode(
                unit[0],
                allMembers: members,
                isAdmin: isAdmin,
                isMe: _isCurrentUserNode(unit[0], currentUserName),
              ),
            ),
          );
          cursorX += _nodeWidth + _unitGap;
        }
      }

      // Render empty top-bubble slots for Admin setup.
      for (int s = 0; s < layout.emptyTopSlots; s++) {
        final slotRect = Rect.fromLTWH(
          cursorX,
          currentY,
          _nodeWidth,
          _nodeHeight,
        );
        final firstTopId =
            topMembers.isNotEmpty ? topMembers.first.id : null;
        positionedWidgets.add(
          Positioned.fromRect(
            rect: slotRect,
            child: _buildTopSlotBubble(
              label: topMembers.isEmpty && s == 0
                  ? 'Top Bubble 1'
                  : 'Top Bubble 2',
              onTap: () => _openAddMemberDialog(
                initialGeneration: topTier,
                initialSpouseId: s == 0 ? firstTopId : null,
              ),
            ),
          ),
        );
        cursorX += _nodeWidth + _unitGap;
      }

      // Under the top two bubbles, show Admin "+ Add Member" and "Connect Lines".
      if (isAdmin && tIdx == 0) {
        final barY = currentY + _nodeHeight + 14;
        positionedWidgets.add(
          Positioned(
            left: 16,
            right: 16,
            top: barY,
            child: Center(
              child: Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () => _openAddMemberDialog(
                      initialGeneration: topTier + 1,
                      initialParentIds:
                          topMembers.take(2).map((m) => m.id).toList(),
                    ),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add Member'),
                  ),
                  if (members.length >= 2)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryPurple,
                        side: const BorderSide(color: AppTheme.primaryPurple),
                        backgroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () => _openConnectLinesPicker(members),
                      icon: const Icon(Icons.link_rounded, size: 16),
                      label: const Text(
                        'Connect Lines',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
        currentY += adminControlsHeight;
      }

      currentY += _nodeHeight + _tierGap;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = Size(constraints.maxWidth, constraints.maxHeight);
        final canvas = Size(canvasWidth, canvasHeight);
        if (_lastViewportSize != viewport || _lastCanvasSize != canvas) {
          _lastViewportSize = viewport;
          _lastCanvasSize = canvas;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _fitToScreen();
          });
        }

        return InteractiveViewer(
          transformationController: _transController,
          constrained: false,
          boundaryMargin: const EdgeInsets.all(140),
          minScale: 0.2,
          maxScale: 2.5,
          child: SizedBox(
            width: canvasWidth,
            height: canvasHeight,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _FamilyLinesPainter(
                      members: members,
                      nodeRects: nodeRects,
                      color: AppTheme.primaryLight,
                    ),
                  ),
                ),
                ...positionedWidgets,
              ],
            ),
          ),
        );
      },
    );
  }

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

  bool _isCurrentUserNode(FamilyMember member, String? currentUserName) {
    if (member.relationship.trim().toLowerCase() == 'me') return true;
    if (currentUserName != null &&
        currentUserName.isNotEmpty &&
        member.fullName.trim().toLowerCase() == currentUserName) {
      return true;
    }
    return false;
  }

  Widget _buildTopSlotBubble({
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.softLavender.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: AppTheme.primaryPurple.withValues(alpha: 0.5),
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircleAvatar(
              radius: 22,
              backgroundColor: Colors.white,
              child: Icon(Icons.add, color: AppTheme.primaryPurple),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppTheme.primaryDark,
              ),
            ),
            const Text(
              'Tap to add',
              style: TextStyle(fontSize: 10, color: AppTheme.textGray),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMemberNode(
    FamilyMember member, {
    required List<FamilyMember> allMembers,
    required bool isAdmin,
    bool isMe = false,
  }) {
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
      child: Stack(
        children: [
          Container(
            width: _nodeWidth,
            height: _nodeHeight,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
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
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 23,
                  backgroundColor: AppTheme.softLavender,
                  backgroundImage:
                      hasAvatar ? NetworkImage(member.avatarUrl) : null,
                  onBackgroundImageError: hasAvatar ? (_, __) {} : null,
                  child: !hasAvatar
                      ? const Icon(Icons.person, color: AppTheme.primaryPurple)
                      : null,
                ),
                const SizedBox(height: 6),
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
          if (isAdmin)
            Positioned(
              top: 4,
              right: 4,
              child: InkWell(
                onTap: () => _showConnectLinesDialog(member, allMembers),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: AppTheme.softLavender,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.link_rounded,
                    size: 13,
                    color: AppTheme.primaryPurple,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TierLayout {
  final int tier;
  final List<List<FamilyMember>> units;
  final int emptyTopSlots;
  final double rowWidth;

  const _TierLayout({
    required this.tier,
    required this.units,
    required this.emptyTopSlots,
    required this.rowWidth,
  });
}

class _FamilyLinesPainter extends CustomPainter {
  final List<FamilyMember> members;
  final Map<String, Rect> nodeRects;
  final Color color;

  const _FamilyLinesPainter({
    required this.members,
    required this.nodeRects,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final drawnSpousePairs = <String>{};

    // 1. Draw spouse lines.
    for (final m in members) {
      final sid = m.spouseId;
      if (sid == null || sid.isEmpty) continue;
      final pairKey =
          m.id.compareTo(sid) < 0 ? '${m.id}::$sid' : '$sid::${m.id}';
      if (!drawnSpousePairs.add(pairKey)) continue;

      final r1 = nodeRects[m.id];
      final r2 = nodeRects[sid];
      if (r1 == null || r2 == null) continue;

      final left = r1.left < r2.left ? r1 : r2;
      final right = r1.left < r2.left ? r2 : r1;
      final y = (left.center.dy + right.center.dy) / 2;
      canvas.drawLine(
        Offset(left.right, y),
        Offset(right.left, y),
        paint,
      );
    }

    // 2. Draw parent -> child lines.
    for (final child in members) {
      final childRect = nodeRects[child.id];
      if (childRect == null || child.parentIds.isEmpty) continue;

      final parentRects = child.parentIds
          .map((pid) => nodeRects[pid])
          .whereType<Rect>()
          .toList();
      if (parentRects.isEmpty) continue;

      double startX;
      double startY;
      if (parentRects.length >= 2) {
        final p1 = parentRects[0];
        final p2 = parentRects[1];
        startX = (p1.center.dx + p2.center.dx) / 2;
        startY = (p1.center.dy + p2.center.dy) / 2;
      } else {
        startX = parentRects[0].center.dx;
        startY = parentRects[0].bottom;
      }

      final endX = childRect.center.dx;
      final endY = childRect.top;
      final branchY = endY - 22;

      final path = Path()
        ..moveTo(startX, startY)
        ..lineTo(startX, branchY)
        ..lineTo(endX, branchY)
        ..lineTo(endX, endY);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _FamilyLinesPainter oldDelegate) {
    return oldDelegate.members != members ||
        oldDelegate.nodeRects.length != nodeRects.length ||
        oldDelegate.color != color;
  }
}
