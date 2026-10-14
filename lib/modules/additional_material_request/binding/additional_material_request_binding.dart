import 'package:get/get.dart';
import '../../../app/network/api_client.dart';
import '../controller/additional_material_request_controller.dart';
import '../repository/additional_material_request_repository.dart';

class AdditionalMaterialRequestBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<AdditionalMaterialRequestRepository>()) {
      Get.lazyPut<AdditionalMaterialRequestRepository>(
        () => AdditionalMaterialRequestRepository(
          apiClient: Get.find<ApiClient>(),
        ),
      );
    }
    Get.lazyPut<AdditionalMaterialRequestController>(
      () => AdditionalMaterialRequestController(
        repository: Get.find<AdditionalMaterialRequestRepository>(),
      ),
    );
  }
}
