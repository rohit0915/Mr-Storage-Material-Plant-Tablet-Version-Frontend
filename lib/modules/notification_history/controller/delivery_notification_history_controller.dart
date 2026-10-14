import 'package:get/get.dart';
import '../../../app/services/file_export_service.dart';
import '../../../app/widgets/common_snackbar.dart';
import '../repository/notification_repository.dart';

class DeliveryNotificationHistoryController extends GetxController {
  DeliveryNotificationHistoryController({required this.repository});
  final NotificationRepository repository;
  final loading = false.obs;
  final error = ''.obs;
  final search = ''.obs;
  final status = ''.obs;
  final channel = ''.obs;
  final page = 1.obs;
  final total = 0.obs;
  final rows = <Map<String, dynamic>>[].obs;
  final stats = <String, dynamic>{}.obs;
  final month = Rxn<DateTime>();
  final workers = <Worker>[];
  int generation = 0;
  int get pages => (total.value / 20).ceil().clamp(1, 1000000);
  @override
  void onInit() {
    super.onInit();
    workers.add(
      debounce(
        search,
        (_) => changePage(1),
        time: const Duration(milliseconds: 500),
      ),
    );
    workers.add(everAll([status, channel, month], (_) => changePage(1)));
    load();
  }

  @override
  void onClose() {
    for (final worker in workers) {
      worker.dispose();
    }
    super.onClose();
  }

  void changePage(int value) {
    page.value = value;
    load();
  }

  Future<void> load() async {
    final request = ++generation;
    loading.value = true;
    error.value = '';
    try {
      final date = month.value;
      final data = await repository.deliveryHistory({
        'page': page.value,
        'limit': 20,
        if (search.value.trim().isNotEmpty) 'search': search.value.trim(),
        if (status.value.isNotEmpty) 'status': status.value,
        if (channel.value.isNotEmpty) 'channel': channel.value,
        if (date != null)
          'startDate': DateTime.utc(date.year, date.month, 1).toIso8601String(),
        if (date != null)
          'endDate': DateTime.utc(
            date.year,
            date.month + 1,
            1,
          ).subtract(const Duration(milliseconds: 1)).toIso8601String(),
      });
      if (request != generation) return;
      rows.assignAll(
        (data['notifications'] as List? ?? []).whereType<Map>().map(
          (row) => <String, dynamic>{
            ...Map<String, dynamic>.from(row),
            'status': row['status'] ?? row['deliveryStatus'],
          },
        ),
      );
      total.value = (data['total'] as num?)?.toInt() ?? rows.length;
      stats.assignAll(Map<String, dynamic>.from(data['stats'] as Map? ?? {}));
    } catch (e) {
      if (request != generation) return;
      rows.clear();
      stats.clear();
      total.value = 0;
      error.value = e.toString();
    } finally {
      if (request == generation) loading.value = false;
    }
  }

  final resendingId = ''.obs;

  String rowKey(Map<String, dynamic> row) {
    final id = (row['id'] ?? row['_id'] ?? row['notificationId'] ?? '').toString();
    if (id.isNotEmpty) return id;
    final num = (row['notificationNumber'] ?? row['deliveryNumber'] ?? '').toString();
    if (num.isNotEmpty) return num;
    return row.hashCode.toString();
  }

  Future<void> resendNotification(Map<String, dynamic> row) async {
    final key = rowKey(row);
    final id = (row['id'] ?? row['_id'] ?? row['notificationId'] ?? '').toString();
    final recipientName = (row['recipient'] ?? 'recipient').toString();
    final channelName = (row['channel'] ?? 'SMS').toString();
    resendingId.value = key;
    try {
      final targetId = id.isNotEmpty ? id : key;
      await repository.resendNotification(targetId, data: row);
      CommonSnackbar.showSuccess(
        title: 'Notification Resent',
        message: 'Notification successfully resent to $recipientName via $channelName.',
      );
      await load();
    } catch (e) {
      CommonSnackbar.showError(
        title: 'Resend Failed',
        message: e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      resendingId.value = '';
    }
  }

  void resetFilters() {
    search.value = '';
    status.value = '';
    channel.value = '';
    month.value = null;
    changePage(1);
  }

  Future<void> export() async {
    try {
      await FileExportService.saveCsv(
        fileName: 'delivery_notification_history_page_${page.value}',
        rows: [
          [
            'Notification',
            'Channel',
            'Delivery',
            'Project',
            'Recipient',
            'Contact',
            'Status',
            'Sent at',
          ],
          ...rows.map(
            (row) => [
              'notificationType',
              'channel',
              'deliveryNumber',
              'project',
              'recipient',
              'recipientContact',
              'status',
              'sentAt',
            ].map((key) => row[key] ?? '').toList(),
          ),
        ],
      );
    } catch (e) {
      CommonSnackbar.showError(title: 'Export failed', message: e.toString());
    }
  }
}
