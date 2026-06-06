import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/item_list_skeleton.dart';
import 'notification_detail_screen.dart';

double? _parseMatchScore(String? message) {
  if (message == null) return null;
  final m = RegExp(r'score:\s*([\d.]+)', caseSensitive: false).firstMatch(message);
  if (m == null) return null;
  return double.tryParse(m.group(1)!);
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<dynamic> _notifications = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final notifs = await context.read<ApiService>().getNotifications();
      setState(() {
        _notifications = notifs;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  String _thumbUrl(dynamic raw) {
    if (raw == null) return '';
    final path = raw.toString();
    if (path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    return '${ApiService.baseUrl}/$path';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const NotificationListSkeleton();
    }

    if (_notifications.isEmpty) {
      return const EmptyStateView(
        icon: Icons.notifications_active_outlined,
        title: 'You are all caught up',
        subtitle: 'When we find a possible match for your items, you will see it here.',
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: _notifications.length,
        itemBuilder: (ctx, i) {
          final n = _notifications[i] as Map<String, dynamic>;
          final hasItem = n['item_id'] != null;
          final score = _parseMatchScore(n['message']?.toString());
          final thumb = _thumbUrl(n['item_image_url']);

          Widget? badge;
          if (score != null) {
            Color bg;
            Color fg;
            if (score > 0.7) {
              bg = AppColors.badgeHigh.withValues(alpha: 0.15);
              fg = AppColors.badgeHigh;
            } else if (score >= 0.5) {
              bg = AppColors.badgeMid.withValues(alpha: 0.18);
              fg = AppColors.badgeMid;
            } else {
              bg = Colors.grey.shade200;
              fg = Colors.grey.shade700;
            }
            badge = Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${(score * 100).round()}%',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
            );
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: hasItem
                    ? () {
                        Navigator.push(
                          context,
                          PageRouteBuilder<void>(
                            pageBuilder: (_, __, ___) => NotificationDetailScreen(
                              itemId: n['item_id'].toString(),
                              message: n['message']?.toString() ?? '',
                            ),
                            transitionsBuilder: (_, anim, __, child) {
                              final curved = CurvedAnimation(
                                parent: anim,
                                curve: Curves.easeOutCubic,
                              );
                              return FadeTransition(
                                opacity: curved,
                                child: SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(0.04, 0),
                                    end: Offset.zero,
                                  ).animate(curved),
                                  child: child,
                                ),
                              );
                            },
                          ),
                        );
                      }
                    : null,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: 52,
                          height: 52,
                          child: thumb.isEmpty
                              ? Container(
                                  color: AppColors.surfaceTint,
                                  child: const Icon(
                                    Icons.notifications_active_outlined,
                                    color: AppColors.primary,
                                  ),
                                )
                              : CachedNetworkImage(
                                  imageUrl: thumb,
                                  fit: BoxFit.cover,
                                  errorWidget: (_, __, ___) => Container(
                                    color: AppColors.surfaceTint,
                                    child: const Icon(
                                      Icons.image_not_supported_outlined,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    n['message']?.toString() ?? '',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                                if (badge != null) ...[
                                  const SizedBox(width: 8),
                                  badge,
                                ],
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              n['created_at']?.toString().split('T').first ?? '',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (hasItem)
                        Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
