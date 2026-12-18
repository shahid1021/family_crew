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
  static const double _spouseGap = 24;
  static const double _unitGap = 24;
  static const double _tierGap = 76;
  static const double _canvasPadding = 28;

  final TransformationController _transController = TransformationController();

  void _fitToScreen() {
    _transController.value = Matrix4.identity();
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
    final byId = {for (final m in allMembers) m.id: m};
    int generation = member.generation;
    bool tierManuallyEdited = false;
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
                  key: ValueKey(generation),
                  initialValue: generation,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Tree Tier',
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
                      setDialogState(() {
                        generation = v;
                        tierManuallyEdited = true;
                      });
                    }
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String?>(
                  initialValue: spouseId,
                  isExpanded: true,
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
                          if (!tierManuallyEdited &&
                              selectedParents.isNotEmpty) {
                            final maxParentGen = selectedParents
                                .map((pid) => byId[pid]?.generation ?? 0)
                                .reduce(math.max);
                            generation = (maxParentGen + 1).clamp(-1, 2);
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
              : Column(
                  children: [
                    if (isAdmin) _buildAdminToolbar(members),
                    Expanded(
                      child: _buildInteractiveTree(
                        members,
                        currentUserName,
                        isAdmin,
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildAdminToolbar(List<FamilyMember> members) {
    final sorted = [...members]
      ..sort((a, b) => a.generation.compareTo(b.generation));
    final topTier = sorted.isNotEmpty ? sorted.first.generation : -1;
    final topParents = sorted
        .where((m) => m.generation == topTier)
        .take(2)
        .map((m) => m.id)
        .toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: AppTheme.borderLight.withValues(alpha: 0.8)),
        ),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () => _openAddMemberDialog(
              initialGeneration: topTier + 1,
              initialParentIds: topParents,
            ),
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Add Member', style: TextStyle(fontSize: 12)),
          ),
          if (members.length >= 2)
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primaryPurple,
                side: const BorderSide(color: AppTheme.primaryPurple),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: () => _openConnectLinesPicker(members),
              icon: const Icon(Icons.link_rounded, size: 16),
              label:
                  const Text('Connect Lines', style: TextStyle(fontSize: 12)),
            ),
        ],
      ),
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
    // Compute effective visual tier so linked children always sit directly 1 tier below their parents.
    final memberById = {for (final m in members) m.id: m};
    final effectiveTierById = <String, int>{
      for (final m in members) m.id: m.generation,
    };
    for (int pass = 0; pass < 4; pass++) {
      for (final m in members) {
        final validParents =
            m.parentIds.where((pid) => memberById.containsKey(pid)).toList();
        if (validParents.isNotEmpty) {
          final maxParentTier = validParents
              .map((pid) => effectiveTierById[pid] ?? 0)
              .reduce(math.max);
          effectiveTierById[m.id] = maxParentTier + 1;
        }
      }
      // Keep spouses aligned on the same tier.
      for (final m in members) {
        final sid = m.spouseId;
        if (sid != null && effectiveTierById.containsKey(sid)) {
          final aligned = math.max(
            effectiveTierById[m.id]!,
            effectiveTierById[sid]!,
          );
          effectiveTierById[m.id] = aligned;
          effectiveTierById[sid] = aligned;
        }
      }
    }

    final generationMap = <int, List<FamilyMember>>{};
    for (final m in members) {
      final tier = effectiveTierById[m.id] ?? m.generation;
      generationMap.putIfAbsent(tier, () => []).add(m);
    }

    // Ensure a top root tier (-1) exists when Admin is setting up an empty tree.
    if (isAdmin && !generationMap.containsKey(-1) && members.isEmpty) {
      generationMap[-1] = [];
    }

    final sortedTiers = generationMap.keys.toList()..sort();
    final tierIndexByGen = {
      for (int i = 0; i < sortedTiers.length; i++) sortedTiers[i]: i,
    };
    final topTier = sortedTiers.isNotEmpty ? sortedTiers.first : -1;
    final topMembers = generationMap[topTier] ?? [];

    // 1. Build units (single member or married couple) per tier.
    final allUnits = <_TreeUnit>[];
    final unitByMemberId = <String, _TreeUnit>{};
    final unitsByTier = <int, List<_TreeUnit>>{};

    for (final tier in sortedTiers) {
      final pairs = _pairSpouses(generationMap[tier]!);
      final tierUnits = <_TreeUnit>[];
      for (final pair in pairs) {
        final ownWidth = pair.length == 2
            ? (_nodeWidth * 2 + _spouseGap)
            : _nodeWidth;
        final unit = _TreeUnit(
          members: pair,
          tier: tier,
          ownWidth: ownWidth,
        );
        tierUnits.add(unit);
        allUnits.add(unit);
        for (final m in pair) {
          unitByMemberId[m.id] = unit;
        }
      }
      unitsByTier[tier] = tierUnits;
    }

    // 2. Attach each unit to its parent unit (so children sit directly beneath their parents).
    final rootUnits = <_TreeUnit>[];
    final unlinkedLowerUnitsByTier = <int, List<_TreeUnit>>{};

    for (final unit in allUnits) {
      _TreeUnit? parentUnit;
      for (final member in unit.members) {
        for (final pid in member.parentIds) {
          final candidate = unitByMemberId[pid];
          if (candidate != null && candidate != unit && candidate.tier < unit.tier) {
            parentUnit = candidate;
            break;
          }
        }
        if (parentUnit != null) break;
      }

      if (parentUnit != null) {
        parentUnit.children.add(unit);
      } else if (unit.tier == topTier) {
        rootUnits.add(unit);
      } else {
        unlinkedLowerUnitsByTier.putIfAbsent(unit.tier, () => []).add(unit);
      }
    }

    // 3. Compute subtree widths bottom-up.
    double computeSubtreeWidth(_TreeUnit unit) {
      if (unit.children.isEmpty) {
        unit.subtreeWidth = unit.ownWidth;
        return unit.subtreeWidth;
      }
      double childrenSum = 0;
      for (int i = 0; i < unit.children.length; i++) {
        childrenSum += computeSubtreeWidth(unit.children[i]);
        if (i < unit.children.length - 1) childrenSum += _unitGap;
      }
      unit.subtreeWidth = math.max(unit.ownWidth, childrenSum);
      return unit.subtreeWidth;
    }

    for (final root in rootUnits) {
      computeSubtreeWidth(root);
    }
    for (final tierList in unlinkedLowerUnitsByTier.values) {
      for (final orphan in tierList) {
        computeSubtreeWidth(orphan);
      }
    }

    // Handle empty top-bubble slots if Admin has < 2 top members.
    final int emptyTopSlots =
        (isAdmin && topMembers.length < 2) ? (2 - topMembers.length) : 0;

    double totalRootWidth = 0;
    for (int i = 0; i < rootUnits.length; i++) {
      totalRootWidth += rootUnits[i].subtreeWidth;
      if (i < rootUnits.length - 1) totalRootWidth += _unitGap;
    }
    if (emptyTopSlots > 0) {
      if (rootUnits.isNotEmpty) totalRootWidth += _unitGap;
      totalRootWidth += emptyTopSlots * _nodeWidth +
          math.max(0, emptyTopSlots - 1) * _unitGap;
    }

    double maxOrphanRowWidth = 0;
    for (final tierList in unlinkedLowerUnitsByTier.values) {
      double w = 0;
      for (int i = 0; i < tierList.length; i++) {
        w += tierList[i].subtreeWidth;
        if (i < tierList.length - 1) w += _unitGap;
      }
      maxOrphanRowWidth = math.max(maxOrphanRowWidth, w);
    }

    final double treeSpanWidth = math.max(totalRootWidth, maxOrphanRowWidth);
    final double canvasWidth = math.max(treeSpanWidth + _canvasPadding * 2, 340);
    final double canvasHeight = _canvasPadding * 2 +
        sortedTiers.length * _nodeHeight +
        math.max(0, sortedTiers.length - 1) * _tierGap;

    // 4. Assign exact Rects top-down so every child group sits centered beneath its own parents.
    final nodeRects = <String, Rect>{};
    final positionedWidgets = <Widget>[];

    void placeUnit(_TreeUnit unit, double startX) {
      final tierIdx = tierIndexByGen[unit.tier] ?? 0;
      final y = _canvasPadding + tierIdx * (_nodeHeight + _tierGap);
      final ownX = startX + (unit.subtreeWidth - unit.ownWidth) / 2;

      if (unit.members.length == 2) {
        final leftRect = Rect.fromLTWH(ownX, y, _nodeWidth, _nodeHeight);
        nodeRects[unit.members[0].id] = leftRect;
        positionedWidgets.add(
          Positioned.fromRect(
            rect: leftRect,
            child: _buildMemberNode(
              unit.members[0],
              allMembers: members,
              isAdmin: isAdmin,
              isMe: _isCurrentUserNode(unit.members[0], currentUserName),
            ),
          ),
        );

        final rightRect = Rect.fromLTWH(
          ownX + _nodeWidth + _spouseGap,
          y,
          _nodeWidth,
          _nodeHeight,
        );
        nodeRects[unit.members[1].id] = rightRect;
        positionedWidgets.add(
          Positioned.fromRect(
            rect: rightRect,
            child: _buildMemberNode(
              unit.members[1],
              allMembers: members,
              isAdmin: isAdmin,
              isMe: _isCurrentUserNode(unit.members[1], currentUserName),
            ),
          ),
        );
      } else {
        final rect = Rect.fromLTWH(ownX, y, _nodeWidth, _nodeHeight);
        nodeRects[unit.members[0].id] = rect;
        positionedWidgets.add(
          Positioned.fromRect(
            rect: rect,
            child: _buildMemberNode(
              unit.members[0],
              allMembers: members,
              isAdmin: isAdmin,
              isMe: _isCurrentUserNode(unit.members[0], currentUserName),
            ),
          ),
        );
      }

      if (unit.children.isNotEmpty) {
        double childrenTotalW = 0;
        for (int i = 0; i < unit.children.length; i++) {
          childrenTotalW += unit.children[i].subtreeWidth;
          if (i < unit.children.length - 1) childrenTotalW += _unitGap;
        }
        double childCursorX = startX + (unit.subtreeWidth - childrenTotalW) / 2;
        for (final child in unit.children) {
          placeUnit(child, childCursorX);
          childCursorX += child.subtreeWidth + _unitGap;
        }
      }
    }

    double rootCursorX = (canvasWidth - totalRootWidth) / 2;
    for (final root in rootUnits) {
      placeUnit(root, rootCursorX);
      rootCursorX += root.subtreeWidth + _unitGap;
    }

    // Place empty top bubble slots if Admin is setting up top 2 bubbles.
    if (emptyTopSlots > 0) {
      const topY = _canvasPadding;
      final firstTopId = topMembers.isNotEmpty ? topMembers.first.id : null;
      for (int s = 0; s < emptyTopSlots; s++) {
        final slotRect = Rect.fromLTWH(
          rootCursorX,
          topY,
          _nodeWidth,
          _nodeHeight,
        );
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
        rootCursorX += _nodeWidth + _unitGap;
      }
    }

    // Place any unlinked lower-tier members without ever overlapping existing cards on that row.
    for (final entry in unlinkedLowerUnitsByTier.entries) {
      final tierIdx = tierIndexByGen[entry.key] ?? 0;
      final rowY = _canvasPadding + tierIdx * (_nodeHeight + _tierGap);
      final list = entry.value;

      double rowW = 0;
      for (int i = 0; i < list.length; i++) {
        rowW += list[i].subtreeWidth;
        if (i < list.length - 1) rowW += _unitGap;
      }

      // Start centered unless that collides with already-placed nodes in the same row.
      double orphanX = (canvasWidth - rowW) / 2;
      final existingInRow = nodeRects.values
          .where((r) => (r.top - rowY).abs() < 1.0)
          .toList();
      final proposedSpan = Rect.fromLTWH(orphanX, rowY, rowW, _nodeHeight);
      final hasOverlap = existingInRow.any((r) => r.overlaps(proposedSpan));
      if (hasOverlap && existingInRow.isNotEmpty) {
        final maxRight =
            existingInRow.map((r) => r.right).reduce(math.max);
        orphanX = maxRight + _unitGap;
      }

      for (final orphan in list) {
        placeUnit(orphan, orphanX);
        orphanX += orphan.subtreeWidth + _unitGap;
      }
    }

    // Expand canvasWidth if any orphan row shifted past the initial right edge.
    double finalCanvasWidth = canvasWidth;
    if (nodeRects.isNotEmpty) {
      final maxNodeRight =
          nodeRects.values.map((r) => r.right).reduce(math.max);
      finalCanvasWidth = math.max(finalCanvasWidth, maxNodeRight + _canvasPadding);
    }

    return InteractiveViewer(
      transformationController: _transController,
      boundaryMargin: EdgeInsets.zero,
      minScale: 1.0,
      maxScale: 4.0,
      child: SizedBox.expand(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: SizedBox(
              width: finalCanvasWidth,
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
          ),
        ),
      ),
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

class _TreeUnit {
  final List<FamilyMember> members;
  final int tier;
  final double ownWidth;
  final List<_TreeUnit> children = [];
  double subtreeWidth = 0;

  _TreeUnit({
    required this.members,
    required this.tier,
    required this.ownWidth,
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
    final spousePaint = Paint()
      ..color = color
      ..strokeWidth = 2.4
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
        spousePaint,
      );
    }

    // 2. Group children by their exact parent set so each couple draws one clean branch tree.
    final childrenByParentKey = <String, List<FamilyMember>>{};
    final parentIdsByKey = <String, List<String>>{};

    for (final child in members) {
      if (!nodeRects.containsKey(child.id) || child.parentIds.isEmpty) continue;
      final validParents = child.parentIds
          .where((pid) => nodeRects.containsKey(pid))
          .toList()
        ..sort();
      if (validParents.isEmpty) continue;
      final key = validParents.join('::');
      childrenByParentKey.putIfAbsent(key, () => []).add(child);
      parentIdsByKey[key] = validParents;
    }

    final laneColors = [
      color,
      AppTheme.primaryPurple.withValues(alpha: 0.75),
      const Color(0xFF4DB6AC),
      const Color(0xFF7986CB),
    ];

    int laneIdx = 0;
    for (final entry in childrenByParentKey.entries) {
      final key = entry.key;
      final kids = entry.value;
      final pIds = parentIdsByKey[key]!;
      final parentRects = pIds.map((pid) => nodeRects[pid]!).toList();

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

      final kidRects = kids.map((k) => nodeRects[k.id]!).toList();
      final minChildX = kidRects.map((r) => r.center.dx).reduce(math.min);
      final maxChildX = kidRects.map((r) => r.center.dx).reduce(math.max);
      final minChildTop = kidRects.map((r) => r.top).reduce(math.min);

      // Give each parent group its own vertical lane offset so lines never merge.
      final laneOffset = (laneIdx % 3) * 8.0;
      final branchY = minChildTop - 18 - laneOffset;

      final branchPaint = Paint()
        ..color = laneColors[laneIdx % laneColors.length]
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      // Vertical trunk from parents to branch bar.
      canvas.drawLine(Offset(startX, startY), Offset(startX, branchY), branchPaint);

      // Horizontal bar across this couple's own children (and parent trunk X if outside).
      final barLeft = math.min(startX, minChildX);
      final barRight = math.max(startX, maxChildX);
      if ((barRight - barLeft).abs() > 0.5) {
        canvas.drawLine(Offset(barLeft, branchY), Offset(barRight, branchY), branchPaint);
      }

      // Vertical drop to each child.
      for (final kr in kidRects) {
        canvas.drawLine(
          Offset(kr.center.dx, branchY),
          Offset(kr.center.dx, kr.top),
          branchPaint,
        );
      }

      laneIdx++;
    }
  }

  @override
  bool shouldRepaint(covariant _FamilyLinesPainter oldDelegate) {
    return oldDelegate.members != members ||
        oldDelegate.nodeRects.length != nodeRects.length ||
        oldDelegate.color != color;
  }
}
