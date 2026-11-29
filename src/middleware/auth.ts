import type { RequestHandler } from 'express';
import type { UserRepository } from '../repositories/userRepository.js';
import type { AuthProvider, VerifiedToken } from '../services/authProvider.js';
import { asyncHandler } from '../utils/http.js';
import { forbidden, unauthorized } from '../utils/httpError.js';

declare module 'express-serve-static-core' {
  interface Request {
    auth?: VerifiedToken;
    userId?: number;
  }
}

/** Verifies the Firebase ID token. The uid comes ONLY from the verified token. */
export const authenticate = (provider: AuthProvider): RequestHandler =>
  asyncHandler(async (req, _res, next) => {
    const header = req.header('authorization') ?? '';
    const match = /^Bearer (.+)$/.exec(header);
    if (!match?.[1]) throw unauthorized();
    try {
      req.auth = await provider.verify(match[1]);
    } catch {
      throw unauthorized('Invalid or expired token', 'INVALID_TOKEN');
    }
    next();
  });

/** Loads the MySQL user for the verified uid; 403 if /api/auth/sync has not run yet. */
export const requireUser = (users: UserRepository): RequestHandler =>
  asyncHandler(async (req, _res, next) => {
    const user = await users.findByUid(req.auth!.uid);
    if (!user) throw forbidden('Profile not synced. Call POST /api/auth/sync first.', 'PROFILE_NOT_SYNCED');
    req.userId = user.id;
    next();
  });
