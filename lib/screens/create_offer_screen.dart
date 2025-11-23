import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/skill_offer.dart';
import '../services/api_service.dart';

class CreateOfferScreen extends StatefulWidget {
  const CreateOfferScreen({super.key});

  @override
  State<CreateOfferScreen> createState() => _CreateOfferScreenState();
}

class _CreateOfferScreenState extends State<CreateOfferScreen> {
  final _formKey = GlobalKey<FormState>();

  final _titleCtrl = TextEditingController();
  final _skillNameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _durationCtrl = TextEditingController();

  String _mode = 'ONLINE';
  bool _isLoading = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _skillNameCtrl.dispose();
    _priceCtrl.dispose();
    _durationCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveOffer() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final prefs = await SharedPreferences.getInstance();
    final tutorId = prefs.getInt('user_id');
    final tutorName = prefs.getString('user_name') ?? 'You';

    if (tutorId == null) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User not logged in')),
      );
      return;
    }

    final price = _priceCtrl.text.trim().isEmpty
        ? 0.0
        : double.tryParse(_priceCtrl.text.trim()) ?? 0.0;

    final duration = int.tryParse(_durationCtrl.text.trim()) ?? 60;

    // Call API and get new offerId
    final offerId = await ApiService.createOffer({
      'tutor_id': tutorId,
      'skill_id': null, // optional for now
      'title': _titleCtrl.text.trim(),
      'description': '',
      'price_per_session': price,
      'session_duration_minutes': duration,
      'mode': _mode,
    });

    if (!mounted) return;

    setState(() => _isLoading = false);

    if (offerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to create offer')),
      );
      return;
    }

    // Build local SkillOffer so HomeScreen can show it instantly
    final offer = SkillOffer(
      offerId: offerId,
      title: _titleCtrl.text.trim(),
      tutorName: tutorName,
      skillName: _skillNameCtrl.text.trim(),
      mode: _mode,
      pricePerSession: price,
      durationMinutes: duration,
    );

    Navigator.pop(context, offer);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Offer a Skill'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Offer Title',
                    hintText: 'e.g. Beginner Python Mentoring',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter a title';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _skillNameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Skill Name',
                    hintText: 'e.g. Python, Guitar, DSA',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter a skill name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Price per session (₹)',
                          hintText: '0 for free',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _durationCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Duration (mins)',
                          hintText: 'e.g. 60',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Enter duration';
                          }
                          if (int.tryParse(value.trim()) == null) {
                            return 'Enter a valid number';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _mode,
                  items: const [
                    DropdownMenuItem<String>(
                      value: 'ONLINE',
                      child: Text('Online'),
                    ),
                    DropdownMenuItem<String>(
                      value: 'OFFLINE',
                      child: Text('Offline'),
                    ),
                    DropdownMenuItem<String>(
                      value: 'BOTH',
                      child: Text('Both'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _mode = value);
                  },
                  decoration: const InputDecoration(
                    labelText: 'Mode',
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _saveOffer,
                    child: _isLoading
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save Offer'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
