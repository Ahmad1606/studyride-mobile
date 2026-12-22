/// One live announcement (GET /api/announcements).
class AnnouncementModel {
  final int id;
  final String title;
  final String message;
  final String category;

  /// Normal | Important | Urgent
  final String priority;

  /// Manual (written by the admin) | Automatic (posted by the system)
  final String source;
  final DateTime? publishAt;
  final DateTime? expireAt;

  /// Set when the notice is about one bus / one schedule.
  final String? busPlateNo;
  final String? scheduleName;

  AnnouncementModel({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    required this.priority,
    required this.source,
    this.publishAt,
    this.expireAt,
    this.busPlateNo,
    this.scheduleName,
  });

  factory AnnouncementModel.fromJson(Map<String, dynamic> json) {
    String? text(dynamic value) {
      final s = value?.toString().trim();
      return (s == null || s.isEmpty) ? null : s;
    }

    return AnnouncementModel(
      id: int.tryParse('${json['AnnouncementID']}') ?? 0,
      title: text(json['Title']) ?? 'Announcement',
      message: text(json['Message']) ?? '',
      category: text(json['Category']) ?? 'General',
      priority: text(json['Priority']) ?? 'Normal',
      source: text(json['Source']) ?? 'Manual',
      publishAt: DateTime.tryParse('${json['PublishAt']}'),
      expireAt: DateTime.tryParse('${json['ExpireAt']}'),
      busPlateNo: text(json['BusPlateNo']),
      scheduleName: text(json['ScheduleName']),
    );
  }

  bool get isUrgent => priority == 'Urgent';
  bool get isImportant => priority == 'Important';

  /// "ABC 1234 · Monday 07:30-09:00", or null.
  String? get linkLabel {
    final parts = [busPlateNo, scheduleName]
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .toList();
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// "Just now", "5 min ago", "2 h ago", "Yesterday", "28 Oct".
  String get timeAgo {
    final time = publishAt;
    if (time == null) return '';

    final diff = DateTime.now().difference(time);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays} days ago';

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${time.day} ${months[time.month - 1]}';
  }

  /// "Until 28 Nov, 18:00", or null when it never expires.
  String? get untilLabel {
    final time = expireAt;
    if (time == null) return null;

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    return 'Until ${time.day} ${months[time.month - 1]}, $hh:$mm';
  }
}
