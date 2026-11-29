import { z } from 'zod';
import type { DeviceRepository } from '../repositories/deviceRepository.js';
import { asyncHandler, ok } from '../utils/http.js';
import { parseOrThrow } from '../utils/validate.js';

const body = z.object({
  token: z.string().trim().min(20).max(255),
  platform: z.enum(['android', 'ios']).default('android'),
});

export function deviceController(devices: DeviceRepository) {
  return {
    register: asyncHandler(async (req, res) => {
      const b = parseOrThrow(body, req.body);
      await devices.upsert(req.userId!, b.token, b.platform);
      ok(res, null, 'Device registered');
    }),
    unregister: asyncHandler(async (req, res) => {
      const token = parseOrThrow(z.string().min(20).max(255), req.params.token);
      await devices.remove(req.userId!, token);
      ok(res, null, 'Device removed');
    }),
  };
}
