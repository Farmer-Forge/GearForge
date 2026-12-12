// Trip dates and event dates are plain dates ('YYYY-MM-DD'), shown without time zones.
const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

function parts(date: string): { year: number; month: string; day: number } {
  const [y, m, d] = date.split('-').map(Number);
  return { year: y ?? 0, month: MONTHS[(m ?? 1) - 1] ?? '', day: d ?? 0 };
}

// "Jun 12–16, 2026", "Jun 30 – Jul 2, 2026", "Dec 30, 2026 – Jan 2, 2027",
// "Jun 12, 2026" for one date, and "No dates".
export function formatDateRange(start: string | null, end: string | null): string {
  if (!start && !end) return 'No dates';
  if (!start || !end || start === end) {
    const one = parts((start ?? end)!);
    return `${one.month} ${one.day}, ${one.year}`;
  }
  const a = parts(start);
  const b = parts(end);
  if (a.year === b.year && a.month === b.month) return `${a.month} ${a.day}–${b.day}, ${a.year}`;
  if (a.year === b.year) return `${a.month} ${a.day} – ${b.month} ${b.day}, ${a.year}`;
  return `${a.month} ${a.day}, ${a.year} – ${b.month} ${b.day}, ${b.year}`;
}

// A moment (an ISO timestamp) as its day in the viewer's time zone,
// "Nov 21, 2026"; "—" for none. The admin pages use it for joined, last
// sign-in and last change.
export function formatDay(timestamp: string | null): string {
  if (!timestamp) return '—';
  const d = new Date(timestamp);
  if (Number.isNaN(d.getTime())) return '—';
  return `${MONTHS[d.getMonth()]} ${d.getDate()}, ${d.getFullYear()}`;
}

// A plain date ('YYYY-MM-DD', an event's date or a due date) as "Nov 30, 2026".
export function formatDate(date: string): string {
  const one = parts(date);
  return `${one.month} ${one.day}, ${one.year}`;
}

// Today in the viewer's time zone, as 'YYYY-MM-DD' (spec 2026-11-30, section 5).
export function todayLocal(): string {
  const d = new Date();
  const pad = (n: number) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
}
