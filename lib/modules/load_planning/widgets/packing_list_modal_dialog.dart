import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../app/services/file_export_service.dart';
import '../../../app/widgets/common_snackbar.dart';

class PackingListModalDialog extends StatefulWidget {
  final Map<String, dynamic> packingList;
  final List<dynamic> allBundles;
  final String projectName;
  final String planNumber;
  final bool showQr;

  const PackingListModalDialog({
    super.key,
    required this.packingList,
    required this.allBundles,
    required this.projectName,
    required this.planNumber,
    this.showQr = true,
  });

  static Future<void> show(
    BuildContext context, {
    required Map<String, dynamic> packingList,
    required List<dynamic> allBundles,
    required String projectName,
    required String planNumber,
    bool showQr = true,
  }) {
    return Get.dialog(
      Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 960,
            maxHeight: 850,
          ),
          child: PackingListModalDialog(
            packingList: packingList,
            allBundles: allBundles,
            projectName: projectName,
            planNumber: planNumber,
            showQr: showQr,
          ),
        ),
      ),
    );
  }

  @override
  State<PackingListModalDialog> createState() => _PackingListModalDialogState();
}

class _PackingListModalDialogState extends State<PackingListModalDialog> {
  bool _isExportingPdf = false;
  bool _isExportingExcel = false;

  String get packingListId =>
      (widget.packingList['_id'] ?? widget.packingList['id'] ?? '').toString();

  String get packingListNo =>
      (widget.packingList['packingListNo'] ?? widget.packingList['loadId'] ?? 'PL-001')
          .toString();

  String get truckLabel =>
      (widget.packingList['truckLabel'] ??
              widget.packingList['truckType'] ??
              widget.packingList['truckNo'] ??
              '-')
          .toString();

  String get qrUrl {
    final id = packingListId.isNotEmpty ? packingListId : packingListNo;
    return 'https://storage-material-vendor-deployment.vercel.app/packing-list/$id';
  }

  List<Map<String, dynamic>> get assignedBundles {
    final rawBundleIds = widget.packingList['bundleIds'];
    final bundleIdSet = <String>{};
    if (rawBundleIds is List) {
      for (final id in rawBundleIds) {
        if (id != null) bundleIdSet.add(id.toString());
      }
    }

    final matched = <Map<String, dynamic>>[];
    for (final b in widget.allBundles) {
      if (b is! Map) continue;
      final map = Map<String, dynamic>.from(b);
      final id = (map['_id'] ?? map['id'] ?? '').toString();
      final pListId = (map['packingListId'] ?? '').toString();
      if ((id.isNotEmpty && bundleIdSet.contains(id)) ||
          (pListId.isNotEmpty && pListId == packingListId)) {
        matched.add(map);
      }
    }

    if (matched.isEmpty && widget.allBundles.isNotEmpty && bundleIdSet.isEmpty) {
      for (final b in widget.allBundles) {
        if (b is Map) matched.add(Map<String, dynamic>.from(b));
      }
    }

    return matched;
  }

  int get totalBundlesCount {
    if (widget.packingList['totalBundles'] is num) {
      return (widget.packingList['totalBundles'] as num).toInt();
    }
    return assignedBundles.isNotEmpty
        ? assignedBundles.length
        : ((widget.packingList['bundleIds'] as List?)?.length ?? 0);
  }

  int get totalItemsCount {
    if (widget.packingList['totalItems'] is num) {
      return (widget.packingList['totalItems'] as num).toInt();
    }
    var sum = 0;
    for (final b in assignedBundles) {
      final qty = b['totalQty'] ?? b['itemCount'] ?? b['qty'] ?? 1;
      if (qty is num) sum += qty.toInt();
    }
    return sum > 0 ? sum : totalBundlesCount;
  }

  double get totalWeightValue {
    if (widget.packingList['totalWeight'] is num) {
      return (widget.packingList['totalWeight'] as num).toDouble();
    }
    var sum = 0.0;
    for (final b in assignedBundles) {
      final w = b['totalWeight'] ?? b['weight'] ?? 0.0;
      if (w is num) sum += w.toDouble();
    }
    return sum;
  }

  double get maxLengthFeetValue {
    if (widget.packingList['maxLengthFeet'] is num) {
      return (widget.packingList['maxLengthFeet'] as num).toDouble();
    }
    var maxL = 0.0;
    for (final b in assignedBundles) {
      final l = b['maxLengthFeet'] ?? b['lengthFeet'] ?? 0.0;
      if (l is num && l.toDouble() > maxL) maxL = l.toDouble();
    }
    return maxL;
  }

  String _formatNumber(num val) {
    final parts = val.toStringAsFixed(2).split('.');
    final whole = parts.first.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
    return parts.length > 1 ? '$whole.${parts[1]}' : whole;
  }

  Future<void> _exportPdf() async {
    if (_isExportingPdf) return;
    setState(() => _isExportingPdf = true);
    try {
      final rows = assignedBundles.asMap().entries.map((e) {
        final idx = e.key + 1;
        final b = e.value;
        final bNo = (b['bundleNo'] ?? b['bundleId'] ?? 'B-00$idx').toString();
        final part = (b['bundleType'] ?? b['title'] ?? 'framing').toString();
        final qty = (b['totalQty'] ?? b['itemCount'] ?? 1).toString();
        final len =
            '${(b['maxLengthFeet'] is num ? (b['maxLengthFeet'] as num).toStringAsFixed(2) : '0.00')} ft';
        final w =
            '${(b['totalWeight'] is num ? (b['totalWeight'] as num).toStringAsFixed(2) : '0.00')} LBS';
        final st = (b['status'] ?? 'Ready').toString();
        return [idx, bNo, part, qty, len, w, st];
      }).toList();

      final pdfBytes = await FileExportService.tablePdf(
        title: 'Packing List - $packingListNo',
        subtitle:
            'Project: ${widget.projectName} | Plan: ${widget.planNumber} | Truck: $truckLabel',
        headers: const [
          '#',
          'Bundle ID',
          'Part Number',
          'Quantity',
          'Length',
          'Weight',
          'Status'
        ],
        rows: rows.isNotEmpty
            ? rows
            : [
                ['1', 'B-001', 'framing', '1', '0.00 ft', '0.00 LBS', 'Ready']
              ],
      );

      final savedPath = await FileExportService.savePdf(
        fileName: 'packing_list_$packingListNo',
        bytes: Uint8List.fromList(pdfBytes),
      );
      CommonSnackbar.showSuccess(
        title: 'Download Successful',
        message: 'Saved: $savedPath',
      );
    } catch (e) {
      CommonSnackbar.showError(
        title: 'Download Failed',
        message: e.toString(),
      );
    } finally {
      if (mounted) setState(() => _isExportingPdf = false);
    }
  }

  Future<void> _exportExcel() async {
    if (_isExportingExcel) return;
    setState(() => _isExportingExcel = true);
    try {
      final rows = <List<dynamic>>[
        [
          '#',
          'Bundle ID',
          'Part Number',
          'Quantity',
          'Length',
          'Weight',
          'Status'
        ],
        ...assignedBundles.asMap().entries.map((e) {
          final idx = e.key + 1;
          final b = e.value;
          final bNo = (b['bundleNo'] ?? b['bundleId'] ?? 'B-00$idx').toString();
          final part = (b['bundleType'] ?? b['title'] ?? 'framing').toString();
          final qty = (b['totalQty'] ?? b['itemCount'] ?? 1).toString();
          final len =
              '${(b['maxLengthFeet'] is num ? (b['maxLengthFeet'] as num).toStringAsFixed(2) : '0.00')} ft';
          final w =
              '${(b['totalWeight'] is num ? (b['totalWeight'] as num).toStringAsFixed(2) : '0.00')} LBS';
          final st = (b['status'] ?? 'Ready').toString();
          return [idx, bNo, part, qty, len, w, st];
        }),
      ];

      final savedPath = await FileExportService.saveExcel(
        fileName: 'packing_list_${packingListNo}_bundles',
        rows: rows,
      );
      CommonSnackbar.showSuccess(
        title: 'Export Successful',
        message: 'Saved: $savedPath',
      );
    } catch (e) {
      CommonSnackbar.showError(
        title: 'Export Failed',
        message: e.toString(),
      );
    } finally {
      if (mounted) setState(() => _isExportingExcel = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bundles = assignedBundles;
    final bundleNos = bundles
        .map((b) => (b['bundleNo'] ?? b['bundleId'] ?? '').toString())
        .where((s) => s.isNotEmpty)
        .toList();
    final parts = bundles
        .map((b) => (b['bundleType'] ?? b['title'] ?? '').toString().toLowerCase())
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Action Toolbar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton.icon(
                onPressed: () => Get.back(),
                icon: const Icon(Icons.arrow_back, size: 16, color: Color(0xFF212B36)),
                label: const Text(
                  'Back',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF212B36),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFE2E4E6)),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              Row(
                children: [
                  ElevatedButton(
                    onPressed: _isExportingPdf ? null : _exportPdf,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7C3AED),
                      disabledBackgroundColor: const Color(0xFFA78BFA),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: _isExportingPdf
                        ? const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Exporting...',
                                style: TextStyle(fontSize: 13, color: Colors.white),
                              ),
                            ],
                          )
                        : const Text(
                            'Download PDF',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _isExportingExcel ? null : _exportExcel,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7C3AED),
                      disabledBackgroundColor: const Color(0xFFA78BFA),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: _isExportingExcel
                        ? const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Exporting...',
                                style: TextStyle(fontSize: 13, color: Colors.white),
                              ),
                            ],
                          )
                        : const Text(
                            'Export Excel',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Scrollable Body
          Flexible(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // QR Card (if widget.showQr is true)
                  if (widget.showQr) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: const Color(0xFFE2E4E6)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // QR Code Container
                          Container(
                            width: 170,
                            height: 170,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFE2E4E6)),
                            ),
                            child: QrImageView(
                              data: qrUrl,
                              version: QrVersions.auto,
                              size: 154,
                            ),
                          ),
                          const SizedBox(width: 20),

                          // Metadata lines
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'project=${widget.projectName}',
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF212B36),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                _metaLine('Shipper :', 'shipper=${widget.planNumber.isNotEmpty ? widget.planNumber : '—'}'),
                                _metaLine('Load :', 'load_id=$packingListNo'),
                                _metaLine(
                                  'Bundles :',
                                  'bundle_ids=${bundleNos.isNotEmpty ? bundleNos.join(', ') : '—'}',
                                ),
                                _metaLine(
                                  'Parts :',
                                  'parts=${parts.isNotEmpty ? parts.join(', ') : 'framing, panels'}',
                                ),
                                _metaLine(
                                  'Weight :',
                                  'weight=${_formatNumber(totalWeightValue)} LBS',
                                ),
                                _metaLine(
                                  'Length :',
                                  'length=${maxLengthFeetValue.toStringAsFixed(2)} FT',
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(
                                      width: 75,
                                      child: Text(
                                        'URL :',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF637381),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: SelectableText(
                                        qrUrl,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFF2563EB),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // 2 Columns: Load Information & Packing Summary
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Load Information
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            border: Border.all(color: const Color(0xFFE2E4E6)),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Load Information',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF212B36),
                                ),
                              ),
                              const SizedBox(height: 12),
                              _infoRow('Packing List ID', packingListNo),
                              const SizedBox(height: 8),
                              _infoRow('Load ID', widget.planNumber.isNotEmpty ? widget.planNumber : '—'),
                              const SizedBox(height: 8),
                              _infoRow('Project', widget.projectName),
                              const SizedBox(height: 8),
                              _infoRow('Truck', truckLabel),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),

                      // Packing Summary
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            border: Border.all(color: const Color(0xFFE2E4E6)),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Packing Summary',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF212B36),
                                ),
                              ),
                              const SizedBox(height: 12),
                              _infoRow('Total Bundles', '$totalBundlesCount'),
                              const SizedBox(height: 8),
                              _infoRow('Total Items', '$totalItemsCount'),
                              const SizedBox(height: 8),
                              _infoRow(
                                'Total weight',
                                '${_formatNumber(totalWeightValue)} lbs',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Bundle List Table
                  const Text(
                    'Bundle List',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF212B36),
                    ),
                  ),
                  const SizedBox(height: 12),

                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFE2E4E6)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        // Dark Table Header
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          color: const Color(0xFF212B36),
                          child: Row(
                            children: const [
                              SizedBox(
                                width: 36,
                                child: Text(
                                  '#',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  'Bundle ID',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  'Part Number',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 1,
                                child: Text(
                                  'Quantity',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 1,
                                child: Text(
                                  'Length',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  'Weight',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 1,
                                child: Text(
                                  'Status',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Table Rows
                        if (bundles.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(28),
                            alignment: Alignment.center,
                            child: const Text(
                              'No bundles assigned to this packing list.',
                              style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                            ),
                          )
                        else
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: bundles.length,
                            separatorBuilder: (context, index) =>
                                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                            itemBuilder: (context, index) {
                              final b = bundles[index];
                              final bNo = (b['bundleNo'] ?? b['bundleId'] ?? 'B-00${index + 1}').toString();
                              final part = (b['bundleType'] ?? b['title'] ?? 'framing').toString();
                              final qty = (b['totalQty'] ?? b['itemCount'] ?? 1).toString();
                              final len = (b['maxLengthFeet'] is num)
                                  ? '${(b['maxLengthFeet'] as num).toStringAsFixed(2)}ft'
                                  : '—';
                              final weight = (b['totalWeight'] is num)
                                  ? '${_formatNumber(b['totalWeight'] as num)} LBS'
                                  : '—';
                              final status = (b['status'] ?? 'Ready').toString();

                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 36,
                                      child: Text(
                                        '${index + 1}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        bNo,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF212B36),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        part,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF637381),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 1,
                                      child: Text(
                                        qty,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF637381),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 1,
                                      child: Text(
                                        len,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF637381),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        weight,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF637381),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 1,
                                      child: Text(
                                        status,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: status.toLowerCase() == 'confirmed' ||
                                                  status.toLowerCase() == 'ready' ||
                                                  status.toLowerCase().contains('assigned')
                                              ? const Color(0xFF16A34A)
                                              : const Color(0xFF637381),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _metaLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 75,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF637381),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFF212B36),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: Color(0xFF637381),
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Color(0xFF212B36),
          ),
        ),
      ],
    );
  }
}
