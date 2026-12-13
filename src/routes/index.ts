import express, { Router, type RequestHandler } from 'express';
import type { Db } from '../config/db.js';
import { aiController } from '../controllers/aiController.js';
import { deviceController } from '../controllers/deviceController.js';
import { doseController } from '../controllers/doseController.js';
import { IMAGE_TYPES, recordImageController } from '../controllers/recordImageController.js';
import { notificationController } from '../controllers/notificationController.js';
import { resourceController } from '../controllers/resourceController.js';
import { userController } from '../controllers/userController.js';
import { authenticate, requireUser } from '../middleware/auth.js';
import { ChatRepository } from '../repositories/chatRepository.js';
import { DeviceRepository } from '../repositories/deviceRepository.js';
import { DoseRepository } from '../repositories/doseRepository.js';
import { NotificationRepository } from '../repositories/notificationRepository.js';
import { RecordImageRepository } from '../repositories/recordImageRepository.js';
import { ResourceRepository } from '../repositories/resourceRepository.js';
import { UserRepository } from '../repositories/userRepository.js';
import { appointments } from '../resources/appointments.js';
import { healthRecords } from '../resources/healthRecords.js';
import { medicines } from '../resources/medicines.js';
import { reminders } from '../resources/reminders.js';
import type { ResourceDef } from '../resources/types.js';
import type { AiProvider } from '../services/aiProvider.js';
import type { AuthProvider } from '../services/authProvider.js';
import { Notifier } from '../services/notifier.js';
import type { PushSender } from '../services/pushSender.js';
import { asyncHandler, ok } from '../utils/http.js';

const resources: ResourceDef[] = [medicines, reminders, appointments, healthRecords] as ResourceDef[];

export interface Extras {
  ai: AiProvider | null;
  push: PushSender;
  /** Per-user limiter for the (costly) AI endpoint. */
  aiLimiter: RequestHandler;
}

export function buildRouter(db: Db, provider: AuthProvider, extras: Extras): Router {
  const router = Router();
  const users = new UserRepository(db);
  const auth = authenticate(provider);
  const owner = requireUser(users);
  const uc = userController(users, provider);

  router.get('/health', (_req, res) => ok(res, { status: 'up' }));
  router.get(
    '/ready',
    asyncHandler(async (_req, res) => {
      await db.query('SELECT 1');
      ok(res, { database: 'up' });
    }),
  );

  router.post('/api/auth/sync', auth, uc.sync);
  router.get('/api/users/me', auth, uc.me);
  router.put('/api/users/me', auth, owner, uc.update);
  router.delete('/api/users/me', auth, uc.remove);

  const devices = new DeviceRepository(db);
  const notifications = new NotificationRepository(db);
  const notifier = new Notifier(notifications, devices, extras.push);
  const dc = deviceController(devices);
  const nc = notificationController(notifications, notifier);
  const ac = aiController(new ChatRepository(db), extras.ai);

  router.post('/api/devices', auth, owner, dc.register);
  router.delete('/api/devices/:token', auth, owner, dc.unregister);

  router.get('/api/notifications', auth, owner, nc.list);
  router.post('/api/notifications', auth, owner, nc.create);
  router.post('/api/notifications/test', auth, owner, nc.sendTest);
  router.post('/api/notifications/read-all', auth, owner, nc.markAllRead);
  router.delete('/api/notifications', auth, owner, nc.clearAll);
  router.post('/api/notifications/:id/read', auth, owner, nc.markRead);
  router.get('/api/notification-preferences', auth, owner, nc.getPrefs);
  router.put('/api/notification-preferences', auth, owner, nc.savePrefs);

  router.post('/api/ai/chat', auth, owner, extras.aiLimiter, ac.chat);
  router.get('/api/ai/history', auth, owner, ac.history);
  router.delete('/api/ai/history', auth, owner, ac.clear);

  const dose = doseController(new DoseRepository(db));
  router.get('/api/doses', auth, owner, dose.list);
  router.put('/api/doses', auth, owner, dose.mark);
  router.delete('/api/doses/:id', auth, owner, dose.undo);

  // Record photos: raw bytes (the phone compresses them first), 2 MB cap, own body parser.
  const images = recordImageController(new RecordImageRepository(db));
  const rawImage = express.raw({ type: IMAGE_TYPES, limit: '2mb' });
  router.put('/api/health-records/:id/image', auth, owner, rawImage, images.put);
  router.get('/api/health-records/:id/image', auth, owner, images.get);
  router.delete('/api/health-records/:id/image', auth, owner, images.remove);

  for (const def of resources) {
    const h = resourceController(db, def, new ResourceRepository(db, def));
    const base = `/api/${def.path}`;
    router.get(base, auth, owner, h.list);
    router.post(base, auth, owner, h.create);
    router.get(`${base}/:id`, auth, owner, h.get);
    router.put(`${base}/:id`, auth, owner, h.replace);
    router.delete(`${base}/:id`, auth, owner, h.remove);
  }

  return router;
}
