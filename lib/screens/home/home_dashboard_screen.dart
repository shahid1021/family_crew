import 'package:flutter/material.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../family/family_list_screen.dart';
import '../calendar/calendar_screen.dart';
import '../special_days/special_days_screen.dart';
import '../tree/family_tree_screen.dart';
import '../contacts/contacts_screen.dart';
import '../photos/photo_vault_screen.dart';
import '../auth/onboarding_screen.dart';
import '../../models/family_member.dart';
import '../../utils/communication_actions.dart';
import '../../utils/photo_actions.dart';

class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    final appState = AppState();

    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final user = appState.currentUser;
        final userName = user?.fullName ?? 'User';
        final memberCount = appState.members.length;
        final eventCount = appState.events.length;

        return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppTheme.background,
      drawer: _buildDrawer(context, appState, userName),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 22.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Bar with Menu & Profile Avatar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.menu_rounded,
                        size: 28, color: AppTheme.textDark),
                    onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                  ),
                  InkWell(
                    onTap: () => _showProfileDialog(context, appState),
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.softLavender,
                        border: Border.all(
                          color: AppTheme.primaryPurple.withOpacity(0.3),
                          width: 2,
                        ),
                      ),
                      child: ClipOval(
                        child: user?.avatarUrl.isNotEmpty == true
                            ? Image.network(
                                user!.avatarUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.person,
                                  color: AppTheme.primaryPurple,
                                ),
                              )
                            : const Icon(
                                Icons.person,
                                color: AppTheme.primaryPurple,
                              ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Header Greeting
              Text(
                'Hello, $userName 👋',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'All Your Family Moments !',
                style: TextStyle(
                  fontSize: 14,
                  color: AppTheme.textGray,
                ),
              ),
              if (appState.todaysBirthdays.isNotEmpty) ...[
                const SizedBox(height: 16),
                _buildBirthdayBanner(context, appState.todaysBirthdays),
              ],
              const SizedBox(height: 28),

              // 2x3 Feature Action Grid
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.15,
                children: [
                  _buildDashboardCard(
                    context: context,
                    icon: Icons.people_outline_rounded,
                    title: 'My Family',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const FamilyListScreen()),
                    ),
                  ),
                  _buildDashboardCard(
                    context: context,
                    icon: Icons.calendar_month_outlined,
                    title: 'Calendar',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const CalendarScreen()),
                    ),
                  ),
                  _buildDashboardCard(
                    context: context,
                    icon: Icons.card_giftcard_outlined,
                    title: 'Special Days',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const SpecialDaysScreen()),
                    ),
                  ),
                  _buildDashboardCard(
                    context: context,
                    icon: Icons.account_tree_outlined,
                    title: 'Family Tree',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const FamilyTreeScreen()),
                    ),
                  ),
                  _buildDashboardCard(
                    context: context,
                    icon: Icons.phone_outlined,
                    title: 'Contacts',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const ContactsScreen()),
                    ),
                  ),
                  _buildDashboardCard(
                    context: context,
                    icon: Icons.photo_library_outlined,
                    title: 'Photo Vault',
                    subtitle: 'Unlimited',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const PhotoVaultScreen()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // Quick View Section
              const Text(
                'Quick View',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 12),

              _buildQuickViewCard(
                icon: Icons.group_outlined,
                title: '$memberCount Family Members',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FamilyListScreen()),
                ),
              ),
              const SizedBox(height: 10),

              _buildQuickViewCard(
                icon: Icons.event_available_outlined,
                title: '$eventCount Upcoming Events',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CalendarScreen()),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
        );
      },
    );
  }

  Widget _buildBirthdayBanner(
    BuildContext context,
    List<FamilyMember> birthdays,
  ) {
    final first = birthdays.first;
    final othersCount = birthdays.length - 1;
    final title = othersCount > 0
        ? "Today is ${first.fullName}'s Birthday (+$othersCount more)!"
        : "Today is ${first.fullName}'s Birthday!";

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEDE8F9), Color(0xFFE7FCE8)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppTheme.primaryPurple.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: AppTheme.primaryPurple,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.cake_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Send a birthday wish & photo to the family group',
                  style: TextStyle(fontSize: 11, color: AppTheme.textGray),
                ),
              ],
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () => showWhatsAppBirthdayDialog(
              context,
              displayName: first.fullName,
              member: first,
            ),
            child: const Text('Wish', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.borderLight.withOpacity(0.6)),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryPurple.withOpacity(0.04),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppTheme.softLavender,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: AppTheme.primaryPurple,
                size: 26,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppTheme.textDark,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.primaryLight,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildQuickViewCard({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.borderLight.withOpacity(0.6)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.primaryPurple, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textDark,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppTheme.textGray,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context, AppState appState, String userName) {
    return Drawer(
      backgroundColor: AppTheme.background,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppTheme.softLavender,
                    child: const Icon(Icons.park_rounded,
                        color: AppTheme.primaryPurple, size: 32),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Family Crew',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDark,
                        ),
                      ),
                      Text(
                        appState.currentUser?.familyCode.isNotEmpty == true
                            ? '$userName • ${appState.currentUser!.familyCode}'
                            : 'Signed in as $userName',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textGray,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.people_outline, color: AppTheme.primaryPurple),
              title: const Text('My Family'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const FamilyListScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.account_tree_outlined,
                  color: AppTheme.primaryPurple),
              title: const Text('Family Tree'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const FamilyTreeScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.calendar_month_outlined,
                  color: AppTheme.primaryPurple),
              title: const Text('Calendar'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const CalendarScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.card_giftcard_outlined,
                  color: AppTheme.primaryPurple),
              title: const Text('Special Days'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const SpecialDaysScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined,
                  color: AppTheme.primaryPurple),
              title: const Text('Photo Vault (Unlimited)'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const PhotoVaultScreen()));
              },
            ),
            const Spacer(),
            ListTile(
              leading: Icon(
                appState.isAdmin
                    ? Icons.admin_panel_settings_rounded
                    : Icons.lock_outline_rounded,
                color: appState.isAdmin ? Colors.green : AppTheme.primaryPurple,
              ),
              title: Text(
                appState.isAdmin ? 'Admin Mode (Unlocked)' : 'Admin Mode',
              ),
              subtitle: Text(
                appState.isAdmin
                    ? 'Tap to change PIN or lock'
                    : 'Unlock with PIN to upload/link photos',
              ),
              onTap: () async {
                _scaffoldKey.currentState?.closeDrawer();
                await Future<void>.delayed(const Duration(milliseconds: 220));
                if (!mounted) return;
                await showAdminPinDialog(this.context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.refresh_rounded, color: Colors.orange),
              title: const Text('Test Sign Up Again'),
              subtitle: const Text('Clears session to test onboarding'),
              onTap: () async {
                await appState.resetUserForTesting();
                if (!context.mounted) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const OnboardingScreen()),
                  (route) => false,
                );
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showProfileDialog(BuildContext context, AppState appState) {
    final user = appState.currentUser;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Your Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Full Name: ${user?.fullName ?? "User"}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text('Date of Birth: ${user != null ? "${user.dateOfBirth.day}/${user.dateOfBirth.month}/${user.dateOfBirth.year}" : "-"}'),
            const SizedBox(height: 8),
            Text('Age: ${user != null ? "${user.age} years old" : "-"}'),
            const SizedBox(height: 8),
            Text('Role: ${user?.role ?? "Member"}'),
            if (user != null && user.familyCode.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Family Code: ${user.familyCode}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryPurple,
                ),
              ),
            ],
            const SizedBox(height: 16),
            const Text(
              'Status: Logged in permanently (One-time setup complete)',
              style: TextStyle(color: Colors.green, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

