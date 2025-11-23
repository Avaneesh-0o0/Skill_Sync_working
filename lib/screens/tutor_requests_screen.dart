import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/tutor_booking.dart';
import '../models/connect_request.dart';
import '../services/api_service.dart';

class TutorRequestsScreen extends StatefulWidget {
  const TutorRequestsScreen({super.key});

  @override
  State<TutorRequestsScreen> createState() => _TutorRequestsScreenState();
}

class _TutorRequestsScreenState extends State<TutorRequestsScreen> {
  bool _isLoading = true;
  List<TutorBooking> _sessionRequests = [];
  List<ConnectRequest> _connectRequests = [];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('user_id');

      if (userId == null) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please login again')),
        );
        return;
      }

      final bookingsFuture = ApiService.fetchTutorBookings(userId);
      final connectsFuture = ApiService.fetchPendingConnects(userId);

      final bookings = await bookingsFuture;
      final connects = await connectsFuture;

      if (!mounted) return;

      setState(() {
        _sessionRequests = bookings;
        _connectRequests = connects;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load notifications')),
      );
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'ACCEPTED':
        return Colors.green;
      case 'REJECTED':
        return Colors.red;
      case 'PENDING':
      default:
        return Colors.orange;
    }
  }

  Future<void> _handleConnectAction(
      ConnectRequest req, String action) async {
    final ok = await ApiService.respondToConnect(
      connectionId: req.connectionId,
      action: action,
    );

    if (!mounted) return;

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to $action request')),
      );
      return;
    }

    setState(() {
      _connectRequests.removeWhere(
          (c) => c.connectionId == req.connectionId);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Request ${action.toLowerCase()}')),
    );
  }

  Widget _buildSessionCard(TutorBooking r) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        title: Text(r.offerTitle),
        subtitle: Text('Student: ${r.studentName}'),
        trailing: Text(
          r.status,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: _statusColor(r.status),
          ),
        ),
      ),
    );
  }

  Widget _buildConnectCard(ConnectRequest r) {
    Widget avatar;
    if (r.fromPhoto != null && r.fromPhoto!.isNotEmpty) {
      avatar = CircleAvatar(
        backgroundImage: NetworkImage(r.fromPhoto!),
      );
    } else {
      final initials = r.fromName.isNotEmpty
          ? r.fromName[0].toUpperCase()
          : 'U';
      avatar = CircleAvatar(
        child: Text(
          initials,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      );
    }

    final subtitleParts = <String>[];
    if (r.classYear != null && r.classYear!.isNotEmpty) {
      subtitleParts.add(r.classYear!);
    }
    if (r.college != null && r.college!.isNotEmpty) {
      subtitleParts.add(r.college!);
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            avatar,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.fromName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  if (subtitleParts.isNotEmpty)
                    Text(
                      subtitleParts.join(' • '),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: () => _handleConnectAction(r, 'ACCEPTED'),
                  child: const Text('Accept'),
                ),
                TextButton(
                  onPressed: () => _handleConnectAction(r, 'REJECTED'),
                  child: const Text(
                    'Reject',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasSessions = _sessionRequests.isNotEmpty;
    final hasConnects = _connectRequests.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : (!hasSessions && !hasConnects)
              ? const Center(
                  child: Text('No notifications yet'),
                )
              : ListView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  children: [
                    if (hasSessions) ...[
                      const Text(
                        'Session Requests',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ..._sessionRequests.map(_buildSessionCard),
                      const SizedBox(height: 16),
                    ],
                    if (hasConnects) ...[
                      const Text(
                        'Connection Requests',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ..._connectRequests.map(_buildConnectCard),
                    ],
                  ],
                ),
    );
  }
}
