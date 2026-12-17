/* RENOU · Rastreador Starlink con OMM + SGP4 */
(function(){
'use strict';
const DATA_URL='data/active-satellites.csv';
const META_URL='data/active-satellites-meta.json';
let categoryFilter='all';
const OBS_FALLBACK={Montevideo:[-34.90,-56.19]};
let records=[],map=null,markers=null,observerName='Montevideo',timer=null,busy=false,lastMeta=null,latestARPositions=[];
const $=id=>document.getElementById(id);
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
function parseCSV(text){
 const rows=[];let row=[],field='',quoted=false;
 for(let i=0;i<text.length;i++){
  const c=text[i];
  if(quoted){if(c==='"'&&text[i+1]==='"'){field+='"';i++;}else if(c==='"')quoted=false;else field+=c;}
  else if(c==='"')quoted=true;
  else if(c===','){row.push(field);field='';}
  else if(c==='\n'){row.push(field);if(row.some(v=>v!==''))rows.push(row);row=[];field='';}
  else if(c!=='\r')field+=c;
 }
 if(field!==''||row.length){row.push(field);rows.push(row);}
 if(rows.length<2)throw new Error('El archivo orbital está vacío o incompleto.');
 const headers=rows.shift().map(x=>x.trim());
 return rows.map(values=>{const o={};headers.forEach((h,i)=>o[h]=(values[i]??'').trim());return o;});
}
function num(o,k,d=0){const v=Number(o[k]);return Number.isFinite(v)?v:d;}
function initMap(){
 if(!window.L||map)return;
 map=L.map('renou-sat-map',{scrollWheelZoom:false,preferCanvas:true}).setView([-32.7,-56.0],5);
 L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',{subdomains:['a','b','c'],maxZoom:19,attribution:'© <a href="https://www.openstreetmap.org/copyright" target="_blank" rel="noopener noreferrer">OpenStreetMap</a> contributors'}).addTo(map);
 markers=L.layerGroup().addTo(map);
 const mapEl=$('renou-sat-map');
 if(mapEl&&'ResizeObserver' in window){const ro=new ResizeObserver(()=>{if(map&&mapEl.clientWidth>0)map.invalidateSize({pan:false});});ro.observe(mapEl);}
 window.addEventListener('resize',()=>{if(map&&mapEl&&mapEl.clientWidth>0)map.invalidateSize({pan:false});},{passive:true});
 requestAnimationFrame(()=>map.invalidateSize({pan:false}));
 const legendBox=document.getElementById('renou-sat-legend');
 if(legendBox)legendBox.innerHTML='<strong>LEYENDA:</strong>'+[
  ['#ffcf40','ISS y estaciones'],['#39FF14','Starlink'],['#c484f7','Científicos / meteo'],['#55b8ff','Otros satélites']
 ].map(([c,t])=>'<span><i style="background:'+c+';box-shadow:0 0 5px '+c+'"></i>'+t+'</span>').join('');
}
function observerCoords(){
 const arGps=window.renouARState&&window.renouARState.gps;
 if(arGps&&Number.isFinite(arGps.lat)&&Number.isFinite(arGps.lon))return [arGps.lat,arGps.lon];
 const gps=window.renouLocatorState&&window.renouLocatorState.gps;
 if(gps&&Number.isFinite(gps.lat)&&Number.isFinite(gps.lon))return [gps.lat,gps.lon];
 const known=typeof DEPTO_COORDS!=='undefined'?DEPTO_COORDS:OBS_FALLBACK;
 return known[observerName]||known.Montevideo||[-34.90,-56.19];
}
function makeSatrec(o){
 const omm={
  OBJECT_NAME:o.OBJECT_NAME||'STARLINK',
  OBJECT_ID:o.OBJECT_ID||'',
  EPOCH:(/[zZ]|[+-]\d{2}:?\d{2}$/.test(o.EPOCH)?o.EPOCH:o.EPOCH+'Z'),
  MEAN_MOTION:num(o,'MEAN_MOTION'),
  ECCENTRICITY:num(o,'ECCENTRICITY'),
  INCLINATION:num(o,'INCLINATION'),
  RA_OF_ASC_NODE:num(o,'RA_OF_ASC_NODE'),
  ARG_OF_PERICENTER:num(o,'ARG_OF_PERICENTER'),
  MEAN_ANOMALY:num(o,'MEAN_ANOMALY'),
  EPHEMERIS_TYPE:num(o,'EPHEMERIS_TYPE'),
  CLASSIFICATION_TYPE:o.CLASSIFICATION_TYPE||'U',
  NORAD_CAT_ID:num(o,'NORAD_CAT_ID'),
  ELEMENT_SET_NO:num(o,'ELEMENT_SET_NO'),
  REV_AT_EPOCH:num(o,'REV_AT_EPOCH'),
  BSTAR:num(o,'BSTAR'),
  MEAN_MOTION_DOT:num(o,'MEAN_MOTION_DOT'),
  MEAN_MOTION_DDOT:num(o,'MEAN_MOTION_DDOT')
 };
 try{return window.satellite.json2satrec(omm);}catch(_){return null;}
}
async function loadData(){
 const status=$('renou-sat-status');
 if(status)status.textContent='Cargando elementos orbitales y motor SGP4…';
 const response=await fetch(DATA_URL+'?v='+Date.now(),{cache:'no-store'});
 if(!response.ok)throw new Error('No está disponible la última descarga orbital (HTTP '+response.status+').');
 const csv=await response.text(),raw=parseCSV(csv);
 const next=[];
 for(const o of raw){
  if(!o.EPOCH||!Number(o.MEAN_MOTION)||!Number(o.NORAD_CAT_ID))continue;
  const name=o.OBJECT_NAME||'SATÉLITE ACTIVO',id=String(o.NORAD_CAT_ID);
  const upper=name.toUpperCase();
  const category=(id==='25544'||/\bISS\b|ZARYA|TIANGONG|TIANHE|WENTIAN|MENGTIAN|\bCSS\b/i.test(name))?'stations':(/^STARLINK/i.test(name)?'starlink':(/NOAA|GOES|METOP|METEOR|SUOMI|JPSS|AQUA|TERRA|SENTINEL|LANDSAT|ENVISAT|SMAP|SMOS|OCEANSAT|FENGYUN|HIMAWARI|INSAT|COSMO|RADARSAT|EARTHCARE|PACE|SWOT|CALIPSO|CLOUDSAT/i.test(upper)?'science':'other'));
  const satrec=makeSatrec(o);if(satrec)next.push({name,id,category,epoch:o.EPOCH,satrec});
 }
 if(next.length<100)throw new Error('El catálogo de satélites activos no superó la validación mínima.');
 if(!next.some(r=>r.category==='stations'&&r.id==='25544'))throw new Error('El catálogo recibido no incluye la ISS (NORAD 25544).');
 records=next;
 try{const m=await fetch(META_URL+'?v='+Date.now(),{cache:'no-store'});if(m.ok)lastMeta=await m.json();}catch(_){}
 if(status)status.textContent='Catálogo activo cargado: '+records.length.toLocaleString('es-UY')+' objetos · Starlink '+records.filter(r=>r.category==='starlink').length.toLocaleString('es-UY')+' · ISS '+records.filter(r=>r.category==='stations').length+'. Calculando posiciones…';
}
function calculate(observerOverride=null,minimumElevation=10){
 if(!records.length)return {visible:[],regional:[],ok:0,failed:0,firstError:''};
 if(!window.satellite)throw new Error('No se cargó el motor orbital SGP4.');
 const sat=window.satellite,coords=Array.isArray(observerOverride)?observerOverride:observerCoords(),lat=coords[0],lon=coords[1],now=new Date(),gmst=sat.gstime(now);
 const observerGd={latitude:sat.degreesToRadians(lat),longitude:sat.degreesToRadians(lon),height:0};
 const visible=[],regional=[],aboveHorizon=[];let ok=0,failed=0,firstError='';
 const sun=sat.sunPos(sat.jday(now));
 const sunEciKm={x:sun.rsun.x*149597870.7,y:sun.rsun.y*149597870.7,z:sun.rsun.z*149597870.7};
 const sunEcf=sat.eciToEcf(sunEciKm,gmst);
 const sunElevation=sat.radiansToDegrees(sat.ecfToLookAngles(observerGd,sunEcf).elevation);
 const observerDark=sunElevation<=-6;
 for(const r of records){
  try{
   const pv=sat.propagate(r.satrec,now);
   if(!pv||!pv.position||!pv.velocity){failed++;if(!firstError)firstError='propagate devolvió posición nula (error '+(r.satrec.error??'sin código')+')';continue;}
   ok++;
   const ecf=sat.eciToEcf(pv.position,gmst);
   const look=sat.ecfToLookAngles(observerGd,ecf);
   const elevation=sat.radiansToDegrees(look.elevation);
   const geo=sat.eciToGeodetic(pv.position,gmst);
   const shadow=sat.shadowFraction(sun.rsun,pv.position);
   const sunlit=Number.isFinite(shadow)&&shadow<0.5;
   const satItem={name:r.name,id:r.id,category:r.category,lat:sat.radiansToDegrees(geo.latitude),lon:sat.radiansToDegrees(geo.longitude),height:geo.height,az:sat.radiansToDegrees(look.azimuth),el:elevation,speed:Math.sqrt(pv.velocity.x**2+pv.velocity.y**2+pv.velocity.z**2),sunlit,eyeCandidate:sunlit&&observerDark&&elevation>=10};
   if(Number.isFinite(satItem.lat)&&Number.isFinite(satItem.lon)&&satItem.lat>=-42&&satItem.lat<=-24&&satItem.lon>=-66&&satItem.lon<=-47)regional.push(satItem);
   if(Number.isFinite(elevation)&&elevation>=0)aboveHorizon.push(satItem);
   if(Number.isFinite(elevation)&&elevation>=minimumElevation)visible.push(satItem);
  }catch(e){failed++;if(!firstError)firstError=e&&e.message?e.message:String(e);}
 }
 return {visible:visible.sort((a,b)=>b.el-a.el),aboveHorizon:aboveHorizon.sort((a,b)=>b.el-a.el),regional:regional.sort((a,b)=>b.el-a.el),ok,failed,firstError,sunElevation,observerDark};
}
function render(){
 const result=calculate(),allVisible=result.visible,allRegional=result.regional;
 latestARPositions=result.aboveHorizon||[];
 const matches=s=>categoryFilter==='all'||(categoryFilter==='naked_eye'?s.eyeCandidate:(categoryFilter==='stations'?s.category==='stations':s.category===categoryFilter));
 const visible=allVisible.filter(matches);
 const regional=allRegional.filter(matches);
 const count=$('renou-sat-count'),countLabel=$('renou-sat-count-label'),total=$('renou-sat-total'),stamp=$('renou-sat-now'),list=$('renou-sat-list'),status=$('renou-sat-status');
 if(countLabel)countLabel.textContent=categoryFilter==='naked_eye'?'Condiciones favorables estimadas':(categoryFilter==='all'?'Satélites sobre 10° de elevación':'Satélites del filtro sobre 10°');
 if(count)count.textContent=visible.length.toLocaleString('es-UY');
 if(total)total.textContent=records.length.toLocaleString('es-UY');
 if(stamp)stamp.textContent=new Date().toLocaleTimeString('es-UY',{hour:'2-digit',minute:'2-digit',second:'2-digit'});
 if(markers){
  markers.clearLayers();
  regional.slice(0,500).forEach(s=>{
   const markerColor=s.category==='stations'?'#ffcf40':(s.category==='starlink'?'#39FF14':(s.category==='science'?'#c484f7':'#55b8ff'));
   const satelliteSvg='<svg xmlns="http://www.w3.org/2000/svg" width="34" height="34" viewBox="0 0 34 34" aria-hidden="true"><g transform="rotate(-35 17 17)"><rect x="12" y="12" width="10" height="10" rx="2" fill="'+markerColor+'" stroke="#071827" stroke-width="1.2"/><path d="M2 12h8v10H2zM24 12h8v10h-8z" fill="'+markerColor+'" stroke="#071827" stroke-width="1.2"/><path d="M17 7v5m0 10v5M14 7h6M14 27h6" stroke="#eaf6ff" stroke-width="1.5" stroke-linecap="round"/><path d="M15 15l4 4m0-4l-4 4" stroke="#071827" stroke-width="1" opacity=".75"/></g></svg>';
   const icon=L.divIcon({html:satelliteSvg,className:'renou-sat-satellite-icon',iconSize:[34,34],iconAnchor:[17,17]});
   const marker=L.marker([s.lat,s.lon],{icon,keyboard:true,title:s.name+' · '+(s.category==='stations'?'ISS / estación':s.category==='starlink'?'Starlink':s.category==='science'?'Científico / meteorológico':'Otro satélite')});
   marker.bindPopup('<strong>'+esc(s.name)+'</strong><br>NORAD: '+esc(s.id)+'<br>Altitud: '+s.height.toFixed(1)+' km<br>Elevación desde '+esc(observerName)+': '+s.el.toFixed(1)+'°<br>'+ (s.eyeCandidate?'Condiciones geométricas favorables para observación':'Iluminación u oscuridad no favorables'));
   marker.addTo(markers);
  });
 }
 if(list){
  if(regional.length)list.innerHTML=regional.slice(0,40).map(s=>'<div class="renou-sat-row"><div><strong>'+esc(s.category==='stations'?(s.id==='25544'?'★ ESTACIÓN ESPACIAL INTERNACIONAL · ISS':s.name):s.name)+'</strong><small>NORAD '+esc(s.id)+' · '+(s.category==='starlink'?'Starlink':(s.category==='stations'?'Estación espacial':(s.category==='science'?'Científico / meteorológico':'Satélite activo'))) +' · Alt. '+s.height.toFixed(0)+' km<br>Az. '+s.az.toFixed(0)+'° · Vel. '+s.speed.toFixed(2)+' km/s</small></div><div class="renou-sat-elev">'+s.el.toFixed(1)+'°<small style="display:block;font:400 9px Inter,sans-serif;color:#91aabd">'+(s.eyeCandidate?'condiciones favorables':(s.el>=10?'sobre horizonte':'bajo horizonte'))+'</small></div></div>').join('');
  else list.innerHTML='<div class="renou-sat-empty">No hay satélites de esta categoría dentro de la región cartográfica en este instante. El catálogo sigue activo.</div>';
 }
 const downloaded=lastMeta&&lastMeta.downloaded_at?new Date(lastMeta.downloaded_at).toLocaleString('es-UY',{dateStyle:'short',timeStyle:'short',timeZone:'UTC'}):'fecha no disponible';
 if(status){
  if(!result.ok)status.textContent='Error de propagación SGP4: 0/'+records.length+' posiciones válidas. '+(result.firstError||'Verificá la carga de elementos orbitales.');
  else status.textContent='SGP4: '+result.ok.toLocaleString('es-UY')+' posiciones calculadas · '+visible.length+(categoryFilter==='naked_eye'?' con condiciones geométricas favorables':' sobre 10° desde '+observerName)+' · Sol a '+result.sunElevation.toFixed(1)+'° ('+(result.observerDark?'oscuridad suficiente':'cielo aún iluminado')+') · '+allRegional.length+' en región Uruguay ('+regional.length+' en filtro actual) · Starlink '+records.filter(r=>r.category==='starlink').length.toLocaleString('es-UY')+' · estaciones '+records.filter(r=>r.category==='stations').length+' · catálogo actualizado '+downloaded+' UTC'+(result.failed?' · '+result.failed+' sin propagar':'')+'.';
 }
}
async function refresh(){
 if(busy)return;busy=true;
 const btn=$('renou-sat-refresh');if(btn)btn.disabled=true;
 try{if(!window.satellite)throw new Error('No se cargó el motor SGP4. Revisá la conexión con el CDN y volvé a intentar.');if(!records.length)await loadData();render();}
 catch(e){console.error('RENOU satélites:',e);const status=$('renou-sat-status');if(status)status.textContent=e.message||'No se pudo calcular la posición de los satélites.';const list=$('renou-sat-list');if(list)list.innerHTML='<div class="renou-sat-empty">No fue posible cargar el catálogo orbital de satélites activos. Se volverá a intentar al actualizar manualmente.</div>';}
 finally{busy=false;if(btn)btn.disabled=false;}
}
function init(){
 const root=$('renou-satellites');if(!root||root.dataset.ready==='1')return;
 root.dataset.ready='1';
 const select=$('renou-sat-dept');
 const depts=Object.keys(typeof DEPTO_COORDS!=='undefined'?DEPTO_COORDS:OBS_FALLBACK).sort((a,b)=>a.localeCompare(b,'es'));
 if(select){select.innerHTML=depts.map(d=>'<option value="'+esc(d)+'"'+(d==='Montevideo'?' selected':'')+'>'+esc(d)+'</option>').join('');select.addEventListener('change',()=>{observerName=select.value;render();});}
 initMap();
 const filter=$('renou-sat-filter');if(filter)filter.addEventListener('change',()=>{categoryFilter=filter.value;render();});
 const btn=$('renou-sat-refresh');if(btn)btn.addEventListener('click',refresh);
 refresh();
 timer=window.setInterval(()=>{if(document.visibilityState==='visible'){try{render();}catch(e){const status=$('renou-sat-status');if(status)status.textContent=e.message||'Error al calcular órbitas.';}}},3000);
}
window.renouARGetSatellites=function(){return latestARPositions;};
window.addEventListener('load',init,{once:true});
})();
