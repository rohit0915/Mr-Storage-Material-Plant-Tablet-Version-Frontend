import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/utils/app_colors.dart';
import '../../../app/utils/app_logger.dart';
import '../../../app/widgets/app_back_button.dart';
import '../../../app/walkthrough/walkthrough_keys.dart';
import '../../home/widgets/app_drawer.dart';
import '../../home/widgets/dashboard_app_bar.dart';
import '../controller/chat_controller.dart';
import '../widgets/chat_empty_view.dart';
import '../widgets/chat_info_panel.dart';
import '../widgets/chat_sidebar.dart';
import '../widgets/chat_thread_view.dart';
import '../widgets/new_chat_dialog.dart';

class ChatView extends GetView<ChatController> {
  const ChatView({super.key});

  @override
  Widget build(BuildContext context) {
    AppLogger.info('[DirectChat] ChatView rendered on screen');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.resolveTargetChatFromRoute();
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            // Top Navigation Bar (Fixed at top)
            const DashboardAppBar(),

            // Header Toolbar with Back Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Builder(builder: (context) {
                final bool showBack = AppBackButton.shouldShow(context);
                return Row(
                  children: [
                    if (showBack) ...[
                      const AppBackButton(),
                      const SizedBox(width: 12),
                    ],
                    const Text(
                    'Chat & Collaboration',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              );
            }),
          ),

            // Chat Split Layout
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 12, right: 12, bottom: 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Row(
                    children: [
                      // Left Sidebar
                      Container(
                        key: WalkthroughKeys.chatSidebar,
                        child: ChatSidebar(
                          onNewChatPressed: () {
                            Get.dialog(const NewChatDialog());
                          },
                        ),
                      ),

                      // Center Chat Content & Right Side Panel Overlay
                      Expanded(
                        child: Container(
                          key: WalkthroughKeys.chatThread,
                          child: Stack(
                            fit: StackFit.expand,
                            alignment: Alignment.centerRight,
                            children: [
                              // Base Content
                              Positioned.fill(
                                child: Obx(() {
                                if (controller.selectedChat.value == null) {
                                  return const ChatEmptyView();
                                }
                                if (controller.isHistoryLoading.value) {
                                  return Container(
                                    color: Colors.white,
                                    child: const Center(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          CircularProgressIndicator(),
                                          SizedBox(height: 16),
                                          Text(
                                            'Loading chat history...',
                                            style: TextStyle(
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }
                                if (controller.historyError.isNotEmpty) {
                                  return Container(
                                    color: Colors.white,
                                    child: Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const Icon(
                                            Icons.error_outline,
                                            color: Colors.red,
                                            size: 48,
                                          ),
                                          const SizedBox(height: 16),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 24,
                                            ),
                                            child: Text(
                                              'Failed to load chat: ${controller.historyError.value}',
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                color: Colors.red,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          ElevatedButton(
                                            onPressed: () =>
                                                controller.loadHistory(
                                                  controller
                                                      .selectedChat
                                                      .value!,
                                                ),
                                            child: const Text('Retry'),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }
                                return const ChatThreadView();
                              }),
                            ),

                            // Overlay barrier
                            Obx(() {
                              if (controller.isSidePanelOpen.value &&
                                  controller.selectedChat.value != null) {
                                return Positioned.fill(
                                  child: GestureDetector(
                                    onTap: controller.closeSidePanel,
                                    behavior: HitTestBehavior.opaque,
                                    child: Container(
                                      color: Colors.black.withValues(
                                        alpha: 0.3,
                                      ),
                                    ),
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            }),

                            // Right Side Info Panel
                            Obx(() {
                              if (controller.isSidePanelOpen.value &&
                                  controller.selectedChat.value != null) {
                                return Align(
                                  alignment: Alignment.centerRight,
                                  child: ChatInfoPanel(
                                    onAddMemberPressed: () {
                                      AppLogger.info('Group membership is managed by your administrator.');
                                    },
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            }),
                          ],
                        ),
                      ),
                    ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
