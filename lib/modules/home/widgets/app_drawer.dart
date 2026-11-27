import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/network/api_client.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/utils/app_icons.dart';
import '../../../app/utils/app_logger.dart';
import '../../../app/walkthrough/walkthrough_manager.dart';
import '../../../app/walkthrough/walkthrough_keys.dart';
import '../controller/home_controller.dart';
import '../repository/home_repository.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key, this.isWalkthroughHost = false});

  final bool isWalkthroughHost;

  HomeController get _controller {
    if (Get.isRegistered<HomeController>()) {
      return Get.find<HomeController>();
    }
    final repo = Get.isRegistered<HomeRepository>()
        ? Get.find<HomeRepository>()
        : HomeRepository(apiClient: Get.find<ApiClient>());
    return Get.put(HomeController(repository: repo));
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: 280,
      backgroundColor: Colors.transparent,
      elevation: 16,
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF1E40AF),
          borderRadius: BorderRadius.only(
            topRight: Radius.circular(16),
            bottomRight: Radius.circular(16),
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 14.0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.precision_manufacturing_outlined,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'STEEL BUILDING',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                            ),
                            Text(
                              'DEPOT',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.white70,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 22,
                      ),
                      onPressed: () => Get.back(),
                    ),
                  ],
                ),
              ),
              const Divider(color: Colors.white24, height: 1),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14.0,
                    vertical: 12.0,
                  ),
                  physics: const BouncingScrollPhysics(),
                  child: Obx(() {
                    final activeItem = _controller.selectedDrawerItem.value;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildDrawerWalkthroughCard(context),
                        const SizedBox(height: 10),
                        _buildNavItem(
                          'Dashboard',
                          AppIcons.dashboard,
                          activeItem,
                          key: isWalkthroughHost ? WalkthroughKeys.drawerDashboard : null,
                        ),
                        const SizedBox(height: 6),
                        _buildNavItem(
                          'Projects',
                          AppIcons.project,
                          activeItem,
                          key: isWalkthroughHost ? WalkthroughKeys.drawerProjects : null,
                        ),
                        const SizedBox(height: 16),
                        _buildSectionHeader(
                          'Load Planning',
                          key: isWalkthroughHost ? WalkthroughKeys.drawerHeaderLoadPlanning : null,
                        ),
                        const SizedBox(height: 8),
                        _buildNavItem(
                          'Uploaded BOM Files',
                          AppIcons.uploadBomFiles,
                          activeItem,
                          key: isWalkthroughHost ? WalkthroughKeys.drawerUploadedBomFiles : null,
                        ),
                        const SizedBox(height: 6),
                        _buildNavItem(
                          'Shipper Quotations',
                          AppIcons.shipperQuotations,
                          activeItem,
                          key: isWalkthroughHost ? WalkthroughKeys.drawerShipperQuotations : null,
                        ),
                        const SizedBox(height: 6),
                        _buildNavItem(
                          'Load Planning',
                          AppIcons.loadPlanning,
                          activeItem,
                          key: isWalkthroughHost ? WalkthroughKeys.drawerLoadPlanning : null,
                        ),
                        const SizedBox(height: 6),
                        _buildNavItem(
                          'Packing List',
                          AppIcons.packingList,
                          activeItem,
                          key: isWalkthroughHost ? WalkthroughKeys.drawerPackingList : null,
                        ),
                        const SizedBox(height: 6),
                        _buildNavItem(
                          'QR Labels',
                          AppIcons.qeLabels,
                          activeItem,
                          key: isWalkthroughHost ? WalkthroughKeys.drawerQrLabels : null,
                        ),
                        const SizedBox(height: 16),
                        _buildSectionHeader(
                          'Delivery',
                          key: isWalkthroughHost ? WalkthroughKeys.drawerHeaderDelivery : null,
                        ),
                        const SizedBox(height: 8),
                        _buildNavItem(
                          'Freight Loads',
                          AppIcons.freightLoads,
                          activeItem,
                          key: isWalkthroughHost ? WalkthroughKeys.drawerFreightLoads : null,
                        ),
                        const SizedBox(height: 6),
                        _buildNavItem(
                          'Awarded Loads',
                          AppIcons.awardedLoads,
                          activeItem,
                          key: isWalkthroughHost ? WalkthroughKeys.drawerAwardedLoads : null,
                        ),
                        const SizedBox(height: 6),
                        _buildNavItem(
                          'Deliveries Calendar',
                          AppIcons.deliveriesCalendar,
                          activeItem,
                          key: isWalkthroughHost ? WalkthroughKeys.drawerDeliveriesCalendar : null,
                        ),
                        const SizedBox(height: 6),
                        _buildNavItem(
                          'All Deliveries',
                          AppIcons.allDeliveries,
                          activeItem,
                          key: isWalkthroughHost ? WalkthroughKeys.drawerAllDeliveries : null,
                        ),
                        const SizedBox(height: 6),
                        _buildNavItem(
                          'Notification Details',
                          AppIcons.notificationDetails,
                          activeItem,
                          key: isWalkthroughHost ? WalkthroughKeys.drawerNotificationDetails : null,
                        ),
                        const SizedBox(height: 16),
                        _buildSectionHeader(
                          'Costings',
                          key: isWalkthroughHost ? WalkthroughKeys.drawerHeaderCostings : null,
                        ),
                        const SizedBox(height: 8),
                        _buildNavItem(
                          'Costings',
                          AppIcons.costings,
                          activeItem,
                          key: isWalkthroughHost ? WalkthroughKeys.drawerCostings : null,
                        ),

                        const SizedBox(height: 16),
                        _buildSectionHeader(
                          'Logistics',
                          key: isWalkthroughHost ? WalkthroughKeys.drawerHeaderLogistics : null,
                        ),
                        const SizedBox(height: 8),
                        _buildNavItem(
                          'Shippers',
                          AppIcons.shippers,
                          activeItem,
                          key: isWalkthroughHost ? WalkthroughKeys.drawerShippers : null,
                        ),
                        const SizedBox(height: 6),
                        _buildNavItem(
                          'Freight Carriers',
                          AppIcons.freightCarriers,
                          activeItem,
                          key: isWalkthroughHost ? WalkthroughKeys.drawerFreightCarriers : null,
                        ),
                        const SizedBox(height: 16),
                        const Divider(color: Colors.white24, height: 1),
                        const SizedBox(height: 12),
                        _buildNavItem(
                          'Communication',
                          AppIcons.communication,
                          activeItem,
                          key: isWalkthroughHost ? WalkthroughKeys.drawerCommunication : null,
                        ),
                        const SizedBox(height: 6),
                        _buildNavItem(
                          'Notifications',
                          AppIcons.notification,
                          activeItem,
                          key: isWalkthroughHost ? WalkthroughKeys.drawerNotifications : null,
                        ),
                        const SizedBox(height: 16),
                      ],
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, {Key? key}) {
    return Padding(
      key: key,
      padding: const EdgeInsets.only(left: 6.0, top: 4.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.white70,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _buildNavItem(String title, String iconAsset, String activeItem, {Key? key}) {
    final isSelected = activeItem == title;

    return Material(
      key: key,
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          _controller.selectedDrawerItem.value = title;
          Get.back();
          const drawerArgs = {'fromDrawer': true};
          if (title == 'Dashboard' && Get.currentRoute != AppRoutes.home) {
            Get.offAllNamed(AppRoutes.home, arguments: drawerArgs);
          } else if (title == 'Projects' &&
              Get.currentRoute != AppRoutes.projects) {
            Get.offAllNamed(AppRoutes.projects, arguments: drawerArgs);
          } else if (title == 'All Deliveries' &&
              Get.currentRoute != AppRoutes.allDeliveries) {
            Get.offAllNamed(AppRoutes.allDeliveries, arguments: drawerArgs);
          } else if ((title == 'Deliveries Calendar' ||
                  title == 'Delivery Calendar') &&
              Get.currentRoute != AppRoutes.deliveryCalendar) {
            Get.offAllNamed(AppRoutes.deliveryCalendar, arguments: drawerArgs);
          } else if (title == 'Shipper Quotations' &&
              Get.currentRoute != AppRoutes.shipperFiles) {
            Get.offAllNamed(AppRoutes.shipperFiles, arguments: drawerArgs);
          } else if (title == 'Shippers' &&
              Get.currentRoute != AppRoutes.shippersList) {
            Get.offAllNamed(AppRoutes.shippersList, arguments: drawerArgs);
          } else if (title == 'Uploaded BOM Files' &&
              Get.currentRoute != AppRoutes.uploadedBomFiles) {
            Get.offAllNamed(AppRoutes.uploadedBomFiles, arguments: drawerArgs);
          } else if (title == 'Load Planning' &&
              Get.currentRoute != AppRoutes.loadPlanning) {
            Get.offAllNamed(AppRoutes.loadPlanning, arguments: drawerArgs);
          } else if (title == 'Packing List' &&
              Get.currentRoute != AppRoutes.packingList) {
            Get.offAllNamed(AppRoutes.packingList, arguments: drawerArgs);
          } else if (title == 'QR Labels' &&
              Get.currentRoute != AppRoutes.qrLabels) {
            Get.offAllNamed(AppRoutes.qrLabels, arguments: drawerArgs);
          } else if (title == 'Freight Loads' &&
              Get.currentRoute != AppRoutes.freightLoads) {
            Get.offAllNamed(AppRoutes.freightLoads, arguments: drawerArgs);
          } else if (title == 'Awarded Loads' &&
              Get.currentRoute != AppRoutes.awardedLoads) {
            Get.offAllNamed(AppRoutes.awardedLoads, arguments: drawerArgs);
          } else if (title == 'Notification Details' ||
              title == 'Notification History') {
            if (Get.currentRoute != AppRoutes.deliveryNotificationHistory) {
              Get.offAllNamed(AppRoutes.deliveryNotificationHistory,
                  arguments: drawerArgs);
            }
          } else if (title == 'Notifications' &&
              Get.currentRoute != AppRoutes.notificationHistory) {
            Get.offAllNamed(AppRoutes.notificationHistory,
                arguments: drawerArgs);
          } else if (title == 'Costings' &&
              Get.currentRoute != AppRoutes.itemCostList) {
            Get.offAllNamed(AppRoutes.itemCostList, arguments: drawerArgs);
          } else if (title == 'Freight Carriers' &&
              Get.currentRoute != AppRoutes.freightCarriers) {
            Get.offAllNamed(AppRoutes.freightCarriers, arguments: drawerArgs);
          } else if (title == 'Communication' &&
              Get.currentRoute != AppRoutes.chat) {
            AppLogger.info(
                '[DirectChat] AppDrawer "Communication" menu clicked -> Navigating to ${AppRoutes.chat}');
            Get.offAllNamed(AppRoutes.chat, arguments: drawerArgs);
          }
        },
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF2563EB)
                : const Color(0xFF1D4ED8).withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(10),
            border: isSelected
                ? Border.all(
                    color: Colors.white.withValues(alpha: 0.4),
                    width: 1,
                  )
                : null,
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: Image.asset(
                  iconAsset,
                  color: isSelected
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.85),
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerWalkthroughCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.28),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.explore_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Application Walkthrough',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Learn plant manufacturing, load planning, shipments, and logistics.',
            style: TextStyle(
              color: Color(0xFFDBEAFE),
              fontSize: 11.5,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: () {
                Get.back();
                WalkthroughManager.instance.showWelcomeDialog(context);
              },
              borderRadius: BorderRadius.circular(8),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 7.5),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.play_arrow_rounded,
                      size: 16,
                      color: Color(0xFF1E40AF),
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Start Tour',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E40AF),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

}
