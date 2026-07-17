import 'package:cloud_firestore/cloud_firestore.dart';

class Document {
  final String id;
  final String name;
  final String type;
  final String fileUrl;
  final String filePath;
  final int fileSize;
  final DateTime uploadDate;
  final String uploadedBy;
  final String propertyId;
  final String? rentalAgreementId;
  final String category; // 'contract', 'passport', 'utility_bill', 'other'
  final String status; // 'active', 'archived'
  final String? description;

  Document({
    required this.id,
    required this.name,
    required this.type,
    required this.fileUrl,
    required this.filePath,
    required this.fileSize,
    required this.uploadDate,
    required this.uploadedBy,
    required this.propertyId,
    this.rentalAgreementId,
    required this.category,
    required this.status,
    this.description,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'fileUrl': fileUrl,
      'filePath': filePath,
      'fileSize': fileSize,
      'uploadDate': Timestamp.fromDate(uploadDate),
      'uploadedBy': uploadedBy,
      'propertyId': propertyId,
      'rentalAgreementId': rentalAgreementId,
      'category': category,
      'status': status,
      'description': description,
    };
  }

  factory Document.fromMap(Map<String, dynamic> map) {
    return Document(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      type: map['type'] ?? '',
      fileUrl: map['fileUrl'] ?? '',
      filePath: map['filePath'] ?? '',
      fileSize: (map['fileSize'] ?? 0).toInt(),
      uploadDate: (map['uploadDate'] as Timestamp).toDate(),
      uploadedBy: map['uploadedBy'] ?? '',
      propertyId: map['propertyId'] ?? '',
      rentalAgreementId: map['rentalAgreementId'],
      category: map['category'] ?? 'other',
      status: map['status'] ?? 'active',
      description: map['description'],
    );
  }

  String get fileSizeFormatted {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1048576) return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    return '${(fileSize / 1048576).toStringAsFixed(1)} MB';
  }

  bool get isImage => type.contains('image');
  bool get isPdf => type.contains('pdf');
  bool get isContract => category == 'contract';
}

class DocumentTemplate {
  final String id;
  final String name;
  final String content;
  final String type; // 'rental_agreement', 'act', 'invoice'
  final DateTime createdAt;
  final DateTime? updatedAt;

  DocumentTemplate({
    required this.id,
    required this.name,
    required this.content,
    required this.type,
    required this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'content': content,
      'type': type,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  factory DocumentTemplate.fromMap(Map<String, dynamic> map) {
    return DocumentTemplate(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      content: map['content'] ?? '',
      type: map['type'] ?? '',
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      updatedAt: map['updatedAt'] != null
          ? (map['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }
}
