import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/item_list_skeleton.dart';

class NotificationDetailScreen extends StatefulWidget {
  final String itemId;
  final String message;

  const NotificationDetailScreen({
    super.key,
    required this.itemId,
    required this.message,
  });

  @override
  State<NotificationDetailScreen> createState() =>
      _NotificationDetailScreenState();
}

class _NotificationDetailScreenState
    extends State<NotificationDetailScreen> {
  List<dynamic> _matches = [];
  bool _loading = true;

  // ✅ Build full image URL from relative path
  String _buildImageUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    return '${ApiService.baseUrl}/$path';
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final response = await context
          .read<ApiService>()
          .getMatchesForItem(widget.itemId);
      setState(() {
        _matches = response;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  Widget _buildScoreBar(String label, double? score, Color color) {
    final s = score ?? 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
              style: const TextStyle(fontSize: 12, color: Colors.grey)),
            Text('${(s * 100).toInt()}%',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color)),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: s,
            minHeight: 6,
            backgroundColor: Colors.grey.shade200,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildItemImage(String? imageUrl) {
    final url = _buildImageUrl(imageUrl);
    if (url.isEmpty) {
      return Container(
        width: double.infinity,
        height: 180,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image_not_supported_outlined,
              size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 8),
            Text('No image uploaded',
              style: TextStyle(color: Colors.grey.shade500,
                fontSize: 12)),
          ],
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: CachedNetworkImage(
        imageUrl: url,
        width: double.infinity,
        height: 180,
        fit: BoxFit.cover,
        placeholder: (_, __) => Container(
          height: 180,
          color: Colors.grey.shade100,
          child: const Center(
            child: SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
        errorWidget: (ctx, error, stack) {
          return Container(
            height: 180,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.broken_image_outlined,
                    size: 48, color: Colors.grey.shade400),
                const SizedBox(height: 8),
                Text('Image unavailable',
                    style: TextStyle(color: Colors.grey.shade500,
                        fontSize: 12)),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Match Details',
          style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: _loading
        ? const NotificationListSkeleton()
        : _matches.isEmpty
          ? const Center(child: Text('No match details found'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _matches.length,
              itemBuilder: (ctx, i) {
                final m       = _matches[i];
                final item    = m['matched_item'];
                final contact = m['contact'];
                final total   = (m['total_score'] as num).toDouble();
                final text    = (m['text_score']  as num?)?.toDouble();
                final image   = (m['image_score'] as num?)?.toDouble();

                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        // ✅ Item image at top
                        _buildItemImage(item['image_url']),
                        const SizedBox(height: 16),

                        // Match score header
                        Row(children: [
                          CircleAvatar(
                            backgroundColor: total >= 0.7
                              ? Colors.green.shade50
                              : Colors.orange.shade50,
                            child: Icon(
                              total >= 0.7
                                ? Icons.check_circle
                                : Icons.info_outline,
                              color: total >= 0.7
                                ? Colors.green : Colors.orange,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Match Score: ${(total * 100).toInt()}%',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16)),
                                Text(
                                  total >= 0.7
                                    ? 'High confidence match'
                                    : 'Possible match',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: total >= 0.7
                                      ? Colors.green
                                      : Colors.orange)),
                              ],
                            ),
                          ),
                        ]),
                        const SizedBox(height: 16),

                        // Score breakdown
                        const Text('Score breakdown',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13)),
                        const SizedBox(height: 8),
                        _buildScoreBar('Text similarity',
                          text, Colors.blue),
                        _buildScoreBar('Image similarity',
                          image, AppColors.primary),

                        const Divider(height: 24),

                        // Matched item details
                        const Text('Matched item',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13)),
                        const SizedBox(height: 8),
                        _infoRow(Icons.label_outline,
                          item['name'] ?? ''),
                        _infoRow(Icons.description_outlined,
                          item['description'] ?? ''),
                        _infoRow(Icons.location_on_outlined,
                          item['location'] ?? ''),
                        _infoRow(Icons.calendar_today_outlined,
                          item['date'] ?? ''),

                        const Divider(height: 24),

                        // Contact info
                        const Text('Contact person',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13)),
                        const SizedBox(height: 8),
                        _infoRow(Icons.person_outline,
                          contact['name']  ?? ''),
                        _infoRow(Icons.email_outlined,
                          contact['email'] ?? ''),
                        _infoRow(Icons.phone_outlined,
                          contact['phone'] ?? 'Not provided'),

                        const SizedBox(height: 16),

                        // Contact button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(
                                  'Contact: ${contact['email']}')));
                            },
                            icon: const Icon(Icons.email_outlined),
                            label: const Text('Copy contact email'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(children: [
        Icon(icon, size: 16, color: Colors.grey),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
            style: const TextStyle(fontSize: 13)),
        ),
      ]),
    );
  }
}