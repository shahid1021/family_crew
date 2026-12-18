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
  MemberCategory? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final appState = AppState();

    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final allMembers = appState.members;
        final isAdmin = appState.isAdmin;
        final displayedMembers = _selectedCategory == null
            ? allMembers
            : allMembers
                .where((m) => m.category == _selectedCategory)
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
                        builder: (_) => const AddMemberDialog(),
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
              // Filter Category Pills
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    _buildFilterPill(
                      label: 'All',
                      isSelected: _selectedCategory == null,
                      onTap: () => setState(() => _selectedCategory = null),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterPill(
                      label: 'Family',
                      isSelected: _selectedCategory == MemberCategory.family,
                      onTap: () => setState(
                          () => _selectedCategory = MemberCategory.family),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterPill(
                      label: 'Relatives',
                      isSelected: _selectedCategory == MemberCategory.relatives,
                      onTap: () => setState(
                          () => _selectedCategory = MemberCategory.relatives),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterPill(
                      label: 'Others',
                      isSelected: _selectedCategory == MemberCategory.others,
                      onTap: () => setState(
                          () => _selectedCategory = MemberCategory.others),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Members List
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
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
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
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
          border: Border.all(color: AppTheme.borderLight.withOpacity(0.6)),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryPurple.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            // Circular Avatar
            CircleAvatar(
              radius: 26,
              backgroundColor: AppTheme.softLavender,
              backgroundImage: member.avatarUrl.trim().isNotEmpty
                  ? NetworkImage(member.avatarUrl)
                  : null,
              onBackgroundImageError:
                  member.avatarUrl.trim().isNotEmpty ? (_, __) {} : null,
              child: member.avatarUrl.trim().isEmpty
                  ? const Icon(Icons.person, color: AppTheme.primaryPurple)
                  : null,
            ),
            const SizedBox(width: 16),

            // Name & Relationship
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
                    member.relationship,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textGray,
                    ),
                  ),
                ],
              ),
            ),

            // Phone Dialer Action
            IconButton(
              icon: const Icon(Icons.phone_outlined,
                  color: AppTheme.primaryPurple, size: 22),
              onPressed: () => callPhoneNumber(
                context,
                name: member.fullName,
                phoneNumber: member.phoneNumber,
              ),
            ),

            // Chevron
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

