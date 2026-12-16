import { failOn } from './errors.ts';

// The API returns at most 1,000 rows a request. Reads that can pass that, such
// as everything in every kit, ask for one page after another. The query must
// have a fixed order, or the pages could overlap.
const PAGE_ROWS = 1000;

type PageResult<T> = { data: T[] | null; error: { message: string; code?: string | null } | null };

export async function allRows<T>(page: (from: number, to: number) => PromiseLike<PageResult<T>>): Promise<T[]> {
  const rows: T[] = [];
  for (;;) {
    const { data, error } = await page(rows.length, rows.length + PAGE_ROWS - 1);
    failOn(error);
    rows.push(...(data ?? []));
    if ((data ?? []).length < PAGE_ROWS) return rows;
  }
}
