export const iso = (v: unknown): string | null => (v instanceof Date ? v.toISOString() : v == null ? null : String(v));
export const str = (v: unknown): string | null => (v == null ? null : String(v));
export const bool = (v: unknown): boolean => Number(v) === 1;
export const num = (v: unknown): number => Number(v);
