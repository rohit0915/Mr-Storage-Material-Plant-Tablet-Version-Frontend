import 'package:get/get.dart';
import '../controller/carrier_details_controller.dart';
import '../repository/freight_carriers_repository.dart';
import '../../../app/network/api_client.dart';

class CarrierDetailsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<FreightCarriersRepository>(
      () => FreightCarriersRepository(apiClient: Get.find<ApiClient>()),
      fenix: true,
    );
    Get.lazyPut<CarrierDetailsController>(
      () => CarrierDetailsController(
        repository: Get.find<FreightCarriersRepository>(),
      ),
    );
  }
}
