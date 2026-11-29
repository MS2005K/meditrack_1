import { z } from 'zod';
import type { DoseRepository } from '../repositories/doseRepository.js';
import { asyncHandler, ok } from '../utils/http.js';
import { badRequest, notFound } from '../utils/httpError.js';
import { dateStr, idParam, parseOrThrow } from '../utils/validate.js';

const MAX_RANGE_DAYS = 62;

const rangeQuery = z.object({ from: dateStr, to: dateStr });
const markBody = z.object({
  medicine_id: z.number().int().positive(),
  date: dateStr,
  time: z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/, 'must be HH:mm'),
  status: z.enum(['taken', 'skipped']),
});

const days = (a: string, b: string) => (Date.parse(b) - Date.parse(a)) / 86_400_000;
/** True only for real calendar days (rejects 2026-02-30, which JS would silently roll over). */
const isRealDate = (d: string) => new Date(`${d}T00:00:00Z`).toISOString().slice(0, 10) === d;

export function doseController(repo: DoseRepository) {
  return {
    list: asyncHandler(async (req, res) => {
      const { from, to } = parseOrThrow(rangeQuery, req.query);
      const span = days(from, to);
      if (!isRealDate(from) || !isRealDate(to) || span < 0 || span > MAX_RANGE_DAYS) {
        throw badRequest(`from..to must be a valid range of at most ${MAX_RANGE_DAYS} days`, 'VALIDATION_ERROR');
      }
      ok(res, await repo.list(req.userId!, from, to));
    }),
    mark: asyncHandler(async (req, res) => {
      const b = parseOrThrow(markBody, req.body);
      if (!isRealDate(b.date)) throw badRequest('date: not a real calendar date', 'VALIDATION_ERROR');
      if (!(await repo.medicineExists(req.userId!, b.medicine_id))) throw notFound('Medicine not found');
      ok(res, await repo.upsert(req.userId!, { medicineId: b.medicine_id, date: b.date, time: b.time, status: b.status }), 'Dose saved');
    }),
    undo: asyncHandler(async (req, res) => {
      const id = parseOrThrow(idParam, req.params.id);
      if (!(await repo.remove(req.userId!, id))) throw notFound('Dose log not found');
      ok(res, null, 'Dose log removed');
    }),
  };
}
