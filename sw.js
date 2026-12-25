/* Familia Cerca · avisos en segundo plano © 2026 Familia Cerca */
self.addEventListener('install',e=>{self.skipWaiting();});
self.addEventListener('activate',e=>{e.waitUntil(self.clients.claim());});
self.addEventListener('push',e=>{
  let d={title:'💙 Familia Cerca',body:'Aviso de tu familia'};
  try{d=Object.assign(d,e.data.json());}catch(err){if(e.data)d.body=e.data.text();}
  e.waitUntil(self.registration.showNotification(d.title,{body:d.body,icon:'icon.svg',badge:'icon.svg',tag:'familia-cerca',renotify:true}));
});
self.addEventListener('notificationclick',e=>{
  e.notification.close();
  e.waitUntil(clients.matchAll({type:'window',includeUncontrolled:true}).then(cs=>{
    for(const c of cs){if('focus' in c)return c.focus();}
    return clients.openWindow('./');
  }));
});
