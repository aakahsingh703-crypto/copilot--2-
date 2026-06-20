import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:copilot/services/chat_service.dart';
import 'package:copilot/models/message_model.dart';

final chatServiceProvider = Provider<ChatService>((ref) => ChatService());

final messagesProvider = StreamProvider.family<List<MessageModel>, ChatParams>((
  ref,
  params,
) {
  return ref
      .watch(chatServiceProvider)
      .getMessages(params.userId1, params.userId2);
});

final conversationsProvider =
    StreamProvider.family<List<ChatConversation>, String>((ref, userId) {
      return ref.watch(chatServiceProvider).getConversations(userId);
    });

class ChatParams {
  final String userId1;
  final String userId2;

  ChatParams({required this.userId1, required this.userId2});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatParams &&
          runtimeType == other.runtimeType &&
          userId1 == other.userId1 &&
          userId2 == other.userId2;

  @override
  int get hashCode => userId1.hashCode ^ userId2.hashCode;
}
