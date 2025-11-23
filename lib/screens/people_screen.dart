import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/simple_user.dart';
import '../services/api_service.dart';

class PeopleScreen extends StatefulWidget {
  const PeopleScreen({super.key});

  @override
  State<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends State<PeopleScreen> {
  bool _isLoading = true;
  List<SimpleUser> _users = [];
  int? _currentUserId;

  @override
  void initState() {
    super.initState();
    _loadPeople();
  }

  Future<void> _loadPeople() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _currentUserId = prefs.getInt('user_id');

      final all = await ApiService.fetchAllUsers();

      setState(() {
        _users = all
            .where((u) => u.userId != _currentUserId)
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load people')),
      );
    }
  }

  Future<void> _sendConnect(SimpleUser user) async {
    if (_currentUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login again')),
      );
      return;
    }

    final ok = await ApiService.sendConnectRequest(
      fromUserId: _currentUserId!,
      toUserId: user.userId,
    );

    if (!mounted) return;

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to send request')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Request sent to ${user.name}')),
    );
  }

  Widget _buildAvatar(SimpleUser user) {
    if (user.photoUrl != null && user.photoUrl!.isNotEmpty) {
      return CircleAvatar(
        backgroundImage: NetworkImage(user.photoUrl!),
      );
    }
    final initials = user.name.isNotEmpty
        ? user.name[0].toUpperCase()
        : 'U';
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
      appBar: AppBar(
        title: const Text('People'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _users.isEmpty
              ? const Center(child: Text('No users found'))
              : ListView.builder(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: _users.length,
                  itemBuilder: (context, index) {
                    final user = _users[index];
                    final subtitleParts = <String>[];
                    if (user.classYear != null && user.classYear!.isNotEmpty) {
                      subtitleParts.add(user.classYear!);
                    }
                    if (user.college != null && user.college!.isNotEmpty) {
                      subtitleParts.add(user.college!);
                    }

                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      child: ListTile(
                        leading: _buildAvatar(user),
                        title: Text(user.name),
                        subtitle: subtitleParts.isEmpty
                            ? null
                            : Text(subtitleParts.join(' • ')),
                        trailing: TextButton(
                          onPressed: () => _sendConnect(user),
                          child: const Text('Connect'),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
