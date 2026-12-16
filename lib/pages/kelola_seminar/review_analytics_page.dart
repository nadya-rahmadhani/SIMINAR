
import 'package:flutter/material.dart';
import '../../services/review_service.dart';

class ReviewAnalyticsPage extends StatefulWidget {
  final int seminarId;
  final String seminarTitle;

  const ReviewAnalyticsPage({
    super.key,
    required this.seminarId,
    required this.seminarTitle,
  });

  @override
  State<ReviewAnalyticsPage> createState() =>
      _ReviewAnalyticsPageState();
}

class _ReviewAnalyticsPageState
    extends State<ReviewAnalyticsPage> {
  final ReviewService _reviewService = ReviewService();

  late Future<Map<String, dynamic>> _detailFuture;

  @override
  void initState() {
    super.initState();
    _detailFuture = _reviewService.fetchSeminarReviewDetail(
      widget.seminarId,
    );
  }

  Future<void> _refreshData() async {
    setState(() {
      _detailFuture = _reviewService.fetchSeminarReviewDetail(
        widget.seminarId,
      );
    });

    await _detailFuture;
  }

  String _formatDate(dynamic date) {
    if (date == null) return '-';

    final parsedDate = DateTime.tryParse(date.toString());
    if (parsedDate == null) return '-';

    final localDate = parsedDate.toLocal();

    return '${localDate.day.toString().padLeft(2, '0')}/'
        '${localDate.month.toString().padLeft(2, '0')}/'
        '${localDate.year}';
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRatingDistribution(
    Map<String, dynamic> distribution,
    int totalReviews,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Distribusi Rating',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 18),
          ...List.generate(5, (index) {
            final rating = 5 - index;

            final count =
                (distribution[rating.toString()] as num?)?.toInt() ?? 0;

            final percentage = totalReviews == 0
                ? 0.0
                : count / totalReviews;

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    child: Text(
                      '$rating',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.star,
                    color: Colors.amber,
                    size: 17,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: percentage,
                        minHeight: 9,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: const AlwaysStoppedAnimation(
                          Color(0xFFF2B544),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 28,
                    child: Text(
                      '$count',
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildReviewCard(Map<String, dynamic> review) {
    final rating = (review['rating'] as num).toInt();

    final participantName =
        review['participant_name']?.toString() ?? 'Peserta';

    final comment = review['review_text']?.toString() ?? '';

    final date = _formatDate(review['review_date']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 18,
                backgroundColor: Color(0xFFFFF2D9),
                child: Icon(
                  Icons.person_outline,
                  color: Color(0xFFB7791F),
                  size: 21,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  participantName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
              Text(
                date,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: List.generate(
              5,
              (index) => Icon(
                index < rating ? Icons.star : Icons.star_border,
                color: Colors.amber,
                size: 19,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            comment.isEmpty
                ? 'Peserta tidak menuliskan komentar.'
                : comment,
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: comment.isEmpty
                  ? Colors.grey.shade500
                  : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalytics(Map<String, dynamic> data) {
    final averageRating =
        (data['average_rating'] as num).toDouble();

    final totalReviews =
        (data['total_reviews'] as num).toInt();

    final positivePercentage =
        (data['positive_percentage'] as num).toDouble();

    final distribution =
        Map<String, dynamic>.from(data['rating_distribution']);

    final reviews = (data['reviews'] as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();

    reviews.sort((a, b) {
      final dateA = DateTime.tryParse(
        a['review_date']?.toString() ?? '',
      );

      final dateB = DateTime.tryParse(
        b['review_date']?.toString() ?? '',
      );

      if (dateA == null || dateB == null) return 0;

      return dateB.compareTo(dateA);
    });

    final negativeNeutralPercentage =
        100 - positivePercentage;

    return RefreshIndicator(
      onRefresh: _refreshData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            widget.seminarTitle,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 18),

          Row(
            children: [
              _buildSummaryCard(
                title: 'Rata-rata Rating',
                value: averageRating.toStringAsFixed(1),
                icon: Icons.star_rounded,
                color: Colors.amber,
              ),
              const SizedBox(width: 10),
              _buildSummaryCard(
                title: 'Total Ulasan',
                value: '$totalReviews',
                icon: Icons.rate_review_outlined,
                color: Colors.blue,
              ),
            ],
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              _buildSummaryCard(
                title: 'Ulasan Positif',
                value: '${positivePercentage.toStringAsFixed(1)}%',
                icon: Icons.thumb_up_alt_outlined,
                color: Colors.green,
              ),
              const SizedBox(width: 10),
              _buildSummaryCard(
                title: 'Netral / Negatif',
                value:
                    '${negativeNeutralPercentage.toStringAsFixed(1)}%',
                icon: Icons.comment_outlined,
                color: Colors.orange,
              ),
            ],
          ),

          const SizedBox(height: 22),

          _buildRatingDistribution(
            distribution,
            totalReviews,
          ),

          const SizedBox(height: 22),

          const Text(
            'Ulasan Peserta',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          if (reviews.isEmpty)
            Container(
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.rate_review_outlined,
                    size: 45,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Belum ada ulasan untuk seminar ini.',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
          else
            ...reviews.map(_buildReviewCard),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      appBar: AppBar(
        title: const Text(
          'Analitik Ulasan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _detailFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 42,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Gagal memuat analitik ulasan.',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _refreshData,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final data = snapshot.data;

          if (data == null) {
            return const Center(
              child: Text('Data ulasan tidak ditemukan.'),
            );
          }

          return _buildAnalytics(data);
        },
      ),
    );
  }
}
