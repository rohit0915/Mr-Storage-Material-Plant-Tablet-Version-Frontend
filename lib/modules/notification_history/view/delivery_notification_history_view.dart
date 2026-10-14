import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import '../../../app/utils/app_colors.dart';
import '../../../app/widgets/common_pagination.dart';
import '../../home/widgets/app_drawer.dart';
import '../../home/widgets/dashboard_app_bar.dart';
import '../controller/delivery_notification_history_controller.dart';
import 'package:intl/intl.dart';

class DeliveryNotificationHistoryView
    extends GetView<DeliveryNotificationHistoryController> {
  const DeliveryNotificationHistoryView({super.key});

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
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Notification History',
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF1E293B),
                                  ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Track all delivery notifications and reminders',
                              style: TextStyle(
                                fontSize: 14,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                        ElevatedButton(
                          onPressed: controller.export,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4338CA),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text(
                            'Export',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Obx(
                      () => Row(
                        children: [
                          _buildStatCard(
                            'Total Sent',
                            '${controller.stats['total'] ?? 0}',
                            Colors.blue,
                            Icons.notifications_none_outlined,
                          ),
                          const SizedBox(width: 16),
                          _buildStatCard(
                            'Delivered',
                            '${controller.stats['delivered'] ?? 0}',
                            Colors.green,
                            Icons.check_circle_outline,
                          ),
                          const SizedBox(width: 16),
                          _buildStatCard(
                            'Pending',
                            '${controller.stats['pending'] ?? 0}',
                            Colors.orange,
                            Icons.access_time,
                          ),
                          const SizedBox(width: 16),
                          _buildStatCard(
                            'Failed',
                            '${controller.stats['failed'] ?? 0}',
                            Colors.red,
                            Icons.cancel_outlined,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              onChanged: (value) =>
                                  controller.search.value = value,
                              decoration: InputDecoration(
                                hintText: 'Search notifications...',
                                prefixIcon: const Icon(
                                  Icons.search,
                                  color: Color(0xFF94A3B8),
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide.none,
                                ),
                                filled: true,
                                fillColor: const Color(0xFFF8FAFC),
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 0,
                                  horizontal: 16,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          ElevatedButton.icon(
                            onPressed: () => _showFilterDialog(context),
                            icon: const Icon(Icons.filter_list, size: 18),
                            label: Obx(() {
                              final hasActive = controller.status.value.isNotEmpty ||
                                  controller.channel.value.isNotEmpty ||
                                  controller.month.value != null;
                              return Text(hasActive ? 'Filter (Active)' : 'Filter');
                            }),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF4F46E5),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Obx(() {
                        if (controller.loading.value) {
                          return _buildShimmerTable();
                        }
                        if (controller.error.value.isNotEmpty) {
                          return Padding(
                            padding: const EdgeInsets.all(40.0),
                            child: Column(
                              children: [
                                Text(
                                  controller.error.value,
                                  style: const TextStyle(color: Colors.red),
                                ),
                                const SizedBox(height: 16),
                                TextButton(
                                  onPressed: controller.load,
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          );
                        }
                        if (controller.rows.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.all(40.0),
                            child: Center(
                              child: Text(
                                'No delivery notifications found.',
                                style: TextStyle(color: Color(0xFF64748B)),
                              ),
                            ),
                          );
                        }
                        return Column(
                          children: [
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: DataTable(
                                border: TableBorder.all(
                                  color: const Color(0xFFE2E8F0),
                                  width: 1,
                                ),
                                headingRowColor:
                                    WidgetStateProperty.resolveWith(
                                      (states) => const Color(0xFFF8FAFC),
                                    ),
                                dataRowMinHeight: 72,
                                dataRowMaxHeight: 72,
                                horizontalMargin: 24,
                                columns:
                                    [
                                          'NOTIFICATION',
                                          'CHANNEL',
                                          'DELIVERY',
                                          'RECIPIENT',
                                          'DELIVERY STATUS',
                                          'RECIPIENT TYPE',
                                          'SENT DATE',
                                          'RESEND',
                                        ]
                                        .map(
                                          (label) => DataColumn(
                                            label: Text(
                                              label,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF64748B),
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(),
                                rows: controller.rows.map((row) {
                                  return DataRow(
                                    cells: [
                                      DataCell(
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              '${row['notificationType'] ?? '—'}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF1E293B),
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              _formatNotificationNumber(row),
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Color(0xFF94A3B8),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      DataCell(
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(6),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFEFF6FF),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Icon(
                                                row['channel']
                                                            ?.toString()
                                                            .toLowerCase() ==
                                                        'email'
                                                    ? Icons.email_outlined
                                                    : Icons.chat_bubble_outline,
                                                size: 16,
                                                color: const Color(0xFF3B82F6),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              '${row['channel'] ?? '—'}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      DataCell(
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              '${row['deliveryNumber'] ?? '—'}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF1E293B),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${row['project'] ?? '—'}',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Color(0xFF64748B),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            const Text(
                                              'framing, panels, mixed',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Color(0xFF94A3B8),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      DataCell(
                                        Row(
                                          children: [
                                            Container(
                                              width: 28,
                                              height: 28,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFF3E8FF),
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                              ),
                                              alignment: Alignment.center,
                                              child: const Icon(
                                                Icons.person_outline,
                                                size: 16,
                                                color: Color(0xFFA855F7),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Text(
                                                  '${row['recipient'] ?? '—'}',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w600,
                                                    color: Color(0xFF1E293B),
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  '${row['recipientContact'] ?? '—'}',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: Color(0xFF64748B),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      DataCell(
                                        _buildStatusBadge(
                                          '${row['status'] ?? '—'}',
                                        ),
                                      ),
                                      DataCell(
                                        Text(
                                          row['recipientType'] ??
                                              (row['channel']
                                                          ?.toString()
                                                          .toLowerCase() ==
                                                      'email'
                                                  ? 'Customer'
                                                  : 'Internal Staff'),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w500,
                                            color: Color(0xFF334155),
                                          ),
                                        ),
                                      ),
                                      DataCell(
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              _formatDate(row['sentAt']),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w500,
                                                color: Color(0xFF334155),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              _formatTime(row['sentAt']),
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Color(0xFF94A3B8),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      DataCell(
                                        Obx(() {
                                          final rowKey = controller.rowKey(row);
                                          final isResending = controller.resendingId.value.isNotEmpty &&
                                              controller.resendingId.value == rowKey;
                                          return ElevatedButton.icon(
                                            onPressed: isResending
                                                ? null
                                                : () => controller.resendNotification(row),
                                            icon: isResending
                                                ? const SizedBox(
                                                    width: 14,
                                                    height: 14,
                                                    child: CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color: Colors.white,
                                                    ),
                                                  )
                                                : const Icon(
                                                    Icons.refresh,
                                                    size: 16,
                                                  ),
                                            label: Text(isResending ? 'Sending...' : 'Resend'),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: const Color(
                                                0xFF4F46E5,
                                              ),
                                              foregroundColor: Colors.white,
                                              disabledBackgroundColor: const Color(0xFF818CF8),
                                              disabledForegroundColor: Colors.white70,
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 16,
                                                vertical: 8,
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                            ),
                                          );
                                        }),
                                      ),
                                    ],
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                    const SizedBox(height: 16),
                    Obx(
                      () => CommonPaginationFooter(
                        currentPage: controller.page.value,
                        totalPages: controller.pages,
                        rowsPerPage: 20,
                        totalEntries: controller.total.value,
                        onPageChanged: controller.changePage,
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    Color color,
    IconData icon,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 22),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerTable() {
    final baseColor = Colors.grey.shade200;
    final highlightColor = Colors.grey.shade50;
    return Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlightColor,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: List.generate(6, (index) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 140,
                    height: 18,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Container(
                    width: 70,
                    height: 18,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: Container(
                      height: 18,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Container(
                    width: 100,
                    height: 18,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Container(
                    width: 84,
                    height: 32,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }

  String _formatNotificationNumber(Map<String, dynamic> row) {
    if (row['notificationNumber'] != null && row['notificationNumber'].toString().isNotEmpty) {
      return row['notificationNumber'].toString();
    }
    if (row['code'] != null && row['code'].toString().isNotEmpty) {
      return row['code'].toString();
    }
    if (row['deliveryNumber'] != null && row['deliveryNumber'].toString().isNotEmpty) {
      return 'DEL-${row['deliveryNumber']}';
    }
    final rawId = (row['id'] ?? row['_id'] ?? '').toString();
    if (rawId.isNotEmpty && rawId != '0' && rawId != 'null') {
      if (rawId.length >= 6) {
        return 'NOT-${rawId.substring(rawId.length - 4).toUpperCase()}';
      }
      return 'NOT-${rawId.padLeft(3, '0')}';
    }
    return 'NOT-REF';
  }

  Widget _buildStatusBadge(String status) {
    Color bgColor;
    Color textColor;

    switch (status.toLowerCase()) {
      case 'delivered':
        bgColor = const Color(0xFFDCFCE7);
        textColor = const Color(0xFF166534);
        break;
      case 'sent':
        bgColor = const Color(0xFFDBEAFE);
        textColor = const Color(0xFF1E40AF);
        break;
      case 'pending':
        bgColor = const Color(0xFFFEF9C3);
        textColor = const Color(0xFF854D0E);
        break;
      case 'failed':
        bgColor = const Color(0xFFFEE2E2);
        textColor = const Color(0xFF991B1B);
        break;
      default:
        bgColor = const Color(0xFFF1F5F9);
        textColor = const Color(0xFF475569);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.isEmpty
            ? 'Unknown'
            : status[0].toUpperCase() + status.substring(1),
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  String _formatDate(dynamic dateString) {
    if (dateString == null) return '—';
    try {
      final date = DateTime.parse(dateString.toString()).toLocal();
      return DateFormat('MM/dd/yyyy').format(date);
    } catch (_) {
      return dateString.toString();
    }
  }

  String _formatTime(dynamic dateString) {
    if (dateString == null) return '—';
    try {
      final date = DateTime.parse(dateString.toString()).toLocal();
      return DateFormat('h:mm a').format(date);
    } catch (_) {
      return '';
    }
  }

  void _showFilterDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Container(
            width: 480,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Filter Notifications',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    IconButton(
                      onPressed: Get.back,
                      icon: const Icon(Icons.close, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Delivery Status',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Obx(() {
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['All', 'Sent', 'Pending', 'Delivered', 'Failed'].map((st) {
                      final isSel = (st == 'All' && controller.status.value.isEmpty) ||
                          controller.status.value.toLowerCase() == st.toLowerCase();
                      return ChoiceChip(
                        label: Text(st),
                        selected: isSel,
                        selectedColor: const Color(0xFF4F46E5),
                        labelStyle: TextStyle(
                          color: isSel ? Colors.white : AppColors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                        onSelected: (selected) {
                          controller.status.value = st == 'All' ? '' : st.toLowerCase();
                        },
                      );
                    }).toList(),
                  );
                }),
                const SizedBox(height: 20),
                const Text(
                  'Channel / Recipient Type',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Obx(() {
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['All', 'Email', 'SMS', 'App'].map((ch) {
                      final isSel = (ch == 'All' && controller.channel.value.isEmpty) ||
                          controller.channel.value.toLowerCase() == ch.toLowerCase();
                      return ChoiceChip(
                        label: Text(ch),
                        selected: isSel,
                        selectedColor: const Color(0xFF4F46E5),
                        labelStyle: TextStyle(
                          color: isSel ? Colors.white : AppColors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                        onSelected: (selected) {
                          controller.channel.value = ch == 'All' ? '' : ch.toLowerCase();
                        },
                      );
                    }).toList(),
                  );
                }),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {
                        controller.resetFilters();
                        Get.back();
                      },
                      child: const Text('Reset All'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: Get.back,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4F46E5),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Apply Filters'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
