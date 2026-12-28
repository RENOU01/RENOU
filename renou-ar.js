/* RENOU AR — módulo independiente del UBICADOR */
(function(){
'use strict';
const $=id=>document.getElementById(id);
const state={gps:null,watchId:null,heading:null,elevation:null,rawHeading:null,rawElevation:null,source:'Sin sensor',orientation:null,calibrated:false,stream:null,timer:null,yawOffset:0,pitchOffset:0,lastSat:[],lastSatAt:0,lastPlanets:[],lastPlanetsAt:0,aircraftCache:new Map(),visible:new Map(),screenPositions:new Map(),orientationAt:0,sensorAt:0,compassAlpha:null,compassAt:0,headingSamples:[],elevationSamples:[]};
const NAMES={Sun:'Sol',Moon:'Luna',Mercury:'Mercurio',Venus:'Venus',Mars:'Marte',Jupiter:'Júpiter',Saturn:'Saturno'};
const norm=v=>((v%360)+360)%360;
const delta=(a,b)=>((a-b+540)%360)-180;
function status(msg,kind=''){const e=$('renou-ar-cal-status');if(e){e.textContent=msg;e.className='renou-ar-status '+kind;}}
function updateReadouts(){
 $('renou-ar-gps-value').textContent=state.gps?state.gps.lat.toFixed(5)+', '+state.gps.lon.toFixed(5)+' (±'+Math.round(state.gps.accuracy)+' m)':'Pendiente';
 $('renou-ar-heading-value').textContent=Number.isFinite(state.heading)?Math.round(state.heading)+'°':'Pendiente';
 $('renou-ar-elevation-value').textContent=Number.isFinite(state.elevation)?state.elevation.toFixed(1)+'°':'Pendiente';
 $('renou-ar-source-value').textContent=state.source;
 $('renou-ar-hud-az').textContent=Number.isFinite(state.heading)?'AZ '+Math.round(norm(state.heading+state.yawOffset))+'°':'AZ --';
 $('renou-ar-hud-el').textContent=Number.isFinite(state.elevation)?'EL '+(state.elevation+state.pitchOffset).toFixed(1)+'°':'EL --';
 $('renou-ar-confirm-calibration').disabled=!(state.gps&&Number.isFinite(state.heading)&&Number.isFinite(state.elevation)&&Date.now()-state.sensorAt<2000);
}
function onGps(p){const c=p.coords;state.gps={lat:c.latitude,lon:c.longitude,accuracy:c.accuracy,altitude:c.altitude,timestamp:p.timestamp};updateReadouts();}
function gpsError(e){const m={1:'Permiso GPS denegado.',2:'No se pudo determinar la ubicación.',3:'La solicitud GPS agotó el tiempo.'};status((m[e.code]||'Error GPS')+' Revisá los permisos.','error');}
function smoothAngle(previous,next,weight){if(!Number.isFinite(previous))return next;const r=delta(next,previous)*Math.PI/180;return norm(previous+Math.atan2(Math.sin(r)*weight,1-weight+Math.cos(r)*weight)*180/Math.PI);}
function median(values){
 const sorted=values.slice().sort((a,b)=>a-b);
 return sorted[Math.floor(sorted.length/2)];
}
function circularMean(values){
 const sin=values.reduce((n,v)=>n+Math.sin(v*Math.PI/180),0);
 const cos=values.reduce((n,v)=>n+Math.cos(v*Math.PI/180),0);
 return norm(Math.atan2(sin,cos)*180/Math.PI);
}
function onOrientation(e,absoluteEvent=false){
 const now=Date.now();
 state.orientation={alpha:e.alpha,beta:e.beta,gamma:e.gamma,absolute:!!e.absolute};
 const hasTilt=Number.isFinite(e.beta)&&Number.isFinite(e.gamma);
 let alpha=null,directCompass=false;
 if(Number.isFinite(e.webkitCompassHeading)){
  alpha=norm(360-e.webkitCompassHeading);directCompass=true;
  state.source='Brújula magnética estabilizada + vector de cámara';
 }else if((e.absolute===true||absoluteEvent)&&Number.isFinite(e.alpha)){
  alpha=norm(e.alpha);directCompass=true;
  state.source='Orientación absoluta estabilizada + vector de cámara';
 }else if(Number.isFinite(state.compassAlpha)&&now-state.compassAt<1500){
  // Conserva el último rumbo absoluto válido: los eventos relativos
  // de inclinación no deben borrar la brújula.
  alpha=state.compassAlpha;
 }else{
  state.source='Inclinación disponible; esperando rumbo absoluto';
 }
 if(directCompass){state.compassAlpha=alpha;state.compassAt=now;}
 if(hasTilt){
  // Proyección del eje óptico trasero del teléfono sobre el marco terrestre.
  const b=e.beta*Math.PI/180,g=e.gamma*Math.PI/180;
  const cb=Math.cos(b),sb=Math.sin(b),cg=Math.cos(g),sg=Math.sin(g);
  const up=Math.max(-1,Math.min(1,-cb*cg));
  const el=Math.asin(up)*180/Math.PI;
  state.rawElevation=el;
  state.elevationSamples.push(el);
  if(state.elevationSamples.length>7)state.elevationSamples.shift();
  const stableEl=median(state.elevationSamples);
  state.elevation=Number.isFinite(state.elevation)?state.elevation*.92+stableEl*.08:stableEl;
  if(Number.isFinite(alpha)){
   const ca=Math.cos(alpha*Math.PI/180),sa=Math.sin(alpha*Math.PI/180);
   const r13=ca*sg+sa*sb*cg;
   const r23=sa*sg-ca*sb*cg;
   const east=-r13,north=-r23;
   const az=norm(Math.atan2(east,north)*180/Math.PI);
   state.rawHeading=az;
   state.headingSamples.push(az);
   if(state.headingSamples.length>9)state.headingSamples.shift();
   const stableAz=circularMean(state.headingSamples);
   state.heading=smoothAngle(state.heading,stableAz,.08);
  }
  // Solo una lectura completa y válida renueva la vigencia de calibración.
  // Los eventos parciales no borran valores buenos ni hacen parpadear el botón.
  if(Number.isFinite(state.heading)&&Number.isFinite(state.elevation))state.sensorAt=now;
 }else if(!Number.isFinite(state.heading)||!Number.isFinite(state.elevation)){
  state.source='Lectura incompleta de los sensores';
 }
 if(now-state.orientationAt>200){state.orientationAt=now;updateReadouts();}
}
function absoluteHandler(e){onOrientation(e,true);}
async function beginCalibration(){
 state.gps=null;state.heading=null;state.elevation=null;state.sensorAt=0;state.source='Esperando sensor';updateReadouts();
 status('Solicitando permisos de GPS y orientación…');
 if(!navigator.geolocation){status('Este navegador no ofrece geolocalización.','error');return;}
 if(state.watchId!==null)navigator.geolocation.clearWatch(state.watchId);
 state.watchId=navigator.geolocation.watchPosition(onGps,gpsError,{enableHighAccuracy:true,maximumAge:1000,timeout:20000});
 try{
  if(typeof DeviceOrientationEvent==='undefined')throw new Error('Este navegador no ofrece sensores de orientación.');
  if(typeof DeviceOrientationEvent.requestPermission==='function'){
   const p=await DeviceOrientationEvent.requestPermission();
   if(p!=='granted')throw new Error('No se concedió permiso de orientación.');
  }
  window.removeEventListener('deviceorientation',onOrientation,true);
  window.removeEventListener('deviceorientationabsolute',absoluteHandler,true);
  window.addEventListener('deviceorientation',onOrientation,true);
  window.addEventListener('deviceorientationabsolute',absoluteHandler,true);
  status('Esperando GPS, rumbo e inclinación. Sostené el teléfono en posición vertical y apuntá la cámara hacia el horizonte.','warn');
 }catch(e){status(e.message,'error');}
}
function confirmCalibration(){
 if(!state.gps||!Number.isFinite(state.heading)||!Number.isFinite(state.elevation)||Date.now()-state.sensorAt>=2000){status('Falta GPS, rumbo o inclinación del dispositivo. Mové suavemente el teléfono hasta obtener las tres lecturas.','error');return;}
 state.calibrated=true;
 $('renou-ar-calibration').hidden=true;
 $('renou-ar-view').hidden=false;
 $('renou-ar-status').textContent='Calibración inicial registrada. La orientación puede requerir ajuste fino.';
}
function bearingDistance(lat1,lon1,lat2,lon2){
 const p1=lat1*Math.PI/180,p2=lat2*Math.PI/180,dl=(lon2-lon1)*Math.PI/180;
 const y=Math.sin(dl)*Math.cos(p2),x=Math.cos(p1)*Math.sin(p2)-Math.sin(p1)*Math.cos(p2)*Math.cos(dl);
 const h=Math.sin((p2-p1)/2)**2+Math.cos(p1)*Math.cos(p2)*Math.sin(dl/2)**2;
 return {bearing:norm(Math.atan2(y,x)*180/Math.PI),distance:6371000*2*Math.atan2(Math.sqrt(h),Math.sqrt(1-h))};
}
function getAircraft(){
 if(typeof window.renouARGetAircraft!=='function')return [];
 const now=Date.now();
 const items=window.renouARGetAircraft().map(a=>{
  if(!Number.isFinite(a.lat)||!Number.isFinite(a.lon))return null;
  const g=bearingDistance(state.gps.lat,state.gps.lon,a.lat,a.lon);
  if(g.distance<1)return null;
  const known=Number.isFinite(a.altitude_m),obs=Number.isFinite(state.gps.altitude)?state.gps.altitude:0;
  const el=known?Math.atan2(a.altitude_m-obs-g.distance*g.distance/(2*6371000),g.distance)*180/Math.PI:0;
  return {id:a.icao||a.callsign||String(a.lat),name:a.callsign||a.registration||a.icao||'Aeronave',sub:(a.aircraft_type||'ADS-B')+' · '+Math.round(g.distance/1000)+' km'+(known?'':' · altitud desconocida'),az:g.bearing,el,kind:'aircraft',unknown:!known,fresh:!Number.isFinite(a.seen_seconds)||a.seen_seconds<=180};
 }).filter(x=>x&&x.fresh);
 items.forEach(x=>state.aircraftCache.set(String(x.id),{item:x,at:now}));
 for(const [k,v] of state.aircraftCache)if(now-v.at>15000)state.aircraftCache.delete(k);
 return Array.from(state.aircraftCache.values()).map(x=>x.item);
}
function getPlanets(){
 if(!window.Astronomy||!window.Astronomy.Observer)return [];
 const A=window.Astronomy;
 const obs=new A.Observer(state.gps.lat,state.gps.lon,Number.isFinite(state.gps.altitude)?state.gps.altitude/1000:0);
 const now=new Date();
 return Object.keys(NAMES).map(body=>{
  try{const eq=A.Equator(body,now,obs,true,true),hor=A.Horizon(now,obs,eq.ra,eq.dec,'normal');
   return {id:body,name:NAMES[body],sub:'Az '+Math.round(hor.azimuth)+'° · El '+hor.altitude.toFixed(1)+'°',az:norm(hor.azimuth),el:hor.altitude,kind:'planet'};
  }catch(_){return null;}
 }).filter(x=>x&&x.el>-5);
}
function getSatellites(){
 if(typeof window.renouARGetSatellites!=='function')return [];
 try{return window.renouARGetSatellites().map(x=>({id:x.id,name:String(x.id)==='25544'?'ISS':(x.name||'Satélite'),sub:'NORAD '+x.id+' · '+Math.round(x.height)+' km',az:norm(x.az),el:x.el,kind:'satellite'})).filter(x=>Number.isFinite(x.az)&&Number.isFinite(x.el));}
 catch(_){return [];}
}
function project(items,layer){
 const w=layer.clientWidth,h=layer.clientHeight;if(!w||!h)return [];
 const heading=norm(state.heading+state.yawOffset),elevation=Math.max(-90,Math.min(90,state.elevation+state.pitchOffset));
 const hfov=62,vfov=46,now=Date.now(),found=[],seen=new Set();
 for(const item of items){
  const key=item.kind+':'+item.id,dx=delta(item.az,heading),dy=item.unknown?0:item.el-elevation,old=state.visible.get(key);
  const limitX=hfov*(old&&old.inside?.62:.48),limitY=vfov*(old&&old.inside?.62:.48);
  if(Math.abs(dx)>limitX||Math.abs(dy)>limitY){
   if(old&&now-old.at<(item.kind==='planet'?30000:15000)){const tx=Math.max(3,Math.min(97,50+dx/hfov*100)),ty=item.unknown?50:Math.max(4,Math.min(96,50-dy/vfov*100)),p=state.screenPositions.get(key)||{x:tx,y:ty};p.x+=(tx-p.x)*.18;p.y+=(ty-p.y)*.18;state.screenPositions.set(key,p);found.push({...item,x:p.x,y:p.y,edge:true});seen.add(key);state.visible.set(key,{inside:false,at:old.at});}
   else state.visible.delete(key);
   continue;
  }
  const tx=Math.max(3,Math.min(97,50+dx/hfov*100)),ty=item.unknown?50:Math.max(4,Math.min(96,50-dy/vfov*100)),p=state.screenPositions.get(key)||{x:tx,y:ty};p.x+=(tx-p.x)*.18;p.y+=(ty-p.y)*.18;state.screenPositions.set(key,p);found.push({...item,x:p.x,y:p.y});
  seen.add(key);state.visible.set(key,{inside:true,at:now});
 }
 for(const [k,v] of state.visible)if(!seen.has(k)&&now-v.at>(k.startsWith('planet:')?30000:15000)){state.visible.delete(k);state.screenPositions.delete(k);}
 // Prioridad visual: nunca sacrificar Sol, Luna o planetas por una lista
 // extensa de satélites. Entre satélites se muestran primero los más cercanos
 // al centro del campo visual.
 const priority={planet:0,aircraft:1,satellite:2};
 found.sort((a,b)=>{
  const rank=(priority[a.kind]??3)-(priority[b.kind]??3);
  if(rank)return rank;
  const da=Math.hypot(delta(a.az,heading),a.unknown?0:a.el-elevation);
  const db=Math.hypot(delta(b.az,heading),b.unknown?0:b.el-elevation);
  return da-db;
 });
 return found.slice(0,60);
}
function esc(v){return String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));}
function render(){
 if(!$('sec-renou-ar').classList.contains('active')||!state.calibrated||!state.stream)return;
 const layer=$('renou-ar-layer'),video=$('renou-ar-video');
 if(!layer||!video||video.readyState<2)return;
 const items=[];
 if($('renou-ar-aircraft').checked)items.push(...getAircraft());
 if($('renou-ar-satellites').checked){if(Date.now()-state.lastSatAt>2500){const next=getSatellites();if(next.length){state.lastSat=next;state.lastSatAt=Date.now();}else if(Date.now()-state.lastSatAt>15000)state.lastSat=[];}items.push(...state.lastSat);}
 if($('renou-ar-planets').checked){if(Date.now()-state.lastPlanetsAt>10000){const next=getPlanets();if(next.length){state.lastPlanets=next;state.lastPlanetsAt=Date.now();}else if(Date.now()-state.lastPlanetsAt>30000)state.lastPlanets=[];}items.push(...state.lastPlanets);}
 const visible=project(items,layer);
 layer.innerHTML=visible.map(x=>'<div class="renou-ar-point '+x.kind+(x.edge?' edge':'')+'" style="left:'+x.x.toFixed(1)+'%;top:'+x.y.toFixed(1)+'%" title="'+esc(x.name+' — '+x.sub)+'"><span class="renou-ar-dot"></span><span class="renou-ar-point-label">'+esc(x.name)+'</span></div>').join('');
 $('renou-ar-status').textContent=visible.length?visible.length+' objeto(s) calculado(s) · orientación aproximada.':'Sin coincidencias calculadas en el campo visual. No significa que el cielo esté vacío.';
}
async function startCamera(){
 const video=$('renou-ar-video'),placeholder=$('renou-ar-placeholder');
 if(!navigator.mediaDevices||!navigator.mediaDevices.getUserMedia){$('renou-ar-status').textContent='Cámara no disponible. Abrí RENOU desde HTTPS.';return;}
 try{
  const c={audio:false,video:{facingMode:{ideal:'environment'},width:{ideal:1920,max:1920},height:{ideal:1080,max:1920},frameRate:{ideal:30,max:30}}};
  let stream;try{stream=await navigator.mediaDevices.getUserMedia(c);}catch(_){stream=await navigator.mediaDevices.getUserMedia({audio:false,video:{facingMode:{ideal:'environment'}}});}
  state.stream=stream;video.srcObject=stream;video.muted=true;video.playsInline=true;await video.play();
  placeholder.hidden=true;placeholder.classList.add('is-hidden');
  stream.getVideoTracks().forEach(track=>track.addEventListener('ended',()=>{placeholder.hidden=false;placeholder.classList.remove('is-hidden');}));$('renou-ar-camera-toggle').textContent='APAGAR VISOR';$('renou-ar-camera-toggle').classList.add('camera-on');
  if(!state.timer)state.timer=window.setInterval(()=>{if(document.visibilityState==='visible')render();},300);
  render();
 }catch(e){$('renou-ar-status').textContent='No se pudo iniciar la cámara: '+e.message;}
}
function stopCamera(){
 if(state.stream){state.stream.getTracks().forEach(t=>t.stop());state.stream=null;}
 const video=$('renou-ar-video');if(video){video.pause();video.srcObject=null;}
 $('renou-ar-placeholder').hidden=false;$('renou-ar-placeholder').classList.remove('is-hidden');
 const b=$('renou-ar-camera-toggle');if(b){b.textContent='ENCENDER VISOR';b.classList.remove('camera-on');}
 const layer=$('renou-ar-layer');if(layer)layer.replaceChildren();
}
function stop(){stopCamera();if(state.timer){clearInterval(state.timer);state.timer=null;}if(state.watchId!==null){navigator.geolocation.clearWatch(state.watchId);state.watchId=null;}window.removeEventListener('deviceorientation',onOrientation,true);window.removeEventListener('deviceorientationabsolute',absoluteHandler,true);state.calibrated=false;state.gps=null;state.heading=null;state.elevation=null;state.rawHeading=null;state.rawElevation=null;state.source='Sin sensor';updateReadouts();if($('renou-ar-view'))$('renou-ar-view').hidden=true;if($('renou-ar-calibration'))$('renou-ar-calibration').hidden=false;}
function recalibrate(){stop();state.calibrated=false;$('renou-ar-view').hidden=true;$('renou-ar-calibration').hidden=false;status('Recalibración solicitada. Confirmá nuevamente GPS y orientación.','warn');}
function init(){
 if(!$('sec-renou-ar'))return;
 try{const saved=JSON.parse(localStorage.getItem('renou_ar_alignment_v1')||'{}');state.yawOffset=Number(saved.yaw)||0;state.pitchOffset=Number(saved.pitch)||0;}catch(_){}
 $('renou-ar-yaw-offset').value=state.yawOffset;$('renou-ar-pitch-offset').value=state.pitchOffset;
 $('renou-ar-yaw-label').textContent=state.yawOffset+'°';$('renou-ar-pitch-label').textContent=state.pitchOffset+'°';
 $('renou-ar-yaw-offset').addEventListener('input',e=>{state.yawOffset=Number(e.target.value);$('renou-ar-yaw-label').textContent=state.yawOffset+'°';localStorage.setItem('renou_ar_alignment_v1',JSON.stringify({yaw:state.yawOffset,pitch:state.pitchOffset}));updateReadouts();});
 $('renou-ar-pitch-offset').addEventListener('input',e=>{state.pitchOffset=Number(e.target.value);$('renou-ar-pitch-label').textContent=state.pitchOffset+'°';localStorage.setItem('renou_ar_alignment_v1',JSON.stringify({yaw:state.yawOffset,pitch:state.pitchOffset}));updateReadouts();});
 $('renou-ar-start-calibration').addEventListener('click',beginCalibration);
 $('renou-ar-confirm-calibration').addEventListener('click',confirmCalibration);
 $('renou-ar-camera-toggle').addEventListener('click',()=>state.stream?stopCamera():startCamera());
 $('renou-ar-recalibrate').addEventListener('click',recalibrate);
 ['renou-ar-aircraft','renou-ar-satellites','renou-ar-planets'].forEach(id=>$(id).addEventListener('change',render));
}
window.renouARState=state;window.renouARStop=stop;
window.addEventListener('pagehide',()=>{stop();if(state.watchId!==null)navigator.geolocation.clearWatch(state.watchId);window.removeEventListener('deviceorientation',onOrientation,true);window.removeEventListener('deviceorientationabsolute',absoluteHandler,true);});
if(document.readyState==='loading')document.addEventListener('DOMContentLoaded',init);else init();
})();