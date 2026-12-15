import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminEventsPage extends StatefulWidget {
  const AdminEventsPage({super.key});

  @override
  State<AdminEventsPage> createState() => _AdminEventsPageState();
}

class _AdminEventsPageState extends State<AdminEventsPage> {
  SupabaseClient get _client => Supabase.instance.client;
  late Future<List<Map<String, dynamic>>> _events;
  String _status = 'semua';

  @override
  void initState() {
    super.initState();
    _events = _fetch();
  }

  Future<List<Map<String, dynamic>>> _fetch() async {
    return await _client
        .from('seminars')
        .select()
        .order('created_at', ascending: false)
        .limit(200);
  }

  Future<void> _reload() async {
    final next = _fetch();
    setState(() => _events = next);
    try {
      await next;
    } catch (_) {
      // Error ditampilkan oleh FutureBuilder.
    }
  }

  String _first(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      final v = m[k];
      if (v != null && v.toString().isNotEmpty) return v.toString();
    }
    return '-';
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFF5F7FA),
      child: RefreshIndicator(
        onRefresh: _reload,
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _events,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 60),
                  Text('Gagal memuat: ${snapshot.error}',
                      textAlign: TextAlign.center),
                ],
              );
            }

            final all = snapshot.data ?? [];
            final statuses = <String>{
              for (final e in all) (e['status'] ?? '-').toString(),
            }.toList()
              ..sort();
            final options = ['semua', ...statuses];
            final items = _status == 'semua'
                ? all
                : all
                    .where((e) => (e['status'] ?? '-').toString() == _status)
                    .toList();

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final s in options)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(s),
                            selected: _status == s,
                            onSelected: (_) => setState(() => _status = s),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 80),
                    child: Text('Belum ada acara.', textAlign: TextAlign.center),
                  )
                else
                  ...items.map(_eventCard),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _eventCard(Map<String, dynamic> e) {
    final title = _first(e, ['title']);
    final status = _first(e, ['status']);
    final date = _first(e, ['start_datetime', 'start_date', 'seminar_date', 'event_date', 'date']);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.event_outlined, color: Color(0xFF2459E8)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    )),
                const SizedBox(height: 4),
                Text('Jadwal: $date',
                    style: const TextStyle(color: Colors.blueGrey, fontSize: 12)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2FF),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              status,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2459E8),
              ),
            ),
          ),
        ],
      ),
    );
  }
}