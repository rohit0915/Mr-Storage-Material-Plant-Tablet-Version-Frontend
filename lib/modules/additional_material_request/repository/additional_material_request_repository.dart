import '../../../app/network/api_client.dart';
import '../model/additional_material_request_model.dart';

class AdditionalMaterialRequestRepository {
  final ApiClient apiClient;

  AdditionalMaterialRequestRepository({required this.apiClient});

  Future<List<AllOrderItemModel>> fetchAllOrders({String? projectId}) async {
    try {
      // Prepared for future API integration
      // final response = await apiClient.get(...);
      // return parse(response);
    } catch (_) {}

    // Mock data matching reference UI design in Figma
    return [
      AllOrderItemModel(
        orderId: 'CO-ORD-876',
        totalLength: '300 ft',
        quantity: 300,
        orderDate: '21/01/2024',
        requiredDate: '25/01/2024',
        status: 'New',
      ),
      AllOrderItemModel(
        orderId: 'CO-ORD-876',
        totalLength: '300 ft',
        quantity: 300,
        orderDate: '21/01/2024',
        requiredDate: '25/01/2024',
        status: 'Quotation Sent',
      ),
      AllOrderItemModel(
        orderId: 'CO-ORD-876',
        totalLength: '200 ft',
        quantity: 250,
        orderDate: '14/01/2024',
        requiredDate: '15/01/2024',
        status: 'Pending Delivery',
      ),
      AllOrderItemModel(
        orderId: 'CO-ORD-876',
        totalLength: '400 ft',
        quantity: 250,
        orderDate: '20/02/2024',
        requiredDate: '22/02/2024',
        status: 'Delivered',
      ),
    ];
  }

  Future<List<MismatchOrderItemModel>> fetchMismatchOrders({String? projectId}) async {
    try {
      // Prepared for future API integration
    } catch (_) {}

    // Mock data matching reference UI design in Figma
    return [
      MismatchOrderItemModel(
        orderId: 'CO-ORD-876',
        materialName: 'Steel Panels',
        quantity: 12,
        receivedQuantity: 10,
        quantityDifference: 2,
        orderDate: '21/01/2024',
        status: 'Mismatch',
      ),
      MismatchOrderItemModel(
        orderId: 'CO-ORD-876',
        materialName: 'Steel Panels',
        quantity: 11,
        receivedQuantity: 10,
        quantityDifference: 1,
        orderDate: '21/01/2024',
        status: 'Mismatch',
      ),
    ];
  }
}
