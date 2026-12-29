import 'dart:convert';

import 'package:sthavya_mobile/features/bookings/data/booking_repository.dart';
import 'package:sthavya_mobile/features/bookings/domain/booking_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseBookingRepository implements BookingRepository {
  const SupabaseBookingRepository(this._client);

  final SupabaseClient _client;
  static const _base = 'api/v1/bookings';

  @override
  Future<BookingRecord> createBooking(CreateBookingRequest request) async {
    final response = await _invoke(
      _base,
      method: HttpMethod.post,
      body: request.toJson(),
    );
    return BookingRecord.fromJson(_dataFrom(response.data));
  }

  @override
  Future<List<BookingRecord>> listDriverBookings({String? status}) async {
    final response = await _invoke(
      _base,
      method: HttpMethod.get,
      queryParameters: {'status': ?status},
    );
    final data = _dataFrom(response.data);
    if (data is! List) {
      throw const FormatException('Booking list must be an array.');
    }
    return data.map(BookingRecord.fromJson).toList(growable: false);
  }

  @override
  Future<BookingRecord> getBookingDetail(String bookingId) async {
    final response = await _invoke(
      '$_base/${Uri.encodeComponent(bookingId)}',
      method: HttpMethod.get,
    );
    return BookingRecord.fromJson(_dataFrom(response.data));
  }

  @override
  Future<BookingRecord> cancelBooking(String bookingId, String reason) async {
    final response = await _invoke(
      '$_base/${Uri.encodeComponent(bookingId)}/cancel',
      method: HttpMethod.post,
      body: {'reason': reason},
    );
    final raw = _dataFrom(response.data);
    if (raw is Map<String, dynamic> &&
        (raw['listing_id'] == null ||
            raw['start_at'] == null ||
            raw['end_at'] == null)) {
      return getBookingDetail(bookingId);
    }
    return BookingRecord.fromJson(raw);
  }

  Future<FunctionResponse> _invoke(
    String route, {
    required HttpMethod method,
    Object? body,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _client.functions.invoke(
        route,
        method: method,
        body: body,
        queryParameters: queryParameters,
      );
    } on FunctionException catch (error) {
      final raw = error.details is String
          ? _tryDecode(error.details as String)
          : error.details;
      final err = raw is Map<String, dynamic> ? raw['error'] : null;
      if (err is Map<String, dynamic>) {
        final code = err['code'];
        final message = err['message'];
        if (code is String && message is String) {
          throw BookingException(
            status: error.status,
            code: code,
            message: message,
          );
        }
      }
      throw BookingException(
        status: error.status,
        code: 'REQUEST_FAILED',
        message: error.reasonPhrase ?? 'Booking request failed.',
      );
    }
  }

  Object? _dataFrom(Object? payload) {
    if (payload is! Map<String, dynamic> || !payload.containsKey('data')) {
      throw const FormatException('Booking response missing data.');
    }
    return payload['data'];
  }

  Object? _tryDecode(String raw) {
    try {
      return jsonDecode(raw);
    } on FormatException {
      return raw;
    }
  }
}
