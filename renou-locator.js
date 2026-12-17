/* RENOU UBICADOR — sensores locales, sin transmisión automática */
(function(){
'use strict';
const $=id=>document.getElementById(id);
const state={watchId:null,stream:null,recorder:null,recordChunks:[],recordStartedAt:null,recordCanvas:null,recordFrame:null,recordMetadata:null,orientation:null,gps:null,measurements:[],recordings:[],mode:'instrument',permission:false,orientationSource:'No disponible',stopCameraAfterRecording:false,heading:null,rawHeading:null,calibrationOffset:0,calibrated:false,elevation:null,screenAngle:0};
const STORE='renou_locator_measurements_v1';
const VIDEO_DB='renou_locator_recordings_v1',VIDEO_STORE='recordings';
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
function updateOrientation(e,absoluteEvent=false){
 state.orientation={alpha:e.alpha,beta:e.beta,gamma:e.gamma,absolute:!!e.absolute,webkitCompassHeading:Number.isFinite(e.webkitCompassHeading)?e.webkitCompassHeading:null};
 let heading=null,source='';
 // iOS Safari expone el rumbo magnético directamente en webkitCompassHeading.
 if(Number.isFinite(e.webkitCompassHeading)){heading=norm(e.webkitCompassHeading);source='Brújula magnética del dispositivo';}
 // En Android y otros navegadores solo aceptar rumbo cuando el sensor declara orientación absoluta.
 else if((e.absolute===true||absoluteEvent)&&Number.isFinite(e.alpha)){heading=norm(360-e.alpha);source='Brújula automática (sensor absoluto)';}
 // No convertir alpha relativo en azimut: no referencia el norte magnético.
 // Los eventos relativos no deben borrar un rumbo absoluto válido recibido previamente.
 if(Number.isFinite(heading)){state.rawHeading=heading;state.heading=heading;state.orientationSource=source;}
 else if(!Number.isFinite(state.heading)){state.orientationSource='Esperando brújula absoluta';}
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
 if(Number.isFinite(state.heading))setStatus('loc-sensor-status','Brújula automática activa. Norte detectado por el sensor del dispositivo.','good');
 else setStatus('loc-sensor-status','Esperando una lectura absoluta de la brújula.','warn');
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
}
function absoluteOrientationHandler(e){updateOrientation(e,true);}
async function requestOrientation(){
 try{
  if(typeof DeviceOrientationEvent==='undefined'){setStatus('loc-sensor-status','Este navegador no ofrece sensores de orientación.','error');return;}
  if(typeof DeviceOrientationEvent.requestPermission==='function'){
   const permission=await DeviceOrientationEvent.requestPermission();
   if(permission!=='granted'){setStatus('loc-sensor-status','No se concedió permiso para orientación.','error');return;}
  }
  window.removeEventListener('deviceorientation',updateOrientation,true);
  window.removeEventListener('deviceorientationabsolute',absoluteOrientationHandler,true);
  window.addEventListener('deviceorientation',updateOrientation,true);
  window.addEventListener('deviceorientationabsolute',absoluteOrientationHandler,true);
  state.permission=true;
  setStatus('loc-sensor-status','Esperando datos de orientación…','warn');
 }catch(err){setStatus('loc-sensor-status','No fue posible activar la orientación: '+err.message,'error');}
}

function startGps(){
 if(!('geolocation' in navigator)){setStatus('loc-gps-status','Este navegador no admite geolocalización.','error');return;}
 if(state.watchId!==null)navigator.geolocation.clearWatch(state.watchId);
 setStatus('loc-gps-status','Solicitando ubicación…');
 state.watchId=navigator.geolocation.watchPosition(updateGps,gpsError,{enableHighAccuracy:true,maximumAge:1000,timeout:15000});
}
async function startCamera(){
 const video=$('loc-video'),placeholder=$('loc-camera-placeholder');
 if(!navigator.mediaDevices||!navigator.mediaDevices.getUserMedia){setStatus('loc-camera-status','Cámara no disponible. Abrí RENOU desde HTTPS y usá un navegador compatible.','error');return;}
 try{
  if(state.stream)state.stream.getTracks().forEach(t=>t.stop());
  // 1080p/30 ofrece una captura estable para vista previa y composición en tiempo real.
  const highQuality={facingMode:{ideal:'environment'},width:{ideal:1920},height:{ideal:1080},frameRate:{ideal:30}};
  let stream;
  try{stream=await navigator.mediaDevices.getUserMedia({audio:false,video:highQuality});}
  catch(firstError){stream=await navigator.mediaDevices.getUserMedia({audio:false,video:{facingMode:{ideal:'environment'}}});}
  state.stream=stream;
  const track=stream.getVideoTracks()[0];
  const settings=track.getSettings?track.getSettings():{};
  video.muted=true;video.playsInline=true;video.setAttribute('playsinline','');video.setAttribute('autoplay','');
  video.srcObject=stream;
  await new Promise((resolve,reject)=>{
   if(video.readyState>=2&&video.videoWidth){resolve();return;}
   const timer=setTimeout(()=>reject(new Error('La cámara no entregó imagen a tiempo.')),12000);
   video.onloadedmetadata=()=>{clearTimeout(timer);resolve();};
   video.onerror=()=>{clearTimeout(timer);reject(new Error('No se pudo mostrar la imagen de la cámara.'));};
  });
  await video.play();
  placeholder.style.display='none';
  $('loc-record-start').disabled=false;$('loc-record-stop').disabled=true;
  const w=settings.width||video.videoWidth,h=settings.height||video.videoHeight,f=settings.frameRate||'variable';
  setStatus('loc-camera-status','Cámara activa · '+w+' × '+h+' px · '+(typeof f==='number'?f.toFixed(0)+' fps':f)+'. Se solicitó la mayor calidad disponible.','good');
 }catch(err){
  if(state.stream){state.stream.getTracks().forEach(t=>t.stop());state.stream=null;}
  video.srcObject=null;
  setStatus('loc-camera-status','No se pudo iniciar la cámara: '+(err.name==='NotAllowedError'?'permiso denegado. Habilitá Cámara para este sitio.':err.name==='NotFoundError'?'no se encontró una cámara disponible.':err.message),'error');
 }
}
function stopCamera(){
 if(state.recorder&&state.recorder.state!=='inactive'){
  state.stopCameraAfterRecording=true;
  stopRecording();
  return;
 }
 if(state.stream){state.stream.getTracks().forEach(t=>t.stop());state.stream=null;}
 const recStart=$('loc-record-start'),recStop=$('loc-record-stop');if(recStart)recStart.disabled=true;if(recStop)recStop.disabled=true;
 const v=$('loc-video');if(v){v.pause();v.srcObject=null;}
 const p=$('loc-camera-placeholder');if(p)p.style.display='grid';
 setStatus('loc-camera-status','Cámara apagada.','');
}
function openVideoDB(){
 return new Promise((resolve,reject)=>{
  if(!('indexedDB' in window)){reject(new Error('Este navegador no admite almacenamiento local de videos.'));return;}
  const req=indexedDB.open(VIDEO_DB,1);
  req.onupgradeneeded=()=>{const db=req.result;if(!db.objectStoreNames.contains(VIDEO_STORE))db.createObjectStore(VIDEO_STORE,{keyPath:'id'});};
  req.onsuccess=()=>resolve(req.result);req.onerror=()=>reject(req.error||new Error('No se pudo abrir el almacenamiento local.'));
 });
}
async function saveRecording(record){
 const db=await openVideoDB();
 await new Promise((resolve,reject)=>{
  const tx=db.transaction(VIDEO_STORE,'readwrite');tx.objectStore(VIDEO_STORE).put(record);
  tx.oncomplete=resolve;tx.onerror=()=>reject(tx.error||new Error('No se pudo guardar el video.'));tx.onabort=()=>reject(tx.error||new Error('Guardado cancelado.'));
 });
 db.close();
}
async function loadRecordings(){
 try{
  const db=await openVideoDB();
  state.recordings=await new Promise((resolve,reject)=>{
   const req=db.transaction(VIDEO_STORE,'readonly').objectStore(VIDEO_STORE).getAll();
   req.onsuccess=()=>resolve((req.result||[]).sort((a,b)=>b.timestamp.localeCompare(a.timestamp)));
   req.onerror=()=>reject(req.error);
  });
  db.close();renderRecordings();
 }catch(e){setStatus('loc-record-status','No se pudieron consultar los videos locales: '+e.message,'error');}
}
function renderRecordings(){
 const host=$('loc-recordings');if(!host)return;
 state.recordings.forEach(r=>{if(r.url)URL.revokeObjectURL(r.url);r.url=URL.createObjectURL(r.blob);});
 host.innerHTML=state.recordings.length?state.recordings.map((r,i)=>'<div class="locator-recording"><div><strong>'+String(i+1).padStart(2,'0')+' · '+new Date(r.timestamp).toLocaleString('es-UY')+'</strong><small>'+Math.round((r.duration_ms||0)/1000)+' s · '+Math.max(0,Math.round((r.size||0)/1024/1024*10)/10)+' MB · '+(r.mimeType||'video')+'</small></div><div class="locator-recording-actions"><a class="locator-btn" href="'+r.url+'" download="'+r.filename+'">DESCARGAR</a><button type="button" class="locator-btn" data-delete-recording="'+r.id+'">BORRAR</button></div></div>').join(''):'<div class="locator-note">Todavía no hay grabaciones guardadas.</div>';
}
function drawRecordingFrame(video,canvas,ctx){
 if(!video.videoWidth||!video.videoHeight)return;
 // El lienzo se limita a Full HD para evitar que el dibujo de cada fotograma bloquee el móvil.
 ctx.drawImage(video,0,0,canvas.width,canvas.height);
 const scale=Math.max(1,canvas.width/1280),pad=18*scale,line=27*scale;
 const gps=state.gps,o=state.orientation;
 const az=Number.isFinite(state.heading)?fmt(state.heading,1)+'° '+compassName(state.heading):'NO DISPONIBLE';
 const el=Number.isFinite(state.elevation)?fmt(state.elevation,1)+'°':'NO DISPONIBLE';
 const rows=[
  'RENOU · REGISTRO DE OBSERVACIÓN',
  new Date().toLocaleString('es-UY'),
  'AZIMUT: '+az+'     ELEVACIÓN: '+el,
  'ORIENTACIÓN: '+(state.orientationSource||'NO DISPONIBLE'),
  'GPS: '+(gps?fmt(gps.lat,6)+', '+fmt(gps.lon,6):'NO DISPONIBLE')+
    (gps&&Number.isFinite(gps.accuracy)?'  ±'+Math.round(gps.accuracy)+' m':''),
  'ALTITUD: '+(gps&&Number.isFinite(gps.altitude)?fmt(gps.altitude,1)+' m':'NO DISPONIBLE')
 ];
 const font= Math.max(14,18*scale);
 const height=rows.length*line+pad*2;
 ctx.save();ctx.fillStyle='rgba(0,0,0,0.68)';ctx.fillRect(0,canvas.height-height,canvas.width,height);
 ctx.font='600 '+font+'px Arial, sans-serif';ctx.textBaseline='top';
 rows.forEach((row,i)=>{ctx.fillStyle=i===0?'#78e5ff':'#ffffff';ctx.fillText(row,pad,canvas.height-height+pad+i*line,canvas.width-pad*2);});
 ctx.restore();
 // Marca de agua RENOU fija en la esquina superior derecha del video.
 ctx.save();
 const brand='RENOU';
 const brandFont=Math.max(18,24*scale);
 ctx.font='700 '+brandFont+'px Arial, sans-serif';
 const brandPad=12*scale, brandW=ctx.measureText(brand).width+brandPad*2, brandH=brandFont+brandPad*1.35;
 const bx=canvas.width-brandW-pad, by=pad;
 ctx.fillStyle='rgba(0,12,24,0.72)';
 ctx.strokeStyle='rgba(120,229,255,0.95)';
 ctx.lineWidth=Math.max(1,2*scale);
 const radius=7*scale;
 ctx.beginPath();
 ctx.moveTo(bx+radius,by);ctx.lineTo(bx+brandW-radius,by);ctx.quadraticCurveTo(bx+brandW,by,bx+brandW,by+radius);
 ctx.lineTo(bx+brandW,by+brandH-radius);ctx.quadraticCurveTo(bx+brandW,by+brandH,bx+brandW-radius,by+brandH);
 ctx.lineTo(bx+radius,by+brandH);ctx.quadraticCurveTo(bx,by+brandH,bx,by+brandH-radius);
 ctx.lineTo(bx,by+radius);ctx.quadraticCurveTo(bx,by,bx+radius,by);ctx.closePath();
 ctx.fill();ctx.stroke();
 ctx.fillStyle='#78e5ff';ctx.textBaseline='middle';ctx.textAlign='center';
 ctx.fillText(brand,bx+brandW/2,by+brandH/2);
 ctx.restore();
}
async function startRecording(){
 if(!state.stream){setStatus('loc-record-status','Primero activá la cámara.','warn');return;}
 if(!window.MediaRecorder){setStatus('loc-record-status','Este navegador no admite grabación de video.','error');return;}
 if(!HTMLCanvasElement.prototype.captureStream){setStatus('loc-record-status','Este navegador no permite incorporar los datos al video.','error');return;}
 if(state.recorder&&state.recorder.state!=='inactive')return;
 try{
  const video=$('loc-video');
  if(video.readyState<2||!video.videoWidth)await new Promise((resolve,reject)=>{
   const timer=setTimeout(()=>reject(new Error('La cámara todavía no entrega imagen.')),10000);
   video.addEventListener('loadeddata',()=>{clearTimeout(timer);resolve();},{once:true});
  });
  const canvas=document.createElement('canvas'),ctx=canvas.getContext('2d');
  if(!ctx)throw new Error('No se pudo crear el compositor de video.');
  const track=state.stream.getVideoTracks()[0],settings=track.getSettings?track.getSettings():{};
  const outputScale=Math.min(1,1920/video.videoWidth,1080/video.videoHeight);
  canvas.width=Math.max(1,Math.round(video.videoWidth*outputScale));
  canvas.height=Math.max(1,Math.round(video.videoHeight*outputScale));
  drawRecordingFrame(video,canvas,ctx);
  const fps=24;
  const composite=canvas.captureStream(fps);
  const canvasTrack=composite.getVideoTracks()[0];
  const mimeCandidates=['video/webm;codecs=vp8','video/webm','video/mp4'];
  const mimeType=mimeCandidates.find(t=>MediaRecorder.isTypeSupported(t))||'';
  const bitrate=Math.min(10000000,Math.max(3500000,Math.round(canvas.width*canvas.height*fps*0.12)));
  let recorder;
  try{recorder=new MediaRecorder(composite,{...(mimeType?{mimeType}:{}),videoBitsPerSecond:bitrate});}
  catch(e){recorder=new MediaRecorder(composite);}
  state.recordChunks=[];state.recordStartedAt=Date.now();state.recorder=recorder;state.stopCameraAfterRecording=false;
  let lastDraw=0;
  const frameInterval=1000/fps;
  const draw=(now)=>{if(!state.recorder||state.recorder.state==='inactive')return;if(now-lastDraw>=frameInterval){drawRecordingFrame(video,canvas,ctx);lastDraw=now;}state.recordFrame=requestAnimationFrame(draw);};
  state.recordMetadata={resolution:canvas.width+'x'+canvas.height,frameRate:fps,bitrate,azimuth:state.heading,elevation:state.elevation,orientation:state.orientationSource,gps:state.gps?{latitude:state.gps.lat,longitude:state.gps.lon,accuracy_m:state.gps.accuracy,altitude_m:state.gps.altitude}:null};
  recorder.ondataavailable=e=>{if(e.data&&e.data.size)state.recordChunks.push(e.data);};
  recorder.onerror=e=>setStatus('loc-record-status','Error durante la grabación: '+(e.error?.message||'fallo del grabador'),'error');
  recorder.onstop=async()=>{
   if(state.recordFrame)cancelAnimationFrame(state.recordFrame);state.recordFrame=null;
   const mime=recorder.mimeType||'video/webm',blob=new Blob(state.recordChunks,{type:mime}),timestamp=new Date(state.recordStartedAt||Date.now()).toISOString();
   state.recordChunks=[];state.recorder=null;composite.getTracks().forEach(t=>t.stop());
   if(!blob.size){setStatus('loc-record-status','El navegador no entregó fotogramas grabados. Probá grabar unos segundos más y no cierres la cámara antes de finalizar.','error');}
   else{
    const ext=mime.includes('mp4')?'mp4':'webm',id='VID-'+Date.now(),filename='renou-'+id.toLowerCase()+'.'+ext;
    try{
     await saveRecording({id,timestamp,duration_ms:Date.now()-(state.recordStartedAt||Date.now()),size:blob.size,mimeType:mime,filename,metadata:state.recordMetadata,blob});
     await loadRecordings();setStatus('loc-record-status','Video guardado con marca RENOU y datos de orientación superpuestos. '+state.recordMetadata.resolution+'.','good');
    }catch(err){setStatus('loc-record-status','No se pudo guardar el video localmente: '+err.message+'. Revisá el espacio disponible.','error');}
   }
   if(state.stopCameraAfterRecording){
    state.stopCameraAfterRecording=false;
    if(state.stream){state.stream.getTracks().forEach(t=>t.stop());state.stream=null;}
    const v=$('loc-video');if(v){v.pause();v.srcObject=null;}
    const p=$('loc-camera-placeholder');if(p)p.style.display='grid';
    $('loc-record-start').disabled=true;$('loc-record-stop').disabled=true;
    setStatus('loc-camera-status','Cámara apagada.','');
   }
  };
  recorder.start(1000);
  state.recordFrame=requestAnimationFrame(draw);
  $('loc-record-start').disabled=true;$('loc-record-stop').disabled=false;
  setStatus('loc-record-status','GRABANDO… '+canvas.width+' × '+canvas.height+' · '+fps+' fps. No apagues la cámara hasta que termine el guardado.','warn');
 }catch(e){
  state.recorder=null;
  if(state.recordFrame)cancelAnimationFrame(state.recordFrame);state.recordFrame=null;
  setStatus('loc-record-status','No se pudo iniciar la grabación: '+e.message,'error');
 }
}
function stopRecording(){
 if(state.recorder&&state.recorder.state!=='inactive'){
  try{if(state.recorder.state==='recording')state.recorder.requestData();}catch(e){}
  state.recorder.stop();
 }
 $('loc-record-start').disabled=true;$('loc-record-stop').disabled=true;
 setStatus('loc-record-status','Finalizando y guardando el video… No cierres esta pantalla.','warn');
}
async function deleteRecording(id){
 if(!confirm('¿Borrar esta grabación guardada en este dispositivo?'))return;
 try{
  const db=await openVideoDB();
  await new Promise((resolve,reject)=>{const tx=db.transaction(VIDEO_STORE,'readwrite');tx.objectStore(VIDEO_STORE).delete(id);tx.oncomplete=resolve;tx.onerror=()=>reject(tx.error);});
  db.close();await loadRecordings();setStatus('loc-record-status','Grabación eliminada del almacenamiento local.','');
 }catch(e){setStatus('loc-record-status','No se pudo borrar la grabación: '+e.message,'error');}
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

 $('loc-start-camera').addEventListener('click',()=>{if(!state.permission)requestOrientation();startCamera();});
 $('loc-stop-camera').addEventListener('click',stopCamera);
 $('loc-record-start').addEventListener('click',startRecording);
 $('loc-record-stop').addEventListener('click',stopRecording);
 $('loc-recordings').addEventListener('click',e=>{const b=e.target.closest('[data-delete-recording]');if(b)deleteRecording(b.dataset.deleteRecording);});
 $('loc-mode-instrument').addEventListener('click',()=>setMode('instrument'));
 $('loc-mode-camera').addEventListener('click',()=>setMode('camera'));
 $('loc-mark').addEventListener('click',markObject);
 $('loc-export').addEventListener('click',exportMeasurements);
 $('loc-clear').addEventListener('click',clearMeasurements);
 loadSaved();loadRecordings();renderReadouts();setMode('instrument');
}
if(document.readyState==='loading')document.addEventListener('DOMContentLoaded',init);else init();
window.addEventListener('pagehide',()=>{if(state.watchId!==null)navigator.geolocation.clearWatch(state.watchId);stopCamera();});
})();