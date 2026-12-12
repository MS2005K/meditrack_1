class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.createdAt,
    this.isRead = false,
  });

  static const reminder = 'reminder';
  static const appointment = 'appointment';
  static const tip = 'tip';
  static const system = 'system';

  final int id;
  final String title;
  final String body;
  final String category;
  final DateTime createdAt;
  final bool isRead;

  NotificationItem asRead() => NotificationItem(
        id: id,
        title: title,
        body: body,
        category: category,
        createdAt: createdAt,
        isRead: true,
      );

  factory NotificationItem.fromJson(Map<String, dynamic> json) =>
      NotificationItem(
        id: json['id'] as int,
        title: json['title'] as String,
        body: json['body'] as String,
        category: json['category'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
        isRead: json['is_read'] as bool? ?? false,
      );
}
