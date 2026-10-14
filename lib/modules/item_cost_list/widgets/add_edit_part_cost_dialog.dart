import 'package:flutter/material.dart';
import '../model/item_cost_model.dart';

const costCategories = <String>[
  'Insulation',
  'Joist',
  'Panels',
  'TRIM',
  'Mastic',
  'Screws',
  'ABolts',
  'CLIPS',
  'Cable',
  'Flange_Brace',
  'Jambs',
  'DCOL',
  'ZGIRT',
  'OPEN CHANNEL',
  'EaveStruts',
  'ACCESSORIES',
  'SKTLIGHT',
  'ANGL1',
  'TS_PANEL',
  'frames',
];

class AddEditPartCostDialog extends StatefulWidget {
  final ItemCostModel? itemToEdit;
  final Future<void> Function(ItemCostModel item) onSave;

  const AddEditPartCostDialog({
    super.key,
    this.itemToEdit,
    required this.onSave,
  });

  @override
  State<AddEditPartCostDialog> createState() => _AddEditPartCostDialogState();
}

class _AddEditPartCostDialogState extends State<AddEditPartCostDialog> {
  final formKey = GlobalKey<FormState>();

  late String category = widget.itemToEdit?.category ?? '';
  late String unit = widget.itemToEdit?.costUnit ?? '';

  late final partNameCtrl = TextEditingController(text: widget.itemToEdit?.partName ?? '');
  late final partColorCtrl = TextEditingController(text: widget.itemToEdit?.partColor ?? '');
  late final mbsCostCtrl = TextEditingController(text: widget.itemToEdit?.mbsCost?.toString() ?? '');
  late final marketCostCtrl = TextEditingController(text: widget.itemToEdit?.currentMarketCost?.toString() ?? '');
  late final laborCostCtrl = TextEditingController(text: widget.itemToEdit?.laborCost.toString() ?? '0');
  late final additionalCostCtrl = TextEditingController(text: widget.itemToEdit?.additionalCost.toString() ?? '0');
  late final materialCostCtrl = TextEditingController(text: widget.itemToEdit?.materialCost.toString() ?? '0');
  late final descriptionCtrl = TextEditingController(text: widget.itemToEdit?.description ?? '');

  bool saving = false;
  String error = '';

  @override
  void dispose() {
    partNameCtrl.dispose();
    partColorCtrl.dispose();
    mbsCostCtrl.dispose();
    marketCostCtrl.dispose();
    laborCostCtrl.dispose();
    additionalCostCtrl.dispose();
    materialCostCtrl.dispose();
    descriptionCtrl.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving || !formKey.currentState!.validate()) return;
    setState(() {
      saving = true;
      error = '';
    });

    double parseNum(String val) => double.tryParse(val.trim()) ?? 0.0;

    try {
      await widget.onSave(
        ItemCostModel(
          id: widget.itemToEdit?.id ?? '',
          category: category,
          partName: partNameCtrl.text.trim(),
          partColor: category == 'frames' ? '' : (partColorCtrl.text.trim().isEmpty ? '--' : partColorCtrl.text.trim()),
          costUnit: unit,
          mbsCost: parseNum(mbsCostCtrl.text),
          currentMarketCost: parseNum(marketCostCtrl.text),
          laborCost: parseNum(laborCostCtrl.text),
          additionalCost: parseNum(additionalCostCtrl.text),
          materialCost: parseNum(materialCostCtrl.text),
          description: descriptionCtrl.text.trim(),
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
        });
      }
    }
  }

  Widget _buildLabel(String text, {bool isRequired = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1E293B),
          ),
          children: isRequired
              ? const [
                  TextSpan(
                    text: ' *',
                    style: TextStyle(
                      color: Color(0xFFEF4444),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ]
              : null,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    bool hasPrefixDollar = false,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
      prefixIcon: hasPrefixDollar
          ? const Padding(
              padding: EdgeInsets.only(left: 12, right: 6),
              child: Text(
                '\$',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF64748B),
                ),
              ),
            )
          : null,
      prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFEF4444)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titleText = widget.itemToEdit == null ? 'Add New Part Cost' : 'Edit Part Cost';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        width: 560,
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Modal Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      titleText,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    IconButton(
                      onPressed: saving ? null : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, size: 20, color: Color(0xFF64748B)),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(height: 1, color: Color(0xFFE2E8F0)),
                const SizedBox(height: 16),

                if (error.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      error,
                      style: const TextStyle(color: Color(0xFFDC2626), fontSize: 13),
                    ),
                  ),
                ],

                // Category
                _buildLabel('Category', isRequired: true),
                DropdownButtonFormField<String>(
                  initialValue: category.isEmpty ? null : category,
                  decoration: _inputDecoration(hintText: 'Select Category'),
                  icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF64748B)),
                  items: <String>{...costCategories, if (category.isNotEmpty) category}
                      .map((val) => DropdownMenuItem(value: val, child: Text(val)))
                      .toList(),
                  validator: (val) => val == null || val.isEmpty ? 'Select a category' : null,
                  onChanged: saving ? null : (val) => setState(() => category = val ?? ''),
                ),
                const SizedBox(height: 14),

                // Part Name
                _buildLabel('Part Name', isRequired: true),
                TextFormField(
                  controller: partNameCtrl,
                  enabled: !saving,
                  decoration: _inputDecoration(hintText: 'e.g. CUSTOM_PART_01'),
                  validator: (val) => val == null || val.trim().isEmpty ? 'Part name is required' : null,
                ),
                const SizedBox(height: 14),

                // Row: Part Color & Cost Unit
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (category != 'frames') ...[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Part Color'),
                            TextFormField(
                              controller: partColorCtrl,
                              enabled: !saving,
                              decoration: _inputDecoration(hintText: "e.g. M (Defaults to '--')"),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('Cost Unit', isRequired: true),
                          DropdownButtonFormField<String>(
                            initialValue: unit.isEmpty ? null : unit,
                            decoration: _inputDecoration(hintText: 'Select Unit'),
                            icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF64748B)),
                            items: <String>{'FT', 'LB', 'EA', if (unit.isNotEmpty) unit}
                                .map((val) => DropdownMenuItem(value: val, child: Text(val)))
                                .toList(),
                            validator: (val) => val == null || val.isEmpty ? 'Select a unit' : null,
                            onChanged: saving ? null : (val) => unit = val ?? '',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Row: MBS Cost & Current Market Cost
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('MBS Cost', isRequired: true),
                          TextFormField(
                            controller: mbsCostCtrl,
                            enabled: !saving,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: _inputDecoration(hintText: 'e.g. 3.50', hasPrefixDollar: true),
                            validator: (val) {
                              final parsed = double.tryParse(val ?? '');
                              return parsed == null || parsed <= 0 ? 'Enter a valid cost' : null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('Current Market Cost', isRequired: true),
                          TextFormField(
                            controller: marketCostCtrl,
                            enabled: !saving,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: _inputDecoration(hintText: 'e.g. 4.20', hasPrefixDollar: true),
                            validator: (val) {
                              final parsed = double.tryParse(val ?? '');
                              return parsed == null || parsed <= 0 ? 'Enter a valid cost' : null;
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Row: Labor Cost & Additional Cost
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('Labor Cost', isRequired: true),
                          TextFormField(
                            controller: laborCostCtrl,
                            enabled: !saving,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: _inputDecoration(hintText: '0', hasPrefixDollar: true),
                            validator: (val) {
                              final parsed = double.tryParse(val ?? '');
                              return parsed == null || parsed < 0 ? 'Enter a valid cost' : null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('Additional Cost', isRequired: true),
                          TextFormField(
                            controller: additionalCostCtrl,
                            enabled: !saving,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: _inputDecoration(hintText: '0', hasPrefixDollar: true),
                            validator: (val) {
                              final parsed = double.tryParse(val ?? '');
                              return parsed == null || parsed < 0 ? 'Enter a valid cost' : null;
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Row: Material Cost
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('Material Cost', isRequired: true),
                          TextFormField(
                            controller: materialCostCtrl,
                            enabled: !saving,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: _inputDecoration(hintText: '0', hasPrefixDollar: true),
                            validator: (val) {
                              final parsed = double.tryParse(val ?? '');
                              return parsed == null || parsed < 0 ? 'Enter a valid cost' : null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(child: SizedBox()),
                  ],
                ),
                const SizedBox(height: 14),

                // Description
                _buildLabel('Description', isRequired: true),
                TextFormField(
                  controller: descriptionCtrl,
                  enabled: !saving,
                  decoration: _inputDecoration(hintText: 'e.g. Custom trim piece'),
                  validator: (val) => val == null || val.trim().isEmpty ? 'Description is required' : null,
                ),
                const SizedBox(height: 24),

                // Actions Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: saving ? null : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          color: Color(0xFF334155),
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: saving ? null : save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6366F1),
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                      ),
                      child: Text(
                        saving ? 'Saving…' : 'Save',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
