import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/simple_user.dart';
import '../services/api_service.dart';
import 'chat_screen.dart';

class ConnectionsScreen extends StatefulWidget {
  const ConnectionsScreen({super.key});

  @override
  State<ConnectionsScreen> createState() => _ConnectionsScreenState();
}

class _ConnectionsScreenState extends State<ConnectionsScreen> {
  bool _isLoading = true;
  List<SimpleUser> _connections = [];
  int? _currentUserId;

  @override
  void initState() {
    super.initState();
    _loadConnections();
  }

  Future<void> _loadConnections() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _currentUserId = prefs.getInt('user_id');

      if (_currentUserId == null) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Please login again')));
        return;
      }

      final list = await ApiService.fetchConnections(_currentUserId!);

      if (!mounted) return;

      setState(() {
        _connections = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load connections')),
      );
    }
  }

  Widget _buildAvatar(SimpleUser user) {
    if (user.photoUrl != null && user.photoUrl!.isNotEmpty) {
      return CircleAvatar(backgroundImage: NetworkImage(user.photoUrl!));
    }
    final initials = user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U';
    return CircleAvatar(
      child: Text(
        initials,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Connections')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _connections.isEmpty
          ? const Center(child: Text('No connections yet'))
          : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: _connections.length,
              itemBuilder: (context, index) {
                final u = _connections[index];
                final subtitleParts = <String>[];
                if (u.classYear != null && u.classYear!.isNotEmpty) {
                  subtitleParts.add(u.classYear!);
                }
                if (u.college != null && u.college!.isNotEmpty) {
                  subtitleParts.add(u.college!);
                }

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  child: ListTile(
                    leading: _buildAvatar(u),
                    title: Text(u.name),
                    subtitle: subtitleParts.isEmpty
                        ? null
                        : Text(subtitleParts.join(' • ')),
                    trailing: const Icon(Icons.chat_bubble_outline),
                    onTap: () {
                      if (_currentUserId == null) return;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatScreen(
                            currentUserId: _currentUserId!,
                            otherUser: u,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}
