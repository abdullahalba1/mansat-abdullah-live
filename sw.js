// منصة عبدالله — Service Worker v16
// Install-time pre-cache of the app shell → works fully offline on first visit.
const CACHE='mansat-v23';
const SHELL=[
  './',
  './index.html',
  './manifest.json',
  './logo.png',
  './brand-mark.png',
  './bg-logo.png',
  './bg-logo-big.png',
  './check-logo.png',
  './dark-dashboard.png',
  './dark-hadith.png',
  './dark-header.png',
  './fields-watermark.png',
  './fonts/thmanyah-sans-bold.otf'
];

self.addEventListener('install',e=>{
  self.skipWaiting();
  e.waitUntil(caches.open(CACHE).then(c=>c.addAll(SHELL).catch(()=>{})));
});

self.addEventListener('activate',e=>{
  e.waitUntil(Promise.all([
    caches.keys().then(ks=>Promise.all(ks.filter(k=>k!==CACHE).map(k=>caches.delete(k)))),
    clients.claim()
  ]));
});

self.addEventListener('fetch',e=>{
  if(e.request.method!=='GET')return;
  const url=new URL(e.request.url);
  // Network-first for HTML so new versions show immediately; fallback to cache when offline.
  if(e.request.destination==='document'||url.pathname.endsWith('.html')||url.pathname.endsWith('/')){
    e.respondWith(
      fetch(e.request,{cache:'no-store'}).then(r=>{
        const c=r.clone();caches.open(CACHE).then(cache=>cache.put(e.request,c)).catch(()=>{});
        return r;
      }).catch(()=>caches.match(e.request).then(r=>r||caches.match('./index.html')))
    );
    return;
  }
  // Stale-while-revalidate for other assets (images, fonts, CSS, scripts).
  e.respondWith(
    caches.match(e.request).then(cached=>{
      const net=fetch(e.request).then(r=>{
        if(r&&r.ok){const c=r.clone();caches.open(CACHE).then(cache=>cache.put(e.request,c)).catch(()=>{});}
        return r;
      }).catch(()=>cached||new Response('',{status:504,statusText:'offline'}));
      return cached||net;
    })
  );
});
