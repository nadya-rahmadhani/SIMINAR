class AgendaItem {
  final String time;
  final String title;
  final String description;

  const AgendaItem(this.time, this.title, {this.description = ''});
}

class Seminar {

  final String id;
  final bool isDeleted;
  final String title;
  final String organizer;
  final String? organizerUserId;
  final String organizerInitials;
  final String category;
  final DateTime date;
  final DateTime? endDate;

  final DateTime? registrationDeadline;
  final String timeRange;
  final String location;
  final String address;
  final bool isOnline;
  final int price;
  final String imageUrl;
  final double rating;
  final int reviewCount;

  final int? registered;

  final int quota;
  final List<String> speakers;
  final String about;
  final List<AgendaItem> agenda;
  final String paymentNote;

  const Seminar({
    required this.id,
    this.isDeleted = false,
    required this.title,
    required this.organizer,
    this.organizerUserId,
    required this.organizerInitials,
    required this.category,
    required this.date,
    this.endDate,
    this.registrationDeadline,
    required this.timeRange,
    required this.location,
    required this.address,
    required this.isOnline,
    required this.price,
    required this.imageUrl,
    this.rating = 0,
    this.reviewCount = 0,
    this.registered,
    this.quota = 0,
    this.speakers = const [],
    this.about = '',
    this.agenda = const [],
    this.paymentNote = 'Transfer bank',
  });

  factory Seminar.fromJson(Map<String, dynamic> json) {
    final category = json['categories'] as Map<String, dynamic>?;
    final organizerObj = json['organizer_profiles'] as Map<String, dynamic>?;
    final online = _str(json['event_type']).toLowerCase() == 'online';

    final start =
        DateTime.tryParse(_str(json['start_datetime']))?.toLocal() ??
            DateTime.now();
    final end = DateTime.tryParse(_str(json['end_datetime']))?.toLocal();
    final deadline =
        DateTime.tryParse(_str(json['registration_deadline']))?.toLocal();
    final price = _toInt(json['price']);

    final organizerUser = organizerObj?['users'] as Map<String, dynamic>?;
    final orgName = _str(organizerObj?['organization_name']).trim();
    final ownerName = _str(organizerUser?['full_name']).trim();
    final organizer = orgName.isNotEmpty
        ? orgName
        : (ownerName.isNotEmpty ? ownerName : 'Penyelenggara');
    final initials = organizer
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();

    final platform = _str(json['online_platform']);
    final place = _str(json['location']);

    return Seminar(
      id: _str(json['seminar_id']),
      isDeleted: json['deleted_at'] != null,
      title: _str(json['title']).isEmpty ? 'Tanpa Judul' : _str(json['title']),
      organizer: organizer,
      organizerUserId: organizerObj?['user_id']?.toString(),
      organizerInitials: initials.isEmpty ? '?' : initials,
      category: _str(category?['category_name']),
      date: start,
      endDate: end,
      registrationDeadline: deadline,
      timeRange: end == null
          ? '${formatClock(start)} WIB'
          : '${formatClock(start)} – ${formatClock(end)} WIB',
      location: online
          ? (platform.isEmpty ? 'Online' : 'Online • $platform')
          : (place.isEmpty ? 'Lokasi menyusul' : place),

      address: online ? 'Tautan dibagikan ke peserta terdaftar' : '',
      isOnline: online,
      price: price,
      imageUrl: _str(json['poster']),
      quota: _toInt(json['quota']),
      speakers: _speakerNames(json['speaker_names']),
      about: _str(json['description']),
      paymentNote:
          price == 0 ? 'Gratis, tanpa pembayaran' : 'Transfer bank (BCA)',
    );
  }

  Seminar copyWith({
    int? registered,
    double? rating,
    int? reviewCount,
    List<String>? speakers,
    List<AgendaItem>? agenda,
  }) {
    return Seminar(
      id: id,
      isDeleted: isDeleted,
      title: title,
      organizer: organizer,
      organizerUserId: organizerUserId,
      organizerInitials: organizerInitials,
      category: category,
      date: date,
      endDate: endDate,
      registrationDeadline: registrationDeadline,
      timeRange: timeRange,
      location: location,
      address: address,
      isOnline: isOnline,
      price: price,
      imageUrl: imageUrl,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      registered: registered ?? this.registered,
      quota: quota,
      speakers: speakers ?? this.speakers,
      about: about,
      agenda: agenda ?? this.agenda,
      paymentNote: paymentNote,
    );
  }

  int? get dbId => int.tryParse(id);

  bool get isFree => price == 0;
  bool get hasQuota => quota > 0;
  int get remaining => quota - (registered ?? 0);
  bool get isFull => hasQuota && registered != null && remaining <= 0;

     DateTime get closesAt => registrationDeadline ?? date;

       bool get registrationClosed =>
      isDeleted || DateTime.now().isAfter(closesAt);
}

List<String> _speakerNames(dynamic value) {
  if (value is! List) return const [];
  return value
      .whereType<String>()
      .map((name) => name.trim())
      .where((name) => name.isNotEmpty)
      .toList();
}

String _str(dynamic v) => v?.toString() ?? '';

int _toInt(dynamic v) {
  if (v is num) return v.round();
  return (double.tryParse(_str(v)) ?? 0).round();
}

String formatClock(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')}';
