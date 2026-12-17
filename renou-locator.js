/* RENOU UBICADOR — sensores locales, sin transmisión automática */
(function(){
'use strict';
const $=id=>document.getElementById(id);
const state={watchId:null,stream:null,absoluteSensor:null,recorder:null,recordChunks:[],recordStartedAt:null,recordCanvas:null,recordFrame:null,recordMetadata:null,orientation:null,gps:null,measurements:[],recordings:[],mode:'instrument',permission:false,orientationSource:'No disponible',stopCameraAfterRecording:false,heading:null,targetHeading:null,displayHeading:null,headingFrame:null,rawHeading:null,headingSamples:[],lastRenderedHeading:null,lastRenderedElevation:null,sensorStatus:'waiting',calibrationOffset:0,calibrated:false,elevation:null,screenAngle:0};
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
 // Priorizar el rumbo magnético nativo de iOS; en otros navegadores aceptar solo eventos absolutos.
 if(Number.isFinite(e.webkitCompassHeading)){heading=norm(e.webkitCompassHeading);source='Brújula magnética del dispositivo';}
 else if((e.absolute===true||absoluteEvent)&&Number.isFinite(e.alpha)){heading=norm(360-e.alpha);source='Sensor absoluto del dispositivo';}
 if(Number.isFinite(heading)){
  const sample=norm(heading+state.screenAngle);
  state.headingSamples.push(sample);if(state.headingSamples.length>11)state.headingSamples.shift();
  // Media circular para reducir saltos alrededor de 0°/360°.
  const sin=state.headingSamples.reduce((a,v)=>a+Math.sin(v*Math.PI/180),0);
  const cos=state.headingSamples.reduce((a,v)=>a+Math.cos(v*Math.PI/180),0);
  const average=norm(Math.atan2(sin,cos)*180/Math.PI);
  if(!Number.isFinite(state.targetHeading))state.targetHeading=average;
  else{
   let delta=((average-state.targetHeading+540)%360)-180;
   if(Math.abs(delta)>0.7)state.targetHeading=norm(state.targetHeading+delta*0.22);
  }
  state.rawHeading=sample;
  if(state.orientationSource==='No disponible')state.orientationSource=source;
  if(state.sensorStatus!=='connected'){
   state.sensorStatus='connected';
   setStatus('loc-sensor-status','Brújula conectada · lectura estabilizada.','good');
  }
 }else if(state.sensorStatus==='waiting'&&!Number.isFinite(state.heading)){
  setStatus('loc-sensor-status','Esperando señal absoluta de brújula…','warn');
 }
 if(Number.isFinite(e.beta)&&Number.isFinite(e.gamma)){
  const b=e.beta*Math.PI/180,g=e.gamma*Math.PI/180;
  let elev=Math.atan2(Math.sin(b),Math.sqrt(Math.cos(b)*Math.cos(b)+Math.sin(g)*Math.sin(g)))*180/Math.PI;
  if(elev>90)elev=180-elev;if(elev< -90)elev=-180-elev;
  state.elevation=Math.max(-90,Math.min(90,elev));
 }
}
function renderReadouts(){
 const h=state.heading,e=state.elevation;
 $('loc-azimuth').textContent=Number.isFinite(h)?String(Math.round(h)).padStart(3,'0')+'°':'—';
 $('loc-direction').textContent=compassName(h);
 $('loc-elevation').textContent=Number.isFinite(e)?fmt(e,1)+'°':'—';
 const sourceEl=$('loc-sensor-source');if(sourceEl)sourceEl.textContent=state.orientationSource;
 const dial=$('loc-compass-dial');if(dial&&Number.isFinite(h))dial.style.transform='rotate('+(-h)+'deg)';
 const az=$('loc-hud-az'),el=$('loc-hud-el');
 if(az)az.textContent=Number.isFinite(h)?'AZ '+fmt(h,0)+'°  '+compassName(h):'AZ --';
 if(el)el.textContent=Number.isFinite(e)?'EL '+fmt(e,1)+'°':'EL --';
}
function absoluteOrientationHandler(e){updateOrientation(e,true);}
function smoothHeadingLoop(){
 let changed=false;
 if(Number.isFinite(state.targetHeading)){
  if(!Number.isFinite(state.displayHeading))state.displayHeading=state.targetHeading;
  let delta=((state.targetHeading-state.displayHeading+540)%360)-180;
  if(Math.abs(delta)<0.45)delta=0;
  else state.displayHeading=norm(state.displayHeading+delta*0.075);
  if(!Number.isFinite(state.heading)||Math.abs(((state.displayHeading-state.heading+540)%360)-180)>0.12){state.heading=state.displayHeading;changed=true;}
 }
 if(Number.isFinite(state.elevation)&&(!Number.isFinite(state.lastRenderedElevation)||Math.abs(state.elevation-state.lastRenderedElevation)>0.15)){state.lastRenderedElevation=state.elevation;changed=true;}
 if(changed)renderReadouts();
 state.headingFrame=requestAnimationFrame(smoothHeadingLoop);
}
async function requestOrientation(){
 try{
  if(typeof DeviceOrientationEvent==='undefined'){setStatus('loc-sensor-status','Este navegador no ofrece sensores de orientación.','error');return;}
  if(typeof DeviceOrientationEvent.requestPermission==='function'){
   const permission=await DeviceOrientationEvent.requestPermission();
   if(permission!=='granted'){state.sensorStatus='denied';setStatus('loc-sensor-status','Permiso de orientación no concedido.','error');return;}
  }
  window.removeEventListener('deviceorientation',updateOrientation,true);
  window.removeEventListener('deviceorientationabsolute',absoluteOrientationHandler,true);
  state.headingSamples=[];state.targetHeading=null;state.displayHeading=null;state.heading=null;state.lastRenderedHeading=null;
  window.addEventListener('deviceorientation',updateOrientation,true);
  window.addEventListener('deviceorientationabsolute',absoluteOrientationHandler,true);
  state.permission=true;state.sensorStatus='waiting';
  setStatus('loc-sensor-status','Esperando señal absoluta de brújula…','warn');
 }catch(err){state.sensorStatus='error';setStatus('loc-sensor-status','No fue posible activar la orientación: '+err.message,'error');}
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
  // Limita la captura a Full HD y 24 fps como máximo.
  const highQuality={facingMode:{ideal:'environment'},width:{ideal:1920,max:1920},height:{ideal:1080,max:1920},frameRate:{ideal:24,max:24}};
  let stream;
  try{stream=await navigator.mediaDevices.getUserMedia({audio:false,video:highQuality});}
  catch(firstError){stream=await navigator.mediaDevices.getUserMedia({audio:false,video:{facingMode:{ideal:'environment'},width:{max:1920},height:{max:1920},frameRate:{max:24}}});}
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
  const toggle=$('loc-start-camera');if(toggle){toggle.textContent='APAGAR CÁMARA';toggle.classList.remove('primary');toggle.classList.add('camera-on');}
  track.onended=()=>{if(state.stream&&state.stream.getVideoTracks().every(t=>t.readyState!=='live')){state.stream=null;resetCameraButton();}};
  setStatus('loc-camera-status','Cámara activa · '+w+' × '+h+' px · '+(typeof f==='number'?f.toFixed(0)+' fps':f)+'.','good');
 }catch(err){
  if(state.stream){state.stream.getTracks().forEach(t=>t.stop());state.stream=null;}
  video.srcObject=null;resetCameraButton();
  setStatus('loc-camera-status','No se pudo iniciar la cámara: '+(err.name==='NotAllowedError'?'permiso denegado. Habilitá Cámara para este sitio.':err.name==='NotFoundError'?'no se encontró una cámara disponible.':err.message),'error');
 }
}
function resetCameraButton(){const b=$('loc-start-camera');if(b){b.textContent='ENCENDER CÁMARA';b.classList.remove('camera-on');b.classList.add('primary');}}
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
 resetCameraButton();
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
 ctx.drawImage(video,0,0,canvas.width,canvas.height);
}

function drawRenouOverlay(ctx,w,h){
 const portrait=h>w,unit=Math.min(w/(portrait?1080:1920),h/(portrait?1920:1080)),pad=24*unit,left=pad;
 const now=new Date(),date=now.toLocaleDateString('es-UY'),time=now.toLocaleTimeString('es-UY');
 const gps=state.gps,az=Number.isFinite(state.heading)?Math.round(state.heading)+'°':'NO DISPONIBLE';
 const dir=compassName(state.heading),el=Number.isFinite(state.elevation)?state.elevation.toFixed(1)+'°':'NO DISPONIBLE';
 const lat=gps?fmt(gps.lat,6)+'°':'NO DISPONIBLE',lon=gps?fmt(gps.lon,6)+'°':'NO DISPONIBLE';
 const headerH=(portrait?160:155)*unit;
 ctx.save();ctx.fillStyle='rgba(3,12,22,.84)';ctx.fillRect(0,0,w,headerH);
 ctx.textBaseline='middle';ctx.textAlign='left';ctx.fillStyle='#39ff14';
 ctx.font='700 '+(portrait?36:33)*unit+'px Arial,sans-serif';ctx.fillText('RENOU',left,(portrait?34:38)*unit);
 ctx.fillStyle='#fff';ctx.font='600 '+(portrait?20:19)*unit+'px Arial,sans-serif';
 ctx.textAlign='right';ctx.fillText(date+'  '+time,w-left,(portrait?34:38)*unit);ctx.textAlign='left';
 ctx.fillStyle='#fff';ctx.font='700 '+(portrait?24:22)*unit+'px Arial,sans-serif';
 if(portrait){
  ctx.fillText('AZ '+az+' '+dir,left,82*unit);
  ctx.fillText('EL '+el,w*.52,82*unit);
  ctx.font='600 19px Arial,sans-serif';
  ctx.fillText('LAT '+lat,left,132*unit);
  ctx.textAlign='right';ctx.fillText('LON '+lon,w-left,132*unit);
 }else{
  ctx.fillText('AZIMUT '+az+' '+dir,left,79*unit);
  ctx.font='600 20px Arial,sans-serif';ctx.fillText('ELEVACIÓN '+el,left,110*unit);
  ctx.font='600 18px Arial,sans-serif';ctx.fillText('LAT '+lat,left,135*unit);
  ctx.fillText('LON '+lon,left+Math.min(w*.48,700*unit),135*unit);
 }
 ctx.restore();
}
async function startRecording(){
 if(!state.stream){setStatus('loc-record-status','Activá la cámara.','warn');return;}
 if(!window.MediaRecorder){setStatus('loc-record-status','Grabación no compatible con este navegador.','error');return;}
 if(state.recorder&&state.recorder.state!=='inactive')return;
 try{
  const video=$('loc-video'),track=state.stream.getVideoTracks()[0],settings=track?.getSettings?.()||{};
  if(!track||track.readyState!=='live')throw new Error('La cámara no está activa.');
  if(!video.videoWidth||!video.videoHeight)throw new Error('Esperá a que aparezca la imagen de cámara.');
  const portrait=video.videoHeight>video.videoWidth;
  // Opción 2: video con datos RENOU incrustados a 720p para reducir la carga
  // de escalado, composición y codificación en el teléfono.
  const canvas=document.createElement('canvas');canvas.width=portrait?720:1280;canvas.height=portrait?1280:720;
  const ctx=canvas.getContext('2d',{alpha:false,desynchronized:true});if(!ctx)throw new Error('No se pudo preparar el video.');
  let lastFrameTime=0;
  const canvasStream=canvas.captureStream(0);
  const canvasTrack=canvasStream.getVideoTracks()[0];
  const draw=(now,metadata)=>{
   if(!video.videoWidth||!video.videoHeight||!state.recorder&&state.recordStartedAt===null)return;
   const mediaTime=metadata&&Number.isFinite(metadata.mediaTime)?metadata.mediaTime*1000:now;
   if(mediaTime-lastFrameTime>=40){
    lastFrameTime=mediaTime;
    const sw=video.videoWidth,sh=video.videoHeight,scale=Math.max(canvas.width/sw,canvas.height/sh),dw=sw*scale,dh=sh*scale;
    ctx.fillStyle='#000';ctx.fillRect(0,0,canvas.width,canvas.height);
    ctx.drawImage(video,(canvas.width-dw)/2,(canvas.height-dh)/2,dw,dh);
    drawRenouOverlay(ctx,canvas.width,canvas.height);
    if(canvasTrack&&typeof canvasTrack.requestFrame==='function')canvasTrack.requestFrame();
   }
   if(typeof video.requestVideoFrameCallback==='function')state.recordFrame=video.requestVideoFrameCallback(draw);
   else state.recordFrame=requestAnimationFrame(t=>draw(t,null));
  };
  state.recordStartedAt=Date.now();
  if(typeof video.requestVideoFrameCallback==='function')state.recordFrame=video.requestVideoFrameCallback(draw);
  else state.recordFrame=requestAnimationFrame(draw);
  const candidates=['video/mp4;codecs=h264','video/mp4','video/webm;codecs=vp8','video/webm'];
  const mimeType=candidates.find(t=>MediaRecorder.isTypeSupported(t))||'';
  let recorder;
  try{recorder=new MediaRecorder(canvasStream,{...(mimeType?{mimeType}:{}),videoBitsPerSecond:4000000});}
  catch(err){recorder=new MediaRecorder(canvasStream);}
  state.recordChunks=[];state.recorder=recorder;state.recordCanvas=canvas;state.recordCanvasStream=canvasStream;state.stopCameraAfterRecording=false;
  const actualWidth=settings.width||video.videoWidth,actualHeight=settings.height||video.videoHeight,actualFps=settings.frameRate||24;
  state.recordMetadata={resolution:canvas.width+'x'+canvas.height,orientation:portrait?'vertical':'horizontal',captureResolution:actualWidth+'x'+actualHeight,frameRate:24,sourceFrameRate:actualFps,quality:'720p'};
  recorder.ondataavailable=ev=>{if(ev.data&&ev.data.size)state.recordChunks.push(ev.data);};
  recorder.onerror=ev=>setStatus('loc-record-status','Error de grabación: '+(ev.error?.message||'grabador'),'error');
  recorder.onstop=async()=>{
   if(state.recordFrame){if(typeof video.cancelVideoFrameCallback==='function')video.cancelVideoFrameCallback(state.recordFrame);else cancelAnimationFrame(state.recordFrame);}state.recordFrame=null;
   if(state.recordCanvasStream)state.recordCanvasStream.getTracks().forEach(t=>t.stop());state.recordCanvasStream=null;state.recordCanvas=null;
   const mime=recorder.mimeType||'video/webm',blob=new Blob(state.recordChunks,{type:mime}),timestamp=new Date(state.recordStartedAt||Date.now()).toISOString();
   state.recordChunks=[];state.recorder=null;
   const startButton=$('loc-record-start'),stopButton=$('loc-record-stop');
   if(startButton)startButton.disabled=!(state.stream&&state.stream.getVideoTracks().some(t=>t.readyState==='live'));
   if(stopButton)stopButton.disabled=true;
   if(!blob.size)setStatus('loc-record-status','No se generaron fotogramas.','error');
   else{
    const ext=mime.includes('mp4')?'mp4':'webm',id='VID-'+Date.now(),filename='renou-'+id.toLowerCase()+'.'+ext;
    try{await saveRecording({id,timestamp,duration_ms:Date.now()-(state.recordStartedAt||Date.now()),size:blob.size,mimeType:mime,filename,metadata:state.recordMetadata,blob});await loadRecordings();setStatus('loc-record-status','Video guardado · '+state.recordMetadata.resolution.replace('x',' × ')+' · 24 fps · datos RENOU incrustados.','good');}
    catch(err){setStatus('loc-record-status','No se pudo guardar el video: '+err.message,'error');}
   }
   if(state.stopCameraAfterRecording){state.stopCameraAfterRecording=false;if(state.stream){state.stream.getTracks().forEach(t=>t.stop());state.stream=null;}const v=$('loc-video');if(v){v.pause();v.srcObject=null;}const p=$('loc-camera-placeholder');if(p)p.style.display='grid';$('loc-record-start').disabled=true;$('loc-record-stop').disabled=true;resetCameraButton();setStatus('loc-camera-status','Cámara apagada.','');}
  };
  recorder.start(1000);$('loc-record-start').disabled=true;$('loc-record-stop').disabled=false;
  setStatus('loc-record-status','GRABANDO · '+canvas.width+' × '+canvas.height+' · 24 fps · 720p','warn');
 }catch(err){state.recorder=null;setStatus('loc-record-status','No se pudo iniciar: '+err.message,'error');}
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

 $('loc-start-camera').addEventListener('click',()=>{if(state.stream){stopCamera();return;}if(!state.permission)requestOrientation();startCamera();});
 $('loc-record-start').addEventListener('click',startRecording);
 $('loc-record-stop').addEventListener('click',stopRecording);
 $('loc-recordings').addEventListener('click',e=>{const b=e.target.closest('[data-delete-recording]');if(b)deleteRecording(b.dataset.deleteRecording);});
 $('loc-mode-instrument').addEventListener('click',()=>setMode('instrument'));
 $('loc-mode-camera').addEventListener('click',()=>setMode('camera'));
 $('loc-mark').addEventListener('click',markObject);
 $('loc-export').addEventListener('click',exportMeasurements);
 $('loc-clear').addEventListener('click',clearMeasurements);
 loadSaved();loadRecordings();renderReadouts();smoothHeadingLoop();setMode('instrument');
}
if(document.readyState==='loading')document.addEventListener('DOMContentLoaded',init);else init();
window.addEventListener('pagehide',()=>{if(state.watchId!==null)navigator.geolocation.clearWatch(state.watchId);if(state.absoluteSensor){try{state.absoluteSensor.stop();}catch(e){}}if(state.headingFrame)cancelAnimationFrame(state.headingFrame);stopCamera();});
})();