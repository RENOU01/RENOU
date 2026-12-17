/* RENOU UBICADOR — sensores locales, sin transmisión automática */
(function(){
'use strict';
const $=id=>document.getElementById(id);
const state={watchId:null,stream:null,orientation:null,gps:null,measurements:[],mode:'instrument',permission:false,orientationSource:'No disponible',heading:null,rawHeading:null,calibrationOffset:0,calibrated:false,elevation:null,screenAngle:0};
const STORE='renou_locator_measurements_v1';
function setStatus(id,msg,kind=''){const el=$(id);if(el){el.textContent=msg;el.className='locator-status'+(kind?' '+kind:'');}}
function fmt(v,d=6){return Number.isFinite(v)?Number(v).toFixed(d):'—';}
function norm(v){return ((v%360)+360)%360;}
function compassName(v){if(!Number.isFinite(v))return '—';return ['N','NE','E','SE','S','SO','O','NO'][Math.round(norm(v)/45)%8];}
function screenAngle(){return (screen.orientation&&Number.isFinite(screen.orientation.angle))?screen.orientation.angle:(Number.isFinite(window.orientation)?window.orientation:0);}
function updateScreen(){state.screenAngle=screenAngle();}
function updateGps(p){
 const c=p.coords;state.gps={lat:c.latitude,lon:c.longitude,accuracy:c.accuracy,altitude:c.altitude,altitudeAccuracy:c.altitudeAccuracy,speed:c.speed,heading:c.heading,timestamp:p.timestamp};
 $('loc-lat').textContent=fmt(c.latitude,6);$('loc-lon').textContent=fmt(c.longitude,6);
 $('loc-accuracy').textContent=Number.isFinite(c.accuracy)?'± '+Math.round(c.accuracy)+' m':'No disponible';
 $('loc-altitude').textContent=Number.isFinite(c.altitude)?Math.round(c.altitude)+' m':'—';
 setStatus('loc-gps-status','Ubicación recibida. La precisión puede variar según el entorno.','good');
}
function gpsError(e){const m={1:'Permiso de ubicación denegado.',2:'No se pudo determinar la ubicación.',3:'La solicitud de ubicación agotó el tiempo.'};setStatus('loc-gps-status',(m[e.code]||'Error de ubicación')+' Revisá los permisos del navegador.','error');}
function updateOrientation(e){
 state.orientation={alpha:e.alpha,beta:e.beta,gamma:e.gamma,absolute:!!e.absolute,webkitCompassHeading:Number.isFinite(e.webkitCompassHeading)?e.webkitCompassHeading:null};
 let heading=null,source='';
 if(Number.isFinite(e.webkitCompassHeading)){heading=norm(e.webkitCompassHeading);source='Brújula del dispositivo';}
 else if(e.absolute&&Number.isFinite(e.alpha)){heading=norm(360-e.alpha);source='Orientación absoluta estimada';}
 else if(Number.isFinite(e.alpha)){heading=norm(360-e.alpha);source='Orientación relativa (no calibrada)';}
 state.rawHeading=heading;state.heading=Number.isFinite(heading)?norm(heading+state.calibrationOffset):null;state.orientationSource=source||'No disponible';
 // Inclinación aproximada del eje superior del teléfono; no equivale a medición óptica del objeto.
 let elev=null;
 if(Number.isFinite(e.beta)&&Number.isFinite(e.gamma)){
   const b=e.beta*Math.PI/180,g=e.gamma*Math.PI/180;
   elev=Math.atan2(Math.sin(b),Math.sqrt(Math.cos(b)*Math.cos(b)+Math.sin(g)*Math.sin(g)))*180/Math.PI;
   if(elev>90)elev=180-elev;
   if(elev< -90)elev=-180-elev;
   elev=Math.max(-90,Math.min(90,elev));
 }
 state.elevation=elev;
 renderReadouts();
}
function renderReadouts(){
 const h=state.heading,e=state.elevation;
 $('loc-azimuth').textContent=Number.isFinite(h)?String(Math.round(h)).padStart(3,'0')+'°':'—';
 $('loc-direction').textContent=compassName(h);
 $('loc-elevation').textContent=Number.isFinite(e)?fmt(e,1)+'°':'—';
 $('loc-sensor-source').textContent=state.orientationSource;
 $('loc-needle').style.transform='translate(-50%,-100%) rotate('+(Number.isFinite(h)?h:0)+'deg)';
 $('loc-hud-az').textContent=Number.isFinite(h)?'AZ '+fmt(h,0)+'°':'AZ --';
 $('loc-hud-el').textContent=Number.isFinite(e)?'EL '+fmt(e,0)+'°':'EL --';
 const quality=state.calibrated?'Calibración manual aplicada':(state.orientation&&state.orientation.absolute?'Orientación absoluta disponible':(state.orientation&&Number.isFinite(state.orientation.webkitCompassHeading)?'Brújula disponible':'Orientación aproximada; calibración no confirmada'));
 setStatus('loc-sensor-status',quality+' · '+state.orientationSource, state.orientation&&state.orientation.absolute?'good':'warn');
}
async function requestOrientation(){
 try{
  if(typeof DeviceOrientationEvent==='undefined'){setStatus('loc-sensor-status','Este navegador no ofrece sensores de orientación.','error');return;}
  if(typeof DeviceOrientationEvent.requestPermission==='function'){
   const permission=await DeviceOrientationEvent.requestPermission();
   if(permission!=='granted'){setStatus('loc-sensor-status','No se concedió permiso para orientación.','error');return;}
  }
  window.addEventListener('deviceorientation',updateOrientation,true);
  window.addEventListener('deviceorientationabsolute',updateOrientation,true);
  state.permission=true;
  setStatus('loc-sensor-status','Esperando datos de orientación…','warn');
 }catch(err){setStatus('loc-sensor-status','No fue posible activar la orientación: '+err.message,'error');}
}
function calibrateCompass(){
 if(!Number.isFinite(state.rawHeading)){setStatus('loc-calibration-status','Primero activá los sensores y esperá una lectura de rumbo.','warn');return;}
 if(!confirm('Apuntá el BORDE SUPERIOR del teléfono exactamente hacia el NORTE y mantenelo estable. ¿Aplicar calibración ahora?'))return;
 state.calibrationOffset=norm(360-state.rawHeading);state.calibrated=true;state.heading=0;
 renderReadouts();setStatus('loc-calibration-status','Calibración aplicada. El norte queda fijado en 000°. Si cambiás de teléfono o posición de uso, repetí la calibración.','good');
}
function startGps(){
 if(!('geolocation' in navigator)){setStatus('loc-gps-status','Este navegador no admite geolocalización.','error');return;}
 if(state.watchId!==null)navigator.geolocation.clearWatch(state.watchId);
 setStatus('loc-gps-status','Solicitando ubicación…');
 state.watchId=navigator.geolocation.watchPosition(updateGps,gpsError,{enableHighAccuracy:true,maximumAge:1000,timeout:15000});
}
async function startCamera(){
 const video=$('loc-video'),placeholder=$('loc-camera-placeholder');
 if(!navigator.mediaDevices||!navigator.mediaDevices.getUserMedia){setStatus('loc-camera-status','La cámara no está disponible en este navegador o contexto. Se requiere HTTPS.','error');return;}
 try{
  if(state.stream)state.stream.getTracks().forEach(t=>t.stop());
  state.stream=await navigator.mediaDevices.getUserMedia({audio:false,video:{facingMode:{ideal:'environment'},width:{ideal:1280},height:{ideal:720}}});
  video.srcObject=state.stream;await video.play();placeholder.style.display='none';
  setStatus('loc-camera-status','Cámara activa. La retícula indica el centro de la imagen; verificá el rumbo antes de marcar.','good');
 }catch(err){setStatus('loc-camera-status','No se pudo iniciar la cámara: '+(err.name==='NotAllowedError'?'permiso denegado':err.message),'error');}
}
function stopCamera(){
 if(state.stream){state.stream.getTracks().forEach(t=>t.stop());state.stream=null;}
 const v=$('loc-video');if(v){v.pause();v.srcObject=null;}
 const p=$('loc-camera-placeholder');if(p)p.style.display='grid';
 setStatus('loc-camera-status','Cámara apagada.','');
}
function loadSaved(){
 try{const raw=localStorage.getItem(STORE);state.measurements=raw?JSON.parse(raw):[];if(!Array.isArray(state.measurements))state.measurements=[];}catch(e){state.measurements=[];}
 renderMeasurements();
}
function saveMeasurements(){try{localStorage.setItem(STORE,JSON.stringify(state.measurements));}catch(e){setStatus('loc-save-status','No se pudo guardar en este dispositivo.','error');}}
function markObject(){
 const o=state.orientation,g=state.gps;
 if(!g){setStatus('loc-save-status','Primero obtené una ubicación GPS.','warn');return;}
 if(!o||!Number.isFinite(state.heading)){setStatus('loc-save-status','Todavía no hay orientación disponible. Activá los sensores.','warn');return;}
 const row={id:'LOC-'+Date.now(),timestamp:new Date().toISOString(),latitude:g.lat,longitude:g.lon,gps_accuracy_m:g.accuracy,altitude_m:g.altitude,azimuth_degrees:state.heading,elevation_degrees:state.elevation,orientation_source:state.orientationSource,orientation_absolute:o.absolute,compass_calibrated:state.calibrated,calibration_offset_degrees:state.calibrationOffset,mode:state.mode,device_screen_angle:state.screenAngle,beta:o.beta,gamma:o.gamma,alpha:o.alpha};
 state.measurements.unshift(row);saveMeasurements();renderMeasurements();
 setStatus('loc-save-status','Medición guardada en este dispositivo. No se envió a RENOU.','good');
}
function renderMeasurements(){
 const host=$('loc-measurements');if(!host)return;
 $('loc-measurement-count').textContent=state.measurements.length;
 host.innerHTML=state.measurements.length?state.measurements.map((m,i)=>'<div class="locator-measurement"><strong>'+String(i+1).padStart(2,'0')+' · '+new Date(m.timestamp).toLocaleString('es-UY')+'</strong><br>Azimut '+fmt(m.azimuth_degrees,1)+'° · Elevación '+fmt(m.elevation_degrees,1)+'° · GPS '+fmt(m.latitude,5)+', '+fmt(m.longitude,5)+'<br><small>'+m.mode+' · precisión GPS '+(Number.isFinite(m.gps_accuracy_m)?'±'+Math.round(m.gps_accuracy_m)+' m':'no disponible')+'</small></div>').join(''):'<div class="locator-note">Todavía no hay mediciones guardadas.</div>';
}
function exportMeasurements(){
 if(!state.measurements.length){setStatus('loc-save-status','No hay mediciones para exportar.','warn');return;}
 const lines=['RENOU — UBICADOR','Fecha de exportación: '+new Date().toLocaleString('es-UY'),'Cantidad de mediciones: '+state.measurements.length,'','========================================'];
 state.measurements.forEach((m,i)=>{
  lines.push('MEDICIÓN '+String(i+1).padStart(2,'0')+' — '+new Date(m.timestamp).toLocaleString('es-UY'));
  lines.push('Identificador: '+(m.id||'—'));
  lines.push('Latitud: '+fmt(m.latitude,6)+'°');
  lines.push('Longitud: '+fmt(m.longitude,6)+'°');
  lines.push('Precisión GPS: '+(Number.isFinite(m.gps_accuracy_m)?'± '+Math.round(m.gps_accuracy_m)+' m':'No disponible'));
  lines.push('Altitud: '+(Number.isFinite(m.altitude_m)?fmt(m.altitude_m,1)+' m':'No disponible'));
  lines.push('Azimut: '+fmt(m.azimuth_degrees,1)+'°');
  lines.push('Elevación: '+fmt(m.elevation_degrees,1)+'°');
  lines.push('Fuente de orientación: '+(m.orientation_source||'No disponible'));
  lines.push('Modo: '+(m.mode||'—'));
  lines.push('Orientación absoluta: '+(m.orientation_absolute?'Sí':'No'));
  lines.push('Calibración manual aplicada: '+(m.compass_calibrated?'Sí':'No'));
  lines.push('Corrección de calibración: '+fmt(m.calibration_offset_degrees,1)+'°');
  lines.push('----------------------------------------');
 });
 const blob=new Blob([lines.join('\r\n')],{type:'text/plain;charset=utf-8'}),url=URL.createObjectURL(blob),a=document.createElement('a');
 a.href=url;a.download='renou-mediciones-'+new Date().toISOString().slice(0,10)+'.txt';a.click();URL.revokeObjectURL(url);
 setStatus('loc-save-status','Archivo TXT preparado.','good');
}
function clearMeasurements(){
 if(!state.measurements.length)return;
 if(!confirm('¿Borrar las mediciones guardadas en este dispositivo?'))return;
 state.measurements=[];saveMeasurements();renderMeasurements();setStatus('loc-save-status','Mediciones locales eliminadas.','');
}
function setMode(mode){
 state.mode=mode;
 $('loc-mode-instrument').classList.toggle('active',mode==='instrument');
 $('loc-mode-camera').classList.toggle('active',mode==='camera');
 $('loc-instrument-view').hidden=mode!=='instrument';
 $('loc-camera-view').hidden=mode!=='camera';
 if(mode==='instrument')stopCamera();
}
function init(){
 if(!$('sec-ubicador'))return;
 updateScreen();window.addEventListener('orientationchange',updateScreen);
 $('loc-start-sensors').addEventListener('click',()=>{startGps();requestOrientation();});
 $('loc-start-gps').addEventListener('click',startGps);
 $('loc-calibrate').addEventListener('click',calibrateCompass);
 $('loc-start-camera').addEventListener('click',async()=>{if(!state.permission)await requestOrientation();await startCamera();});
 $('loc-stop-camera').addEventListener('click',stopCamera);
 $('loc-mode-instrument').addEventListener('click',()=>setMode('instrument'));
 $('loc-mode-camera').addEventListener('click',()=>setMode('camera'));
 $('loc-mark').addEventListener('click',markObject);
 $('loc-export').addEventListener('click',exportMeasurements);
 $('loc-clear').addEventListener('click',clearMeasurements);
 loadSaved();renderReadouts();setMode('instrument');
}
if(document.readyState==='loading')document.addEventListener('DOMContentLoaded',init);else init();
window.addEventListener('pagehide',()=>{if(state.watchId!==null)navigator.geolocation.clearWatch(state.watchId);stopCamera();});
})();