import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hall_mate/constants/app_colors.dart';
import 'package:hall_mate/constants/app_text_styles.dart';
import 'package:hall_mate/controller/manager/manager_chat_controller.dart';
import 'package:hall_mate/model/chat_model.dart';
import 'package:hall_mate/utils/app_format.dart';
import 'package:hall_mate/widgets/common/conversation_tile.dart';

// Chat tab (manager): one row for every customer who wrote to her venue.
// It is the same screen as the customer's Chat tab, from the venue's side.
class ManagerChatScreen extends StatelessWidget {
  const ManagerChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final sh = MediaQuery.of(context).size.height;
    final sw = MediaQuery.of(context).size.width;
    final colors = AppColors.of(context);
    final ManagerChatController controller = Get.put(ManagerChatController());

    return Scaffold(
      backgroundColor: colors.bgScreen,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Title ──
            Padding(
              padding: EdgeInsets.only(
                left: sw * 0.05,
                right: sw * 0.05,
                top: sh * 0.02,
              ),
              child: Text('Messages', style: AppTextStyles.h1()),
            ),
            SizedBox(height: sh * 0.018),

            // ── Search field ──
            Padding(
              padding: EdgeInsets.symmetric(horizontal: sw * 0.05),
              child: TextField(
                // Every letter typed filters the list straight away
                onChanged: (text) {
                  controller.updateSearch(text);
                },
                textInputAction: TextInputAction.search,
                style: AppTextStyles.bodyLarge(),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: colors.bgSurface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  prefixIcon: Icon(
                    Icons.search,
                    size: 22,
                    color: colors.textMuted,
                  ),
                  hintText: 'Search conversations',
                  hintStyle: AppTextStyles.bodyLarge(color: colors.textMuted),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: colors.primaryBorder),
                  ),
                ),
              ),
            ),
            SizedBox(height: sh * 0.018),

            // ── Conversations ──
            Expanded(
              child: SingleChildScrollView(
                // Neeche pohanchne par agla page
                controller: controller.scrollController,
                child: Padding(
                  padding: EdgeInsets.only(
                    left: sw * 0.05,
                    right: sw * 0.05,
                    bottom: sh * 0.02,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: colors.bgSurface,
                      border: Border.all(color: colors.border),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    // Obx: the list changes while you type, and when a
                    // new message arrives
                    child: Obx(() {
                      final List<ChatModel> chats = controller.chats;

                      if (controller.isLoading.value && chats.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }

                      if (chats.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            'No conversations found',
                            style: AppTextStyles.bodyMedium(
                              color: colors.textMuted,
                            ),
                          ),
                        );
                      }

                      return Column(
                        children: [
                        ...chats.map((chat) {
                          return ConversationTile(
                            initials: AppFormat.initials(chat.customerName),
                            name: chat.customerName,
                            message: chat.lastText(),
                            time: controller.timeText(chat),
                            unreadCount: chat.unreadForManager,
                            avatarStyle: 'marigold',
                            showDivider: chat != chats.last,
                            onTap: () {
                              controller.openChat(chat);
                            },
                          );
                        }),
                        // Agla page aa raha hai
                        if (controller.isLoading.value)
                          const Padding(
                            padding: EdgeInsets.all(12),
                            child: CircularProgressIndicator(),
                          ),
                        ],
                      );
                    }),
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
