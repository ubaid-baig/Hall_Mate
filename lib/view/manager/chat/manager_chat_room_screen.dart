import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hall_mate/constants/app_colors.dart';
import 'package:hall_mate/constants/app_text_styles.dart';
import 'package:hall_mate/model/chat_model.dart';
import 'package:hall_mate/utils/app_format.dart';
import 'package:hall_mate/view/manager/requests/request_detail_screen.dart';
import 'package:hall_mate/widgets/common/message_bubble.dart';
import 'package:hall_mate/widgets/common/status_chip.dart';
import 'package:hall_mate/controller/manager/manager_chat_room_controller.dart';

// Chat room (manager side): the venue and one customer.
// It reads the same chat as the customer's Chat room.
class ManagerChatRoomScreen extends StatelessWidget {
  final String chatId;

  const ManagerChatRoomScreen({super.key, required this.chatId});

  @override
  Widget build(BuildContext context) {
    final sh = MediaQuery.of(context).size.height;
    final sw = MediaQuery.of(context).size.width;
    final colors = AppColors.of(context);
    // tag: har chat ka apna controller
    final ManagerChatRoomController controller = Get.put(
      ManagerChatRoomController(chatId),
      tag: chatId,
    );

    return Scaffold(
      backgroundColor: colors.bgSurface,
      body: SafeArea(
        // Obx: API se data aane tak loader, phir screen
        child: Obx(() {
          if (controller.isLoading.value) {
            return const Center(child: CircularProgressIndicator());
          }
          final ChatModel chat = controller.chat.value;

          return Column(
          children: [
            // ── Top bar: back, customer name ──
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: sw * 0.05,
                vertical: 10,
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                    },
                    child: Icon(
                      Icons.arrow_back,
                      size: 24,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: colors.photoMarigold,
                    child: Text(
                      AppFormat.initials(chat.customerName),
                      style: AppTextStyles.labelSmall(
                        color: colors.photoMarigoldInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(chat.customerName, style: AppTextStyles.titleMedium()),
                        const SizedBox(height: 2),
                        Text(
                          'Customer · ${chat.venueName}',
                          style: AppTextStyles.caption(color: colors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  // Naye messages dekhne ke liye API dobara
                  IconButton(
                    onPressed: () {
                      controller.loadChat();
                    },
                    icon: Icon(Icons.refresh, color: colors.textPrimary),
                  ),
                ],
              ),
            ),
            Divider(color: colors.border, height: 1),

            // ── Booking strip: which booking this chat is about ──
            if (chat.bookingId != null) ...[
              Padding(
                padding: EdgeInsets.only(
                  left: sw * 0.05,
                  right: sw * 0.02,
                  top: 6,
                  bottom: 6,
                ),
                // Booking ki info chat ke saath server se aayi hai
                child: Builder(builder: (context) {
                  return Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 20,
                        color: colors.primaryInk,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          chat.bookingDate == null
                              ? chat.bookingCode
                              : '${chat.bookingCode} · ${AppFormat.shortDate(chat.bookingDate!)}',
                          style: AppTextStyles.titleSmall(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusChip(status: chat.bookingStatus),
                      TextButton(
                        onPressed: () {
                          Get.to(() => RequestDetailScreen(bookingId: chat.bookingId!));
                        },
                        child: Text(
                          'View',
                          style: AppTextStyles.titleSmall(color: colors.primaryInk),
                        ),
                      ),
                    ],
                  );
                }),
              ),
              Divider(color: colors.border, height: 1),
            ],

            // ── Messages ──
            Expanded(
              child: Container(
                width: double.infinity,
                color: colors.bgScreen,
                // reverse: true starts at the bottom, where the newest message is
                child: SingleChildScrollView(
                  reverse: true,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: sw * 0.05,
                      vertical: sh * 0.018,
                    ),
                    // Obx: a sent message appears straight away
                    child: Obx(() {
                      final List<MessageModel> messages = controller.chat.value.messages;
                      if (messages.isEmpty) {
                        return Text(
                          'Say hello to ${chat.customerName}',
                          style: AppTextStyles.bodyMedium(color: colors.textMuted),
                        );
                      }
                      return Column(
                        children: messages.map((message) {
                          return MessageBubble(
                            isMine: message.byManager,
                            text: message.text,
                            time: AppFormat.messageTime(message.sentAt),
                          );
                        }).toList(),
                      );
                    }),
                  ),
                ),
              ),
            ),

            // ── Type and send ──
            Container(
              color: colors.bgSurface,
              child: Column(
                children: [
                  Divider(color: colors.border, height: 1),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: sw * 0.05,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: controller.messageController,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (text) {
                              controller.sendMessage();
                            },
                            style: AppTextStyles.bodyLarge(),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: colors.bgSubtle,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              hintText: 'Type a message',
                              hintStyle: AppTextStyles.bodyLarge(
                                color: colors.textMuted,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(22),
                                borderSide: const BorderSide(
                                  color: Colors.transparent,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(22),
                                borderSide: BorderSide(color: colors.primaryBorder),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: () {
                            controller.sendMessage();
                          },
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: colors.primary,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              Icons.send_outlined,
                              size: 20,
                              color: colors.textOnPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
        }),
      ),
    );
  }
}
