import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import 'item_detail_screen.dart';

class ItemsScreen extends StatefulWidget {
  const ItemsScreen({super.key});
  @override
  State<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends State<ItemsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  List<dynamic> _lost  = [];
  List<dynamic> _found = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _load();
  }

  Future<void> _load() async {
    try {
      final api   = context.read<ApiService>();
      final lost  = await api.getItems(type: 'lost');
      final found = await api.getItems(type: 'found');
      setState(() {
        _lost    = lost;
        _found   = found;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  Future<void> _resolveItem(String itemId, String itemName) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16)),
        title: const Text('Mark as Returned?'),
        content: Text(
          '"$itemName" will be marked as returned and '
          'removed from the list after 24 hours.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1D9E75),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Yes, mark returned')),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await context.read<ApiService>().resolveItem(itemId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                '✅ Marked as returned! Removes after 24 hours.'),
              backgroundColor: Color(0xFF1D9E75),
            ));
          _load();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'),
              backgroundColor: Colors.red));
        }
      }
    }
  }

  Widget _buildEmpty(String type) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100, height: 100,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle),
            child: Icon(
              type == 'lost'
                ? Icons.search_off_rounded
                : Icons.inventory_2_outlined,
              size: 48, color: Colors.grey.shade400),
          ),
          const SizedBox(height: 16),
          Text('No $type items',
            style: const TextStyle(
              fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(
            type == 'lost'
              ? 'Lost items posted by students\nwill appear here'
              : 'Found items posted by students\nwill appear here',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade500)),
        ],
      ),
    );
  }

  Widget _imagePlaceholder(bool isLost, double height) {
    return Container(
      width: double.infinity,
      height: height,
      color: isLost ? Colors.red.shade50 : Colors.green.shade50,
      child: Icon(
        isLost ? Icons.search_rounded : Icons.check_circle_outline,
        size: 48,
        color: isLost
          ? Colors.red.shade200 : Colors.green.shade200),
    );
  }

  Widget _buildCard(Map<String, dynamic> item) {
    final isLost  = item['type'] == 'lost';
    final imgPath = item['image_url'];
    final fullUrl = imgPath != null
      ? '${ApiService.baseUrl}/$imgPath' : null;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 2,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.push(context,
          MaterialPageRoute(
            builder: (_) => ItemDetailScreen(
              item: item,
              onResolve: () => _resolveItem(
                item['id'], item['name']),
            ),
          ),
        ).then((_) => _load()),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Image ──────────────────────────────────
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16)),
              child: fullUrl != null
                ? Image.network(
                    fullUrl,
                    width: double.infinity,
                    height: 140,
                    fit: BoxFit.cover,
                    loadingBuilder: (ctx, child, prog) =>
                      prog == null ? child : Container(
                        height: 140,
                        color: Colors.grey.shade100,
                        child: const Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2))),
                    errorBuilder: (_, __, ___) =>
                      _imagePlaceholder(isLost, 140),
                  )
                : _imagePlaceholder(isLost, 140),
            ),

            // ── Content ────────────────────────────────
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // Type badge + date
                  Row(
                    mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: isLost
                            ? Colors.red.shade50
                            : Colors.green.shade50,
                          borderRadius:
                            BorderRadius.circular(20)),
                        child: Row(children: [
                          Icon(
                            isLost
                              ? Icons.search_rounded
                              : Icons.check_circle_outline,
                            size: 12,
                            color: isLost
                              ? Colors.red : Colors.green),
                          const SizedBox(width: 4),
                          Text(
                            isLost ? 'LOST' : 'FOUND',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: isLost
                                ? Colors.red : Colors.green)),
                        ]),
                      ),
                      Text(item['date'] ?? '',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade500)),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Name
                  Text(item['name'] ?? '',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),

                  // Description
                  if (item['description'] != null &&
                      item['description'].toString().isNotEmpty)
                    Text(item['description'],
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600)),
                  const SizedBox(height: 8),

                  // Location
                  Row(children: [
                    const Icon(Icons.location_on_outlined,
                      size: 14,
                      color: Color(0xFF1D9E75)),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        item['location'] ?? 'No location',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700))),
                  ]),
                  const SizedBox(height: 12),

                  // ── Mark as Returned button ──────────
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _resolveItem(
                        item['id'], item['name']),
                      icon: const Icon(
                        Icons.check_circle_outline,
                        size: 16),
                      label: const Text('Mark as Returned',
                        style: TextStyle(fontSize: 13)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor:
                          const Color(0xFF1D9E75),
                        side: const BorderSide(
                          color: Color(0xFF1D9E75)),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                            BorderRadius.circular(8)),
                        padding: const EdgeInsets.symmetric(
                          vertical: 8)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(List<dynamic> items, String type) {
    if (items.isEmpty) return _buildEmpty(type);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        itemBuilder: (ctx, i) =>
          _buildCard(Map<String, dynamic>.from(items[i])),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _loading
        ? const Center(child: CircularProgressIndicator())
        : NestedScrollView(
            headerSliverBuilder: (ctx, _) => [
              SliverToBoxAdapter(
                child: TabBar(
                  controller: _tabs,
                  labelColor: const Color(0xFF1D9E75),
                  unselectedLabelColor: Colors.grey,
                  indicatorColor: const Color(0xFF1D9E75),
                  tabs: [
                    Tab(
                      child: Row(
                        mainAxisAlignment:
                          MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.search_rounded,
                            size: 16),
                          const SizedBox(width: 6),
                          Text('Lost (${_lost.length})'),
                        ],
                      ),
                    ),
                    Tab(
                      child: Row(
                        mainAxisAlignment:
                          MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.check_circle_outline,
                            size: 16),
                          const SizedBox(width: 6),
                          Text('Found (${_found.length})'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            body: TabBarView(
              controller: _tabs,
              children: [
                _buildList(_lost, 'lost'),
                _buildList(_found, 'found'),
              ],
            ),
          ),
    );
  }
}