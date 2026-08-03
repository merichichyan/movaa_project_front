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
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) => BookingModel(
        id: json['id']?.toString() ?? '',
        specialistId: json['specialistId']?.toString() ?? '',
        specialistName: json['specialistName']?.toString() ?? '',
        serviceName: json['serviceName']?.toString() ?? '',
        price: (json['price'] as num?)?.toDouble() ?? 0.0,
        durationMinutes: json['durationMinutes'] as int? ?? 60,
        bookingDate: json['bookingDate'] != null 
            ? DateTime.parse(json['bookingDate'] as String).toLocal() 
            : DateTime.now(),
        timeSlot: json['timeSlot']?.toString() ?? '',
        userId: json['userId']?.toString() ?? '',
        userEmail: json['userEmail']?.toString() ?? '',
        userName: json['userName']?.toString() ?? '',
        userPhone: json['userPhone']?.toString() ?? '',
        createdAt: json['createdAt'] != null 
            ? DateTime.parse(json['createdAt'] as String).toLocal() 
            : DateTime.now(),
        isNoShow: json['isNoShow'] as bool? ?? false,
        salonId: json['salonId']?.toString(),
        salonName: json['salonName']?.toString(),
        status: json['status']?.toString() ?? 'Confirmed',
      );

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
