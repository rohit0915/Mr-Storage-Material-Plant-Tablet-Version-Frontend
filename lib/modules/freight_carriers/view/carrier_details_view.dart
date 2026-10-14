import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/widgets/app_back_button.dart';
import '../../../app/widgets/common_loader.dart';
import '../../home/widgets/app_drawer.dart';
import '../../home/widgets/dashboard_app_bar.dart';
import '../controller/carrier_details_controller.dart';
import '../../../app/routes/app_routes.dart';

class CarrierDetailsView extends GetView<CarrierDetailsController> {
  const CarrierDetailsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEEF2FF),
      drawer: const AppDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            const DashboardAppBar(),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value || controller.carrierDetails.value == null) {
                  return const CommonLoader();
                }

                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Navigation Bar
                      _buildHeaderToolbar(),
                      const SizedBox(height: 16),

                      // Main 2-Column Content Layout (Left Main Details + Right Sidebar Cards)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Left Main Content
                          Expanded(
                            flex: 8,
                            child: Column(
                              children: [
                                _buildTopVendorCard(),
                                const SizedBox(height: 20),
                                _buildFleetEquipmentCard(),
                                const SizedBox(height: 20),
                                _buildFleetCapacityCard(),
                                const SizedBox(height: 20),
                                _buildAssignedProjectsCard(),
                                const SizedBox(height: 20),
                                _buildFreightHistoryCard(),
                                const SizedBox(height: 20),
                                _buildComplianceCard(),
                              ],
                            ),
                          ),
                          const SizedBox(width: 20),
                          // Right Sidebar Column (Notes)
                          Expanded(
                            flex: 2,
                            child: _buildNotesCard(),
                          ),
                        ],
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

  Widget _buildHeaderToolbar() {
    return Row(
      children: const [
        AppBackButton(),
        SizedBox(width: 16),
        Text(
          'Carriers',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
        ),
      ],
    );
  }

  Widget _buildTopVendorCard() {
    final v = controller.carrierDetails.value!;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    v.carrierId,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF6366F1)),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        v.name,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          children: const [
                            Icon(Icons.circle, size: 8, color: Color(0xFF16A34A)),
                            SizedBox(width: 4),
                            Text('Active', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF16A34A))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              OutlinedButton.icon(
                onPressed: () {
                  // Navigate to Edit Profile
                  Get.toNamed(AppRoutes.editFreightCarrier); // Assuming you might pass id later
                },
                icon: const Icon(Icons.edit_outlined, size: 14, color: Color(0xFF334155)),
                label: const Text('Edit Profile', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF334155))),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: const [
              Icon(Icons.location_on_outlined, size: 14, color: Color(0xFF64748B)),
              SizedBox(width: 4),
              Text('501, Congress Avenue, Downtown, Austin, Texas 78701', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildInfoItem(Icons.email_outlined, 'EMAIL ADDRESS', v.email)),
              Expanded(child: _buildInfoItem(Icons.phone_outlined, 'PHONE', v.phone)),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildInfoItem(null, 'LAST AWARDED', 'Aug 25, 2026')),
              Expanded(child: _buildInfoItem(null, 'SERVICE CATEGORY', v.serviceType)),
              Expanded(child: _buildInfoItem(null, 'AVG RESPONSE TIME', v.respondsTime.isEmpty ? '—' : v.respondsTime)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(IconData? icon, String title, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: const Color(0xFF64748B)),
          const SizedBox(width: 6),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF334155))),
              const SizedBox(height: 4),
              Text(value, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFleetEquipmentCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFE2E8F0))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Fleet & Equipment Details', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildInfoItem(null, 'Flatbed Trucks', '2')),
              Expanded(child: _buildInfoItem(null, 'Dry Vans', '0')),
              Expanded(child: _buildInfoItem(null, 'Refrigerated Trucks', '0')),
              Expanded(child: _buildInfoItem(null, 'Heavy Haul Trailers', '0')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFleetCapacityCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFE2E8F0))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Fleet Capacity', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildInfoItem(null, 'Total Vehicles', '2')),
              Expanded(child: _buildInfoItem(null, 'Maximum Load Capacity', '45,000 lbs')),
              Expanded(child: _buildInfoItem(null, 'Average Fleet Age', '8 Years')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAssignedProjectsCard() {
    return _buildTableCard(
      title: 'Assigned Projects',
      headers: ['Freight ID', 'Route', 'Project', 'Delivery Date', 'Status'],
      rows: [
        ['DEL-0003', 'Allegheny County, Pennsylvania, United States -> Austin County, Texas, United States', 'Wood Workshop', 'Aug 25, 2026', 'Selected'],
        ['DEV-DEL-1786003687167-3', '-> Austin, TX', 'Dev Warehouse One', 'Aug 15, 2026', 'Selected'],
        ['DEV-DEL-1786003687167-1', '-> Austin, TX', 'Dev Warehouse One', 'Jul 15, 2026', 'Selected'],
      ],
    );
  }

  Widget _buildFreightHistoryCard() {
    return _buildTableCard(
      title: 'Freight History',
      headers: ['Freight ID', 'Route', 'Cargo', 'Delivery Date', 'Status'],
      rows: [
        ['DEL-0003', 'Allegheny County, Pennsylvania, United States -> Austin County, Texas, United States', 'Wood Workshop', 'Aug 25, 2026', 'Selected'],
        ['DEV-DEL-1786003687167-3', '-> Austin, TX', 'Dev Warehouse One', 'Aug 15, 2026', 'Selected'],
        ['DEV-DEL-1786003687167-1', '-> Austin, TX', 'Dev Warehouse One', 'Jul 15, 2026', 'Selected'],
      ],
      showPagination: true,
    );
  }

  Widget _buildComplianceCard() {
    return _buildTableCard(
      title: 'Compliance & Certifications',
      headers: ['Name', 'Size', 'Type', 'Expiry Date'],
      rows: [
        ['Screenshot 2026-09-21 at 1.24.37 AM.png', '—', 'Document', '—'],
      ],
    );
  }

  Widget _buildTableCard({required String title, required List<String> headers, required List<List<String>> rows, bool showPagination = false}) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFE2E8F0))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            color: const Color(0xFFF8FAFC),
            child: Row(
              children: headers.map((h) => Expanded(flex: h == 'Route' ? 3 : 2, child: _buildTh(h))).toList(),
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          ...rows.map((row) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Row(
                    children: row.asMap().entries.map((e) {
                      int idx = e.key;
                      String val = e.value;
                      if (headers[idx] == 'Status') {
                        return Expanded(
                          flex: 2,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.transparent,
                                border: Border.all(color: const Color(0xFF16A34A)),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(val, style: const TextStyle(fontSize: 10, color: Color(0xFF16A34A))),
                            ),
                          ),
                        );
                      }
                      bool isLink = headers[idx] == 'Freight ID' || headers[idx] == 'Name';
                      return Expanded(
                        flex: headers[idx] == 'Route' ? 3 : 2,
                        child: isLink && headers[idx] == 'Name'
                            ? Row(children: [const Icon(Icons.picture_as_pdf, size: 14, color: Colors.red), const SizedBox(width: 6), Expanded(child: Text(val, style: const TextStyle(fontSize: 12, color: Color(0xFF1E293B)), overflow: TextOverflow.ellipsis))])
                            : Text(
                                val,
                                style: TextStyle(fontSize: 12, color: isLink ? const Color(0xFF2563EB) : const Color(0xFF64748B), decoration: isLink ? TextDecoration.underline : TextDecoration.none),
                              ),
                      );
                    }).toList(),
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
              ],
            );
          }),
          if (showPagination)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  const Text('Row Per Page', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                  const SizedBox(width: 8),
                  const Text('10', style: TextStyle(fontSize: 12, color: Color(0xFF1E293B))),
                  const Icon(Icons.arrow_drop_down, size: 16, color: Color(0xFF64748B)),
                  const Text('Entries', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                  const Spacer(),
                  const Icon(Icons.chevron_left, size: 16, color: Color(0xFF94A3B8)),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(color: Color(0xFFF97316), shape: BoxShape.circle),
                    child: const Text('1', style: TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right, size: 16, color: Color(0xFF94A3B8)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTh(String label) {
    return Row(
      children: [
        Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF334155))),
        if (label != 'Status' && label != 'Name' && label != 'Size' && label != 'Type') ...[
          const SizedBox(width: 4),
          const Icon(Icons.unfold_more, size: 12, color: Color(0xFF94A3B8)),
        ],
      ],
    );
  }

  Widget _buildNotesCard() {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFE2E8F0))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Notes', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
          ),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Obx(() {
              if (controller.notes.value.isEmpty) {
                return const Text('No notes available for this carrier.', style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8), fontStyle: FontStyle.italic));
              }
              return Text(controller.notes.value, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)));
            }),
          ),
        ],
      ),
    );
  }
}
