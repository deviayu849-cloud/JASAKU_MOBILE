import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../models/booking.dart';
import '../models/ai_chat_turn.dart';
import '../models/invoice.dart';
import '../models/payment.dart';
import '../models/service_item.dart';
import '../models/technician.dart';
import '../models/user.dart';
import '../models/app_notification.dart';
import 'package:flutter/foundation.dart';
import 'notification_service.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

class AuthResult {
  final User user;
  final String token;

  AuthResult({required this.user, required this.token});
}

class RegisterResult {
  final String email;
  final bool otpRequired;
  final String message;
  final String? otpCode;

  RegisterResult({
    required this.email,
    required this.otpRequired,
    required this.message,
    this.otpCode,
  });

  String? get debugOtp => otpCode;
}

class OtpRequiredException implements Exception {
  final String email;
  final String message;
  final String? otpCode;

  OtpRequiredException(this.email, this.message, [this.otpCode]);

  String? get debugOtp => otpCode;

  @override
  String toString() => message;
}

class ApiService {
  static Future<Map<String, dynamic>> _aiRequest(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final headers = await _headers(auth: true);
      final request = body == null
          ? http.get(_uri(path), headers: headers)
          : http.post(_uri(path), headers: headers, body: jsonEncode(body));
      final response = await request.timeout(const Duration(seconds: 35));
      final data = _decode(response);
      _throwIfNeeded(response, data);
      return data;
    } on TimeoutException {
      throw ApiException('Balasan terlalu lama. Coba kirim ulang pesan yang sama.');
    } on http.ClientException {
      throw ApiException('Koneksi ke server terputus. Periksa jaringan dan coba lagi.');
    } on FormatException {
      throw ApiException('Balasan server tidak dapat dibaca. Coba lagi nanti.');
    }
  }

  static Future<(String?, List<AiChatTurn>)> getLatestAiChat() async {
    final conversations = await _aiRequest('/ai/conversations');
    final items = conversations['data'] as List;
    if (items.isEmpty) return (null, <AiChatTurn>[]);
    final id = items.first['id'] as String;
    final turns = <AiChatTurn>[];
    for (var page = 1; page <= 3; page++) {
      final history = await _aiRequest('/ai/conversations/$id?page=$page');
      turns.addAll((history['data'] as List).map(
        (item) => AiChatTurn.fromJson(item as Map<String, dynamic>),
      ));
      if (history['next_page_url'] == null) break;
    }
    return (id, turns);
  }

  static Future<String> createAiConversation() async {
    final result = await _aiRequest('/ai/conversations', body: {});
    return result['data']['id'] as String;
  }

  static Future<AiChatTurn> sendAiMessage(
    String conversationId,
    AiChatTurn turn,
  ) async {
    final result = await _aiRequest(
      '/ai/conversations/$conversationId/messages',
      body: {'request_id': turn.requestId, 'message': turn.message},
    );
    return AiChatTurn.fromJson(result['data'] as Map<String, dynamic>);
  }

  static Uri _uri(String path) => Uri.parse('${AppConfig.baseUrl}$path');

  static Future<Map<String, String>> _headers({bool auth = false}) async {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };

    if (auth) {
      final token = await getToken();
      if (token == null || token.isEmpty) {
        throw ApiException('Sesi login tidak ditemukan. Silakan login ulang.');
      }
      headers['Authorization'] = 'Bearer $token';
    }

    return headers;
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<void> saveFcmToken(String fcmToken) async {
    final response = await http.post(
      _uri('/fcm-token'),
      headers: await _headers(auth: true),
      body: jsonEncode({'fcm_token': fcmToken}),
    );

    debugPrint('FCM HTTP Status: ${response.statusCode}');
    debugPrint('FCM Response: ${response.body}');

    final data = _decode(response);
    _throwIfNeeded(response, data);
  }

  static Future<void> saveSession(User user, String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    await prefs.setString('role', user.role);
    await prefs.setString('name', user.name);
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('role');
    await prefs.remove('name');
  }

  static Map<String, dynamic> _decode(http.Response response) {
    if (response.body.isEmpty) {
      return <String, dynamic>{};
    }

    final decoded = jsonDecode(response.body);

    if (decoded is Map<String, dynamic>) {
      return decoded;
    }

    throw ApiException(
      'Format response server tidak dikenali.',
      response.statusCode,
    );
  }

  static void _throwIfNeeded(http.Response response,
      Map<String, dynamic> data,) {
    if (response.statusCode >= 200 &&
        response.statusCode < 300) {
      return;
    }

    final message =
    data['message']?.toString();

    final errors = data['errors'];

    if (errors is Map &&
        errors.isNotEmpty) {
      final first = errors.values.first;

      if (first is List &&
          first.isNotEmpty) {
        throw ApiException(
          first.first.toString(),
          response.statusCode,
        );
      }
    }

    throw ApiException(
      message ??
          'Request gagal (${response.statusCode}).',
      response.statusCode,
    );
  }

  static AuthResult _authResult(http.Response response) {
    final data = _decode(response);
    _throwIfNeeded(response, data);

    final token = (data['token'] ?? data['access_token'])?.toString();
    final userData = data['user'];

    if (token == null || token.isEmpty || userData is! Map<String, dynamic>) {
      throw ApiException('Response login tidak lengkap.', response.statusCode);
    }

    return AuthResult(user: User.fromJson(userData), token: token);
  }


  static Future<AuthResult> login(String email, String password) async {
    final response = await http
        .post(
          _uri('/login'),
          headers: await _headers(),
          body: jsonEncode({
            'email': email.trim(),
            'password': password,
          }),
        )
        .timeout(
          const Duration(seconds: 15),
          onTimeout: () => throw ApiException(
            'Koneksi ke server timeout (${AppConfig.baseUrl}). Pastikan server Laravel berjalan dan IP sudah sesuai.',
          ),
        );

    final data = _decode(response);
    if (response.statusCode == 403 && data['otp_required'] == true) {
      final otpCode = data['otp_code']?.toString() ?? data['debug_otp']?.toString();
      if (otpCode != null && otpCode.isNotEmpty) {
        await NotificationService.showNotification(
          title: '🔐 Kode Verifikasi JASAKU',
          body: 'Kode OTP Anda adalah: $otpCode. Berlaku selama 5 menit.',
        );
      }
      throw OtpRequiredException(
        (data['email'] ?? email).toString(),
        (data['message'] ?? 'Akun belum diverifikasi. Kode OTP telah dikirim ke notifikasi HP Anda.').toString(),
        otpCode,
      );
    }

    final result = _authResult(response);

    await saveSession(result.user, result.token);

    try {
      await NotificationService.syncFcmToken().timeout(const Duration(seconds: 5));
    } catch (_) {}

    return result;
  }


  static Future<RegisterResult> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String phone,
    required String address,
  }) async {
    final response = await http.post(
      _uri('/register'),
      headers: await _headers(),
      body: jsonEncode({
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'password_confirmation': passwordConfirmation,
        'phone': phone.trim(),
        'address': address.trim(),
      }),
    );

    final data = _decode(response);
    _throwIfNeeded(response, data);

    final otpCode = data['otp_code']?.toString() ?? data['debug_otp']?.toString();
    if (otpCode != null && otpCode.isNotEmpty) {
      await NotificationService.showNotification(
        title: '🔐 Kode Verifikasi JASAKU',
        body: 'Kode OTP Anda adalah: $otpCode. Berlaku selama 5 menit.',
      );
    }

    return RegisterResult(
      email: (data['email'] ?? email).toString(),
      otpRequired: data['otp_required'] == true,
      message: (data['message'] ?? 'Kode OTP telah dikirim.').toString(),
      otpCode: otpCode,
    );
  }

  static Future<RegisterResult> registerTechnician({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String phone,
    required String address,
    required String specialization,
  }) async {
    final response = await http.post(
      _uri('/register-provider'),
      headers: await _headers(),
      body: jsonEncode({
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'password_confirmation': passwordConfirmation,
        'phone': phone.trim(),
        'address': address.trim(),
        'specialization': specialization.trim(),
      }),
    );

    final data = _decode(response);
    _throwIfNeeded(response, data);

    final otpCode = data['otp_code']?.toString() ?? data['debug_otp']?.toString();
    if (otpCode != null && otpCode.isNotEmpty) {
      await NotificationService.showNotification(
        title: '🔐 Kode Verifikasi JASAKU',
        body: 'Kode OTP Anda adalah: $otpCode. Berlaku selama 5 menit.',
      );
    }

    return RegisterResult(
      email: (data['email'] ?? email).toString(),
      otpRequired: data['otp_required'] == true,
      message: (data['message'] ?? 'Kode OTP telah dikirim.').toString(),
      otpCode: otpCode,
    );
  }

  static Future<AuthResult> verifyOtp({
    required String email,
    required String otp,
  }) async {
    final response = await http.post(
      _uri('/register/verify-otp'),
      headers: await _headers(),
      body: jsonEncode({
        'email': email.trim(),
        'otp': otp.trim(),
      }),
    );

    final result = _authResult(response);
    await saveSession(result.user, result.token);
    await NotificationService.syncFcmToken();
    return result;
  }

  static Future<String> resendOtp({
    required String email,
  }) async {
    final response = await http.post(
      _uri('/register/resend-otp'),
      headers: await _headers(),
      body: jsonEncode({
        'email': email.trim(),
      }),
    );

    final data = _decode(response);
    _throwIfNeeded(response, data);

    final otpCode = data['otp_code']?.toString() ?? data['debug_otp']?.toString();
    if (otpCode != null && otpCode.isNotEmpty) {
      await NotificationService.showNotification(
        title: '🔐 Kode Verifikasi Baru JASAKU',
        body: 'Kode OTP baru Anda adalah: $otpCode. Berlaku selama 5 menit.',
      );
    }

    return (data['message'] ?? 'Kode OTP baru berhasil dikirim ke notifikasi HP Anda.').toString();
  }

  static Future<AuthResult> googleLoginMobile(String email,
      String name,
      String idToken,) async {
    final response = await http.post(
      _uri('/google-login-mobile'),
      headers: await _headers(),
      body: jsonEncode({
        'email': email.trim().toLowerCase(),
        'name': name.trim(),
        'id_token': idToken,
      }),
    );

    final result = _authResult(response);
    await saveSession(result.user, result.token);
    return result;
  }

  static Future<User> getProfile() async {
    final response = await http.get(
      _uri('/profile'),
      headers: await _headers(auth: true),
    );
    final data = _decode(response);
    _throwIfNeeded(response, data);
    return User.fromJson(data['user'] as Map<String, dynamic>);
  }

  static Future<User> updateProfile({
    required String name,
    required String email,
    required String phone,
    required String address,
    String? city,
    String? postalCode,
    String? specialization,

    String? description,
    int? yearsExperience,
  }) async {
    final response = await http.put(
      _uri('/profile'),
      headers: await _headers(auth: true),
      body: jsonEncode({
        'name': name.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'address': address.trim(),

        if (city != null)
          'city': city.trim(),

        if (postalCode != null)
          'postal_code': postalCode.trim(),

        if (specialization != null)
          'specialization': specialization.trim(),

        if (description != null)
          'description': description.trim(),

        if (yearsExperience != null)
          'years_experience': yearsExperience,
      }),
    );

    final data = _decode(response);
    _throwIfNeeded(response, data);
    final user = User.fromJson(data['user'] as Map<String, dynamic>);
    final token = await getToken();
    if (token != null) await saveSession(user, token);
    return user;
  }

  static Future<User> updateTechnicianStatus(String status) async {
    final response = await http.put(
      _uri('/technician/status'),
      headers: await _headers(auth: true),
      body: jsonEncode({'status': status}),
    );
    final data = _decode(response);
    _throwIfNeeded(response, data);
    final user = User.fromJson(data['user'] as Map<String, dynamic>);
    final token = await getToken();
    if (token != null) await saveSession(user, token);
    return user;
  }

  static Future<User> updateEmail({
    required String email,
    required String password,
  }) async {
    final response = await http.post(
      _uri('/change-email'),
      headers: await _headers(auth: true),
      body: jsonEncode({
        'email': email.trim(),
        'password': password,
      }),
    );
    final data = _decode(response);
    _throwIfNeeded(response, data);
    final user = User.fromJson(data['user'] as Map<String, dynamic>);
    final token = await getToken();
    if (token != null) await saveSession(user, token);
    return user;
  }

  static Future<void> updatePassword(String currentPassword,
      String newPassword,) async {
    final response = await http.post(
      _uri('/change-password'),
      headers: await _headers(auth: true),
      body: jsonEncode({
        'current_password': currentPassword,
        'new_password': newPassword,
        'new_password_confirmation': newPassword,
      }),
    );

    final data = _decode(response);
    _throwIfNeeded(response, data);
  }

  static Future<void> logout() async {
    try {
      await http.post(_uri('/logout'), headers: await _headers(auth: true));
    } finally {
      await clearSession();
    }
  }

  static Future<List<ServiceItem>> getServices() async {
    final response = await http.get(
      _uri('/services'),
      headers: await _headers(auth: true),
    );
    final data = _decode(response);
    _throwIfNeeded(response, data);
    return ((data['services'] as List?) ?? [])
        .map((item) => ServiceItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<List<Technician>> getTechnicians() async {
    final response = await http.get(
      _uri('/technicians'),
      headers: await _headers(auth: true),
    );
    final data = _decode(response);
    _throwIfNeeded(response, data);
    return ((data['technicians'] as List?) ?? [])
        .map((item) => Technician.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<List<Booking>> getBookings() async {
    final response = await http.get(
      _uri('/bookings'),
      headers: await _headers(auth: true),
    );
    final data = _decode(response);
    _throwIfNeeded(response, data);
    return ((data['bookings'] as List?) ?? [])
        .map((item) => Booking.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<Booking> createBooking({
    required int serviceId,
    int? technicianId,
    required DateTime scheduledDate,
    required String serviceLocation,
    String? notes,
  }) async {
    final formattedDate =
        '${scheduledDate.year.toString().padLeft(4, '0')}-${scheduledDate.month.toString().padLeft(2, '0')}-${scheduledDate.day.toString().padLeft(2, '0')} ${scheduledDate.hour.toString().padLeft(2, '0')}:${scheduledDate.minute.toString().padLeft(2, '0')}:00';

    final response = await http.post(
      _uri('/bookings'),
      headers: await _headers(auth: true),
      body: jsonEncode({
        'service_id': serviceId,
        if (technicianId != null) 'technician_id': technicianId,
        'scheduled_date': formattedDate,
        'service_location': serviceLocation.trim(),
        'notes': notes,
      }),
    );

    final data = _decode(response);
    _throwIfNeeded(response, data);
    return Booking.fromJson(data['booking'] as Map<String, dynamic>);
  }

  static Future<Booking> updateBookingStatus(int bookingId,
      String status, {
        String? notes,
      }) async {
    final response = await http.put(
      _uri('/bookings/$bookingId/status'),
      headers: await _headers(auth: true),
      body: jsonEncode({'status': status, if (notes != null) 'notes': notes}),
    );

    final data = _decode(response);
    _throwIfNeeded(response, data);
    return Booking.fromJson(data['booking'] as Map<String, dynamic>);
  }

  static Future<Booking> cancelBooking(int bookingId, {
    required String reason,
  }) async {
    final response = await http.patch(
      _uri('/bookings/$bookingId/status'),
      headers: await _headers(auth: true),
      body: jsonEncode({
        'status': 'cancelled',
        'notes': reason.trim(),
      }),
    );

    final data = _decode(response);
    _throwIfNeeded(response, data);
    return Booking.fromJson(data['booking'] as Map<String, dynamic>);
  }

  static Future<Booking> rescheduleBooking(int bookingId, DateTime newScheduledDate) async {
    final formattedDate =
        '${newScheduledDate.year.toString().padLeft(4, '0')}-${newScheduledDate.month.toString().padLeft(2, '0')}-${newScheduledDate.day.toString().padLeft(2, '0')} ${newScheduledDate.hour.toString().padLeft(2, '0')}:${newScheduledDate.minute.toString().padLeft(2, '0')}:00';

    final response = await http.put(
      _uri('/bookings/$bookingId/reschedule'),
      headers: await _headers(auth: true),
      body: jsonEncode({
        'scheduled_date': formattedDate,
      }),
    );

    final data = _decode(response);
    _throwIfNeeded(response, data);
    return Booking.fromJson(data['booking'] as Map<String, dynamic>);
  }

  static Future<Booking> updateBooking({
    required int bookingId,
    required int serviceId,
    int? technicianId,
    required DateTime scheduledDate,
    String? notes,
  }) async {
    final formattedDate =
        '${scheduledDate.year.toString().padLeft(4, '0')}-${scheduledDate.month.toString().padLeft(2, '0')}-${scheduledDate.day.toString().padLeft(2, '0')} ${scheduledDate.hour.toString().padLeft(2, '0')}:${scheduledDate.minute.toString().padLeft(2, '0')}:00';

    final response = await http.put(
      _uri('/bookings/$bookingId'),
      headers: await _headers(auth: true),
      body: jsonEncode({
        'service_id': serviceId,
        'technician_id': technicianId,
        'scheduled_date': formattedDate,
        'notes': notes,
      }),
    );

    final data = _decode(response);
    _throwIfNeeded(response, data);
    return Booking.fromJson(data['booking'] as Map<String, dynamic>);
  }

  static Future<List<Invoice>> getInvoices() async {
    final response = await http.get(
      _uri('/invoices'),
      headers: await _headers(auth: true),
    );
    final data = _decode(response);
    _throwIfNeeded(response, data);
    return ((data['invoices'] as List?) ?? [])
        .map((item) => Invoice.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<List<Payment>> getInvoicePayments(int invoiceId) async {
    final response = await http.get(
      _uri('/invoices/$invoiceId/payments'),
      headers: await _headers(auth: true),
    );
    final data = _decode(response);
    _throwIfNeeded(response, data);
    return ((data['payments'] as List?) ?? [])
        .map((item) => Payment.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<Payment> submitPayment({
    required int invoiceId,
    required double amount,
    required String paymentMethod,
    String? referenceNumber,
    String? paymentProofPath,
    String? notes,
  }) async {
    final headers = await _headers(auth: true);
    headers.remove('Content-Type');

    final request = http.MultipartRequest(
      'POST',
      _uri('/invoices/$invoiceId/payments'),
    );
    request.headers.addAll(headers);
    request.fields['amount'] = amount.toString();
    request.fields['payment_method'] = paymentMethod;
    if (referenceNumber != null && referenceNumber
        .trim()
        .isNotEmpty) {
      request.fields['reference_number'] = referenceNumber.trim();
    }
    if (notes != null && notes
        .trim()
        .isNotEmpty) {
      request.fields['notes'] = notes.trim();
    }
    if (paymentProofPath != null && paymentProofPath.isNotEmpty) {
      request.files.add(
        await http.MultipartFile.fromPath('payment_proof', paymentProofPath),
      );
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    final data = _decode(response);
    _throwIfNeeded(response, data);
    return Payment.fromJson(data['payment'] as Map<String, dynamic>);
  }

  static Future<Payment> approvePayment(int paymentId, {String? notes}) async {
    final response = await http.post(
      _uri('/payments/$paymentId/approve'),
      headers: await _headers(auth: true),
      body: jsonEncode({
        if (notes != null && notes
            .trim()
            .isNotEmpty) 'notes': notes.trim(),
      }),
    );

    final data = _decode(response);
    _throwIfNeeded(response, data);
    return Payment.fromJson(data['payment'] as Map<String, dynamic>);
  }

  static Future<Payment> rejectPayment(int paymentId, {
    required String reason,
  }) async {
    final response = await http.post(
      _uri('/payments/$paymentId/reject'),
      headers: await _headers(auth: true),
      body: jsonEncode({'reason': reason.trim()}),
    );

    final data = _decode(response);
    _throwIfNeeded(response, data);
    return Payment.fromJson(data['payment'] as Map<String, dynamic>);
  }

  static Future<Booking> submitRating({
    required int bookingId,
    required int rating,
    required String review,
  }) async {
    final response = await http.post(
      _uri('/bookings/$bookingId/rating'),
      headers: await _headers(auth: true),
      body: jsonEncode({'rating': rating, 'review': review.trim()}),
    );

    final data = _decode(response);
    _throwIfNeeded(response, data);
    return Booking.fromJson(data['booking'] as Map<String, dynamic>);
  }


  static Future<List<AppNotification>>
  getNotifications() async {
    final response = await http.get(
      _uri('/notifications'),
      headers: await _headers(auth: true),
    );

    final data = _decode(response);

    _throwIfNeeded(response, data);

    return ((data['notifications'] as List?) ?? [])
        .map(
          (e) =>
          AppNotification.fromJson(
            e as Map<String, dynamic>,
          ),
    )
        .toList();
  }

  static Future<int>
  getUnreadNotificationCount() async {
    final response = await http.get(
      _uri('/notifications/unread-count'),
      headers: await _headers(auth: true),
    );

    final data = _decode(response);

    _throwIfNeeded(response, data);

    return data['count'] ?? 0;
  }

  static Future<void>
  markNotificationAsRead(int notificationId,) async {
    final response = await http.put(
      _uri('/notifications/$notificationId/read'),
      headers: await _headers(auth: true),
    );

    final data = _decode(response);

    _throwIfNeeded(response, data);
  }

  static Future<void> markAllNotificationsAsRead() async {
    final response = await http.put(
      _uri('/notifications/mark-all-read'),
      headers: await _headers(auth: true),
    );

    final data = _decode(response);

    _throwIfNeeded(response, data);
  }

  static Future<void> deleteNotification(int notificationId) async {
    final response = await http.delete(
      _uri('/notifications/$notificationId'),
      headers: await _headers(auth: true),
    );

    final data = _decode(response);

    _throwIfNeeded(response, data);
  }

  static Future<void> clearAllNotifications({bool onlyRead = false}) async {
    final url = onlyRead ? '/notifications/clear-all?only_read=1' : '/notifications/clear-all';
    final response = await http.delete(
      _uri(url),
      headers: await _headers(auth: true),
    );

    final data = _decode(response);

    _throwIfNeeded(response, data);
  }

  static Future<Technician> getTechnicianProfile() async {
    final response = await http.get(
      _uri('/technicians'),
      headers: await _headers(auth: true),
    );

    final data = _decode(response);

    _throwIfNeeded(response, data);

    final technicians =
        (data['technicians'] as List?) ?? [];

    if (technicians.isEmpty) {
      throw ApiException(
        'Data teknisi tidak ditemukan.',
      );
    }

    return Technician.fromJson(
      technicians.first
      as Map<String, dynamic>,
    );
  }

  // =========================================================================
  // SETORAN PPN (TAX REMITTANCES) — TEKNISI & ADMIN
  // =========================================================================

  static Future<Map<String, dynamic>> getTechnicianTaxRemittances() async {
    final response = await http.get(
      _uri('/technician/tax-remittances'),
      headers: await _headers(auth: true),
    );
    final data = _decode(response);
    _throwIfNeeded(response, data);
    return data;
  }

  static Future<Map<String, dynamic>> submitTechnicianTaxRemittance({
    required int id,
    required String filePath,
    String? transferReference,
    String? notes,
  }) async {
    final token = await getToken();
    final request = http.MultipartRequest(
      'POST',
      _uri('/technician/tax-remittances/$id/submit'),
    );
    request.headers['Accept'] = 'application/json';
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    if (transferReference != null && transferReference.trim().isNotEmpty) {
      request.fields['transfer_reference'] = transferReference.trim();
    }
    if (notes != null && notes.trim().isNotEmpty) {
      request.fields['notes'] = notes.trim();
    }
    request.files.add(
      await http.MultipartFile.fromPath('transfer_proof', filePath),
    );
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    final data = _decode(response);
    _throwIfNeeded(response, data);
    return data;
  }

  static Future<Map<String, dynamic>> getAdminTaxRemittances({
    String? status,
  }) async {
    final query = (status != null && status.isNotEmpty) ? '?status=$status' : '';
    final response = await http.get(
      _uri('/admin/tax-remittances$query'),
      headers: await _headers(auth: true),
    );
    final data = _decode(response);
    _throwIfNeeded(response, data);
    return data;
  }

  static Future<void> verifyAdminTaxRemittance(int id) async {
    final response = await http.post(
      _uri('/admin/tax-remittances/$id/verify'),
      headers: await _headers(auth: true),
    );
    final data = _decode(response);
    _throwIfNeeded(response, data);
  }

  static Future<void> rejectAdminTaxRemittance(int id, String reason) async {
    final response = await http.post(
      _uri('/admin/tax-remittances/$id/reject'),
      headers: await _headers(auth: true),
      body: jsonEncode({'rejection_reason': reason.trim()}),
    );
    final data = _decode(response);
    _throwIfNeeded(response, data);
  }

  // =========================================================================
  // LUPA PASSWORD (2 TAHAP: VERIFIKASI CAPTCHA -> PASSWORD BARU)
  // =========================================================================

  static Future<Map<String, dynamic>> getForgotPasswordCaptcha() async {
    final response = await http.get(
      _uri('/forgot-password/captcha'),
      headers: await _headers(auth: true),
    );
    final data = _decode(response);
    _throwIfNeeded(response, data);
    return data;
  }

  static Future<String> verifyForgotPasswordCaptcha({
    required String captchaToken,
    required String captchaCode,
  }) async {
    final response = await http.post(
      _uri('/forgot-password/verify-captcha'),
      headers: await _headers(auth: true),
      body: jsonEncode({
        'captcha_token': captchaToken,
        'captcha_code': captchaCode.trim(),
      }),
    );
    final data = _decode(response);
    _throwIfNeeded(response, data);
    return data['reset_token']?.toString() ?? '';
  }

  static Future<void> resetForgotPassword({
    required String resetToken,
    required String password,
    required String passwordConfirmation,
  }) async {
    final response = await http.post(
      _uri('/forgot-password/reset'),
      headers: await _headers(auth: true),
      body: jsonEncode({
        'reset_token': resetToken,
        'password': password,
        'password_confirmation': passwordConfirmation,
      }),
    );
    final data = _decode(response);
    _throwIfNeeded(response, data);
  }

  // =========================================================================
  // CUSTOMER CHATBOT ASSISTANT (PERSIS WEB CustomerChatbotService)
  // =========================================================================

  static Future<Map<String, dynamic>> sendCustomerChatbotMessage(
    String message, {
    List<Map<String, String>> history = const [],
  }) async {
    final payload = <String, dynamic>{'message': message.trim()};
    if (history.isNotEmpty) {
      payload['history'] = history;
    }
    final response = await http.post(
      _uri('/customer/chatbot/message'),
      headers: await _headers(auth: true),
      body: jsonEncode(payload),
    );
    final data = _decode(response);
    _throwIfNeeded(response, data);
    return data;
  }
}
