import { getMessaging } from 'firebase-admin/messaging';

export interface PushPayload {
  title: string;
  body: string;
  data?: Record<string, string>;
}

export interface PushResult {
  successCount: number;
  /** Tokens Firebase says no longer exist (app uninstalled / token rotated). */
  invalidTokens: string[];
}

/** Abstraction over FCM so tests inject a fake (Dependency Inversion). */
export interface PushSender {
  send(tokens: string[], payload: PushPayload): Promise<PushResult>;
}

const DEAD_TOKEN_CODES = new Set([
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
]);

export class FirebasePushSender implements PushSender {
  async send(tokens: string[], payload: PushPayload): Promise<PushResult> {
    if (tokens.length === 0) return { successCount: 0, invalidTokens: [] };
    const res = await getMessaging().sendEachForMulticast({
      tokens,
      notification: { title: payload.title, body: payload.body },
      data: payload.data,
      android: { priority: 'high' },
    });
    const invalidTokens = res.responses.flatMap((r, i) =>
      !r.success && r.error && DEAD_TOKEN_CODES.has(r.error.code) ? [tokens[i]!] : [],
    );
    return { successCount: res.successCount, invalidTokens };
  }
}
