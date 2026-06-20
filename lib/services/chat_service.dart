import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:copilot/models/message_model.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String getChatId(String userId1, String userId2) {
    final ids = [userId1, userId2]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  /// Ensure a chat document exists with participants metadata.
  Future<void> _ensureChatDoc({
    required String chatId,
    required String userA,
    required String userB,
    String? lastMessage,
    DateTime? lastMessageAt,
  }) async {
    final chatRef = _firestore.collection('chats').doc(chatId);
    final nowTs = FieldValue.serverTimestamp();

    try {
      final chatSnap = await chatRef.get();
      if (!chatSnap.exists) {
        // Create with complete metadata that many rules expect
        await chatRef.set({
          'id': chatId,
          'createdBy': userA,
          // Common rule patterns check array membership; include both array and map and an alias
          'participants': [userA, userB],
          'members': [userA, userB],
          'participantsMap': {userA: true, userB: true},
          'participantCount': 2,
          'createdAt': nowTs,
          'updatedAt': nowTs,
          if (lastMessage != null) 'lastMessage': lastMessage,
          if (lastMessageAt != null)
            'lastMessageAt': Timestamp.fromDate(lastMessageAt),
        });
      } else {
        // Heal missing fields to satisfy stricter rules if an older doc exists
        final data = chatSnap.data() as Map<String, dynamic>? ?? {};
        final existingParticipants = List<String>.from(
          data['participants'] ?? [],
        );
        final needParticipants =
            !existingParticipants.contains(userA) ||
            !existingParticipants.contains(userB);

        final Map<String, dynamic> patch = {
          'updatedAt': nowTs,
          if (lastMessage != null) 'lastMessage': lastMessage,
          if (lastMessageAt != null)
            'lastMessageAt': Timestamp.fromDate(lastMessageAt),
        };

        if (needParticipants) {
          patch['participants'] = FieldValue.arrayUnion([userA, userB]);
          patch['members'] = FieldValue.arrayUnion([userA, userB]);
        }
        if (!(data['participantsMap'] is Map)) {
          patch['participantsMap'] = {userA: true, userB: true};
        } else {
          // Merge any missing keys
          final m = Map<String, dynamic>.from(data['participantsMap']);
          m[userA] = true;
          m[userB] = true;
          patch['participantsMap'] = m;
        }
        if (data['participantCount'] != 2) {
          patch['participantCount'] = 2;
        }
        if (data['createdBy'] == null) {
          patch['createdBy'] = userA;
        }

        await chatRef.set(patch, SetOptions(merge: true));
      }
    } catch (e) {
      // ignore: avoid_print
      print('ChatService._ensureChatDoc failed for $chatId: $e');
      rethrow;
    }
  }

  Future<void> sendMessage(
    String senderId,
    String receiverId,
    String text,
  ) async {
    final chatId = getChatId(senderId, receiverId);
    final messagesRef = _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages');
    final newMsgRef = messagesRef.doc();
    final now = DateTime.now();

    try {
      // Ensure/update chat doc metadata FIRST to satisfy common security rules
      await _ensureChatDoc(
        chatId: chatId,
        userA: senderId,
        userB: receiverId,
        lastMessage: text,
        lastMessageAt: now,
      );
    } catch (e) {
      // ignore: avoid_print
      print('ChatService.sendMessage ensureChat failed for chat=$chatId: $e');
      rethrow;
    }

    try {
      // Write message inside chats/{chatId}/messages for security-rule alignment
      await newMsgRef.set({
        'id': newMsgRef.id,
        'chatId': chatId,
        'senderId': senderId,
        'receiverId': receiverId,
        'text': text,
        'timestamp': Timestamp.fromDate(now),
        'isRead': false,
      });
    } catch (e) {
      // ignore: avoid_print
      print(
        'ChatService.sendMessage messageWrite failed for chat=$chatId msg=${newMsgRef.id}: $e',
      );
      rethrow;
    }

    try {
      // Optionally update chat metadata again (idempotent and inexpensive)
      await _ensureChatDoc(
        chatId: chatId,
        userA: senderId,
        userB: receiverId,
        lastMessage: text,
        lastMessageAt: now,
      );
    } catch (_) {
      // Swallow final metadata update failures
    }
  }

  Stream<List<MessageModel>> getMessages(String userId1, String userId2) {
    final chatId = getChatId(userId1, userId2);
    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => MessageModel.fromJson(doc.data()))
              .toList(),
        );
  }

  Future<void> markAsRead({
    required String userId1,
    required String userId2,
    required String messageId,
  }) async {
    try {
      final chatId = getChatId(userId1, userId2);
      await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .update({'isRead': true});
    } catch (e) {
      rethrow;
    }
  }

  /// Get all conversations for a user
  Stream<List<ChatConversation>> getConversations(String userId) {
    // Avoid composite index requirement by sorting client-side
    return _firestore
        .collection('chats')
        .where('participants', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
          final conversations = <ChatConversation>[];
          for (final doc in snapshot.docs) {
            final data = doc.data();
            final participants = List<String>.from(data['participants'] ?? []);
            // Get the other user (not the current user)
            final otherUserId = participants.firstWhere(
              (id) => id != userId,
              orElse: () => '',
            );
            if (otherUserId.isNotEmpty) {
              conversations.add(
                ChatConversation(
                  chatId: doc.id,
                  otherUserId: otherUserId,
                  lastMessage: data['lastMessage'] as String? ?? '',
                  lastMessageAt:
                      (data['lastMessageAt'] as Timestamp?)?.toDate() ??
                      DateTime.now(),
                ),
              );
            }
          }
          // Sort by lastMessageAt descending (most recent first)
          conversations.sort(
            (a, b) => b.lastMessageAt.compareTo(a.lastMessageAt),
          );
          return conversations;
        });
  }
}

/// Model for chat conversation summary
class ChatConversation {
  final String chatId;
  final String otherUserId;
  final String lastMessage;
  final DateTime lastMessageAt;

  ChatConversation({
    required this.chatId,
    required this.otherUserId,
    required this.lastMessage,
    required this.lastMessageAt,
  });
}
