
import 'package:flutter/material.dart';
import 'material_pages.dart';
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
  String selectedFilter = 'Semua';

  final List<Seminar> seminars = [
    Seminar(
      title: 'Future of AI & Human Creativity',
      date: '24 Mei 2025 • 09.00 WIB',
      location: 'Jakarta Convention Center',
      imageUrl:
          'https://images.unsplash.com/photo-1540575467063-178a50c2df87?auto=format&fit=crop&w=900&q=80',
      status: 'Pembayaran Terverifikasi',
      category: 'Mendatang',
    ),
    Seminar(
      title: 'Designing Products People Love',
      date: '12 April 2025',
      location: 'Jakarta',
      imageUrl:
          'https://images.unsplash.com/photo-1501386761578-eac5c94b800a?auto=format&fit=crop&w=900&q=80',
      status: 'Selesai • Hadir',
      category: 'Selesai',
    ),
  ];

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
              child: filteredSeminars.isEmpty
                  ? const Center(
                      child: Text('Tidak ada aktivitas seminar'),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        16,
                        16,
                        16,
                        24,
                      ),
                      itemCount: filteredSeminars.length,
                      itemBuilder: (context, index) {
                        return SeminarCard(
                          seminar: filteredSeminars[index],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilter() {
    final filters = ['Semua', 'Mendatang', 'Selesai'];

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
                    color: isSelected ? Colors.white : Colors.transparent,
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

class Seminar {
  final String title;
  final String date;
  final String location;
  final String imageUrl;
  final String status;
  final String category;

  Seminar({
    required this.title,
    required this.date,
    required this.location,
    required this.imageUrl,
    required this.status,
    required this.category,
  });
}

class SeminarCard extends StatelessWidget {
  final Seminar seminar;

  const SeminarCard({
    super.key,
    required this.seminar,
  });

  @override
  Widget build(BuildContext context) {
    final isUpcoming = seminar.category == 'Mendatang';

    return Container(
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
          Image.network(
            seminar.imageUrl,
            height: 150,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                height: 150,
                color: softBlue,
                child: const Center(
                  child: Icon(
                    Icons.image,
                    size: 40,
                    color: primaryBlue,
                  ),
                ),
              );
            },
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
                          label: 'Materi',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MaterialPages(
                                  seminarTitle: 'Materi Seminar',
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _actionButton(
                          icon: Icons.workspace_premium_outlined,
                          label: 'Sertifikat',
                          enabled: false,
                          onTap: () {},
                        ),
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: _actionButton(
                          icon: Icons.workspace_premium_outlined,
                          label: 'Sertifikat',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const PlaceholderFeaturePage(
                                  title: 'Sertifikat',
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _actionButton(
                          icon: Icons.star_border,
                          label: 'Beri Ulasan',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ReviewPage(
                                  seminarTitle: 'Beri Ulasan',
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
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
        foregroundColor: enabled ? primaryBlue : Colors.blueGrey,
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
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Halaman sementara untuk navigasi.
/// Nantinya akan diganti dengan halaman Materi,
/// Sertifikat, dan Ulasan yang sesungguhnya.

class PlaceholderFeaturePage extends StatelessWidget {
  final String title;

  const PlaceholderFeaturePage({
    super.key,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        centerTitle: true,
      ),
      body: Center(
        child: Text('Halaman $title'),
      ),
    );
  }
}
