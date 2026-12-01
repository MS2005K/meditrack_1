import type { RecordImageRepository } from '../repositories/recordImageRepository.js';
import { asyncHandler, ok } from '../utils/http.js';
import { badRequest, notFound } from '../utils/httpError.js';
import { idParam, parseOrThrow } from '../utils/validate.js';

export const IMAGE_TYPES = ['image/jpeg', 'image/png', 'image/webp'];

/** Checks the file's first bytes, so a renamed text file cannot be stored as a "photo". */
export function matchesSignature(mime: string, b: Buffer): boolean {
  if (mime === 'image/jpeg') return b.length > 3 && b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff;
  if (mime === 'image/png') return b.length > 8 && b.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]));
  if (mime === 'image/webp') return b.length > 12 && b.subarray(0, 4).toString('ascii') === 'RIFF' && b.subarray(8, 12).toString('ascii') === 'WEBP';
  return false;
}

export function recordImageController(repo: RecordImageRepository) {
  const recordId = (p: unknown) => parseOrThrow(idParam, p);
  return {
    put: asyncHandler(async (req, res) => {
      const id = recordId(req.params.id);
      if (!(await repo.recordExists(req.userId!, id))) throw notFound('Health record not found');
      const mime = String(req.headers['content-type'] ?? '').split(';')[0]!.trim().toLowerCase();
      const body = req.body as unknown;
      if (!Buffer.isBuffer(body) || body.length === 0) {
        throw badRequest(`Send the photo as the raw body with Content-Type ${IMAGE_TYPES.join(', ')}`, 'VALIDATION_ERROR');
      }
      if (!matchesSignature(mime, body)) throw badRequest('File content does not match its image type', 'VALIDATION_ERROR');
      await repo.save(req.userId!, id, { mimeType: mime, data: body });
      ok(res, { has_image: true }, 'Photo saved');
    }),
    get: asyncHandler(async (req, res) => {
      const image = await repo.get(req.userId!, recordId(req.params.id));
      if (!image) throw notFound('This record has no photo');
      res.set({ 'Content-Type': image.mimeType, 'Cache-Control': 'private, max-age=3600', 'X-Content-Type-Options': 'nosniff' });
      res.send(image.data);
    }),
    remove: asyncHandler(async (req, res) => {
      if (!(await repo.remove(req.userId!, recordId(req.params.id)))) throw notFound('This record has no photo');
      ok(res, { has_image: false }, 'Photo removed');
    }),
  };
}
