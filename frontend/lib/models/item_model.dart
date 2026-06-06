class ItemModel {
  final String id;
  final String name;
  final String description;
  final String type;
  final String location;
  final String date;
  final String? imageUrl;
  final String? userId;
  final String userName;
  final String userEmail;
  final String userPhone;
  final String status;

  ItemModel({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    required this.location,
    required this.date,
    this.imageUrl,
    this.userId,
    required this.userName,
    required this.userEmail,
    required this.userPhone,
    this.status = 'active',
  });

  factory ItemModel.fromJson(Map<String, dynamic> json) {
    return ItemModel(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      type: json['type'] ?? '',
      location: json['location'] ?? '',
      date: json['date']?.toString() ?? '',
      imageUrl: json['image_url'] as String?,
      userId: json['user_id']?.toString(),
      userName: json['user_name']?.toString() ?? 'Unknown',
      userEmail: json['user_email']?.toString() ?? '',
      userPhone: json['user_phone']?.toString() ?? 'Not provided',
      status: json['status']?.toString() ?? 'active',
    );
  }

  Map<String, dynamic> toDetailMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'type': type,
      'location': location,
      'date': date,
      'image_url': imageUrl,
      'user_name': userName,
      'user_email': userEmail,
      'user_phone': userPhone,
      'user_id': userId,
      'status': status,
    };
  }
}
