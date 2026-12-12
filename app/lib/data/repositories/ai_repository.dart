import '../../core/network/api_client.dart';
import '../models/chat_message.dart';

abstract interface class AiRepository {
  /// Sends [message] and returns the assistant reply. The server builds the
  /// conversation context from its own database, so no history is uploaded.
  Future<String> ask(String message);

  /// Previous conversation, oldest first.
  Future<List<ChatMessage>> history();

  Future<void> clearHistory();
}

/// Talks to `/api/ai/*`. The Gemini key never reaches the app.
class ApiAiRepository implements AiRepository {
  ApiAiRepository(this._client);

  final ApiClient _client;

  @override
  Future<String> ask(String message) async {
    final data = await _client.post('/api/ai/chat', body: {'message': message});
    return (data as Map<String, dynamic>)['reply'] as String;
  }

  @override
  Future<List<ChatMessage>> history() async {
    final data = await _client.get('/api/ai/history') as List;
    return data.map((e) {
      final m = e as Map<String, dynamic>;
      return ChatMessage(
        text: m['content'] as String,
        isUser: m['role'] == 'user',
        createdAt: DateTime.parse(m['created_at'] as String).toLocal(),
      );
    }).toList();
  }

  @override
  Future<void> clearHistory() async {
    await _client.delete('/api/ai/history');
  }
}
