import { createApp } from './app.js';
import { createPool } from './config/db.js';
import { loadEnv } from './config/env.js';
import { GeminiProvider } from './services/aiProvider.js';
import { FirebaseAuthProvider } from './services/authProvider.js';
import { FirebasePushSender } from './services/pushSender.js';

/** Builds the production app from process.env. Shared by the local server and the Vercel handler. */
export function buildProductionApp() {
  const env = loadEnv();
  const ai = env.GEMINI_API_KEY ? new GeminiProvider(env.GEMINI_API_KEY, env.GEMINI_MODEL) : null;
  const app = createApp(env, createPool(env), new FirebaseAuthProvider(env.FIREBASE_SERVICE_ACCOUNT_BASE64), {
    ai,
    push: new FirebasePushSender(),
  });
  return { app, env, aiEnabled: ai !== null };
}
