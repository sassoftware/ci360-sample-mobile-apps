export type DebugLevel = 'info' | 'debug' | 'success' | 'warning' | 'error';
export const DEBUG_LEVELS: DebugLevel[] = ['info', 'debug', 'success', 'warning', 'error'];

export type LogEntry = {id: number; at: number; time: string; source: string; level: DebugLevel; message: string};

const entries: LogEntry[] = [];
const listeners = new Set<() => void>();
let nextId = 1;

function formatTime(at: number): string {
  const d = new Date(at);
  const two = (v: number) => String(v).padStart(2, '0');
  return `${two(d.getHours())}:${two(d.getMinutes())}:${two(d.getSeconds())}`;
}

export function logEvent(level: DebugLevel, source: string, message: string): void {
  const at = Date.now();
  entries.unshift({id: nextId++, at, time: formatTime(at), source, level, message});
  if (entries.length > 200) entries.length = 200;
  listeners.forEach((l) => l());
}

export function clearLog(): void {
  entries.length = 0;
  listeners.forEach((l) => l());
}

export function getLog(): LogEntry[] {
  return entries;
}

export function subscribe(listener: () => void): () => void {
  listeners.add(listener);
  return () => listeners.delete(listener);
}
