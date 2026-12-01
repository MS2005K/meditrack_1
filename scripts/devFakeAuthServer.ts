// TEST-ONLY server for Newman/Postman runs without Firebase. Token "tok-<name>" => uid "<name>".
// Refuses to start unless DB_NAME ends with _test. NEVER deploy this file.
import { createApp } from '../src/app.js';
import { createPool } from '../src/config/db.js';
import { loadEnv } from '../src/config/env.js';
import type { AuthProvider } from '../src/services/authProvider.js';

const env = loadEnv();
if (!env.DB_NAME.endsWith('_test')) throw new Error('Refusing: DB_NAME must end with _test');

const fake: AuthProvider = {
  async verify(t) {
    if (!t.startsWith('tok-')) throw new Error('bad');
    const uid = t.slice(4);
    return { uid, email: `${uid}@test.dev`, emailVerified: true, name: undefined };
  },
  async deleteUser() {},
};
createApp(env, createPool(env), fake).listen(env.PORT, () => console.log(`FAKE-AUTH test API on :${env.PORT}`));
