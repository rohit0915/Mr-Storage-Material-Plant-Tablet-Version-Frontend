import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/utils/app_colors.dart';
import '../controller/chat_controller.dart';
import '../model/chat_model.dart';

class ChatThreadView extends StatefulWidget {
  const ChatThreadView({super.key});

  @override
  State<ChatThreadView> createState() => _ChatThreadViewState();
}

class _ChatThreadViewState extends State<ChatThreadView> {
  final ChatController controller = Get.find<ChatController>();
  String? _lastChatId;
  int _lastMessageCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        controller.scrollToBottom(animate: false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      try {
        final chat = controller.selectedChat.value;
        if (chat == null) return const SizedBox.shrink();

        final currentId = chat.id;
        final currentCount = chat.messages.length;
        if (currentId != _lastChatId) {
          _lastChatId = currentId;
          _lastMessageCount = currentCount;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) controller.scrollToBottom(animate: false);
          });
        } else if (currentCount > _lastMessageCount) {
          _lastMessageCount = currentCount;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) controller.scrollToBottom(animate: true);
          });
        } else {
          _lastMessageCount = currentCount;
        }

        return Container(
          color: const Color(0xFFF8FAFC), // Light gray background like web
          child: Column(
            children: [
              // Chat Top Bar / Header
              InkWell(
                onTap: controller.toggleSidePanel,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 72),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: chat.iconBgColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(chat.icon, color: chat.iconColor, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              chat.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              chat.type == ChatTab.departments
                                  ? '${chat.members.length} members • Group'
                                  : 'Direct message',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          controller.isSidePanelOpen.value
                              ? Icons.info
                              : Icons.info_outline,
                          color: const Color(0xFF64748B),
                          size: 24,
                        ),
                        onPressed: controller.toggleSidePanel,
                        tooltip: 'View Info',
                      ),
                    ],
                  ),
                ),
              ),

              // Scrollable Message History List
              Expanded(
                child: chat.messages.isEmpty
                    ? const Center(
                        child: Text(
                          'No messages yet',
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    : ScrollConfiguration(
                        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                        child: ListView.separated(
                          controller: controller.messageScrollController,
                          padding: const EdgeInsets.only(
                            left: 20,
                            right: 20,
                            top: 16,
                            bottom: 24,
                          ),
                          physics: const BouncingScrollPhysics(),
                          itemCount: chat.messages.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 16),
                          itemBuilder: (context, index) {
                            try {
                              return _buildMessageItem(
                                chat.messages[index],
                                index == 0 ||
                                    _date(chat.messages[index].timestamp) !=
                                        _date(chat.messages[index - 1].timestamp),
                              );
                            } catch (e) {
                              return Text(
                                'Error in msg: $e',
                                style: const TextStyle(color: Colors.red),
                              );
                            }
                          },
                        ),
                      ),
              ),

              Obx(
                () => controller.isTeamTyping.value
                    ? Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          '${controller.typingUserName.value} is typing...',
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              Obx(
                () => Column(
                  children: [
                    if (controller.isUploading.value)
                      const LinearProgressIndicator(),
                    Wrap(
                      children: controller.pendingAttachments
                          .map(
                            (file) => InputChip(
                              label: Text(file['name'].toString()),
                              onDeleted: () =>
                                  controller.pendingAttachments.remove(file),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
              // Bottom Active Message Input Composer
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: Color(0xFFE2E8F0), width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.attach_file_rounded,
                        color: Color(0xFF64748B),
                      ),
                      onPressed: controller.isUploading.value
                          ? null
                          : controller.attachFile,
                    ),
                    Expanded(
                      child: Container(
                        height: 48,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9), // Light gray input bg
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: controller.messageInputController,
                                onChanged: controller.handleTypingChanged,
                                onSubmitted: (_) {
                                  controller.setTyping(false);
                                  controller.sendMessage();
                                },
                                decoration: InputDecoration(
                                  hintText: 'Message ${chat.name}...',
                                  hintStyle: const TextStyle(
                                    fontSize: 14,
                                    color: Color(0xFF94A3B8),
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.only(
                                    bottom: 4,
                                  ),
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.sentiment_satisfied_alt_rounded,
                              color: Color(0xFF94A3B8),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    InkWell(
                      onTap: controller.sendMessage,
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        height: 48,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          color: const Color(0xFF818CF8), // Purple send button
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(
                              Icons.send_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Send',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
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
        );
      } catch (e, stack) {
        return Container(
          color: Colors.white,
          child: Center(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Error rendering ChatThreadView:\n$e\n$stack',
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            ),
          ),
        );
      }
    });
  }

  List<Widget> _attachments(ChatMessage message) =>
      message.attachments.map((file) {
        final uri = Uri.tryParse(file['url']?.toString() ?? '');
        final valid =
            uri != null && (uri.scheme == 'https' || uri.scheme == 'http');
        return TextButton.icon(
          onPressed: valid
              ? () => launchUrl(uri, mode: LaunchMode.externalApplication)
              : null,
          icon: const Icon(Icons.attach_file),
          label: Text(file['name']?.toString() ?? 'Attachment'),
          style: TextButton.styleFrom(
            foregroundColor: message.isMe ? Colors.white : AppColors.primary,
          ),
        );
      }).toList();

  String _date(String value) {
    final date = DateTime.tryParse(value)?.toLocal();
    return date == null ? '' : DateFormat('d MMM yyyy').format(date);
  }

  String _time(String value) {
    final date = DateTime.tryParse(value)?.toLocal();
    return date == null ? '' : DateFormat('HH:mm').format(date);
  }

  Widget _buildMessageItem(ChatMessage message, bool showDateSeparator) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(
        'msg_${message.id.isNotEmpty ? message.id : message.timestamp}_${message.text}',
      ),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      builder: (context, animValue, child) {
        return Transform.translate(
          offset: Offset(0, (1.0 - animValue) * 12),
          child: Opacity(
            opacity: animValue.clamp(0.0, 1.0),
            child: child,
          ),
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDateSeparator)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _date(message.timestamp),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
              ),
            ),
          if (message.isMe)
            _buildSentMessage(message)
          else
            _buildReceivedMessage(message),
        ],
      ),
    );
  }

  Widget _buildSentMessage(ChatMessage message) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: const BoxDecoration(
              color: Color(0xFF4285F4), // Blue bubble
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(4),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                ..._attachments(message),
                Text(
                  message.text,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.white,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _time(message.timestamp),
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.done_all, color: Colors.white, size: 14),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReceivedMessage(ChatMessage message) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          width: 28,
          height: 28,
          margin: const EdgeInsets.only(right: 8),
          decoration: const BoxDecoration(
            color: Color(0xFF94A3B8),
            shape: BoxShape.circle,
          ),
          child: const Center(
            child: Icon(Icons.person, color: Colors.white, size: 16),
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0x0A000000),
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  message.senderName,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                ..._attachments(message),
                Text(
                  message.text,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textPrimary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _time(message.timestamp),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
