import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../login_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  Map<String, dynamic>? _stats;
  List<dynamic> _items = [];
  List<dynamic> _matches = [];
  List<dynamic> _users = [];
  List<dynamic> _notifications = [];

  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = context.read<ApiService>();
      final results = await Future.wait([
        api.adminGetStats(),
        api.adminGetItems(),
        api.adminGetMatches(),
        api.adminGetUsers(),
        api.adminGetNotifications(),
      ]);
      if (!mounted) return;
      setState(() {
        _stats = results[0] as Map<String, dynamic>;
        _items = results[1] as List<dynamic>;
        _matches = results[2] as List<dynamic>;
        _users = results[3] as List<dynamic>;
        _notifications = results[4] as List<dynamic>;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load ($e)';
          _loading = false;
        });
      }
    }
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Admin log out'),
        content: const Text('Leave the admin dashboard?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await context.read<ApiService>().adminLogout();
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
      }
    }
  }

  String _img(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    return '${ApiService.baseUrl}/$path';
  }

  static String _initial(String? name) {
    if (name == null || name.trim().isEmpty) return '?';
    return name.trim()[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F5),
      appBar: AppBar(
        title: Row(
          children: [
            const Expanded(
              child: Text(
                'Admin',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.deepPurple.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.deepPurple.shade100),
              ),
              child: Text(
                'ADMIN',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                  color: Colors.deepPurple.shade700,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loading ? null : _load,
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            onPressed: _logout,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _statsHeader(),
                    Material(
                      color: Colors.white,
                      child: TabBar(
                        controller: _tab,
                        isScrollable: true,
                        labelColor: AppColors.primary,
                        unselectedLabelColor: Colors.grey,
                        indicatorColor: AppColors.primary,
                        tabs: const [
                          Tab(text: 'Items'),
                          Tab(text: 'Matches'),
                          Tab(text: 'Users'),
                          Tab(text: 'Notifications'),
                        ],
                      ),
                    ),
                    Expanded(
                      child: TabBarView(
                        controller: _tab,
                        children: [
                          _itemsList(),
                          _matchesList(),
                          _usersList(),
                          _notificationsList(),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _statCard(String label, int value, IconData icon, Color c) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: c, size: 22),
            const SizedBox(height: 10),
            Text(
              '$value',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statsHeader() {
    final s = _stats ?? {};
    final ti = (s['total_items'] as num?)?.toInt() ?? 0;
    final tm = (s['total_matches'] as num?)?.toInt() ?? 0;
    final tr = (s['total_resolved'] as num?)?.toInt() ?? 0;
    final tu = (s['total_users'] as num?)?.toInt() ?? 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'Dashboard',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Row(
            children: [
              _statCard('Items', ti, Icons.inventory_2_outlined, AppColors.primary),
              _statCard('Matches', tm, Icons.link_rounded, Colors.blue),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _statCard('Resolved', tr, Icons.task_alt_rounded, Colors.orange),
              _statCard('Users', tu, Icons.people_outline, Colors.purple),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(String title, VoidCallback onYes) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true) onYes();
  }

  Widget _itemsList() {
    return _items.isEmpty
        ? const Center(child: Text('No items'))
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              itemCount: _items.length,
              itemBuilder: (ctx, i) {
                final it = _items[i] as Map<String, dynamic>;
                final id = it['id'] as String;
                final status = it['status'] as String? ?? 'active';
                final thumb = _img(it['image_url'] as String?);
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: thumb.isEmpty
                            ? Container(
                                color: Colors.grey.shade200,
                                child: const Icon(Icons.image_not_supported_outlined),
                              )
                            : CachedNetworkImage(
                                imageUrl: thumb,
                                fit: BoxFit.cover,
                                errorWidget: (_, __, ___) => Container(
                                  color: Colors.grey.shade200,
                                  child: const Icon(Icons.broken_image_outlined),
                                ),
                              ),
                      ),
                    ),
                    title: Text(
                      it['name']?.toString() ?? '',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${it['type']} · $status · ${it['user_email']}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => _confirmDelete('Delete item?', () async {
                        try {
                          await context.read<ApiService>().adminDeleteItem(id);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Item deleted')),
                            );
                            _load();
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error: $e')),
                            );
                          }
                        }
                      }),
                    ),
                  ),
                );
              },
            ),
          );
  }

  Widget _matchesList() {
    return _matches.isEmpty
        ? const Center(child: Text('No matches'))
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              itemCount: _matches.length,
              itemBuilder: (ctx, i) {
                final m = _matches[i] as Map<String, dynamic>;
                final id = m['id'] as String;
                final i1 = m['item1'] as Map<String, dynamic>;
                final i2 = m['item2'] as Map<String, dynamic>;
                final score = (m['score'] as num?)?.toDouble() ?? 0;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Chip(
                              label: Text('${(score * 100).round()}%'),
                              backgroundColor: AppColors.surfaceTint,
                            ),
                            const Spacer(),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () => _confirmDelete('Delete match?', () async {
                                try {
                                  await context.read<ApiService>().adminDeleteMatch(id);
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Match deleted')),
                                    );
                                    _load();
                                  }
                                } catch (e) {
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Error: $e')),
                                    );
                                  }
                                }
                              }),
                            ),
                          ],
                        ),
                        Text(
                          'A: ${i1['name']} (${i1['type']})',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          'B: ${i2['name']} (${i2['type']})',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
  }

  Widget _usersList() {
    return _users.isEmpty
        ? const Center(child: Text('No users'))
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              itemCount: _users.length,
              itemBuilder: (ctx, i) {
                final u = _users[i] as Map<String, dynamic>;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.surfaceTint,
                      child: Text(
                        _initial(u['name']?.toString()),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    title: Text(
                      u['name']?.toString() ?? '',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${u['email']}\n${u['phone'] ?? ''}',
                    ),
                    isThreeLine: true,
                  ),
                );
              },
            ),
          );
  }

  Widget _notificationsList() {
    return _notifications.isEmpty
        ? const Center(child: Text('No notifications'))
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              itemCount: _notifications.length,
              itemBuilder: (ctx, i) {
                final n = _notifications[i] as Map<String, dynamic>;
                final id = n['id'] as String;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(n['message']?.toString() ?? ''),
                    subtitle: Text(
                      'user: ${n['user_id']}\n${n['created_at']}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    isThreeLine: true,
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => _confirmDelete('Delete notification?', () async {
                        try {
                          await context.read<ApiService>().adminDeleteNotification(id);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Notification deleted')),
                            );
                            _load();
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error: $e')),
                            );
                          }
                        }
                      }),
                    ),
                  ),
                );
              },
            ),
          );
  }
}
