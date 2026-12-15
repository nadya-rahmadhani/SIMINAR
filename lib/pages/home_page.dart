import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/home_service.dart';
import '../widgets/auth_widgets.dart';
import 'auth_page.dart';
import 'explore_page.dart';
import 'profile_page.dart';
import 'seminar_detail_page.dart';
import 'kelola seminar/kelolaseminar_homepage.dart';
import 'notification_page.dart';
import 'admin_moderation_page.dart';
import 'admin_dashboard_page.dart';
import 'admin_users_page.dart';
import 'admin_events_page.dart';
import 'admin_profile_page.dart';

/// Arahkan ke Beranda sesuai role (menghapus riwayat halaman sebelumnya)
void goToHome(BuildContext context, String role) {
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(
      builder: (_) => role == 'admin' ? const AdminHomePage() : const HomePage(),
    ),
    (route) => false,
  );
}

Future<void> _logout(BuildContext context) async {
  await AuthService.signOut();
  if (!context.mounted) return;
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => const AuthPage()),
    (route) => false,
  );
}

// ============================================================================
// BERANDA USER (PESERTA & ORGANIZER)
// ============================================================================
class HomePage extends StatefulWidget {
  final Function(int tabIndex, {String? initialCategory, String? initialSearch})?
      onNavigateTab;
  final Function(SeminarModel seminar)? onOpenSeminarDetail;

  const HomePage({
    super.key,
    this.onNavigateTab,
    this.onOpenSeminarDetail,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final HomeService _homeService = HomeService();
  final TextEditingController _searchController = TextEditingController();

  HomeDashboardData? _dashboardData;
  List<SeminarModel> _seminars = [];
  bool _isInitialLoading = true;
  bool _isFilteringSeminars = false;
  String? _selectedCategory;
  int _currentBottomIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadFullDashboard();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFullDashboard() async {
    final data = await _homeService.fetchHomeDashboard(
      searchQuery: _searchController.text,
      selectedCategory: _selectedCategory,
    );
    if (!mounted) return;
    setState(() {
      _dashboardData = data;
      _seminars = data.recommendedSeminars;
      _isInitialLoading = false;
    });
  }

  Future<void> _reloadSeminarsOnly() async {
    setState(() => _isFilteringSeminars = true);
    final results = await _homeService.fetchRecommendedSeminars(
      searchQuery: _searchController.text,
      selectedCategory: _selectedCategory,
    );
    if (!mounted) return;
    setState(() {
      _seminars = results;
      _isFilteringSeminars = false;
    });
  }

  void _openExplorePage() {
    if (widget.onNavigateTab != null) {
      widget.onNavigateTab!(1, initialCategory: _selectedCategory);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ExplorePage()),
    ).then((_) {
      if (mounted) {
        setState(() => _currentBottomIndex = 0);
        _loadFullDashboard();
      }
    });
  }

  void _showPendingFeatureNotice(String featureName) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Halaman $featureName belum digabung ke main.'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 11) return 'Selamat pagi,';
    if (hour >= 11 && hour < 15) return 'Selamat siang,';
    if (hour >= 15 && hour < 18) return 'Selamat sore,';
    return 'Selamat malam,';
  }

  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _formatShortDateTime(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    final hh = date.hour.toString().padLeft(2, '0');
    final mm = date.minute.toString().padLeft(2, '0');
    return '${date.day} ${months[date.month - 1]} • $hh.$mm WIB';
  }

  String _formatPrice(double price) {
    if (price <= 0) return 'Gratis';
    final intVal = price.toInt().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < intVal.length; i++) {
      final reverseIndex = intVal.length - i;
      buffer.write(intVal[i]);
      if (reverseIndex > 1 && reverseIndex % 3 == 1) {
        buffer.write('.');
      }
    }
    return 'Rp$buffer';
  }

  void _showNotificationsSheet(List<HomeNotificationItem> items) {
    if (items.any((n) => !n.isRead)) {
      _homeService.markNotificationsAsRead().then((_) => _loadFullDashboard());
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Notifikasi',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 12),
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: Text(
                      'Belum ada notifikasi untuk saat ini.',
                      style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 340),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: items.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    itemBuilder: (_, index) {
                      final notif = items[index];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(vertical: 4),
                        leading: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: notif.isRead
                                ? const Color(0xFFF1F5F9)
                                : const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.notifications_outlined,
                            size: 19,
                            color: notif.isRead
                                ? const Color(0xFF64748B)
                                : const Color(0xFF004AC6),
                          ),
                        ),
                        title: Text(
                          notif.title,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: notif.isRead
                                ? FontWeight.w600
                                : FontWeight.w700,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        subtitle: Text(
                          notif.message,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSeminarQuickPreview(SeminarModel seminar) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  seminar.categoryName.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF004AC6),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                seminar.title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Diselenggarakan oleh ${seminar.organizerName}',
                style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(Icons.calendar_today_outlined,
                      size: 15, color: Color(0xFF2563EB)),
                  const SizedBox(width: 6),
                  Text(
                    _formatDate(seminar.startDatetime),
                    style: const TextStyle(
                        fontSize: 12.5, color: Color(0xFF334155)),
                  ),
                  const SizedBox(width: 16),
                  const Icon(Icons.location_on_outlined,
                      size: 15, color: Color(0xFF64748B)),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      seminar.displayLocation,
                      style: const TextStyle(
                          fontSize: 12.5, color: Color(0xFF334155)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Biaya pendaftaran',
                        style:
                            TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                      ),
                      Text(
                        _formatPrice(seminar.price),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF004AC6),
                        ),
                      ),
                    ],
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      if (widget.onOpenSeminarDetail != null) {
                        widget.onOpenSeminarDetail!(seminar);
                      } else {
                        _openExplorePage();
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF004AC6),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Lihat di Jelajahi',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAccountQuickMenu(String fullName) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                fullName,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Akun Peserta & Penyelenggara',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _logout(context);
                  },
                  icon:
                      const Icon(Icons.logout_rounded, color: Color(0xFFDC2626)),
                  label: const Text(
                    'Keluar dari Akun',
                    style: TextStyle(
                      color: Color(0xFFDC2626),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFFECACA)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ).then((_) {
      if (mounted) setState(() => _currentBottomIndex = 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = _dashboardData ??
        HomeDashboardData(
          fullName: 'Pengguna SIMINAR',
          notifications: const [],
          recommendedSeminars: const [],
          activeManagedSeminarsCount: 0,
        );

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: _isInitialLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF004AC6)),
              )
            : RefreshIndicator(
                color: const Color(0xFF004AC6),
                onRefresh: _loadFullDashboard,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTopHeader(data),
                      const SizedBox(height: 18),
                      _buildHeroBanner(),
                      const SizedBox(height: 16),
                      _buildSearchBar(),
                      const SizedBox(height: 22),
                      _buildPopularCategoriesSection(),
                      const SizedBox(height: 22),
                      _buildRecommendedSection(_seminars),
                      const SizedBox(height: 22),
                      _buildEnrolledSeminarSection(data.latestEnrolledSeminar),
                      const SizedBox(height: 20),
                      _buildManageSeminarSection(
                          data.activeManagedSeminarsCount),
                    ],
                  ),
                ),
              ),
      ),
      bottomNavigationBar: _buildBottomNavBar(data.fullName),
    );
  }

  // 1. HEADER SAPAAN PERSONAL, NOTIFIKASI, & BADGE/FOTO PROFIL
  Widget _buildTopHeader(HomeDashboardData data) {
    final hasPhoto =
        data.profilePicture != null && data.profilePicture!.trim().isNotEmpty;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _getGreeting(),
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                data.fullName,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x080F172A),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                padding: EdgeInsets.zero,
                icon: const Icon(
                  Icons.notifications_none_rounded,
                  color: Color(0xFF1E293B),
                  size: 22,
                ),
                onPressed: () => _showNotificationsSheet(data.notifications),
                onPressed: () async {
                await Navigator.push<void>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const NotificationPage(),
                  ),
                );

                if (mounted) {
                  _reloadData();
                }
              },
              ),
              if (data.unreadNotificationCount > 0)
                Positioned(
                  top: 10,
                  right: 11,
                  child: Container(
                    width: 7.5,
                    height: 7.5,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.2),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: () {
            if (widget.onNavigateTab != null) {
              setState(() => _currentBottomIndex = 4);
              widget.onNavigateTab!(4);
            } else {
              _showAccountQuickMenu(data.fullName);
            }
          },
          child: Container(
            width: 42,
            height: 42,
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFF004AC6),
              borderRadius: BorderRadius.circular(13),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x26004AC6),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: hasPhoto
                ? Image.network(
                    data.profilePicture!,
                    width: 42,
                    height: 42,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Text(
                      _getInitials(data.fullName),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  )
                : Text(
                    _getInitials(data.fullName),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  // 2. HERO BANNER UTAMA ("TUMBUH BERSAMA")
  Widget _buildHeroBanner() {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0B2562),
            Color(0xFF004AC6),
            Color(0xFF2563EB),
          ],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x29004AC6),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -28,
            bottom: -36,
            child: Container(
              width: 135,
              height: 135,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0x12FFFFFF),
              ),
            ),
          ),
          Positioned(
            right: 45,
            top: -45,
            child: Container(
              width: 105,
              height: 105,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0x0DFFFFFF),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1FAE5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'TUMBUH BERSAMA',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF065F46),
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Temukan ide baru.\nBangun koneksi nyata.',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Jelajahi seminar pilihan dan mulai perjalananmu hari ini.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xD9FFFFFF),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: _openExplorePage,
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Jelajahi sekarang',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 3. KOLOM PENCARIAN CEPAT
  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => _reloadSeminarsOnly(),
        onChanged: (val) {
          setState(() {});
          if (val.isEmpty) _reloadSeminarsOnly();
        },
        style: const TextStyle(fontSize: 13.5, color: Color(0xFF0F172A)),
        decoration: InputDecoration(
          hintText: 'Cari seminar impianmu...',
          hintStyle: const TextStyle(
            fontSize: 13.5,
            color: Color(0xFF94A3B8),
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: Color(0xFF94A3B8),
            size: 21,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: Color(0xFF94A3B8),
                  ),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                    _reloadSeminarsOnly();
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  // 4. KATEGORI POPULER
  Widget _buildPopularCategoriesSection() {
    final categories = [
      {
        'name': 'Teknologi',
        'icon': Icons.auto_awesome_outlined,
        'bg': const Color(0xFFEFF6FF),
        'fg': const Color(0xFF2563EB),
      },
      {
        'name': 'Bisnis',
        'icon': Icons.bar_chart_rounded,
        'bg': const Color(0xFFECFDF5),
        'fg': const Color(0xFF10B981),
      },
      {
        'name': 'Desain',
        'icon': Icons.grid_view_rounded,
        'bg': const Color(0xFFF5F3FF),
        'fg': const Color(0xFF7C3AED),
      },
      {
        'name': 'Pendidikan',
        'icon': Icons.menu_book_outlined,
        'bg': const Color(0xFFFFFBEB),
        'fg': const Color(0xFFD97706),
      },
    ];

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Kategori populer',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            GestureDetector(
              onTap: _openExplorePage,
              child: const Text(
                'Lihat semua',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2563EB),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: List.generate(categories.length, (index) {
            final item = categories[index];
            final name = item['name'] as String;
            final isSelected = _selectedCategory == name;

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: index < categories.length - 1 ? 10 : 0,
                ),
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedCategory = isSelected ? null : name;
                    });
                    _reloadSeminarsOnly();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF004AC6)
                            : const Color(0xFFF1F5F9),
                        width: isSelected ? 1.5 : 1,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x080F172A),
                          blurRadius: 10,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: item['bg'] as Color,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            item['icon'] as IconData,
                            color: item['fg'] as Color,
                            size: 21,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          name,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w600,
                            color: isSelected
                                ? const Color(0xFF004AC6)
                                : const Color(0xFF334155),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  // 5. PILIHAN UNTUKMU
  Widget _buildRecommendedSection(List<SeminarModel> seminars) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _selectedCategory == null
                  ? 'Pilihan untukmu'
                  : 'Pilihan • $_selectedCategory',
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            GestureDetector(
              onTap: _openExplorePage,
              child: const Text(
                'Lihat semua',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2563EB),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_isFilteringSeminars)
          const SizedBox(
            height: 274,
            child: Center(
              child: CircularProgressIndicator(color: Color(0xFF004AC6)),
            ),
          )
        else if (seminars.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: const Text(
              'Belum ada seminar yang sesuai dengan filter atau pencarianmu.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
          )
        else
          SizedBox(
            height: 274,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: seminars.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, index) {
                return _buildSeminarCard(seminars[index]);
              },
            ),
          ),
      ],
    );
  }

  Widget _buildSeminarCard(SeminarModel seminar) {
    return GestureDetector(
      onTap: () {
        if (widget.onOpenSeminarDetail != null) {
          widget.onOpenSeminarDetail!(seminar);
        } else {
          _showSeminarQuickPreview(seminar);
        }
      },
      child: Container(
        width: 244,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFF1F5F9)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0C0F172A),
              blurRadius: 14,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(18)),
                  child: SizedBox(
                    height: 122,
                    width: double.infinity,
                    child: seminar.posterUrl.isNotEmpty
                        ? Image.network(
                            seminar.posterUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _posterFallback(),
                          )
                        : _posterFallback(),
                  ),
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xF0FFFFFF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      seminar.categoryName.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF004AC6),
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(13, 11, 13, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 13,
                          color: Color(0xFF2563EB),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _formatDate(seminar.startDatetime),
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF2563EB),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      seminar.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                        height: 1.25,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'oleh ${seminar.organizerName}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF64748B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: Color(0xFF94A3B8),
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            seminar.displayLocation,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _formatPrice(seminar.price),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF004AC6),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _posterFallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E3A8A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Center(
        child: Icon(Icons.event_rounded, color: Colors.white54, size: 34),
      ),
    );
  }

  // 6. SEMINAR YANG DIIKUTI
  Widget _buildEnrolledSeminarSection(EnrolledSeminarModel? enrolled) {
    final isVerified = enrolled?.paymentStatus == 'terverifikasi' ||
        enrolled?.paymentStatus == 'verified';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Seminar yang diikuti',
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 12),
        if (enrolled == null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF1F5F9)),
            ),
            child: const Text(
              'Kamu belum mendaftar seminar apa pun.',
              style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
          )
        else
          GestureDetector(
            onTap: () {
              if (widget.onNavigateTab != null) {
                widget.onNavigateTab!(2);
              } else {
                _showPendingFeatureNotice('Aktivitas Saya');
              }
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF1F5F9)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x080F172A),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 58,
                      height: 58,
                      child: enrolled.posterUrl.isNotEmpty
                          ? Image.network(
                              enrolled.posterUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _posterFallback(),
                            )
                          : _posterFallback(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isVerified
                                ? const Color(0xFFDCFCE7)
                                : const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isVerified
                                ? 'PEMBAYARAN TERVERIFIKASI'
                                : 'MENUNGGU VERIFIKASI',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: isVerified
                                  ? const Color(0xFF15803D)
                                  : const Color(0xFFB45309),
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          enrolled.title,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatShortDateTime(enrolled.startDatetime),
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF64748B),
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // 7. KELOLA SEMINAR
  Widget _buildManageSeminarSection(int activeCount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Kelola seminar',
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () {
            if (widget.onNavigateTab != null) {
              widget.onNavigateTab!(3);
            } else {
              _showPendingFeatureNotice('Kelola Seminar');
            }
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFDBEAFE)),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: const Color(0xFF004AC6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.calendar_month_rounded,
                    color: Colors.white,
                    size: 23,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$activeCount seminar aktif',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Pantau peserta dan performa acaramu',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF1E3A8A),
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // 8. BOTTOM NAVIGATION BAR
  Widget _buildBottomNavBar(String userFullName) {
    final navItems = [
      {
        'label': 'Beranda',
        'icon': Icons.home_outlined,
        'activeIcon': Icons.home_rounded,
      },
      {
        'label': 'Jelajahi',
        'icon': Icons.search_rounded,
        'activeIcon': Icons.search_rounded,
      },
      {
        'label': 'Aktivitas',
        'icon': Icons.confirmation_number_outlined,
        'activeIcon': Icons.confirmation_number_rounded,
      },
      {
        'label': 'Kelola',
        'icon': Icons.grid_view_outlined,
        'activeIcon': Icons.grid_view_rounded,
      },
      {
        'label': 'Profil',
        'icon': Icons.person_outline_rounded,
        'activeIcon': Icons.person_rounded,
      },
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0), width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: List.generate(navItems.length, (index) {
              final item = navItems[index];
              final isActive = _currentBottomIndex == index;

              return Expanded(
                child: InkWell(
                  onTap: () {
                    if (index == 0) {
                      setState(() => _currentBottomIndex = 0);
                      return;
                    }
                    if (index == 1) {
                      setState(() => _currentBottomIndex = 1);
                      _openExplorePage();
                      return;
                    }
                    if (widget.onNavigateTab != null) {
                      setState(() => _currentBottomIndex = index);
                      widget.onNavigateTab!(index);
                      return;
                    }
                    if (index == 2) {
                      _showPendingFeatureNotice('Aktivitas Saya');
                    } else if (index == 3) {
                      _showPendingFeatureNotice('Kelola Seminar');
                    } else if (index == 4) {
                      setState(() => _currentBottomIndex = 4);
                      _showAccountQuickMenu(userFullName);
                    }
                  },
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: isActive ? 22 : 0,
                        height: 2.5,
                        margin: const EdgeInsets.only(bottom: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF004AC6),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Icon(
                        isActive
                            ? item['activeIcon'] as IconData
                            : item['icon'] as IconData,
                        size: 22,
                        color: isActive
                            ? const Color(0xFF004AC6)
                            : const Color(0xFF94A3B8),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item['label'] as String,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight:
                              isActive ? FontWeight.w700 : FontWeight.w500,
                          color: isActive
                              ? const Color(0xFF004AC6)
                              : const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// BERANDA ADMIN (DIPERTAHANKAN UNTUK AUTH GATE & ROLE ADMIN)
// ============================================================================
class AdminHomePage extends StatelessWidget {
  const AdminHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return _PlaceholderHome(
      title: 'Dashboard Admin',
      onLogout: () => _logout(context),
    );
  }
}

class _HomeShellState extends State<_HomeShell> {
  final _scaffold = GlobalKey<ScaffoldState>();
  int _index = 0;
  static const _userLabels = ['Beranda', 'Jelajah', 'Aktivitas', 'Kelola', 'Profil'];
  static const _adminLabels = ['Dashboard', 'Pengguna', 'Acara', 'Moderasi', 'Profil'];
  static const _userIcons = [Icons.home_outlined, Icons.search, Icons.confirmation_number_outlined,
    Icons.grid_view_outlined, Icons.person_outline];
  static const _adminIcons = [Icons.bar_chart, Icons.people_outline, Icons.calendar_today_outlined,
    Icons.verified_user_outlined, Icons.person_outline];

  List<String> get _labels => widget.isAdmin ? _adminLabels : _userLabels;
  List<IconData> get _icons => widget.isAdmin ? _adminIcons : _userIcons;

  void _openMenu() => _scaffold.currentState?.openDrawer();
  void _select(int index) => setState(() => _index = index);

  /// Pembungkus halaman Admin: AppBar + tombol menu drawer.
  Widget _adminPage(String title, Widget body) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(onPressed: _openMenu, icon: const Icon(Icons.menu)),
      ),
      body: body,
    );
  }

  Widget _page() {
    // ---------------- ADMIN ----------------
    if (widget.isAdmin) {
      switch (_index) {
        case 0:
          return _adminPage(
            'Dashboard Admin',
            AdminDashboardPage(onNavigate: _select),
          );
        case 1:
          return _adminPage('Pengguna', const AdminUsersPage());
        case 2:
          return _adminPage('Acara', const AdminEventsPage());
        case 3:
          return _adminPage('Moderasi', const AdminModerationPage());
        case 4:
          return _adminPage(
            'Profil',
            AdminProfilePage(onLogout: () => _logout(context)),
          );
      }
    }

    // ---------------- USER ----------------
    if (_index == 0) {
      return _UserDashboard(
        onNavigateTab: (index, {initialCategory, initialSearch}) =>
            _select(index),
      );
    }
    if (_index == 1) return const ExplorePage();
    if (_index == 2) return const ActivityPage();
    if (_index == 3) return const KelolaSeminarHomePage();
    return ProfilePage(isAdmin: widget.isAdmin, onMenu: _openMenu);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    key: _scaffold,
    drawer: Drawer(child: SafeArea(child: ListView(children: [
      const Padding(padding: EdgeInsets.all(20), child: Text('SIMINAR',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
      for (var i = 0; i < _labels.length; i++)
        ListTile(leading: Icon(_icons[i]), title: Text(_labels[i]), selected: _index == i,
            onTap: () { Navigator.pop(context); _select(i); }),
    ]))),
    body: _page(),
    bottomNavigationBar: BottomNavigationBar(
      currentIndex: _index,
      onTap: _select,
      type: BottomNavigationBarType.fixed,
      backgroundColor: Colors.white,
      selectedItemColor: primaryBlue,
      unselectedItemColor: const Color(0xFF94A3B8),
      selectedFontSize: 11,
      unselectedFontSize: 11,
      items: [for (var i = 0; i < _labels.length; i++)
        BottomNavigationBarItem(icon: Icon(_icons[i]), label: _labels[i])],
    ),
  );
}