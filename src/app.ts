import cors from 'cors';
import express, { type Express } from 'express';
import rateLimit from 'express-rate-limit';
import helmet from 'helmet';
import type { Db } from './config/db.js';
import type { Env } from './config/env.js';
import { errorHandler, notFoundHandler } from './middleware/errorHandler.js';
import { buildRouter, type Extras } from './routes/index.js';
import type { AuthProvider } from './services/authProvider.js';
import type { PushSender } from './services/pushSender.js';
import type { AiProvider } from './services/aiProvider.js';

const noPush: PushSender = { send: async () => ({ successCount: 0, invalidTokens: [] }) };

export interface Deps {
  ai?: AiProvider | null;
  push?: PushSender;
}

export function createApp(env: Env, db: Db, provider: AuthProvider, deps: Deps = {}): Express {
  const app = express();
  app.set('trust proxy', 1);
  app.disable('x-powered-by');
  app.use(helmet());
  const origins = env.CORS_ORIGINS.split(',').map((s) => s.trim()).filter(Boolean);
  app.use(cors({ origin: origins.length ? origins : false }));
  app.use(express.json({ limit: '100kb' }));
  if (env.NODE_ENV !== 'test') {
    app.use(rateLimit({ windowMs: 60_000, limit: 120, standardHeaders: true, legacyHeaders: false }));
  }
  const aiLimiter =
    env.NODE_ENV === 'test'
      ? (_q: unknown, _s: unknown, next: () => void) => next()
      : rateLimit({
          windowMs: 60_000,
          limit: 15,
          standardHeaders: true,
          legacyHeaders: false,
          keyGenerator: (req) => `user-${req.userId ?? 'anon'}`,
        });
  const extras: Extras = { ai: deps.ai ?? null, push: deps.push ?? noPush, aiLimiter: aiLimiter as Extras['aiLimiter'] };
  app.use(buildRouter(db, provider, extras));
  app.use(notFoundHandler);
  app.use(errorHandler);
  return app;
}
