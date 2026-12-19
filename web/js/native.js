// Bridge to the Android shell (WebViewCompat.addWebMessageListener → window.NativeBridge).
// Falls back gracefully in a normal browser.
import { save } from './storage.js';

export function hasNative() {
  return typeof window.NativeBridge === 'object' && window.NativeBridge !== null && typeof window.NativeBridge.postMessage === 'function';
}

export function postNative(msg) {
  if (!hasNative()) return false;
  try { window.NativeBridge.postMessage(JSON.stringify(msg)); return true; } catch { return false; }
}

const WEB_VIBE = { tick: 6, light: 10, medium: 18, heavy: 28, success: [18, 60, 28], error: [35, 45, 35] };
let lastHaptic = 0;

export function haptic(style = 'light') {
  if (!save.settings.haptics) return;
  const now = performance.now();
  if (style === 'tick' && now - lastHaptic < 40) return; // don't buzz continuously
  lastHaptic = now;
  if (postNative({ type: 'haptic', style })) return;
  if (navigator.vibrate) { try { navigator.vibrate(WEB_VIBE[style] ?? 10); } catch { /* ignore */ } }
}

export function openExternal(url) {
  if (!/^https:\/\//i.test(url)) return;
  if (postNative({ type: 'openUrl', url })) return;
  window.open(url, '_blank', 'noopener,noreferrer');
}

export function notifyReady() { postNative({ type: 'ready' }); }
export function exitApp() { postNative({ type: 'exit' }); }
