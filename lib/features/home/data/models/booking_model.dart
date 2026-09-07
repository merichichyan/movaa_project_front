class BookingModel {
  final String id;
  final String specialistId;
  final String specialistName;
  final String serviceName;
  final double price;
  final int durationMinutes;
  final DateTime bookingDate;
  final String timeSlot;
  final String userId;
  final String userEmail;
  final String userName;
  final String userPhone;
  final DateTime createdAt;
  final bool isNoShow;
  final String? salonId;
  final String? salonName;
  final String status;
  final Map<String, dynamic> rawJson;

  const BookingModel({
    required this.id,
    required this.specialistId,
    required this.specialistName,
    required this.serviceName,
    required this.price,
    required this.durationMinutes,
    required this.bookingDate,
    required this.timeSlot,
    required this.userId,
    required this.userEmail,
    this.userName = '',
    this.userPhone = '',
    required this.createdAt,
    required this.isNoShow,
    this.salonId,
    this.salonName,
    this.status = 'Confirmed',
    this.rawJson = const {},
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) => BookingModel(
        id: json['id']?.toString() ?? json['Id']?.toString() ?? '',
        specialistId: json['specialistId']?.toString() ?? json['SpecialistId']?.toString() ?? '',
        specialistName: json['specialistName']?.toString() ?? json['SpecialistName']?.toString() ?? '',
        serviceName: json['serviceName']?.toString() ?? json['ServiceName']?.toString() ?? '',
        price: (json['price'] ?? json['Price'] as num?)?.toDouble() ?? 0.0,
        durationMinutes: json['durationMinutes'] as int? ?? json['DurationMinutes'] as int? ?? 60,
        bookingDate: json['bookingDate'] != null 
            ? DateTime.parse(json['bookingDate'] as String).toLocal() 
            : DateTime.now(),
        timeSlot: json['timeSlot']?.toString() ?? json['TimeSlot']?.toString() ?? '',
        userId: json['userId']?.toString() ?? json['UserId']?.toString() ?? '',
        userEmail: json['userEmail']?.toString() ?? json['UserEmail']?.toString() ?? '',
        userName: _extractNonEmpty([
          json['clientName'],
          json['ClientName'],
          json['customerName'],
          json['CustomerName'],
          json['fullName'],
          json['FullName'],
          json['userName'],
          json['UserName'],
          json['name'],
          json['Name'],
        ]),
        userPhone: _extractNonEmpty([
          json['clientPhone'],
          json['ClientPhone'],
          json['customerPhone'],
          json['CustomerPhone'],
          json['userPhone'],
          json['UserPhone'],
          json['phone'],
          json['Phone'],
          json['phoneNumber'],
          json['PhoneNumber'],
        ]),
        createdAt: json['createdAt'] != null 
            ? DateTime.parse(json['createdAt'] as String).toLocal() 
            : DateTime.now(),
        isNoShow: json['isNoShow'] as bool? ?? json['IsNoShow'] as bool? ?? false,
        salonId: json['salonId']?.toString() ?? json['SalonId']?.toString(),
        salonName: json['salonName']?.toString() ?? json['SalonName']?.toString(),
        status: json['status']?.toString() ?? json['Status']?.toString() ?? 'Confirmed',
        rawJson: json,
      );

  static String _extractNonEmpty(List<dynamic> values) {
    for (final v in values) {
      if (v != null) {
        final str = v.toString().trim();
        if (str.isNotEmpty && str.toLowerCase() != 'null') {
          return str;
        }
      }
    }
    return '';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'specialistId': specialistId,
        'specialistName': specialistName,
        'serviceName': serviceName,
        'price': price,
        'durationMinutes': durationMinutes,
        'bookingDate': bookingDate.toIso8601String(),
        'timeSlot': timeSlot,
        'userId': userId,
        'userEmail': userEmail,
        'userName': userName,
        'userPhone': userPhone,
        'createdAt': createdAt.toIso8601String(),
        'isNoShow': isNoShow,
        'salonId': salonId,
        'salonName': salonName,
        'status': status,
      };
}
