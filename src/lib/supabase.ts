import { createClient } from '@supabase/supabase-js';
import type { Database } from './database.types.ts';

// The one Supabase client. Vite reads both values from .env.local, which the
// loop writes (app-check.sh, review.sh) and git ignores. Never put a URL or a
// key in the source.
const url = import.meta.env.VITE_SUPABASE_URL;
const anonKey = import.meta.env.VITE_SUPABASE_ANON_KEY;
if (!url || !anonKey) {
  throw new Error('VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY must be set in .env.local');
}

// Default session storage (localStorage), which the loop's console check relies on.
export const supabase = createClient<Database>(url, anonKey);
