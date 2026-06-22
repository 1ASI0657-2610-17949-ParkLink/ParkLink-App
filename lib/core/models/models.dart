enum UserRole { driver, owner, admin }

UserRole userRoleFromJson(String value) {
  return switch (value) {
    'OWNER' => UserRole.owner,
    'ADMIN' => UserRole.admin,
    _ => UserRole.driver,
  };
}

String userRoleToJson(UserRole role) {
  return switch (role) {
    UserRole.driver => 'DRIVER',
    UserRole.owner => 'OWNER',
    UserRole.admin => 'ADMIN',
  };
}

class PublicUser {
  const PublicUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.role,
  });

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final UserRole role;

  factory PublicUser.fromJson(Map<String, dynamic> json) {
    return PublicUser(
      id: json['id'] as String,
      fullName: json['fullName'] as String? ?? 'Usuario ParkLink',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      role: userRoleFromJson(json['role'] as String? ?? 'DRIVER'),
    );
  }
}

class AuthTokenResponse {
  const AuthTokenResponse({required this.accessToken, required this.user});

  final String accessToken;
  final PublicUser user;

  factory AuthTokenResponse.fromJson(Map<String, dynamic> json) {
    return AuthTokenResponse(
      accessToken: json['accessToken'] as String,
      user: PublicUser.fromJson(json['user'] as Map<String, dynamic>),
    );
  }
}

class ParkingSpace {
  const ParkingSpace({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.address,
    required this.reference,
    required this.latitude,
    required this.longitude,
    required this.pricePerHour,
    required this.openingTime,
    required this.closingTime,
    required this.status,
    required this.photos,
    this.distanceKm,
  });

  final String id;
  final String ownerId;
  final String name;
  final String address;
  final String reference;
  final double latitude;
  final double longitude;
  final double pricePerHour;
  final String openingTime;
  final String closingTime;
  final String status;
  final List<String> photos;
  final double? distanceKm;

  factory ParkingSpace.fromJson(Map<String, dynamic> json) {
    return ParkingSpace(
      id: json['id'] as String,
      ownerId: json['ownerId'] as String? ?? '',
      name: json['name'] as String? ?? 'Estacionamiento',
      address: json['address'] as String? ?? '',
      reference: json['reference'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? -12.0464,
      longitude: (json['longitude'] as num?)?.toDouble() ?? -77.0428,
      pricePerHour: (json['pricePerHour'] as num?)?.toDouble() ?? 0,
      openingTime: json['openingTime'] as String? ?? '08:00',
      closingTime: json['closingTime'] as String? ?? '22:00',
      status: json['status'] as String? ?? 'AVAILABLE',
      photos: (json['photos'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(growable: false),
      distanceKm: (json['distanceKm'] as num?)?.toDouble(),
    );
  }
}

class Reservation {
  const Reservation({
    required this.id,
    required this.parkingSpaceId,
    required this.reservationCode,
    required this.startTime,
    required this.endTime,
    required this.totalPrice,
    required this.status,
  });

  final String id;
  final String parkingSpaceId;
  final String reservationCode;
  final DateTime startTime;
  final DateTime endTime;
  final double totalPrice;
  final String status;

  factory Reservation.fromJson(Map<String, dynamic> json) {
    return Reservation(
      id: json['id'] as String,
      parkingSpaceId: json['parkingSpaceId'] as String,
      reservationCode: json['reservationCode'] as String? ?? 'PKL',
      startTime: DateTime.parse(json['startTime'] as String),
      endTime: DateTime.parse(json['endTime'] as String),
      totalPrice: (json['totalPrice'] as num?)?.toDouble() ?? 0,
      status: json['status'] as String? ?? 'PENDING_PAYMENT',
    );
  }
}

class Payment {
  const Payment({
    required this.id,
    required this.receiptCode,
    required this.status,
    required this.amount,
  });

  final String id;
  final String receiptCode;
  final String status;
  final double amount;

  factory Payment.fromJson(Map<String, dynamic> json) {
    return Payment(
      id: json['id'] as String,
      receiptCode: json['receiptCode'] as String? ?? 'RCT',
      status: json['status'] as String? ?? 'PENDING',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
    );
  }
}

class ParkNotification {
  const ParkNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.isRead,
  });

  final String id;
  final String title;
  final String message;
  final String type;
  final bool isRead;

  factory ParkNotification.fromJson(Map<String, dynamic> json) {
    return ParkNotification(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'Notificación',
      message: json['message'] as String? ?? '',
      type: json['type'] as String? ?? 'RESERVATION_CONFIRMED',
      isRead: json['isRead'] as bool? ?? false,
    );
  }
}
