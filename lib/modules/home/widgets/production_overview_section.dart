import 'package:flutter/material.dart';
import '../../../app/utils/app_colors.dart';
import '../model/dashboard_models.dart';

class ProductionOverviewSection extends StatelessWidget {
  final List<ProductionOverviewModel> overviewItems;
  final String activeFilterLabel;
  final String activeFilterValue;
  final bool isLoading;
  final Function(String) onFilterChanged;

  const ProductionOverviewSection({
    super.key,
    required this.overviewItems,
    required this.activeFilterLabel,
    required this.activeFilterValue,
    this.isLoading = false,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Production Overview ($activeFilterLabel)',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E4E6)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isLoading) ...[
                      const SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: activeFilterValue,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Color(0xFF637381)),
                    elevation: 6,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF212B36),
                    ),
                    onChanged: (String? newValue) {
                      if (newValue != null) {
                        onFilterChanged(newValue);
                      }
                    },
                    items: const [
                      DropdownMenuItem(
                        value: 'today',
                        child: Text('Today'),
                      ),
                      DropdownMenuItem(
                        value: 'week',
                        child: Text('This Week'),
                      ),
                      DropdownMenuItem(
                        value: 'month',
                        child: Text('This Month'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedOpacity(
            opacity: isLoading ? 0.6 : 1.0,
            duration: const Duration(milliseconds: 200),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: List.generate(overviewItems.length, (index) {
                  final item = overviewItems[index];
                  return SizedBox(
                    width: 175,
                    child: Container(
                      margin: EdgeInsets.only(
                        right: index == overviewItems.length - 1 ? 0 : 12.0,
                      ),
                      padding: const EdgeInsets.all(14.0),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.7)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Image.asset(
                              item.iconAsset,
                              color: Colors.white,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Icon(Icons.insert_drive_file_outlined, color: Colors.white, size: 18),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item.value,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
