import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/utils/app_colors.dart';
import '../../../app/widgets/app_back_button.dart';
import '../../../app/widgets/common_loader.dart';
import '../../../app/widgets/common_pagination.dart';
import '../../home/widgets/app_drawer.dart';
import '../../home/widgets/dashboard_app_bar.dart';
import '../controller/notification_history_controller.dart';
import '../model/notification_history_model.dart';

class NotificationHistoryView extends GetView<NotificationHistoryController> {
  const NotificationHistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            const DashboardAppBar(),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const CommonLoader();
                }

                if (controller.errorMessage.value.isNotEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(controller.errorMessage.value),
                        TextButton(
                          onPressed: controller.loadNotificationsData,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Section
                      Builder(builder: (context) {
                        final bool showBack = AppBackButton.shouldShow(context);
                        return Row(
                          children: [
                            if (showBack) ...[
                              const AppBackButton(),
                              const SizedBox(width: 16),
                            ],
                            Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Notifications',
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                SizedBox(height: 6),
                                Text(
                                  'Stay updated with project changes, approvals, drawings, dispatches, billings, and communication.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }),
                    const SizedBox(height: 24),

                      // 4 Summary Metric Cards Row
                      _buildSummaryStatsRow(),
                      const SizedBox(height: 24),

                      // Filter Chips Bar Card
                      Obx(
                        () => TextButton(
                          onPressed: controller.actionLoading.value
                              ? null
                              : controller.markAllRead,
                          child: const Text('Mark all as read'),
                        ),
                      ),
                      _buildFilterChipsCard(),
                      const SizedBox(height: 20),

                      // Notifications List Card
                      _buildNotificationsCard(),
                      Obx(
                        () => CommonPaginationFooter(
                          currentPage: controller.currentPage.value,
                          totalPages: controller.totalPages,
                          rowsPerPage: 20,
                          totalEntries: controller.total.value,
                          onPageChanged: controller.changePage,
                        ),
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryStatsRow() {
    return Row(
      children: controller.summaryStats.map((stat) {
        return Expanded(
          child: Container(
            margin: const EdgeInsets.only(right: 14),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            decoration: BoxDecoration(
              color: stat.themeColor,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: stat.themeColor.withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stat.label,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      stat.value,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(stat.icon, size: 22, color: stat.themeColor),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildFilterChipsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const Text(
            'Filter by:',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Obx(() {
              final activeFilter = controller.selectedFilter.value;
              return Wrap(
                spacing: 12,
                runSpacing: 8,
                children: controller.filterChips.map((chipLabel) {
                  final isSelected = activeFilter == chipLabel;
                  final displayLabel = chipLabel
                      .split('_')
                      .map(
                        (word) => word.isEmpty
                            ? ''
                            : '${word[0].toUpperCase()}${word.substring(1)}',
                      )
                      .join(' ');
                  
                  // Extract counts from summary stats
                  int? countBadge;
                  if (chipLabel == 'Unread') {
                    final stat = controller.summaryStats.firstWhereOrNull((s) => s.label == 'Unread');
                    if (stat != null) countBadge = int.tryParse(stat.value);
                  } else if (chipLabel == 'High Priority') {
                    final stat = controller.summaryStats.firstWhereOrNull((s) => s.label == 'High Priority');
                    if (stat != null) countBadge = int.tryParse(stat.value);
                  }

                  return InkWell(
                    onTap: () => controller.selectFilter(chipLabel),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF2563EB)
                            : (chipLabel == 'Unread' || chipLabel == 'High Priority' ? Colors.white : const Color(0xFFF1F5F9)),
                        borderRadius: BorderRadius.circular(20), // More rounded pill
                        border: (chipLabel == 'Unread' || chipLabel == 'High Priority') && !isSelected ? Border.all(color: const Color(0xFFE2E8F0)) : null,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            displayLabel,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: isSelected
                                  ? Colors.white
                                  : const Color(0xFF64748B),
                            ),
                          ),
                          if (countBadge != null && countBadge > 0) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: isSelected 
                                  ? Colors.white 
                                  : (chipLabel == 'Unread' ? const Color(0xFF22C55E) : const Color(0xFFF59E0B)),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '$countBadge',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected 
                                    ? const Color(0xFF2563EB) 
                                    : Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationsCard() {
    return Obx(() {
      final items = controller.filteredNotifications;

      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: items.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(40.0),
                child: Center(
                  child: Text(
                    'No notifications found',
                    style: TextStyle(fontSize: 14, color: AppColors.textHint),
                  ),
                ),
              )
            : ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                separatorBuilder: (context, index) =>
                    const Divider(height: 1, color: AppColors.divider),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return _buildNotificationItemRow(item);
                },
              ),
      );
    });
  }

  Widget _buildNotificationItemRow(NotificationItemModel item) {
    return InkWell(
      onTap: () => controller.openNotification(item),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (item.isUnread)
              IconButton(
                tooltip: 'Mark as read',
                onPressed: controller.actionLoading.value
                    ? null
                    : () => controller.markRead(item.id),
                icon: const Icon(Icons.done_all),
              ),
            IconButton(
              tooltip: 'Delete notification',
              onPressed: controller.actionLoading.value
                  ? null
                  : () => controller.deleteNotification(item.id),
              icon: const Icon(Icons.delete_outline),
            ),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: item.iconBgColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(item.icon, color: item.iconFgColor, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.description,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    item.time,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textHint,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
