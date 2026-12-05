
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

const Color primaryBlue = Color(0xFF2457E6);
const Color darkNavy = Color(0xFF142B4D);
const Color backgroundColor = Color(0xFFF5F7FA);
const Color softBlue = Color(0xFFEAF1FF);

class MaterialPages extends StatefulWidget {
  final int seminarId;
  final String seminarTitle;

  const MaterialPages({
    super.key,
    required this.seminarId,
    required this.seminarTitle,
  });

  @override
  State<MaterialPages> createState() => _MaterialPagesState();
}

class _MaterialPagesState extends State<MaterialPages> {
  final supabase = Supabase.instance.client;

  bool isLoading = true;
  String? errorMessage;

  List<SeminarMaterial> materials = [];

  @override
  void initState() {
    super.initState();
    fetchMaterials();
  }

  Future<void> fetchMaterials() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await supabase
          .from('materials')
          .select('''
            material_id,
            seminar_id,
            material_title,
            material_description,
            file_url,
            uploaded_at
          ''')
          .eq('seminar_id', widget.seminarId)
          .order('material_id', ascending: true);

      final loadedMaterials = response.map((item) {
        final fileUrl = item['file_url'] as String?;

        String fileName = 'File materi';

        if (fileUrl != null && fileUrl.isNotEmpty) {
          fileName = Uri.parse(fileUrl).pathSegments.isNotEmpty
              ? Uri.parse(fileUrl).pathSegments.last
              : 'File materi';
        }

        return SeminarMaterial(
          materialId: item['material_id'] as int,
          title: item['material_title'] ?? 'Tanpa Judul',
          description: item['material_description'] ?? '',
          fileUrl: fileUrl ?? '',
          fileName: fileName,
        );
      }).toList();

      if (!mounted) return;

      setState(() {
        materials = loadedMaterials;
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        errorMessage = error.toString();
        isLoading = false;
      });

      debugPrint('ERROR FETCH MATERIALS: $error');
    }
  }

  Future<void> openMaterial(SeminarMaterial material) async {
    if (material.fileUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('File materi belum tersedia.'),
        ),
      );
      return;
    }

    final uri = Uri.tryParse(material.fileUrl);

    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('URL materi tidak valid.'),
        ),
      );
      return;
    }

    try {
      final success = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak dapat membuka file materi.'),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuka materi: $error'),
        ),
      );
    }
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
          'Materi Seminar',
          style: TextStyle(
            color: darkNavy,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: darkNavy),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          Expanded(
            child: _buildContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'MATERI PEMBELAJARAN',
            style: TextStyle(
              color: primaryBlue,
              fontSize: 13,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            widget.seminarTitle,
            style: const TextStyle(
              color: darkNavy,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${materials.length} materi tersedia',
            style: const TextStyle(
              color: Colors.blueGrey,
              fontSize: 14,
            ),
          ),
        ],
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
                'Gagal memuat materi',
                style: TextStyle(
                  color: darkNavy,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.blueGrey,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: fetchMaterials,
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (materials.isEmpty) {
      return RefreshIndicator(
        onRefresh: fetchMaterials,
        color: primaryBlue,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: 500,
              child: _buildEmptyState(),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: fetchMaterials,
      color: primaryBlue,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Daftar Materi',
            style: TextStyle(
              color: darkNavy,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          ...materials.map(
            (material) => _buildMaterialCard(material),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 110,
          height: 110,
          decoration: BoxDecoration(
            color: softBlue,
            borderRadius: BorderRadius.circular(28),
          ),
          child: const Icon(
            Icons.menu_book_rounded,
            size: 52,
            color: primaryBlue,
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Belum Ada Materi',
          style: TextStyle(
            color: darkNavy,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Materi seminar belum tersedia. Silakan cek kembali nanti.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.blueGrey,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildMaterialCard(SeminarMaterial material) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
           color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 58,
            decoration: BoxDecoration(
              color: softBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.picture_as_pdf,
              color: primaryBlue,
              size: 30,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  material.title,
                  style: const TextStyle(
                    color: darkNavy,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (material.description.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    material.description,
                    style: const TextStyle(
                      color: Colors.blueGrey,
                      fontSize: 11,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  material.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.blueGrey,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => openMaterial(material),
            icon: const Icon(
              Icons.download_rounded,
              color: primaryBlue,
            ),
            tooltip: 'Buka materi',
          ),
        ],
      ),
    );
  }
}

class SeminarMaterial {
  final int materialId;
  final String title;
  final String description;
  final String fileUrl;
  final String fileName;

  SeminarMaterial({
    required this.materialId,
    required this.title,
    required this.description,
    required this.fileUrl,
    required this.fileName,
  });
}
