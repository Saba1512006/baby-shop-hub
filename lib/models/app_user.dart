import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String name;
  final String email;
  final String address;

  final String phone;
  final String gender;
  final DateTime? dob;
  final String city;
  final String country;

  final String imageUrl; 

  final List<dynamic> addressList;
  final List<dynamic> paymentMethods;
  final DateTime createdAt;
  final bool isAdmin;
  final bool isActive;
  final DateTime? lastActive;

  AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.address,
    required this.phone,
    required this.gender,
    required this.dob,
    required this.city,
    required this.country,
    required this.imageUrl,  
    required this.addressList,
    required this.paymentMethods,
    required this.createdAt,
    required this.isAdmin,
    required this.isActive,
    this.lastActive,
  });

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) {
    return AppUser(
      uid: uid,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      address: map['address'] ?? '',
      phone: map['phone'] ?? '',
      gender: map['gender'] ?? '',
      dob: map['dob'] != null ? (map['dob'] as Timestamp).toDate() : null,
      city: map['city'] ?? '',
      country: map['country'] ?? '',
      imageUrl: map['imageUrl'] ?? '',   
      addressList: map['addressList'] ?? [],
      paymentMethods: map['paymentMethods'] ?? [],
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      isAdmin: map['isAdmin'] ?? false,
      isActive: map['isActive'] ?? true,
      lastActive: map['lastActive'] != null
          ? (map['lastActive'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'address': address,
      'phone': phone,
      'gender': gender,
      'dob': dob != null ? Timestamp.fromDate(dob!) : null,
      'city': city,
      'country': country,
      'imageUrl': imageUrl,  
      'addressList': addressList,
      'paymentMethods': paymentMethods,
      'createdAt': Timestamp.fromDate(createdAt),
      'isAdmin': isAdmin,
      'isActive': isActive,
      'lastActive': lastActive != null ? Timestamp.fromDate(lastActive!) : null,
    };
  }

  AppUser copyWith({
    String? uid,
    String? name,
    String? email,
    String? address,
    String? phone,
    String? gender,
    DateTime? dob,
    String? city,
    String? country,
    String? imageUrl, 
    List<dynamic>? addressList,
    List<dynamic>? paymentMethods,
    DateTime? createdAt,
    bool? isAdmin,
    bool? isActive,
    DateTime? lastActive,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      gender: gender ?? this.gender,
      dob: dob ?? this.dob,
      city: city ?? this.city,
      country: country ?? this.country,
      imageUrl: imageUrl ?? this.imageUrl, 
      addressList: addressList ?? this.addressList,
      paymentMethods: paymentMethods ?? this.paymentMethods,
      createdAt: createdAt ?? this.createdAt,
      isAdmin: isAdmin ?? this.isAdmin,
      isActive: isActive ?? this.isActive,
      lastActive: lastActive ?? this.lastActive,
    );
  }
}
