
import 'package:flutter/material.dart';

import '../services/support_service.dart';

class HelpCenterPage extends StatefulWidget {
  final String? initialCategory;

  const HelpCenterPage({
    super.key,
    this.initialCategory,
  });

  @override
  State<HelpCenterPage> createState() =>
      _HelpCenterPageState();
}

class _HelpCenterPageState extends State<HelpCenterPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  final _formKey = GlobalKey<FormState>();
  final _subject = TextEditingController();
  final _description = TextEditingController();

  String _category = 'account';
  bool _saving = false;

  late Future<List<SupportTicket>> _ticketsFuture;

  static const _navy = Color(0xFF0B1F3A);
  static const _blue = Color(0xFF2459E8);
  static const _bg = Color(0xFFF5F7FA);
  static const _muted = Color(0xFF64748B);

  static const Map<String, String> _categories = {
    'account': 'Masalah akun dan login',
    'registration': 'Pendaftaran seminar',
    'payment': 'Pembayaran',
    'material_certificate': 'Materi dan sertifikat',
    'technical': 'Kendala teknis aplikasi',
    'account_deletion': 'Permintaan penghapusan akun',
    'other': 'Lainnya',
  };

  @override
  void initState() {
    super.initState();

    if (_categories.containsKey(widget.initialCategory)) {
      _category = widget.initialCategory!;
    }

    _tabs = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialCategory == null ? 0 : 1,
    );

    _ticketsFuture = SupportService.getMyTickets();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _subject.dispose();
    _description.dispose();
    super.dispose();
  }

  void _message(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _refreshTickets() async {
    final next = SupportService.getMyTickets();

    setState(() {
      _ticketsFuture = next;
    });

    await next;
  }

  Future<void> _submitTicket() async {
    if (_saving || !_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _saving = true);

    try {
      await SupportService.createTicket(
        category: _category,
        subject: _subject.text,
        description: _description.text,
      );

      _subject.clear();
      _description.clear();

      setState(() {
        _category = 'account';
        _ticketsFuture = SupportService.getMyTickets();
      });

      _tabs.animateTo(0);

      _message(
        'Pengaduan berhasil dikirim. '
        'Kamu bisa memantau statusnya di Riwayat Pengaduan.',
      );
    } catch (e) {
      _message('Gagal mengirim pengaduan: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _categoryName(String value) =>
      _categories[value] ?? 'Lainnya';

  String _statusName(String value) {
    switch (value) {
      case 'open':
        return 'Menunggu';
      case 'in_progress':
        return 'Sedang diproses';
      case 'resolved':
        return 'Selesai';
      case 'closed':
        return 'Ditutup';
      default:
        return value;
    }
  }

  Color _statusColor(String value) {
    switch (value) {
      case 'open':
        return const Color(0xFFD97706);
      case 'in_progress':
        return _blue;
      case 'resolved':
        return const Color(0xFF159B64);
      case 'closed':
        return _muted;
      default:
        return _muted;
    }
  }

  String _date(DateTime value) {
    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');

    return '$day/$month/${value.year}';
  }

  Widget _ticketCard(SupportTicket ticket) {
    final color = _statusColor(ticket.status);

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE7ECF3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  ticket.subject,
                  style: const TextStyle(
                    color: _navy,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _statusName(ticket.status),
                  style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Text(
            _categoryName(ticket.category),
            style: const TextStyle(
              color: _blue,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 7),

          Text(
            ticket.description,
            style: const TextStyle(
              color: _muted,
              fontSize: 12,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            'Dikirim ${_date(ticket.createdAt)}',
            style: const TextStyle(
              color: _muted,
              fontSize: 10,
            ),
          ),

          if (ticket.adminReply != null &&
              ticket.adminReply!.trim().isNotEmpty) ...[
            const Divider(height: 22),
            const Row(
              children: [
                Icon(
                  Icons.support_agent,
                  color: _blue,
                  size: 18,
                ),
                SizedBox(width: 7),
                Text(
                  'Balasan pengelola SIMINAR',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              ticket.adminReply!,
              style: const TextStyle(
                color: _muted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _historyTab() {
    return FutureBuilder<List<SupportTicket>>(
      future: _ticketsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: _blue),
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
                    'Riwayat pengaduan gagal dimuat.',
                    style: TextStyle(
                      color: _navy,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _refreshTickets,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          );
        }

        final tickets = snapshot.data ?? [];

        return RefreshIndicator(
          color: _blue,
          onRefresh: _refreshTickets,
          child: tickets.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 100),
                    Icon(
                      Icons.inbox_outlined,
                      color: Color(0xFFCBD5E1),
                      size: 65,
                    ),
                    SizedBox(height: 15),
                    Center(
                      child: Text(
                        'Belum ada pengaduan',
                        style: TextStyle(
                          color: _navy,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    SizedBox(height: 7),
                    Center(
                      child: Text(
                        'Pengaduan yang kamu kirim akan muncul di sini.',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: tickets.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: 11),
                  itemBuilder: (context, index) =>
                      _ticketCard(tickets[index]),
                ),
        );
      },
    );
  }

  Widget _formTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ada kendala dengan SIMINAR?',
              style: TextStyle(
                color: _navy,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 7),

            const Text(
              'Sampaikan masalah yang kamu alami. '
              'Pengelola dapat meninjau pengaduan dan '
              'memberikan tanggapan melalui tiket ini.',
              style: TextStyle(
                color: _muted,
                fontSize: 12,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 22),

            const Text(
              'Kategori masalah',
              style: TextStyle(
                color: _navy,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),

            const SizedBox(height: 8),

            DropdownButtonFormField<String>(
              initialValue: _category,
              isExpanded: true,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 13,
                ),
              ),
              items: _categories.entries.map((entry) {
                return DropdownMenuItem<String>(
                  value: entry.key,
                  child: Text(
                    entry.value,
                    style: const TextStyle(fontSize: 12),
                  ),
                );
              }).toList(),
              onChanged: _saving
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => _category = value);
                      }
                    },
            ),

            const SizedBox(height: 18),

            const Text(
              'Judul pengaduan',
              style: TextStyle(
                color: _navy,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),

            const SizedBox(height: 8),

            TextFormField(
              controller: _subject,
              enabled: !_saving,
              maxLength: 120,
              decoration: const InputDecoration(
                hintText: 'Contoh: Tidak bisa mengunggah bukti pembayaran',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if ((value ?? '').trim().length < 5) {
                  return 'Judul minimal 5 karakter';
                }
                return null;
              },
            ),

            const SizedBox(height: 12),

            const Text(
              'Deskripsi masalah',
              style: TextStyle(
                color: _navy,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),

            const SizedBox(height: 8),

            TextFormField(
              controller: _description,
              enabled: !_saving,
              maxLines: 6,
              maxLength: 2000,
              decoration: const InputDecoration(
                hintText:
                    'Jelaskan kendala yang kamu alami secara detail...',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              validator: (value) {
                if ((value ?? '').trim().length < 10) {
                  return 'Deskripsi minimal 10 karakter';
                }
                return null;
              },
            ),

            const SizedBox(height: 15),

            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _saving ? null : _submitTicket,
                icon: _saving
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(
                  _saving
                      ? 'Mengirim pengaduan...'
                      : 'Kirim Pengaduan',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: _blue,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ),

            const SizedBox(height: 12),

            const Text(
              'Jangan sertakan kata sandi, OTP, atau informasi '
              'rahasia lainnya dalam pengaduan.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _muted,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: const Text('Pusat Bantuan'),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: _navy,
        bottom: TabBar(
          controller: _tabs,
          labelColor: _blue,
          unselectedLabelColor: _muted,
          indicatorColor: _blue,
          tabs: const [
            Tab(text: 'Riwayat Pengaduan'),
            Tab(text: 'Buat Pengaduan'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _historyTab(),
          _formTab(),
        ],
      ),
    );
  }
}
