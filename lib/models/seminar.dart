class AgendaItem {
  final String time;
  final String title;
  const AgendaItem(this.time, this.title);
}

class Seminar {
  final String id;
  final String title;
  final String organizer;
  final String organizerInitials;
  final String category;
  final DateTime date;
  final String timeRange;
  final String location;
  final String address;
  final bool isOnline;
  final int price;
  final String imageUrl;
  final double rating;
  final int reviewCount;

  /// Jumlah terdaftar; null jika belum diketahui dari server.
  final int? registered;

  /// Kuota peserta; 0 jika tidak diketahui / tidak dibatasi.
  final int quota;
  final List<String> speakers;
  final String about;
  final List<AgendaItem> agenda;
  final String paymentNote;

  const Seminar({
    required this.id,
    required this.title,
    required this.organizer,
    required this.organizerInitials,
    required this.category,
    required this.date,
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
    this.paymentNote = 'Transfer bank & e-wallet',
  });

  /// Membaca satu baris tabel `seminars` (dengan relasi `categories` dan
  /// `organizer_profiles`). Kolom yang belum ada diberi nilai bawaan.
  factory Seminar.fromJson(Map<String, dynamic> json) {
    String str(dynamic v) => v?.toString() ?? '';
    String two(int v) => v.toString().padLeft(2, '0');
    String hhmm(DateTime d) => '${two(d.hour)}.${two(d.minute)}';

    final category = json['categories'] as Map<String, dynamic>?;
    final organizerObj = json['organizer_profiles'] as Map<String, dynamic>?;
    final online = str(json['event_type']).toLowerCase() == 'online';

    final start =
        DateTime.tryParse(str(json['start_datetime']))?.toLocal() ??
            DateTime.now();
    final end = DateTime.tryParse(str(json['end_datetime']))?.toLocal();
    final price = (double.tryParse(str(json['price'])) ?? 0).round();

    final organizer = str(organizerObj?['organization_name']).isEmpty
        ? 'Penyelenggara'
        : str(organizerObj?['organization_name']);
    final initials = organizer
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();

    final location = online
        ? (str(json['online_platform']).isEmpty
            ? 'Online'
            : str(json['online_platform']))
        : (str(json['location']).isEmpty
            ? 'Lokasi menyusul'
            : str(json['location']));

    final speaker = str(
      json['speaker'] ?? json['speaker_name'] ?? json['pembicara'],
    );

    final rawAgenda = json['agenda'];
    final agenda = <AgendaItem>[];
    if (rawAgenda is List) {
      for (final item in rawAgenda) {
        if (item is Map) {
          agenda.add(AgendaItem(str(item['time']), str(item['title'])));
        }
      }
    }

    return Seminar(
      id: str(json['seminar_id']),
      title: str(json['title']).isEmpty ? 'Tanpa Judul' : str(json['title']),
      organizer: organizer,
      organizerInitials: initials.isEmpty ? '?' : initials,
      category: str(category?['category_name']).isEmpty
          ? 'Umum'
          : str(category?['category_name']),
      date: start,
      timeRange: end == null
          ? '${hhmm(start)} WIB'
          : '${hhmm(start)} – ${hhmm(end)} WIB',
      location: location,
      address: str(json['address'] ?? json['location_detail']),
      isOnline: online,
      price: price,
      imageUrl: str(json['poster']),
      registered: int.tryParse(str(json['registered_count'])),
      quota: int.tryParse(str(json['quota'] ?? json['kuota'])) ?? 0,
      speakers: speaker.isEmpty ? const [] : [speaker],
      about: str(json['description'] ?? json['deskripsi']),
      agenda: agenda,
      paymentNote:
          price == 0 ? 'Gratis, tanpa pembayaran' : 'Transfer bank & e-wallet',
    );
  }

  bool get isFree => price == 0;
  bool get hasQuota => quota > 0;
  int get remaining => quota - (registered ?? 0);
  bool get isFull => hasQuota && registered != null && remaining <= 0;
  
  int? get dbId => int.tryParse(id);
}

const _photoOne =
    'https://images.unsplash.com/photo-1790172068736-a70dfbfa4f7e?crop=entropy&cs=tinysrgb&fit=crop&fm=jpg&q=85&w=1200';
const _photoTwo =
    'https://images.unsplash.com/photo-1764257241003-e3464685770f?crop=entropy&cs=tinysrgb&fit=crop&fm=jpg&q=85&w=1200';

/// Data contoh (sementara) sampai tabel seminar di Supabase siap.
final List<Seminar> sampleSeminars = [
  Seminar(
    id: 's1',
    title: 'Future of AI & Human Creativity',
    organizer: 'Digital Indonesia',
    organizerInitials: 'DI',
    category: 'Teknologi',
    date: DateTime(2026, 12, 19),
    timeRange: '09.00 – 15.00 WIB',
    location: 'Jakarta Convention Center',
    address: 'Senayan, Jakarta Pusat',
    isOnline: false,
    price: 150000,
    imageUrl: _photoOne,
    rating: 4.9,
    reviewCount: 128,
    registered: 182,
    quota: 250,
    speakers: const ['Praktisi AI Digital Indonesia'],
    about:
        'Temukan bagaimana kecerdasan buatan mengubah cara kita berkarya, '
        'berinovasi, dan membangun masa depan bersama para praktisi terbaik.',
    agenda: const [
      AgendaItem('09.00', 'Opening & keynote session'),
      AgendaItem('10.30', 'AI for creative professionals'),
      AgendaItem('13.00', 'Panel diskusi & tanya jawab'),
    ],
  ),
  Seminar(
    id: 's2',
    title: 'Designing Products People Love',
    organizer: 'UXID Community',
    organizerInitials: 'UC',
    category: 'Desain',
    date: DateTime(2027, 1, 9),
    timeRange: '13.00 – 16.00 WIB',
    location: 'Online • Zoom',
    address: 'Tautan Zoom dikirim ke email peserta',
    isOnline: true,
    price: 0,
    imageUrl: _photoTwo,
    rating: 4.7,
    reviewCount: 96,
    registered: 210,
    quota: 300,
    speakers: const ['Desainer produk UXID'],
    about:
        'Pelajari proses merancang produk digital yang benar-benar dipakai '
        'dan disukai pengguna, dari riset sampai peluncuran.',
    agenda: const [
      AgendaItem('13.00', 'Pembukaan'),
      AgendaItem('13.30', 'Dari riset ke prototipe'),
      AgendaItem('15.00', 'Sesi tanya jawab'),
    ],
    paymentNote: 'Gratis, tanpa pembayaran',
  ),
  Seminar(
    id: 's3',
    title: 'Build Your Personal Brand',
    organizer: 'Digital Indonesia',
    organizerInitials: 'DI',
    category: 'Bisnis',
    date: DateTime(2027, 1, 23),
    timeRange: '10.00 – 14.00 WIB',
    location: 'Bandung Creative Hub',
    address: 'Kota Bandung, Jawa Barat',
    isOnline: false,
    price: 75000,
    imageUrl: _photoOne,
    rating: 4.8,
    reviewCount: 54,
    registered: 40,
    quota: 120,
    speakers: const ['Praktisi branding'],
    about:
        'Bangun citra profesional yang konsisten di dunia kerja dan media '
        'sosial agar peluang karier dan bisnismu terbuka lebih lebar.',
    agenda: const [
      AgendaItem('10.00', 'Mengenal personal branding'),
      AgendaItem('11.30', 'Workshop: menyusun narasi diri'),
    ],
  ),
  Seminar(
    id: 's4',
    title: 'Strategi Mengajar Kreatif di Kelas',
    organizer: 'Komunitas Guru Belajar',
    organizerInitials: 'GB',
    category: 'Pendidikan',
    date: DateTime(2027, 2, 6),
    timeRange: '09.00 – 12.00 WIB',
    location: 'Online • Google Meet',
    address: 'Tautan Meet dikirim ke email peserta',
    isOnline: true,
    price: 50000,
    imageUrl: _photoTwo,
    rating: 4.6,
    reviewCount: 31,
    registered: 120,
    quota: 120,
    speakers: const ['Pendidik berpengalaman'],
    about:
        'Teknik praktis menyusun kegiatan belajar yang menarik dan membuat '
        'siswa aktif terlibat di dalam kelas.',
    agenda: const [
      AgendaItem('09.00', 'Pembukaan'),
      AgendaItem('09.30', 'Praktik baik pembelajaran kreatif'),
    ],
  ),
];
