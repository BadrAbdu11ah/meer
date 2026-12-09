import 'package:meer_server/src/generated/protocol.dart';

class ChatErrors {
  static MeerException invalidConversationPageLimit() => MeerException(
    code: 'CHAT_INVALID_PAGE_LIMIT',
    message: 'حد الصفحة يجب أن يكون بين 1 و 100.',
  );

  static MeerException invalidMessagesPageLimit() => MeerException(
    code: 'CHAT_INVALID_PAGE_LIMIT',
    message: 'حد الصفحة يجب أن يكون بين 1 و 200.',
  );

  static MeerException invalidPageOffset() => MeerException(
    code: 'CHAT_INVALID_PAGE_OFFSET',
    message: 'إزاحة الصفحة غير صحيحة.',
  );

  static MeerException invalidMessageCursor() => MeerException(
    code: 'CHAT_INVALID_CURSOR',
    message: 'يجب تحديد تاريخ الرسالة ومعرّفها معًا.',
  );

  static MeerException conversationNotFound() => MeerException(
    code: 'CHAT_CONVERSATION_NOT_FOUND',
    message: 'لم يتم العثور على محادثة هذا الطلب.',
  );

  static MeerException emptyMessage() => MeerException(
    code: 'CHAT_EMPTY_MESSAGE',
    message: 'لا يمكن إرسال رسالة فارغة.',
  );

  static MeerException messageTooLong() => MeerException(
    code: 'CHAT_MESSAGE_TOO_LONG',
    message: 'يجب ألا تتجاوز الرسالة 2000 حرف.',
  );

  static MeerException closedAfterDeadline() => MeerException(
    code: 'CHAT_CLOSED',
    message: 'تم إغلاق المحادثة بعد انتهاء مهلة الطلب.',
  );

  static MeerException conversationClosed() => MeerException(
    code: 'CHAT_CLOSED',
    message: 'المحادثة مغلقة ولا يمكن إرسال رسائل جديدة.',
  );
}
