export function parsePageLimit(q: any, defaults = { page: 1, limit: 20, maxLimit: 200 }) {
  const page = Math.max(Number(q.page ?? defaults.page), 1);
  const limit = Math.min(Math.max(Number(q.limit ?? defaults.limit), 1), defaults.maxLimit);
  const skip = (page - 1) * limit;
  return { page, limit, skip };
}
