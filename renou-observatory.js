/* RENOU · Observatorio complementario: ADS-B + carta celeste + contexto histórico */
(function(){
'use strict';
const $=id=>document.getElementById(id);
const DEPTS=typeof DEPTO_COORDS!=='undefined'?DEPTO_COORDS:{};
let aircraftMap=null,aircraftLayer=null,lastAircraftAt=0,lastAircraftKey='',aircraftBusy=false,aircraftCache=[];
const AIRCRAFT_TTL=20*1000;
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
function observer(){
 const name=$('renou-observer-dept')?.value||'Montevideo';
 return {name,coords:DEPTS[name]||DEPTS.Montevideo||[-34.9,-56.19]};
}
const URUGUAY_CENTER=[-32.8,-56.0];
const URUGUAY_BORDER=[
 [-57.625133,-30.216295],[-56.976026,-30.109686],[-55.973245,-30.883076],
 [-55.601510,-30.853879],[-54.572452,-31.494511],[-53.787952,-32.047243],
 [-53.209589,-32.727666],[-53.650544,-33.202004],[-53.373662,-33.768378],
 [-53.806426,-34.396815],[-54.935866,-34.952647],[-55.674090,-34.752659],
 [-56.215297,-34.859836],[-57.139685,-34.430456],[-57.817861,-34.462547],
 [-58.427074,-33.909454],[-58.349611,-33.263189],[-58.132648,-33.040567],
 [-58.142440,-32.044504],[-57.874937,-31.016556],[-57.625133,-30.216295]
];
function pointInUruguay(lat,lon){
 let inside=false;
 for(let i=0,j=URUGUAY_BORDER.length-1;i<URUGUAY_BORDER.length;j=i++){
  const xi=URUGUAY_BORDER[i][0],yi=URUGUAY_BORDER[i][1],xj=URUGUAY_BORDER[j][0],yj=URUGUAY_BORDER[j][1];
  const crosses=((yi>lat)!==(yj>lat))&&(lon<(xj-xi)*(lat-yi)/(yj-yi)+xi);
  if(crosses)inside=!inside;
 }
 return inside;
}
function initAircraftMap(){
 if(!window.L||aircraftMap)return;
 aircraftMap=L.map('renou-aircraft-map',{scrollWheelZoom:false,preferCanvas:true}).setView(URUGUAY_CENTER,6);
 L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',{subdomains:['a','b','c'],maxZoom:13,attribution:'© OpenStreetMap'}).addTo(aircraftMap);
 L.polygon(URUGUAY_BORDER.map(([lon,lat])=>[lat,lon]),{color:'#55c8ff',weight:2,opacity:.8,fill:false,interactive:false}).addTo(aircraftMap);
 aircraftLayer=L.layerGroup().addTo(aircraftMap);
}
function renderAircraft(){
 const list=$('renou-aircraft-list'),count=$('renou-aircraft-count');
 if(aircraftMap)aircraftMap.setView(URUGUAY_CENTER,6);
 if(aircraftLayer)aircraftLayer.clearLayers();
 const national=aircraftCache.filter(a=>Number.isFinite(a.lat)&&Number.isFinite(a.lon)&&pointInUruguay(a.lat,a.lon))
  .filter(a=>a.seen_seconds===null||a.seen_seconds<=120)
  .filter(a=>!a.on_ground)
  .sort((a,b)=>(a.seen_seconds??999)-(b.seen_seconds??999));
 if(count)count.textContent=national.length+' aeronaves detectadas sobre territorio uruguayo · actualización automática cada 20 s';
 national.forEach(a=>{
  if(!aircraftLayer)return;
  const marker=L.circleMarker([a.lat,a.lon],{radius:5,color:'#b8e7ff',weight:1,fillColor:'#39a9ff',fillOpacity:.9});
  const ago=Number.isFinite(a.seen_seconds)?'Última posición: '+Math.round(a.seen_seconds)+' s':'Antigüedad de posición no informada';
  marker.bindPopup('<b>'+esc(a.callsign||a.icao)+'</b><br>'+esc(a.registration||a.aircraft_type||'Identificación parcial')+
   '<br>Altitud: '+(a.altitude_m===null?'--':Math.round(a.altitude_m)+' m')+
   '<br>Velocidad: '+(a.speed_kmh===null?'--':Math.round(a.speed_kmh)+' km/h')+
   '<br>Rumbo: '+(a.heading===null?'--':Math.round(a.heading)+'°')+
   '<br>Posición: '+a.lat.toFixed(4)+', '+a.lon.toFixed(4)+'<br>'+ago);
  marker.addTo(aircraftLayer);
 });
 if(list)list.innerHTML=national.length?national.slice(0,30).map(a=>'<div class="renou-ob-row"><strong>'+esc(a.callsign||a.icao)+'</strong><small>'+
  esc(a.registration||a.aircraft_type||'')+' · '+(a.altitude_m===null?'Alt. --':Math.round(a.altitude_m)+' m')+
  ' · '+(a.speed_kmh===null?'Vel. --':Math.round(a.speed_kmh)+' km/h')+
  ' · '+(a.heading===null?'Rumbo --':Math.round(a.heading)+'°')+
  ' · Posición hace '+(a.seen_seconds===null?'?':Math.round(a.seen_seconds)+' s')+'</small></div>').join(''):
  '<div class="renou-ob-empty">No hay aeronaves con posición ADS-B reciente dentro del territorio uruguayo. Esto no descarta aeronaves sin transpondedor ADS-B o sin cobertura receptora.</div>';
}
async function loadAircraft(force=false){
 if(aircraftBusy)return;
 if(!force&&Date.now()-lastAircraftAt<AIRCRAFT_TTL)return;
 aircraftBusy=true;
 const status=$('renou-aircraft-status'),button=$('renou-aircraft-refresh');
 if(button)button.disabled=true;
 if(status)status.textContent='Actualizando posiciones ADS-B de todo Uruguay…';
 try{
  const endpoint='https://utpgxsierjklrqnexeqt.supabase.co/functions/v1/renou-aircraft';
  const res=await fetch(endpoint,{method:'GET',headers:{Accept:'application/json'},cache:'no-store',mode:'cors'});
  const data=await res.json().catch(()=>({}));
  if(!res.ok)throw new Error(data.error||('Servicio RENOU respondió HTTP '+res.status));
  if(!Array.isArray(data.aircraft))throw new Error('La fuente respondió sin una lista de aeronaves válida.');
  aircraftCache=data.aircraft.map(a=>({
   icao:String(a.icao||''),callsign:String(a.callsign||'').trim(),registration:String(a.registration||''),
   aircraft_type:String(a.aircraft_type||''),lat:Number(a.lat),lon:Number(a.lon),
   altitude_m:Number.isFinite(a.altitude_m)?a.altitude_m:null,
   speed_kmh:Number.isFinite(a.speed_kmh)?a.speed_kmh:null,
   heading:Number.isFinite(a.heading)?a.heading:null,
   seen_seconds:Number.isFinite(a.seen_seconds)?a.seen_seconds:null,
   on_ground:Boolean(a.on_ground)
  })).filter(a=>Number.isFinite(a.lat)&&Number.isFinite(a.lon));
  lastAircraftAt=Date.now();renderAircraft();
  const stamp=data.fetched_at?new Date(data.fetched_at).toLocaleTimeString('es-UY'):'hora no informada';
  const cache=res.headers.get('X-RENOU-Cache')==='HIT'?' · caché reciente':'';
  if(status)status.textContent='Fuente: '+(data.source||'ADS-B')+' · última consulta '+stamp+cache+'. Actualización automática cada 20 segundos.';
 }catch(e){
  if(status)status.textContent='No fue posible actualizar el tráfico aéreo: '+e.message+'. Se volverá a intentar automáticamente.';
 }finally{
  aircraftBusy=false;if(button)button.disabled=false;
 }
}
function skyPositions(date,lat,lon){
 if(!window.Astronomy||typeof Astronomy.Equator!=='function'||typeof Astronomy.Horizon!=='function')
  throw new Error('No se pudo cargar Astronomy Engine desde el CDN.');
 const obs=new Astronomy.Observer(lat,lon,0);
 const bodies=['Sun','Moon','Mercury','Venus','Mars','Jupiter','Saturn'];
 return bodies.map(body=>{
  const eq=Astronomy.Equator(body,date,obs,true,true);
  const hor=Astronomy.Horizon(date,obs,eq.ra,eq.dec,'normal');
  let phase=null;
  if(body==='Moon'){try{phase=Astronomy.Illumination('Moon',date).phase_fraction*100;}catch(_){}}
  return {body,az:((hor.azimuth%360)+360)%360,alt:hor.altitude,phase,method:'Astronomy Engine 2.1.19'};
 });
}
function drawSky(items){
 const c=$('renou-sky-canvas');if(!c)return;
 const w=Math.max(280,c.clientWidth||600),h=Math.max(280,Math.min(420,w*.82)),dpr=window.devicePixelRatio||1;
 c.width=Math.round(w*dpr);c.height=Math.round(h*dpr);c.style.height=h+'px';
 const ctx=c.getContext('2d');ctx.setTransform(dpr,0,0,dpr,0,0);
 const cx=w/2,cy=h/2,r=Math.min(w,h)*.39;
 ctx.clearRect(0,0,w,h);
 ctx.strokeStyle='rgba(57,255,20,.42)';ctx.lineWidth=1;
 [1,.66,.33].forEach(k=>{ctx.beginPath();ctx.arc(cx,cy,r*k,0,Math.PI*2);ctx.stroke();});
 ctx.beginPath();ctx.moveTo(cx-r-12,cy);ctx.lineTo(cx+r+12,cy);ctx.moveTo(cx,cy-r-12);ctx.lineTo(cx,cy+r+12);ctx.stroke();
 ctx.fillStyle='#9ab1c4';ctx.font='11px Inter';ctx.textAlign='center';ctx.textBaseline='middle';
 ctx.fillText('N',cx,cy-r-16);ctx.fillText('E',cx+r+16,cy);ctx.fillText('S',cx,cy+r+16);ctx.fillText('O',cx-r-16,cy);
 const names={Sun:'Sol',Moon:'Luna',Mercury:'Mercurio',Venus:'Venus',Mars:'Marte',Jupiter:'Júpiter',Saturn:'Saturno'};
 items.filter(x=>Number.isFinite(x.alt)&&x.alt>=0).forEach(x=>{
  const az=x.az*Math.PI/180,rr=r*(90-x.alt)/90,px=cx+rr*Math.sin(az),py=cy-rr*Math.cos(az);
  ctx.beginPath();ctx.fillStyle=x.body==='Sun'?'#ffc94d':x.body==='Moon'?'#e7edf4':'#65d8ff';
  ctx.arc(px,py,x.body==='Sun'||x.body==='Moon'?5:3.5,0,Math.PI*2);ctx.fill();
  ctx.fillStyle='#e8f4fd';ctx.font='10px Inter';ctx.textAlign='left';ctx.textBaseline='bottom';
  ctx.fillText(names[x.body]||x.body,px+7,py-4);
 });
 ctx.fillStyle='#8ba3bc';ctx.font='10px Inter';ctx.textAlign='center';ctx.textBaseline='top';
 ctx.fillText('Cenit al centro · horizonte en el círculo · azimut desde el norte',cx,h-13);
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
 if(dept)dept.addEventListener('change',()=>{renderSky();});
 if(weather&&dept)weather.addEventListener('change',()=>{dept.value=weather.value;renderSky();});
 const refresh=$('renou-aircraft-refresh');if(refresh)refresh.addEventListener('click',()=>loadAircraft(true));
 initAircraftMap();renderSky();loadAircraft(true);\n window.setInterval(()=>loadAircraft(),20_000);
 window.addEventListener('resize',()=>{renderSky();if(aircraftMap)aircraftMap.invalidateSize();});
}
window.renouCollectObservationContext=async function(lat,lon,dateText,timeText,hasExactGps,timeCertainty){
 const result={generated_at:new Date().toISOString(),latitude:lat,longitude:lon,location_precision:hasExactGps?'GPS exacto':'Coordenadas aproximadas del departamento',event_date:dateText,event_time:timeText||null,time_certainty:timeCertainty||'no informado',sources:[]},lines=[];
 const when=timeText?new Date(dateText+'T'+timeText+':00-03:00'):null;
 if(timeText&&(!when||!Number.isFinite(when.getTime())))throw new Error('Fecha u hora del evento inválida.');
 const validCoords=lat!==null&&lat!==undefined&&lon!==null&&lon!==undefined&&Number.isFinite(Number(lat))&&Number.isFinite(Number(lon))&&Math.abs(Number(lat))<=90&&Math.abs(Number(lon))<=180;
 lines.push('Precisión de ubicación: '+result.location_precision+'. Precisión horaria declarada: '+result.time_certainty+'.');
 if(window.Astronomy&&validCoords&&when){
  const items=skyPositions(when,Number(lat),Number(lon));
  const names={Sun:'Sol',Moon:'Luna',Mercury:'Mercurio',Venus:'Venus',Mars:'Marte',Jupiter:'Júpiter',Saturn:'Saturno'};
  lines.push('ASTRONOMÍA (cálculo para la fecha y ubicación del evento):');
  items.forEach(x=>lines.push('- '+names[x.body]+': altitud '+x.alt.toFixed(1)+'°, azimut '+x.az.toFixed(1)+'°'+(x.phase!==null?', fase lunar iluminada '+x.phase.toFixed(0)+'%':'')));
  result.astronomy=items;result.sources.push('NOAA solar equations + Astronomy Engine');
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
