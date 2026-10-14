import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/utils/app_colors.dart';
import '../controller/delivery_details_controller.dart';

class EditDeliveryDialog extends StatefulWidget {
  const EditDeliveryDialog({super.key});

  @override
  State<EditDeliveryDialog> createState() => _EditDeliveryDialogState();
}

class _EditDeliveryDialogState extends State<EditDeliveryDialog> {
  final controller = Get.find<DeliveryDetailsController>();

  // Controllers
  late final TextEditingController loadDescriptionController;
  late final TextEditingController weightController;
  late final TextEditingController dimensionsController;
  late final TextEditingController packageCountController;
  late final TextEditingController pickupLocationController;
  late final TextEditingController deliveryLocationController;
  late final TextEditingController pickupTimeController;
  late final TextEditingController deliveryTimeController;
  late final TextEditingController receivingPocController;
  late final TextEditingController pickupPhoneController;
  late final TextEditingController specialReqsController;
  late final TextEditingController notesController;

  // Selected dropdowns & dates
  String selectedWeightUnit = 'Lbs';
  String? selectedMaterialType;
  String? selectedLoadingEquipment;

  DateTime? selectedBidDeadline;
  DateTime? selectedPickupDate;
  DateTime? selectedDeliveryDate;

  String? uploadedFileName;
  String? uploadedFilePath;

  final materialTypes = [
    'Galvanized Steel',
    'Structural Steel',
    'Primary Frame Steel',
    'Secondary Framing',
    'Panels',
    'Standing Seam Panels',
    'Roofing',
    'Framing',
    'Trim & Accessories',
    'Hardware / Bolts',
    'Mixed',
  ];

  final loadingEquipmentOptions = [
    'Crane',
    'Forklift',
    'Crane, Forklift',
    'Flatbed',
    'Manual / Hand',
    'No Equipment Required',
  ];

  @override
  void initState() {
    super.initState();
    final raw = controller.rawDeliveryData;
    final d = controller.delivery;

    final desc = _cleanStr(raw['loadDescription'] ??
        raw['description'] ??
        raw['details'] ??
        raw['notes'] ??
        d.description);
    loadDescriptionController = TextEditingController(
      text: desc.isNotEmpty ? desc : 'Steel Building Materials Package',
    );

    String wt = _cleanStr(raw['weight'] ??
        raw['loadWeight'] ??
        raw['totalWeight'] ??
        raw['packageWeight']);
    if (wt.isEmpty && d.quantity.isNotEmpty) {
      final match = RegExp(r'([\d,]+)\s*lbs', caseSensitive: false).firstMatch(d.quantity);
      if (match != null) {
        wt = match.group(1)!.replaceAll(',', '');
      }
    }
    if (wt.isEmpty) wt = '15000';
    weightController = TextEditingController(text: wt);

    final dim = _cleanStr(raw['dimensions'] ??
        raw['dimension'] ??
        raw['size'] ??
        raw['loadDimensions']);
    dimensionsController = TextEditingController(
      text: dim.isNotEmpty && dim != "0' x 0' x 0'" ? dim : "40' x 8' x 8'",
    );

    String pkgCount = _cleanStr(raw['packageCount'] ??
        raw['palletCount'] ??
        raw['bundleCount'] ??
        raw['totalPackages'] ??
        raw['pieces']);
    if (pkgCount.isEmpty && d.quantity.isNotEmpty) {
      final match = RegExp(r'^(\d+)').firstMatch(d.quantity.trim());
      if (match != null) {
        pkgCount = match.group(1)!;
      }
    }
    if (pkgCount.isEmpty) pkgCount = '18';
    packageCountController = TextEditingController(text: pkgCount);

    final pLoc = _cleanStr(raw['pickupLocation'] ??
        raw['origin'] ??
        raw['shipperLocation'] ??
        (d.vendorName.isNotEmpty && d.vendorName != 'N/A' && d.vendorName != 'Steel Building Depot Plant'
            ? '${d.vendorName}, Plant Warehouse'
            : null));
    pickupLocationController = TextEditingController(
      text: pLoc.isNotEmpty ? pLoc : 'Steel Building Plant Depot, Birmingham, AL',
    );

    final dLoc = _cleanStr(raw['siteAddress'] ??
        raw['deliveryLocation'] ??
        raw['destination'] ??
        d.siteAddress);
    deliveryLocationController = TextEditingController(
      text: dLoc.isNotEmpty && dLoc != 'Destination Site Delivery Bay'
          ? dLoc
          : (d.siteAddress.isNotEmpty && d.siteAddress != 'N/A'
              ? d.siteAddress
              : 'Destination Jobsite, Delivery Gate 1'),
    );

    final pTime = _cleanStr(raw['pickupTime']);
    pickupTimeController = TextEditingController(
      text: pTime.isNotEmpty ? pTime : '08:00 AM',
    );

    final dTime = _cleanStr(raw['deliveryTime']);
    deliveryTimeController = TextEditingController(
      text: dTime.isNotEmpty ? dTime : '02:00 PM',
    );

    final rPoc = _cleanStr(raw['receivingPOC'] ??
        raw['receivingName'] ??
        raw['pocName'] ??
        d.receivingName);
    receivingPocController = TextEditingController(
      text: rPoc.isNotEmpty && rPoc != 'N/A' ? rPoc : 'Site Superintendent',
    );

    final pPhone = _cleanStr(raw['pickupContactPhone'] ??
        raw['vendorPhone'] ??
        d.vendorPhone);
    pickupPhoneController = TextEditingController(
      text: pPhone.isNotEmpty && pPhone != 'N/A' ? pPhone : '555-0100',
    );

    final sReqs = _cleanStr(raw['specialRequirements'] ??
        raw['siteInstructions'] ??
        d.siteInstructions);
    specialReqsController = TextEditingController(
      text: sReqs.isNotEmpty && sReqs != 'N/A'
          ? sReqs
          : 'Crane or forklift required for jobsite offload.',
    );

    final aNotes = _cleanStr(raw['additionalNotes'] ??
        raw['specialNotes'] ??
        d.specialNotes);
    notesController = TextEditingController(
      text: aNotes.isNotEmpty && aNotes != 'N/A'
          ? aNotes
          : 'Notify jobsite superintendent 2 hours prior to arrival.',
    );

    // Initial dropdowns
    final matCat = _cleanStr(raw['materialCategory'] ??
        raw['materialType'] ??
        raw['metalType'] ??
        d.materialCategory);
    if (matCat.isNotEmpty) {
      for (final type in materialTypes) {
        if (type.toLowerCase() == matCat.toLowerCase()) {
          selectedMaterialType = type;
          break;
        }
      }
      if (selectedMaterialType == null) {
        for (final type in materialTypes) {
          if (matCat.toLowerCase().contains(type.toLowerCase()) ||
              type.toLowerCase().contains(matCat.toLowerCase())) {
            selectedMaterialType = type;
            break;
          }
        }
      }
      if (selectedMaterialType == null) {
        materialTypes.insert(0, matCat);
        selectedMaterialType = matCat;
      }
    }
    selectedMaterialType ??= materialTypes.first;

    final reqEquip = _cleanStr(raw['requiredEquipment'] ??
        raw['loadingEquipment'] ??
        d.requiredEquipment);
    if (reqEquip.isNotEmpty) {
      for (final eq in loadingEquipmentOptions) {
        if (eq.toLowerCase() == reqEquip.toLowerCase()) {
          selectedLoadingEquipment = eq;
          break;
        }
      }
      if (selectedLoadingEquipment == null) {
        for (final eq in loadingEquipmentOptions) {
          if (reqEquip.toLowerCase().contains(eq.toLowerCase())) {
            selectedLoadingEquipment = eq;
            break;
          }
        }
      }
    }
    selectedLoadingEquipment ??= 'Crane';

    // Dates
    if (raw['bidDeadline'] != null) {
      selectedBidDeadline = DateTime.tryParse(raw['bidDeadline'].toString());
    }
    selectedBidDeadline ??= DateTime.now().add(const Duration(days: 3));

    if (raw['pickupDate'] != null) {
      selectedPickupDate = DateTime.tryParse(raw['pickupDate'].toString());
    }
    selectedPickupDate ??= DateTime.now().subtract(const Duration(days: 1));

    if (raw['deliveryDate'] != null) {
      selectedDeliveryDate = DateTime.tryParse(raw['deliveryDate'].toString());
    }
    selectedDeliveryDate ??= DateTime.now().add(const Duration(days: 2));
  }

  String _cleanStr(dynamic val) {
    if (val == null) return '';
    final s = val.toString().trim();
    if (s == 'N/A' || s == 'null' || s == 'undefined' || s == '-' || s == '—') {
      return '';
    }
    return s;
  }

  @override
  void dispose() {
    loadDescriptionController.dispose();
    weightController.dispose();
    dimensionsController.dispose();
    packageCountController.dispose();
    pickupLocationController.dispose();
    deliveryLocationController.dispose();
    pickupTimeController.dispose();
    deliveryTimeController.dispose();
    receivingPocController.dispose();
    pickupPhoneController.dispose();
    specialReqsController.dispose();
    notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDocument() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'png', 'jpg'],
      );
      if (result.isNotEmpty) {
        setState(() {
          uploadedFileName = result.first.name;
          uploadedFilePath = result.first.path;
        });
      }
    } catch (_) {}
  }

  Future<void> _selectDate(
    BuildContext context,
    DateTime? initialDate,
    Function(DateTime) onSelected,
  ) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF2563EB),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      onSelected(picked);
    }
  }

  Future<void> _selectTime(
    BuildContext context,
    TextEditingController controller,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      final hour = picked.hourOfPeriod == 0 ? 12 : picked.hourOfPeriod;
      final period = picked.period == DayPeriod.am ? 'AM' : 'PM';
      final minute = picked.minute.toString().padLeft(2, '0');
      controller.text = '$hour:$minute $period';
    }
  }

  String _formatDateStr(DateTime? dt) {
    if (dt == null) return 'dd/mm/yyyy';
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Container(
        width: 700,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: Column(
          children: [
            // Modal Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 20, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Edit Delivery Details',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Modify parameters for delivery #${controller.delivery.deliveryId}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: Get.back,
                    icon: const Icon(Icons.close, color: AppColors.textSecondary),
                    splashRadius: 20,
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.divider),

            // Scrollable Form Sections
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    _buildSectionCard(
                      icon: Icons.inventory_2_outlined,
                      iconColor: const Color(0xFFF59E0B),
                      iconBgColor: const Color(0xFFFEF3C7),
                      title: 'Load Details',
                      subtitle: 'Describe what needs to be transported',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('Load Description *'),
                          TextField(
                            controller: loadDescriptionController,
                            decoration: _inputDecoration(hintText: 'Description of load'),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel('Weight *'),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextField(
                                            controller: weightController,
                                            keyboardType: TextInputType.number,
                                            decoration: _inputDecoration(
                                              prefixIcon: const Icon(
                                                Icons.scale_outlined,
                                                size: 18,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          height: 48,
                                          padding: const EdgeInsets.symmetric(horizontal: 12),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF9FAFB),
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: AppColors.inputBorder),
                                          ),
                                          child: DropdownButtonHideUnderline(
                                            child: DropdownButton<String>(
                                              value: selectedWeightUnit,
                                              items: const [
                                                DropdownMenuItem(value: 'Lbs', child: Text('Lbs')),
                                                DropdownMenuItem(value: 'Kg', child: Text('Kg')),
                                                DropdownMenuItem(value: 'Tons', child: Text('Tons')),
                                              ],
                                              onChanged: (val) {
                                                if (val != null) {
                                                  setState(() => selectedWeightUnit = val);
                                                }
                                              },
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel('Dimensions'),
                                    TextField(
                                      controller: dimensionsController,
                                      decoration: _inputDecoration(
                                        hintText: "0' x 0' x 0'",
                                        prefixIcon: const Icon(
                                          Icons.straighten,
                                          size: 18,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _buildLabel('Material Type *'),
                          DropdownButtonFormField<String>(
                            initialValue: selectedMaterialType,
                            decoration: _inputDecoration(hintText: 'Select an option'),
                            items: materialTypes
                                .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                                .toList(),
                            onChanged: (val) => setState(() => selectedMaterialType = val),
                          ),
                          const SizedBox(height: 16),
                          _buildLabel('Pallet / Package Count *'),
                          TextField(
                            controller: packageCountController,
                            keyboardType: TextInputType.number,
                            decoration: _inputDecoration(hintText: 'e.g., 18'),
                          ),
                          const SizedBox(height: 16),
                          _buildLabel('Loading Equipment'),
                          DropdownButtonFormField<String>(
                            initialValue: selectedLoadingEquipment,
                            decoration: _inputDecoration(hintText: 'Select equipment'),
                            items: loadingEquipmentOptions
                                .map((eq) => DropdownMenuItem(value: eq, child: Text(eq)))
                                .toList(),
                            onChanged: (val) => setState(() => selectedLoadingEquipment = val),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel('Bid Deadline *'),
                                    InkWell(
                                      onTap: () => _selectDate(
                                        context,
                                        selectedBidDeadline,
                                        (d) => setState(() => selectedBidDeadline = d),
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        height: 48,
                                        padding: const EdgeInsets.symmetric(horizontal: 12),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: AppColors.inputBorder),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.access_time_rounded,
                                              size: 18,
                                              color: AppColors.textSecondary,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                selectedBidDeadline == null
                                                    ? 'dd/mm/yyyy'
                                                    : _formatDateStr(selectedBidDeadline),
                                                style: TextStyle(
                                                  color: selectedBidDeadline == null
                                                      ? AppColors.textSecondary
                                                      : AppColors.textPrimary,
                                                ),
                                              ),
                                            ),
                                            const Icon(
                                              Icons.calendar_today_outlined,
                                              size: 16,
                                              color: AppColors.textSecondary,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel('Document Upload'),
                                    InkWell(
                                      onTap: _pickDocument,
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        height: 48,
                                        padding: const EdgeInsets.symmetric(horizontal: 12),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: AppColors.inputBorder),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.attach_file,
                                              size: 18,
                                              color: AppColors.textSecondary,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                uploadedFileName ?? 'Upload PDF Documents',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  color: uploadedFileName == null
                                                      ? AppColors.textSecondary
                                                      : AppColors.textPrimary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Section 2: Locations
                    _buildSectionCard(
                      icon: Icons.location_on_outlined,
                      iconColor: const Color(0xFF2563EB),
                      iconBgColor: const Color(0xFFDBEAFE),
                      title: 'Locations',
                      subtitle: 'Pickup and delivery addresses',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('Pickup Location *'),
                          TextField(
                            controller: pickupLocationController,
                            decoration: _inputDecoration(
                              hintText: 'e.g., Steel Mill, Pittsburgh, PA',
                              prefixIcon: const Icon(
                                Icons.location_on_outlined,
                                size: 18,
                                color: Color(0xFF22C55E),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildLabel('Delivery Location *'),
                          TextField(
                            controller: deliveryLocationController,
                            decoration: _inputDecoration(
                              hintText: 'Delivery address',
                              prefixIcon: const Icon(
                                Icons.location_on_outlined,
                                size: 18,
                                color: Color(0xFFEF4444),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Section 3: Timing
                    _buildSectionCard(
                      icon: Icons.calendar_today_outlined,
                      iconColor: const Color(0xFF16A34A),
                      iconBgColor: const Color(0xFFDCFCE7),
                      title: 'Timing',
                      subtitle: 'Pickup and delivery schedule',
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel('Pickup Date *'),
                                    InkWell(
                                      onTap: () => _selectDate(
                                        context,
                                        selectedPickupDate,
                                        (d) => setState(() => selectedPickupDate = d),
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        height: 48,
                                        padding: const EdgeInsets.symmetric(horizontal: 12),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: AppColors.inputBorder),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.calendar_today_outlined,
                                              size: 16,
                                              color: AppColors.textSecondary,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                _formatDateStr(selectedPickupDate),
                                                style: TextStyle(
                                                  color: selectedPickupDate == null
                                                      ? AppColors.textSecondary
                                                      : AppColors.textPrimary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel('Pickup Time'),
                                    TextField(
                                      controller: pickupTimeController,
                                      readOnly: true,
                                      onTap: () => _selectTime(context, pickupTimeController),
                                      decoration: _inputDecoration(
                                        hintText: '--:-- --',
                                        prefixIcon: const Icon(
                                          Icons.access_time_rounded,
                                          size: 18,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel('Delivery Date *'),
                                    InkWell(
                                      onTap: () => _selectDate(
                                        context,
                                        selectedDeliveryDate,
                                        (d) => setState(() => selectedDeliveryDate = d),
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        height: 48,
                                        padding: const EdgeInsets.symmetric(horizontal: 12),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: AppColors.inputBorder),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.calendar_today_outlined,
                                              size: 16,
                                              color: AppColors.textSecondary,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                _formatDateStr(selectedDeliveryDate),
                                                style: TextStyle(
                                                  color: selectedDeliveryDate == null
                                                      ? AppColors.textSecondary
                                                      : AppColors.textPrimary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel('Delivery Time'),
                                    TextField(
                                      controller: deliveryTimeController,
                                      readOnly: true,
                                      onTap: () => _selectTime(context, deliveryTimeController),
                                      decoration: _inputDecoration(
                                        hintText: '--:-- --',
                                        prefixIcon: const Icon(
                                          Icons.access_time_rounded,
                                          size: 18,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Section 4: Coordination
                    _buildSectionCard(
                      icon: Icons.person_outline,
                      iconColor: const Color(0xFF9333EA),
                      iconBgColor: const Color(0xFFF3E8FF),
                      title: 'Coordination',
                      subtitle: 'Contact and special requirements',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('Receiving POC *'),
                          TextField(
                            controller: receivingPocController,
                            decoration: _inputDecoration(
                              hintText: 'Full name of on-site contact',
                              prefixIcon: const Icon(
                                Icons.person_outline,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildLabel('Pickup Contact Phone *'),
                          TextField(
                            controller: pickupPhoneController,
                            keyboardType: TextInputType.phone,
                            decoration: _inputDecoration(
                              hintText: 'Phone number',
                              prefixIcon: const Icon(
                                Icons.phone_outlined,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildLabel('Special Requirements'),
                          TextField(
                            controller: specialReqsController,
                            maxLines: 3,
                            decoration: _inputDecoration(
                              hintText: 'e.g., Crane unloading required, liftgate needed, fragile...',
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildLabel('Additional Notes'),
                          TextField(
                            controller: notesController,
                            maxLines: 3,
                            decoration: _inputDecoration(
                              hintText: 'Any other information for carriers...',
                              prefixIcon: const Padding(
                                padding: EdgeInsets.only(bottom: 36),
                                child: Icon(
                                  Icons.article_outlined,
                                  size: 18,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const Divider(height: 1, color: AppColors.divider),

            // Footer Error & Action Buttons
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                children: [
                  Obx(() {
                    if (controller.saveError.value.isNotEmpty) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          controller.saveError.value,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  }),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: Get.back,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.inputBorder),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Obx(() {
                        final isSaving = controller.isSaving.value;
                        return ElevatedButton(
                          onPressed: isSaving ? null : _submitForm,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF22C55E),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                          ),
                          child: isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Save Changes',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                        );
                      }),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitForm() async {
    final body = <String, dynamic>{
      'loadDescription': loadDescriptionController.text.trim(),
      'description': loadDescriptionController.text.trim(),
      'weight': num.tryParse(weightController.text.trim()) ?? weightController.text.trim(),
      'weightUnit': selectedWeightUnit,
      'dimensions': dimensionsController.text.trim(),
      'materialCategory': selectedMaterialType ?? '',
      'materialType': selectedMaterialType ?? '',
      'packageCount': num.tryParse(packageCountController.text.trim()) ?? packageCountController.text.trim(),
      'palletCount': num.tryParse(packageCountController.text.trim()) ?? packageCountController.text.trim(),
      'loadingEquipment': selectedLoadingEquipment != null ? [selectedLoadingEquipment] : [],
      'requiredEquipment': selectedLoadingEquipment ?? '',
      if (selectedBidDeadline != null)
        'bidDeadline': selectedBidDeadline!.toIso8601String(),
      'pickupLocation': pickupLocationController.text.trim(),
      'siteAddress': deliveryLocationController.text.trim(),
      'deliveryLocation': deliveryLocationController.text.trim(),
      if (selectedPickupDate != null)
        'pickupDate':
            '${selectedPickupDate!.year}-${selectedPickupDate!.month.toString().padLeft(2, '0')}-${selectedPickupDate!.day.toString().padLeft(2, '0')}',
      'pickupTime': pickupTimeController.text.trim(),
      if (selectedDeliveryDate != null)
        'deliveryDate':
            '${selectedDeliveryDate!.year}-${selectedDeliveryDate!.month.toString().padLeft(2, '0')}-${selectedDeliveryDate!.day.toString().padLeft(2, '0')}',
      'deliveryTime': deliveryTimeController.text.trim(),
      'receivingPOC': receivingPocController.text.trim(),
      'receivingName': receivingPocController.text.trim(),
      'pickupContactPhone': pickupPhoneController.text.trim(),
      'vendorPhone': pickupPhoneController.text.trim(),
      'specialRequirements': specialReqsController.text.trim(),
      'siteInstructions': specialReqsController.text.trim(),
      'additionalNotes': notesController.text.trim(),
      'specialNotes': notesController.text.trim(),
    };

    final saved = await controller.saveDetails(body);
    if (saved && mounted) {
      Get.back();
    }
  }

  Widget _buildSectionCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.inputBorder),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    final isRequired = text.endsWith('*');
    final labelText = isRequired ? text.substring(0, text.length - 1).trim() : text;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          text: labelText,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
          children: [
            if (isRequired)
              const TextSpan(
                text: ' *',
                style: TextStyle(color: Colors.red),
              ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    String hintText = '',
    Widget? prefixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
      prefixIcon: prefixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
      ),
    );
  }
}
