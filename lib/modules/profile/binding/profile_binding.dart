import 'package:get/get.dart';
import '../controller/profile_controller.dart';
import '../../../app/repositories/workflow_repository.dart';

class ProfileBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ProfileController(repository: WorkflowRepository(apiClient: Get.find())));
  }
}
