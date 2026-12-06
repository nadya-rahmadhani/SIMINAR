
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/organizer_seminar_service.dart';
import 'result_buatseminar.dart';

class BuatSeminarPage extends StatefulWidget {
  final Map<String, dynamic>? seminar;

  const BuatSeminarPage({
    super.key,
    this.seminar,
  });

  @override
  State<BuatSeminarPage> createState() => _BuatSeminarPageState();
}

class _BuatSeminarPageState extends State<BuatSeminarPage> {
  final _formKey = GlobalKey<FormState>();
  final _service = OrganizerSeminarService();

  bool get _isEditing => widget.seminar != null;

  int? get _editingSeminarId {
    final id = widget.seminar?['seminar_id'];
    return id is num ? id.toInt() : int.tryParse(id?.toString() ?? '');
  }

  String _editingStatus = 'draft';
  String? _existingPosterUrl;

  // =====================================================
  // CONTROLLERS
  // =====================================================

  final _judulController = TextEditingController();
  final _deskripsiController = TextEditingController();
  final _penyelenggaraController = TextEditingController();

  final _lokasiController = TextEditingController();
  final _platformController = TextEditingController();
  final _meetingLinkController = TextEditingController();

  final _kuotaController = TextEditingController();
  final _biayaController = TextEditingController();

  // =====================================================
  // STATE
  // =====================================================

  List<Map<String, dynamic>> _categories = [];  

  int? _selectedCategoryId;

 
  final List<String> _speakerNames = [];
  final _speakerNameController = TextEditingController();

  String _eventType = 'offline';

  DateTime? _startDate;
  DateTime? _endDate;
  DateTime? _deadlineDate;

  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  TimeOfDay? _deadlineTime;

  Uint8List? _posterBytes;
  String? _posterFileName;

  bool _isLoadingInitial = true;
  bool _isSaving = false;

  String? _loadError;

  // =====================================================
  // INITIALIZATION
  // =====================================================

  @override
  void initState() {
    super.initState();

    _biayaController.text = '0';

    _loadInitialData();
  }


  DateTime? _parseEditDate(dynamic value) {
    if (value == null) return null;

    if (value is DateTime) {
      return value.toLocal();
    }

    return DateTime.tryParse(value.toString())?.toLocal();
  }

  void _populateEditData(Map<String, dynamic> seminar) {
    _judulController.text = seminar['title']?.toString() ?? '';
    _deskripsiController.text =
        seminar['description']?.toString() ?? '';
    _lokasiController.text = seminar['location']?.toString() ?? '';
    _platformController.text =
        seminar['online_platform']?.toString() ?? '';
    _meetingLinkController.text =
        seminar['meeting_link']?.toString() ?? '';
    _kuotaController.text = seminar['quota']?.toString() ?? '';
    _biayaController.text = seminar['price']?.toString() ?? '0';

    final categoryId = seminar['category_id'];
    _selectedCategoryId = categoryId is num
        ? categoryId.toInt()
        : int.tryParse(categoryId?.toString() ?? '');

    _eventType = seminar['event_type']?.toString() ?? 'offline';
    _editingStatus = seminar['status']?.toString() ?? 'draft';
    _existingPosterUrl = seminar['poster']?.toString();

    _speakerNames
      ..clear();

    final speakers = seminar['speaker_names'];
    if (speakers is List) {
      _speakerNames.addAll(
        speakers
            .map((name) => name.toString().trim())
            .where((name) => name.isNotEmpty),
      );
    }

    final start = _parseEditDate(seminar['start_datetime']);
    final end = _parseEditDate(seminar['end_datetime']);
    final deadline = _parseEditDate(seminar['registration_deadline']);

    if (start != null) {
      _startDate = DateTime(start.year, start.month, start.day);
      _startTime = TimeOfDay.fromDateTime(start);
    }

    if (end != null) {
      _endDate = DateTime(end.year, end.month, end.day);
      _endTime = TimeOfDay.fromDateTime(end);
    }

    if (deadline != null) {
      _deadlineDate = DateTime(
        deadline.year,
        deadline.month,
        deadline.day,
      );
      _deadlineTime = TimeOfDay.fromDateTime(deadline);
    }
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoadingInitial = true;
      _loadError = null;
    });

    try {
      final categories = await _service.getCategories();

      final profile =
          await _service.getOrCreateOrganizerProfile();

      if (!mounted) return;

      if (_isEditing) {
        _populateEditData(widget.seminar!);
      }

      setState(() {
        _categories = categories;

        if (_selectedCategoryId != null &&
            !categories.any((category) {
              final id = category['category_id'];
              return id is num && id.toInt() == _selectedCategoryId;
            })) {
          _selectedCategoryId = null;
        }

        _penyelenggaraController.text =
            profile['organization_name']?.toString() ?? '';

        _isLoadingInitial = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loadError = error.toString();
        _isLoadingInitial = false;
      });
    }
  }

  @override
  void dispose() {
    _judulController.dispose();
    _deskripsiController.dispose();
    _penyelenggaraController.dispose();

    _lokasiController.dispose();
    _platformController.dispose();
    _meetingLinkController.dispose();

    _kuotaController.dispose();
    _biayaController.dispose();
    _speakerNameController.dispose();
    super.dispose();
  }

  // =====================================================
  // MESSAGE
  // =====================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }


// =====================================================
// SPEAKER: TAMBAH NAMA LANGSUNG
// =====================================================

    void _addNewSpeaker() {
      final name = _speakerNameController.text.trim();

      if (name.isEmpty) {
        _showMessage('Nama pembicara wajib diisi.');
        return;
      }

      final alreadyAdded = _speakerNames.any(
        (existing) =>
            existing.toLowerCase() == name.toLowerCase(),
      );

      if (alreadyAdded) {
        _showMessage('Nama pembicara sudah ditambahkan.');
        return;
      }

      setState(() {
        _speakerNames.add(name);
        _speakerNameController.clear();
      });
    }

// =====================================================
// SPEAKER SELECTOR
// =====================================================


  Widget _speakerSelector() {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _label('Pembicara'),
            Text(
              '${_speakerNames.length} ditambahkan',
              style: TextStyle(
                fontSize: 10,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _speakerNameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _addNewSpeaker(),
                decoration: _inputDecoration(
                  hint: 'Masukkan nama pembicara',
                  prefixIcon: Icons.person_outline,
                ),
              ),
            ),

            const SizedBox(width: 8),

            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _addNewSpeaker,
                icon: const Icon(Icons.add, size: 17),
                label: const Text(
                  'Tambah',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        if (_speakerNames.isNotEmpty) ...[
          Text(
            'Pembicara terpilih',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: colors.onSurface,
            ),
          ),

          const SizedBox(height: 8),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _speakerNames.map((name) {
              return InputChip(
                avatar: Icon(
                  Icons.person_outline,
                  size: 15,
                  color: colors.primary,
                ),
                label: Text(
                  name,
                  style: const TextStyle(fontSize: 11),
                ),
                backgroundColor:
                    colors.primary.withValues(alpha: 0.08),
                side: BorderSide.none,
                onDeleted: _isSaving
                    ? null
                    : () {
                        setState(() {
                          _speakerNames.remove(name);
                        });
                      },
              );
            }).toList(),
          ),
        ] else
          Text(
            'Belum ada pembicara. Masukkan nama pembicara untuk menambahkannya.',
            style: TextStyle(
              fontSize: 10,
              color: colors.onSurfaceVariant,
            ),
          ),
      ],
    );
  }



    // =====================================================
    // DATE FORMAT
    // =====================================================

    String _formatDate(DateTime date) {
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr',
        'Mei', 'Jun', 'Jul', 'Agu',
        'Sep', 'Okt', 'Nov', 'Des',
      ];

      return '${date.day} ${months[date.month - 1]} ${date.year}';
    }

    String _formatTime(TimeOfDay time) {
      return '${time.hour.toString().padLeft(2, '0')}:'
          '${time.minute.toString().padLeft(2, '0')} WIB';
    }

    DateTime? _combineDateTime(
      DateTime? date,
      TimeOfDay? time,
    ) {
      if (date == null || time == null) return null;

      return DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    }

  // =====================================================
  // DATE PICKER
  // =====================================================

  Future<void> _pickStartDate() async {
    final now = DateTime.now();

    final result = await showDatePicker(
      context: context,
      initialDate: _startDate ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );

    if (result == null || !mounted) return;

    setState(() {
      _startDate = result;

      if (_endDate != null &&
          _endDate!.isBefore(result)) {
        _endDate = null;
        _endTime = null;
      }

      if (_deadlineDate != null &&
          _deadlineDate!.isAfter(result)) {
        _deadlineDate = null;
        _deadlineTime = null;
      }
    });
  }

  Future<void> _pickEndDate() async {
    if (_startDate == null) {
      _showMessage(
        'Pilih tanggal mulai terlebih dahulu.',
      );
      return;
    }

    final result = await showDatePicker(
      context: context,
      initialDate: _endDate ?? _startDate!,
      firstDate: _startDate!,
      lastDate: DateTime(_startDate!.year + 5),
    );

    if (result != null && mounted) {
      setState(() => _endDate = result);
    }
  }

  Future<void> _pickDeadlineDate() async {
    final now = DateTime.now();

    final firstDate = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final lastDate = _startDate ?? DateTime(now.year + 5);

    if (lastDate.isBefore(firstDate)) {
      _showMessage('Tanggal mulai seminar tidak valid.');
      return;
    }

    final result = await showDatePicker(
      context: context,
      initialDate: _deadlineDate ?? lastDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );

    if (result != null && mounted) {
      setState(() => _deadlineDate = result);
    }
  }

  // =====================================================
  // TIME PICKER
  // =====================================================

  Future<TimeOfDay?> _selectTime(
    TimeOfDay? initialTime,
  ) {
    return showTimePicker(
      context: context,
      initialTime: initialTime ?? TimeOfDay.now(),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            alwaysUse24HourFormat: true,
          ),
          child: child!,
        );
      },
    );
  }

  Future<void> _pickStartTime() async {
    final result = await _selectTime(_startTime);

    if (result != null && mounted) {
      setState(() => _startTime = result);
    }
  }

  Future<void> _pickEndTime() async {
    final result = await _selectTime(_endTime);

    if (result != null && mounted) {
      setState(() => _endTime = result);
    }
  }

  Future<void> _pickDeadlineTime() async {
    final result = await _selectTime(_deadlineTime);

    if (result != null && mounted) {
      setState(() => _deadlineTime = result);
    }
  }

  // =====================================================
  // POSTER UPLOAD
  // =====================================================

  Future<void> _pickPoster() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: [
          'jpg',
          'jpeg',
          'png',
          'webp',
        ],
      );

      if (file == null || !mounted) return;

      final fileSize = await file.length();

      if (fileSize == null || fileSize == 0) {
        _showMessage('Ukuran file tidak dapat dibaca.');
        return;
      }

      if (fileSize > 5 * 1024 * 1024) {
        _showMessage('Ukuran poster maksimal 5 MB.');
        return;
      }

      final bytes = await file.readAsBytes();

      if (!mounted) return;

      setState(() {
        _posterBytes = bytes;
        _posterFileName = file.name;
      });
    } catch (error) {
      _showMessage('Gagal memilih poster: $error');
    }
  }

  // =====================================================
  // EVENT TYPE
  // =====================================================

  void _changeEventType(String type) {
    setState(() {
      _eventType = type;

      if (type == 'offline') {
        _platformController.clear();
        _meetingLinkController.clear();
      } else if (type == 'online') {
        _lokasiController.clear();
      }
    });
  }

  // =====================================================
  // SAVE SEMINAR
  // =====================================================

  Future<void> _saveSeminar({
    required bool publish,
  }) async {
    if (_isSaving) return;

    // Saat edit, status seminar dipertahankan seperti sebelumnya.
    final validateAsPublished = _isEditing
        ? ['published', 'ongoing'].contains(_editingStatus)
        : publish;

    if (validateAsPublished) {
      if (!_formKey.currentState!.validate()) {
        _showMessage('Lengkapi data seminar terlebih dahulu.');
        return;
      }

      if (_speakerNames.isEmpty) {
        _showMessage('Tambahkan minimal satu nama pembicara.');
        return;
      }
    } else if (_judulController.text.trim().isEmpty) {
      _showMessage('Judul seminar wajib diisi.');
      return;
    }

    if (_selectedCategoryId == null) {
      _showMessage('Pilih kategori seminar.');
      return;
    }

    final start = _combineDateTime(_startDate, _startTime);
    final end = _combineDateTime(_endDate, _endTime);

    if (start == null || end == null) {
      _showMessage(
        'Tanggal dan waktu mulai serta selesai wajib diisi.',
      );
      return;
    }

    // Jadwal lampau hanya dicegah ketika membuat seminar baru.
    if (!_isEditing &&
        publish &&
        start.isBefore(DateTime.now())) {
      _showMessage('Jadwal seminar tidak boleh di masa lalu.');
      return;
    }

    if (!end.isAfter(start)) {
      _showMessage('Waktu selesai harus setelah waktu mulai.');
      return;
    }

    DateTime? deadline;

    if (_deadlineDate != null) {
      final time =
          _deadlineTime ?? const TimeOfDay(hour: 23, minute: 59);

      deadline = DateTime(
        _deadlineDate!.year,
        _deadlineDate!.month,
        _deadlineDate!.day,
        time.hour,
        time.minute,
      );

      if (!deadline.isBefore(start)) {
        _showMessage(
          'Deadline pendaftaran harus sebelum seminar dimulai.',
        );
        return;
      }
    }

    final quota = int.tryParse(_kuotaController.text.trim());
    final price = num.tryParse(_biayaController.text.trim());

    if (quota == null || quota <= 0) {
      _showMessage('Kuota harus lebih dari 0.');
      return;
    }

    if (price == null || price < 0) {
      _showMessage('Biaya seminar tidak valid.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      // Poster lama dipertahankan jika tidak memilih poster baru.
      String? posterUrl = _existingPosterUrl;

      if (_posterBytes != null && _posterFileName != null) {
        posterUrl = await _service.uploadPoster(
          bytes: _posterBytes!,
          fileName: _posterFileName!,
        );
      }

      // MODE EDIT: UPDATE baris seminar yang sama.
      if (_isEditing) {
        final seminarId = _editingSeminarId;

        if (seminarId == null) {
          throw Exception('ID seminar tidak valid.');
        }

        await _service.updateSeminar(
          seminarId: seminarId,
          title: _judulController.text.trim(),
          categoryId: _selectedCategoryId!,
          eventType: _eventType,
          startDatetime: start,
          endDatetime: end,
          registrationDeadline: deadline,
          quota: quota,
          price: price,
          status: _editingStatus,
          description: _deskripsiController.text.trim(),
          posterUrl: posterUrl,
          location: _lokasiController.text.trim(),
          onlinePlatform: _platformController.text.trim(),
          meetingLink: _meetingLinkController.text.trim(),
          speakerNames: _speakerNames,
        );

        if (!mounted) return;

        setState(() {
          _isSaving = false;
        });

        Navigator.pop(context, true);
        return;
      }

      // MODE BUAT: INSERT seminar baru.
      final newStatus = publish ? 'published' : 'draft';

      await _service.createSeminar(
        title: _judulController.text.trim(),
        categoryId: _selectedCategoryId!,
        eventType: _eventType,
        startDatetime: start,
        endDatetime: end,
        registrationDeadline: deadline,
        quota: quota,
        price: price,
        status: newStatus,
        description: _deskripsiController.text.trim(),
        posterUrl: posterUrl,
        location: _lokasiController.text.trim(),
        onlinePlatform: _platformController.text.trim(),
        meetingLink: _meetingLinkController.text.trim(),
        speakerNames: _speakerNames,
      );

      if (!mounted) return;

      String eventInfo;

      if (_eventType == 'online') {
        eventInfo = _platformController.text.trim();
      } else if (_eventType == 'hybrid') {
        eventInfo = [
          _lokasiController.text.trim(),
          _platformController.text.trim(),
        ].where((value) => value.isNotEmpty).join(' • ');
      } else {
        eventInfo = _lokasiController.text.trim();
      }

      if (eventInfo.isEmpty) {
        eventInfo = _eventType.toUpperCase();
      }

      final Widget resultPage;

      if (publish) {
        resultPage = SeminarPublishedPage(
          title: _judulController.text.trim(),
          posterUrl: posterUrl,
          startDatetime: start,
          eventInfo: eventInfo,
        );
      } else {
        resultPage = SeminarDraftPage(
          title: _judulController.text.trim(),
          posterUrl: posterUrl,
          startDatetime: start,
          eventInfo: eventInfo,
          createAnotherBuilder: (_) => const BuatSeminarPage(),
        );
      }

      final result = await Navigator.push<bool>(
        context,
        MaterialPageRoute<bool>(
          builder: (_) => resultPage,
        ),
      );

      if (!mounted) return;

      if (result == true) {
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (!mounted) return;

      _showMessage('Gagal menyimpan seminar: $error');
    } finally {
      if (mounted && _isSaving) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colors.surfaceContainerLow,
      appBar: AppBar(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
        title: Text(
          _isEditing ? 'Edit Seminar' : 'Buat Seminar',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving
                ? null
                : () => _saveSeminar(
                  publish: _isEditing
                      ? _editingStatus != 'draft'
                      : false,
                ),
            child: Text(
              _isEditing ? 'Simpan Perubahan' : 'Simpan Draft',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: _isLoadingInitial
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : _loadError != null
              ? _errorView()
              : _buildForm(),
    );
  }

  // =====================================================
  // ERROR VIEW
  // =====================================================

  Widget _errorView() {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 45,
              color: colors.error,
            ),
            const SizedBox(height: 12),
            const Text(
              'Gagal memuat data seminar',
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _loadError ?? '',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 15),
            ElevatedButton(
              onPressed: _loadInitialData,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // MAIN FORM
  // =====================================================

  Widget _buildForm() {
    final colors = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 480,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              20, 20, 20, 35,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // POSTER
                  _posterUpload(),

                  const SizedBox(height: 24),

                  // JUDUL
                  _inputField(
                    label: 'Judul acara',
                    hint: 'Masukkan judul seminar',
                    controller: _judulController,
                    requiredField: true,
                  ),

                  const SizedBox(height: 19),

                  // KATEGORI
                  _label('Kategori'),
                  const SizedBox(height: 8),

                  DropdownButtonFormField<int>(
                    initialValue: _selectedCategoryId,
                    isExpanded: true,
                    decoration: _inputDecoration(),
                    items: _categories.map((category) {
                      return DropdownMenuItem<int>(
                        value:
                            (category['category_id'] as num)
                                .toInt(),
                        child: Text(
                          category['category_name'].toString(),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedCategoryId = value;
                      });
                    },
                    validator: (value) {
                      if (value == null) {
                        return 'Kategori wajib dipilih';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 19),

                  // DESKRIPSI
                  _inputField(
                    label: 'Deskripsi',
                    hint: 'Ceritakan manfaat dan detail acara...',
                    controller: _deskripsiController,
                    maxLines: 4,
                    requiredField: true,
                  ),

                  const SizedBox(height: 19),

                  // SPEAKER
                  _speakerSelector(),

                  const SizedBox(height: 19),

                  // PENYELENGGARA
                  _inputField(
                    label: 'Penyelenggara',
                    hint: 'Nama organisasi',
                    controller: _penyelenggaraController,
                    readOnly: true,
                  ),

                  const SizedBox(height: 22),

                  _label('Jadwal Seminar'),
                  const SizedBox(height: 12),

                  _dateTimeField(
                    label: 'Tanggal mulai',
                    value: _startDate == null
                        ? 'Pilih tanggal'
                        : _formatDate(_startDate!),
                    icon: Icons.calendar_month_outlined,
                    onTap: _pickStartDate,
                  ),

                  const SizedBox(height: 12),

                  _dateTimeField(
                    label: 'Waktu mulai',
                    value: _startTime == null
                        ? 'Pilih waktu'
                        : _formatTime(_startTime!),
                    icon: Icons.access_time_outlined,
                    onTap: _pickStartTime,
                  ),

                  const SizedBox(height: 12),

                  _dateTimeField(
                    label: 'Tanggal selesai',
                    value: _endDate == null
                        ? 'Pilih tanggal'
                        : _formatDate(_endDate!),
                    icon: Icons.calendar_month_outlined,
                    onTap: _pickEndDate,
                  ),

                  const SizedBox(height: 12),

                  _dateTimeField(
                    label: 'Waktu selesai',
                    value: _endTime == null
                        ? 'Pilih waktu'
                        : _formatTime(_endTime!),
                    icon: Icons.access_time_outlined,
                    onTap: _pickEndTime,
                  ),

                  const SizedBox(height: 22),

                  _label('Deadline Pendaftaran'),
                  const SizedBox(height: 10),

                  _dateTimeField(
                    label: 'Tanggal deadline (opsional)',
                    value: _deadlineDate == null
                        ? 'Pilih tanggal'
                        : _formatDate(_deadlineDate!),
                    icon: Icons.event_busy_outlined,
                    onTap: _pickDeadlineDate,
                  ),

                  if (_deadlineDate != null) ...[
                    const SizedBox(height: 10),
                    _dateTimeField(
                      label: 'Waktu deadline',
                      value: _deadlineTime == null
                          ? '23:59 WIB (default)'
                          : _formatTime(_deadlineTime!),
                      icon: Icons.access_time_outlined,
                      onTap: _pickDeadlineTime,
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _deadlineDate = null;
                          _deadlineTime = null;
                        });
                      },
                      child: const Text('Hapus deadline'),
                    ),
                  ],

                  const SizedBox(height: 22),

                  _label('Jenis Acara'),
                  const SizedBox(height: 10),

                  _eventTypeSelector(),

                  const SizedBox(height: 20),

                  if (_eventType == 'offline' ||
                      _eventType == 'hybrid') ...[
                    _inputField(
                      label: 'Lokasi',
                      hint: 'Nama venue dan alamat',
                      controller: _lokasiController,
                      prefixIcon: Icons.location_on_outlined,
                      requiredField: true,
                    ),
                    const SizedBox(height: 20),
                  ],

                  if (_eventType == 'online' ||
                      _eventType == 'hybrid') ...[
                    _inputField(
                      label: 'Platform Online',
                      hint: 'Contoh: Zoom atau Google Meet',
                      controller: _platformController,
                      prefixIcon: Icons.videocam_outlined,
                      requiredField: true,
                    ),
                    const SizedBox(height: 20),

                    _inputField(
                      label: 'Tautan Meeting',
                      hint: 'Masukkan link meeting',
                      controller: _meetingLinkController,
                      prefixIcon: Icons.link,
                      requiredField: true,
                    ),
                    const SizedBox(height: 20),
                  ],

                  // KUOTA DAN HARGA
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _inputField(
                          label: 'Kuota peserta',
                          hint: '250',
                          controller: _kuotaController,
                          keyboardType: TextInputType.number,
                          digitsOnly: true,
                          positiveInteger: true,
                          requiredField: true,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _inputField(
                          label: 'Biaya registrasi',
                          hint: 'Rp 0',
                          controller: _biayaController,
                          keyboardType: TextInputType.number,
                          digitsOnly: true,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  _publicationInfo(),

                  const SizedBox(height: 24),

                  // PUBLISH
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _isSaving
                          ? null
                          : () => _saveSeminar(publish: true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.primary,
                        foregroundColor: colors.onPrimary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              width: 23,
                              height: 23,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              _isEditing
                                  ? 'Simpan Perubahan'
                                  : 'Publikasikan Acara',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // DRAFT (hanya tampil saat membuat seminar baru)
                  if (!_isEditing)
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton(
                        onPressed: _isSaving
                            ? null
                            : () => _saveSeminar(publish: false),
                        child: const Text(
                          'Simpan sebagai Draft',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // =====================================================
  // POSTER UPLOAD WIDGET
  // =====================================================

  Widget _posterUpload() {
    final colors = Theme.of(context).colorScheme;
    final hasPoster = _posterBytes != null ||
        (_existingPosterUrl != null && _existingPosterUrl!.isNotEmpty);

    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: _isSaving ? null : _pickPoster,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          height: 155,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: colors.outlineVariant,
              width: 1.3,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: hasPoster
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_posterBytes != null)
                      Image.memory(
                        _posterBytes!,
                        fit: BoxFit.cover,
                      )
                    else
                      Image.network(
                        _existingPosterUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: colors.surfaceContainerHighest,
                            child: Icon(
                              Icons.image_outlined,
                              color: colors.onSurfaceVariant,
                              size: 32,
                            ),
                          );
                        },
                      ),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(9),
                        color: Colors.black54,
                        child: const Text(
                          'Ketuk untuk mengganti poster',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.file_upload_outlined,
                      size: 32,
                      color: colors.primary,
                    ),
                    const SizedBox(height: 9),
                    Text(
                      'Unggah banner acara',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'JPG / PNG / WEBP • Maksimal 5 MB',
                      style: TextStyle(
                        fontSize: 10,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  // =====================================================
  // FORM HELPERS
  // =====================================================

  Widget _label(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  InputDecoration _inputDecoration({
    String? hint,
    IconData? prefixIcon,
  }) {
    final colors = Theme.of(context).colorScheme;

    return InputDecoration(
      hintText: hint,
      prefixIcon: prefixIcon == null
          ? null
          : Icon(prefixIcon, size: 19),
      hintStyle: TextStyle(
        fontSize: 12,
        color: colors.onSurfaceVariant.withValues(
          alpha: 0.7,
        ),
      ),
      filled: true,
      fillColor: colors.surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 16,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(
          color: colors.outlineVariant,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(
          color: colors.primary,
          width: 1.5,
        ),
      ),
    );
  }

  Widget _inputField({
    required String label,
    required String hint,
    required TextEditingController controller,
    int maxLines = 1,
    TextInputType? keyboardType,
    IconData? prefixIcon,
    bool requiredField = false,
    bool readOnly = false,
    bool digitsOnly = false,
    bool positiveInteger = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          readOnly: readOnly,
          inputFormatters: digitsOnly
              ? [FilteringTextInputFormatter.digitsOnly]
              : null,
          decoration: _inputDecoration(
            hint: hint,
            prefixIcon: prefixIcon,
          ),
          validator: (value) {
            final input = value?.trim() ?? '';

            if (requiredField && input.isEmpty) {
              return '$label wajib diisi';
            }

            if (positiveInteger &&
                (int.tryParse(input) ?? 0) <= 0) {
              return 'Masukkan angka lebih dari 0';
            }

            return null;
          },
        ),
      ],
    );
  }

  Widget _dateTimeField({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        const SizedBox(height: 8),
        Material(
          color: colors.surface,
          borderRadius: BorderRadius.circular(13),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(13),
            child: Container(
              height: 52,
              padding: const EdgeInsets.symmetric(
                horizontal: 13,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: colors.outlineVariant,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      value,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const Icon(Icons.keyboard_arrow_down),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _eventTypeSelector() {
    final colors = Theme.of(context).colorScheme;

    const options = [
      ('offline', 'Offline'),
      ('online', 'Online'),
      ('hybrid', 'Hybrid'),
    ];

    return Wrap(
      spacing: 8,
      children: options.map((option) {
        final selected = _eventType == option.$1;

        return ChoiceChip(
          label: Text(option.$2),
          selected: selected,
          onSelected: _isSaving
              ? null
              : (_) => _changeEventType(option.$1),
          selectedColor: colors.primaryContainer,
          labelStyle: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected
                ? colors.onPrimaryContainer
                : colors.onSurfaceVariant,
          ),
        );
      }).toList(),
    );
  }

  Widget _publicationInfo() {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: colors.primaryContainer.withValues(
          alpha: 0.25,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.auto_awesome_outlined,
            color: colors.primary,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Publikasi instan',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Semua user yang login dapat membuat seminar. '
                  'Seminar dengan status published akan tersedia '
                  'di halaman Jelajahi.',
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.5,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
