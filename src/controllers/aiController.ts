import { z } from 'zod';
import type { ChatRepository } from '../repositories/chatRepository.js';
import { EMERGENCY_REPLY, SYSTEM_PROMPT, isEmergency } from '../services/aiPolicy.js';
import type { AiProvider } from '../services/aiProvider.js';
import { asyncHandler, ok } from '../utils/http.js';
import { HttpError } from '../utils/httpError.js';
import { parseOrThrow } from '../utils/validate.js';

const chatBody = z.object({ message: z.string().trim().min(1).max(1000) });
const CONTEXT_MESSAGES = 10;

export function aiController(chats: ChatRepository, ai: AiProvider | null) {
  return {
    /** The conversation context is read from OUR database, never trusted from the client. */
    chat: asyncHandler(async (req, res) => {
      const { message } = parseOrThrow(chatBody, req.body);
      const userId = req.userId!;

      if (isEmergency(message)) {
        await chats.add(userId, 'user', message);
        await chats.add(userId, 'assistant', EMERGENCY_REPLY);
        return ok(res, { reply: EMERGENCY_REPLY, emergency: true });
      }
      if (!ai) throw new HttpError(503, 'AI_NOT_CONFIGURED', 'The assistant is not available right now.');

      const history = (await chats.recent(userId, CONTEXT_MESSAGES)).map(({ role, content }) => ({ role, content }));
      let reply: string;
      try {
        reply = await ai.generate({ system: SYSTEM_PROMPT, history, message });
      } catch (e) {
        console.error('AI provider error:', (e as Error).message);
        throw new HttpError(502, 'AI_UNAVAILABLE', 'The assistant is temporarily unavailable. Please try again.');
      }
      await chats.add(userId, 'user', message);
      await chats.add(userId, 'assistant', reply.slice(0, 4000));
      ok(res, { reply: reply.slice(0, 4000), emergency: false });
    }),

    history: asyncHandler(async (req, res) => {
      const rows = await chats.recent(req.userId!, 50);
      ok(res, rows.map((r) => ({ role: r.role, content: r.content, created_at: r.created_at.toISOString() })));
    }),

    clear: asyncHandler(async (req, res) => {
      await chats.clear(req.userId!);
      ok(res, null, 'Chat history cleared');
    }),
  };
}
