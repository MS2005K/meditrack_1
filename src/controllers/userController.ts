import { z } from 'zod';
import type { UserRepository, UserRow } from '../repositories/userRepository.js';
import type { AuthProvider } from '../services/authProvider.js';
import { asyncHandler, ok } from '../utils/http.js';
import { badRequest, forbidden } from '../utils/httpError.js';
import { parseOrThrow } from '../utils/validate.js';

const syncBody = z.object({ name: z.string().trim().min(1).max(100).optional() }).default({});
const updateBody = z.object({
  name: z.string().trim().min(1).max(100),
  phone: z.string().trim().regex(/^[0-9+()\-\s]{7,20}$/, 'invalid phone').nullish(),
  bio: z.string().trim().max(160).nullish(),
});

const profile = (u: UserRow, emailVerified: boolean) => ({
  id: u.id,
  email: u.email,
  name: u.name,
  phone: u.phone,
  bio: u.bio,
  email_verified: emailVerified,
  created_at: u.created_at.toISOString(),
});

export function userController(users: UserRepository, provider: AuthProvider) {
  return {
    /** Find-or-create the MySQL profile for the verified Firebase user. Idempotent. */
    sync: asyncHandler(async (req, res) => {
      const auth = req.auth!;
      const body = parseOrThrow(syncBody, req.body);
      const existing = await users.findByUid(auth.uid);
      if (existing) return ok(res, profile(existing, auth.emailVerified), 'Profile found');
      if (!auth.email) throw badRequest('Account has no email address', 'NO_EMAIL');
      const name = body.name ?? auth.name ?? auth.email.split('@')[0] ?? 'User';
      const created = await users.create(auth.uid, auth.email, name.slice(0, 100));
      ok(res, profile(created, auth.emailVerified), 'Profile created', 201);
    }),

    me: asyncHandler(async (req, res) => {
      const u = await users.findByUid(req.auth!.uid);
      if (!u) throw forbidden('Profile not synced. Call POST /api/auth/sync first.', 'PROFILE_NOT_SYNCED');
      ok(res, profile(u, req.auth!.emailVerified));
    }),

    update: asyncHandler(async (req, res) => {
      const body = parseOrThrow(updateBody, req.body);
      await users.update(req.userId!, body.name, body.phone ?? null, body.bio ?? null);
      const u = (await users.findByUid(req.auth!.uid))!;
      ok(res, profile(u, req.auth!.emailVerified), 'Profile updated');
    }),

    /** Idempotent: DB rows first (cascade), then the Firebase account. */
    remove: asyncHandler(async (req, res) => {
      await users.deleteByUid(req.auth!.uid);
      await provider.deleteUser(req.auth!.uid);
      ok(res, null, 'Account deleted');
    }),
  };
}
