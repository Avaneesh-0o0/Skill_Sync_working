import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/student_booking.dart';

import '../models/skill_offer.dart';
import '../models/user_profile.dart';

import '../models/tutor_booking.dart';
import '../models/simple_user.dart';
import '../models/connect_request.dart';
import '../models/message.dart';

import 'package:image_picker/image_picker.dart';

class ApiService {
  // ------------ BASE URL GETTER (MUST BE INSIDE CLASS) ------------
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:3000'; // Web (Chrome)
    } else {
      return 'http://10.0.2.2:3000'; // Android Emulator
    }
  }

  // ------------ LOGIN ------------
  static Future<Map<String, dynamic>?> login(
    String email,
    String password,
  ) async {
    final url = Uri.parse('$baseUrl/auth/login');

    try {
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      debugPrint('LOGIN status: ${res.statusCode}');
      debugPrint('LOGIN body: ${res.body}');

      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      debugPrint('LOGIN exception: $e');
      rethrow;
    }
  }

  // ------------ SIGNUP ------------
  static Future<bool> signup(String name, String email, String password) async {
    final url = Uri.parse('$baseUrl/auth/signup');

    try {
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'name': name, 'email': email, 'password': password}),
      );

      debugPrint('SIGNUP status: ${res.statusCode}');
      debugPrint('SIGNUP body: ${res.body}');

      return res.statusCode == 200;
    } catch (e) {
      debugPrint('SIGNUP exception: $e');
      rethrow;
    }
  }

  // ------------ FETCH OFFERS ------------
  static Future<List<SkillOffer>> fetchOffers() async {
    final url = Uri.parse('$baseUrl/offers');
    final res = await http.get(url);

    if (res.statusCode != 200) {
      throw Exception('Failed to load offers');
    }

    final List<dynamic> data = jsonDecode(res.body);

    return data.map((json) {
      return SkillOffer(
        offerId: json['offer_id'],
        title: json['title'] ?? '',
        tutorName: json['tutor_name'] ?? '',
        skillName: json['skill_name'] ?? '',
        mode: json['mode'] ?? 'ONLINE',
        pricePerSession: (json['price_per_session'] as num?)?.toDouble() ?? 0.0,
        durationMinutes: json['session_duration_minutes'] ?? 60,
      );
    }).toList();
  }

  // ------------ CREATE OFFER ------------
  // returns new offerId on success, null on failure
  static Future<int?> createOffer(Map<String, dynamic> offer) async {
    final url = Uri.parse('$baseUrl/offers');

    try {
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(offer),
      );

      debugPrint('CREATE OFFER status: ${res.statusCode}');
      debugPrint('CREATE OFFER body: ${res.body}');

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return data['offer_id'] as int?;
      }

      return null;
    } catch (e) {
      debugPrint('CREATE OFFER exception: $e');
      return null;
    }
  }

  // ------------ CREATE BOOKING ------------
  static Future<Map<String, dynamic>> createBooking({
    required int offerId,
    required int studentId,
    String? notes,
  }) async {
    final url = Uri.parse('$baseUrl/bookings');

    try {
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'offer_id': offerId,
          'student_id': studentId,
          'notes': notes,
        }),
      );

      debugPrint('CREATE BOOKING status: ${res.statusCode}');
      debugPrint('CREATE BOOKING body: ${res.body}');

      return {'statusCode': res.statusCode, 'body': res.body};
    } catch (e) {
      debugPrint('CREATE BOOKING exception: $e');
      return {'statusCode': 0, 'body': ''};
    }
  }

  static Future<List<TutorBooking>> fetchTutorBookings(int tutorId) async {
    final url = Uri.parse('$baseUrl/bookings/for-tutor/$tutorId');
    final res = await http.get(url);

    if (res.statusCode != 200) {
      throw Exception('Failed to load tutor bookings');
    }

    final List<dynamic> data = jsonDecode(res.body);

    return data.map((json) {
      return TutorBooking(
        bookingId: json['booking_id'] as int,
        offerTitle: json['offer_title'] ?? '',
        studentName: json['student_name'] ?? '',
        status: json['status'] ?? 'PENDING',
        createdAt: DateTime.parse(json['created_at']),
      );
    }).toList();
  }

  static Future<bool> updateBookingStatus({
    required int bookingId,
    required String status,
  }) async {
    final url = Uri.parse('$baseUrl/bookings/$bookingId/status');

    try {
      final res = await http.patch(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'status': status}),
      );

      debugPrint('UPDATE BOOKING status: ${res.statusCode}');
      debugPrint('UPDATE BOOKING body: ${res.body}');

      return res.statusCode == 200;
    } catch (e) {
      debugPrint('UPDATE BOOKING exception: $e');
      return false;
    }
  }

  static Future<UserProfile?> fetchProfile(int userId) async {
    final url = Uri.parse('$baseUrl/profile/$userId');

    try {
      final res = await http.get(url);
      debugPrint('PROFILE status: ${res.statusCode}');
      debugPrint('PROFILE body: ${res.body}');

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return UserProfile.fromJson(data);
      }

      return null;
    } catch (e) {
      debugPrint('PROFILE exception: $e');
      return null;
    }
  }

  static Future<bool> updateProfile(int userId, UserProfile profile) async {
    final url = Uri.parse('$baseUrl/profile/$userId');

    try {
      final res = await http.patch(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(profile.toUpdateJson()),
      );

      debugPrint('UPDATE PROFILE status: ${res.statusCode}');
      debugPrint('UPDATE PROFILE body: ${res.body}');

      return res.statusCode == 200;
    } catch (e) {
      debugPrint('UPDATE PROFILE exception: $e');
      return false;
    }
  }

  static Future<String?> uploadProfilePhoto({
    required int userId,
    required XFile pickedFile,
  }) async {
    final url = Uri.parse('$baseUrl/upload/profile-photo/$userId');

    debugPrint('UPLOAD PHOTO → $url');

    final request = http.MultipartRequest('POST', url);

    try {
      // Read bytes (works on Web & Android)
      final bytes = await pickedFile.readAsBytes();

      request.files.add(
        http.MultipartFile.fromBytes('photo', bytes, filename: pickedFile.name),
      );

      final streamed = await request.send().timeout(
        const Duration(seconds: 25),
        onTimeout: () {
          throw Exception('Upload timed out');
        },
      );

      final res = await http.Response.fromStream(streamed);

      debugPrint('UPLOAD PHOTO status: ${res.statusCode}');
      debugPrint('UPLOAD PHOTO body: ${res.body}');

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return data['photo_url'] as String?;
      }

      return null;
    } catch (e) {
      debugPrint('UPLOAD PHOTO exception: $e');
      return null;
    }
  }

  // ------------ CONNECTIONS ------------
  static Future<bool> sendConnectRequest({
    required int fromUserId,
    required int toUserId,
  }) async {
    final url = Uri.parse('$baseUrl/connect/request');

    try {
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'from_user_id': fromUserId, 'to_user_id': toUserId}),
      );

      debugPrint('CONNECT REQUEST status: ${res.statusCode}');
      debugPrint('CONNECT REQUEST body: ${res.body}');

      return res.statusCode == 200;
    } catch (e) {
      debugPrint('CONNECT REQUEST exception: $e');
      return false;
    }
  }

  static Future<bool> respondToConnect({
    required int connectionId,
    required String action, // 'ACCEPTED' or 'REJECTED'
  }) async {
    final url = Uri.parse('$baseUrl/connect/respond');

    try {
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'connection_id': connectionId, 'action': action}),
      );

      debugPrint('CONNECT RESPOND status: ${res.statusCode}');
      debugPrint('CONNECT RESPOND body: ${res.body}');

      return res.statusCode == 200;
    } catch (e) {
      debugPrint('CONNECT RESPOND exception: $e');
      return false;
    }
  }

  static Future<List<ConnectRequest>> fetchPendingConnects(int userId) async {
    final url = Uri.parse('$baseUrl/connect/pending/$userId');
    final res = await http.get(url);

    if (res.statusCode != 200) {
      throw Exception('Failed to load pending connects');
    }

    final List<dynamic> data = jsonDecode(res.body);
    return data.map((json) => ConnectRequest.fromJson(json)).toList();
  }

  static Future<List<SimpleUser>> fetchAllUsers() async {
    final url = Uri.parse('$baseUrl/users');
    final res = await http.get(url);

    debugPrint('USERS status: ${res.statusCode}');
    debugPrint('USERS body: ${res.body}');

    if (res.statusCode != 200) {
      throw Exception('Failed to load users');
    }

    final List<dynamic> data = jsonDecode(res.body);
    return data.map((json) => SimpleUser.fromJson(json)).toList();
  }
    // ------------ MESSAGES / CHAT ------------

  static Future<bool> sendMessage({
    required int senderId,
    required int receiverId,
    required String content,
  }) async {
    final url = Uri.parse('$baseUrl/messages/send');

    try {
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'sender_id': senderId,
          'receiver_id': receiverId,
          'content': content,
        }),
      );

      debugPrint('SEND MESSAGE status: ${res.statusCode}');
      debugPrint('SEND MESSAGE body: ${res.body}');

      return res.statusCode == 200;
    } catch (e) {
      debugPrint('SEND MESSAGE exception: $e');
      return false;
    }
  }

  static Future<List<ChatMessage>> fetchMessages({
    required int userA,
    required int userB,
  }) async {
    final url = Uri.parse('$baseUrl/messages/history/$userA/$userB');
    final res = await http.get(url);

    debugPrint('FETCH MESSAGES status: ${res.statusCode}');
    debugPrint('FETCH MESSAGES body: ${res.body}');

    if (res.statusCode != 200) {
      throw Exception('Failed to load messages');
    }

    final List<dynamic> data = jsonDecode(res.body);
    return data.map((json) => ChatMessage.fromJson(json)).toList();
  }
  static Future<List<SimpleUser>> fetchConnections(int userId) async {
    final url = Uri.parse('$baseUrl/connect/list/$userId');
    final res = await http.get(url);

    if (res.statusCode != 200) {
      throw Exception('Failed to load connections');
    }

    final List<dynamic> data = jsonDecode(res.body);
    // here we know the backend returns: other_user_id, other_name, other_photo, class_year, college
    return data.map((json) {
      return SimpleUser(
        userId: json['other_user_id'] as int,
        name: json['other_name'] ?? '',
        email: '', // not sent here, fine
        classYear: json['class_year'],
        college: json['college'],
        photoUrl: json['other_photo'],
      );
    }).toList();
  }
  static Future<List<StudentBooking>> fetchMyBookings(int studentId) async {
    final url = Uri.parse('$baseUrl/bookings/mine/$studentId');
    final res = await http.get(url);

    debugPrint('MY BOOKINGS status: ${res.statusCode}');
    debugPrint('MY BOOKINGS body: ${res.body}');

    if (res.statusCode != 200) {
      throw Exception('Failed to load my bookings');
    }

    final List<dynamic> data = jsonDecode(res.body);
    return data.map((json) => StudentBooking.fromJson(json)).toList();
  }

}
