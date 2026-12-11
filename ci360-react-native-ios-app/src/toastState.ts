const listeners = new Set<(message: string | null) => void>();
let current: string | null = null;
let hideTimer: ReturnType<typeof setTimeout> | null = null;

export function showOverlayToast(message: string): void {
  current = message;
  listeners.forEach((l) => l(current));
  if (hideTimer) clearTimeout(hideTimer);
  hideTimer = setTimeout(() => {
    current = null;
    listeners.forEach((l) => l(current));
  }, 2000);
}

export function subscribeToast(listener: (message: string | null) => void): () => void {
  listeners.add(listener);
  return () => listeners.delete(listener);
}
