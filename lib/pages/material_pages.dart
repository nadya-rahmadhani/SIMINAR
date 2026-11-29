
import 'package:flutter/material.dart';

const Color materialPrimary = Color(0xFF2457E6);
const Color materialNavy = Color(0xFF142B4D);
const Color materialBackground = Color(0xFFF5F7FA);

class MaterialSeminarPage extends StatelessWidget {
  const MaterialSeminarPage({super.key});

  final List<MaterialFile> files = const [
    MaterialFile(
      name: 'AI & The Creative Economy.pdf',
      type: 'PDF',
      size: '4.2 MB',
      date: '24 Mei 2025',
      icon: Icons.picture_as_pdf_outlined,
      color: Color(0xFFFFE4E4),
      iconColor: Color(0xFFFF4B55),
    ),
    MaterialFile(
      name: 'Responsible Framework.pptx',
      type: 'PPT',
      size: '8.1 MB',
      date: '24 Mei 2025',
      icon: Icons.description_outlined,
      color: Color(0xFFFFE4E4),
      iconColor: Color(0xFFFF4B55),
    ),
    MaterialFile(
      name: 'Workshop Resources.docx',
      type: 'DOC',
      size: '2.4 MB',
      date: '24 Mei 2025',
      icon: Icons.description_outlined,
      color: Color(0xFFFFE4E4),
      iconColor: Color(0xFFFF4B55),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: materialBackground,

      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          color: materialNavy,
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Materi Seminar',
          style: TextStyle(
            color: materialNavy,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SafeArea(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _buildSeminarCard(),

            const SizedBox(height: 16),

            ...files.map(
              (file) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: MaterialFileCard(file: file),
              ),
            ),

            const SizedBox(height: 4),

            _buildAccessInfo(),
          ],
        ),
      ),
    );
  }

  Widget _buildSeminarCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF1FF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.menu_book_outlined,
              size: 28,
              color: materialPrimary,
            ),
          ),

          const SizedBox(width: 14),

          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Future of AI & Human Creativity',
                  style: TextStyle(
                    color: materialNavy,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Materi khusus peserta terverifikasi',
                  style: TextStyle(
                    color: Colors.blueGrey,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccessInfo() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF1FF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.shield_outlined,
            color: materialPrimary,
            size: 20,
          ),

          SizedBox(width: 12),

          Expanded(
            child: Text(
              'Materi hanya dapat diakses oleh peserta terdaftar yang memenuhi ketentuan acara.',
              style: TextStyle(
                fontSize: 11,
                color: Colors.blueGrey,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MaterialFile {
  final String name;
  final String type;
  final String size;
  final String date;
  final IconData icon;
  final Color color;
  final Color iconColor;

  const MaterialFile({
    required this.name,
    required this.type,
    required this.size,
    required this.date,
    required this.icon,
    required this.color,
    required this.iconColor,
  });
}

class MaterialFileCard extends StatelessWidget {
  final MaterialFile file;

  const MaterialFileCard({
    super.key,
    required this.file,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: file.color,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              file.icon,
              color: file.iconColor,
              size: 23,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.name,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: materialNavy,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  '${file.type} • ${file.size} • ${file.date}',
                  style: const TextStyle(
                    fontSize: 9,
                    color: Colors.blueGrey,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF1FF),
              borderRadius: BorderRadius.circular(13),
            ),
            child: IconButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Download ${file.name} akan segera tersedia',
                    ),
                  ),
                );
              },
              icon: const Icon(
                Icons.download_outlined,
                size: 18,
                color: materialPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
