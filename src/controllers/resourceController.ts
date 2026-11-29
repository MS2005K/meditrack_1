import type { Request, RequestHandler } from 'express';
import type { Db } from '../config/db.js';
import type { ResourceRepository } from '../repositories/resourceRepository.js';
import type { ResourceDef } from '../resources/types.js';
import { asyncHandler, ok } from '../utils/http.js';
import { notFound } from '../utils/httpError.js';
import { idParam, pagination, parseOrThrow } from '../utils/validate.js';

export interface ResourceHandlers {
  list: RequestHandler;
  get: RequestHandler;
  create: RequestHandler;
  replace: RequestHandler;
  remove: RequestHandler;
}

export function resourceController(db: Db, def: ResourceDef, repo: ResourceRepository): ResourceHandlers {
  const id = (req: Request) => parseOrThrow(idParam, req.params.id);
  const label = def.path.replace(/-/g, ' ');

  return {
    list: asyncHandler(async (req, res) => {
      const { limit, offset } = parseOrThrow(pagination, req.query);
      ok(res, await repo.list(req.userId!, limit, offset));
    }),
    get: asyncHandler(async (req, res) => {
      const row = await repo.get(req.userId!, id(req));
      if (!row) throw notFound(`${label} item not found`);
      ok(res, row);
    }),
    create: asyncHandler(async (req, res) => {
      const body = parseOrThrow(def.schema, req.body);
      await def.beforeSave?.(db, req.userId!, body);
      const newId = await repo.create(req.userId!, def.toRow(body));
      ok(res, await repo.get(req.userId!, newId), 'Created', 201);
    }),
    replace: asyncHandler(async (req, res) => {
      const rid = id(req);
      const body = parseOrThrow(def.schema, req.body);
      if (!(await repo.get(req.userId!, rid))) throw notFound(`${label} item not found`);
      await def.beforeSave?.(db, req.userId!, body);
      await repo.replace(req.userId!, rid, def.toRow(body));
      ok(res, await repo.get(req.userId!, rid), 'Updated');
    }),
    remove: asyncHandler(async (req, res) => {
      if (!(await repo.remove(req.userId!, id(req)))) throw notFound(`${label} item not found`);
      ok(res, null, 'Deleted');
    }),
  };
}
