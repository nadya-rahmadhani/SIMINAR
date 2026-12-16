
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../providers/seminar_provider.dart';
import '../seminar_detail_page.dart';
import 'review_page.dart';


const Color primaryBlue = Color(0xFF2457E6);
const Color darkNavy = Color(0xFF142B4D);
const Color backgroundColor = Color(0xFFF5F7FA);
const Color softBlue = Color(0xFFEAF1FF);

class ActivityPage extends StatefulWidget {
  const ActivityPage({super.key});

  @override
  State<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<ActivityPage> {
  final supabase = Supabase.instance.client;

  String selectedFilter = 'Semua';
  bool isLoading = true;
  String? errorMessage;

  List<Seminar> seminars = [];

  @override
  void initState() {
    super.initState();
    fetchActivities();
  }

  
Future<void> fetchActivities() async {
  if (mounted) {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });
  }

  try {
    final user = supabase.auth.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    // 1. Mengambil data pendaftaran dan seminar
    final response = await supabase
        .from('registrations')
        .select('''
          registration_id,
          registration_status,
          payment_status,
          attendance_status,
          registration_date,
          seminars!inner(
            seminar_id,
            title,
            poster,
            location,
            event_type,
            start_datetime,
            end_datetime
          )
        ''')
        .eq('user_id', user.id)
        .order('registration_date', ascending: false);

    // 2. Mengumpulkan ID pendaftaran yang aktif
    final activeItems = response.where(
      (item) => item['registration_status'] != 'cancelled',
    ).toList();

    final registrationIds = activeItems
        .map((item) => item['registration_id'] as int)
        .toList();

    // 3. Mengambil ulasan secara terpisah
    final Map<int, Map<String, dynamic>> reviewMap = {};

    if (registrationIds.isNotEmpty) {
      final reviewResponse = await supabase
          .from('reviews')
          .select('''
            review_id,
            registration_id,
            rating,
            review_text,
            review_date
          ''')
          .inFilter('registration_id', registrationIds);

      for (final review in reviewResponse) {
        final registrationId = review['registration_id'] as int;

        reviewMap[registrationId] = review;
      }
    }
    // Mengambil data sertifikat
final Map<int, Map<String, dynamic>> certificateMap = {};

if (registrationIds.isNotEmpty) {
  final certificateResponse = await supabase
      .from('certificates')
      .select('''
        registration_id,
        certificate_number,
        certificate_url,
        issued_at
      ''')
      .inFilter('registration_id', registrationIds);

  for (final certificate in certificateResponse) {
    final registrationId =
        certificate['registration_id'] as int;

    certificateMap[registrationId] = certificate;
  }
  for (final certificate in certificateResponse) {
  final registrationId =
      certificate['registration_id'] as int;

  certificateMap[registrationId] = certificate;
}

// TAMBAHKAN DI SINI
debugPrint('REGISTRATION IDS: $registrationIds');
debugPrint('CERTIFICATE RESPONSE: $certificateResponse');
debugPrint('CERTIFICATE MAP: $certificateMap');
}

    // 4. Membentuk data aktivitas
    final List<Seminar> loadedSeminars = [];

    for (final item in activeItems) {
      final seminarData =
          item['seminars'] as Map<String, dynamic>;

          debugPrint('JUDUL: ${seminarData['title']}');
          debugPrint('POSTER: ${seminarData['poster']}');

      final registrationId =
          item['registration_id'] as int;

      final startDate = DateTime.parse(
        seminarData['start_datetime'].toString(),
      ).toLocal();

      final endDate = DateTime.parse(
        seminarData['end_datetime'].toString(),
      ).toLocal();

      final category = endDate.isBefore(DateTime.now())
          ? 'Selesai'
          : 'Mendatang';

      // Status pembayaran
      final paymentStatus = item['payment_status'];

      String status;

      switch (paymentStatus) {
        case 'paid':
          status = 'Pembayaran Terverifikasi';
          break;
        case 'pending':
          status = 'Menunggu Verifikasi';
          break;
        case 'unpaid':
          status = 'Menunggu Pembayaran';
          break;
        case 'failed':
          status = 'Pembayaran Gagal';
          break;
        case 'refunded':
          status = 'Dana Dikembalikan';
          break;
        default:
          status = 'Status Tidak Diketahui';
      }

      // Mengambil ulasan berdasarkan registration_id
      final reviewData = reviewMap[registrationId];
      final certificateData = certificateMap[registrationId];

      loadedSeminars.add(
        Seminar(
          registrationId: registrationId,
          seminarId: seminarData['seminar_id'] as int,
          title: seminarData['title'] ?? 'Tanpa Judul',
          posterUrl: seminarData['poster']?.toString() ?? '',
          date: formatDate(startDate),
          location:
              seminarData['location'] ?? 'Lokasi belum tersedia',
          status: status,
          category: category,
          attendanceStatus:
              item['attendance_status'] ?? 'not_checked',
          hasReview: reviewData != null,
          reviewRating: reviewData?['rating'] as int?,
          reviewText: reviewData?['review_text'] as String?,
          reviewDate: reviewData?['review_date']?.toString(),
          certificateUrl: certificateData?['certificate_url']?.toString(),
          certificateNumber: certificateData?['certificate_number']?.toString(),
          
        ),
      );
    }

    if (!mounted) return;

    setState(() {
      seminars = loadedSeminars;
      isLoading = false;
    });

    debugPrint('JUMLAH AKTIVITAS: ${loadedSeminars.length}');
    debugPrint('JUMLAH ULASAN: ${reviewMap.length}');
  } catch (error, stackTrace) {
    debugPrint('ERROR FETCH ACTIVITIES: $error');
    debugPrint('STACK TRACE: $stackTrace');

    if (!mounted) return;

    setState(() {
      errorMessage = error.toString();
      isLoading = false;
    });
  }
}


  String formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];

    final day = date.day.toString().padLeft(2, '0');
    final month = months[date.month - 1];
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day $month ${date.year} • $hour.$minute WIB';
  }

  List<Seminar> get filteredSeminars {
    if (selectedFilter == 'Semua') {
      return seminars;
    }

    return seminars
        .where((seminar) => seminar.category == selectedFilter)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Aktivitas Saya',
          style: TextStyle(
            color: darkNavy,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          onPressed: () {},
          icon: const Icon(Icons.menu),
          color: darkNavy,
        ),
        actions: [
          IconButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Belum ada notifikasi'),
                ),
              );
            },
            icon: const Icon(Icons.notifications_none),
            color: darkNavy,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildFilter(),
            Expanded(
              child: _buildContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: primaryBlue,
        ),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                color: Colors.red,
                size: 40,
              ),
              const SizedBox(height: 12),
              const Text(
                'Gagal memuat aktivitas seminar',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: darkNavy,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.blueGrey,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: fetchActivities,
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (filteredSeminars.isEmpty) {
      return const Center(
        child: Text('Tidak ada aktivitas seminar'),
      );
    }

    return RefreshIndicator(
      onRefresh: fetchActivities,
      color: primaryBlue,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: filteredSeminars.length,
        itemBuilder: (context, index) {
          return SeminarCard(
            seminar: filteredSeminars[index],
            onReviewChanged: fetchActivities,
          );
        },
      ),
    );
  }

  Widget _buildFilter() {
    final filters = [
      'Semua',
      'Mendatang',
      'Selesai',
    ];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFE9EEF5),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: filters.map((filter) {
            final isSelected = selectedFilter == filter;

            return Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    selectedFilter = filter;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.white
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 5,
                            ),
                          ]
                        : [],
                  ),
                  child: Center(
                    child: Text(
                      filter,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.w600,
                        color: isSelected
                            ? primaryBlue
                            : Colors.blueGrey,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

// Model data seminar
class Seminar {
  final int registrationId;
  final int seminarId;
  final String title;
  final String date;
  final String location;
  final String status;
  final String category;
  final String attendanceStatus;

  final bool hasReview;
  final int? reviewRating;
  final String? reviewText;
  final String? reviewDate;
  final String? certificateUrl;
  final String? certificateNumber;
  final String posterUrl;

  Seminar({
    required this.registrationId,
    required this.seminarId,
    required this.title,
    required this.date,
    required this.location,
    required this.status,
    required this.category,
    required this.attendanceStatus,
    required this.hasReview,
    this.reviewRating,
    this.reviewText,
    this.reviewDate,
    this.certificateUrl,
    this.certificateNumber,
    required this.posterUrl,
  });
}

// Kartu aktivitas seminar
class SeminarCard extends StatelessWidget {
  final Seminar seminar;
  final Future<void> Function() onReviewChanged;

  const SeminarCard({
    super.key,
    required this.seminar,
    required this.onReviewChanged,
  });

  Future<void> _openSeminarDetail(BuildContext context) async {
    final provider = context.read<SeminarProvider>();

    final success = await provider.selectById(
      seminar.seminarId.toString(),
    );

    if (!context.mounted) return;

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memuat detail seminar.'),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const SeminarDetailPage(),
      ),
    );
  }

  void _showReviewDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Ulasan Saya',
            style: TextStyle(
              color: darkNavy,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  seminar.title,
                  style: const TextStyle(
                    color: Colors.blueGrey,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: List.generate(5, (index) {
                    return Icon(
                      index < (seminar.reviewRating ?? 0)
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: const Color(0xFFE5B957),
                      size: 30,
                    );
                  }),
                ),
                const SizedBox(height: 12),
                Text(
                  '${seminar.reviewRating ?? 0}/5',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: darkNavy,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Komentar',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: darkNavy,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  seminar.reviewText ?? '-',
                  style: const TextStyle(
                    color: Colors.blueGrey,
                    height: 1.5,
                  ),
                ),
                if (seminar.reviewDate != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Tanggal ulasan: ${seminar.reviewDate}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.blueGrey,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

void _showCertificateDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (dialogContext) {
      return Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.workspace_premium_rounded,
                color: Color(0xFFD6AC52),
                size: 48,
              ),
              const SizedBox(height: 12),
              const Text(
                'SERTIFIKAT',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                  color: darkNavy,
                ),
              ),
              const Text(
                'PENGHARGAAN PARTISIPASI',
                style: TextStyle(
                  fontSize: 9,
                  letterSpacing: 1.5,
                  color: Colors.blueGrey,
                ),
              ),
              const SizedBox(height: 20),

              // Preview sertifikat
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDFBF5),
                  border: Border.all(
                    color: const Color(0xFFD6AC52),
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.workspace_premium,
                      color: Color(0xFFD6AC52),
                      size: 32,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'CERTIFICATE OF PARTICIPATION',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: darkNavy,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Diberikan kepada',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.blueGrey,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Nama Peserta',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: darkNavy,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Atas partisipasinya dalam kegiatan seminar:',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.blueGrey,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      seminar.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: darkNavy,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Divider(
                      color: Color(0xFFD6AC52),
                    ),
                    const Text(
                      'SIMINAR',
                      style: TextStyle(
                        color: darkNavy,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                      ),
                    ),
                    const Text(
                      'Certificate of Achievement',
                      style: TextStyle(
                        fontSize: 9,
                        color: Colors.blueGrey,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),
              const Text(
                'Preview sertifikat sementara. '
                'File sertifikat asli akan muncul setelah diterbitkan oleh penyelenggara.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.blueGrey,
                  fontSize: 11,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Tutup'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}


Future<void> _openCertificate(BuildContext context) async {
  final certificatePath = seminar.certificateUrl;

  if (certificatePath == null || certificatePath.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Sertifikat belum diterbitkan.'),
      ),
    );
    return;
  }

  try {
    String fileUrl;

    // Jika database menyimpan URL lengkap
    if (certificatePath.startsWith('http')) {
      fileUrl = certificatePath;
    } else {
      // Jika database menyimpan path file Storage
      fileUrl = await Supabase.instance.client.storage
          .from('certificates')
          .createSignedUrl(certificatePath, 3600);
    }

    final uri = Uri.parse(fileUrl);

    final opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal membuka sertifikat.'),
        ),
      );
    }
  } catch (e) {
    debugPrint('ERROR OPEN CERTIFICATE: $e');

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Gagal membuka sertifikat: $e'),
      ),
    );
  }
}



  @override
  Widget build(BuildContext context) {
  final isUpcoming = seminar.category == 'Mendatang';

  final canViewCertificate =
      !isUpcoming &&
      seminar.attendanceStatus == 'attended' &&
      seminar.certificateUrl != null &&
      seminar.certificateUrl!.isNotEmpty;

    return InkWell(
      onTap: () => _openSeminarDetail(context),
      borderRadius: BorderRadius.circular(24),
      child: Container(
        margin: const EdgeInsets.only(bottom: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
  height: 150,
  width: double.infinity,
  color: softBlue,
  child: seminar.posterUrl.isNotEmpty
      ? Image.network(
          seminar.posterUrl,
          width: double.infinity,
          height: 150,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const Center(
            child: Icon(
              Icons.event,
              size: 48,
              color: primaryBlue,
            ),
          ),
        )
      : const Center(
          child: Icon(
            Icons.event,
            size: 48,
            color: primaryBlue,
          ),
        ),
),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: isUpcoming
                          ? const Color(0xFFCCF8F1)
                          : softBlue,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      seminar.status.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isUpcoming
                            ? const Color(0xFF008577)
                            : primaryBlue,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    seminar.title,
                    style: const TextStyle(
                      fontSize: 14,
                      color: darkNavy,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_month_outlined,
                        size: 15,
                        color: Colors.blueGrey,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          seminar.date,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.blueGrey,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (isUpcoming) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 15,
                          color: Colors.blueGrey,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            seminar.location,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.blueGrey,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  const Divider(
                    color: Color(0xFFEDF1F5),
                    height: 1,
                  ),
                  const SizedBox(height: 12),

                  if (isUpcoming)
                    Row(
                      children: [
                        Expanded(
                          child: _actionButton(
                            icon: Icons.menu_book_outlined,
                            label: 'Lihat Detail',
                            onTap: () => _openSeminarDetail(context),
                          ),
                        ),
                        const SizedBox(width: 8),
                       Expanded(
                        child: _actionButton(
                          icon: Icons.lock_outline,
                          label: 'Belum Tersedia',
                          onTap: () {},
                          enabled: false,
                          ),
                          ),
                      ],
                    )
                  else
                    Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _actionButton(
                               icon: Icons.workspace_premium_outlined,
                               label: canViewCertificate
                                ? 'Lihat Sertifikat'
                                : seminar.attendanceStatus != 'attended'
                                ? 'Tidak Memenuhi Syarat'
                                : 'Sertifikat Belum Tersedia',
                                enabled: canViewCertificate,
                                onTap: () => _openCertificate(context),
                                ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _actionButton(
                                icon: seminar.hasReview
                                    ? Icons.visibility_outlined
                                    : Icons.star_border,
                                label: seminar.hasReview
                                    ? 'Lihat Ulasan'
                                    : 'Beri Ulasan',
                                onTap: () {
                                  if (seminar.hasReview) {
                                    _showReviewDialog(context);
                                  } else {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ReviewPage(
                                          seminarTitle: seminar.title,
                                          registrationId:
                                              seminar.registrationId,
                                        ),
                                      ),
                                    ).then((_) {
                                      onReviewChanged();
                                    });
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        if (seminar.hasReview) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEAF7EF),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.check_circle,
                                  color: Color(0xFF26965B),
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: Text(
                                    'Kamu sudah memberikan ulasan',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF26965B),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${seminar.reviewRating ?? 0}/5',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF26965B),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool enabled = true,
  }) {
    return OutlinedButton(
      onPressed: enabled ? onTap : null,
      style: OutlinedButton.styleFrom(
        foregroundColor: enabled
            ? primaryBlue
            : Colors.blueGrey,
        side: BorderSide(
          color: enabled
              ? const Color(0xFFD0DEFF)
              : const Color(0xFFE2E7EF),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(vertical: 12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}