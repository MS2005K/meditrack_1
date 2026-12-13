import { z } from 'zod';
import type { NotificationRepository } from '../repositories/notificationRepository.js';
import type { Notifier } from '../services/notifier.js';
import { asyncHandler, ok } from '../utils/http.js';
import { notFound } from '../utils/httpError.js';
import { idParam, pagination, parseOrThrow } from '../utils/validate.js';

const prefsBody = z.object({
  medicine_reminders: z.boolean(),
  appointment_reminders: z.boolean(),
  health_tips: z.boolean(),
  push: z.boolean(),
});

const createBody = z.object({
  title: z.string().trim().min(1).max(150),
  body: z.string().trim().min(1).max(500),
  category: z.enum(['reminder', 'appointment', 'tip', 'system']).default('reminder'),
});

export function notificationController(repo: NotificationRepository, notifier: Notifier) {
  return {
    list: asyncHandler(async (req, res) => {
      const { limit, offset } = parseOrThrow(pagination, req.query);
      ok(res, await repo.list(req.userId!, limit, offset));
    }),
    create: asyncHandler(async (req, res) => {
      const b = parseOrThrow(createBody, req.body);
      ok(res, await repo.addOncePerDay(req.userId!, b.title, b.body, b.category), 'Notification saved');
    }),
    markRead: asyncHandler(async (req, res) => {
      const id = parseOrThrow(idParam, req.params.id);
      if (!(await repo.markRead(req.userId!, id))) throw notFound('Notification not found');
      ok(res, null, 'Marked as read');
    }),
    markAllRead: asyncHandler(async (req, res) => {
      await repo.markAllRead(req.userId!);
      ok(res, null, 'All marked as read');
    }),
    clearAll: asyncHandler(async (req, res) => {
      await repo.clearAll(req.userId!);
      ok(res, null, 'Notifications cleared');
    }),
    /** Lets the user verify that push works on their phone. */
    sendTest: asyncHandler(async (req, res) => {
      const r = await notifier.notify(req.userId!, {
        title: 'MediTrack test notification',
        body: 'Push notifications are working on this device.',
        category: 'system',
      });
      ok(res, r, 'Test notification sent');
    }),
    getPrefs: asyncHandler(async (req, res) => ok(res, await repo.prefs(req.userId!))),
    savePrefs: asyncHandler(async (req, res) => {
      const p = parseOrThrow(prefsBody, req.body);
      await repo.savePrefs(req.userId!, p);
      ok(res, await repo.prefs(req.userId!), 'Preferences saved');
    }),
  };
}
