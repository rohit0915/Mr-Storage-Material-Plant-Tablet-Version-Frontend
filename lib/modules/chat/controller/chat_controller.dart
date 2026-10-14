import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:mime/mime.dart';
import '../../project_details/repository/project_details_repository.dart';
import 'package:get/get.dart';
import '../../../app/services/plant_socket_service.dart';
import '../../../app/services/shared_pref_service.dart';
import '../../../app/utils/app_logger.dart';
import '../model/chat_model.dart';
import '../repository/chat_repository.dart';
import '../../../app/network/api_client.dart';
import '../../../app/widgets/common_snackbar.dart';

class ChatController extends GetxController {
  ChatController({ChatRepository? repository}) : _repository = repository;
  final ChatRepository? _repository;
  final Rx<ChatTab> activeTab = ChatTab.departments.obs;
  final Rx<DirectSubFilter> activeDirectSubFilter =
      DirectSubFilter.customers.obs;
  final Rx<SidePanelTab> activeSidePanelTab = SidePanelTab.members.obs;
  final Rxn<ChatChannel> selectedChat = Rxn<ChatChannel>();
  final RxBool isSidePanelOpen = false.obs;
  final RxBool isTeamTyping = false.obs;
  final RxString typingUserName = ''.obs;
  StreamSubscription<PlantSocketEvent>? _socketSubscription;
  Timer? _typingTimer;
  Timer? _remoteTypingTimer;
  Timer? _periodicSyncTimer;
  Worker? _connectionWorker;
  int _historyGeneration = 0;

  int get customerChatsCount =>
      directChats.where((c) => c.isCustomerDirect).length;

  int get teamChatsCount =>
      directChats.where((c) => !c.isCustomerDirect).length;

  void selectDirectSubFilter(DirectSubFilter filter) {
    activeDirectSubFilter.value = filter;
  }

  bool get isConnected =>
      Get.isRegistered<PlantSocketService>() &&
      Get.find<PlantSocketService>().isConnected.value;
  bool _typingSent = false;

  final pendingAttachments = <Map<String, dynamic>>[].obs;
  final isUploading = false.obs;

  Future<void> attachFile() async {
    if (isUploading.value || selectedChat.value == null) return;
    final chat = selectedChat.value!;
    isUploading.value = true;
    try {
      final picked = await FilePicker.pickFiles();
      if (picked.isEmpty) return;
      final file = picked.single;
      final bytes = await file.readAsBytes();
      final type = lookupMimeType(file.name) ?? 'application/octet-stream';
      final uploads = ProjectDetailsRepository(
        apiClient: Get.find<ApiClient>(),
      );
      final result = await uploads.createPresignedUpload(
        fileName: file.name,
        fileType: type,
        folder: 'team-chat',
      );
      final url = result['fileUrl']?.toString() ?? '';
      final uploadUrl = result['uploadUrl']?.toString() ?? '';
      if (url.isEmpty || uploadUrl.isEmpty) {
        throw StateError('Upload URL missing.');
      }
      await uploads.uploadToPresignedUrl(
        uploadUrl: uploadUrl,
        bytes: bytes,
        contentType: type,
      );
      if (!isClosed &&
          selectedChat.value?.id == chat.id &&
          selectedChat.value?.type == chat.type) {
        pendingAttachments.add({'url': url, 'name': file.name, 'type': type});
      }
    } catch (_) {
      if (!isClosed) {
        CommonSnackbar.showError(
          title: 'Upload failed',
          message: 'Unable to attach file. Please retry.',
        );
      }
    } finally {
      if (!isClosed) isUploading.value = false;
    }
  }

  final RxString searchQuery = ''.obs;
  final RxString selectedProject = 'All Projects'.obs;

  final TextEditingController messageInputController = TextEditingController();
  final ScrollController messageScrollController = ScrollController();
  final ScrollController sidebarScrollController = ScrollController();

  final RxList<ChatChannel> departmentChannels = <ChatChannel>[].obs;
  final RxList<ChatChannel> directChats = <ChatChannel>[].obs;

  final isLoading = false.obs;
  final isHistoryLoading = false.obs;
  final errorMessage = ''.obs;
  final historyError = ''.obs;
  late final ChatRepository repository =
      _repository ?? ChatRepository(Get.find<ApiClient>());
  Map<String, dynamic> get currentUser {
    if (!Get.isRegistered<SharedPrefService>()) return {};
    final raw = Get.find<SharedPrefService>().getUserData();
    try {
      return Map<String, dynamic>.from(jsonDecode(raw ?? '{}') as Map);
    } catch (_) {
      return {};
    }
  }

  @override
  void onInit() {
    super.onInit();
    AppLogger.info('[DirectChat] ChatController onInit() started');

    loadConversations().then((_) {
      resolveTargetChatFromRoute();
    });

    if (Get.isRegistered<PlantSocketService>()) {
      _socketSubscription = Get.find<PlantSocketService>().listenFor(
        PlantSocketService.allSupportedEvents,
        _handleSocketEvent,
      );
      _connectionWorker = ever<bool>(
        Get.find<PlantSocketService>().isConnected,
        (connected) {
          if (!connected || isClosed) return;
          loadConversations(silent: true);
          final chat = selectedChat.value;
          if (chat != null) loadHistory(chat);
        },
      );
    }

    _startPeriodicSync();
  }

  Future<void> resolveTargetChatFromRoute() async {
    final args = Get.arguments is Map ? (Get.arguments as Map) : null;
    final rawId = (Get.parameters['customerId'] ??
            Get.parameters['id'] ??
            args?['customerId'] ??
            args?['id'])
        ?.toString()
        .trim();
    final targetName = (Get.parameters['name'] ??
            Get.parameters['customerName'] ??
            args?['name'] ??
            args?['customerName'])
        ?.toString()
        .trim();
    final targetType =
        (Get.parameters['type'] ?? args?['type'])?.toString().trim();
    final projectName =
        (Get.parameters['projectName'] ?? args?['projectName'])?.toString().trim() ?? '';

    AppLogger.info(
      '[DirectChat:Step 2] resolveTargetChatFromRoute() -> '
      'rawId: "$rawId", targetName: "$targetName", '
      'targetType: "$targetType", projectName: "$projectName"',
    );

    // Only consider rawId valid if it is not empty and is not just the customer's name
    final targetId = (rawId != null &&
            rawId.isNotEmpty &&
            rawId.toLowerCase() != targetName?.toLowerCase())
        ? rawId
        : null;

    final hasId = targetId != null && targetId.isNotEmpty;
    final hasName = targetName != null && targetName.isNotEmpty;

    if (!hasId && !hasName) {
      if (selectedChat.value == null) {
        final chats = [...directChats, ...departmentChannels];
        if (chats.isNotEmpty) selectChat(chats.first);
      }
      return;
    }

    final isCustomerDirect = targetType == 'customer_direct' ||
        targetType == 'direct' ||
        Get.parameters['customerId'] != null ||
        args?['customerId'] != null;

    if (isCustomerDirect) {
      activeTab.value = ChatTab.direct;
      activeDirectSubFilter.value = DirectSubFilter.customers;

      // 1. Check if the currently selected chat already matches
      if (selectedChat.value != null) {
        final current = selectedChat.value!;
        final idMatches = hasId &&
            (current.customerId == targetId || current.id == targetId);
        final nameMatches = hasName &&
            current.name.trim().toLowerCase() == targetName.toLowerCase();
        if (idMatches || nameMatches) {
          AppLogger.info(
            '[DirectChat:Step 2] Currently selected chat already matches -> ID: "${current.id}", CustomerId: "${current.customerId}"',
          );
          if (current.type != activeTab.value) {
            activeTab.value = current.type;
          }
          return;
        }
      }

      // 2. Search existing directChats for customer match
      ChatChannel? matchedChat;
      if (hasId) {
        matchedChat = directChats.firstWhereOrNull(
          (c) => c.customerId == targetId || c.id == targetId,
        );
      }
      if (matchedChat == null && hasName) {
        matchedChat = directChats.firstWhereOrNull(
          (c) => c.name.trim().toLowerCase() == targetName.toLowerCase(),
        );
      }

      if (matchedChat == null && hasName) {
        try {
          final userList = await repository.users(search: targetName);
          final matchedUser = userList.firstWhereOrNull(
            (u) =>
                (u['name'] ?? '').toString().trim().toLowerCase() ==
                targetName.toLowerCase(),
          );
          if (matchedUser != null) {
            final userId =
                (matchedUser['_id'] ?? matchedUser['id'] ?? '').toString();
            if (userId.isNotEmpty) {
              matchedChat = ChatChannel(
                id: userId,
                customerId: userId,
                name: matchedUser['name']?.toString() ?? targetName,
                type: ChatTab.direct,
                isCustomerDirect: true,
                icon: Icons.person,
                iconColor: Colors.white,
                iconBgColor: const Color(0xFF2563EB),
                unreadCount: 0,
                subtitle: projectName.isNotEmpty
                    ? 'Project: $projectName'
                    : 'Customer',
                description: projectName.isNotEmpty
                    ? 'Project: $projectName'
                    : 'Direct chat with customer',
                isOnline: matchedUser['isOnline'] == true,
                members: [],
                files: [],
                messages: [],
              );
              directChats.insert(0, matchedChat);
            }
          }
        } catch (_) {}
      }

      if (matchedChat != null) {
        AppLogger.info(
          '[DirectChat:Step 2] Matched customer direct chat -> ID: "${matchedChat.id}", CustomerId: "${matchedChat.customerId}"',
        );
        selectChat(matchedChat);
        return;
      }

      // 3. Create fresh customer direct chat channel
      final channelId = hasId ? targetId : 'cust_${DateTime.now().millisecondsSinceEpoch}';

      // Check if a chat for this customer already exists before inserting
      final existing = directChats.firstWhereOrNull(
        (c) =>
            (hasId && (c.customerId == targetId || c.id == targetId)) ||
            (hasName && c.name.trim().toLowerCase() == targetName.toLowerCase()),
      );
      if (existing != null) {
        AppLogger.info(
          '[DirectChat:Step 2] Selecting existing chat without duplicate -> ID: "${existing.id}", Name: "${existing.name}"',
        );
        selectChat(existing);
        return;
      }

      AppLogger.info(
        '[DirectChat:Step 2] Created Customer Direct Chat channel -> ID: "$channelId", Name: "$targetName"',
      );
      final newChat = ChatChannel(
        id: channelId,
        customerId: hasId ? targetId : channelId,
        name: hasName ? targetName : 'Customer',
        type: ChatTab.direct,
        isCustomerDirect: true,
        icon: Icons.person,
        iconColor: Colors.white,
        iconBgColor: const Color(0xFF2563EB),
        unreadCount: 0,
        subtitle: projectName.isNotEmpty ? 'Project: $projectName' : 'Customer',
        description: projectName.isNotEmpty
            ? 'Project: $projectName'
            : 'Direct chat with customer',
        isOnline: false,
        members: [],
        files: [],
        messages: [],
      );
      directChats.insert(0, newChat);
      selectChat(newChat);
      return;
    }

    // Fallback for staff group channels
    final isDirect = targetType == 'direct';
    if (isDirect) {
      activeTab.value = ChatTab.direct;
    }
    final searchPool = isDirect
        ? [...directChats, ...departmentChannels]
        : [...departmentChannels, ...directChats];

    ChatChannel? matchedChat;
    if (hasId) {
      matchedChat = searchPool.firstWhereOrNull((c) => c.id == targetId);
    }
    if (matchedChat == null && hasName) {
      matchedChat = searchPool.firstWhereOrNull(
        (c) => c.name.trim().toLowerCase() == targetName.toLowerCase(),
      );
    }

    if (matchedChat != null) {
      activeTab.value = matchedChat.type;
      selectChat(matchedChat);
    }
  }

  ChatChannel channelFromApi(Map<String, dynamic> row) {
    final group = row['type'] == 'group';
    final id = (group ? row['groupId'] : row['userId'] ?? row['_id']).toString();
    final custId = (!group ? (row['customerId'] ?? row['userId'] ?? row['_id']) : '').toString();
    return ChatChannel(
      id: id,
      customerId: custId,
      name: row['name']?.toString() ?? '',
      type: group ? ChatTab.departments : ChatTab.direct,
      icon: group ? Icons.groups : Icons.person,
      iconColor: Colors.white,
      iconBgColor: const Color(0xFF2563EB),
      unreadCount: (row['unreadCount'] as num?)?.toInt() ?? 0,
      subtitle: row['lastMessage']?.toString() ?? row['role']?.toString() ?? '',
      description: row['description']?.toString() ?? '',
      isOnline: row['isOnline'] == true,
      members: [],
      files: [],
      messages: [],
    );
  }

  bool _isSilentSyncing = false;
  bool _isSilentHistorySyncing = false;

  void _startPeriodicSync() {
    if (Get.testMode) return;
    _periodicSyncTimer?.cancel();
    int tick = 0;
    _periodicSyncTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (isClosed) return;
      tick++;
      _silentSyncSelectedChat();
      if (tick % 3 == 0) {
        loadConversations(silent: true);
      }
    });
  }

  Future<void> _silentSyncSelectedChat() async {
    final chat = selectedChat.value;
    if (chat == null || isHistoryLoading.value || _isSilentHistorySyncing || isClosed) return;
    final isCustomer = chat.isCustomerDirect || chat.customerId.isNotEmpty;
    final targetId = isCustomer
        ? (chat.customerId.isNotEmpty ? chat.customerId : chat.id)
        : chat.id;
    if (targetId.isEmpty) return;

    _isSilentHistorySyncing = true;
    try {
      if (isCustomer) {
        final rows = await repository.customerDirectMessages(targetId);
        if (selectedChat.value?.id != chat.id || isClosed) return;
        final fetched = rows.map(_customerMessage).toList()
          ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
        final currentMessages = selectedChat.value!.messages;

        bool hasNew = false;
        final merged = List<ChatMessage>.from(currentMessages);
        for (final m in fetched) {
          final tempIndex = merged.indexWhere(
            (cur) =>
                cur.id.startsWith('msg_') &&
                cur.isMe == m.isMe &&
                cur.text == m.text,
          );
          if (tempIndex != -1) {
            merged[tempIndex] = m;
            hasNew = true;
            continue;
          }
          final alreadyPresent = merged.any(
            (cur) =>
                (m.id.isNotEmpty && cur.id == m.id) ||
                (cur.text == m.text && cur.timestamp == m.timestamp),
          );
          if (!alreadyPresent) {
            merged.add(m);
            hasNew = true;
          }
        }
        if (hasNew) {
          merged.sort((a, b) => a.timestamp.compareTo(b.timestamp));
          selectedChat.value = selectedChat.value!.copyWith(
            messages: merged,
            files: _files(merged),
          );
          _scrollToLatest();

          final index = directChats.indexWhere(
            (c) => c.customerId == targetId || c.id == targetId,
          );
          if (index != -1 && merged.isNotEmpty) {
            directChats[index] = directChats[index].copyWith(
              subtitle: merged.last.text,
            );
          }
        }
      } else {
        final rows = await repository.messages(
          chat.id,
          chat.type == ChatTab.departments,
        );
        if (selectedChat.value?.id != chat.id || isClosed) return;
        final fetched = rows.map(_message).toList()
          ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
        final currentMessages = selectedChat.value!.messages;

        bool hasNew = false;
        final merged = List<ChatMessage>.from(currentMessages);
        for (final m in fetched) {
          final alreadyPresent = merged.any(
            (cur) =>
                (m.id.isNotEmpty && cur.id == m.id) ||
                (cur.text == m.text && cur.timestamp == m.timestamp),
          );
          if (!alreadyPresent) {
            merged.add(m);
            hasNew = true;
          }
        }
        if (hasNew) {
          merged.sort((a, b) => a.timestamp.compareTo(b.timestamp));
          selectedChat.value = selectedChat.value!.copyWith(
            messages: merged,
            files: _files(merged),
          );
          _scrollToLatest();
        }
      }
    } catch (_) {
    } finally {
      _isSilentHistorySyncing = false;
    }
  }

  Future<void> loadConversations({bool silent = false}) async {
    if (isLoading.value && !silent) return;
    if (_isSilentSyncing && silent) return;
    if (!silent) {
      isLoading.value = true;
      errorMessage.value = '';
    } else {
      _isSilentSyncing = true;
    }
    try {
      final results = await Future.wait([
        repository.customerDirectConversations().catchError((_) => <Map<String, dynamic>>[]),
        repository.conversations().catchError((_) => <Map<String, dynamic>>[]),
      ]);

      if (isClosed) return;

      final customerRows = results[0];
      final teamRows = results[1];

      // Groups from team-chat
      departmentChannels.assignAll(
        teamRows
            .where((row) => row['type'] == 'group' && row['groupId'] != null)
            .map(channelFromApi),
      );

      // Customer direct chats from GET /api/plant/customer-direct-chat/conversations
      final customerChats = customerRows.map((row) {
        final custId = (row['customerId'] ??
                row['customer']?['_id'] ??
                row['customer']?['id'] ??
                row['userId'] ??
                row['_id'] ??
                row['id'] ??
                '')
            .toString();
        final custMap = row['customer'] is Map ? row['customer'] as Map : null;
        final name = (custMap != null
                ? '${custMap['firstName'] ?? ''} ${custMap['lastName'] ?? ''}'.trim()
                : (row['customerName'] ?? row['name'] ?? 'Customer'))
            .toString();
        final lastMsg = (row['lastMessage'] is Map
                ? (row['lastMessage']['content'] ?? row['lastMessage']['text'] ?? row['lastMessage']['message'])
                : (row['lastMessage'] ?? ''))
            .toString();
        final unread = (row['unreadCount'] as num?)?.toInt() ?? 0;
        return ChatChannel(
          id: custId,
          customerId: custId,
          name: name.isNotEmpty ? name : 'Customer',
          type: ChatTab.direct,
          isCustomerDirect: true,
          icon: Icons.person,
          iconColor: Colors.white,
          iconBgColor: const Color(0xFF2563EB),
          unreadCount: unread,
          subtitle: lastMsg,
          description: 'Direct chat with customer',
          isOnline: row['isOnline'] == true,
          members: [],
          files: [],
          messages: [],
        );
      }).where((c) => c.customerId.isNotEmpty).toList();

      final teamDirectChats = teamRows
          .where((row) => row['type'] == 'direct' && row['userId'] != null)
          .map(channelFromApi)
          .toList();

      final allDirect = <ChatChannel>[];
      // Customer direct chats first, followed by internal staff/team direct chats
      allDirect.addAll(customerChats);
      allDirect.addAll(teamDirectChats);

      // Preserve currently selected route/customer chat in directChats
      if (selectedChat.value != null && selectedChat.value!.isCustomerDirect) {
        allDirect.insert(0, selectedChat.value!);
      }

      // Strict deduplication by customerId and by customer name
      final seenCustIds = <String>{};
      final seenNames = <String>{};
      final uniqueDirect = <ChatChannel>[];
      for (final c in allDirect) {
        final idKey = (c.customerId.isNotEmpty ? c.customerId : c.id).trim().toLowerCase();
        final nameKey = c.name.trim().toLowerCase();
        final isIdSeen = idKey.isNotEmpty && seenCustIds.contains(idKey);
        final isNameSeen = nameKey.isNotEmpty && nameKey != 'customer' && seenNames.contains(nameKey);
        if (isIdSeen || isNameSeen) continue;
        if (idKey.isNotEmpty) seenCustIds.add(idKey);
        if (nameKey.isNotEmpty && nameKey != 'customer') seenNames.add(nameKey);
        uniqueDirect.add(c);
      }
      directChats.assignAll(uniqueDirect);

      AppLogger.info(
        '[DirectChat] directChats loaded (${directChats.length}): '
        '${directChats.map((c) => "${c.name} [id:${c.id}, custId:${c.customerId}]").join(", ")}',
      );

      final hasRouteChat = Get.parameters['id'] != null ||
          Get.parameters['customerId'] != null ||
          Get.parameters['name'] != null ||
          (Get.arguments is Map &&
              ((Get.arguments as Map)['customerId'] != null ||
                  (Get.arguments as Map)['id'] != null ||
                  (Get.arguments as Map)['name'] != null));
      if (selectedChat.value == null && !hasRouteChat) {
        final chats = [...directChats, ...departmentChannels];
        if (chats.isNotEmpty) selectChat(chats.first);
      }
    } catch (error) {
      if (!silent) {
        departmentChannels.clear();
        directChats.clear();
        errorMessage.value = error.toString();
      }
    } finally {
      if (!silent) {
        isLoading.value = false;
      } else {
        _isSilentSyncing = false;
      }
    }
  }

  Future<void> loadHistory(ChatChannel chat) async {
    final generation = ++_historyGeneration;
    isHistoryLoading.value = true;
    historyError.value = '';

    final isCustomer = chat.isCustomerDirect || chat.customerId.isNotEmpty;
    final targetId = isCustomer
        ? (chat.customerId.isNotEmpty ? chat.customerId : chat.id)
        : chat.id;

    AppLogger.info(
      '[DirectChat:Step 5] loadHistory() -> Chat ID: "$targetId", Name: "${chat.name}", '
      'isCustomerDirect: $isCustomer',
    );

    try {
      List<ChatMessage> messages = [];
      List<ChatMember> members = [];

      if (isCustomer) {
        final rows = await repository.customerDirectMessages(targetId);
        messages = rows.map(_customerMessage).toList()
          ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
      } else {
        final rows = await repository.messages(
          chat.id,
          chat.type == ChatTab.departments,
        );
        messages = rows.map(_message).toList()
          ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

        if (chat.type == ChatTab.departments) {
          final group = await repository.group(chat.id);
          for (final row in (group['members'] as List? ?? []).whereType<Map>()) {
            final id = (row['_id'] ?? row['id'] ?? '').toString();
            members.add(
              ChatMember(
                id: id,
                name: row['name']?.toString() ?? '',
                role: row['role']?.toString() ?? '',
                department: '',
                isAdmin: (group['admins'] as List? ?? []).contains(id),
                isOnline: row['isOnline'] == true,
              ),
            );
          }
        }
      }

      if (generation != _historyGeneration ||
          selectedChat.value?.id != chat.id ||
          isClosed) {
        return;
      }

      final live = selectedChat.value!.messages;
      for (final message in live) {
        if (!messages.any((item) => item.id == message.id && message.id.isNotEmpty)) {
          messages.add(message);
        }
      }
      messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));

      AppLogger.info(
        '[DirectChat:Step 5] History loaded successfully -> total: ${messages.length} messages for "${chat.name}"',
      );
      selectedChat.value = selectedChat.value!.copyWith(
        messages: messages,
        members: members,
        files: _files(messages),
      );
      scrollToBottom(animate: false);
    } catch (error) {
      AppLogger.error(
        '[DirectChat:Step 5] History fetch failed -> error: $error',
      );
      if (!isClosed &&
          generation == _historyGeneration &&
          selectedChat.value?.id == chat.id) {
        historyError.value = error.toString();
      }
    } finally {
      if (!isClosed &&
          generation == _historyGeneration &&
          selectedChat.value?.id == chat.id) {
        isHistoryLoading.value = false;
        scrollToBottom(animate: false);
      }
    }
  }

  ChatMessage _message(Map<String, dynamic> row) => ChatMessage(
    id: row['_id']?.toString() ?? '',
    senderId: row['senderId']?.toString() ?? '',
    senderName: row['senderName']?.toString() ?? '',
    text: row['content']?.toString() ?? '',
    attachments: (row['attachments'] as List? ?? [])
        .whereType<Map>()
        .map((a) => Map<String, dynamic>.from(a))
        .toList(),
    timestamp: row['createdAt']?.toString() ?? '',
    isMe: row['senderId']?.toString() == _currentUserId(),
  );

  ChatMessage _customerMessage(Map<String, dynamic> row) {
    final senderType = (row['senderType'] ??
            row['senderRole'] ??
            row['sender']?['role'] ??
            row['role'] ??
            '')
        .toString()
        .toLowerCase();
    final senderModel = (row['senderModel'] ?? '').toString();
    final senderId = (row['senderId'] ??
            row['sender']?['_id'] ??
            row['sender']?['id'] ??
            '')
        .toString();
    final currentUserId = _currentUserId();

    final bool isMe = (currentUserId.isNotEmpty && senderId == currentUserId) ||
        senderType == 'plant' ||
        senderType == 'staff' ||
        senderType == 'admin' ||
        senderModel == 'User' ||
        row['isMe'] == true;

    final senderObj = row['sender'] is Map ? row['sender'] as Map : null;
    final senderName = (row['senderName'] ??
            senderObj?['name'] ??
            (senderObj != null && senderObj['firstName'] != null
                ? '${senderObj['firstName']} ${senderObj['lastName'] ?? ''}'.trim()
                : null) ??
            (isMe ? 'Plant' : (row['customerName'] ?? row['name'] ?? 'Customer')))
        .toString();

    final rawContent = row['content'] ??
        row['text'] ??
        (row['message'] is String ? row['message'] : null) ??
        (row['data'] is String ? row['data'] : null) ??
        row['body'] ??
        '';

    final msgId = (row['_id'] ??
            row['id'] ??
            row['messageId'] ??
            row['msgId'] ??
            '')
        .toString();

    return ChatMessage(
      id: msgId,
      senderId: senderId,
      senderName: senderName,
      text: rawContent.toString(),
      attachments: (row['attachments'] as List? ?? [])
          .whereType<Map>()
          .map((a) => Map<String, dynamic>.from(a))
          .toList(),
      timestamp: (row['createdAt'] ?? row['timestamp'] ?? DateTime.now().toIso8601String()).toString(),
      isMe: isMe,
    );
  }

  List<ChatChannel> get currentChatList {
    List<ChatChannel> list;
    if (activeTab.value == ChatTab.departments) {
      list = departmentChannels;
    } else {
      switch (activeDirectSubFilter.value) {
        case DirectSubFilter.customers:
          list = directChats.where((c) => c.isCustomerDirect).toList();
          break;
        case DirectSubFilter.team:
          list = directChats.where((c) => !c.isCustomerDirect).toList();
          break;
      }
    }

    if (searchQuery.isEmpty) {
      return list;
    }

    return list
        .where(
          (chat) =>
              chat.name.toLowerCase().contains(searchQuery.value.toLowerCase()),
        )
        .toList();
  }

  void selectTab(ChatTab tab) {
    activeTab.value = tab;
  }

  void selectChat(ChatChannel chat) {
    AppLogger.info(
      '[DirectChat:Step 3] selectChat() -> ID: "${chat.id}", Name: "${chat.name}", isCustomerDirect: ${chat.isCustomerDirect}',
    );
    setTyping(false);
    _typingSent = false;
    _typingTimer?.cancel();
    _remoteTypingTimer?.cancel();
    messageInputController.clear();
    pendingAttachments.clear();

    final previous = selectedChat.value;
    if (previous != null && Get.isRegistered<PlantSocketService>()) {
      if (previous.isCustomerDirect || previous.customerId.isNotEmpty) {
        final prevCustId = previous.customerId.isNotEmpty ? previous.customerId : previous.id;
        AppLogger.info(
          '[DirectChat:Step 4] Leaving previous customer direct socket -> customerId: "$prevCustId"',
        );
        Get.find<PlantSocketService>().leaveCustomerDirect(prevCustId);
      } else {
        AppLogger.info(
          '[DirectChat:Step 4] Leaving previous team socket -> type: "${_channelType(previous)}", id: "${_channelId(previous)}"',
        );
        Get.find<PlantSocketService>().leaveTeamChannel(
          _channelType(previous),
          _channelId(previous),
        );
      }
    }

    selectedChat.value = chat.copyWith(messages: []);
    isTeamTyping.value = false;
    loadHistory(chat);

    if (Get.isRegistered<PlantSocketService>()) {
      if (chat.isCustomerDirect || chat.customerId.isNotEmpty) {
        final custId = chat.customerId.isNotEmpty ? chat.customerId : chat.id;
        AppLogger.info(
          '[DirectChat:Step 4] Joining customer direct socket -> customerId: "$custId"',
        );
        Get.find<PlantSocketService>().joinCustomerDirect(custId);
      } else {
        AppLogger.info(
          '[DirectChat:Step 4] Joining team socket -> type: "${_channelType(chat)}", id: "${_channelId(chat)}"',
        );
        Get.find<PlantSocketService>().joinTeamChannel(
          _channelType(chat),
          _channelId(chat),
        );
      }
    }

    // Mark as read when selected
    final list = chat.type == ChatTab.departments
        ? departmentChannels
        : directChats;
    final index = list.indexWhere((c) => c.id == chat.id);
    if (index != -1 && list[index].unreadCount > 0) {
      list[index] = list[index].copyWith(unreadCount: 0);
      selectedChat.value = list[index];
    }
  }

  void toggleSidePanel() {
    isSidePanelOpen.value = !isSidePanelOpen.value;
  }

  void closeSidePanel() {
    isSidePanelOpen.value = false;
  }

  void selectSidePanelTab(SidePanelTab tab) {
    activeSidePanelTab.value = tab;
  }

  void toggleMute() {
    CommonSnackbar.showInfo(
      title: 'Unavailable',
      message:
          'Notification muting is not supported by the current chat service.',
    );
  }

  void sendMessage() {
    final text = messageInputController.text.trim();
    final chat = selectedChat.value;
    if ((text.isEmpty && pendingAttachments.isEmpty) ||
        chat == null ||
        isUploading.value) {
      return;
    }

    final isCustomer = chat.isCustomerDirect || chat.customerId.isNotEmpty;
    final targetId = isCustomer
        ? (chat.customerId.isNotEmpty ? chat.customerId : chat.id)
        : chat.id;

    AppLogger.info(
      '[DirectChat:Step 6] sendMessage() -> Text: "$text", targetId: "$targetId", isCustomerDirect: $isCustomer',
    );

    if (isCustomer) {
      // Optimistically show message in UI
      final newMsg = ChatMessage(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
        senderId: _currentUserId(),
        senderName: 'Me',
        text: text,
        attachments: pendingAttachments.toList(),
        timestamp: DateTime.now().toIso8601String(),
        isMe: true,
      );
      selectedChat.value = selectedChat.value!.copyWith(
        messages: [...selectedChat.value!.messages, newMsg],
      );
      messageInputController.clear();
      pendingAttachments.clear();
      _scrollToLatest();

      // Emit customer_direct_message socket event
      if (Get.isRegistered<PlantSocketService>()) {
        Get.find<PlantSocketService>().sendCustomerDirectMessage(targetId, text);
      }

      // Call REST POST endpoint to persist
      repository.sendCustomerDirectMessage(targetId, text).then((sentData) {
        AppLogger.info('[DirectChat:Step 6] Customer direct message sent via REST: $sentData');
        _silentSyncSelectedChat();
      }).catchError((err) {
        AppLogger.error('[DirectChat:Step 6] Customer direct REST send error: $err');
      });

      // Update subtitle in directChats immediately
      final idx = directChats.indexWhere(
        (c) => c.customerId == targetId || c.id == targetId,
      );
      if (idx != -1) {
        directChats[idx] = directChats[idx].copyWith(subtitle: text);
      }

      _typingSent = false;
      setTyping(false);
      return;
    }

    final sent =
        Get.isRegistered<PlantSocketService>() &&
        Get.find<PlantSocketService>().sendTeamMessage(
          _channelType(chat),
          chat.id,
          text,
          pendingAttachments.toList(),
        );
    if (!sent) {
      AppLogger.error(
        '[DirectChat:Step 6] Socket "team_message" emit failed (socket disconnected)',
      );
      CommonSnackbar.showError(
        title: 'Message not sent',
        message:
            'Chat is disconnected. Your message has been kept; reconnect and try again.',
      );
      return;
    }
    AppLogger.info(
      '[DirectChat:Step 6] Socket "team_message" successfully emitted',
    );
    messageInputController.clear();
    pendingAttachments.clear();
    _typingSent = false;
    setTyping(false);
  }

  void setTyping(bool typing) {
    final chat = selectedChat.value;
    if (chat == null || !Get.isRegistered<PlantSocketService>()) return;
    if (chat.isCustomerDirect || chat.customerId.isNotEmpty) {
      final custId = chat.customerId.isNotEmpty ? chat.customerId : chat.id;
      Get.find<PlantSocketService>().setCustomerDirectTyping(custId, typing);
    } else {
      Get.find<PlantSocketService>().setTeamTyping(
        _channelType(chat),
        _channelId(chat),
        typing,
      );
    }
  }

  void handleTypingChanged(String value) {
    if (!_typingSent && value.trim().isNotEmpty) {
      _typingSent = true;
      setTyping(true);
    }
    _typingTimer?.cancel();
    _typingTimer = Timer(const Duration(milliseconds: 900), () {
      if (_typingSent) setTyping(false);
      _typingSent = false;
    });
  }

  void _handleSocketEvent(PlantSocketEvent event) {
    AppLogger.info(
      '[DirectChat:Step 7] Socket event received: "${event.name}" -> ${event.payload}',
    );

    final payload = event.payload;
    final rawMsg = payload['message'] is Map
        ? Map<String, dynamic>.from(payload['message'] as Map)
        : (payload['data'] is Map
            ? Map<String, dynamic>.from(payload['data'] as Map)
            : payload);

    final isTeamMessage = rawMsg['channelType'] != null ||
        rawMsg['groupId'] != null ||
        event.name == 'new_team_message';

    // Customer Direct Real-time Message
    final isCustomerMsg = !isTeamMessage &&
        {
          'customer_direct_message',
          'new_customer_direct_message',
          'customer_message',
          'new_customer_message',
          'direct_message',
          'new_message',
          'message',
        }.contains(event.name);

    if (isCustomerMsg) {
      final custId = (rawMsg['customerId'] ??
              rawMsg['customer_id'] ??
              rawMsg['senderId'] ??
              rawMsg['userId'] ??
              payload['customerId'] ??
              payload['customer_id'] ??
              payload['senderId'] ??
              '')
          .toString();
      final message = _customerMessage(rawMsg);
      if (message.text.trim().isEmpty && message.attachments.isEmpty) return;

      final chat = selectedChat.value;
      if (chat != null &&
          (chat.isCustomerDirect || chat.customerId.isNotEmpty) &&
          (chat.customerId == custId ||
              chat.id == custId ||
              custId.isEmpty ||
              rawMsg['customerId'] == chat.customerId)) {
        final alreadyPresent = chat.messages.any(
          (item) =>
              (message.id.isNotEmpty && item.id == message.id) ||
              (item.text == message.text && item.timestamp == message.timestamp),
        );
        if (!alreadyPresent) {
          final updated = chat.copyWith(
            messages: List<ChatMessage>.from(chat.messages)..add(message),
            files: _files([...chat.messages, message]),
          );
          selectedChat.value = updated;
          _scrollToLatest();
        }
      }

      // Update preview in directChats
      final index = directChats.indexWhere(
        (c) =>
            (custId.isNotEmpty && (c.customerId == custId || c.id == custId)) ||
            (selectedChat.value != null && c.id == selectedChat.value!.id),
      );
      if (index != -1) {
        final current = directChats[index];
        directChats[index] = current.copyWith(
          subtitle: message.text,
          unreadCount: (selectedChat.value?.id == current.id)
              ? 0
              : (current.unreadCount + 1),
        );
      }
      return;
    }

    // Customer Direct Real-time Typing Indicator
    if (event.name == 'customer_direct_typing') {
      final custId = (event.payload['customerId'] ?? '').toString();
      if (selectedChat.value == null) return;
      if (selectedChat.value!.customerId != custId &&
          selectedChat.value!.id != custId) {
        return;
      }
      isTeamTyping.value =
          event.payload['isTyping'] == true || event.payload['typing'] == true;
      typingUserName.value =
          event.payload['name']?.toString() ?? selectedChat.value!.name;
      _remoteTypingTimer?.cancel();
      _remoteTypingTimer = Timer(
        const Duration(seconds: 4),
        () => isTeamTyping.value = false,
      );
      return;
    }

    if ({
      'new_team_dm_notice',
      'new_team_group_message_notice',
      'new_team_group',
      'group_members_updated',
    }.contains(event.name)) {
      loadConversations();
      return;
    }
    if (event.name == 'team_typing') {
      if (selectedChat.value == null) return;
      final channelId = event.payload['channelId']?.toString();
      if (channelId != null && channelId != selectedChat.value?.id) return;
      isTeamTyping.value = event.payload['isTyping'] == true;
      typingUserName.value = event.payload['name']?.toString() ?? '';
      _remoteTypingTimer?.cancel();
      _remoteTypingTimer = Timer(
        const Duration(seconds: 4),
        () => isTeamTyping.value = false,
      );
      return;
    }
    if (event.name != 'new_team_message') return;
    final chat = selectedChat.value;
    if (chat == null || !_matchesChannel(chat, event.payload)) return;
    final message = _message(event.payload);
    if (message.id.isEmpty) return;
    if (chat.messages.any((item) => item.id == message.id)) return;
    AppLogger.info(
      '[DirectChat:Step 7] New realtime team message appended to chat "${chat.name}" -> sender: "${message.senderName}", text: "${message.text}"',
    );
    final updated = chat.copyWith(
      messages: List<ChatMessage>.from(chat.messages)..add(message),
      files: _files([...chat.messages, message]),
    );
    selectedChat.value = updated;
    _scrollToLatest();
    final list = chat.type == ChatTab.departments
        ? departmentChannels
        : directChats;
    final index = list.indexWhere((item) => item.id == chat.id);
    if (index != -1) list[index] = updated;
  }

  bool _matchesChannel(ChatChannel chat, Map<String, dynamic> payload) {
    if (chat.type == ChatTab.departments) {
      return payload['channelType'] == 'group' &&
          payload['groupId']?.toString() == chat.id;
    }
    final participants = payload['participants'];
    return payload['channelType'] == 'direct' &&
        participants is List &&
        participants.map((item) => item.toString()).contains(_channelId(chat));
  }

  List<ChatFile> _files(List<ChatMessage> messages) => messages
      .expand(
        (message) => message.attachments.map(
          (file) => ChatFile(
            id: '${message.id}:${file['url']}',
            url: file['url']?.toString() ?? '',
            fileName: file['name']?.toString() ?? 'Attachment',
            uploaderName: message.senderName,
            uploadDate: message.timestamp,
          ),
        ),
      )
      .toList();

  void scrollToBottom({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _executeScrollToBottom(animate: animate);
    });
  }

  void _scrollToLatest() => scrollToBottom(animate: true);

  void _executeScrollToBottom({bool animate = true, int attempt = 0}) {
    if (isClosed || !messageScrollController.hasClients) return;
    try {
      final position = messageScrollController.position;
      final target = position.maxScrollExtent;
      if (target <= 0) {
        if (attempt < 4) {
          Future.delayed(const Duration(milliseconds: 40), () {
            _executeScrollToBottom(animate: animate, attempt: attempt + 1);
          });
        }
        return;
      }

      if (animate) {
        messageScrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        );
      } else {
        messageScrollController.jumpTo(target);
      }

      // Check after children layout settles in case content extent expanded
      if (attempt < 3) {
        Future.delayed(const Duration(milliseconds: 60), () {
          if (!isClosed && messageScrollController.hasClients) {
            final newTarget = messageScrollController.position.maxScrollExtent;
            if ((newTarget - messageScrollController.position.pixels).abs() > 4) {
              _executeScrollToBottom(animate: animate, attempt: attempt + 1);
            }
          }
        });
      }
    } catch (_) {}
  }

  String _channelType(ChatChannel chat) =>
      chat.type == ChatTab.departments ? 'group' : 'direct';

  String _channelId(ChatChannel chat) => chat.id;

  String _currentUserId() {
    if (!Get.isRegistered<SharedPrefService>()) return '';
    final raw = Get.find<SharedPrefService>().getUserData();
    if (raw == null || raw.isEmpty) return '';
    try {
      final user = jsonDecode(raw);
      return user is Map ? (user['_id'] ?? user['id'] ?? '').toString() : '';
    } catch (_) {
      return '';
    }
  }

  @override
  void onClose() {
    final chat = selectedChat.value;
    if (chat != null && Get.isRegistered<PlantSocketService>()) {
      if (chat.isCustomerDirect || chat.customerId.isNotEmpty) {
        Get.find<PlantSocketService>().leaveCustomerDirect(
          chat.customerId.isNotEmpty ? chat.customerId : chat.id,
        );
      } else {
        Get.find<PlantSocketService>().leaveTeamChannel(
          _channelType(chat),
          _channelId(chat),
        );
      }
    }
    _socketSubscription?.cancel();
    _typingTimer?.cancel();
    _remoteTypingTimer?.cancel();
    _periodicSyncTimer?.cancel();
    _connectionWorker?.dispose();
    messageInputController.dispose();
    messageScrollController.dispose();
    sidebarScrollController.dispose();
    super.onClose();
  }

  void reconnectSocket() {
    if (Get.isRegistered<PlantSocketService>()) {
      Get.find<PlantSocketService>().connect();
    }
  }
}
