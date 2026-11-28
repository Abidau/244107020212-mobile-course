import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/paginated_item_model.dart';
import '../providers/pagination_providers.dart';

/// Widget PaginatedList sesuai panduan Praktikum 5:
/// - Lazy loading menggunakan ListView.builder
/// - Infinite scroll dengan threshold maxScrollExtent - 200
/// - Indikator loading di item terakhir
/// - Item widget menggunakan const constructor & CachedNetworkImage teroptimasi
class PaginatedListView extends ConsumerStatefulWidget {
  const PaginatedListView({super.key});

  @override
  ConsumerState<PaginatedListView> createState() => _PaginatedListViewState();
}

class _PaginatedListViewState extends ConsumerState<PaginatedListView> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    // Threshold pemicu pagination: 200 piksel sebelum batas bawah
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(paginatedListProvider.notifier).loadNextPage();
    }
  }

  void _onRefresh() {
    ref.read(paginatedListProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(paginatedListProvider);
    final items = state.items;
    final hasMore = state.hasMore;

    return Column(
      children: [
        _buildInfoCard(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => _onRefresh(),
            child: ListView.builder(
              key: const Key('paginated_infinite_list'),
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: items.length + (hasMore ? 1 : 0),
              itemBuilder: (context, index) {
                // Item spinner loading di akhir list jika masih ada halaman berikutnya
                if (index == items.length) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                return ItemTile(
                  key: ValueKey(items[index].id),
                  item: items[index],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline, color: Colors.blue),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  '5. Lazy Loading, Pagination, dan Optimasi Gambar',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
              ),
              IconButton(
                key: const Key('refresh_paginated_list_btn'),
                icon: const Icon(Icons.refresh, color: Colors.blue),
                onPressed: _onRefresh,
                tooltip: 'Refresh List',
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            '• Lazy Loading: ListView.builder hanya membangun item di viewport\n'
            '• Infinite Scroll: Memuat halaman otomatis saat scroll mendekati 200px dari akhir\n'
            '• memCacheWidth (300) & memCacheHeight (200): Decode gambar sesuai ukuran tampil\n'
            '• CachedNetworkImage: Simpan ke disk lokal dan tampilkan placeholder/shimmer',
            style: TextStyle(fontSize: 11, color: Colors.black87, height: 1.3),
          ),
        ],
      ),
    );
  }
}

/// Widget Tile Item dengan Optimasi Gambar (Sesuai Praktikum 5 Bagian 3)
class ItemTile extends StatelessWidget {
  const ItemTile({super.key, required this.item});

  final PerformanceItem item;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      elevation: 1,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Gambar Teroptimasi dengan memCache & CachedNetworkImage
          SizedBox(
            width: 110,
            height: 100,
            child: CachedNetworkImage(
              imageUrl: item.imageUrl,
              fit: BoxFit.cover,
              // Optimasi decode ukuran tampil, bukan resolusi penuh (memCache)
              memCacheWidth: 300,
              memCacheHeight: 200,
              fadeInDuration: const Duration(milliseconds: 200),
              placeholder: (context, url) => Container(
                color: Colors.grey.shade200,
                child: const Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
              errorWidget: (context, url, error) => Container(
                color: Colors.grey.shade100,
                child: const Center(
                  child: Icon(Icons.broken_image, color: Colors.grey),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.indigo.shade50,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          item.category,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.indigo.shade800,
                          ),
                        ),
                      ),
                      Text(
                        'ID: #${item.id}',
                        style: const TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}
