import 'package:flutter/material.dart';
import '../../models/family_member.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/communication_actions.dart';
import '../../utils/photo_actions.dart';
import 'member_detail_screen.dart';
import 'add_member_dialog.dart';

class FamilyListScreen extends StatefulWidget {
  const FamilyListScreen({super.key});

  @override
  State<FamilyListScreen> createState() => _FamilyListScreenState();
}

class _FamilyListScreenState extends State<FamilyListScreen> {
  String? _selectedFamilyGroup;

  @override
  Widget build(BuildContext context) {
    final appState = AppState();

    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final allMembers = appState.members;
        final isAdmin = appState.isAdmin;
        final groups = appState.familyGroups;

        if (_selectedFamilyGroup != null &&
            !groups.contains(_selectedFamilyGroup)) {
          _selectedFamilyGroup = null;
        }

        final displayedMembers = _selectedFamilyGroup == null
            ? allMembers
            : allMembers
                .where((m) => m.familyGroup == _selectedFamilyGroup)
                .toList();

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            title: const Text('My Family'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              if (isAdmin)
                Padding(
                  padding: const EdgeInsets.only(right: 16.0),
                  child: InkWell(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (_) => AddMemberDialog(
                          initialFamilyGroup: _selectedFamilyGroup,
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: AppTheme.primaryPurple,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.add, color: Colors.white, size: 22),
                    ),
                  ),
                )
              else
                IconButton(
                  icon: const Icon(
                    Icons.lock_outline_rounded,
                    color: AppTheme.textGray,
                  ),
                  tooltip: 'Unlock Admin Mode to add members',
                  onPressed: () => showAdminPinDialog(context),
                ),
            ],
          ),
          body: Column(
            children: [
              const SizedBox(height: 12),
              // Categorized by Family Group Pills with counts
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    _buildFilterPill(
                      label: 'All (${allMembers.length})',
                      isSelected: _selectedFamilyGroup == null,
                      onTap: () => setState(() => _selectedFamilyGroup = null),
                    ),
                    ...groups.map((grp) {
                      final count = allMembers
                          .where((m) => m.familyGroup == grp)
                          .length;
                      return Padding(
                        padding: const EdgeInsets.only(left: 8.0),
                        child: _buildFilterPill(
                          label: '$grp ($count)',
                          isSelected: _selectedFamilyGroup == grp,
                          onTap: () =>
                              setState(() => _selectedFamilyGroup = grp),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Members List
              Expanded(
                child: displayedMembers.isEmpty
                    ? Center(
                        child: Text(
                          isAdmin
                              ? 'Tap + above to add family members.'
                              : 'No family members added yet.',
                          style: const TextStyle(color: AppTheme.textGray),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 8),
                        itemCount: displayedMembers.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final member = displayedMembers[index];
                          return _buildMemberCard(context, member);
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterPill({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryPurple : AppTheme.softLavender,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : AppTheme.textGray,
          ),
        ),
      ),
    );
  }

  Widget _buildMemberCard(BuildContext context, FamilyMember member) {
    final hasAvatar = member.avatarUrl.trim().isNotEmpty;
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MemberDetailScreen(member: member),
        ),
      ),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.borderLight.withValues(alpha: 0.6)),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryPurple.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: AppTheme.softLavender,
              backgroundImage:
                  hasAvatar ? NetworkImage(member.avatarUrl) : null,
              onBackgroundImageError: hasAvatar ? (_, __) {} : null,
              child: !hasAvatar
                  ? const Icon(Icons.person, color: AppTheme.primaryPurple)
                  : null,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    member.fullName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${member.relationship} • ${member.familyGroup}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textGray,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(
                Icons.phone_outlined,
                color: AppTheme.primaryPurple,
                size: 22,
              ),
              onPressed: () => callPhoneNumber(
                context,
                name: member.fullName,
                phoneNumber: member.phoneNumber,
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppTheme.textGray,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}
