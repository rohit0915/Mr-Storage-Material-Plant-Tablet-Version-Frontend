class DrawingItemModel {
  final String id;
  final String title;
  final String size;
  final String status; // 'Pending Review', 'Approved', 'Revision Required'
  final String type; // 'drawing' or 'photo'
  final String uploadedBy;
  final String location;
  final String date;
  final String pebCode;
  final String fileUrl;

  DrawingItemModel({
    required this.id,
    required this.title,
    required this.size,
    required this.status,
    required this.type,
    this.uploadedBy = '—',
    this.location = '—',
    this.date = '—',
    this.pebCode = '—',
    this.fileUrl = '',
  });

  DrawingItemModel copyWith({
    String? id,
    String? title,
    String? size,
    String? status,
    String? type,
    String? uploadedBy,
    String? location,
    String? date,
    String? pebCode,
    String? fileUrl,
  }) {
    return DrawingItemModel(
      id: id ?? this.id,
      title: title ?? this.title,
      size: size ?? this.size,
      status: status ?? this.status,
      type: type ?? this.type,
      uploadedBy: uploadedBy ?? this.uploadedBy,
      location: location ?? this.location,
      date: date ?? this.date,
      pebCode: pebCode ?? this.pebCode,
      fileUrl: fileUrl ?? this.fileUrl,
    );
  }
}
