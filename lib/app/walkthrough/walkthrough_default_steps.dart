import 'package:flutter/material.dart';
import '../routes/app_routes.dart';
import 'models/walkthrough_step.dart';
import 'walkthrough_keys.dart';
import 'walkthrough_manager.dart';

/// Pre-configured walkthrough step definitions covering:
/// 1. Plant Dashboard & Command Center
/// 2. Left Navigation Drawer (every menu item and section header)
/// 3. Deep-Dive Module Walkthroughs (Deliveries, Freight, Projects, Load Planning, Shippers, QR Labels, Chat)
class WalkthroughDefaultSteps {
  WalkthroughDefaultSteps._();

  /// Builds the complete Primary Walkthrough (Dashboard + Left Sidebar).
  static List<WalkthroughStep> buildDashboardAndDrawerSteps(BuildContext context) {
    return [
      // ============================================================
      // PART 1: PLANT DASHBOARD OVERVIEW
      // ============================================================
      WalkthroughStep(
        id: 'step_greeting_header',
        title: 'Plant Operations Command Center',
        description:
            'Monitor real-time manufacturing progress, shift operations, plant notices, and scheduled building dispatches from this centralized dashboard.',
        targetKey: WalkthroughKeys.dashboardGreeting,
        borderRadius: BorderRadius.circular(16),
        padding: const EdgeInsets.all(8),
        tooltipPosition: TooltipPosition.bottom,
        voiceText:
            'Welcome to the Plant Operations Command Center. Monitor real-time manufacturing progress, shift operations, plant notices, and building dispatches.',
      ),

      WalkthroughStep(
        id: 'step_top_metrics',
        title: 'Production KPI Metrics',
        description:
            'Track high-level plant performance at a glance: Active Projects in fabrication, Closed Projects, Drawings & Approvals awaiting engineering review, and Project Timelines.',
        targetKey: WalkthroughKeys.dashboardMetrics,
        borderRadius: BorderRadius.circular(14),
        padding: const EdgeInsets.all(6),
        tooltipPosition: TooltipPosition.bottom,
        voiceText:
            'Track production KPI metrics: Active Projects in fabrication, Closed Projects, pending Drawing Approvals, and Project Timelines.',
        deepDivePrompt:
            'Want an in-depth walkthrough of all building projects, structural specifications, and blueprint revisions?',
        deepDiveButtonLabel: 'Explore Projects in Depth (3 min)',
        onDeepDive: () {
          WalkthroughManager.instance.exploreModuleInDepth(
            context,
            tourId: 'projects_module',
            targetRoute: AppRoutes.projects,
          );
        },
      ),

      WalkthroughStep(
        id: 'step_production_overview',
        title: 'Production Overview & Filters',
        description:
            'Analyze plant fabrication throughput and order velocity. Toggle between Daily, Weekly, and Monthly time filters to monitor component fabrication volume against target milestones.',
        targetKey: WalkthroughKeys.dashboardProductionOverview,
        borderRadius: BorderRadius.circular(14),
        padding: const EdgeInsets.all(8),
        tooltipPosition: TooltipPosition.bottom,
        voiceText:
            'Analyze plant throughput and order velocity with Daily, Weekly, and Monthly filters to compare fabrication output against target milestones.',
      ),

      WalkthroughStep(
        id: 'step_three_columns',
        title: 'Operations Panel: Shippers, Alerts & Carriers',
        description:
            'A unified 3-column operations hub displaying: Incoming Shipper Files from raw steel suppliers, Urgent Plant Alerts for immediate shop-floor attention, and Active Freight Carriers.',
        targetKey: WalkthroughKeys.dashboardThreeColumns,
        borderRadius: BorderRadius.circular(14),
        padding: const EdgeInsets.all(8),
        tooltipPosition: TooltipPosition.bottom,
        voiceText:
            'The Operations Panel provides quick visibility into incoming Shipper Files, urgent Plant Alerts, and assigned Freight Carriers.',
      ),

      WalkthroughStep(
        id: 'step_recent_shipper_files',
        title: 'Recent Shipper Quotations',
        description:
            'Review incoming vendor quotation files for steel beams, fasteners, and cladding. Inspect quoted prices, delivery lead times, and vendor terms before generating purchase orders.',
        targetKey: WalkthroughKeys.dashboardRecentShipperFiles,
        borderRadius: BorderRadius.circular(14),
        padding: const EdgeInsets.all(8),
        tooltipPosition: TooltipPosition.top,
        voiceText:
            'Review incoming vendor quotation files for steel components, verify pricing and lead times, and initiate purchase orders.',
        deepDivePrompt:
            'Want a complete walkthrough of vendor quotes, price comparisons, and purchase order generation?',
        deepDiveButtonLabel: 'Explore Quotations in Depth (3 min)',
        onDeepDive: () {
          WalkthroughManager.instance.exploreModuleInDepth(
            context,
            tourId: 'shipper_files_module',
            targetRoute: AppRoutes.shipperFiles,
          );
        },
      ),

      WalkthroughStep(
        id: 'step_drawing_approval_table',
        title: 'Drawing & Quotation Approval Table',
        description:
            'Track customer approval status on stamped architectural drawings and engineering revisions. Ensure all structural calculations are certified prior to beginning shop fabrication.',
        targetKey: WalkthroughKeys.dashboardApprovalTable,
        borderRadius: BorderRadius.circular(14),
        padding: const EdgeInsets.all(8),
        tooltipPosition: TooltipPosition.top,
        voiceText:
            'Track customer approval status on stamped architectural drawings and engineering revisions to ensure drawings are certified before fabrication.',
      ),

      WalkthroughStep(
        id: 'step_appbar_controls',
        title: 'Plant Header & Left Sidebar Access',
        description:
            'Use the menu button to expand the Left Navigation Drawer, view logged-in plant supervisor credentials, access plant alert popovers, and inspect operational logs.',
        targetKey: WalkthroughKeys.appBarMenu,
        borderRadius: BorderRadius.circular(12),
        padding: const EdgeInsets.all(6),
        tooltipPosition: TooltipPosition.bottom,
        voiceText:
            'Use the menu button to expand the Left Navigation Drawer and access all plant management modules, settings, and logs.',
      ),

      // ============================================================
      // PART 2: LEFT SIDEBAR NAVIGATION DRAWER
      // ============================================================
      WalkthroughStep(
        id: 'step_drawer_open',
        title: 'Left Navigation Drawer',
        description:
            'The primary navigation backbone for plant operations. Categorized into Load Planning, Delivery Management, Costing Masters, Logistics Networks, and Real-Time Communications.',
        onBeforeStep: () async {
          WalkthroughKeys.homeScaffoldKey.currentState?.openDrawer();
          await Future<void>.delayed(const Duration(milliseconds: 300));
        },
        targetKey: WalkthroughKeys.drawerDashboard,
        borderRadius: BorderRadius.circular(10),
        padding: const EdgeInsets.all(4),
        tooltipPosition: TooltipPosition.right,
        voiceText:
            'Here is the Left Navigation Drawer, your navigation backbone categorized into Load Planning, Delivery, Costings, Logistics, and Communications.',
      ),

      WalkthroughStep(
        id: 'step_drawer_dashboard',
        title: 'Navigation: Dashboard',
        description:
            'Quick shortcut to return to the Plant Operations Command Center at any time from any module.',
        targetKey: WalkthroughKeys.drawerDashboard,
        borderRadius: BorderRadius.circular(10),
        padding: const EdgeInsets.all(4),
        tooltipPosition: TooltipPosition.right,
        voiceText:
            'Dashboard menu item returns you to the main operations overview from any screen in the application.',
      ),

      WalkthroughStep(
        id: 'step_drawer_projects',
        title: 'Navigation: Projects',
        description:
            'Inspect the active portfolio of pre-engineered steel building projects, building footprints, eave heights, roof pitches, customer delivery addresses, and revision histories.',
        targetKey: WalkthroughKeys.drawerProjects,
        borderRadius: BorderRadius.circular(10),
        padding: const EdgeInsets.all(4),
        tooltipPosition: TooltipPosition.right,
        voiceText:
            'The Projects module manages pre-engineered steel building specifications, structural dimensions, blueprints, and project timelines.',
        deepDivePrompt:
            'Want to inspect live building dimensions, search filters, and drawing attachments in the Projects module?',
        deepDiveButtonLabel: 'Explore Projects in Depth (3 min)',
        onDeepDive: () {
          WalkthroughKeys.homeScaffoldKey.currentState?.closeDrawer();
          WalkthroughManager.instance.exploreModuleInDepth(
            context,
            tourId: 'projects_module',
            targetRoute: AppRoutes.projects,
          );
        },
      ),

      WalkthroughStep(
        id: 'step_drawer_header_load_planning',
        title: 'Section: Load Planning & Staging',
        description:
            'Covers the engineering preparation before steel leaves the shop floor: Bill of Materials parsing, vendor quotes, trailer loading optimization, packing manifests, and QR tags.',
        targetKey: WalkthroughKeys.drawerHeaderLoadPlanning,
        borderRadius: BorderRadius.circular(8),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        tooltipPosition: TooltipPosition.right,
        voiceText:
            'The Load Planning section encompasses all engineering and staging preparation before steel is loaded onto flatbed trailers.',
      ),

      WalkthroughStep(
        id: 'step_drawer_uploaded_bom_files',
        title: 'Submenu: Uploaded BOM Files',
        description:
            'Import and parse Bill of Materials files (BOM), verify framing member counts (columns, rafters, purlins, girts), and run automated revision diff comparisons.',
        targetKey: WalkthroughKeys.drawerUploadedBomFiles,
        borderRadius: BorderRadius.circular(10),
        padding: const EdgeInsets.all(4),
        tooltipPosition: TooltipPosition.right,
        voiceText:
            'Uploaded BOM Files allows importing and parsing Bill of Materials files to verify steel parts and run automated revision comparisons.',
      ),

      WalkthroughStep(
        id: 'step_drawer_shipper_quotations',
        title: 'Submenu: Shipper Quotations',
        description:
            'Manage quotation files submitted by steel fabricators and material suppliers. Compare price-per-pound and fabrication turnarounds before awarding contracts.',
        targetKey: WalkthroughKeys.drawerShipperQuotations,
        borderRadius: BorderRadius.circular(10),
        padding: const EdgeInsets.all(4),
        tooltipPosition: TooltipPosition.right,
        voiceText:
            'Shipper Quotations manages vendor bids and fabricator pricing to help you evaluate quotes and create purchase orders.',
      ),

      WalkthroughStep(
        id: 'step_drawer_load_planning',
        title: 'Submenu: Load Planning & Optimizer',
        description:
            'Plan and simulate flatbed truckloads using the Truckload Optimizer. Automatically balance axle weights, respect highway gross limits (80,000 lbs), and arrange bundle stacking orders.',
        targetKey: WalkthroughKeys.drawerLoadPlanning,
        borderRadius: BorderRadius.circular(10),
        padding: const EdgeInsets.all(4),
        tooltipPosition: TooltipPosition.right,
        voiceText:
            'Load Planning utilizes our truckload optimizer to balance axle weights, verify trailer dimensions, and sequence structural components.',
        deepDivePrompt:
            'Want to walk through the Truckload Optimizer, weight distributions, and trailer loading simulations?',
        deepDiveButtonLabel: 'Explore Load Planning in Depth (3 min)',
        onDeepDive: () {
          WalkthroughKeys.homeScaffoldKey.currentState?.closeDrawer();
          WalkthroughManager.instance.exploreModuleInDepth(
            context,
            tourId: 'load_planning_module',
            targetRoute: AppRoutes.loadPlanning,
          );
        },
      ),

      WalkthroughStep(
        id: 'step_drawer_packing_list',
        title: 'Submenu: Packing List',
        description:
            'Generate itemized packing lists for every truckload. Verification checklist for warehouse staging crews ensuring zero missing structural members or fastener boxes.',
        targetKey: WalkthroughKeys.drawerPackingList,
        borderRadius: BorderRadius.circular(10),
        padding: const EdgeInsets.all(4),
        tooltipPosition: TooltipPosition.right,
        voiceText:
            'Packing List generates detailed manifests for staging and yard crews to ensure all components are verified before dispatch.',
      ),

      WalkthroughStep(
        id: 'step_drawer_qr_labels',
        title: 'Submenu: QR Labels & Part Tagging',
        description:
            'Generate weatherproof QR code labels for structural steel bundles and hardware crates. Field erectors scan labels on site to instantly locate erection blueprint details.',
        targetKey: WalkthroughKeys.drawerQrLabels,
        borderRadius: BorderRadius.circular(10),
        padding: const EdgeInsets.all(4),
        tooltipPosition: TooltipPosition.right,
        voiceText:
            'QR Labels creates printable weatherproof barcode tags for bundles and parts, enabling instant scanning and identification on construction sites.',
        deepDivePrompt:
            'Want to learn how to generate, print, and batch-export QR barcode tags for fabrication bundles?',
        deepDiveButtonLabel: 'Explore QR Labels in Depth (2 min)',
        onDeepDive: () {
          WalkthroughKeys.homeScaffoldKey.currentState?.closeDrawer();
          WalkthroughManager.instance.exploreModuleInDepth(
            context,
            tourId: 'qr_labels_module',
            targetRoute: AppRoutes.qrLabels,
          );
        },
      ),

      WalkthroughStep(
        id: 'step_drawer_header_delivery',
        title: 'Section: Delivery Management',
        description:
            'End-to-end logistics coordination: freight bidding marketplace, carrier assignment, delivery calendar scheduling, Bill of Lading generation, and delivery locking.',
        targetKey: WalkthroughKeys.drawerHeaderDelivery,
        borderRadius: BorderRadius.circular(8),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        tooltipPosition: TooltipPosition.right,
        voiceText:
            'The Delivery Management section oversees carrier bidding, delivery schedules, shipping paperwork, and dispatch status.',
      ),

      WalkthroughStep(
        id: 'step_drawer_freight_loads',
        title: 'Submenu: Freight Loads & Bidding',
        description:
            'Post open freight loads to the bidding marketplace. Certified freight carriers submit competitive bids for flatbed and step-deck hauls to job sites across the country.',
        targetKey: WalkthroughKeys.drawerFreightLoads,
        borderRadius: BorderRadius.circular(10),
        padding: const EdgeInsets.all(4),
        tooltipPosition: TooltipPosition.right,
        voiceText:
            'Freight Loads posts shipping requests to certified logistics carriers, allowing you to review bids and select optimal rates.',
        deepDivePrompt:
            'Want a detailed walkthrough of posting freight requests, reviewing carrier bids, and awarding freight contracts?',
        deepDiveButtonLabel: 'Explore Freight Bidding in Depth (3 min)',
        onDeepDive: () {
          WalkthroughKeys.homeScaffoldKey.currentState?.closeDrawer();
          WalkthroughManager.instance.exploreModuleInDepth(
            context,
            tourId: 'freight_loads_module',
            targetRoute: AppRoutes.freightLoads,
          );
        },
      ),

      WalkthroughStep(
        id: 'step_drawer_awarded_loads',
        title: 'Submenu: Awarded Loads',
        description:
            'Track loads that have been officially contracted to freight carriers. Confirm driver details, pickup appointments, and monitor transit to the customer destination.',
        targetKey: WalkthroughKeys.drawerAwardedLoads,
        borderRadius: BorderRadius.circular(10),
        padding: const EdgeInsets.all(4),
        tooltipPosition: TooltipPosition.right,
        voiceText:
            'Awarded Loads tracks freight loads under active carrier contract, confirming driver details and pickup schedules.',
      ),

      WalkthroughStep(
        id: 'step_drawer_deliveries_calendar',
        title: 'Submenu: Deliveries Calendar',
        description:
            'Visual calendar view showing upcoming deliveries by date. Avoid staging yard bottlenecks by spacing out heavy truckload pickups across work shifts.',
        targetKey: WalkthroughKeys.drawerDeliveriesCalendar,
        borderRadius: BorderRadius.circular(10),
        padding: const EdgeInsets.all(4),
        tooltipPosition: TooltipPosition.right,
        voiceText:
            'Deliveries Calendar provides a calendar view of scheduled dispatches to balance yard staging and crane operations.',
      ),

      WalkthroughStep(
        id: 'step_drawer_all_deliveries',
        title: 'Submenu: All Deliveries & Tracking',
        description:
            'The central control table for all active, scheduled, and completed plant deliveries. Features Delivery Locking to prevent unauthorized changes once a load is staged.',
        targetKey: WalkthroughKeys.drawerAllDeliveries,
        borderRadius: BorderRadius.circular(10),
        padding: const EdgeInsets.all(4),
        tooltipPosition: TooltipPosition.right,
        voiceText:
            'All Deliveries provides comprehensive tracking for every shipment, complete with delivery locking, driver assignments, and Bill of Lading generation.',
        deepDivePrompt:
            'Want a complete deep dive into delivery filtering, delivery locking, rescheduling, and document generation?',
        deepDiveButtonLabel: 'Explore Deliveries in Depth (4 min)',
        onDeepDive: () {
          WalkthroughKeys.homeScaffoldKey.currentState?.closeDrawer();
          WalkthroughManager.instance.exploreModuleInDepth(
            context,
            tourId: 'all_deliveries_module',
            targetRoute: AppRoutes.allDeliveries,
          );
        },
      ),

      WalkthroughStep(
        id: 'step_drawer_notification_details',
        title: 'Submenu: Notification Details',
        description:
            'Audit log of automated delivery notifications, dispatch alerts, ETA updates sent to customer site contacts, and driver status pings.',
        targetKey: WalkthroughKeys.drawerNotificationDetails,
        borderRadius: BorderRadius.circular(10),
        padding: const EdgeInsets.all(4),
        tooltipPosition: TooltipPosition.right,
        voiceText:
            'Notification Details records delivery alerts, automated customer status updates, and carrier dispatch notifications.',
      ),

      WalkthroughStep(
        id: 'step_drawer_header_costings',
        title: 'Section: Costings & Price Masters',
        description:
            'Maintain raw steel material master prices, fabrication labor rates, and missing item cost overrides to safeguard plant gross margins.',
        targetKey: WalkthroughKeys.drawerHeaderCostings,
        borderRadius: BorderRadius.circular(8),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        tooltipPosition: TooltipPosition.right,
        voiceText:
            'The Costings section manages steel price masters, component rates, and missing pricing overrides.',
      ),

      WalkthroughStep(
        id: 'step_drawer_costings',
        title: 'Submenu: Item Cost List',
        description:
            'Centralized pricing catalog for primary columns, rafters, anchor bolts, purlins, wall sheeting, and insulation packages.',
        targetKey: WalkthroughKeys.drawerCostings,
        borderRadius: BorderRadius.circular(10),
        padding: const EdgeInsets.all(4),
        tooltipPosition: TooltipPosition.right,
        voiceText:
            'Item Cost List displays base component prices and allows pricing adjustments across all structural steel categories.',
      ),

      WalkthroughStep(
        id: 'step_drawer_header_logistics',
        title: 'Section: Logistics & Partner Networks',
        description:
            'Manage your certified directory of external material vendors, secondary steel fabricators, and certified freight motor carriers.',
        targetKey: WalkthroughKeys.drawerHeaderLogistics,
        borderRadius: BorderRadius.circular(8),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        tooltipPosition: TooltipPosition.right,
        voiceText:
            'Logistics manages your trusted network of material suppliers, fabrication vendors, and certified freight carriers.',
      ),

      WalkthroughStep(
        id: 'step_drawer_shippers',
        title: 'Submenu: Shippers Directory',
        description:
            'Directory of fabricators and raw material suppliers. View vendor ratings, contact personnel, active purchase orders, and performance history.',
        targetKey: WalkthroughKeys.drawerShippers,
        borderRadius: BorderRadius.circular(10),
        padding: const EdgeInsets.all(4),
        tooltipPosition: TooltipPosition.right,
        voiceText:
            'Shippers Directory lists certified suppliers, fabricator contacts, active purchase orders, and vendor reliability ratings.',
        deepDivePrompt:
            'Want to walk through vendor company profiles, contact details, and shipper order generation?',
        deepDiveButtonLabel: 'Explore Shippers in Depth (3 min)',
        onDeepDive: () {
          WalkthroughKeys.homeScaffoldKey.currentState?.closeDrawer();
          WalkthroughManager.instance.exploreModuleInDepth(
            context,
            tourId: 'shippers_module',
            targetRoute: AppRoutes.shippersList,
          );
        },
      ),

      WalkthroughStep(
        id: 'step_drawer_freight_carriers',
        title: 'Submenu: Freight Carriers',
        description:
            'List of approved trucking and logistics companies. Verify DOT safety compliance, active cargo insurance certificates, and equipment types (flatbed, conestoga, step-deck).',
        targetKey: WalkthroughKeys.drawerFreightCarriers,
        borderRadius: BorderRadius.circular(10),
        padding: const EdgeInsets.all(4),
        tooltipPosition: TooltipPosition.right,
        voiceText:
            'Freight Carriers manages approved trucking partners, verifying active cargo insurance and DOT compliance.',
      ),

      WalkthroughStep(
        id: 'step_drawer_communication',
        title: 'Navigation: Plant Communication (Chat)',
        description:
            'Real-time communication channels connecting plant managers, detailers, and field erection crews. Attach photos from the shop floor and clarify technical specs instantly.',
        targetKey: WalkthroughKeys.drawerCommunication,
        borderRadius: BorderRadius.circular(10),
        padding: const EdgeInsets.all(4),
        tooltipPosition: TooltipPosition.right,
        voiceText:
            'Communication connects the plant team directly with project managers and field erectors for real-time problem resolution.',
        deepDivePrompt:
            'Want to inspect active project channels, real-time shop chat, and document sharing in the Chat module?',
        deepDiveButtonLabel: 'Explore Plant Chat in Depth (2 min)',
        onDeepDive: () {
          WalkthroughKeys.homeScaffoldKey.currentState?.closeDrawer();
          WalkthroughManager.instance.exploreModuleInDepth(
            context,
            tourId: 'chat_module',
            targetRoute: AppRoutes.chat,
          );
        },
      ),

      WalkthroughStep(
        id: 'step_drawer_notifications',
        title: 'Navigation: Notifications',
        description:
            'Operational notification center recording critical alerts: carrier bid submissions, drawing approvals, schedule modifications, and delivery confirmations.',
        targetKey: WalkthroughKeys.drawerNotifications,
        borderRadius: BorderRadius.circular(10),
        padding: const EdgeInsets.all(4),
        tooltipPosition: TooltipPosition.right,
        onAfterStep: () async {
          // Close the drawer smoothly upon finishing the sidebar tour
          WalkthroughKeys.homeScaffoldKey.currentState?.closeDrawer();
          await Future<void>.delayed(const Duration(milliseconds: 300));
        },
        voiceText:
            'Notifications records all critical plant events, drawing sign-offs, and logistics alerts. You are now ready to explore Steel Building Depot Plant Panel!',
      ),
    ];
  }

  // ============================================================
  // PART 3: DEEP-DIVE MODULE WALKTHROUGHS (Real Functionality)
  // ============================================================

  /// Deep Dive Module 1: All Deliveries & Tracking (`AppRoutes.allDeliveries`)
  static List<WalkthroughStep> buildDeliveryModuleSteps(BuildContext context) {
    return [
      WalkthroughStep(
        id: 'del_header',
        title: 'Delivery Management & Tracking',
        description:
            'Comprehensive dispatch dashboard. Filter loads by status (Pending, Scheduled, Dispatched, Delivered, Locked) and manage shipments across all building sites.',
        targetKey: WalkthroughKeys.deliveriesHeader,
        borderRadius: BorderRadius.circular(12),
        padding: const EdgeInsets.all(8),
        tooltipPosition: TooltipPosition.bottom,
        voiceText:
            'Welcome to Delivery Management. Track every outbound shipment, filter by delivery status, and coordinate dispatch schedules.',
      ),
      WalkthroughStep(
        id: 'del_stats',
        title: 'Delivery Performance Stats',
        description:
            'Eight real-time KPI cards summarizing Total Shipments, Loads In Transit, Delivered On Time, Rescheduled Deliveries, and Locked Loads.',
        targetKey: WalkthroughKeys.deliveriesStatsGrid,
        borderRadius: BorderRadius.circular(14),
        padding: const EdgeInsets.all(8),
        tooltipPosition: TooltipPosition.bottom,
        voiceText:
            'Review key dispatch indicators including in-transit loads, completed deliveries, and locked shipments.',
      ),
      WalkthroughStep(
        id: 'del_search',
        title: 'Search & Action Bar',
        description:
            'Quickly search deliveries by Job #, Customer Name, or Destination City. Export manifests to Excel or PDF with one click.',
        targetKey: WalkthroughKeys.deliveriesSearchBar,
        borderRadius: BorderRadius.circular(10),
        padding: const EdgeInsets.all(6),
        tooltipPosition: TooltipPosition.bottom,
        voiceText:
            'Search deliveries by job number, customer, or destination, and export shipping summaries to Excel or PDF.',
      ),
      WalkthroughStep(
        id: 'del_table',
        title: 'Delivery Manifest Table & Locking',
        description:
            'Inspect truckload details, driver contacts, and Bill of Lading documents. Toggle Delivery Lock to prevent accidental rescheduling once a truck is staged.',
        targetKey: WalkthroughKeys.deliveriesDataTable,
        borderRadius: BorderRadius.circular(12),
        padding: const EdgeInsets.all(8),
        tooltipPosition: TooltipPosition.top,
        voiceText:
            'Inspect trailer details, view driver info, and toggle Delivery Lock to safeguard staged shipments before departure.',
      ),
    ];
  }

  /// Deep Dive Module 2: Freight Loads & Bidding (`AppRoutes.freightLoads`)
  static List<WalkthroughStep> buildFreightLoadsModuleSteps(BuildContext context) {
    return [
      WalkthroughStep(
        id: 'freight_header',
        title: 'Freight Loads Marketplace',
        description:
            'Manage open freight loads posted for carrier bidding. Verify trailer requirements (Flatbed, Step-deck) and origin-destination routes.',
        targetKey: WalkthroughKeys.freightHeader,
        borderRadius: BorderRadius.circular(12),
        padding: const EdgeInsets.all(8),
        tooltipPosition: TooltipPosition.bottom,
        voiceText:
            'Welcome to Freight Loads. Post shipping requests, review equipment requirements, and manage carrier bidding.',
      ),
      WalkthroughStep(
        id: 'freight_stats',
        title: 'Active Freight Bids Summary',
        description:
            'Track total loads requiring transport, pending carrier bids, awarded contracts, and average price-per-mile rates.',
        targetKey: WalkthroughKeys.freightStatsRow,
        borderRadius: BorderRadius.circular(12),
        padding: const EdgeInsets.all(6),
        tooltipPosition: TooltipPosition.bottom,
        voiceText:
            'Track pending bids, awarded freight contracts, and transport costs across your shipping lanes.',
      ),
      WalkthroughStep(
        id: 'freight_table',
        title: 'Carrier Bid Comparison & Awarding',
        description:
            'Evaluate incoming carrier quotes, compare carrier ratings and equipment specifications, and award the freight contract to the best bidder.',
        targetKey: WalkthroughKeys.freightLoadsTable,
        borderRadius: BorderRadius.circular(12),
        padding: const EdgeInsets.all(8),
        tooltipPosition: TooltipPosition.top,
        voiceText:
            'Compare incoming carrier bids, check carrier insurance and safety scores, and award the haul to the winning carrier.',
      ),
    ];
  }

  /// Deep Dive Module 3: Projects Portfolio (`AppRoutes.projects`)
  static List<WalkthroughStep> buildProjectsModuleSteps(BuildContext context) {
    return [
      WalkthroughStep(
        id: 'proj_header',
        title: 'Building Projects Portfolio',
        description:
            'Central repository for all customer building contracts. Manage building footprints, engineering calculations, and production schedules.',
        targetKey: WalkthroughKeys.projectsHeader,
        borderRadius: BorderRadius.circular(12),
        padding: const EdgeInsets.all(8),
        tooltipPosition: TooltipPosition.bottom,
        voiceText:
            'The Projects module manages pre-engineered building specifications, customer contracts, and fabrication schedules.',
      ),
      WalkthroughStep(
        id: 'proj_stats',
        title: 'Project Status Overview',
        description:
            'KPI cards summarizing Total Projects, Active in Fabrication, Pending Approvals, and Canceled or On-Hold orders.',
        targetKey: WalkthroughKeys.projectsStatCards,
        borderRadius: BorderRadius.circular(12),
        padding: const EdgeInsets.all(6),
        tooltipPosition: TooltipPosition.bottom,
        voiceText:
            'Monitor project status breakdowns across design, engineering review, fabrication, and final erection.',
      ),
      WalkthroughStep(
        id: 'proj_table',
        title: 'Specifications & Blueprint Access',
        description:
            'Review building dimensions (Width x Length x Eave Height), roof slopes, and frame types. Click action icons to inspect stamped drawings and BOM lists.',
        targetKey: WalkthroughKeys.projectsDataTable,
        borderRadius: BorderRadius.circular(12),
        padding: const EdgeInsets.all(8),
        tooltipPosition: TooltipPosition.top,
        voiceText:
            'Review building dimensions and framing specs, and access certified architectural blueprints and Bill of Materials files.',
      ),
    ];
  }

  /// Deep Dive Module 4: Load Planning & Truckload Optimizer (`AppRoutes.loadPlanning`)
  static List<WalkthroughStep> buildLoadPlanningModuleSteps(BuildContext context) {
    return [
      WalkthroughStep(
        id: 'lp_header',
        title: 'Truckload Optimizer & Planning',
        description:
            'Optimize steel loading across multi-trailer shipments. Calculate axle weight distribution and sequence heavy framing members.',
        targetKey: WalkthroughKeys.loadPlanningHeader,
        borderRadius: BorderRadius.circular(12),
        padding: const EdgeInsets.all(8),
        tooltipPosition: TooltipPosition.bottom,
        voiceText:
            'Welcome to Load Planning. Optimize truckload weight distribution and arrange steel bundles for safe highway transport.',
      ),
      WalkthroughStep(
        id: 'lp_table',
        title: 'Load Planning Projects & Manifests',
        description:
            'Select a project to simulate trailer stacking. Ensure gross vehicle weight remains under legal limits while maximizing trailer volume.',
        targetKey: WalkthroughKeys.loadPlanningTable,
        borderRadius: BorderRadius.circular(12),
        padding: const EdgeInsets.all(8),
        tooltipPosition: TooltipPosition.top,
        voiceText:
            'Select a project to generate optimized truckload plans, ensuring weight compliance and efficient job-site unloading.',
      ),
    ];
  }

  /// Deep Dive Module 5: Shippers Directory (`AppRoutes.shippersList`)
  static List<WalkthroughStep> buildShippersModuleSteps(BuildContext context) {
    return [
      WalkthroughStep(
        id: 'shippers_header',
        title: 'Certified Shippers & Vendors',
        description:
            'Manage authorized steel fabrication shops, raw plate suppliers, and hardware distributors supplying materials to the plant.',
        targetKey: WalkthroughKeys.shippersHeader,
        borderRadius: BorderRadius.circular(12),
        padding: const EdgeInsets.all(8),
        tooltipPosition: TooltipPosition.bottom,
        voiceText:
            'Manage certified material vendors and steel fabrication partners supplying parts for your building projects.',
      ),
      WalkthroughStep(
        id: 'shippers_table',
        title: 'Vendor Profiles & Order Issuance',
        description:
            'Inspect vendor performance metrics, contact personnel, and generate direct fabrication purchase orders.',
        targetKey: WalkthroughKeys.shippersTable,
        borderRadius: BorderRadius.circular(12),
        padding: const EdgeInsets.all(8),
        tooltipPosition: TooltipPosition.top,
        voiceText:
            'Review vendor performance, track fulfillment history, and generate direct fabrication purchase orders.',
      ),
    ];
  }

  /// Deep Dive Module 6: QR Labels (`AppRoutes.qrLabels`)
  static List<WalkthroughStep> buildQrLabelsModuleSteps(BuildContext context) {
    return [
      WalkthroughStep(
        id: 'qr_header',
        title: 'QR Code Label Generator',
        description:
            'Batch generate scannable QR tags for primary steel bundles, secondary framing crates, and loose bolt packages.',
        targetKey: WalkthroughKeys.qrLabelsHeader,
        borderRadius: BorderRadius.circular(12),
        padding: const EdgeInsets.all(8),
        tooltipPosition: TooltipPosition.bottom,
        voiceText:
            'Generate weatherproof QR barcode labels for structural steel bundles and hardware crates.',
      ),
      WalkthroughStep(
        id: 'qr_grid',
        title: 'Bundle Tagging & Export',
        description:
            'Print industrial sticker labels or export PDFs for shop-floor label printers. Enables mobile scanning on the construction site.',
        targetKey: WalkthroughKeys.qrLabelsGrid,
        borderRadius: BorderRadius.circular(12),
        padding: const EdgeInsets.all(8),
        tooltipPosition: TooltipPosition.top,
        voiceText:
            'Export and print barcode tags for warehouse labeling and quick verification on construction sites.',
      ),
    ];
  }

  /// Deep Dive Module 7: Plant Communication (`AppRoutes.chat`)
  static List<WalkthroughStep> buildChatModuleSteps(BuildContext context) {
    return [
      WalkthroughStep(
        id: 'chat_sidebar',
        title: 'Project Communication Channels',
        description:
            'Dedicated chat threads for every active building project. Communicate directly with customer engineers, detailers, and field erectors.',
        targetKey: WalkthroughKeys.chatSidebar,
        borderRadius: BorderRadius.circular(12),
        padding: const EdgeInsets.all(8),
        tooltipPosition: TooltipPosition.right,
        voiceText:
            'Dedicated communication channels keep technical inquiries, revision notes, and job-site updates organized by project.',
      ),
      WalkthroughStep(
        id: 'chat_thread',
        title: 'Real-Time Message Stream & Attachments',
        description:
            'Send real-time updates, share shop-floor photographs of fabricated columns, and exchange annotated PDF drawings.',
        targetKey: WalkthroughKeys.chatThread,
        borderRadius: BorderRadius.circular(12),
        padding: const EdgeInsets.all(8),
        tooltipPosition: TooltipPosition.top,
        voiceText:
            'Share real-time fabrication updates, attach photos directly from the shop floor, and resolve site questions immediately.',
      ),
    ];
  }
}
