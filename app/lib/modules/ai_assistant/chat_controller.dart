import 'package:get/get.dart';

import '../../core/errors/app_exception.dart';
import '../../data/models/chat_message.dart';
import '../../data/repositories/ai_repository.dart';
import '../authentication/session_aware.dart';

class ChatController extends GetxController with SessionAware {
  ChatController(this._repository);

  final AiRepository _repository;

  static const suggestions = [
    'How do I add a medicine?',
    'How do reminders work?',
    'How can I organise my health records?',
    'What does "dosage" mean?',
  ];

  final messages = <ChatMessage>[].obs;
  final isTyping = false.obs;

  /// Set when the last request failed; the UI then offers "Retry".
  final failedMessage = RxnString();
  final errorText = RxnString();

  @override
  void onSignedIn() => _loadHistory();

  Future<void> _loadHistory() async {
    try {
      messages.assignAll(await _repository.history());
    } on Object {
      // History is a convenience; the chat still works without it.
    }
  }

  Future<void> clearHistory() async {
    try {
      await _repository.clearHistory();
      messages.clear();
      failedMessage.value = null;
      errorText.value = null;
    } on Object catch (error) {
      errorText.value = errorMessage(error);
    }
  }

  @override
  void onSignedOut() {
    messages.clear();
    isTyping.value = false;
    failedMessage.value = null;
    errorText.value = null;
  }

  Future<void> send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || isTyping.value) return;
    failedMessage.value = null;
    errorText.value = null;
    messages.add(ChatMessage(text: text, isUser: true, createdAt: DateTime.now()));
    await _requestReply(text);
  }

  /// Re-sends the failed message without adding it to the history twice.
  Future<void> retry() async {
    final text = failedMessage.value;
    if (text == null || isTyping.value) return;
    failedMessage.value = null;
    errorText.value = null;
    await _requestReply(text);
  }

  Future<void> _requestReply(String text) async {
    isTyping.value = true;
    try {
      final reply = await _repository.ask(text);
      messages.add(
        ChatMessage(text: reply, isUser: false, createdAt: DateTime.now()),
      );
    } on Object catch (error) {
      failedMessage.value = text;
      errorText.value = errorMessage(error);
    } finally {
      isTyping.value = false;
    }
  }
}
