import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hall_mate/constants/api_constants.dart';
import 'package:hall_mate/controller/shared/api_controller.dart';
import 'package:hall_mate/model/notification_model.dart';
import 'package:hall_mate/view/manager/requests/request_detail_screen.dart';
import 'package:hall_mate/view/manager/chat/manager_chat_room_screen.dart';

// The manager's notifications. Server banata hai jab customer kuch kare
// (request, counter, payment, message ...). Sirf API se parhti hai.
class ManagerNotificationsController extends GetxController {
  final ApiController api = ApiController();

  RxList<NotificationModel> notifications = <NotificationModel>[].obs;
  RxInt unreadCount = 0.obs;
  RxBool isLoading = false.obs;

  int page = 1;
  bool hasNext = true;
  ScrollController scrollController = ScrollController();

  @override
  void onInit() {
    scrollController.addListener(() {
      if (!scrollController.hasClients) return;
      if (scrollController.position.extentAfter < 150 && hasNext) {
        loadNotifications();
      }
    });
    loadNotifications(reset: true);
    refreshTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      refreshLiveData();
    });
    super.onInit();
  }

  // GET /api/notifications?page=1&limit=10
  Future<void> loadNotifications({bool reset = false}) async {
    if (reset) {
      notifications.clear();
      page = 1;
      hasNext = true;
    }
    if (isLoading.value || !hasNext) return;

    isLoading.value = true;
    var response = await api.get(
      url: ApiConstants.notificationsApi,
      isToken: true,
      queryParams: {'page': '$page', 'limit': '10'},
    );
    if (response.$1 == 200) {
      var json = ApiController.readJson(response.$2);
      for (var item in json['notifications']) {
        notifications.add(NotificationModel.fromJson(item));
      }
      unreadCount.value = json['unreadCount'];
      hasNext = json['meta']['hasNext'];
      page++;
    }
    isLoading.value = false;
  }

  // Only the notifications of one group: 'TODAY', 'YESTERDAY' or 'EARLIER'
  List<NotificationModel> group(String name) {
    List<NotificationModel> result = [];
    for (var item in notifications) {
      if (item.group == name) {
        result.add(item);
      }
    }
    return result;
  }

  // "2 unread"
  String unreadText() {
    if (unreadCount.value == 0) {
      return 'All caught up';
    }
    return '${unreadCount.value} unread';
  }

  // PATCH /api/notifications/read-all, phir list dobara
  Future<void> markAllRead() async {
    await api.patch(url: '${ApiConstants.notificationsApi}/read-all', isToken: true);
    loadNotifications(reset: true);
  }

  // Tap: server par read, phir uski screen
  void openNotification(NotificationModel item) {
    if (item.isUnread) {
      api.patch(url: '${ApiConstants.notificationsApi}/${item.id}/read', isToken: true);
      item.isUnread = false;
      notifications.refresh(); // Obx ko batao ke list badli
      unreadCount.value = unreadCount.value - 1;
    }

    if (item.chatId != null) {
      Get.to(() => ManagerChatRoomScreen(chatId: item.chatId!));
    } else if (item.bookingId != null) {
      Get.to(() => RequestDetailScreen(bookingId: item.bookingId!));
    }
  }

  @override
  void onClose() {
    refreshTimer?.cancel();
    scrollController.dispose();
    super.onClose();
  }

  Timer? refreshTimer;
  bool isRefreshing = false;

  Future<void> refreshLiveData() async {
    if (isRefreshing || isLoading.value) return;
    isRefreshing = true;
    final int size = notifications.length > 50 ? 50 : (notifications.length > 10 ? notifications.length : 10);
    Map<String, String> queryParams = {'page': '1', 'limit': '$size'};
    var response = await api.get(
      url: ApiConstants.notificationsApi,
      isToken: true,
      queryParams: queryParams,
    );
    isRefreshing = false;
    if (isLoading.value) return;
    if (response.$1 != 200) return;

    var json = ApiController.readJson(response.$2);
    List<NotificationModel> fresh = [];
    for (var item in json['notifications']) {
      fresh.add(NotificationModel.fromJson(item));
    }
    if (size == 50 && notifications.length > 50) {
      fresh.addAll(notifications.sublist(50));
    }
    notifications.assignAll(fresh);
  }
}
