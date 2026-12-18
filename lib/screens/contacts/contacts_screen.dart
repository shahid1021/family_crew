import 'package:flutter/material.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/communication_actions.dart';
import '../../utils/photo_actions.dart';
import '../family/add_member_dialog.dart';
import '../family/member_detail_screen.dart';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final appState = AppState();

    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final isAdmin = appState.isAdmin;
        final members = appState.members.where((m) {
          final q = _searchQuery.toLowerCase();
          return m.fullName.toLowerCase().contains(q) ||
              m.relationship.toLowerCase().contains(q) ||
              m.familyGroup.toLowerCase().contains(q) ||
              m.phoneNumber.toLowerCase().contains(q) ||
              m.instagramHandle.toLowerCase().contains(q);
        }).toList();

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            title: const Text('Contacts'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              if (isAdmin)
                IconButton(
                  icon: const Icon(
                    Icons.person_add_alt_1_outlined,
                    color: AppTheme.primaryPurple,
                  ),
                  tooltip: 'Add Contact / Member',
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => const AddMemberDialog(),
                  ),
                )
              else
                IconButton(
                  icon: const Icon(
                    Icons.lock_outline_rounded,
                    color: AppTheme.textGray,
                  ),
                  tooltip: 'Unlock Admin Mode to add or edit phone numbers',
                  onPressed: () => showAdminPinDialog(context),
                ),
            ],
          ),
          body: Column(
            children: [
              // Search Field
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: TextField(
                    onChanged: (v) => setState(() => _searchQuery = v),
                    decoration: const InputDecoration(
                      hintText: 'Search family members or phone...',
                      prefixIcon: Icon(Icons.search, color: AppTheme.textGray),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ),

              // Contacts List
              Expanded(
                child: members.isEmpty
                    ? const Center(
                        child: Text(
                          'No matching family contacts.',
                          style: TextStyle(color: AppTheme.textGray),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 8),
                        itemCount: members.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, idx) {
                          final m = members[idx];
                          final hasAvatar = m.avatarUrl.trim().isNotEmpty;
                          return InkWell(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MemberDetailScreen(member: m),
                              ),
                            ),
                            borderRadius: BorderRadius.circular(18),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: AppTheme.borderLight
                                      .withValues(alpha: 0.6),
                                ),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 22,
                                    backgroundColor: AppTheme.softLavender,
                                    backgroundImage: hasAvatar
                                        ? NetworkImage(m.avatarUrl)
                                        : null,
                                    onBackgroundImageError:
                                        hasAvatar ? (_, __) {} : null,
                                    child: !hasAvatar
                                        ? const Icon(Icons.person,
                                            color: AppTheme.primaryPurple)
                                        : null,
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          m.fullName,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: AppTheme.textDark,
                                          ),
                                        ),
                                        Text(
                                          m.phoneNumber.trim().isNotEmpty
                                              ? '${m.relationship} • ${m.phoneNumber}'
                                              : '${m.relationship} • No phone yet',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textGray,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isAdmin)
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        color: AppTheme.textGray,
                                        size: 20,
                                      ),
                                      tooltip: 'Edit Phone / Details',
                                      onPressed: () => showDialog(
                                        context: context,
                                        builder: (_) => AddMemberDialog(
                                          existingMember: m,
                                        ),
                                      ),
                                    ),
                                  IconButton(
                                    icon: const Icon(Icons.phone_outlined,
                                        color: AppTheme.primaryPurple),
                                    onPressed: () => callPhoneNumber(
                                      context,
                                      name: m.fullName,
                                      phoneNumber: m.phoneNumber,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.chat_bubble_outline_rounded,
                                      color: AppTheme.accentGreen,
                                    ),
                                    onPressed: () => openWhatsApp(
                                      context,
                                      phoneNumber: m.phoneNumber,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.camera_alt_outlined,
                                      color: Colors.pinkAccent,
                                    ),
                                    tooltip: 'Instagram',
                                    onPressed: () => openInstagram(
                                      context,
                                      name: m.fullName,
                                      handleOrUrl: m.instagramHandle,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
