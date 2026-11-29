export class HttpError extends Error {
  constructor(
    public readonly status: number,
    public readonly code: string,
    message: string,
  ) {
    super(message);
  }
}

export const badRequest = (m: string, code = 'BAD_REQUEST') => new HttpError(400, code, m);
export const unauthorized = (m = 'Authentication required', code = 'UNAUTHORIZED') => new HttpError(401, code, m);
export const forbidden = (m: string, code = 'FORBIDDEN') => new HttpError(403, code, m);
export const notFound = (m = 'Resource not found') => new HttpError(404, 'NOT_FOUND', m);
