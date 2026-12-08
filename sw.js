const CACHE='aia-public-v9-2-1';
const SHELL=['./offline.html','./app-icon-192.png','./app-icon-512.png','./app-icon-180.png','./app-icon-maskable.png','./manifest.json'];
self.addEventListener('install',e=>e.waitUntil(caches.open(CACHE).then(c=>c.addAll(SHELL)).then(()=>self.skipWaiting())));
self.addEventListener('activate',e=>e.waitUntil(caches.keys().then(keys=>Promise.all(keys.filter(k=>k.startsWith('aia-public-')&&k!==CACHE).map(k=>caches.delete(k)))).then(()=>self.clients.claim())));
self.addEventListener('fetch',e=>{const r=e.request,u=new URL(r.url);if(r.method!=='GET'||u.origin!==self.location.origin||!u.href.startsWith(self.registration.scope))return;
if(r.mode==='navigate'){e.respondWith(fetch(r).catch(()=>caches.match('./offline.html')));return;}
if(!/\.(?:png|jpg|jpeg|svg|css|js|json)$/i.test(u.pathname))return;
e.respondWith(fetch(r).then(res=>{if(res.ok&&res.type==='basic'){const copy=res.clone();caches.open(CACHE).then(c=>c.put(r,copy)).catch(()=>{});}return res;}).catch(()=>caches.match(r).then(v=>v||Response.error())));});
