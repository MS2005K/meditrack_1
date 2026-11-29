// Vercel serverless entry: the compiled Express app (built by `npm run build`).
import { buildProductionApp } from '../dist/bootstrap.js';

export default buildProductionApp().app;
