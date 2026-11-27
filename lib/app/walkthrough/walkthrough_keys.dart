import 'package:flutter/material.dart';

/// Centralized GlobalKey registry for the Steel Building Depot – Plant Panel walkthrough.
class WalkthroughKeys {
  WalkthroughKeys._();

  // -------------------------------------------------------------
  // Scaffold & Shell Keys
  // -------------------------------------------------------------
  /// ScaffoldState key for controlling the Left Navigation Drawer programmatically.
  static final GlobalKey<ScaffoldState> homeScaffoldKey = GlobalKey<ScaffoldState>(
    debugLabel: 'walkthrough_home_scaffold',
  );

  // -------------------------------------------------------------
  // Dashboard & AppBar Keys
  // -------------------------------------------------------------
  static final GlobalKey appBarMenu = GlobalKey(debugLabel: 'walkthrough_app_bar_menu');
  static final GlobalKey appBarUserInfo = GlobalKey(debugLabel: 'walkthrough_app_bar_user_info');
  static final GlobalKey appBarNotifications = GlobalKey(debugLabel: 'walkthrough_app_bar_notifications');

  static final GlobalKey dashboardGreeting = GlobalKey(debugLabel: 'walkthrough_dashboard_greeting');
  static final GlobalKey dashboardMetrics = GlobalKey(debugLabel: 'walkthrough_dashboard_metrics');
  static final GlobalKey dashboardProductionOverview = GlobalKey(debugLabel: 'walkthrough_dashboard_production_overview');
  static final GlobalKey dashboardThreeColumns = GlobalKey(debugLabel: 'walkthrough_dashboard_three_columns');
  static final GlobalKey dashboardRecentShipperFiles = GlobalKey(debugLabel: 'walkthrough_dashboard_recent_shipper_files');
  static final GlobalKey dashboardApprovalTable = GlobalKey(debugLabel: 'walkthrough_dashboard_approval_table');

  // -------------------------------------------------------------
  // Left Sidebar / Navigation Drawer Keys
  // -------------------------------------------------------------
  static final GlobalKey drawerDashboard = GlobalKey(debugLabel: 'walkthrough_drawer_dashboard');
  static final GlobalKey drawerProjects = GlobalKey(debugLabel: 'walkthrough_drawer_projects');
  
  static final GlobalKey drawerHeaderLoadPlanning = GlobalKey(debugLabel: 'walkthrough_drawer_header_load_planning');
  static final GlobalKey drawerUploadedBomFiles = GlobalKey(debugLabel: 'walkthrough_drawer_uploaded_bom_files');
  static final GlobalKey drawerShipperQuotations = GlobalKey(debugLabel: 'walkthrough_drawer_shipper_quotations');
  static final GlobalKey drawerLoadPlanning = GlobalKey(debugLabel: 'walkthrough_drawer_load_planning');
  static final GlobalKey drawerPackingList = GlobalKey(debugLabel: 'walkthrough_drawer_packing_list');
  static final GlobalKey drawerQrLabels = GlobalKey(debugLabel: 'walkthrough_drawer_qr_labels');

  static final GlobalKey drawerHeaderDelivery = GlobalKey(debugLabel: 'walkthrough_drawer_header_delivery');
  static final GlobalKey drawerFreightLoads = GlobalKey(debugLabel: 'walkthrough_drawer_freight_loads');
  static final GlobalKey drawerAwardedLoads = GlobalKey(debugLabel: 'walkthrough_drawer_awarded_loads');
  static final GlobalKey drawerDeliveriesCalendar = GlobalKey(debugLabel: 'walkthrough_drawer_deliveries_calendar');
  static final GlobalKey drawerAllDeliveries = GlobalKey(debugLabel: 'walkthrough_drawer_all_deliveries');
  static final GlobalKey drawerNotificationDetails = GlobalKey(debugLabel: 'walkthrough_drawer_notification_details');

  static final GlobalKey drawerHeaderCostings = GlobalKey(debugLabel: 'walkthrough_drawer_header_costings');
  static final GlobalKey drawerCostings = GlobalKey(debugLabel: 'walkthrough_drawer_costings');

  static final GlobalKey drawerHeaderLogistics = GlobalKey(debugLabel: 'walkthrough_drawer_header_logistics');
  static final GlobalKey drawerShippers = GlobalKey(debugLabel: 'walkthrough_drawer_shippers');
  static final GlobalKey drawerFreightCarriers = GlobalKey(debugLabel: 'walkthrough_drawer_freight_carriers');

  static final GlobalKey drawerCommunication = GlobalKey(debugLabel: 'walkthrough_drawer_communication');
  static final GlobalKey drawerNotifications = GlobalKey(debugLabel: 'walkthrough_drawer_notifications');

  // -------------------------------------------------------------
  // Deep Dive Module Keys: All Deliveries
  // -------------------------------------------------------------
  static final GlobalKey deliveriesHeader = GlobalKey(debugLabel: 'walkthrough_deliveries_header');
  static final GlobalKey deliveriesStatsGrid = GlobalKey(debugLabel: 'walkthrough_deliveries_stats_grid');
  static final GlobalKey deliveriesSearchBar = GlobalKey(debugLabel: 'walkthrough_deliveries_search_bar');
  static final GlobalKey deliveriesAdvancedFilters = GlobalKey(debugLabel: 'walkthrough_deliveries_advanced_filters');
  static final GlobalKey deliveriesDataTable = GlobalKey(debugLabel: 'walkthrough_deliveries_data_table');

  // -------------------------------------------------------------
  // Deep Dive Module Keys: Freight Loads & Bidding
  // -------------------------------------------------------------
  static final GlobalKey freightHeader = GlobalKey(debugLabel: 'walkthrough_freight_header');
  static final GlobalKey freightStatsRow = GlobalKey(debugLabel: 'walkthrough_freight_stats_row');
  static final GlobalKey freightFilterRow = GlobalKey(debugLabel: 'walkthrough_freight_filter_row');
  static final GlobalKey freightLoadsTable = GlobalKey(debugLabel: 'walkthrough_freight_loads_table');

  // -------------------------------------------------------------
  // Deep Dive Module Keys: Projects
  // -------------------------------------------------------------
  static final GlobalKey projectsHeader = GlobalKey(debugLabel: 'walkthrough_projects_header');
  static final GlobalKey projectsStatCards = GlobalKey(debugLabel: 'walkthrough_projects_stat_cards');
  static final GlobalKey projectsToolbar = GlobalKey(debugLabel: 'walkthrough_projects_toolbar');
  static final GlobalKey projectsDataTable = GlobalKey(debugLabel: 'walkthrough_projects_data_table');

  // -------------------------------------------------------------
  // Deep Dive Module Keys: Load Planning
  // -------------------------------------------------------------
  static final GlobalKey loadPlanningHeader = GlobalKey(debugLabel: 'walkthrough_load_planning_header');
  static final GlobalKey loadPlanningFilter = GlobalKey(debugLabel: 'walkthrough_load_planning_filter');
  static final GlobalKey loadPlanningTable = GlobalKey(debugLabel: 'walkthrough_load_planning_table');

  // -------------------------------------------------------------
  // Deep Dive Module Keys: Shippers & Quotations
  // -------------------------------------------------------------
  static final GlobalKey shippersHeader = GlobalKey(debugLabel: 'walkthrough_shippers_header');
  static final GlobalKey shippersSearchBox = GlobalKey(debugLabel: 'walkthrough_shippers_search_box');
  static final GlobalKey shippersTable = GlobalKey(debugLabel: 'walkthrough_shippers_table');

  // -------------------------------------------------------------
  // Deep Dive Module Keys: QR Labels
  // -------------------------------------------------------------
  static final GlobalKey qrLabelsHeader = GlobalKey(debugLabel: 'walkthrough_qr_labels_header');
  static final GlobalKey qrLabelsGrid = GlobalKey(debugLabel: 'walkthrough_qr_labels_grid');

  // -------------------------------------------------------------
  // Deep Dive Module Keys: Communication / Chat
  // -------------------------------------------------------------
  static final GlobalKey chatSidebar = GlobalKey(debugLabel: 'walkthrough_chat_sidebar');
  static final GlobalKey chatThread = GlobalKey(debugLabel: 'walkthrough_chat_thread');
}
