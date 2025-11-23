import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/skill_offer.dart';
import '../services/api_service.dart';

class OfferDetailsScreen extends StatefulWidget {
  final SkillOffer offer;

  const OfferDetailsScreen({super.key, required this.offer});

  @override
  State<OfferDetailsScreen> createState() => _OfferDetailsScreenState();
}

class _OfferDetailsScreenState extends State<OfferDetailsScreen> {
  final TextEditingController _notesCtrl = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _requestSession() async {
    if (widget.offer.offerId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Offer ID missing')));
      return;
    }

    setState(() => _isLoading = true);

    final prefs = await SharedPreferences.getInstance();
    final studentId = prefs.getInt('user_id');

    if (studentId == null) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please login again')));
      return;
    }

    final result = await ApiService.createBooking(
      offerId: widget.offer.offerId!,
      studentId: studentId,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );

    if (!mounted) return;

    setState(() => _isLoading = false);

    final statusCode = result['statusCode'] as int;
    final body = result['body'] as String;

    if (statusCode == 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Network / server error')));
      return;
    }

    if (statusCode == 400 && body.contains("can't book your own offer")) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("You can't enroll in your own session.")),
      );
      return;
    }

    if (statusCode != 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to request session')),
      );
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Session request sent')));

    Navigator.pop(context);

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Session request sent')));

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final offer = widget.offer;

    return Scaffold(
      appBar: AppBar(title: const Text('Offer Details')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                offer.title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${offer.skillName} • ${offer.durationMinutes} mins',
                style: const TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 8),
              Text(
                'Tutor: ${offer.tutorName}',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              Text(
                offer.pricePerSession == 0
                    ? 'Free session'
                    : 'Price per session: ₹${offer.pricePerSession.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Text('Mode: ${offer.mode}', style: const TextStyle(fontSize: 14)),
              const SizedBox(height: 24),
              TextField(
                controller: _notesCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notes for tutor (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _requestSession,
                  child: _isLoading
                      ? const CircularProgressIndicator()
                      : const Text('Request Session'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
