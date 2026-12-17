enum EventType {
  birthday,
  anniversary,
  other,
}

class EventItem {
  final String id;
  final String title;
  final String subtitle;
  final DateTime date;
  final EventType type;
  final String? memberId;

  EventItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.date,
    required this.type,
    this.memberId,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'date': date.toIso8601String(),
        'type': type.name,
        'memberId': memberId,
      };

  factory EventItem.fromJson(Map<String, dynamic> json) => EventItem(
        id: json['id'] as String,
        title: json['title'] as String,
        subtitle: json['subtitle'] as String,
        date: DateTime.parse(json['date'] as String),
        type: EventType.values.firstWhere(
          (value) => value.name == json['type'],
          orElse: () => EventType.other,
        ),
        memberId: json['memberId'] as String?,
      );
}
