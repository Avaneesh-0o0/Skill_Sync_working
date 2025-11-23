import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart';

import '../models/skill_offer.dart';
import '../services/api_service.dart';
import 'create_offer_screen.dart';
import 'offer_details_screen.dart';
import 'tutor_requests_screen.dart';
import 'people_screen.dart';
import 'connections_screen.dart';
import 'my_bookings_screen.dart';
import '../theme/app_theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<SkillOffer> _allOffers = [];
  String _searchQuery = '';
  bool _isLoading = true;
  String _userName = '';

  @override
  void initState() {
    super.initState();
    _loadUserAndOffers();
  }

  Future<void> _loadUserAndOffers() async {
    final prefs = await SharedPreferences.getInstance();
    // change key to whatever you actually store – I kept your original
    _userName = prefs.getString('user_name') ?? '';

    try {
      final offers = await ApiService.fetchOffers();

      if (!mounted) return;
      setState(() {
        _allOffers = offers;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load offers')),
      );
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredOffers = _allOffers.where((offer) {
      if (_searchQuery.isEmpty) return true;
      final query = _searchQuery.toLowerCase();
      return offer.title.toLowerCase().contains(query) ||
          offer.skillName.toLowerCase().contains(query) ||
          offer.tutorName.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _userName.isEmpty ? 'SkillSync' : 'SkillSync • $_userName',
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TutorRequestsScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.group_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PeopleScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ConnectionsScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.calendar_month_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MyBookingsScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () {
              Navigator.pushNamed(context, '/profile');
            },
          ),
          IconButton(
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();
              if (!mounted) return;
              Navigator.pushReplacementNamed(context, '/login');
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),

      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF020617), Color(0xFF020617)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Neon header
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [
                            AppColors.neonCyan.withValues(alpha: 0.9),
                            AppColors.neonPink.withValues(alpha: 0.9),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.neonCyan.withValues(alpha: 0.5),
                            blurRadius: 18,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.bolt,
                        size: 20,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _userName.isEmpty
                                ? 'Hey there 👋'
                                : 'Hey $_userName 👋',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Find a skill to learn or a student to teach.',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: Colors.grey),
                          ),if (kIsWeb) // show only on web
  Padding(
    padding: const EdgeInsets.only(top: 4, bottom: 10),
    child: Align(
      alignment: Alignment.centerRight,
      child: TextButton.icon(
        onPressed: () async {
          const apkUrl =
              'http://localhost:3000/downloads/skillsync-v1.apk'; 
          // ⬆ change to your real backend URL after deploy

          final uri = Uri.parse(apkUrl);
          if (!await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          )) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Could not open download link')),
            );
          }
        },
        icon: const Icon(Icons.download),
        label: const Text('Download Android APK'),
      ),
    ),
  ),

                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // search
                TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: 'Search skills, tutors...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              setState(() {
                                _searchQuery = '';
                                _searchCtrl.clear();
                              });
                            },
                          )
                        : null,
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                ),
                const SizedBox(height: 16),

                // header row
                Row(
                  children: [
                    Text(
                      'Available Skills',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppColors.neonCyan.withValues(alpha: 0.6),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        '${filteredOffers.length} found',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // offers list
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : filteredOffers.isEmpty
                          ? const Center(
                              child: Text(
                                'No skill offers found',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey,
                                ),
                              ),
                            )
                          : ListView.builder(
                              padding:
                                  const EdgeInsets.only(top: 4, bottom: 8),
                              itemCount: filteredOffers.length,
                              itemBuilder: (context, index) {
                                final offer = filteredOffers[index];
                                return _buildOfferCard(offer);
                              },
                            ),
                ),
              ],
            ),
          ),
        ),
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final newOffer = await Navigator.push<SkillOffer>(
            context,
            MaterialPageRoute(builder: (_) => const CreateOfferScreen()),
          );

          if (!mounted) return;

          if (newOffer != null) {
            setState(() {
              _allOffers.insert(0, newOffer);
            });

            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Skill offer added')),
            );
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Offer Skill'),
      ),
    );
  }

  // ---------------- NEON OFFER CARD ----------------

  Widget _buildOfferCard(SkillOffer offer) {
    final title = offer.title;
    final skillName = offer.skillName;
    final tutorName = offer.tutorName;
    final mode = offer.mode; // 'ONLINE', 'OFFLINE', 'HYBRID'
    final price = offer.pricePerSession;
    final duration = offer.durationMinutes;

    Color modeColor;
    switch (mode.toUpperCase()) {
      case 'ONLINE':
        modeColor = AppColors.neonCyan.withValues(alpha: 0.15);
        break;
      case 'OFFLINE':
        modeColor = AppColors.neonPink.withValues(alpha: 0.15);
        break;
      default:
        modeColor = AppColors.neonPurple.withValues(alpha: 0.15);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => _openOfferDetails(offer),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.neonCyan.withValues(alpha: 0.9),
                AppColors.neonPink.withValues(alpha: 0.9),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: AppColors.neonCyan.withValues(alpha: 0.45),
                blurRadius: 18,
                spreadRadius: 1,
                offset: const Offset(-4, 4),
              ),
              BoxShadow(
                color: AppColors.neonPink.withValues(alpha: 0.45),
                blurRadius: 18,
                spreadRadius: 1,
                offset: const Offset(4, -2),
              ),
            ],
          ),
          child: Container(
            margin: const EdgeInsets.all(1.5), // neon border thickness
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // title + price row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // left: title, skill, mode chip
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            skillName,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: modeColor,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white10,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  mode.toUpperCase() == 'ONLINE'
                                      ? Icons.wifi_tethering
                                      : Icons.meeting_room,
                                  size: 14,
                                  color: Colors.white70,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  mode,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.white70,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // right: price + duration
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.neonPurple
                                .withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '₹${price.toStringAsFixed(0)} / session',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '$duration min',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // tutor row
                Row(
                  children: [
                    _buildTutorAvatar(offer),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tutorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.white70,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: Colors.white30,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTutorAvatar(SkillOffer offer) {
    final name = offer.tutorName;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'U';

    return CircleAvatar(
      radius: 16,
      backgroundColor: Colors.white10,
      child: Text(
        initial,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  void _openOfferDetails(SkillOffer offer) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OfferDetailsScreen(offer: offer),
      ),
    );
  }
}
