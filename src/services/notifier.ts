import type { DeviceRepository } from '../repositories/deviceRepository.js';
import type { Category, NotificationRepository } from '../repositories/notificationRepository.js';
import type { PushSender } from './pushSender.js';

export interface NotifyResult {
  stored: boolean;
  pushed: number;
}

/** Stores an in-app notification and (if allowed) pushes it to the user's phones. */
export class Notifier {
  constructor(
    private readonly notifications: NotificationRepository,
    private readonly devices: DeviceRepository,
    private readonly push: PushSender,
  ) {}

  async notify(userId: number, n: { title: string; body: string; category: Category }): Promise<NotifyResult> {
    const prefs = await this.notifications.prefs(userId);
    const allowed =
      n.category === 'reminder' ? prefs.medicine_reminders
      : n.category === 'appointment' ? prefs.appointment_reminders
      : n.category === 'tip' ? prefs.health_tips
      : true;
    if (!allowed) return { stored: false, pushed: 0 };

    await this.notifications.add(userId, n.title, n.body, n.category);
    if (!prefs.push) return { stored: true, pushed: 0 };

    try {
      const tokens = await this.devices.tokensFor(userId);
      const res = await this.push.send(tokens, { title: n.title, body: n.body, data: { category: n.category } });
      await this.devices.removeTokens(res.invalidTokens);
      return { stored: true, pushed: res.successCount };
    } catch (e) {
      // A push failure must never fail the request; the in-app item is already stored.
      console.error('Push failed:', (e as Error).message);
      return { stored: true, pushed: 0 };
    }
  }
}
