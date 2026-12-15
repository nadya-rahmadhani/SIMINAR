import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/organizer_material_service.dart';

class KelolaMateriPage extends StatefulWidget {
  const KelolaMateriPage({super.key});

  @override
  State<KelolaMateriPage> createState() => _KelolaMateriPageState();
}

class _KelolaMateriPageState extends State<KelolaMateriPage> {
  final OrganizerMaterialService _service = OrganizerMaterialService();

  // =====================================================
  // STATE
  // =====================================================

  List<Map<String, dynamic>> _seminars = [];
  List<Map<String, dynamic>> _materials = [];

  int? _selectedSeminarId;

  bool _isLoadingSeminars = true;
  bool _isLoadingMaterials = false;
  bool _isUploadingMaterial = false;

  String? _seminarError;
  String? _materialError;

  final Set<int> _busyMaterials = {};

  @override
  void initState() {
    super.initState();
    _loadSeminars();
  }

  // =====================================================
  // HELPER
  // =====================================================

  int? _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  String _formatDate(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');

    if (date == null) return 'Tanggal tidak tersedia';

    final local = date.toLocal();

    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year}';
  }

  String _getFileName(String fileUrl) {
    final uri = Uri.tryParse(fileUrl);

    final path = uri != null && uri.hasScheme ? uri.path : fileUrl;

    final segments = path.split('/').where((e) => e.isNotEmpty);

    if (segments.isEmpty) return 'File materi';

    return Uri.decodeComponent(segments.last);
  }

  // =====================================================
  // LOAD SEMINAR
  // =====================================================

  Future<void> _loadSeminars() async {
    if (!mounted) return;

    setState(() {
      _isLoadingSeminars = true;
      _seminarError = null;
    });

    try {
      final data = await _service.getMySeminars();

      final validSeminars = data
          .where((item) => _toInt(item['seminar_id']) != null)
          .toList();

      if (!mounted) return;

      final selectedId =
          validSeminars.any(
            (item) => _toInt(item['seminar_id']) == _selectedSeminarId,
          )
          ? _selectedSeminarId
          : validSeminars.isEmpty
          ? null
          : _toInt(validSeminars.first['seminar_id']);

      setState(() {
        _seminars = validSeminars;
        _selectedSeminarId = selectedId;
        _isLoadingSeminars = false;
      });

      if (selectedId != null) {
        await _loadMaterials(selectedId);
      } else {
        setState(() {
          _materials = [];
          _isLoadingMaterials = false;
        });
      }
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _seminarError = error.toString();
        _isLoadingSeminars = false;
      });
    }
  }

  // =====================================================
  // LOAD MATERIALS
  // =====================================================

  Future<void> _loadMaterials(int seminarId, {bool showLoading = true}) async {
    if (showLoading && mounted) {
      setState(() {
        _isLoadingMaterials = true;
        _materialError = null;
      });
    }

    try {
      final data = await _service.getMaterials(seminarId);

      if (!mounted || _selectedSeminarId != seminarId) return;

      setState(() {
        _materials = data;
        _isLoadingMaterials = false;
        _materialError = null;
      });
    } catch (error) {
      if (!mounted || _selectedSeminarId != seminarId) return;

      setState(() {
        _materialError = error.toString();
        _isLoadingMaterials = false;
      });
    }
  }

  // =====================================================
  // PILIH SEMINAR
  // =====================================================

  Future<void> _onSeminarChanged(int? seminarId) async {
    if (seminarId == null) return;

    setState(() {
      _selectedSeminarId = seminarId;

      _materials = [];

      _materialError = null;
    });

    await _loadMaterials(seminarId);
  }

  // =====================================================
  // UPLOAD MATERI
  // =====================================================

  Future<void> _uploadMaterial() async {
    final seminarId = _selectedSeminarId;

    if (seminarId == null) {
      _showMessage('Pilih seminar terlebih dahulu.');
      return;
    }

    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'ppt', 'pptx'],
    );

    if (file == null) return;

    if (!mounted) return;

    final titleController = TextEditingController(
      text: file.name.replaceFirst(RegExp(r'\.[^.]+$'), ''),
    );

    final descriptionController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Unggah Materi'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(dialogContext).colorScheme.primaryContainer
                        .withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.insert_drive_file_outlined),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          file.name,
                          style: const TextStyle(fontSize: 12),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Judul Materi',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi Materi (Opsional)',
                    hintText: 'Masukkan deskripsi materi...',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Unggah'),
            ),
          ],
        );
      },
    );

    if (!mounted) {
      titleController.dispose();
      descriptionController.dispose();
      return;
    }

    final title = titleController.text.trim();
    final description = descriptionController.text.trim();

    titleController.dispose();
    descriptionController.dispose();

    if (confirmed != true) return;

    if (title.isEmpty) {
      _showMessage('Judul materi wajib diisi.');
      return;
    }

    setState(() {
      _isUploadingMaterial = true;
    });

    try {
      final bytes = await file.readAsBytes();

      if (bytes.length > OrganizerMaterialService.maxFileSize) {
        _showMessage('Ukuran file maksimal 20 MB.');
        return;
      }

      await _service.uploadMaterial(
        seminarId: seminarId,
        title: title,
        description: description,
        fileName: file.name,
        bytes: bytes,
      );

      if (!mounted) return;

      _showMessage('Materi berhasil diunggah.');

      await _loadMaterials(seminarId, showLoading: false);
    } catch (error) {
      _showMessage('Gagal mengunggah materi: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingMaterial = false;
        });
      }
    }
  }

  // =====================================================
  // EDIT MATERI
  // =====================================================

  Future<void> _editMaterial(Map<String, dynamic> material) async {
    final materialId = _toInt(material['material_id']);

    if (materialId == null) return;

    final seminarId = _selectedSeminarId;

    if (seminarId == null) return;

    final titleController = TextEditingController(
      text: material['material_title']?.toString() ?? '',
    );

    final descriptionController = TextEditingController(
      text: material['material_description']?.toString() ?? '',
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Edit Materi'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Judul Materi',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    if (!mounted) {
      titleController.dispose();
      descriptionController.dispose();
      return;
    }

    final title = titleController.text.trim();
    final description = descriptionController.text.trim();

    titleController.dispose();
    descriptionController.dispose();

    if (confirmed != true) return;

    if (title.isEmpty) {
      _showMessage('Judul materi wajib diisi.');
      return;
    }

    setState(() {
      _busyMaterials.add(materialId);
    });

    try {
      await _service.updateMaterial(
        materialId: materialId,
        title: title,
        description: description,
      );

      if (!mounted) return;

      _showMessage('Materi berhasil diperbarui.');

      await _loadMaterials(seminarId, showLoading: false);
    } catch (error) {
      _showMessage('Gagal mengedit materi: $error');
    } finally {
      if (mounted) {
        setState(() {
          _busyMaterials.remove(materialId);
        });
      }
    }
  }

  // =====================================================
  // HAPUS MATERI
  // =====================================================

  Future<void> _deleteMaterial(Map<String, dynamic> material) async {
    final materialId = _toInt(material['material_id']);

    if (materialId == null) return;

    final seminarId = _selectedSeminarId;

    if (seminarId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Materi?'),
          content: Text(
            'Materi "${material['material_title']}" '
            'akan dihapus secara permanen.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(dialogContext).colorScheme.error,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _busyMaterials.add(materialId);
    });

    try {
      await _service.deleteMaterial(material);

      if (!mounted) return;

      _showMessage('Materi berhasil dihapus.');

      await _loadMaterials(seminarId, showLoading: false);
    } catch (error) {
      _showMessage('Gagal menghapus materi: $error');
    } finally {
      if (mounted) {
        setState(() {
          _busyMaterials.remove(materialId);
        });
      }
    }
  }

  // =====================================================
  // LIHAT / DOWNLOAD MATERI
  // =====================================================

  Future<void> _openMaterial(Map<String, dynamic> material) async {
    try {
      final signedUrl = await _service.getMaterialSignedUrl(material);

      final success = await launchUrl(
        Uri.parse(signedUrl),
        mode: LaunchMode.externalApplication,
      );

      if (!success) {
        _showMessage('Tidak dapat membuka materi.');
      }
    } catch (error) {
      _showMessage('Gagal membuka materi: $error');
    }
  }

  // =====================================================
  // DROPDOWN SEMINAR
  // =====================================================

  Widget _buildSeminarDropdown() {
    final colors = Theme.of(context).colorScheme;

    return DropdownButtonFormField<int>(
      initialValue: _selectedSeminarId,
      isExpanded: true,
      decoration: InputDecoration(
        filled: true,
        fillColor: colors.surfaceContainerHighest.withValues(alpha: 0.35),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      items: _seminars.map((seminar) {
        final id = _toInt(seminar['seminar_id'])!;

        return DropdownMenuItem<int>(
          value: id,
          child: Text(
            seminar['title']?.toString() ?? 'Tanpa Judul',
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      onChanged: _onSeminarChanged,
    );
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        title: const Text(
          'Kelola Materi',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        elevation: 0,
      ),
      body: _buildMaterialTab(),
    );
  }

  // =====================================================
  // TAB MATERI
  // =====================================================

  Widget _buildMaterialTab() {
    final colors = Theme.of(context).colorScheme;

    if (_isLoadingSeminars) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_seminarError != null) {
      return _buildError(_seminarError!, _loadSeminars);
    }

    if (_seminars.isEmpty) {
      return _buildEmpty(
        Icons.event_busy_outlined,
        'Belum Ada Seminar',
        'Buat seminar terlebih dahulu untuk mengunggah materi.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // PILIH ACARA
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pilih acara',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              _buildSeminarDropdown(),
            ],
          ),
        ),

        // AREA UPLOAD
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: InkWell(
            onTap: _isUploadingMaterial ? null : _uploadMaterial,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 25, horizontal: 16),
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.035),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: colors.primary.withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                children: [
                  if (_isUploadingMaterial)
                    const CircularProgressIndicator()
                  else
                    Icon(
                      Icons.cloud_upload_outlined,
                      size: 38,
                      color: colors.primary,
                    ),
                  const SizedBox(height: 10),
                  Text(
                    _isUploadingMaterial
                        ? 'Mengunggah materi...'
                        : 'Unggah materi acara',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'PDF, PPT, PPTX • Maksimal 20 MB/file',
                    style: TextStyle(
                      fontSize: 11,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // HEADER DAFTAR MATERI
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Daftar Materi (${_materials.length})',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: 'Muat ulang',
                onPressed: _selectedSeminarId == null
                    ? null
                    : () => _loadMaterials(_selectedSeminarId!),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ),

        // LIST MATERI
        Expanded(
          child: _isLoadingMaterials
              ? const Center(child: CircularProgressIndicator())
              : _materialError != null
              ? _buildError(
                  _materialError!,
                  () => _loadMaterials(_selectedSeminarId!),
                )
              : _materials.isEmpty
              ? RefreshIndicator(
                  onRefresh: () => _loadMaterials(_selectedSeminarId!),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: 230,
                        child: _buildEmpty(
                          Icons.menu_book_outlined,
                          'Belum Ada Materi',
                          'Unggah materi pertama untuk seminar ini.',
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => _loadMaterials(_selectedSeminarId!),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: _materials.length,
                    itemBuilder: (context, index) {
                      return _buildMaterialCard(_materials[index]);
                    },
                  ),
                ),
        ),
      ],
    );
  }

  // =====================================================
  // MATERIAL CARD
  // =====================================================

  Widget _buildMaterialCard(Map<String, dynamic> material) {
    final colors = Theme.of(context).colorScheme;

    final materialId = _toInt(material['material_id']);

    final isBusy = materialId != null && _busyMaterials.contains(materialId);

    final fileUrl = material['file_url']?.toString() ?? '';

    final fileName = _getFileName(fileUrl);

    final isPdf = fileName.toLowerCase().endsWith('.pdf');

    final description = material['material_description']?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 50,
              decoration: BoxDecoration(
                color: isPdf
                    ? colors.errorContainer.withValues(alpha: 0.65)
                    : colors.primaryContainer.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isPdf ? Icons.picture_as_pdf_rounded : Icons.slideshow_rounded,
                color: isPdf ? colors.error : colors.primary,
                size: 26,
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    material['material_title']?.toString() ?? 'Tanpa Judul',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.onSurfaceVariant,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    fileName,
                    style: TextStyle(
                      fontSize: 10,
                      color: colors.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Diunggah ${_formatDate(material['uploaded_at'])}',
                    style: TextStyle(
                      fontSize: 10,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 4),

            if (isBusy)
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Lihat / Download',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _openMaterial(material),
                    icon: const Icon(Icons.download_outlined),
                    color: colors.primary,
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Kelola materi',
                    onSelected: (value) {
                      if (value == 'edit') {
                        _editMaterial(material);
                      } else if (value == 'delete') {
                        _deleteMaterial(material);
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined),
                            SizedBox(width: 10),
                            Text('Edit Materi'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline, color: Colors.red),
                            SizedBox(width: 10),
                            Text('Hapus Materi'),
                          ],
                        ),
                      ),
                    ],
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.more_vert),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // EMPTY STATE
  // =====================================================

  Widget _buildEmpty(IconData icon, String title, String description) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 58, color: colors.primary),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // ERROR STATE
  // =====================================================

  Widget _buildError(String message, VoidCallback onRetry) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, color: colors.error, size: 44),
            const SizedBox(height: 12),
            const Text(
              'Terjadi Kesalahan',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
