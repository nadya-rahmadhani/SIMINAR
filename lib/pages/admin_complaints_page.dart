import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/admin_support_service.dart';
import '../widgets/admin_ui.dart';

class AdminComplaintsPage extends StatefulWidget {
  const AdminComplaintsPage({super.key});

  @override
  State<AdminComplaintsPage> createState() => _AdminComplaintsPageState();
}

class _AdminComplaintsPageState extends State<AdminComplaintsPage> {
  late Future<List<AdminTicket>> _future;
  String? _expandedId;

  @override
  void initState() {
    super.initState();
    _future = AdminSupportService.fetchTickets();
  }

  Future<void> _reload() async {
    final next = AdminSupportService.fetchTickets();
    setState(() {
      _future = next;
    });
    try {
      await next;
    } catch (_) {
    }
  }

  void _toggle(String id) =>
      setState(() => _expandedId = _expandedId == id ? null : id);

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        children: [
          const AdminPageTitle(
            title: 'Pengaduan Pengguna',
            subtitle: 'Kelola pengaduan dan berikan tanggapan kepada pengguna.',
          ),
          FutureBuilder<List<AdminTicket>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done &&
                  !snap.hasData) {
                return const Padding(
                  padding: EdgeInsets.only(top: 60),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snap.hasError) {
                final e = snap.error;
                return AdminEmptyState(
                  icon: Icons.cloud_off_outlined,
                  message:
                      'Gagal memuat pengaduan.\n'
                      '${e is PostgrestException ? e.message : e}',
                  onRetry: _reload,
                );
              }
              final items = snap.data ?? [];
              if (items.isEmpty) {
                return const AdminEmptyState(
                  icon: Icons.chat_bubble_outline,
                  message: 'Belum ada pengaduan dari pengguna.',
                );
              }
              return Column(
                children: [
                  for (final item in items)
                    _TicketTile(
                      key: ValueKey(item.ticket.id),
                      item: item,
                      expanded: _expandedId == item.ticket.id,
                      onToggle: () => _toggle(item.ticket.id),
                      onSaved: _reload,
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TicketTile extends StatefulWidget {
  final AdminTicket item;
  final bool expanded;
  final VoidCallback onToggle;
  final Future<void> Function() onSaved;

  const _TicketTile({
    super.key,
    required this.item,
    required this.expanded,
    required this.onToggle,
    required this.onSaved,
  });

  @override
  State<_TicketTile> createState() => _TicketTileState();
}

class _TicketTileState extends State<_TicketTile> {
  late final TextEditingController _reply;
  late String _status;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _reply = TextEditingController(text: widget.item.ticket.adminReply ?? '');
    _status = widget.item.ticket.status;
  }

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final reply = _reply.text.trim();
    if (reply.isEmpty && _status == widget.item.ticket.status) {
      showAdminMessage(
        context,
        'Tulis tanggapan atau ubah status terlebih dahulu.',
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await AdminSupportService.respond(
        item: widget.item,
        reply: reply,
        status: _status,
      );
      if (!mounted) return;
      showAdminMessage(
        context,
        'Tanggapan terkirim ke ${widget.item.userName}.',
      );
      await widget.onSaved();
    } on PostgrestException catch (e) {
      if (mounted) showAdminMessage(context, e.message);
    } catch (e) {
      if (mounted) {
        showAdminMessage(context, e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _header() {
    final t = widget.item.ticket;
    return InkWell(
      onTap: widget.onToggle,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            AdminInitials(name: widget.item.userName),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.subject.isEmpty ? '(Tanpa judul)' : t.subject,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AdminColors.navy,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${adminShortDate(t.createdAt)} · ${widget.item.userName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AdminColors.muted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            AdminStatusBadge(status: t.status),
            const SizedBox(width: 6),
            AnimatedRotation(
              turns: widget.expanded ? 0.25 : 0,
              duration: const Duration(milliseconds: 200),
              child: const Icon(
                Icons.chevron_right,
                size: 20,
                color: Color(0xFFB8C2D3),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        color: AdminColors.navy,
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _body() {
    final t = widget.item.ticket;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(64, 16, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.description.isEmpty ? '-' : t.description,
                style: const TextStyle(
                  color: AdminColors.muted,
                  fontSize: 11,
                  height: 1.45,
                ),
              ),
              _label('Tanggapan admin'),
              TextField(
                controller: _reply,
                minLines: 3,
                maxLines: 6,
                style: const TextStyle(fontSize: 13),
                decoration: const InputDecoration(
                  hintText: 'Tulis tanggapan...',
                ),
              ),
              _label('Status pengaduan'),
              DropdownButtonFormField<String>(
                initialValue: _status,
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AdminColors.navy,
                ),
                borderRadius: BorderRadius.circular(12),
                dropdownColor: Colors.white,
                style: const TextStyle(color: AdminColors.navy, fontSize: 13),
                items: [
                  for (final s in AdminSupportService.statuses)
                    DropdownMenuItem(
                      value: s,
                      child: Text(AdminStatusBadge.labels[s] ?? s),
                    ),
                ],
                onChanged: _saving
                    ? null
                    : (v) => setState(() => _status = v ?? _status),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Kirim Tanggapan'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      padding: EdgeInsets.zero,
      child: AnimatedSize(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [_header(), if (widget.expanded) _body()],
        ),
      ),
    );
  }
}
