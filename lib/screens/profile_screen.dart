import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';
import '../services/api_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _classYearCtrl = TextEditingController();
  final _collegeCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isUploadingPhoto = false;

  UserProfile? _profile;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _classYearCtrl.dispose();
    _collegeCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt('user_id');

    if (userId == null) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please login again')));
      return;
    }

    final profile = await ApiService.fetchProfile(userId);

    if (!mounted) return;

    if (profile == null) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Failed to load profile')));
      return;
    }

    _profile = profile;
    _nameCtrl.text = profile.name;
    _classYearCtrl.text = profile.classYear ?? '';
    _collegeCtrl.text = profile.college ?? '';
    _bioCtrl.text = profile.bio ?? '';

    setState(() => _isLoading = false);
  }

  Future<void> _pickAndUploadPhoto() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt('user_id');

    if (userId == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please login again')));
      return;
    }

    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery, // Web: opens file picker dialog
      imageQuality: 75,
    );

    if (picked == null) return;

    setState(() {
      _isUploadingPhoto = true;
    });

    try {
      final url = await ApiService.uploadProfilePhoto(
        userId: userId,
        pickedFile: picked,
      );

      if (!mounted) return;

      if (url == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Failed to upload photo')));
        return;
      }

      _profile?.photoUrl = url;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profile photo updated')));
    } finally {
      if (!mounted) return;
      setState(() {
        _isUploadingPhoto = false;
      });
    }
  }

  Future<void> _saveProfile() async {
    if (_profile == null) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    _profile!
      ..name = _nameCtrl.text.trim()
      ..classYear = _classYearCtrl.text.trim().isEmpty
          ? null
          : _classYearCtrl.text.trim()
      ..college = _collegeCtrl.text.trim().isEmpty
          ? null
          : _collegeCtrl.text.trim()
      ..bio = _bioCtrl.text.trim().isEmpty ? null : _bioCtrl.text.trim();

    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt('user_id');

    if (userId == null) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please login again')));
      return;
    }

    final ok = await ApiService.updateProfile(userId, _profile!);

    if (!mounted) return;

    setState(() => _isSaving = false);

    if (!ok) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Failed to update profile')));
      return;
    }

    await prefs.setString('user_name', _profile!.name);

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Profile updated')));
  }

  Widget _buildAvatar() {
    final photoUrl = _profile?.photoUrl;
    final initials = (_nameCtrl.text.isNotEmpty ? _nameCtrl.text[0] : 'U')
        .toUpperCase();

    Widget avatarChild;

    if (photoUrl != null && photoUrl.isNotEmpty) {
      avatarChild = CircleAvatar(
        radius: 40,
        backgroundImage: NetworkImage(photoUrl),
        onBackgroundImageError: (_, __) {},
      );
    } else {
      avatarChild = CircleAvatar(
        radius: 40,
        child: Text(
          initials,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
      );
    }

    return Column(
      children: [
        GestureDetector(
          onTap: _isUploadingPhoto ? null : _pickAndUploadPhoto,
          child: Stack(
            children: [
              avatarChild,
              if (_isUploadingPhoto)
                const Positioned.fill(
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Tap to change photo',
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _buildAvatar(),
                      const SizedBox(height: 8),
                      Text(
                        _profile?.email ?? '',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Enter your name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _classYearCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Class / Year',
                          hintText: 'e.g. 2nd Year CSE',
                          prefixIcon: Icon(Icons.school_outlined),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _collegeCtrl,
                        decoration: const InputDecoration(
                          labelText: 'College / Institute',
                          prefixIcon: Icon(Icons.apartment_outlined),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _bioCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Bio',
                          alignLabelWithHint: true,
                          prefixIcon: Icon(Icons.info_outline),
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _saveProfile,
                          child: _isSaving
                              ? const SizedBox(
                                  height: 22,
                                  width: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Save Profile'),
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
