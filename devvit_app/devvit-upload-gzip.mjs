import { gzipSync } from 'node:zlib';

// Compress large version-upload requests without changing their JSON or auth.
const originalFetch = globalThis.fetch;
const uploadPath = '/api/appVersion/devvit.dev_portal.AppVersion/Create';

globalThis.fetch = (input, init) => {
  const url = new URL(input instanceof Request ? input.url : String(input));
  if (
    url.hostname === 'developers.reddit.com' &&
    url.pathname === uploadPath &&
    init?.method?.toUpperCase() === 'POST' &&
    typeof init.body === 'string'
  ) {
    const headers = new Headers(init.headers);
    if (!headers.has('content-encoding')) {
      headers.set('content-encoding', 'gzip');
      headers.delete('content-length');
      init = { ...init, headers, body: gzipSync(init.body) };
    }
  }
  return originalFetch(input, init);
};
