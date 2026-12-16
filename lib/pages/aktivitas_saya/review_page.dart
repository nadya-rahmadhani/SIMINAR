
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'review_success_page.dart';

class ReviewPage extends StatefulWidget {
  final String seminarTitle;
  final int registrationId;

  const ReviewPage({
    super.key,
    required this.seminarTitle,
    required this.registrationId,
  });

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  final supabase = Supabase.instance.client;
  final TextEditingController _commentController =
      TextEditingController();

  int _rating = 0;
  bool _isSubmitting = false;

  final List<String> _ratingLabels = [
    'Sangat buruk',
    'Buruk',
    'Cukup',
    'Baik',
    'Sangat baik!',
  ];

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submitReview() async {
    if (_rating == 0) {
      _showMessage('Silakan berikan rating terlebih dahulu.');
      return;
    }

    final comment = _commentController.text.trim();

    if (comment.isEmpty) {
      _showMessage('Silakan tuliskan pengalamanmu terlebih dahulu.');
      return;
    }

    final user = supabase.auth.currentUser;

    if (user == null) {
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      // Memastikan pendaftaran merupakan milik pengguna
      final registration = await supabase
          .from('registrations')
          .select('registration_id')
          .eq('registration_id', widget.registrationId)
          .eq('user_id', user.id)
          .maybeSingle();

      if (registration == null) {
        throw Exception(
          'Data pendaftaran seminar tidak ditemukan.',
        );
      }

      // Menyimpan ulasan ke Supabase
      await supabase.from('reviews').insert({
        'registration_id': widget.registrationId,
        'rating': _rating,
        'review_text': comment,
      });

      if (!mounted) return;

      // Berpindah ke halaman sukses
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const ReviewSuccessPage(),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage('Gagal mengirim ulasan: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF263653),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF263653);
    const accentColor = Color(0xFFE5B957);
    const backgroundColor = Color(0xFFF5F6FA);

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          'Beri Ulasan',
          style: TextStyle(
            color: primaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: primaryColor,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bagian rating seminar
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 28,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  const Text(
                    'Bagaimana pengalamanmu?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    widget.seminarTitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 17,
                      color: Colors.blueGrey,
                    ),
                  ),

                  const SizedBox(height: 36),

                  const Text(
                    'Berikan penilaianmu',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),

                  const SizedBox(height: 24),

                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final starNumber = index + 1;

                      return IconButton(
                        onPressed: _isSubmitting
                            ? null
                            : () {
                                setState(() {
                                  _rating = starNumber;
                                });
                              },
                        icon: Icon(
                          starNumber <= _rating
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: accentColor,
                          size: 48,
                        ),
                      );
                    }),
                  ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    _rating == 0
                        ? 'Pilih ratingmu'
                        : _ratingLabels[_rating - 1],
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.blueGrey,
                    ),
                  ),
                ],
              ),
            ),

            // Bagian komentar
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Bagikan Pengalamanmu',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
            ),

            const SizedBox(height: 12),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Ceritakan hal menarik atau masukan setelah mengikuti seminar ini.',
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.blueGrey,
                ),
              ),
            ),

            const SizedBox(height: 18),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: _commentController,
                enabled: !_isSubmitting,
                maxLines: 6,
                maxLength: 500,
                textAlignVertical: TextAlignVertical.top,
                decoration: InputDecoration(
                  hintText: 'Tuliskan pengalamanmu di sini...',
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.all(20),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(
                      color: Color(0xFF526DCE),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 28),

            // Tombol kirim ulasan
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitReview,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF526DCE),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.blueGrey,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Text(
                          'Kirim Ulasan',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
