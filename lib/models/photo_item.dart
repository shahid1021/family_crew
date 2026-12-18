class PhotoItem {
  final String id;
  final String memberId;
  final String url;
  final String caption;
  final DateTime createdAt;

  const PhotoItem({
    required this.id,
    required this.memberId,
    required this.url,
    this.caption = '',
    required this.createdAt,
  });

  factory PhotoItem.fromJson(Map<String, dynamic> json) => PhotoItem(
        id: json['id'] as String,
        memberId: json['member_id'] as String? ?? '',
        url: json['url'] as String? ?? '',
        caption: json['caption'] as String? ?? '',
        createdAt: json['created_at'] != null
            ? DateTime.parse(json['created_at'] as String)
            : DateTime.now(),
      );
}
