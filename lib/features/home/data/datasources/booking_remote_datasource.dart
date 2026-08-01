import 'package:dio/dio.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/services/auth_token_service.dart';
import '../models/booking_model.dart';

abstract class BookingRemoteDataSource {
  Future<BookingModel> createBooking({
    required String specialistId,
    required String serviceName,
    required double price,
    required int durationMinutes,
    required DateTime bookingDate,
    required String timeSlot,
    String? serviceId,
    String? specialistName,
    String? salonId,
    String? salonName,
  });

  Future<List<BookingModel>> getSpecialistBookings(String specialistId);
  Future<List<BookingModel>> getSalonBookings(String salonId);
  Future<List<BookingModel>> getUserBookings();
  Future<void> cancelBooking(String bookingId);
}

class BookingRemoteDataSourceImpl implements BookingRemoteDataSource {
  final DioClient dioClient;

  BookingRemoteDataSourceImpl({required this.dioClient});

  @override
  Future<BookingModel> createBooking({
    required String specialistId,
    required String serviceName,
    required double price,
    required int durationMinutes,
    required DateTime bookingDate,
    required String timeSlot,
    String? serviceId,
    String? specialistName,
    String? salonId,
    String? salonName,
  }) async {
    final token = await AuthTokenService.getToken();
    final response = await dioClient.post(
      '/bookings',
      data: {
        'specialistId': specialistId,
        'specialistName': specialistName,
        'serviceId': serviceId ?? serviceName,
        'serviceName': serviceName,
        'price': price,
        'durationMinutes': durationMinutes,
        'bookingDate': DateTime.utc(bookingDate.year, bookingDate.month, bookingDate.day, 12, 0, 0).toIso8601String(),
        'timeSlot': timeSlot,
        'salonId': salonId,
        'salonName': salonName,
      },
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
    return BookingModel.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<List<BookingModel>> getSpecialistBookings(String specialistId) async {
    final response = await dioClient.get(
      '/bookings/specialist/$specialistId',
    );
    if (response.data is List) {
      return (response.data as List)
          .map((e) => BookingModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  @override
  Future<List<BookingModel>> getSalonBookings(String salonId) async {
    final response = await dioClient.get(
      '/bookings/salon/$salonId',
    );
    if (response.data is List) {
      return (response.data as List)
          .map((e) => BookingModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  @override
  Future<List<BookingModel>> getUserBookings() async {
    final token = await AuthTokenService.getToken();
    final response = await dioClient.get(
      '/bookings',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
    if (response.data is List) {
      return (response.data as List)
          .map((e) => BookingModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  @override
  Future<void> cancelBooking(String bookingId) async {
    final token = await AuthTokenService.getToken();
    await dioClient.delete(
      '/bookings/$bookingId',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
  }
}
