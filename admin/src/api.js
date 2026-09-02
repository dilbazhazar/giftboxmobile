// Panelin tek API kapısı. Jeton bellekte yaşar, sekme yenilemesine
// dayansın diye sessionStorage'a da yazılır — localStorage değil: sekme
// kapanınca oturum biter, unutulan bir makinede ertesi gün açık kalmaz.

const KEY = 'gb-admin-session';

let session = null;
try {
  session = JSON.parse(sessionStorage.getItem(KEY));
} catch {
  session = null;
}

const listeners = new Set();

export function onSessionChange(fn) {
  listeners.add(fn);
  return () => listeners.delete(fn);
}

function setSession(next) {
  session = next;
  if (next) sessionStorage.setItem(KEY, JSON.stringify(next));
  else sessionStorage.removeItem(KEY);
  listeners.forEach((fn) => fn(session));
}

export function currentSession() {
  return session;
}

export function signOut() {
  setSession(null);
}

export async function signIn(username, password) {
  const res = await fetch('/api/admin/v1/auth/login', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ username, password }),
  });
  if (res.status === 401) throw new Error('Kullanıcı adı veya parola hatalı.');
  if (res.status === 429) throw new Error('Çok fazla deneme. Biraz bekle.');
  if (!res.ok) throw new Error('Giriş yapılamadı. Tekrar dene.');
  const body = await res.json();
  setSession({ token: body.accessToken, username: body.username });
  return session;
}

export async function api(path, options = {}) {
  const res = await fetch('/api/admin/v1' + path, {
    ...options,
    headers: {
      ...(options.body ? { 'Content-Type': 'application/json' } : {}),
      ...(session ? { Authorization: 'Bearer ' + session.token } : {}),
      ...options.headers,
    },
  });
  if (res.status === 401) {
    // Jeton 12 saat yaşar; süresi dolduysa kapı yeniden giriştir.
    setSession(null);
    throw new Error('Oturum süresi doldu.');
  }
  if (!res.ok) {
    let message = 'İşlem başarısız (' + res.status + ').';
    try {
      const body = await res.json();
      if (body?.error?.code) message = body.error.code;
    } catch {
      // gövde yoksa durum kodu yeter
    }
    throw new Error(message);
  }
  if (res.status === 204) return null;
  return res.json();
}
