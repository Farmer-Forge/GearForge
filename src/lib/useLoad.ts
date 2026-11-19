import { useCallback, useEffect, useState } from 'react';
import { errorMessage } from './errors.ts';

export type LoadState<T> = { status: 'loading' } | { status: 'error'; error: string } | { status: 'ready'; data: T };

type Result<T> = { load: () => Promise<T>; state: LoadState<T> };

// Runs load() whenever it changes (memoize it with useCallback) and keeps the
// result. reload() re-runs it and keeps showing the old data meanwhile, so a
// page doesn't flash a spinner after every change.
export function useLoad<T>(load: () => Promise<T>): { state: LoadState<T>; reload: () => Promise<void> } {
  const [result, setResult] = useState<Result<T> | null>(null);

  useEffect(() => {
    let active = true;
    load().then(
      (data) => {
        if (active) setResult({ load, state: { status: 'ready', data } });
      },
      (err: unknown) => {
        if (active) setResult({ load, state: { status: 'error', error: errorMessage(err) } });
      },
    );
    return () => {
      active = false;
    };
  }, [load]);

  const reload = useCallback(async () => {
    try {
      const data = await load();
      setResult({ load, state: { status: 'ready', data } });
    } catch (err) {
      setResult({ load, state: { status: 'error', error: errorMessage(err) } });
    }
  }, [load]);

  const state: LoadState<T> = result && result.load === load ? result.state : { status: 'loading' };
  return { state, reload };
}
