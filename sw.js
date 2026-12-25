const CACHE='mansat-v2';
self.addEventListener('install',e=>{self.skipWaiting();});
self.addEventListener('activate',e=>{
  e.waitUntil(Promise.all([
    caches.keys().then(ks=>Promise.all(ks.filter(k=>k!==CACHE).map(k=>caches.delete(k)))),
    clients.claim()
  ]));
});
self.addEventListener('fetch',e=>{
  if(e.request.method!=='GET')return;
  const url=new URL(e.request.url);
  // Network-first for HTML so new versions show immediately
  if(e.request.destination==='document'||url.pathname.endsWith('.html')||url.pathname.endsWith('/')){
    e.respondWith(
      fetch(e.request,{cache:'no-store'}).then(r=>{
        const c=r.clone();caches.open(CACHE).then(cache=>cache.put(e.request,c)).catch(()=>{});
        return r;
      }).catch(()=>caches.match(e.request))
    );
    return;
  }
  // Stale-while-revalidate for other assets
  e.respondWith(
    caches.match(e.request).then(cached=>{
      const net=fetch(e.request).then(r=>{
        const c=r.clone();caches.open(CACHE).then(cache=>cache.put(e.request,c)).catch(()=>{});
        return r;
      }).catch(()=>cached);
      return cached||net;
    })
  );
});
