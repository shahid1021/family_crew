import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../models/event_item.dart';
import '../../models/family_member.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/communication_actions.dart';
import '../../utils/photo_actions.dart';

class SpecialDaysScreen extends StatefulWidget {
  const SpecialDaysScreen({super.key});

  @override
  State<SpecialDaysScreen> createState() => _SpecialDaysScreenState();
}

class _SpecialDaysScreenState extends State<SpecialDaysScreen> {
  EventType? _expandedType;

  FamilyMember? _findMember(List<FamilyMember> members, String? id) {
    if (id == null) return null;
    for (final m in members) {
      if (m.id == id) return m;
    }
    return null;
  }

  Future<void> _showAddSpecialDayDialog() async {
    await showDialog<void>(
      context: context,
      builder: (_) => const _AddSpecialDayDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppState();

    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final events = appState.events;
        final isAdmin = appState.isAdmin;

        final birthdays =
            events.where((e) => e.type == EventType.birthday).toList();
        final anniversaries =
            events.where((e) => e.type == EventType.anniversary).toList();
        final others = events.where((e) => e.type == EventType.other).toList();

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            title: const Text('Special Days'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              if (isAdmin)
                Padding(
                  padding: const EdgeInsets.only(right: 16.0),
                  child: InkWell(
                    onTap: _showAddSpecialDayDialog,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: AppTheme.primaryPurple,
                        shape: BoxShape.circle,
                      ),
                      child:
                          const Icon(Icons.add, color: Colors.white, size: 22),
                    ),
                  ),
                )
              else
                IconButton(
                  icon: const Icon(
                    Icons.lock_outline_rounded,
                    color: AppTheme.textGray,
                  ),
                  tooltip: 'Unlock Admin Mode to add special days',
                  onPressed: () => showAdminPinDialog(context),
                ),
            ],
          ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
        child: Column(
          children: [
            // Birthdays Category Card
            _buildCategoryCard(
              title: 'Birthdays',
              subtitle: '${birthdays.length} members',
              icon: Icons.cake_outlined,
              type: EventType.birthday,
              items: birthdays,
            ),
            const SizedBox(height: 14),

            // Anniversaries Category Card
            _buildCategoryCard(
              title: 'Anniversaries',
              subtitle: '${anniversaries.length} event',
              icon: Icons.favorite_border_rounded,
              type: EventType.anniversary,
              items: anniversaries,
            ),
            const SizedBox(height: 14),

            // Other Occasions Category Card
            _buildCategoryCard(
              title: 'Other Occasions',
              subtitle: '${others.length} events',
              icon: Icons.star_border_rounded,
              type: EventType.other,
              items: others,
            ),
            const SizedBox(height: 36),

            // Celebratory Gift Box Illustration Banner (Matching Screenshot)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppTheme.borderLight.withOpacity(0.6)),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryPurple.withOpacity(0.04),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Animated Gift Box Graphic
                  Container(
                    width: 100,
                    height: 90,
                    decoration: BoxDecoration(
                      color: AppTheme.softLavender,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        const Icon(
                          Icons.card_giftcard_rounded,
                          size: 54,
                          color: AppTheme.primaryLight,
                        ),
                        Positioned(
                          top: 8,
                          child: Row(
                            children: const [
                              Icon(Icons.auto_awesome,
                                  size: 16, color: AppTheme.primaryPurple),
                              SizedBox(width: 40),
                              Icon(Icons.auto_awesome,
                                  size: 14, color: AppTheme.primaryPurple),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Celebrate Family Milestones',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Automated morning notifications ensure no birthday is ever forgotten!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textGray,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
        );
      },
    );
  }

  Widget _buildCategoryCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required EventType type,
    required List<EventItem> items,
  }) {
    final isExpanded = _expandedType == type;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderLight.withOpacity(0.6)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryPurple.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _expandedType = isExpanded ? null : type;
              });
            },
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.softLavender,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: AppTheme.primaryPurple, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textGray,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.chevron_right_rounded,
                    color: AppTheme.textGray,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) ...[
            const Divider(height: 1),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 16),
              itemBuilder: (context, idx) {
                final item = items[idx];
                return Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textDark,
                            ),
                          ),
                          Text(
                            item.subtitle,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textGray,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (type == EventType.birthday)
                      IconButton(
                        icon: const Icon(Icons.chat_bubble_outline_rounded,
                            color: AppTheme.accentGreen, size: 20),
                        tooltip: 'Send to Family WhatsApp Group',
                        onPressed: () => showWhatsAppBirthdayDialog(
                          context,
                          displayName: item.title,
                          member: _findMember(AppState().members, item.memberId),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _AddSpecialDayDialog extends StatefulWidget {
  const _AddSpecialDayDialog();

  @override
  State<_AddSpecialDayDialog> createState() => _AddSpecialDayDialogState();
}

class _AddSpecialDayDialogState extends State<_AddSpecialDayDialog> {
  final TextEditingController _titleController = TextEditingController();
  EventType _type = EventType.birthday;
  DateTime _selectedDate = DateTime.now();
  String? _selectedMemberId;
  bool _saving = false;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(1950),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty || _saving) return;
    setState(() => _saving = true);

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final subtitle =
        '${months[_selectedDate.month - 1]} ${_selectedDate.day}, ${_selectedDate.year}';

    try {
      await AppState().addEventAndSync(
        EventItem(
          id: const Uuid().v4(),
          title: title,
          subtitle: subtitle,
          date: _selectedDate,
          type: _type,
          memberId: _selectedMemberId,
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save special day: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final members = AppState().members;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Add Special Day'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: 'Title (e.g. Parents Anniversary)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<EventType>(
              initialValue: _type,
              decoration: InputDecoration(
                labelText: 'Occasion Type',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: const [
                DropdownMenuItem(
                  value: EventType.birthday,
                  child: Text('Birthday'),
                ),
                DropdownMenuItem(
                  value: EventType.anniversary,
                  child: Text('Anniversary'),
                ),
                DropdownMenuItem(
                  value: EventType.other,
                  child: Text('Other Occasion'),
                ),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _type = v);
              },
            ),
            if (members.isNotEmpty) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: _selectedMemberId,
                decoration: InputDecoration(
                  labelText: 'Link Family Member (optional)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('None'),
                  ),
                  ...members.map(
                    (m) => DropdownMenuItem<String?>(
                      value: m.id,
                      child: Text(m.fullName),
                    ),
                  ),
                ],
                onChanged: (v) => setState(() => _selectedMemberId = v),
              ),
            ],
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Date'),
              subtitle: Text(
                '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
              ),
              trailing: const Icon(
                Icons.calendar_today_outlined,
                color: AppTheme.primaryPurple,
              ),
              onTap: _pickDate,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}

