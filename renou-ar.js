/* RENOU AR · visor direccional del cielo. Overlay independiente de la grabación. */
(function(){
'use strict';
const $=id=>document.getElementById(id);
const state={timer:null,lastSat:[],lastSatAt:0,lastPlanet:[],lastPlanetAt:0,active:false,visibleKeys:new Map(),aircraftCache:new Map()};
const NAMES={Sun:'Sol',Moon:'Luna',Mercury:'Mercurio',Venus:'Venus',Mars:'Marte',Jupiter:'Júpiter',Saturn:'Saturno'};
const norm=v=>((v%360)+360)%360;
function angleDelta(a,b){return ((a-b+540)%360)-180;}
function bearingDistance(lat1,lon1,lat2,lon2){
 const p1=lat1*Math.PI/180,p2=lat2*Math.PI/180,dl=(lon2-lon1)*Math.PI/180;
 const y=Math.sin(dl)*Math.cos(p2),x=Math.cos(p1)*Math.sin(p2)-Math.sin(p1)*Math.cos(p2)*Math.cos(dl);
 const bearing=norm(Math.atan2(y,x)*180/Math.PI);
 const h=Math.sin((p2-p1)/2)**2+Math.cos(p1)*Math.cos(p2)*Math.sin(dl/2)**2;
 return {bearing,distance:6371000*2*Math.atan2(Math.sqrt(h),Math.sqrt(1-h))};
}
function aircraftPosition(a,gps){
 if(!Number.isFinite(a.lat)||!Number.isFinite(a.lon))return null;
 const g=bearingDistance(gps.lat,gps.lon,a.lat,a.lon);
 if(g.distance<1)return null;
 const altitudeKnown=Number.isFinite(a.altitude_m);
 const observerAlt=Number.isFinite(gps.altitude)?gps.altitude:0;
 const curvature=g.distance*g.distance/(2*6371000);
 // Si ADS-B no entrega altitud, no descartamos la aeronave: su altura en pantalla queda marcada como desconocida.
 const elevation=altitudeKnown?Math.atan2(a.altitude_m-observerAlt-curvature,g.distance)*180/Math.PI:0;
 return {id:a.icao||a.callsign||a.registration||String(a.lat)+','+String(a.lon),name:a.callsign||a.registration||a.icao||'Aeronave',sub:(a.aircraft_type||'ADS-B')+' · '+Math.round(g.distance/1000)+' km'+(altitudeKnown?'':' · altitud no informada'),az:g.bearing,el:elevation,verticalUnknown:!altitudeKnown,kind:'aircraft',fresh:!Number.isFinite(a.seen_seconds)||a.seen_seconds<=180};
}
function planetPositions(gps){
 if(!window.Astronomy||!window.Astronomy.Observer)return [];
 const A=window.Astronomy,now=new Date(),obs=new A.Observer(gps.lat,gps.lon,Number.isFinite(gps.altitude)?gps.altitude/1000:0);
 return Object.keys(NAMES).map(body=>{
  try{const eq=A.Equator(body,now,obs,true,true),hor=A.Horizon(now,obs,eq.ra,eq.dec,'normal');
   return {id:body,name:NAMES[body],sub:'Az '+Math.round(hor.azimuth)+'° · El '+hor.altitude.toFixed(1)+'°',az:norm(hor.azimuth),el:hor.altitude,kind:'planet'};
  }catch(_){return null;}
 }).filter(x=>x&&x.el>0);
}
function updateSatellites(){
 if(typeof window.renouARGetSatellites!=='function')return;
 try{
  const s=window.renouLocatorState,h=s&&s.heading,e=s&&s.elevation;
  state.lastSat=window.renouARGetSatellites().filter(x=>Number.isFinite(x.az)&&Number.isFinite(x.el)&&(!Number.isFinite(h)||Math.abs(angleDelta(x.az,h))<48)&&(!Number.isFinite(e)||Math.abs(x.el-e)<38)).map(x=>({id:x.id,name:x.id==='25544'?'ISS':x.name,sub:'NORAD '+x.id+' · '+Math.round(x.height)+' km',az:norm(x.az),el:x.el,kind:'satellite'}));
  state.lastSatAt=Date.now();
 }catch(e){console.warn('RENOU AR satélites:',e);}
}
function getAircraft(gps){
 if(typeof window.renouARGetAircraft!=='function')return [];
 const now=Date.now(),current=window.renouARGetAircraft().map(a=>aircraftPosition(a,gps)).filter(x=>x&&x.fresh);
 current.forEach(x=>state.aircraftCache.set(String(x.id),{item:x,at:now}));
 // Conserva brevemente la última posición ante respuestas ADS-B vacías o intermitentes.
 for(const [key,value] of state.aircraftCache){if(now-value.at>8000)state.aircraftCache.delete(key);}
 return Array.from(state.aircraftCache.values()).map(x=>x.item);
}
function project(items,heading,elevation,layer){
 const width=layer.clientWidth,height=layer.clientHeight;
 if(!width||!height)return [];
 const hfov=62,vfov=46,now=Date.now(),found=[],seen=new Set();
 for(const item of items){
  const key=String(item.kind)+':'+String(item.id||item.name);
  const dx=angleDelta(item.az,heading);
  const dy=item.verticalUnknown?0:item.el-elevation;
  const old=state.visibleKeys.get(key),limitX=hfov*(old?.inside?0.62:0.48),limitY=vfov*(old?.inside?0.62:0.48);
  if(Math.abs(dx)>limitX||Math.abs(dy)>limitY){
   if(old&&now-old.at<2200){
    const x=Math.max(2,Math.min(98,50+dx/hfov*100));
    const y=item.verticalUnknown?50:Math.max(3,Math.min(97,50-dy/vfov*100));
    found.push({...item,x,y,edge:true});seen.add(key);state.visibleKeys.set(key,{inside:false,at:old.at});
   }else state.visibleKeys.delete(key);
   continue;
  }
  const x=Math.max(2,Math.min(98,50+dx/hfov*100));
  const y=item.verticalUnknown?50:Math.max(3,Math.min(97,50-dy/vfov*100));
  found.push({...item,x,y});seen.add(key);state.visibleKeys.set(key,{inside:true,at:now});
 }
 for(const [key,value] of state.visibleKeys){if(!seen.has(key)&&now-value.at>2200)state.visibleKeys.delete(key);}
 return found.sort((a,b)=>Math.abs(a.x-50)+Math.abs(a.y-50)-(Math.abs(b.x-50)+Math.abs(b.y-50))).slice(0,18);
}
function render(){
 const root=$('renou-ar-layer'),status=$('renou-ar-status'),badge=$('renou-ar-state'),cam=$('loc-video');
 if(!root||!status||!badge)return;
 const s=window.renouLocatorState,gps=s&&s.gps,heading=s&&s.heading,elevation=s&&s.elevation;
 if(!s||!s.stream||!cam||cam.readyState<2){root.replaceChildren();badge.textContent='INACTIVO';status.textContent='Encendé la cámara para iniciar el visor.';return;}
 if(!gps||!Number.isFinite(gps.lat)||!Number.isFinite(gps.lon)){root.replaceChildren();badge.textContent='ESPERANDO GPS';status.textContent='Esperando ubicación GPS precisa…';return;}
 if(!Number.isFinite(heading)||!Number.isFinite(elevation)){root.replaceChildren();badge.textContent='ESPERANDO BRÚJULA';status.textContent='No hay orientación absoluta disponible. Activá los sensores y concedé el permiso.';return;}
 const showAircraft=$('renou-ar-aircraft')?.checked!==false,showSat=$('renou-ar-satellites')?.checked!==false,showPlanets=$('renou-ar-planets')?.checked!==false,items=[];
 if(showAircraft)items.push(...getAircraft(gps));
 if(showSat){if(Date.now()-state.lastSatAt>5000)updateSatellites();items.push(...state.lastSat);}
 if(showPlanets){if(Date.now()-state.lastPlanetAt>2500){state.lastPlanet=planetPositions(gps);state.lastPlanetAt=Date.now();}items.push(...state.lastPlanet);}
 const visible=project(items,heading,elevation,root);
 root.innerHTML=visible.map(x=>'<div class="renou-ar-tag '+x.kind+(x.edge?' edge':'')+'" style="left:'+x.x.toFixed(1)+'%;top:'+x.y.toFixed(1)+'%"><strong>'+escapeHtml(x.name)+'</strong><small>'+escapeHtml(x.sub)+'</small></div>').join('');
 badge.textContent='ACTIVO';
 status.textContent=visible.length?visible.length+' objeto(s) calculado(s) · posiciones aproximadas según sensores.':'Sin coincidencias calculadas en el campo visual. Esto no significa que el cielo esté vacío.';
}
function escapeHtml(v){return String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));}
function start(){if(state.timer)return;state.active=true;state.timer=window.setInterval(()=>{if(document.visibilityState==='visible')render();},800);render();}
function init(){
 if(!$('sec-ubicador'))return;
 ['renou-ar-aircraft','renou-ar-satellites','renou-ar-planets'].forEach(id=>$(id)?.addEventListener('change',render));
 $('loc-start-camera')?.addEventListener('click',()=>{window.setTimeout(start,1200);});
 $('loc-mode-camera')?.addEventListener('click',()=>{window.setTimeout(start,300);});
 $('loc-mode-instrument')?.addEventListener('click',()=>{if(state.timer){clearInterval(state.timer);state.timer=null;}const layer=$('renou-ar-layer');if(layer)layer.replaceChildren();});
 window.addEventListener('pagehide',()=>{if(state.timer)clearInterval(state.timer);});
 start();
}
if(document.readyState==='loading')document.addEventListener('DOMContentLoaded',init);else init();
})();
