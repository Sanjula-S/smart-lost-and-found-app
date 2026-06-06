import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';
import '../theme/app_theme.dart';

class ItemDetailScreen extends StatefulWidget {
  final Map<String, dynamic> item;
  final VoidCallback? onResolve;

  const ItemDetailScreen({
    super.key,
    required this.item,
    this.onResolve,
  });

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _loadUserId();
  }

  Future<void> _loadUserId() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _currentUserId = prefs.getString('user_id');
      });
    }
  }

  String _buildImageUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    return '${ApiService.baseUrl}/$path';
  }

  bool get _isOwner {
    final itemUserId = widget.item['user_id']?.toString();
    return _currentUserId != null &&
        itemUserId != null &&
        _currentUserId == itemUserId;
  }

  bool get _isResolved => widget.item['status']?.toString() == 'resolved';

  @override
  Widget build(BuildContext context) {
    final isLost = widget.item['type'] == 'lost';
    final imageUrl = _buildImageUrl(widget.item['image_url'] as String?);

    // Show resolve button only when: onResolve is provided, user is owner, and item is not already resolved
    final showResolveButton = widget.onResolve != null && _isOwner && !_isResolved;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F5),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: AppColors.primary,
            flexibleSpace: FlexibleSpaceBar(
              background: imageUrl.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(color: AppColors.primary),
                      errorWidget: (_, __, ___) => _placeholder(isLost),
                    )
                  : _placeholder(isLost),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isLost ? Colors.red.shade50 : AppColors.surfaceTint,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isLost ? Icons.search_rounded : Icons.check_circle_outline,
                              size: 14,
                              color: isLost ? Colors.red : AppColors.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              isLost ? 'LOST ITEM' : 'FOUND ITEM',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                                letterSpacing: 0.8,
                                color: isLost ? Colors.red : AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_isResolved) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                size: 14,
                                color: Colors.grey.shade600,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'RESOLVED',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                  letterSpacing: 0.8,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.item['name'] ?? '',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _infoCard([
                    _infoRow(
                      Icons.description_outlined,
                      'Description',
                      widget.item['description']?.toString() ?? 'No description',
                    ),
                    _infoRow(
                      Icons.location_on_outlined,
                      'Location',
                      widget.item['location']?.toString() ?? 'Unknown',
                    ),
                    _infoRow(
                      Icons.calendar_today_outlined,
                      'Date',
                      widget.item['date']?.toString() ?? '',
                    ),
                  ]),
                  const SizedBox(height: 16),
                  _infoCard([
                    _infoRow(
                      Icons.person_outline,
                      'Posted by',
                      widget.item['user_name']?.toString() ?? 'Unknown',
                    ),
                    _infoRow(
                      Icons.email_outlined,
                      'Email',
                      widget.item['user_email']?.toString() ?? '',
                    ),
                    _infoRow(
                      Icons.phone_outlined,
                      'Phone',
                      widget.item['user_phone']?.toString() ?? 'Not provided',
                    ),
                  ]),
                  if (showResolveButton) ...[
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          widget.onResolve!();
                          Navigator.pop(context);
                        },
                        icon: const Icon(Icons.check_circle_outline_rounded),
                        label: const Text(
                          'Mark as Returned',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder(bool isLost) {
    return Container(
      color: isLost ? Colors.red.shade50 : AppColors.surfaceTint,
      child: Icon(
        isLost ? Icons.search_rounded : Icons.check_circle_outline,
        size: 80,
        color: isLost ? Colors.red.shade200 : AppColors.primary.withValues(alpha: 0.35),
      ),
    );
  }

  Widget _infoCard(List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(fontSize: 15, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
