import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show DateTimeRange;

import '../models/seminar.dart';
import '../services/seminar_service.dart';

enum FormatFilter {
  semua('Semua'),
  online('Online'),
  offline('Offline');

  final String label;
  const FormatFilter(this.label);
}

enum DateFilter {
  semua('Semua'),
  mingguIni('Minggu ini'),
  bulanIni('Bulan ini'),
  rentang('Pilih rentang');

  final String label;
  const DateFilter(this.label);
}

enum PriceFilter {
  semua('Semua'),
  gratis('Gratis'),
  berbayar('Berbayar');

  final String label;
  const PriceFilter(this.label);
}

enum SortOption {
  terdekat('Terdekat'),
  termurah('Termurah'),
  termahal('Termahal');

  final String label;
  const SortOption(this.label);
}

/// Informasi pendaftaran pengguna pada seminar yang sedang dipilih.
class RegistrationAccess {
  final int registrationId;
  final String registrationStatus;
  final String paymentStatus;

  const RegistrationAccess({
    required this.registrationId,
    required this.registrationStatus,
    required this.paymentStatus,
  });

  /// Seminar gratis dapat diakses setelah terdaftar.
  /// Seminar berbayar hanya dapat diakses setelah pembayaran berstatus paid.
  bool isConfirmed({required bool isFree}) {
    if (registrationStatus != 'registered') return false;
    if (isFree) {
      return paymentStatus == 'unpaid' || paymentStatus == 'paid';
    }
    return paymentStatus == 'paid';
  }
}

/// State aplikasi untuk alur: Jelajahi -> Detail -> Pendaftaran -> Pembayaran.
class SeminarProvider extends ChangeNotifier {
  final SeminarService _service;

  SeminarProvider({SeminarService? service})
      : _service = service ?? SeminarService();

  // ------------------------------------------------------------ Data
  List<Seminar> _all = const [];
  bool _loading = false;
  bool _loaded = false;
  bool _isSample = false;

  bool get loading => _loading;

  /// true jika data dari server gagal dimuat dan yang tampil adalah data contoh.
  bool get isSample => _isSample;

  /// Muat seminar dari Supabase. Jika gagal atau kosong, pakai data contoh
  /// (pola yang sama dengan HomeService).
  Future<void> load({bool force = false}) async {
    if (_loading || (_loaded && !force)) return;
    _loading = true;
    notifyListeners();
    try {
      final data = await _service.fetchActive();
      if (data.isEmpty) {
        _all = sampleSeminars;
        _isSample = true;
      } else {
        _all = data;
        _isSample = false;
      }
    } catch (_) {
      _all = sampleSeminars;
      _isSample = true;
    }
    _loaded = true;
    _loading = false;
    notifyListeners();
  }

  // ------------------------------------------------------------- Jelajahi
  // Chip di atas daftar = KATEGORI (pilih satu, null = Semua).
  // Tombol Filter = penyaringan lebih dalam: format, tanggal, harga, urutan.
  String _query = '';
  String? _category;
  FormatFilter _format = FormatFilter.semua;
  DateFilter _dateFilter = DateFilter.semua;
  DateTimeRange? _dateRange;
  PriceFilter _price = PriceFilter.semua;
  SortOption _sort = SortOption.terdekat;

  String get query => _query;
  String? get category => _category;
  FormatFilter get format => _format;
  DateFilter get dateFilter => _dateFilter;
  DateTimeRange? get dateRange => _dateRange;
  PriceFilter get price => _price;
  SortOption get sort => _sort;

  /// Jumlah filter lanjutan yang aktif (untuk badge tombol Filter).
  int get activeFilterCount =>
      (_format != FormatFilter.semua ? 1 : 0) +
      (_dateFilter != DateFilter.semua ? 1 : 0) +
      (_price != PriceFilter.semua ? 1 : 0) +
      (_sort != SortOption.terdekat ? 1 : 0);

  bool get hasAdvancedFilter => activeFilterCount > 0;

  /// Kategori untuk chip, diambil dari data (selalu memuat kategori terpilih).
  List<String> get allCategories {
    final set = _all.map((s) => s.category).where((c) => c.isNotEmpty).toSet();
    if (_category != null) set.add(_category!);
    return set.toList()..sort();
  }

  void setQuery(String value) {
    _query = value;
    notifyListeners();
  }

  void setCategory(String? value) {
    _category = value;
    notifyListeners();
  }

  void setFormat(FormatFilter value) {
    _format = value;
    notifyListeners();
  }

  void setDateFilter(DateFilter value) {
    _dateFilter = value;
    if (value != DateFilter.rentang) _dateRange = null;
    notifyListeners();
  }

  void setDateRange(DateTimeRange range) {
    _dateFilter = DateFilter.rentang;
    _dateRange = range;
    notifyListeners();
  }

  void setPrice(PriceFilter value) {
    _price = value;
    notifyListeners();
  }

  void setSort(SortOption value) {
    _sort = value;
    notifyListeners();
  }

  void resetAdvancedFilter() {
    _format = FormatFilter.semua;
    _dateFilter = DateFilter.semua;
    _dateRange = null;
    _price = PriceFilter.semua;
    _sort = SortOption.terdekat;
    notifyListeners();
  }

  /// Dipakai saat Jelajahi dibuka dari beranda (kategori / pencarian awal).
  void applyInitial({String? category, String? search}) {
    resetAdvancedFilter();
    _category = (category != null && category.isNotEmpty) ? category : null;
    _query = search ?? '';
    notifyListeners();
  }

  bool _matchesDate(Seminar s) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(s.date.year, s.date.month, s.date.day);
    switch (_dateFilter) {
      case DateFilter.semua:
        return true;
      case DateFilter.mingguIni:
        // Senin–Minggu pada pekan berjalan.
        final start = today.subtract(Duration(days: today.weekday - 1));
        final end = start.add(const Duration(days: 7));
        return !d.isBefore(start) && d.isBefore(end);
      case DateFilter.bulanIni:
        return d.year == today.year && d.month == today.month;
      case DateFilter.rentang:
        final r = _dateRange;
        if (r == null) return true;
        final start = DateTime(r.start.year, r.start.month, r.start.day);
        final end = DateTime(r.end.year, r.end.month, r.end.day);
        return !d.isBefore(start) && !d.isAfter(end);
    }
  }

  List<Seminar> get results {
    Iterable<Seminar> r = _all;

    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty) {
      r = r.where((s) {
        final fields = [
          s.title,
          s.organizer,
          s.category,
          s.location,
          ...s.speakers,
        ];
        return fields.any((f) => f.toLowerCase().contains(q));
      });
    }
    if (_category != null) r = r.where((s) => s.category == _category);

    switch (_format) {
      case FormatFilter.semua:
        break;
      case FormatFilter.online:
        r = r.where((s) => s.isOnline);
      case FormatFilter.offline:
        r = r.where((s) => !s.isOnline);
    }
    switch (_price) {
      case PriceFilter.semua:
        break;
      case PriceFilter.gratis:
        r = r.where((s) => s.isFree);
      case PriceFilter.berbayar:
        r = r.where((s) => !s.isFree);
    }
    r = r.where(_matchesDate);

    final list = r.toList();
    switch (_sort) {
      case SortOption.terdekat:
        list.sort((a, b) => a.date.compareTo(b.date));
      case SortOption.termurah:
        list.sort((a, b) => a.price.compareTo(b.price));
      case SortOption.termahal:
        list.sort((a, b) => b.price.compareTo(a.price));
    }
    return list;
  }

  // ---------------------------------------------------- Seminar terpilih
  Seminar? _selected;
  Seminar? get selected => _selected;

  bool _checkingRegistration = false;
  bool get checkingRegistration => _checkingRegistration;

  RegistrationAccess? _myRegistration;
  RegistrationAccess? get myRegistration => _myRegistration;

  void select(Seminar seminar) {
    _selected = seminar;
    _resetRegistration();
    _myRegistration = null;
    _checkingRegistration = true;
    notifyListeners();

    checkMyRegistration();
  }

  /// Pilih seminar berdasarkan id (dipakai dari beranda). Mengembalikan
  /// false jika seminar tidak ditemukan.
  Future<bool> selectById(String id) async {
    Seminar? found;
    for (final s in _all) {
      if (s.id == id) found = s;
    }
    if (found == null) {
      try {
        found = await _service.fetchById(id);
      } catch (_) {
        found = null;
      }
    }
    if (found == null) {
      for (final s in sampleSeminars) {
        if (s.id == id) found = s;
      }
    }
    if (found == null) return false;
    select(found);
    return true;
  }

  /// Memeriksa pendaftaran pengguna yang sedang login untuk seminar terpilih.
  Future<void> checkMyRegistration() async {
    final seminar = _selected;
    final user = Supabase.instance.client.auth.currentUser;

    _myRegistration = null;

    if (seminar == null || seminar.dbId == null || user == null) {
      _checkingRegistration = false;
      notifyListeners();
      return;
    }

    final requestedSeminarId = seminar.dbId!;
    _checkingRegistration = true;
    notifyListeners();

    try {
      final response = await Supabase.instance.client
          .from('registrations')
          .select(
            'registration_id, registration_status, payment_status',
          )
          .eq('user_id', user.id)
          .eq('seminar_id', requestedSeminarId)
          .maybeSingle();

      // Hindari hasil query lama menimpa status seminar yang baru dipilih.
      if (_selected?.dbId != requestedSeminarId) return;

      if (response != null) {
        _myRegistration = RegistrationAccess(
          registrationId:
              int.tryParse(response['registration_id'].toString()) ?? 0,
          registrationStatus:
              response['registration_status']?.toString() ?? '',
          paymentStatus:
              response['payment_status']?.toString() ?? '',
        );
      } else {
        _myRegistration = null;
      }
    } catch (e) {
      debugPrint('Gagal memeriksa pendaftaran seminar: $e');
      if (_selected?.dbId == requestedSeminarId) {
        _myRegistration = null;
      }
    } finally {
      if (_selected?.dbId == requestedSeminarId) {
        _checkingRegistration = false;
        notifyListeners();
      }
    }
  }

  void _resetRegistration() {
    _agreed = false;
    _proofName = null;
    _proofSize = null;
    _registrationId = null;
    _submitting = false;
    _myRegistration = null;
    _checkingRegistration = false;
  }

  // ------------------------------------------------------- Pendaftaran
  bool _agreed = false;
  bool get agreed => _agreed;

  void setAgreed(bool value) {
    _agreed = value;
    notifyListeners();
  }

  /// Biaya layanan (sementara Rp0, sesuai desain).
  int get serviceFee => 0;
  int get total => (_selected?.price ?? 0) + serviceFee;

  // -------------------------------------------------------- Pembayaran
  String? _proofName;
  int? _proofSize;
  bool _submitting = false;
  String? _registrationId;

  String? get proofName => _proofName;
  int? get proofSize => _proofSize;
  bool get submitting => _submitting;
  String? get registrationId => _registrationId;

  void setProof(String name, int size) {
    _proofName = name;
    _proofSize = size;
    notifyListeners();
  }

  void clearProof() {
    _proofName = null;
    _proofSize = null;
    notifyListeners();
  }

  /// Kirim bukti pembayaran.
  /// TODO: unggah file ke Supabase Storage dan simpan data pendaftaran
  /// ke tabel `registrations` (payment_status = 'menunggu_verifikasi')
  /// setelah nama kolom dan bucket-nya dipastikan.
  Future<void> submitPayment() async {
    _submitting = true;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 900));
    _registrationId = _newRegistrationId();
    _submitting = false;
    notifyListeners();
  }

  /// Pendaftaran seminar gratis (tanpa pembayaran).
  Future<void> submitFreeRegistration() => submitPayment();

  String _newRegistrationId() {
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    final code = Random().nextInt(9000) + 1000;
    return 'REG-${two(now.year % 100)}${two(now.month)}${two(now.day)}-$code';
  }
}
