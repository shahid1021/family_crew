import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../models/event_item.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/photo_actions.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _currentMonth = DateTime(2026, 11, 1);
  int _selectedDay = 12; // Matches screenshot: Nov 12

  void _prevMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1, 1);
      _selectedDay = _clampSelectedDay();
    });
  }

  void _nextMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 1);
      _selectedDay = _clampSelectedDay();
    });
  }

  int _daysInMonth(DateTime month) =>
      DateTime(month.year, month.month + 1, 0).day;

  int _clampSelectedDay() =>
      _selectedDay.clamp(1, _daysInMonth(_currentMonth)).toInt();

  String _getMonthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[month - 1];
  }

  void _showAddEventDialog() {
    final titleCtrl = TextEditingController();
    EventType type = EventType.birthday;
    DateTime eventDate = DateTime(
      _currentMonth.year,
      _currentMonth.month,
      _selectedDay,
    );

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Add Upcoming Event'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Event Title (e.g. Brother\'s Birthday)',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButton<EventType>(
                isExpanded: true,
                value: type,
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
                  if (v != null) setDialogState(() => type = v);
                },
              ),
              const SizedBox(height: 8),
              Text(
                'Date: ${eventDate.day} ${_getMonthName(eventDate.month)} ${eventDate.year}',
                style: const TextStyle(color: AppTheme.textGray, fontSize: 13),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                await AppState().addEventAndSync(
                  EventItem(
                    id: const Uuid().v4(),
                    title: titleCtrl.text.trim(),
                    subtitle:
                        '${_getMonthName(eventDate.month).substring(0, 3)} ${eventDate.day}, ${eventDate.year}',
                    date: eventDate,
                    type: type,
                  ),
                );
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) setState(() {});
              },
              child: const Text('Save Event'),
            ),
          ],
        ),
      ),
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

        return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Calendar'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Calendar Box Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: AppTheme.borderLight.withOpacity(0.6),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryPurple.withOpacity(0.03),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Month Navigation Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.chevron_left_rounded,
                          size: 26,
                          color: AppTheme.textDark,
                        ),
                        onPressed: _prevMonth,
                      ),
                      Text(
                        '${_getMonthName(_currentMonth.month)} ${_currentMonth.year}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDark,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.chevron_right_rounded,
                          size: 26,
                          color: AppTheme.textDark,
                        ),
                        onPressed: _nextMonth,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Weekday Labels
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: const [
                      _WeekdayLabel('Mon'),
                      _WeekdayLabel('Tue'),
                      _WeekdayLabel('Wed'),
                      _WeekdayLabel('Thu'),
                      _WeekdayLabel('Fri'),
                      _WeekdayLabel('Sat'),
                      _WeekdayLabel('Sun'),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Days Grid (Interactive)
                  _buildDaysGrid(events),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Upcoming Events Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Upcoming Events',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
                if (isAdmin)
                  InkWell(
                    onTap: _showAddEventDialog,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: AppTheme.primaryPurple,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.add, color: Colors.white, size: 20),
                    ),
                  )
                else
                  IconButton(
                    icon: const Icon(
                      Icons.lock_outline_rounded,
                      color: AppTheme.textGray,
                    ),
                    tooltip: 'Unlock Admin Mode to add events',
                    onPressed: () => showAdminPinDialog(context),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            // Event List Items
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: events.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, idx) {
                final evt = events[idx];
                return _buildEventCard(evt);
              },
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
        );
      },
    );
  }

  Widget _buildDaysGrid(List<EventItem> events) {
    // Generate dates for current month
    final firstDayOfMonth = DateTime(
      _currentMonth.year,
      _currentMonth.month,
      1,
    );
    final daysInMonth = _daysInMonth(_currentMonth);
    final startWeekday = firstDayOfMonth.weekday; // 1 = Mon, 7 = Sun

    List<Widget> dayWidgets = [];

    // Leading empty days from previous month
    for (int i = 1; i < startWeekday; i++) {
      dayWidgets.add(const SizedBox(height: 36, width: 36));
    }

    // Days of this month
    for (int day = 1; day <= daysInMonth; day++) {
      final isSelected = day == _selectedDay;
      final hasEvent = events.any(
        (e) =>
            e.date.year == _currentMonth.year &&
            e.date.month == _currentMonth.month &&
            e.date.day == day,
      );

      dayWidgets.add(
        InkWell(
          onTap: () => setState(() => _selectedDay = day),
          borderRadius: BorderRadius.circular(18),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppTheme.primaryPurple
                      : (hasEvent ? AppTheme.softLavender : Colors.transparent),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '$day',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isSelected || hasEvent
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: isSelected
                          ? Colors.white
                          : (hasEvent
                                ? AppTheme.primaryDark
                                : AppTheme.textDark),
                    ),
                  ),
                ),
              ),
              if (hasEvent)
                Container(
                  margin: const EdgeInsets.only(top: 2),
                  width: 4,
                  height: 4,
                  decoration: const BoxDecoration(
                    color: AppTheme.primaryPurple,
                    shape: BoxShape.circle,
                  ),
                )
              else
                const SizedBox(height: 6),
            ],
          ),
        ),
      );
    }

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 7,
      childAspectRatio: 0.9,
      children: dayWidgets,
    );
  }

  Widget _buildEventCard(EventItem event) {
    IconData icon;
    Color iconColor;
    if (event.type == EventType.birthday) {
      icon = Icons.card_giftcard_rounded;
      iconColor = AppTheme.primaryPurple;
    } else if (event.type == EventType.anniversary) {
      icon = Icons.favorite_border_rounded;
      iconColor = Colors.pinkAccent;
    } else {
      icon = Icons.star_border_rounded;
      iconColor = Colors.amber;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderLight.withOpacity(0.6)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryPurple.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.softLavender,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  event.subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textGray,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppTheme.textGray),
        ],
      ),
    );
  }
}

class _WeekdayLabel extends StatelessWidget {
  final String label;
  const _WeekdayLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      child: Center(
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppTheme.textGray,
          ),
        ),
      ),
    );
  }
}
