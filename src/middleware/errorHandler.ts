import type { ErrorRequestHandler, RequestHandler } from 'express';
import { HttpError } from '../utils/httpError.js';

export const notFoundHandler: RequestHandler = (_req, res) => {
  res.status(404).json({ success: false, message: 'Route not found', code: 'NOT_FOUND' });
};

/** Never leaks stack traces, SQL or internals to clients. */
export const errorHandler: ErrorRequestHandler = (err, _req, res, _next) => {
  if (err instanceof HttpError) {
    res.status(err.status).json({ success: false, message: err.message, code: err.code });
    return;
  }
  if ((err as { type?: string }).type === 'entity.parse.failed') {
    res.status(400).json({ success: false, message: 'Malformed JSON body', code: 'BAD_REQUEST' });
    return;
  }
  if ((err as { type?: string }).type === 'entity.too.large') {
    res.status(413).json({ success: false, message: 'Payload too large', code: 'PAYLOAD_TOO_LARGE' });
    return;
  }
  if (process.env.NODE_ENV !== 'test') console.error('Unhandled error:', (err as Error).message);
  res.status(500).json({ success: false, message: 'Internal server error', code: 'INTERNAL_ERROR' });
};
