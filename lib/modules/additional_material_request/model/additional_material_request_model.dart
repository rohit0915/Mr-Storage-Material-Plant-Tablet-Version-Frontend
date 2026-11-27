class MaterialInventoryItemModel {
  final String id;
  final String material;
  final String category;
  final String qnt;
  final String updated;
  bool isApproved;

  MaterialInventoryItemModel({
    required this.id,
    required this.material,
    required this.category,
    required this.qnt,
    required this.updated,
    this.isApproved = false,
  });
}

class AdditionalMaterialRequestedItem {
  final String name;
  final num quantity;
  final String unit;
  final String deliveryStatus;

  AdditionalMaterialRequestedItem({
    required this.name,
    required this.quantity,
    this.unit = '',
    this.deliveryStatus = 'pending',
  });

  factory AdditionalMaterialRequestedItem.fromJson(Map<String, dynamic> json) {
    return AdditionalMaterialRequestedItem(
      name: json['name']?.toString() ?? '',
      quantity: num.tryParse('${json['quantity'] ?? 0}') ?? 0,
      unit: json['unit']?.toString() ?? '',
      deliveryStatus: json['deliveryStatus']?.toString() ?? 'pending',
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'quantity': quantity,
        'unit': unit,
        'deliveryStatus': deliveryStatus,
      };
}

class AdditionalMaterialCustomerInfo {
  final String customerId;
  final String name;
  final String email;

  AdditionalMaterialCustomerInfo({
    this.customerId = '',
    this.name = '',
    this.email = '',
  });

  factory AdditionalMaterialCustomerInfo.fromJson(Map<String, dynamic> json) {
    return AdditionalMaterialCustomerInfo(
      customerId:
          json['customerId']?.toString() ?? json['_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'customerId': customerId,
        'name': name,
        'email': email,
      };
}

class AdditionalMaterialProjectInfo {
  final String leadId;
  final String projectName;
  final String jobId;

  AdditionalMaterialProjectInfo({
    this.leadId = '',
    this.projectName = '',
    this.jobId = '',
  });

  factory AdditionalMaterialProjectInfo.fromJson(Map<String, dynamic> json) {
    return AdditionalMaterialProjectInfo(
      leadId: json['leadId']?.toString() ?? json['_id']?.toString() ?? '',
      projectName: json['projectName']?.toString() ?? '',
      jobId: json['jobId']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'leadId': leadId,
        'projectName': projectName,
        'jobId': jobId,
      };
}

class AdditionalMaterialRequestModel {
  final String id;
  final String requestId;
  final String source;
  final AdditionalMaterialProjectInfo? project;
  final AdditionalMaterialCustomerInfo? requestedByCustomer;
  final List<AdditionalMaterialRequestedItem> requestedItems;
  final String status;
  final String priority;
  final String requestDate;

  AdditionalMaterialRequestModel({
    required this.id,
    required this.requestId,
    this.source = 'customer',
    this.project,
    this.requestedByCustomer,
    required this.requestedItems,
    this.status = 'pending',
    this.priority = 'medium',
    this.requestDate = '',
  });

  factory AdditionalMaterialRequestModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['requestedItems'] ?? json['items'];
    final itemsList = <AdditionalMaterialRequestedItem>[];
    if (rawItems is List) {
      for (final item in rawItems) {
        if (item is Map) {
          itemsList.add(AdditionalMaterialRequestedItem.fromJson(
              Map<String, dynamic>.from(item)));
        }
      }
    }

    return AdditionalMaterialRequestModel(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      requestId:
          json['requestId']?.toString() ?? json['orderId']?.toString() ?? '',
      source: json['source']?.toString() ?? 'customer',
      project: json['project'] is Map
          ? AdditionalMaterialProjectInfo.fromJson(
              Map<String, dynamic>.from(json['project']))
          : null,
      requestedByCustomer: json['requestedByCustomer'] is Map
          ? AdditionalMaterialCustomerInfo.fromJson(
              Map<String, dynamic>.from(json['requestedByCustomer']))
          : null,
      requestedItems: itemsList,
      status: json['status']?.toString() ?? 'pending',
      priority: json['priority']?.toString() ?? 'medium',
      requestDate: json['requestDate']?.toString() ??
          json['createdAt']?.toString() ??
          '',
    );
  }

  Map<String, dynamic> toJson() => {
        '_id': id,
        'requestId': requestId,
        'source': source,
        'project': project?.toJson(),
        'requestedByCustomer': requestedByCustomer?.toJson(),
        'requestedItems': requestedItems.map((e) => e.toJson()).toList(),
        'status': status,
        'priority': priority,
        'requestDate': requestDate,
      };
}

class AllOrderItemModel {
  final String orderId;
  final String totalLength;
  final int quantity;
  final String orderDate;
  final String requiredDate;
  final String status;
  final String priority;
  final String customerName;
  final List<AdditionalMaterialRequestedItem> items;
  final AdditionalMaterialRequestModel? rawRequest;

  AllOrderItemModel({
    required this.orderId,
    required this.totalLength,
    required this.quantity,
    required this.orderDate,
    required this.requiredDate,
    required this.status,
    this.priority = 'Medium',
    this.customerName = '',
    this.items = const [],
    this.rawRequest,
  });

  factory AllOrderItemModel.fromRequest(AdditionalMaterialRequestModel req) {
    int totalQty = 0;
    final itemSummaries = <String>[];
    for (final item in req.requestedItems) {
      totalQty += item.quantity.toInt();
      itemSummaries.add(
        item.unit.isNotEmpty
            ? '${item.name} (${item.quantity} ${item.unit})'
            : '${item.name} (${item.quantity})',
      );
    }

    final lengthStr = itemSummaries.isNotEmpty ? itemSummaries.join(', ') : '-';

    String dateStr = req.requestDate;
    if (dateStr.isNotEmpty) {
      try {
        final parsed = DateTime.parse(dateStr);
        dateStr =
            '${parsed.day.toString().padLeft(2, '0')}/${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
      } catch (_) {}
    }

    return AllOrderItemModel(
      orderId: req.requestId.isNotEmpty ? req.requestId : req.id,
      totalLength: lengthStr,
      quantity: totalQty,
      orderDate: dateStr,
      requiredDate: req.priority.toUpperCase(),
      status: req.status,
      priority: req.priority,
      customerName: req.requestedByCustomer?.name ?? '',
      items: req.requestedItems,
      rawRequest: req,
    );
  }

  factory AllOrderItemModel.fromJson(Map<String, dynamic> json) {
    return AllOrderItemModel(
      orderId: json['orderId'] ??
          json['order_id'] ??
          json['requestId'] ??
          json['id'] ??
          '',
      totalLength: json['totalLength'] ?? json['total_length'] ?? '',
      quantity: int.tryParse('${json['quantity'] ?? 0}') ?? 0,
      orderDate:
          json['orderDate'] ?? json['order_date'] ?? json['requestDate'] ?? '',
      requiredDate:
          json['requiredDate'] ?? json['required_date'] ?? json['priority'] ?? '',
      status: json['status'] ?? 'pending',
      priority: json['priority'] ?? 'Medium',
      customerName: json['customerName'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'totalLength': totalLength,
      'quantity': quantity,
      'orderDate': orderDate,
      'requiredDate': requiredDate,
      'status': status,
      'priority': priority,
      'customerName': customerName,
    };
  }
}

class MismatchItemDetail {
  final String itemId;
  final String partCode;
  final String description;
  final int expectedQty;
  final int receivedQty;
  final String status;
  final String length;
  final String deliveryId;
  final String deliveryDate;

  MismatchItemDetail({
    required this.itemId,
    this.partCode = '',
    this.description = '',
    this.expectedQty = 0,
    this.receivedQty = 0,
    this.status = 'Mismatch',
    this.length = '24 ft',
    this.deliveryId = 'DEL-001',
    this.deliveryDate = '12 April 2026',
  });

  String get displayName =>
      description.isNotEmpty ? description : (partCode.isNotEmpty ? partCode : 'Black 26 ga');

  factory MismatchItemDetail.fromJson(Map<String, dynamic> json) {
    return MismatchItemDetail(
      itemId: json['itemId']?.toString() ?? json['_id']?.toString() ?? '',
      partCode: json['partCode']?.toString() ?? json['coilType']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      expectedQty: int.tryParse(
              '${json['expectedQty'] ?? json['qty'] ?? json['quantity'] ?? 0}') ??
          0,
      receivedQty: int.tryParse(
              '${json['receivedQty'] ?? json['quantityReceived'] ?? 0}') ??
          0,
      status: json['status']?.toString() ?? 'Mismatch',
      length: json['length']?.toString() ?? '24 ft',
      deliveryId: json['deliveryId']?.toString() ?? 'DEL-001',
      deliveryDate: json['deliveryDate']?.toString() ?? '12 April 2026',
    );
  }

  Map<String, dynamic> toJson() => {
        'itemId': itemId,
        'partCode': partCode,
        'description': description,
        'expectedQty': expectedQty,
        'receivedQty': receivedQty,
        'status': status,
        'length': length,
        'deliveryId': deliveryId,
        'deliveryDate': deliveryDate,
      };
}

class MismatchPhoto {
  final String name;
  final String url;
  final String size;

  MismatchPhoto({this.name = '', required this.url, this.size = '15.2 MB'});

  factory MismatchPhoto.fromJson(Map<String, dynamic> json) {
    return MismatchPhoto(
      name: json['name']?.toString() ?? '',
      url: json['url']?.toString() ?? '',
      size: json['size']?.toString() ?? '15.2 MB',
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'url': url,
        'size': size,
      };
}

class MismatchReportedBy {
  final String id;
  final String name;
  final String email;

  MismatchReportedBy({this.id = '', this.name = '', this.email = ''});

  factory MismatchReportedBy.fromJson(Map<String, dynamic> json) {
    return MismatchReportedBy(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        '_id': id,
        'name': name,
        'email': email,
      };
}

class MismatchOrderItemModel {
  final String mismatchId;
  final String mismatchOrderId;
  final String status;
  final String reason;
  final String notes;
  final String actionNotes;
  final String bundleId;
  final String bundleNo;
  final List<MismatchItemDetail> items;
  final List<MismatchPhoto> photos;
  final MismatchReportedBy? reportedBy;
  final String createdAt;
  final String projectName;
  final String jobId;
  final String assignedEmployee;
  final String requiredDate;
  final String specialInstruction;
  final String subtotal;
  final String tax;

  MismatchOrderItemModel({
    required this.mismatchId,
    required this.mismatchOrderId,
    required this.status,
    this.reason = '',
    this.notes = '',
    this.actionNotes = '',
    this.bundleId = '',
    this.bundleNo = '',
    this.items = const [],
    this.photos = const [],
    this.reportedBy,
    this.createdAt = '',
    this.projectName = 'ABC Logistics Warehouse',
    this.jobId = 'PRJ-2026-014',
    this.assignedEmployee = 'John Doe',
    this.requiredDate = '25 May 2026, 10:30 AM',
    this.specialInstruction =
        'Please ensure the coils are packed with edge protectors and waterproof wrapping label each coil with heat number and project code.',
    this.subtotal = '\$16.800.00',
    this.tax = '\$1.680.00',
  });

  // Helpers for UI display
  String get orderId =>
      mismatchOrderId.isNotEmpty ? mismatchOrderId : mismatchId;

  String get materialName {
    if (items.isNotEmpty) {
      final first = items.first;
      final desc = first.displayName;
      if (items.length > 1) {
        return '$desc (+${items.length - 1} more)';
      }
      return desc;
    }
    return reason.isNotEmpty ? reason : 'Steel Panels';
  }

  int get quantity {
    if (items.isNotEmpty) {
      return items.fold<int>(0, (sum, item) => sum + item.expectedQty);
    }
    return 12;
  }

  int get receivedQuantity {
    if (items.isNotEmpty) {
      return items.fold<int>(0, (sum, item) => sum + item.receivedQty);
    }
    return 10;
  }

  int get quantityDifference {
    final diff = quantity - receivedQuantity;
    return diff >= 0 ? diff : 0;
  }

  String get orderDate {
    if (createdAt.isNotEmpty) {
      try {
        final parsed = DateTime.parse(createdAt);
        return '${parsed.day.toString().padLeft(2, '0')}/${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
      } catch (_) {}
    }
    return createdAt.isNotEmpty ? createdAt : '21/01/2024';
  }

  String get formattedDateTime {
    if (createdAt.isNotEmpty) {
      try {
        final parsed = DateTime.parse(createdAt);
        final months = [
          'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
          'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
        ];
        return '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}, 10:30 AM';
      } catch (_) {}
    }
    return '15 May 2026, 10:30 AM';
  }

  factory MismatchOrderItemModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final itemsList = <MismatchItemDetail>[];
    if (rawItems is List) {
      for (final item in rawItems) {
        if (item is Map) {
          itemsList.add(
              MismatchItemDetail.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    final rawPhotos = json['photos'];
    final photosList = <MismatchPhoto>[];
    if (rawPhotos is List) {
      for (final p in rawPhotos) {
        if (p is Map) {
          photosList
              .add(MismatchPhoto.fromJson(Map<String, dynamic>.from(p)));
        } else if (p is String) {
          photosList.add(MismatchPhoto(url: p));
        }
      }
    }

    final mId = json['mismatchId']?.toString() ??
        json['_id']?.toString() ??
        json['id']?.toString() ??
        '';
    final mOrderId = json['mismatchOrderId']?.toString() ??
        json['orderId']?.toString() ??
        json['order_id']?.toString() ??
        '';

    return MismatchOrderItemModel(
      mismatchId: mId,
      mismatchOrderId: mOrderId,
      status: json['status']?.toString() ?? 'Mismatch',
      reason: json['reason']?.toString() ?? '',
      notes: json['notes']?.toString() ?? '',
      actionNotes: json['actionNotes']?.toString() ?? '',
      bundleId: json['bundleId']?.toString() ?? '',
      bundleNo: json['bundleNo']?.toString() ?? '',
      items: itemsList.isNotEmpty
          ? itemsList
          : [
              MismatchItemDetail(
                itemId: '1',
                partCode: json['materialName']?.toString() ?? 'Black 26 ga',
                description: json['materialName']?.toString() ?? 'Black 26 ga',
                expectedQty: int.tryParse('${json['quantity'] ?? 30}') ?? 30,
                receivedQty:
                    int.tryParse('${json['receivedQuantity'] ?? 29}') ?? 29,
                length: '24 ft',
                deliveryId: 'DEL-001',
                deliveryDate: '12 April 2026',
              ),
            ],
      photos: photosList,
      reportedBy: json['reportedBy'] is Map
          ? MismatchReportedBy.fromJson(
              Map<String, dynamic>.from(json['reportedBy']))
          : null,
      createdAt: json['createdAt']?.toString() ??
          json['orderDate']?.toString() ??
          '',
      projectName: json['projectName']?.toString() ??
          json['project']?['projectName']?.toString() ??
          'ABC Logistics Warehouse',
      jobId: json['jobId']?.toString() ??
          json['project']?['jobId']?.toString() ??
          'PRJ-2026-014',
      assignedEmployee: json['assignedEmployee']?.toString() ??
          (json['reportedBy'] is Map ? json['reportedBy']['name'] : 'John Doe') ??
          'John Doe',
      requiredDate: json['requiredDate']?.toString() ?? '25 May 2026, 10:30 AM',
      specialInstruction: json['specialInstruction']?.toString() ??
          (json['notes']?.toString().isNotEmpty == true
              ? json['notes']!.toString()
              : (json['reason']?.toString().isNotEmpty == true
                  ? json['reason']!.toString()
                  : 'Please ensure the coils are packed with edge protectors and waterproof wrapping label each coil with heat number and project code.')),
      subtotal: json['subtotal']?.toString() ?? '\$16.800.00',
      tax: json['tax']?.toString() ?? '\$1.680.00',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'mismatchId': mismatchId,
      'mismatchOrderId': mismatchOrderId,
      'status': status,
      'reason': reason,
      'notes': notes,
      'actionNotes': actionNotes,
      'bundleId': bundleId,
      'bundleNo': bundleNo,
      'items': items.map((e) => e.toJson()).toList(),
      'photos': photos.map((e) => e.toJson()).toList(),
      'reportedBy': reportedBy?.toJson(),
      'createdAt': createdAt,
      'projectName': projectName,
      'jobId': jobId,
      'assignedEmployee': assignedEmployee,
      'requiredDate': requiredDate,
      'specialInstruction': specialInstruction,
      'subtotal': subtotal,
      'tax': tax,
    };
  }

  MismatchOrderItemModel copyWith({
    String? status,
    String? actionNotes,
    String? requiredDate,
    String? specialInstruction,
    List<MismatchItemDetail>? items,
  }) {
    return MismatchOrderItemModel(
      mismatchId: mismatchId,
      mismatchOrderId: mismatchOrderId,
      status: status ?? this.status,
      reason: reason,
      notes: notes,
      actionNotes: actionNotes ?? this.actionNotes,
      bundleId: bundleId,
      bundleNo: bundleNo,
      items: items ?? this.items,
      photos: photos,
      reportedBy: reportedBy,
      createdAt: createdAt,
      projectName: projectName,
      jobId: jobId,
      assignedEmployee: assignedEmployee,
      requiredDate: requiredDate ?? this.requiredDate,
      specialInstruction: specialInstruction ?? this.specialInstruction,
      subtotal: subtotal,
      tax: tax,
    );
  }
}
