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

class AllOrderItemModel {
  final String orderId;
  final String totalLength;
  final int quantity;
  final String orderDate;
  final String requiredDate;
  final String status;

  AllOrderItemModel({
    required this.orderId,
    required this.totalLength,
    required this.quantity,
    required this.orderDate,
    required this.requiredDate,
    required this.status,
  });

  factory AllOrderItemModel.fromJson(Map<String, dynamic> json) {
    return AllOrderItemModel(
      orderId: json['orderId'] ?? json['order_id'] ?? json['id'] ?? '',
      totalLength: json['totalLength'] ?? json['total_length'] ?? '',
      quantity: int.tryParse('${json['quantity'] ?? 0}') ?? 0,
      orderDate: json['orderDate'] ?? json['order_date'] ?? '',
      requiredDate: json['requiredDate'] ?? json['required_date'] ?? '',
      status: json['status'] ?? 'New',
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
    };
  }
}

class MismatchOrderItemModel {
  final String orderId;
  final String materialName;
  final int quantity;
  final int receivedQuantity;
  final int quantityDifference;
  final String orderDate;
  final String status;

  MismatchOrderItemModel({
    required this.orderId,
    required this.materialName,
    required this.quantity,
    required this.receivedQuantity,
    required this.quantityDifference,
    required this.orderDate,
    required this.status,
  });

  factory MismatchOrderItemModel.fromJson(Map<String, dynamic> json) {
    return MismatchOrderItemModel(
      orderId: json['orderId'] ?? json['order_id'] ?? json['id'] ?? '',
      materialName: json['materialName'] ?? json['material_name'] ?? '',
      quantity: int.tryParse('${json['quantity'] ?? 0}') ?? 0,
      receivedQuantity: int.tryParse('${json['receivedQuantity'] ?? json['received_quantity'] ?? 0}') ?? 0,
      quantityDifference: int.tryParse('${json['quantityDifference'] ?? json['quantity_difference'] ?? 0}') ?? 0,
      orderDate: json['orderDate'] ?? json['order_date'] ?? '',
      status: json['status'] ?? 'Mismatch',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'materialName': materialName,
      'quantity': quantity,
      'receivedQuantity': receivedQuantity,
      'quantityDifference': quantityDifference,
      'orderDate': orderDate,
      'status': status,
    };
  }
}
