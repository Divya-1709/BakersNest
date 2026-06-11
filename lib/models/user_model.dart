// ─────────────────────────────────────────────────────────────────────────────
// User Model
// Covers: customer profile, addresses, preferences, loyalty points, FCM token
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { customer, baker }

enum UserStatus { active, suspended, deleted }

class AddressModel {
  final String id;
  final String label; // "Home", "Office", "Other"
  final String fullName;
  final String phone;
  final String addressLine1;
  final String addressLine2;
  final String city;
  final String state;
  final String pincode;
  final bool isDefault;

  const AddressModel({
    required this.id,
    required this.label,
    required this.fullName,
    required this.phone,
    required this.addressLine1,
    this.addressLine2 = '',
    required this.city,
    required this.state,
    required this.pincode,
    this.isDefault = false,
  });

  factory AddressModel.fromMap(Map<String, dynamic> map) {
    return AddressModel(
      id: map['id'] ?? '',
      label: map['label'] ?? 'Home',
      fullName: map['fullName'] ?? '',
      phone: map['phone'] ?? '',
      addressLine1: map['addressLine1'] ?? '',
      addressLine2: map['addressLine2'] ?? '',
      city: map['city'] ?? '',
      state: map['state'] ?? '',
      pincode: map['pincode'] ?? '',
      isDefault: map['isDefault'] ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'label': label,
    'fullName': fullName,
    'phone': phone,
    'addressLine1': addressLine1,
    'addressLine2': addressLine2,
    'city': city,
    'state': state,
    'pincode': pincode,
    'isDefault': isDefault,
  };

  AddressModel copyWith({
    String? label,
    String? fullName,
    String? phone,
    String? addressLine1,
    String? addressLine2,
    String? city,
    String? state,
    String? pincode,
    bool? isDefault,
  }) {
    return AddressModel(
      id: id,
      label: label ?? this.label,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      addressLine1: addressLine1 ?? this.addressLine1,
      addressLine2: addressLine2 ?? this.addressLine2,
      city: city ?? this.city,
      state: state ?? this.state,
      pincode: pincode ?? this.pincode,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  // Full formatted address string
  String get formatted =>
      '$addressLine1${addressLine2.isNotEmpty ? ', $addressLine2' : ''}, $city, $state - $pincode';
}

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final UserRole role;
  final UserStatus status;
  final String? profileImageUrl;
  final List<AddressModel> addresses;

  // Loyalty / Rewards
  final int loyaltyPoints; // 1 point per ₹10 spent
  final int totalOrdersCount;
  final double totalAmountSpent;

  // Preferences
  final bool notificationsEnabled;
  final bool emailUpdatesEnabled;
  final bool smsUpdatesEnabled;
  final List<String> dietaryPreferences; // "eggless", "vegan", "nut-free"
  final List<String> allergyAlerts; // "nuts", "gluten", "dairy"
  final List<String> favouriteProductIds;
  final List<String> favouriteCategoryIds;

  // Device / Session
  final String? fcmToken; // for push notifications
  final DateTime? lastActiveAt;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    this.role = UserRole.customer,
    this.status = UserStatus.active,
    this.profileImageUrl,
    this.addresses = const [],
    this.loyaltyPoints = 0,
    this.totalOrdersCount = 0,
    this.totalAmountSpent = 0,
    this.notificationsEnabled = true,
    this.emailUpdatesEnabled = true,
    this.smsUpdatesEnabled = true,
    this.dietaryPreferences = const [],
    this.allergyAlerts = const [],
    this.favouriteProductIds = const [],
    this.favouriteCategoryIds = const [],
    this.fcmToken,
    this.lastActiveAt,
    required this.createdAt,
    this.updatedAt,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'] ?? '',
      role: data['role'] == 'baker' ? UserRole.baker : UserRole.customer,
      status: _parseStatus(data['status']),
      profileImageUrl: data['profileImageUrl'],
      addresses: (data['addresses'] as List<dynamic>? ?? [])
          .map((a) => AddressModel.fromMap(a as Map<String, dynamic>))
          .toList(),
      loyaltyPoints: data['loyaltyPoints'] ?? 0,
      totalOrdersCount: data['totalOrdersCount'] ?? 0,
      totalAmountSpent: (data['totalAmountSpent'] ?? 0).toDouble(),
      notificationsEnabled: data['notificationsEnabled'] ?? true,
      emailUpdatesEnabled: data['emailUpdatesEnabled'] ?? true,
      smsUpdatesEnabled: data['smsUpdatesEnabled'] ?? true,
      dietaryPreferences:
      List<String>.from(data['dietaryPreferences'] ?? []),
      allergyAlerts: List<String>.from(data['allergyAlerts'] ?? []),
      favouriteProductIds:
      List<String>.from(data['favouriteProductIds'] ?? []),
      favouriteCategoryIds:
      List<String>.from(data['favouriteCategoryIds'] ?? []),
      fcmToken: data['fcmToken'],
      lastActiveAt: (data['lastActiveAt'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'email': email,
    'phone': phone,
    'role': role.name,
    'status': status.name,
    'profileImageUrl': profileImageUrl,
    'addresses': addresses.map((a) => a.toMap()).toList(),
    'loyaltyPoints': loyaltyPoints,
    'totalOrdersCount': totalOrdersCount,
    'totalAmountSpent': totalAmountSpent,
    'notificationsEnabled': notificationsEnabled,
    'emailUpdatesEnabled': emailUpdatesEnabled,
    'smsUpdatesEnabled': smsUpdatesEnabled,
    'dietaryPreferences': dietaryPreferences,
    'allergyAlerts': allergyAlerts,
    'favouriteProductIds': favouriteProductIds,
    'favouriteCategoryIds': favouriteCategoryIds,
    'fcmToken': fcmToken,
    'lastActiveAt': lastActiveAt != null
        ? Timestamp.fromDate(lastActiveAt!)
        : null,
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
  };

  static UserStatus _parseStatus(String? s) {
    switch (s) {
      case 'suspended':
        return UserStatus.suspended;
      case 'deleted':
        return UserStatus.deleted;
      default:
        return UserStatus.active;
    }
  }

  AddressModel? get defaultAddress =>
      addresses.isEmpty ? null : addresses.firstWhere(
            (a) => a.isDefault,
        orElse: () => addresses.first,
      );

  bool get isBaker => role == UserRole.baker;

  UserModel copyWith({
    String? name,
    String? phone,
    UserRole? role,
    UserStatus? status,
    String? profileImageUrl,
    List<AddressModel>? addresses,
    int? loyaltyPoints,
    int? totalOrdersCount,
    double? totalAmountSpent,
    bool? notificationsEnabled,
    bool? emailUpdatesEnabled,
    bool? smsUpdatesEnabled,
    List<String>? dietaryPreferences,
    List<String>? allergyAlerts,
    List<String>? favouriteProductIds,
    List<String>? favouriteCategoryIds,
    String? fcmToken,
    DateTime? lastActiveAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      uid: uid,
      name: name ?? this.name,
      email: email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      status: status ?? this.status,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      addresses: addresses ?? this.addresses,
      loyaltyPoints: loyaltyPoints ?? this.loyaltyPoints,
      totalOrdersCount: totalOrdersCount ?? this.totalOrdersCount,
      totalAmountSpent: totalAmountSpent ?? this.totalAmountSpent,
      notificationsEnabled:
      notificationsEnabled ?? this.notificationsEnabled,
      emailUpdatesEnabled: emailUpdatesEnabled ?? this.emailUpdatesEnabled,
      smsUpdatesEnabled: smsUpdatesEnabled ?? this.smsUpdatesEnabled,
      dietaryPreferences: dietaryPreferences ?? this.dietaryPreferences,
      allergyAlerts: allergyAlerts ?? this.allergyAlerts,
      favouriteProductIds: favouriteProductIds ?? this.favouriteProductIds,
      favouriteCategoryIds:
      favouriteCategoryIds ?? this.favouriteCategoryIds,
      fcmToken: fcmToken ?? this.fcmToken,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
