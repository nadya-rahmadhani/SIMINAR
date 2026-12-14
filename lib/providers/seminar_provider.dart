import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show DateTimeRange;

import '../models/seminar.dart';
import '../services/seminar_service.dart';
import '../services/registration_service.dart';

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
  bool get isConfirmed =>
    registrationStatus == DbStatus.registered &&
    (paymentStatus == DbStatus.paymentFree ||
        paymentStatus == DbStatus.paymentVerified);
}

/// State aplikasi untuk alur: Jelajahi -> Detail -> Pendaftaran -> Pembayaran.
class SeminarProvider extends ChangeNotifier {
  final SeminarService _service;
  final RegistrationService _registrations;

  SeminarProvider({
    SeminarService? service,
    RegistrationService? registrations,
  })  : _service = service ?? SeminarService(),
        _registrations = registrations ?? RegistrationService();
  List<Seminar> _all = const [];
  bool _loading = false;
  bool _loaded = false;
  String? _loadError;

  bool get loading => _loading;

  bool get hasLoaded => _loaded;

  String? get loadError => _loadError;

  bool get hasAnySeminar => _all.isNotEmpty;

  Future<void> load({bool force = false}) async {
    if (_loading || (_loaded && !force)) return;
    _loading = true;
    _loadError = null;
    notifyListeners();
    try {
      _all = await _service.fetchActive();
      _loaded = true;
    } catch (e) {
      debugPrint('Gagal memuat seminar: $e');
      _loadError = 'Seminar gagal dimuat. Periksa koneksi internet lalu '
          'coba lagi.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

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

  int get activeFilterCount =>
      (_category != null ? 1 : 0) +
      (_format != FormatFilter.semua ? 1 : 0) +
      (_dateFilter != DateFilter.semua ? 1 : 0) +
      (_price != PriceFilter.semua ? 1 : 0) +
      (_sort != SortOption.terdekat ? 1 : 0);

  bool get hasAdvancedFilter => activeFilterCount > 0;

  static const featuredCategories = [
    'Teknologi', 'Bisnis', 'Pendidikan', 'Kesehatan', 'Karier',
  ];

  List<String> get allCategories {
    final featured = featuredCategories.toList();
    if (_category != null && !featured.contains(_category)) {
      featured.add(_category!);
    }
    return featured;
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
    _category = null;
    _format = FormatFilter.semua;
    _dateFilter = DateFilter.semua;
    _dateRange = null;
    _price = PriceFilter.semua;
    _sort = SortOption.terdekat;
    notifyListeners();
  }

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
MyRegistration? _myRegistration;
bool _checkingRegistration = false;

Seminar? get selected => _selected;

MyRegistration? get myRegistration => _myRegistration;

bool get checkingRegistration => _checkingRegistration;

void select(Seminar seminar) {
  _selected = seminar;
  _resetRegistration();
  _myRegistration = null;
  _checkingRegistration = true;
  notifyListeners();

  unawaited(refreshSelected());
}

Future<bool> selectById(String id) async {
  Seminar? found;

  for (final s in _all) {
    if (s.id == id) found = s;
  }

  if (found == null) {
    try {
      found = await _service.fetchById(id);
    } catch (e) {
      debugPrint('Gagal memuat seminar $id: $e');
    }
  }

  if (found == null) return false;

  select(found);
  return true;
}

Future<void> refreshSelected() async {
  final current = _selected;
  final seminarId = current?.dbId;

  if (current == null || seminarId == null) {
    _checkingRegistration = false;
    notifyListeners();
    return;
  }

  _checkingRegistration = true;
  notifyListeners();

  Seminar? fresh;
  MyRegistration? mine;

  try {
    fresh = await _service.fetchById(current.id);
  } catch (e) {
    debugPrint('Gagal memperbarui detail seminar: $e');
  }

  try {
    mine = await _registrations.findMine(seminarId);
  } catch (e) {
    debugPrint('Gagal memeriksa pendaftaran: $e');
  }

  if (_selected?.id != current.id) return;

  if (fresh != null) {
    _selected = fresh;
    _all = [
      for (final s in _all)
        if (s.id == fresh.id) fresh else s,
    ];
  }

  _myRegistration = mine;
  _checkingRegistration = false;
  notifyListeners();
}

void _resetRegistration() {
  _agreed = false;
  _proof = null;
  _registrationId = null;
  _submitting = false;
  _submitError = null;
}
  bool _agreed = false;
  bool get agreed => _agreed;

  void setAgreed(bool value) {
    _agreed = value;
    notifyListeners();
  }

  int get serviceFee => 0;
  int get total => (_selected?.price ?? 0) + serviceFee;

  Future<ParticipantInfo> fetchParticipant() =>
      _registrations.fetchParticipant();

  ProofFile? _proof;
  bool _submitting = false;
  int? _registrationId;
  String? _submitError;

  ProofFile? get proof => _proof;
  String? get proofName => _proof?.name;
  int? get proofSize => _proof?.size;
  bool get submitting => _submitting;
  int? get registrationId => _registrationId;

  String? get submitError => _submitError;

  String get registrationCode => _registrationId == null
      ? '-'
      : 'REG-${_registrationId.toString().padLeft(6, '0')}';

  void setProof(ProofFile file) {
    _proof = file;
    notifyListeners();
  }

  void clearProof() {
    _proof = null;
    notifyListeners();
  }

  Future<bool> submitFreeRegistration() {
    final seminar = _selected;
    if (seminar == null) return Future.value(false);
    return _runSubmit(() => _registrations.registerFree(seminar));
  }

  Future<bool> submitPayment() {
    final seminar = _selected;
    final proof = _proof;
    if (seminar == null || proof == null) return Future.value(false);
    return _runSubmit(
      () => _registrations.submitPaid(
        seminar,
        proof,
        existing: _myRegistration,
      ),
    );
  }

  Future<bool> _runSubmit(Future<int> Function() action) async {
    if (_submitting) return false;
    _submitting = true;
    _submitError = null;
    notifyListeners();
    try {
      _registrationId = await action();
      _refreshAfterSubmit();
      return true;
    } catch (e) {
      debugPrint('Pendaftaran gagal: $e');
      _submitError = RegistrationService.friendlyError(e);
      return false;
    } finally {
      _submitting = false;
      notifyListeners();
    }
  }

  void _refreshAfterSubmit() {
    unawaited(refreshSelected());
    unawaited(load(force: true));
  }

  Future<String?> reportSelected({
    required String reason,
    String description = '',
  }) async {
    final seminar = _selected;
    if (seminar == null) return 'Seminar tidak ditemukan.';
    try {
      await _registrations.report(
        seminar,
        reason: reason,
        description: description,
      );
      return null;
    } catch (e) {
      debugPrint('Laporan gagal: $e');
      return RegistrationService.friendlyError(e);
    }
  }
}
