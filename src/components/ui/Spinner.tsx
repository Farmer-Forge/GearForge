// The one loading pattern (Design.md: Spinner).
export default function Spinner() {
  return (
    <div className="inline-flex items-center gap-2" role="status">
      <svg className="h-4 w-4 animate-spin text-gray-400" viewBox="0 0 24 24" fill="none" aria-hidden="true">
        <circle cx="12" cy="12" r="10" stroke="currentColor" strokeWidth="4" opacity="0.25" />
        <path d="M22 12a10 10 0 0 0-10-10" stroke="currentColor" strokeWidth="4" />
      </svg>
      <span className="text-sm text-gray-500">Loading…</span>
    </div>
  );
}
