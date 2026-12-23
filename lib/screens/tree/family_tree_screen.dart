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
  static const double _nodeWidth = 86;
  static const double _nodeHeight = 96;
  static const double _spouseGap = 10;
  static const double _unitGap = 18;
  static const double _childGap = 8;
  static const double _childRowGap = 14;
  static const double _branchRowGap = 54;
  static const double _centerTrunkGap = 38;
  static const double _tierGap = 48;
  static const double _canvasSidePad = 56;
  static const double _canopyTopPad = 68;
  static const double _trunkBottomPad = 148;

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

    // 3. Measure each unit's subtree compactly so wide families form a tall, balanced tree.
    List<List<_TreeUnit>> buildChildRows(_TreeUnit unit) {
      final kids = unit.children;
      if (kids.isEmpty) return const [];

      final allLeafSingles = kids.every(
        (c) => c.children.isEmpty && c.members.length == 1,
      );

      // Wrap 3+ single children of a couple into compact rows of 2 (e.g. 2 + 1 triangle).
      if (allLeafSingles && kids.length >= 3) {
        final rows = <List<_TreeUnit>>[];
        for (int i = 0; i < kids.length; i += 2) {
          rows.add(kids.sublist(i, math.min(i + 2, kids.length)));
        }
        return rows;
      }

      // Split large branch groups (4+ child units) into 2 balanced canopy rows:
      // fewer on top, more on bottom -> classic rounded oak tree silhouette.
      if (kids.length >= 4) {
        final topCount = kids.length ~/ 2;
        return [
          kids.sublist(0, topCount),
          kids.sublist(topCount),
        ];
      }

      return [kids];
    }

    double rowGapFor(_TreeUnit unit, List<_TreeUnit> row, bool isSplitRow) {
      if (row.length <= 1) return 0;
      if (isSplitRow && row.length == 2) return _centerTrunkGap;
      final allLeafSingles =
          row.every((c) => c.children.isEmpty && c.members.length == 1);
      return allLeafSingles ? _childGap : _unitGap;
    }

    double rowWidthOf(List<_TreeUnit> row, double gap) {
      double w = 0;
      for (int i = 0; i < row.length; i++) {
        w += row[i].subtreeWidth;
        if (i < row.length - 1) w += gap;
      }
      return w;
    }

    double rowMaxHeightOf(List<_TreeUnit> row) {
      double h = 0;
      for (final c in row) {
        h = math.max(h, c.subtreeHeight);
      }
      return h;
    }

    void measureSubtree(_TreeUnit unit) {
      if (unit.children.isEmpty) {
        unit.childRows = const [];
        unit.subtreeWidth = unit.ownWidth;
        unit.subtreeHeight = _nodeHeight;
        return;
      }

      for (final child in unit.children) {
        measureSubtree(child);
      }

      final rows = buildChildRows(unit);
      unit.childRows = rows;
      final isSplitBranch = rows.length == 2 &&
          !unit.children.every(
            (c) => c.children.isEmpty && c.members.length == 1,
          );
      unit.isSplitBranch = isSplitBranch;

      double maxRowW = 0;
      double totalChildrenH = 0;
      for (int r = 0; r < rows.length; r++) {
        final row = rows[r];
        final gap = rowGapFor(unit, row, isSplitBranch && r == 0);
        maxRowW = math.max(maxRowW, rowWidthOf(row, gap));
        totalChildrenH += rowMaxHeightOf(row);
        if (r < rows.length - 1) {
          totalChildrenH += isSplitBranch ? _branchRowGap : _childRowGap;
        }
      }

      unit.subtreeWidth = math.max(unit.ownWidth, maxRowW);
      unit.subtreeHeight = _nodeHeight + _tierGap + totalChildrenH;
    }

    for (final root in rootUnits) {
      measureSubtree(root);
    }
    for (final tierList in unlinkedLowerUnitsByTier.values) {
      for (final orphan in tierList) {
        measureSubtree(orphan);
      }
    }

    // Handle empty top-bubble slots if Admin has < 2 top members.
    final int emptyTopSlots =
        (isAdmin && topMembers.length < 2) ? (2 - topMembers.length) : 0;

    double totalRootWidth = 0;
    double maxRootHeight = 0;
    for (int i = 0; i < rootUnits.length; i++) {
      totalRootWidth += rootUnits[i].subtreeWidth;
      maxRootHeight = math.max(maxRootHeight, rootUnits[i].subtreeHeight);
      if (i < rootUnits.length - 1) totalRootWidth += _unitGap;
    }
    if (emptyTopSlots > 0) {
      if (rootUnits.isNotEmpty) totalRootWidth += _unitGap;
      totalRootWidth += emptyTopSlots * _nodeWidth +
          math.max(0, emptyTopSlots - 1) * _unitGap;
      maxRootHeight = math.max(maxRootHeight, _nodeHeight);
    }

    // Group unlinked lower-tier units into compact rows of at most 3 units wide.
    final orphanUnits = unlinkedLowerUnitsByTier.values
        .expand((list) => list)
        .toList();
    final orphanRows = <List<_TreeUnit>>[];
    for (int i = 0; i < orphanUnits.length; i += 3) {
      orphanRows.add(
        orphanUnits.sublist(i, math.min(i + 3, orphanUnits.length)),
      );
    }

    double maxOrphanRowWidth = 0;
    double totalOrphanHeight = 0;
    for (int r = 0; r < orphanRows.length; r++) {
      final row = orphanRows[r];
      maxOrphanRowWidth = math.max(maxOrphanRowWidth, rowWidthOf(row, _unitGap));
      totalOrphanHeight += rowMaxHeightOf(row);
      if (r < orphanRows.length - 1) totalOrphanHeight += _childRowGap;
    }

    final double treeSpanWidth = math.max(totalRootWidth, maxOrphanRowWidth);
    final double canvasWidth = math.max(treeSpanWidth + _canvasSidePad * 2, 380);
    final double totalOrphanBlockH =
        orphanRows.isNotEmpty ? (_tierGap + totalOrphanHeight) : 0;
    final double canvasHeight =
        _canopyTopPad + maxRootHeight + totalOrphanBlockH + _trunkBottomPad;

    // 4. Assign exact Rects top-down using each unit's measured subtreeWidth/Height.
    final nodeRects = <String, Rect>{};
    final positionedWidgets = <Widget>[];
    final splitTrunkNodes = <String>{};

    void placeUnit(_TreeUnit unit, double startX, double y) {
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

      if (unit.childRows.isNotEmpty) {
        if (unit.isSplitBranch) {
          for (final m in unit.members) {
            splitTrunkNodes.add(m.id);
          }
        }
        double cursorY = y + _nodeHeight + _tierGap;
        for (int r = 0; r < unit.childRows.length; r++) {
          final row = unit.childRows[r];
          final gap = rowGapFor(unit, row, unit.isSplitBranch && r == 0);
          final rowW = rowWidthOf(row, gap);
          double childCursorX = startX + (unit.subtreeWidth - rowW) / 2;
          for (final child in row) {
            placeUnit(child, childCursorX, cursorY);
            childCursorX += child.subtreeWidth + gap;
          }
          cursorY += rowMaxHeightOf(row) +
              (unit.isSplitBranch ? _branchRowGap : _childRowGap);
        }
      }
    }

    double rootCursorX = (canvasWidth - totalRootWidth) / 2;
    for (final root in rootUnits) {
      placeUnit(root, rootCursorX, _canopyTopPad);
      rootCursorX += root.subtreeWidth + _unitGap;
    }

    // Place empty top bubble slots if Admin is setting up top 2 bubbles.
    if (emptyTopSlots > 0) {
      const topY = _canopyTopPad;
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

    // Place any unlinked lower-tier members cleanly below the main tree in compact centered rows.
    if (orphanRows.isNotEmpty) {
      double orphanY = _canopyTopPad + maxRootHeight + _tierGap;
      for (final row in orphanRows) {
        final rowW = rowWidthOf(row, _unitGap);
        double orphanX = (canvasWidth - rowW) / 2;
        for (final orphan in row) {
          placeUnit(orphan, orphanX, orphanY);
          orphanX += orphan.subtreeWidth + _unitGap;
        }
        orphanY += rowMaxHeightOf(row) + _childRowGap;
      }
    }

    // Expand canvasWidth/Height strictly if any node lies close to the edge.
    double finalCanvasWidth = canvasWidth;
    double finalCanvasHeight = canvasHeight;
    if (nodeRects.isNotEmpty) {
      final maxNodeRight =
          nodeRects.values.map((r) => r.right).reduce(math.max);
      final maxNodeBottom =
          nodeRects.values.map((r) => r.bottom).reduce(math.max);
      finalCanvasWidth =
          math.max(finalCanvasWidth, maxNodeRight + _canvasSidePad);
      finalCanvasHeight =
          math.max(finalCanvasHeight, maxNodeBottom + _trunkBottomPad);
    }

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFEDF6FF),
            Color(0xFFF6FBEF),
            Color(0xFFE0F1DC),
          ],
          stops: [0.0, 0.58, 1.0],
        ),
      ),
      child: InteractiveViewer(
        transformationController: _transController,
        boundaryMargin: EdgeInsets.zero,
        minScale: 1.0,
        maxScale: 4.0,
        child: SizedBox.expand(
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.center,
              child: SizedBox(
                width: finalCanvasWidth,
                height: finalCanvasHeight,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _OrganicTreePainter(
                          nodeRects: nodeRects,
                          canopyTopPad: _canopyTopPad,
                          trunkBottomPad: _trunkBottomPad,
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _FamilyLinesPainter(
                          members: members,
                          nodeRects: nodeRects,
                          splitTrunkNodes: splitTrunkNodes,
                          color: const Color(0xFF6D4C41),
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
    if (currentUserName != null && currentUserName.isNotEmpty) {
      return member.fullName.trim().toLowerCase() == currentUserName;
    }
    return member.relationship.trim().toLowerCase() == 'me';
  }

  Widget _buildTopSlotBubble({
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFF5D9959),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF2E5A2B).withValues(alpha: 0.14),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.add_rounded,
              color: Color(0xFF3E7A3A),
              size: 28,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF81B677).withValues(alpha: 0.6),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2E5A2B),
                  ),
                ),
                const Text(
                  'Tap to add',
                  style: TextStyle(fontSize: 9, color: AppTheme.textGray),
                ),
              ],
            ),
          ),
        ],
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
    final relationText =
        isMe ? '${member.relationship} (You)' : member.relationship;

    final ringColor =
        isMe ? AppTheme.primaryPurple : const Color(0xFF66A65D);

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MemberDetailScreen(member: member),
          ),
        );
      },
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        width: _nodeWidth,
        height: _nodeHeight,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Circular leaf-framed portrait bubble
                Container(
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(
                      color: ringColor,
                      width: isMe ? 2.6 : 1.8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isMe
                            ? AppTheme.primaryPurple.withValues(alpha: 0.30)
                            : const Color(0xFF2E522B).withValues(alpha: 0.18),
                        blurRadius: isMe ? 10 : 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: CircleAvatar(
                    radius: 20,
                    backgroundColor: isMe
                        ? AppTheme.softLavender
                        : const Color(0xFFEAF5E6),
                    backgroundImage:
                        hasAvatar ? NetworkImage(member.avatarUrl) : null,
                    onBackgroundImageError: hasAvatar ? (_, __) {} : null,
                    child: !hasAvatar
                        ? Icon(
                            Icons.person_rounded,
                            size: 22,
                            color: isMe
                                ? AppTheme.primaryPurple
                                : const Color(0xFF4F8748),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 2),
                // Compact rounded name & relation pill
                Container(
                  constraints: const BoxConstraints(maxWidth: _nodeWidth - 2),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: isMe
                        ? const Color(0xFFF6F2FF)
                        : Colors.white.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isMe
                          ? AppTheme.primaryPurple.withValues(alpha: 0.7)
                          : const Color(0xFFB5D6AD),
                      width: isMe ? 1.3 : 1.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 3,
                        offset: const Offset(0, 1.5),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        member.fullName,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textDark,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        relationText,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 8.2,
                          height: 1.1,
                          color: isMe
                              ? AppTheme.primaryPurple
                              : const Color(0xFF536851),
                          fontWeight:
                              isMe ? FontWeight.bold : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (isAdmin)
              Positioned(
                top: 0,
                right: 10,
                child: InkWell(
                  onTap: () => _showConnectLinesDialog(member, allMembers),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppTheme.primaryPurple.withValues(alpha: 0.45),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 3,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.link_rounded,
                      size: 11,
                      color: AppTheme.primaryPurple,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TreeUnit {
  final List<FamilyMember> members;
  final int tier;
  final double ownWidth;
  final List<_TreeUnit> children = [];
  List<List<_TreeUnit>> childRows = const [];
  bool isSplitBranch = false;
  double subtreeWidth = 0;
  double subtreeHeight = 0;

  _TreeUnit({
    required this.members,
    required this.tier,
    required this.ownWidth,
  });
}

class _OrganicTreePainter extends CustomPainter {
  final Map<String, Rect> nodeRects;
  final double canopyTopPad;
  final double trunkBottomPad;

  const _OrganicTreePainter({
    required this.nodeRects,
    required this.canopyTopPad,
    required this.trunkBottomPad,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final groundY = size.height - 28;

    // 1. Compute canopy bounds around all nodes (or fallback center area).
    double minX = centerX - 150;
    double maxX = centerX + 150;
    double minY = canopyTopPad;
    double maxY = size.height - trunkBottomPad;

    if (nodeRects.isNotEmpty) {
      minX = nodeRects.values.map((r) => r.left).reduce(math.min);
      maxX = nodeRects.values.map((r) => r.right).reduce(math.max);
      minY = nodeRects.values.map((r) => r.top).reduce(math.min);
      maxY = nodeRects.values.map((r) => r.bottom).reduce(math.max);
    }

    final canopyCenterX = (minX + maxX) / 2;
    final canopyCenterY = (minY + maxY) / 2 - 6;
    final spanW = math.max(maxX - minX, 240.0);
    final spanH = math.max(maxY - minY, 180.0);
    final rx = spanW * 0.56 + 44;
    final ry = spanH * 0.55 + 48;

    // 2. Sculpted wooden trunk & roots rising up from the grassy hill.
    final trunkTopY = canopyCenterY + ry * 0.08;
    final trunkBaseHalfW = math.min(math.max(spanW * 0.065, 34.0), 66.0);
    final trunkTopHalfW = trunkBaseHalfW * 0.34;

    final trunkPath = Path()
      // Left root curve
      ..moveTo(canopyCenterX - trunkBaseHalfW * 2.1, groundY + 10)
      ..quadraticBezierTo(
        canopyCenterX - trunkBaseHalfW * 1.15,
        groundY - 12,
        canopyCenterX - trunkBaseHalfW,
        groundY - 46,
      )
      // Left trunk taper
      ..cubicTo(
        canopyCenterX - trunkBaseHalfW * 0.72,
        maxY + 26,
        canopyCenterX - trunkTopHalfW * 1.2,
        maxY - 40,
        canopyCenterX - trunkTopHalfW,
        trunkTopY,
      )
      // Top inside canopy fork
      ..lineTo(canopyCenterX + trunkTopHalfW, trunkTopY)
      // Right trunk taper
      ..cubicTo(
        canopyCenterX + trunkTopHalfW * 1.2,
        maxY - 40,
        canopyCenterX + trunkBaseHalfW * 0.72,
        maxY + 26,
        canopyCenterX + trunkBaseHalfW,
        groundY - 46,
      )
      // Right root curve
      ..quadraticBezierTo(
        canopyCenterX + trunkBaseHalfW * 1.15,
        groundY - 12,
        canopyCenterX + trunkBaseHalfW * 2.1,
        groundY + 10,
      )
      ..close();

    final trunkPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Color(0xFF6B472E),
          Color(0xFF8C623F),
          Color(0xFF9F7550),
          Color(0xFF6E4B32),
        ],
        stops: [0.0, 0.35, 0.62, 1.0],
      ).createShader(
        Rect.fromLTRB(
          canopyCenterX - trunkBaseHalfW * 2.2,
          trunkTopY,
          canopyCenterX + trunkBaseHalfW * 2.2,
          groundY + 10,
        ),
      );

    canvas.drawPath(trunkPath, trunkPaint);

    // Subtle spreading limb silhouettes entering the canopy
    final limbPaint = Paint()
      ..color = const Color(0xFF7D5636).withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    limbPaint.strokeWidth = math.max(10.0, trunkTopHalfW * 0.75);
    final leftLimb = Path()
      ..moveTo(canopyCenterX - trunkTopHalfW * 0.35, maxY + 8)
      ..quadraticBezierTo(
        canopyCenterX - spanW * 0.16,
        canopyCenterY + ry * 0.28,
        canopyCenterX - spanW * 0.34,
        canopyCenterY + ry * 0.05,
      );
    final rightLimb = Path()
      ..moveTo(canopyCenterX + trunkTopHalfW * 0.35, maxY + 8)
      ..quadraticBezierTo(
        canopyCenterX + spanW * 0.16,
        canopyCenterY + ry * 0.28,
        canopyCenterX + spanW * 0.34,
        canopyCenterY + ry * 0.05,
      );
    canvas.drawPath(leftLimb, limbPaint);
    canvas.drawPath(rightLimb, limbPaint);

    // Bark texture lines
    final barkPaint = Paint()
      ..color = const Color(0xFF4E3320).withValues(alpha: 0.28)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (final factor in [-0.45, -0.1, 0.28]) {
      final bx = canopyCenterX + trunkBaseHalfW * factor;
      final barkPath = Path()
        ..moveTo(bx, groundY - 6)
        ..quadraticBezierTo(
          bx + (factor * 8),
          (groundY + maxY) / 2,
          canopyCenterX + trunkTopHalfW * factor * 0.8,
          maxY + 10,
        );
      canvas.drawPath(barkPath, barkPaint);
    }

    // 3. Soft lush leaf canopy behind all members (3 layered botanical tones).
    _drawCanopyLayer(
      canvas,
      center: Offset(canopyCenterX, canopyCenterY + 6),
      rx: rx * 1.03,
      ry: ry * 1.02,
      color: const Color(0xFF7CB06C).withValues(alpha: 0.42),
      lobeCount: 16,
    );
    _drawCanopyLayer(
      canvas,
      center: Offset(canopyCenterX, canopyCenterY),
      rx: rx * 0.96,
      ry: ry * 0.95,
      color: const Color(0xFF9ED082).withValues(alpha: 0.48),
      lobeCount: 14,
      phaseOffset: 0.22,
    );
    _drawCanopyLayer(
      canvas,
      center: Offset(canopyCenterX - rx * 0.06, canopyCenterY - ry * 0.08),
      rx: rx * 0.80,
      ry: ry * 0.78,
      color: const Color(0xFFC8E7A6).withValues(alpha: 0.45),
      lobeCount: 12,
      phaseOffset: 0.5,
    );

    // Individual soft leafy tufts framing the outer crown
    final tuftPaint = Paint()
      ..color = const Color(0xFF6FA75E).withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < 12; i++) {
      final angle = -math.pi + (i / 11) * math.pi;
      final lx = canopyCenterX + math.cos(angle) * (rx * 0.98);
      final ly = canopyCenterY + math.sin(angle) * (ry * 0.94);
      _drawLeaf(canvas, Offset(lx, ly), 16, angle + 0.35, tuftPaint);
    }

    // Subtle floating leaf accents
    final accentLeafPaint = Paint()
      ..color = const Color(0xFF7BB868).withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;
    _drawLeaf(
      canvas,
      Offset(canopyCenterX - rx * 0.72, groundY - 56),
      10,
      -0.6,
      accentLeafPaint,
    );
    _drawLeaf(
      canvas,
      Offset(canopyCenterX + rx * 0.68, groundY - 72),
      11,
      0.5,
      accentLeafPaint,
    );

    // 4. Layered grassy meadow hills at the base
    final backHill = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, groundY + 4)
      ..quadraticBezierTo(size.width * 0.25, groundY - 24, size.width * 0.5, groundY - 8)
      ..quadraticBezierTo(size.width * 0.78, groundY - 26, size.width, groundY + 2)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      backHill,
      Paint()..color = const Color(0xFF9AC981).withValues(alpha: 0.65),
    );

    final frontHill = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, groundY + 12)
      ..quadraticBezierTo(
        size.width * 0.5,
        groundY - 14,
        size.width,
        groundY + 12,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      frontHill,
      Paint()..color = const Color(0xFF7BB567).withValues(alpha: 0.75),
    );

    // Ground contact shadow right beneath trunk roots
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(canopyCenterX, groundY + 8),
        width: trunkBaseHalfW * 4.5,
        height: 18,
      ),
      Paint()..color = const Color(0xFF3E6833).withValues(alpha: 0.22),
    );
  }

  void _drawCanopyLayer(
    Canvas canvas, {
    required Offset center,
    required double rx,
    required double ry,
    required Color color,
    required int lobeCount,
    double phaseOffset = 0,
  }) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // Base soft ellipse filling interior cleanly.
    canvas.drawOval(
      Rect.fromCenter(center: center, width: rx * 1.72, height: ry * 1.66),
      paint,
    );

    // Scalloped cloud puffs around the perimeter for a lush tree silhouette.
    for (int i = 0; i < lobeCount; i++) {
      final angle = (i / lobeCount) * math.pi * 2 + phaseOffset;
      final wobble = (i.isEven ? 1.0 : 0.90);
      final px = center.dx + math.cos(angle) * rx * 0.74 * wobble;
      final py = center.dy + math.sin(angle) * ry * 0.72 * wobble;
      final puffR = math.min(rx, ry) * (i.isEven ? 0.34 : 0.29);
      canvas.drawCircle(Offset(px, py), puffR, paint);
    }
  }

  void _drawLeaf(
    Canvas canvas,
    Offset center,
    double length,
    double angle,
    Paint paint,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final w = length * 0.45;
    final path = Path()
      ..moveTo(-length / 2, 0)
      ..quadraticBezierTo(0, -w, length / 2, 0)
      ..quadraticBezierTo(0, w, -length / 2, 0)
      ..close();
    canvas.drawPath(path, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OrganicTreePainter oldDelegate) {
    return oldDelegate.nodeRects.length != nodeRects.length ||
        oldDelegate.canopyTopPad != canopyTopPad ||
        oldDelegate.trunkBottomPad != trunkBottomPad;
  }
}

class _FamilyLinesPainter extends CustomPainter {
  final List<FamilyMember> members;
  final Map<String, Rect> nodeRects;
  final Set<String>? splitTrunkNodes;
  final Color color;

  const _FamilyLinesPainter({
    required this.members,
    required this.nodeRects,
    this.splitTrunkNodes,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final spousePaint = Paint()
      ..color = const Color(0xFF7D5A44)
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final drawnSpousePairs = <String>{};

    // 1. Draw gently curved vine connectors between spouses with a blossom dot.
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
      final y = left.top + 26;
      final startX = left.center.dx + 22;
      final endX = right.center.dx - 22;
      final midX = (startX + endX) / 2;

      final vine = Path()
        ..moveTo(startX, y)
        ..quadraticBezierTo(midX, y + 5, endX, y);
      canvas.drawPath(vine, spousePaint);

      // Small decorative blossom/heart node between spouses.
      canvas.drawCircle(
        Offset(midX, y + 2.5),
        4.5,
        Paint()..color = const Color(0xFFE57399),
      );
      canvas.drawCircle(
        Offset(midX, y + 2.5),
        4.5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }

    // 2. Group children by their exact parent set and draw organic Bézier branches.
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

    final branchColors = [
      const Color(0xFF7B5439), // warm wood
      const Color(0xFF4A7C59), // forest sage
      const Color(0xFF6B5B8E), // plum bark
      const Color(0xFF3E7A7C), // deep botanical teal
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
        startY = math.max(p1.top + 30, (p1.bottom + p2.bottom) / 2 - 4);
      } else {
        startX = parentRects[0].center.dx;
        startY = parentRects[0].bottom - 4;
      }

      final isSplitParent =
          splitTrunkNodes != null && pIds.any(splitTrunkNodes!.contains);
      final branchColor = branchColors[laneIdx % branchColors.length];
      final mainBranchPaint = Paint()
        ..color = branchColor.withValues(alpha: 0.88)
        ..strokeWidth = isSplitParent ? 3.4 : 2.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      final leafBudPaint = Paint()
        ..color = const Color(0xFF6DA85E).withValues(alpha: 0.82)
        ..style = PaintingStyle.fill;

      // Group kids by row Y so wrapped rows (e.g. 2+1 children or 2+3 couples) connect cleanly.
      final rowsByY = <int, List<Rect>>{};
      for (final kid in kids) {
        final kr = nodeRects[kid.id]!;
        final bucket = (kr.top / 20).round();
        rowsByY.putIfAbsent(bucket, () => []).add(kr);
      }
      final sortedBuckets = rowsByY.keys.toList()..sort();

      if (sortedBuckets.length >= 2) {
        // Draw a central trunk stem straight down between upper branches to lower row hub.
        final lowestRowTop = rowsByY[sortedBuckets.last]!
            .map((r) => r.top)
            .reduce(math.min);
        final hubY = lowestRowTop - 26;

        canvas.drawLine(
          Offset(startX, startY),
          Offset(startX, hubY),
          Paint()
            ..color = branchColor.withValues(alpha: 0.82)
            ..strokeWidth = isSplitParent ? 4.2 : 2.8
            ..strokeCap = StrokeCap.round,
        );

        for (final bucket in sortedBuckets) {
          final rowRects = rowsByY[bucket]!;
          final rowTop = rowRects.map((r) => r.top).reduce(math.min);
          final rowStartY = bucket == sortedBuckets.first
              ? startY
              : rowTop - 26;

          for (final kr in rowRects) {
            final endX = kr.center.dx;
            final endY = kr.top + 3;
            final midY = rowStartY + (endY - rowStartY) * 0.5;
            final path = Path()
              ..moveTo(startX, rowStartY)
              ..cubicTo(startX, midY, endX, midY - 6, endX, endY);
            canvas.drawPath(path, mainBranchPaint);
          }

          canvas.drawCircle(
            Offset(startX, rowStartY),
            3.5,
            Paint()..color = branchColor,
          );
        }
      } else {
        for (final kid in kids) {
          final kr = nodeRects[kid.id]!;
          final endX = kr.center.dx;
          final endY = kr.top + 3;
          final midY = startY + (endY - startY) * 0.52;

          final path = Path()
            ..moveTo(startX, startY)
            ..cubicTo(startX, midY, endX, midY - 8, endX, endY);
          canvas.drawPath(path, mainBranchPaint);

          final dx = endX - startX;
          if (dx.abs() > 38) {
            final budX = startX + dx * 0.45;
            final budY = midY - 4;
            final angle = dx > 0 ? -0.5 : 0.5;
            _drawTinyLeaf(canvas, Offset(budX, budY), 8, angle, leafBudPaint);
          }
        }
      }

      // Small knot circle at the branch origin point.
      canvas.drawCircle(
        Offset(startX, startY),
        4.0,
        Paint()..color = branchColor,
      );

      laneIdx++;
    }
  }

  void _drawTinyLeaf(
    Canvas canvas,
    Offset center,
    double length,
    double angle,
    Paint paint,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final path = Path()
      ..moveTo(-length / 2, 0)
      ..quadraticBezierTo(0, -length * 0.48, length / 2, 0)
      ..quadraticBezierTo(0, length * 0.48, -length / 2, 0)
      ..close();
    canvas.drawPath(path, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FamilyLinesPainter oldDelegate) {
    return oldDelegate.members != members ||
        oldDelegate.nodeRects.length != nodeRects.length ||
        oldDelegate.splitTrunkNodes?.length != splitTrunkNodes?.length ||
        oldDelegate.color != color;
  }
}
