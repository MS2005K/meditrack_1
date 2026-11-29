import { buildProductionApp } from './bootstrap.js';

const { app, env, aiEnabled } = buildProductionApp();
app.listen(env.PORT, () => console.log(`MediTrack API listening on :${env.PORT} (AI ${aiEnabled ? 'on' : 'off'})`));
