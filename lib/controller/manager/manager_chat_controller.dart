import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hall_mate/controller/manager/manager_nav_controller.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/model/chat_model.dart';
import 'package:hall_mate/utils/app_format.dart';
import 'package:hall_mate/view/manager/chat/manager_chat_room_screen.dart';

// The manager's chat list (same chats as the customer, venue ki taraf se).
// Search yahan customer ke naam se hota hai (server par).
class ManagerChatController extends GetxController {
  final ApiController api = ApiController();

  RxList<ChatModel> chats = <ChatModel>[].obs;
  RxBool isLoading = false.obs;

  int page = 1;
  bool hasNext = true;
  int callNumber = 0; // har API call ka number (purane jawab pehchanne ke liye)
  ScrollController scrollController = ScrollController();

  Timer? searchTimer;
  String searchText = '';

  @override
  void onInit() {
    scrollController.addListener(() {
      if (!scrollController.hasClients) return;
      if (scrollController.position.extentAfter < 150 && hasNext) {
        loadChats();
      }
    });
    loadChats(reset: true);
    refreshTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      refreshLiveData();
    });
    super.onInit();
  }

  // Search: rukne ke 1.5 sec baad API (har letter par nahi)
  void updateSearch(String text) {
    searchText = text;
    searchTimer?.cancel();
    searchTimer = Timer(const Duration(milliseconds: 1500), () {
      loadChats(reset: true);
    });
  }

  // GET /api/chats?search=...&page=1&limit=10
  Future<void> loadChats({bool reset = false}) async {
    if (reset) {
      chats.clear();
      page = 1;
      hasNext = true;
      isLoading.value = false; // naya filter: purani request ka intezar nahi
    }
    if (isLoading.value || !hasNext) return;

    Map<String, String> queryParams = {'page': '$page', 'limit': '10'};
    if (searchText.trim().isNotEmpty) {
      queryParams.addAll({'search': searchText.trim()});
    }

    isLoading.value = true;
    callNumber = callNumber + 1;
    final int myCall = callNumber;
    var response = await api.get(
      url: ApiConstants.chatsApi,
      isToken: true,
      queryParams: queryParams,
    );
    if (myCall != callNumber) return; // beech mein naya filter aa gaya, yeh purana jawab hai
    if (response.$1 == 200) {
      var json = ApiController.readJson(response.$2);
      for (var item in json['chats']) {
        chats.add(ChatModel.fromJson(item));
      }
      hasNext = json['meta']['hasNext'];
      page++;
    }
    isLoading.value = false;
  }

  // "4:32 pm" or "26 Nov"
  String timeText(ChatModel chat) {
    final DateTime? last = chat.lastTime();
    if (last == null) {
      return '';
    }
    return AppFormat.shortTime(last);
  }

  // Chat kholo (server khud read mark karta hai). Wapas aane par list taaza.
  Future<void> openChat(ChatModel chat) async {
    await Get.to(() => ManagerChatRoomScreen(chatId: chat.id));
    loadChats(reset: true);
  }

  @override
  void onClose() {
    searchTimer?.cancel();
    refreshTimer?.cancel();
    scrollController.dispose();
    super.onClose();
  }

  Timer? refreshTimer;
  bool isRefreshing = false;

  Future<void> refreshLiveData() async {
    if (isRefreshing || isLoading.value) return;
    if (!Get.isRegistered<ManagerNavController>()) return;
    if (Get.find<ManagerNavController>().currentIndex.value != 3) return;
    isRefreshing = true;
    final int myCall = callNumber;
    final int size = chats.length > 50 ? 50 : (chats.length > 10 ? chats.length : 10);
    Map<String, String> queryParams = {'page': '1', 'limit': '$size'};
    if (searchText.trim().isNotEmpty) {
      queryParams.addAll({'search': searchText.trim()});
    }
    var response = await api.get(
      url: ApiConstants.chatsApi,
      isToken: true,
      queryParams: queryParams,
    );
    isRefreshing = false;
    if (isLoading.value || myCall != callNumber) return;
    if (response.$1 != 200) return;

    var json = ApiController.readJson(response.$2);
    List<ChatModel> fresh = [];
    for (var item in json['chats']) {
      fresh.add(ChatModel.fromJson(item));
    }
    if (size == 50 && chats.length > 50) {
      fresh.addAll(chats.sublist(50));
    }
    chats.assignAll(fresh);
  }
}
