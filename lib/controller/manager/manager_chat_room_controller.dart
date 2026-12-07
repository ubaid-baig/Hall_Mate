import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/model/chat_model.dart';

class ManagerChatRoomController extends GetxController {
  final ApiController api = ApiController();
  final String chatId;

  ManagerChatRoomController(this.chatId);

  Rx<ChatModel> chat = ChatModel.empty('').obs;
  RxBool isLoading = true.obs;

  // The text the manager types at the bottom
  TextEditingController messageController = TextEditingController();

  @override
  void onInit() {
    loadChat();
    refreshTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      refreshLiveData();
    });
    super.onInit();
  }

  // GET /api/chats/:id -> saare messages (server isi waqt read bhi mark karta hai)
  // Refresh button bhi yahi chalata hai, naye messages dekhne ke liye
  Future<void> loadChat() async {
    var response = await api.get(
      url: '${ApiConstants.chatsApi}/$chatId',
      isToken: true,
    );
    var json = ApiController.readJson(response.$2);
    if (response.$1 == 200) {
      chat.value = ChatModel.fromJson(json['chat']);
    } else {
      Get.snackbar('Chat', '${json['message']}');
    }
    isLoading.value = false;
  }

  // POST /api/chats/:id/messages {text}
  // Jawab mein poori chat aati hai (doosri taraf ke naye messages bhi)
  Future<void> sendMessage() async {
    final String text = messageController.text.trim();
    if (text.isEmpty) {
      return; // kuch likha hi nahi
    }
    messageController.clear();
    sendCount = sendCount + 1;

    var response = await api.post(
      url: '${ApiConstants.chatsApi}/$chatId/messages',
      isToken: true,
      body: {'text': text},
    );
    var json = ApiController.readJson(response.$2);
    if (response.$1 == 201) {
      chat.value = ChatModel.fromJson(json['chat']);
    } else {
      messageController.text = text; // nahi gaya to likha hua wapas
      Get.snackbar('Not sent', '${json['message']}');
    }
  }

  @override
  void onClose() {
    refreshTimer?.cancel();
    messageController.dispose();
    super.onClose();
  }

  Timer? refreshTimer;
  bool isRefreshing = false;
  int sendCount = 0;
  String lastBody = '';

  Future<void> refreshLiveData() async {
    if (isRefreshing || isLoading.value) return;
    isRefreshing = true;
    final int mySend = sendCount;
    var response = await api.get(
      url: '${ApiConstants.chatsApi}/$chatId',
      isToken: true,
    );
    isRefreshing = false;
    if (mySend != sendCount) return;
    if (response.$1 != 200 || response.$2 == lastBody) return;
    lastBody = response.$2;
    var json = ApiController.readJson(response.$2);
    chat.value = ChatModel.fromJson(json['chat']);
  }
}
