import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/network/api_client.dart';
import '../../../app/widgets/app_back_button.dart';
import '../../home/widgets/app_drawer.dart';
import '../../home/widgets/dashboard_app_bar.dart';
import '../controller/logistics_form_controller.dart';
import 'logistics_location_map.dart';

class LogisticsFormView extends StatefulWidget {
  const LogisticsFormView({
    super.key,
    required this.carrier,
    this.recordId,
    required this.onSaved,
  });
  final bool carrier;
  final String? recordId;
  final Future<void> Function() onSaved;
  @override
  State<LogisticsFormView> createState() => _LogisticsFormViewState();
}

class _LogisticsFormViewState extends State<LogisticsFormView> {
  final _form = GlobalKey<FormState>();
  late final LogisticsFormController c;
  bool _loadFailed = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    c = LogisticsFormController(
      apiClient: Get.find<ApiClient>(),
      carrier: widget.carrier,
      recordId: widget.recordId,
    );
    _load();
  }

  Future<void> _load() async {
    await c.load();
    if (mounted) setState(() => _loadFailed = c.error.isNotEmpty);
  }

  @override
  void dispose() {
    c.onClose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_submitting || !_form.currentState!.validate()) return;
    _submitting = true;
    try {
      if (!await c.save() || !mounted) return;
      await widget.onSaved();
      if (!mounted) return;
      Navigator.of(context).pop();
    } finally {
      _submitting = false;
    }
  }

  Widget _input(
    String key,
    String label, {
    bool required = true,
    bool number = false,
    double minimum = 0,
    bool integer = false,
    int lines = 1,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      RichText(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1E293B),
          ),
          children: [
            if (required)
              const TextSpan(
                text: ' *',
                style: TextStyle(color: Colors.red),
              ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      TextFormField(
        controller: c.field(key),
        maxLines: lines,
        keyboardType: number
            ? const TextInputType.numberWithOptions(decimal: true)
            : null,
        style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
        decoration: InputDecoration(
          prefixIcon: prefixIcon,
          suffixIcon: suffixIcon,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFF4F46E5)),
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          isDense: true,
        ),
        validator: (raw) {
          final value = (raw ?? '').trim();
          if (required && value.isEmpty) return '$label is required';
          if (value.isEmpty) return null;
          if (number) {
            final n = double.tryParse(value);
            if (n == null ||
                !n.isFinite ||
                n < minimum ||
                (integer && n != n.truncateToDouble())) {
              return 'Enter ${integer ? 'a whole number' : 'a number'} of at least $minimum';
            }
          }
          if (key == 'email' &&
              !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value)) {
            return 'Enter a valid email address';
          }
          if (key == 'phone' &&
              !RegExp(
                r'^\+?\d{7,15}$',
              ).hasMatch(value.replaceAll(RegExp(r'[\s()-]'), ''))) {
            return 'Enter a valid phone number';
          }
          if (key == 'gpsCoordinates' &&
              LogisticsFormController.coordinates(value) == null) {
            return 'Enter valid latitude, longitude';
          }
          return null;
        },
      ),
    ],
  );

  Widget _streetAddressAutocompleteInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: const TextSpan(
            text: 'Street Address',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
            children: [
              TextSpan(
                text: ' *',
                style: TextStyle(color: Colors.red),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: c.field('streetAddress'),
          style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
          onChanged: (val) => c.onStreetAddressChanged(val),
          decoration: InputDecoration(
            hintText: 'e.g. Schaumburg Road, Streamwood',
            hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            suffixIcon: Obx(
              () => c.searching.value
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : IconButton(
                      icon: const Icon(
                        Icons.search,
                        size: 18,
                        color: Color(0xFF64748B),
                      ),
                      tooltip: 'Search address',
                      onPressed: () => c.searchAddress(),
                    ),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFF4F46E5)),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            isDense: true,
          ),
          validator: (val) =>
              val == null || val.trim().isEmpty ? 'Street Address is required' : null,
        ),
        Obx(() {
          if (c.searchError.value.isNotEmpty) {
            return Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                c.searchError.value,
                style: const TextStyle(fontSize: 11, color: Colors.red),
              ),
            );
          }
          return const SizedBox.shrink();
        }),
        Obx(() {
          if (c.addresses.isEmpty) return const SizedBox.shrink();
          return Container(
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFCBD5E1)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            constraints: const BoxConstraints(maxHeight: 220),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const BouncingScrollPhysics(),
              itemCount: c.addresses.length,
              separatorBuilder: (ctx, idx) =>
                  const Divider(height: 1, color: Color(0xFFF1F5F9)),
              itemBuilder: (ctx, idx) {
                final item = c.addresses[idx];
                final displayName = (item['display_name'] ?? '').toString();
                return InkWell(
                  onTap: () => c.selectAddress(item),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 18,
                          color: Color(0xFF64748B),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            displayName,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF334155),
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        }),
      ],
    );
  }

  Widget _select(String key, String label, Map<String, String> options) {
    final current = c.value(key);
    final values = {
      ...options,
      if (current.isNotEmpty && !options.containsKey(current)) current: current,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
            children: const [
              TextSpan(
                text: ' *',
                style: TextStyle(color: Colors.red),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          key: ValueKey('$key:$current'),
          initialValue: current.isEmpty ? null : current,
          isExpanded: true,
          style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFF4F46E5)),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            isDense: true,
          ),
          items: values.entries
              .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
              .toList(),
          onChanged: (value) => c.set(key, value),
          validator: (value) =>
              value == null || value.isEmpty ? 'Select $label' : null,
        ),
      ],
    );
  }

  Widget _grid(List<Widget> children) => LayoutBuilder(
    builder: (_, constraints) {
      final columns = constraints.maxWidth >= 850
          ? 3
          : constraints.maxWidth >= 550
          ? 2
          : 1;
      final width = (constraints.maxWidth - (columns - 1) * 16) / columns;
      return Wrap(
        spacing: 16,
        runSpacing: 20,
        children: children
            .map((child) => SizedBox(width: width, child: child))
            .toList(),
      );
    },
  );

  Widget _card(String title, Widget child, {bool hasHeader = true}) =>
      Container(
        margin: const EdgeInsets.only(bottom: 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasHeader) ...[
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      size: 18,
                      color: Color(0xFF10B981),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down,
                      size: 20,
                      color: Color(0xFF94A3B8),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
            ],
            Padding(padding: const EdgeInsets.all(20), child: child),
          ],
        ),
      );



  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFEEF2FF),
    drawer: const AppDrawer(),
    body: SafeArea(
      child: Column(
        children: [
          const DashboardAppBar(),
          Expanded(
            child: Obx(() {
              if (c.loading.value) {
                return const Center(child: CircularProgressIndicator());
              }
              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _form,
                  child: AbsorbPointer(
                    absorbing: c.saving.value,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const AppBackButton(),
                                const SizedBox(width: 8),
                                Text(
                                  '${widget.recordId == null ? 'Add New' : 'Edit'} ${widget.carrier ? 'Freight Carried' : 'Shipper'}',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1E293B),
                                  ),
                                ),
                              ],
                            ),
                            ElevatedButton.icon(
                              onPressed: c.uploading.value || _loadFailed
                                  ? null
                                  : _save,
                              icon: c.saving.value
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.add_circle, size: 16),
                              label: Text(
                                c.saving.value
                                    ? 'Saving…'
                                    : (widget.carrier
                                          ? 'Add Freight Carrier'
                                          : 'Save Shipper'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF4F46E5),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        if (c.error.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Text(
                              c.error.value,
                              style: const TextStyle(color: Colors.red),
                            ),
                          ),
                        if (_loadFailed)
                          TextButton(
                            onPressed: _load,
                            child: const Text('Retry loading record'),
                          ),
                        _card(
                          widget.carrier
                              ? 'Carriers Information'
                              : 'Shipper Information',
                          _grid([
                            _input('name', 'Carriers Name'),
                            _input(
                              'code',
                              '${widget.carrier ? 'Carriers' : 'Shipper'} ID (Auto-generated & Editable)',
                              required: true,
                            ),
                            _input(
                              'phone',
                              'Phone Number',
                              prefixIcon: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(width: 12),
                                  const Text(
                                    '🇺🇸 +1',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF334155),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.arrow_drop_down,
                                    size: 16,
                                    color: Color(0xFF94A3B8),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    width: 1,
                                    height: 24,
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                  const SizedBox(width: 12),
                                ],
                              ),
                            ),
                            _input('email', 'Email Address'),
                            _input(
                              'contactName',
                              'Contact Name',
                              required: false,
                            ),
                            if (widget.carrier) ...[
                              _input(
                                'serviceType',
                                'Service type',
                                required: false,
                              ),
                              _input(
                                'serviceArea',
                                'Service area',
                                required: false,
                              ),
                            ] else ...[
                              _input(
                                'yearsWithCompany',
                                'Years with company',
                                number: true,
                                minimum: 1,
                              ),
                              _select(
                                'serviceCategory',
                                'Service category',
                                const {
                                  'construction-material':
                                      'Construction Material',
                                  'heavy-equipment': 'Heavy Equipment',
                                  'raw-material': 'Raw Material',
                                  'finished-goods': 'Finished Goods',
                                },
                              ),
                              _select('vendorType', 'Vendor type', const {
                                'All Materials': 'All Materials',
                                'Steel & Metal': 'Steel & Metal',
                                'Concrete': 'Concrete',
                              }),
                            ],
                          ]),
                        ),
                        if (!widget.carrier)
                          _card(
                            'Material Types *',
                            Obx(
                              () => Wrap(
                                spacing: 12,
                                children:
                                    [
                                          'steel',
                                          'insulation',
                                          'panels',
                                          'trim',
                                          'hardware',
                                          'other',
                                        ]
                                        .map(
                                          (type) => FilterChip(
                                            label: Text(type),
                                            selected: c.materials.contains(
                                              type,
                                            ),
                                            onSelected: (selected) {
                                              if (selected) {
                                                c.materials.add(type);
                                              } else {
                                                c.materials.remove(type);
                                              }
                                            },
                                          ),
                                        )
                                        .toList(),
                              ),
                            ),
                          ),
                        _card(
                          'Address Information',
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Row 1: Place Number & Street Address
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final isWide = constraints.maxWidth > 550;
                                  if (isWide) {
                                    return Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: _input(
                                            'placeNumber',
                                            'Place Number',
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child:
                                              _streetAddressAutocompleteInput(),
                                        ),
                                      ],
                                    );
                                  }
                                  return Column(
                                    children: [
                                      _input('placeNumber', 'Place Number'),
                                      const SizedBox(height: 14),
                                      _streetAddressAutocompleteInput(),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 14),

                              // Row 2: Landmark, City, Postal Code
                              _grid([
                                _input('landmark', 'Landmark'),
                                _input('city', 'City'),
                                _input('postalCode', 'Postal Code'),
                              ]),
                              const SizedBox(height: 14),

                              // Row 3: State & GPS Coordinates
                              _grid([
                                _input('state', 'State'),
                                _input(
                                  'gpsCoordinates',
                                  'GPS Coordinates',
                                  prefixIcon: const Icon(
                                    Icons.location_on_outlined,
                                    size: 18,
                                    color: Color(0xFF4F46E5),
                                  ),
                                ),
                              ]),
                              const SizedBox(height: 20),

                              // Map Preview View
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: LogisticsLocationMap(
                                  coordinates: c.field('gpsCoordinates'),
                                  onSelected: c.selectMapPoint,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (widget.carrier) ...[
                          _card(
                            'Fleet & Equipment Details',
                            Obx(
                              () => Column(
                                children: [
                                  for (var i = 0; i < c.equipment.length; i++)
                                    _equipmentRow(i),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: InkWell(
                                      onTap: () => c.equipment.add({
                                        'equipmentName': '',
                                        'quantity': '',
                                      }),
                                      borderRadius: BorderRadius.circular(24),
                                      child: Container(
                                        width: 48,
                                        height: 48,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Color(0xFFDBEAFE),
                                        ),
                                        child: const Center(
                                          child: Icon(
                                            Icons.add,
                                            color: Color(0xFF3B82F6),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          _card(
                            'Fleet Capacity',
                            _grid([
                              _input(
                                'totalVehicleCount',
                                'Total Vehicle',
                                number: true,
                                integer: true,
                              ),
                              _input(
                                'maximumLoadCapacity',
                                'Maximum Load Capacity',
                                number: true,
                              ),
                              _input(
                                'averageFleetAge',
                                'Average Fleet Age',
                                number: true,
                              ),
                            ]),
                          ),
                        ],
                        const Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: Text(
                            'Upload Documents',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ),
                        Container(
                          margin: const EdgeInsets.only(bottom: 24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          padding: const EdgeInsets.all(24),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Upload Documents & Files',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: Color(0xFF1E293B),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Add your documents here, and you can upload...',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Container(
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF8FAFC),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: const Color(
                                            0xFF6366F1,
                                          ).withValues(alpha: 0.5),
                                          width: 1.5,
                                        ),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 24,
                                      ),
                                      alignment: Alignment.center,
                                      child: Column(
                                        children: [
                                          const Icon(
                                            Icons.folder,
                                            size: 36,
                                            color: Color(0xFF3B82F6),
                                          ),
                                          const SizedBox(height: 12),
                                          OutlinedButton(
                                            onPressed: c.uploading.value
                                                ? null
                                                : c.pickDocuments,
                                            style: OutlinedButton.styleFrom(
                                              side: const BorderSide(
                                                color: Color(0xFF3B82F6),
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 24,
                                                    vertical: 8,
                                                  ),
                                            ),
                                            child: Text(
                                              c.uploading.value
                                                  ? 'Uploading…'
                                                  : 'Browse files',
                                              style: const TextStyle(
                                                color: Color(0xFF3B82F6),
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'Only support .jpg, .png and .svg and zip files',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF94A3B8),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 24),
                              Expanded(
                                child: Obx(
                                  () => Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      if (c.documents.isEmpty)
                                        const Text(
                                          'No documents attached.',
                                          style: TextStyle(
                                            color: Color(0xFF64748B),
                                            fontSize: 12,
                                          ),
                                        ),
                                      ...c.documents.map(
                                        (doc) => Container(
                                          margin: const EdgeInsets.only(
                                            bottom: 12,
                                          ),
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            border: Border.all(
                                              color: const Color(0xFFE2E8F0),
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.all(
                                                  8,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.red.withValues(
                                                    alpha: 0.1,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: const Icon(
                                                  Icons.picture_as_pdf,
                                                  color: Colors.red,
                                                  size: 24,
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      '${doc['name'] ?? 'Document'}',
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 12,
                                                        color: Color(
                                                          0xFF1E293B,
                                                        ),
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(height: 2),
                                                    const Text(
                                                      '5.3 MB',
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        color: Color(
                                                          0xFF94A3B8,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              IconButton(
                                                icon: const Icon(
                                                  Icons.cancel,
                                                  color: Color(0xFFCBD5E1),
                                                  size: 20,
                                                ),
                                                onPressed: c.uploading.value
                                                    ? null
                                                    : () => c.documents.remove(
                                                        doc,
                                                      ),
                                                padding: EdgeInsets.zero,
                                                constraints:
                                                    const BoxConstraints(),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      if (c.uploading.value)
                                        LinearProgressIndicator(
                                          value: c.uploadProgress.value == 0
                                              ? null
                                              : c.uploadProgress.value,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        _card(
                          'Internal Notes',
                          _input(
                            'internalNotes',
                            'Client requested work completion before Friday inspection. Ensure safety compliance checklist is completed before closure.',
                            required: false,
                            lines: 4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    ),
  );

  Widget _equipmentRow(int index) {
    final item = c.equipment[index];
    final selected = (item['equipmentName'] ?? '').toString();
    final names = {
      'Flatbed trucks',
      'Dry Vans',
      'Reefer',
      'Flatbed',
      'Box Truck',
      'Step Deck',
      if (selected.isNotEmpty) selected,
    };
    return Padding(
      key: ObjectKey(item),
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Select Equipment',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: selected.isEmpty ? null : selected,
                  isExpanded: true,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF334155),
                  ),
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFF4F46E5)),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    isDense: true,
                  ),
                  items: names
                      .map(
                        (name) =>
                            DropdownMenuItem(value: name, child: Text(name)),
                      )
                      .toList(),
                  onChanged: (value) => item['equipmentName'] = value,
                  validator: (value) =>
                      value == null ? 'Select equipment' : null,
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Add Quantity',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  initialValue: '${item['quantity'] ?? ''}',
                  keyboardType: TextInputType.number,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF334155),
                  ),
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFF4F46E5)),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    isDense: true,
                  ),
                  onChanged: (value) => item['quantity'] = value,
                  validator: (value) =>
                      (int.tryParse(value ?? '') ?? 0) < 1 ? 'Minimum 1' : null,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: InkWell(
              onTap: () => c.equipment.removeAt(index),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.red.withValues(alpha: 0.1),
                ),
                child: const Icon(Icons.close, color: Colors.red, size: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
