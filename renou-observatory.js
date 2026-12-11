/* RENOU · Observatorio complementario: ADS-B + carta celeste + contexto histórico */
(function(){
'use strict';
const $=id=>document.getElementById(id);
const DEPTS=typeof DEPTO_COORDS!=='undefined'?DEPTO_COORDS:{};
let aircraftMap=null,aircraftLayer=null,lastAircraftAt=0,aircraftBusy=false,aircraftCache=[];
const AIRCRAFT_TTL=15*60*1000;
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
function observer(){
 const name=$('renou-observer-dept')?.value||'Montevideo';
 return {name,coords:DEPTS[name]||DEPTS.Montevideo||[-34.9,-56.19]};
}
function initAircraftMap(){
 if(!window.L||aircraftMap)return;
 aircraftMap=L.map('renou-aircraft-map',{scrollWheelZoom:false,preferCanvas:true}).setView([-34.5,-56],6);
 L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',{subdomains:['a','b','c'],maxZoom:13,attribution:'© OpenStreetMap'}).addTo(aircraftMap);
 aircraftLayer=L.layerGroup().addTo(aircraftMap);
}
function renderAircraft(){
 const {name,coords}=observer(),list=$('renou-aircraft-list'),count=$('renou-aircraft-count');
 if(aircraftMap)aircraftMap.setView(coords,6);
 if(aircraftLayer)aircraftLayer.clearLayers();
 const nearby=aircraftCache.filter(a=>a.lat!==null&&a.lon!==null&&Math.hypot((a.lat-coords[0])*111,(a.lon-coords[1])*92)<350).sort((a,b)=>(a.distance||0)-(b.distance||0));
 if(count)count.textContent=nearby.length+' aeronaves en un radio aproximado de 350 km';
 if(aircraftLayer)aircraftCache.forEach(a=>{
  if(a.lat===null||a.lon===null)return;
  const marker=L.circleMarker([a.lat,a.lon],{radius:5,color:'#b8e7ff',weight:1,fillColor:'#39a9ff',fillOpacity:.9});
  marker.bindPopup('<b>'+esc(a.callsign||a.icao)+'</b><br>'+esc(a.country)+'<br>Altitud: '+(a.alt===null?'--':Math.round(a.alt)+' m')+'<br>Velocidad: '+(a.speed===null?'--':Math.round(a.speed*3.6)+' km/h')+'<br>Rumbo: '+(a.heading===null?'--':Math.round(a.heading)+'°'));
  marker.addTo(aircraftLayer);
 });
 if(list)list.innerHTML=nearby.length?nearby.slice(0,18).map(a=>'<div class="renou-ob-row"><strong>'+esc(a.callsign||a.icao)+'</strong><small>'+esc(a.country)+' · '+(a.alt===null?'Alt. --':Math.round(a.alt)+' m')+' · '+(a.speed===null?'Vel. --':Math.round(a.speed*3.6)+' km/h')+' · '+(a.heading===null?'Rumbo --':Math.round(a.heading)+'°')+'</small></div>').join(''):'<div class="renou-ob-empty">No hay aeronaves con posición ADS-B en el radio seleccionado, o la fuente no entregó datos.</div>';
}
async function loadAircraft(force=false){
 if(aircraftBusy)return;
 if(!force&&Date.now()-lastAircraftAt<AIRCRAFT_TTL){renderAircraft();return;}
 aircraftBusy=true;
 const status=$('renou-aircraft-status');if(status)status.textContent='Consultando estados ADS-B de OpenSky…';
 try{
  const q=new URLSearchParams({lamin:'-36',lamax:'-29.5',lomin:'-59.5',lomax:'-52.5'});
  const res=await fetch('https://opensky-network.org/api/states/all?'+q,{headers:{Accept:'application/json'},cache:'no-store'});
  if(!res.ok)throw new Error('OpenSky respondió HTTP '+res.status);
  const data=await res.json();
  aircraftCache=(data.states||[]).filter(s=>Number.isFinite(s[5])&&Number.isFinite(s[6])).map(s=>({icao:s[0],callsign:String(s[1]||'').trim(),country:s[2]||'País no informado',lon:s[5],lat:s[6],alt:Number.isFinite(s[7])?s[7]:null,speed:Number.isFinite(s[9])?s[9]:null,heading:Number.isFinite(s[10])?s[10]:null,seen:s[4]||data.time}));
  lastAircraftAt=Date.now();renderAircraft();
  if(status)status.textContent='Datos recibidos: '+aircraftCache.length+' aeronaves con posición · '+new Date((data.time||Date.now()/1000)*1000).toLocaleString('es-UY')+'. Actualización limitada a 15 minutos.';
 }catch(e){if(status)status.textContent='No fue posible consultar ADS-B: '+e.message+'. Puede haber límites de acceso o falta de cobertura.';}
 finally{aircraftBusy=false;}
}
function skyPositions(date,lat,lon){
 if(!window.Astronomy)throw new Error('No se cargó el motor astronómico.');
 const obs=new Astronomy.Observer(lat,lon,0),bodies=['Sun','Moon','Mercury','Venus','Mars','Jupiter','Saturn'];
 return bodies.map(body=>{
  const eq=Astronomy.Equator(body,date,obs,true,true);
  const hor=Astronomy.Horizon(date,obs,eq.ra,eq.dec,'normal');
  let phase=null;
  if(body==='Moon'){try{phase=Astronomy.Illumination('Moon',date).phase_fraction*100;}catch(_){}}
  return {body,az:hor.azimuth,alt:hor.altitude,phase};
 });
}
function drawSky(items){
 const c=$('renou-sky-canvas');if(!c)return;
 const w=c.clientWidth||600,h=Math.max(260,Math.min(360,w*.58)),dpr=window.devicePixelRatio||1;
 c.width=w*dpr;c.height=h*dpr;c.style.height=h+'px';
 const ctx=c.getContext('2d');ctx.scale(dpr,dpr);
 const cx=w/2,cy=h-18,r=Math.min(w*.43,h-34);
 ctx.clearRect(0,0,w,h);
 ctx.strokeStyle='rgba(57,255,20,.4)';ctx.lineWidth=1;
 [1,.66,.33].forEach(k=>{ctx.beginPath();ctx.arc(cx,cy,r*k,Math.PI,Math.PI*2);ctx.stroke();});
 ctx.beginPath();ctx.moveTo(cx-r,cy);ctx.lineTo(cx+r,cy);ctx.stroke();
 ctx.fillStyle='#9ab1c4';ctx.font='11px Inter';ctx.textAlign='center';
 ctx.fillText('N',cx,cy-r-7);ctx.fillText('O',cx+r+9,cy+4);ctx.fillText('S',cx,cy+14);ctx.fillText('E',cx-r-9,cy+4);
 const names={Sun:'Sol',Moon:'Luna',Mercury:'Mercurio',Venus:'Venus',Mars:'Marte',Jupiter:'Júpiter',Saturn:'Saturno'};
 items.filter(x=>x.alt>=0).forEach(x=>{
  const a=x.az*Math.PI/180,rr=r*(90-x.alt)/90,px=cx+rr*Math.sin(a),py=cy-rr*Math.cos(a);
  ctx.beginPath();ctx.fillStyle=x.body==='Sun'?'#ffc94d':x.body==='Moon'?'#e7edf4':'#65d8ff';ctx.arc(px,py,x.body==='Sun'||x.body==='Moon'?5:3.5,0,Math.PI*2);ctx.fill();
  ctx.fillStyle='#e8f4fd';ctx.font='10px Inter';ctx.textAlign='left';ctx.fillText(names[x.body],px+7,py-5);
 });
 ctx.fillStyle='#8ba3bc';ctx.font='10px Inter';ctx.textAlign='center';ctx.fillText('Representación azimutal · horizonte 0° · no está a escala angular',cx, h-2);
}
function renderSky(){
 const {name,coords}=observer(),date=new Date(),out=$('renou-sky-status'),list=$('renou-sky-list');
 try{
  const items=skyPositions(date,coords[0],coords[1]);drawSky(items);
  const fmt=x=>x.alt.toFixed(1)+'° alt. · '+x.az.toFixed(1)+'° az.';
  if(list)list.innerHTML=items.map(x=>'<div class="renou-ob-row"><strong>'+({Sun:'Sol',Moon:'Luna',Mercury:'Mercurio',Venus:'Venus',Mars:'Marte',Jupiter:'Júpiter',Saturn:'Saturno'}[x.body])+'</strong><small>'+fmt(x)+(x.phase!==null?' · fase iluminada '+x.phase.toFixed(0)+'%':'')+'</small></div>').join('');
  if(out)out.textContent='Cielo calculado para '+name+' · '+date.toLocaleString('es-UY')+'.';
 }catch(e){if(out)out.textContent=e.message;}
}
function init(){
 const dept=$('renou-observer-dept'),weather=$('renou-weather-dept');
 if(dept&&weather){dept.innerHTML=weather.innerHTML;dept.value=weather.value||'Montevideo';}
 if(dept)dept.addEventListener('change',()=>{renderSky();renderAircraft();});
 if(weather&&dept)weather.addEventListener('change',()=>{dept.value=weather.value;renderSky();renderAircraft();});
 const refresh=$('renou-aircraft-refresh');if(refresh)refresh.addEventListener('click',()=>loadAircraft(true));
 initAircraftMap();renderSky();loadAircraft();
 window.addEventListener('resize',()=>{renderSky();if(aircraftMap)aircraftMap.invalidateSize();});
}
window.renouCollectObservationContext=async function(lat,lon,dateText,timeText){
 const result={generated_at:new Date().toISOString(),latitude:lat,longitude:lon,event_date:dateText,event_time:timeText||null,sources:[]},lines=[];
 const when=timeText?new Date(dateText+'T'+timeText+':00-03:00'):null;
 if(timeText&&(!when||!Number.isFinite(when.getTime())))throw new Error('Fecha u hora del evento inválida.');
 const validCoords=lat!==null&&lat!==undefined&&lon!==null&&lon!==undefined&&Number.isFinite(Number(lat))&&Number.isFinite(Number(lon))&&Math.abs(Number(lat))<=90&&Math.abs(Number(lon))<=180;
 lines.push('Precisión de ubicación: '+result.location_precision+'. Precisión horaria declarada: '+result.time_certainty+'.');
 if(window.Astronomy&&validCoords&&when){
  const items=skyPositions(when,Number(lat),Number(lon));
  const names={Sun:'Sol',Moon:'Luna',Mercury:'Mercurio',Venus:'Venus',Mars:'Marte',Jupiter:'Júpiter',Saturn:'Saturno'};
  lines.push('ASTRONOMÍA (cálculo para la fecha y ubicación del evento):');
  items.forEach(x=>lines.push('- '+names[x.body]+': altitud '+x.alt.toFixed(1)+'°, azimut '+x.az.toFixed(1)+'°'+(x.phase!==null?', fase lunar iluminada '+x.phase.toFixed(0)+'%':'')));
  result.astronomy=items;result.sources.push('Astronomy Engine');
 }else lines.push('Astronomía histórica: no calculada porque falta hora del evento, coordenadas válidas o motor astronómico.');
 if(timeText&&validCoords){
  try{
   const q=new URLSearchParams({latitude:String(lat),longitude:String(lon),start_date:dateText,end_date:dateText,hourly:'temperature_2m,relative_humidity_2m,cloud_cover,wind_speed_10m,precipitation,pressure_msl',timezone:'America/Montevideo'});
   const res=await fetch('https://archive-api.open-meteo.com/v1/archive?'+q,{headers:{Accept:'application/json'}});
   if(!res.ok)throw new Error('HTTP '+res.status);
   const data=await res.json(),h=data.hourly||{},target=Number(timeText.slice(0,2)),idx=(h.time||[]).findIndex(t=>Number(t.slice(11,13))===target);
   lines.push('METEOROLOGÍA HISTÓRICA (reanálisis/modelo, no medición de estación; hora local Uruguay):');
   if(idx>=0){const vals=[['Temperatura',h.temperature_2m?.[idx],'°C'],['Humedad relativa',h.relative_humidity_2m?.[idx],'%'],['Nubosidad',h.cloud_cover?.[idx],'%'],['Viento',h.wind_speed_10m?.[idx],' km/h'],['Precipitación',h.precipitation?.[idx],' mm'],['Presión',h.pressure_msl?.[idx],' hPa']];vals.forEach(([k,v,u])=>lines.push('- '+k+': '+(v===null||v===undefined?'sin dato':v+u)));result.weather=Object.fromEntries(vals.map(([k,v,u])=>[k,v]));}
   else lines.push('- No se encontró una hora coincidente en el archivo histórico.');
   result.sources.push('Open-Meteo Historical Weather API (reanálisis)');
  }catch(e){lines.push('Meteorología histórica: no disponible ('+e.message+').');}
 }else lines.push('Meteorología histórica: no consultada porque falta hora o ubicación válida.');
 lines.push('TRÁFICO AÉREO: no se adjuntan aeronaves históricas; el acceso anónimo ADS-B solo ofrece estados recientes y no permite reconstruir con fiabilidad el tráfico de la fecha del evento.');
 lines.push('SATÉLITES: no se adjuntan posiciones históricas; el observatorio muestra posiciones orbitales calculadas para el momento actual.');
 lines.push('Fuentes y limitaciones: '+(result.sources.join('; ')||'sin fuentes consultadas')+'. Contexto orientativo; no determina la naturaleza del avistamiento.');
 result.text='CONTEXTO OBSERVACIONAL AUTOMÁTICO RENOU\n'+lines.join('\n');
 return result;
};
window.addEventListener('load',init,{once:true});
})();
