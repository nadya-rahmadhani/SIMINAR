import 'notification_page.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/seminar_provider.dart';
import '../utils/format.dart';
import '../widgets/seminar_widgets.dart';
import 'seminar_detail_page.dart';
import '../widgets/seminar_layout.dart';

class ExplorePage extends StatefulWidget {
  final String? initialCategory;
  final String? initialSearch;

  const ExplorePage({super.key, this.initialCategory, this.initialSearch});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.initialSearch ?? '';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final p = context.read<SeminarProvider>();
      p.applyInitial(
        category: widget.initialCategory,
        search: widget.initialSearch,
      );
      p.load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openFilterSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => const _FilterSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<SeminarProvider>();
    final results = p.results;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jelajahi Seminar'),
        actions: [
          IconButton(
            tooltip: 'Notifikasi',
            onPressed: () => Navigator.push<void>(context, MaterialPageRoute<void>(builder: (_) => const NotificationPage())),
            icon: const Icon(Icons.notifications_none_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => p.load(force: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: pagePadding(context),
          children: [
            SearchBar(
              controller: _searchController,
              hintText: 'Cari judul, topik, atau pembicara',
              leading: const Icon(Icons.search_rounded),
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 16),
              ),
              trailing: [
                if (_searchController.text.isNotEmpty)
                  IconButton(
                    tooltip: 'Hapus pencarian',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _searchController.clear();
                      p.setQuery('');
                    },
                  ),
              ],
              onChanged: p.setQuery,
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: p.allCategories.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final value = i == 0 ? null : p.allCategories[i - 1];
                  final selected = p.category == value;
                  return ChoiceChip(
                    label: Text(value ?? 'Semua'),
                    selected: selected,
                    selectedColor: cs.primary,
                    showCheckmark: false,
                    labelStyle: theme.textTheme.labelLarge?.copyWith(
                      color: selected ? cs.onPrimary : cs.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => p.setCategory(value),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${results.length} seminar ditemukan',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _openFilterSheet,
                  icon: Badge(
                    isLabelVisible: p.activeFilterCount > 0,
                    label: Text('${p.activeFilterCount}'),
                    child: const Icon(Icons.tune_rounded, size: 20),
                  ),
                  label: const Text('Filter'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (p.loadError != null && p.hasLoaded)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Icon(Icons.cloud_off_rounded, size: 16, color: cs.error),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Gagal memperbarui data. Menampilkan data terakhir.',
                        style: theme.textTheme.bodySmall?.copyWith(color: cs.error),
                      ),
                    ),
                  ],
                ),
              ),
            if (!p.hasLoaded && p.loadError != null)
              _ErrorState(
                message: p.loadError!,
                onRetry: () => p.load(force: true),
              )
            else if (!p.hasLoaded || (p.loading && results.isEmpty))
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (results.isEmpty)
              _EmptyState(noSeminarAtAll: !p.hasAnySeminar)
            else
              for (final s in results)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SeminarCard(
                    seminar: s,
                    onTap: () {
                      context.read<SeminarProvider>().select(s);
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const SeminarDetailPage(),
                        ),
                      );
                    },
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final bool noSeminarAtAll;
  const _EmptyState({required this.noSeminarAtAll});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Icon(
            noSeminarAtAll ? Icons.event_busy_rounded : Icons.search_off_rounded,
            size: 48,
            color: cs.outline,
          ),
          const SizedBox(height: 12),
          Text(
            noSeminarAtAll ? 'Belum ada seminar aktif' : 'Seminar tidak ditemukan',
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            noSeminarAtAll
                ? 'Seminar yang dipublikasikan penyelenggara akan muncul di sini.'
                : 'Coba kata kunci atau filter yang berbeda.',
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Icon(Icons.cloud_off_rounded, size: 48, color: cs.outline),
          const SizedBox(height: 12),
          Text(
            'Tidak dapat memuat seminar',
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          FilledButton.tonalIcon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }
}

class _FilterSheet extends StatelessWidget {
  const _FilterSheet();

  Future<void> _pickRange(BuildContext context, SeminarProvider p) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
      initialDateRange: p.dateRange,
      helpText: 'Pilih rentang tanggal',
      saveText: 'Terapkan',
    );
    if (picked != null) p.setDateRange(picked);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<SeminarProvider>();
    final text = Theme.of(context).textTheme;

    Widget section(String title, Widget child) => Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              child,
            ],
          ),
        );

    final range = p.dateRange;
    final rangeLabel = range == null
        ? DateFilter.rentang.label
        : '${formatDate(range.start)} – ${formatDate(range.end)}';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Filter seminar',
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            section(
              'Format',
              SegmentedButton<FormatFilter>(
                showSelectedIcon: false,
                segments: [
                  for (final f in FormatFilter.values)
                    ButtonSegment(value: f, label: Text(f.label)),
                ],
                selected: {p.format},
                onSelectionChanged: (v) => p.setFormat(v.first),
              ),
            ),
            section(
              'Tanggal',
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final d in DateFilter.values)
                    ChoiceChip(
                      label: Text(d == DateFilter.rentang ? rangeLabel : d.label),
                      selected: p.dateFilter == d,
                      onSelected: (_) {
                        if (d == DateFilter.rentang) {
                          _pickRange(context, p);
                        } else {
                          p.setDateFilter(d);
                        }
                      },
                    ),
                ],
              ),
            ),
            section(
              'Harga',
              SegmentedButton<PriceFilter>(
                showSelectedIcon: false,
                segments: [
                  for (final f in PriceFilter.values)
                    ButtonSegment(value: f, label: Text(f.label)),
                ],
                selected: {p.price},
                onSelectionChanged: (v) => p.setPrice(v.first),
              ),
            ),
            section(
              'Urutkan',
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final o in SortOption.values)
                    ChoiceChip(
                      label: Text(o.label),
                      selected: p.sort == o,
                      onSelected: (_) => p.setSort(o),
                    ),
                ],
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: p.hasAdvancedFilter ? p.resetAdvancedFilter : null,
                    child: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'Lihat ${p.results.length} seminar',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}