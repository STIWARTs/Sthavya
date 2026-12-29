import 'dart:convert';

import 'package:sthavya_mobile/features/bookings/domain/booking_models.dart';
import 'package:sthavya_mobile/features/owner/data/owner_operations_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseOwnerOperationsRepository implements OwnerOperationsRepository {
  const SupabaseOwnerOperationsRepository(this._client);

  final SupabaseClient _client;
  static const _base = 'api/v1/owner/bookings';

  @override
  Future<List<BookingRecord>> listOwnerBookings({String? status}) async {
    final response = await _invoke(
      _base,
      method: HttpMethod.get,
      queryParameters: {'status': ?status},
    );
    final data = _dataFrom(response.data);
    if (data is! List) {
      throw const FormatException('Owner bookings must be an array.');
    }
    return data.map(BookingRecord.fromJson).toList(growable: false);
  }

  @override
  Future<BookingRecord> checkInBooking({
    required String bookingId,
    required String bookingCode,
  }) async {
    final response = await _invoke(
      '$_base/${Uri.encodeComponent(bookingId)}/check-in',
      method: HttpMethod.post,
      body: {'booking_code': bookingCode.trim()},
    );
    return BookingRecord.fromJson(_dataFrom(response.data));
  }

  @override
  Future<BookingRecord> completeBooking(String bookingId) async {
    final response = await _invoke(
      '$_base/${Uri.encodeComponent(bookingId)}/complete',
      method: HttpMethod.post,
      body: const <String, Object>{},
    );
    return BookingRecord.fromJson(_dataFrom(response.data));
  }

  @override
  Future<BookingRecord> markNoShow(String bookingId) async {
    final response = await _invoke(
      '$_base/${Uri.encodeComponent(bookingId)}/no-show',
      method: HttpMethod.post,
      body: const <String, Object>{},
    );
    return BookingRecord.fromJson(_dataFrom(response.data));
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
        message: error.reasonPhrase ?? 'Owner operation failed.',
      );
    }
  }

  Object? _dataFrom(Object? payload) {
    if (payload is! Map<String, dynamic> || !payload.containsKey('data')) {
      throw const FormatException('Owner operation response missing data.');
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
