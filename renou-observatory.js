/* RENOU · Observatorio complementario: ADS-B + carta celeste + contexto histórico */
(function(){
'use strict';
const $=id=>document.getElementById(id);
const DEPTS=typeof DEPTO_COORDS!=='undefined'?DEPTO_COORDS:{};
let aircraftMap=null,aircraftLayer=null,lastAircraftAt=0,lastAircraftKey='',aircraftBusy=false,aircraftCache=[];
const AIRCRAFT_TTL=3*1000;
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
function observer(){
 const name=$('renou-observer-dept')?.value||'Montevideo';
 return {name,coords:DEPTS[name]||DEPTS.Montevideo||[-34.9,-56.19]};
}
const URUGUAY_CENTER=[-32.8,-56.0];
const URUGUAY_BORDER=[[-57.602793,-30.190517],[-57.586842,-30.204047],[-57.567463,-30.256343],[-57.535992,-30.27443],[-57.510981,-30.276704],[-57.467211,-30.269883],[-57.44313,-30.269469],[-57.429797,-30.275464],[-57.414811,-30.295721],[-57.399257,-30.299131],[-57.389386,-30.294894],[-57.366597,-30.277221],[-57.353833,-30.27195],[-57.334299,-30.272673],[-57.310993,-30.288279],[-57.296472,-30.293344],[-57.288617,-30.29076],[-57.276215,-30.277737],[-57.270376,-30.275154],[-57.262469,-30.278668],[-57.245054,-30.293344],[-57.212601,-30.287349],[-57.183714,-30.267505],[-57.163819,-30.23929],[-57.158341,-30.207871],[-57.150848,-30.182343],[-57.129557,-30.149993],[-57.102272,-30.121158],[-57.077106,-30.106068],[-57.067235,-30.106792],[-57.048529,-30.114543],[-57.037883,-30.114647],[-57.01127,-30.103484],[-56.97458,-30.09749],[-56.954529,-30.09687],[-56.906367,-30.108549],[-56.869211,-30.102968],[-56.831281,-30.102037],[-56.795159,-30.123845],[-56.766995,-30.161362],[-56.704777,-30.198362],[-56.673745,-30.211281],[-56.656821,-30.221307],[-56.641783,-30.233916],[-56.632585,-30.247455],[-56.629278,-30.267712],[-56.63243,-30.278151],[-56.631345,-30.284662],[-56.615403,-30.293344],[-56.585818,-30.296548],[-56.575017,-30.302439],[-56.560781,-30.320525],[-56.523754,-30.357319],[-56.494557,-30.379333],[-56.441279,-30.408789],[-56.424639,-30.423568],[-56.400454,-30.458915],[-56.385985,-30.475761],[-56.372601,-30.48589],[-56.326531,-30.508318],[-56.267956,-30.551106],[-56.23509,-30.565368],[-56.215091,-30.581905],[-56.183517,-30.614564],[-56.170804,-30.645777],[-56.131685,-30.671925],[-56.091894,-30.736107],[-56.076857,-30.752334],[-56.011357,-30.798222],[-55.995311,-30.825818],[-55.988955,-30.85579],[-55.993864,-30.885452],[-56.011357,-30.912634],[-56.015517,-30.934338],[-56.016344,-30.999864],[-56.02239,-31.045546],[-56.022183,-31.067147],[-56.011357,-31.082133],[-55.985157,-31.078825],[-55.919347,-31.082443],[-55.888186,-31.076965],[-55.854596,-31.074588],[-55.846586,-31.069317],[-55.832479,-31.051747],[-55.778141,-31.020431],[-55.763594,-31.008442],[-55.755507,-30.992939],[-55.744887,-30.958626],[-55.731891,-30.945397],[-55.712745,-30.943433],[-55.665822,-30.949324],[-55.652748,-30.938989],[-55.651069,-30.919972],[-55.654583,-30.878734],[-55.649673,-30.860958],[-55.634041,-30.847625],[-55.612906,-30.843388],[-55.591873,-30.848348],[-55.563865,-30.87646],[-55.527484,-30.894547],[-55.51131,-30.906123],[-55.489089,-30.929687],[-55.44258,-30.965551],[-55.368579,-31.037381],[-55.353852,-31.056294],[-55.348426,-31.072728],[-55.344963,-31.108488],[-55.338039,-31.125644],[-55.326928,-31.134946],[-55.2937,-31.153653],[-55.282228,-31.169052],[-55.268741,-31.2106],[-55.259981,-31.228687],[-55.244349,-31.244603],[-55.227554,-31.253492],[-55.18828,-31.266514],[-55.169625,-31.276436],[-55.122238,-31.31354],[-55.102446,-31.324288],[-55.087253,-31.326769],[-55.074256,-31.320568],[-55.061105,-31.304858],[-55.042346,-31.272612],[-55.029375,-31.268788],[-55.011495,-31.287805],[-54.995346,-31.311783],[-54.969637,-31.340825],[-54.940802,-31.36563],[-54.900288,-31.382063],[-54.863365,-31.417616],[-54.849903,-31.425057],[-54.819776,-31.435289],[-54.654127,-31.455753],[-54.619685,-31.45565],[-54.604543,-31.459784],[-54.591521,-31.471049],[-54.573848,-31.502469],[-54.562375,-31.515905],[-54.509665,-31.552285],[-54.495041,-31.565617],[-54.483155,-31.583911],[-54.47897,-31.601481],[-54.477368,-31.642098],[-54.463725,-31.671864],[-54.436492,-31.694292],[-54.403677,-31.714652],[-54.373498,-31.73894],[-54.342957,-31.769326],[-54.274228,-31.823379],[-54.218779,-31.856659],[-54.169583,-31.895933],[-54.146277,-31.909886],[-54.135063,-31.908956],[-54.107313,-31.883944],[-54.088451,-31.878156],[-54.068814,-31.879913],[-54.049745,-31.887148],[-54.03264,-31.898104],[-54.017706,-31.919601],[-54.008714,-31.926526],[-53.948769,-31.936964],[-53.934352,-31.942545],[-53.905826,-31.959288],[-53.894148,-31.97014],[-53.881435,-32.00125],[-53.858077,-32.021197],[-53.83043,-32.036441],[-53.771829,-32.047087],[-53.757308,-32.055045],[-53.751366,-32.068791],[-53.750022,-32.104034],[-53.721445,-32.162428],[-53.670595,-32.226404],[-53.658555,-32.254309],[-53.651837,-32.288312],[-53.648684,-32.338645],[-53.643879,-32.355595],[-53.634783,-32.368721],[-53.609307,-32.387841],[-53.58197,-32.425772],[-53.5613,-32.449543],[-53.537632,-32.470213],[-53.474638,-32.508247],[-53.415624,-32.564161],[-53.35909,-32.580284],[-53.316043,-32.602712],[-53.299093,-32.607156],[-53.266899,-32.607363],[-53.233723,-32.624622],[-53.201477,-32.637232],[-53.186129,-32.64674],[-53.119776,-32.707408],[-53.110836,-32.722394],[-53.11404,-32.740584],[-53.126856,-32.754847],[-53.163081,-32.778722],[-53.203854,-32.82244],[-53.270826,-32.863781],[-53.298835,-32.889102],[-53.307,-32.907189],[-53.309584,-32.944396],[-53.316302,-32.96269],[-53.327309,-32.973645],[-53.44911,-33.042065],[-53.48332,-33.067283],[-53.511639,-33.099426],[-53.536857,-33.170842],[-53.536133,-33.244636],[-53.514016,-33.394911],[-53.536805,-33.559863],[-53.539647,-33.649263],[-53.511535,-33.690294],[-53.456707,-33.687503],[-53.440428,-33.697115],[-53.423634,-33.731015],[-53.411283,-33.74228],[-53.379095,-33.740676],[-53.414784,-33.764418],[-53.450917,-33.801528],[-53.473053,-33.834568],[-53.485585,-33.869317],[-53.505523,-33.952325],[-53.524648,-34.002374],[-53.529937,-34.04811],[-53.539459,-34.062433],[-53.574452,-34.082696],[-53.591217,-34.095473],[-53.639963,-34.147638],[-53.693593,-34.181736],[-53.711008,-34.198826],[-53.746653,-34.25742],[-53.755971,-34.267673],[-53.779897,-34.336033],[-53.763661,-34.372491],[-53.764882,-34.390395],[-53.805776,-34.400974],[-53.898305,-34.443943],[-53.972239,-34.487237],[-54.124623,-34.610447],[-54.13679,-34.623956],[-54.14094,-34.641046],[-54.140492,-34.656427],[-54.145904,-34.667576],[-54.236806,-34.684503],[-54.259674,-34.685968],[-54.249501,-34.670994],[-54.23233,-34.658136],[-54.245676,-34.646905],[-54.252838,-34.630792],[-54.25121,-34.618341],[-54.238596,-34.589776],[-54.253285,-34.577569],[-54.280344,-34.567966],[-54.308949,-34.562188],[-54.328603,-34.561782],[-54.317372,-34.568617],[-54.280141,-34.582289],[-54.288157,-34.594822],[-54.304433,-34.608575],[-54.32311,-34.619399],[-54.33849,-34.623956],[-54.344635,-34.630629],[-54.344797,-34.64422],[-54.337392,-34.654718],[-54.321156,-34.65252],[-54.322581,-34.644708],[-54.307688,-34.647393],[-54.289215,-34.660252],[-54.280141,-34.682306],[-54.288075,-34.695001],[-54.306467,-34.707696],[-54.542063,-34.811782],[-54.604156,-34.82643],[-54.636464,-34.84881],[-54.65689,-34.856622],[-54.699452,-34.867446],[-54.872711,-34.936212],[-54.893707,-34.939223],[-54.913726,-34.945245],[-54.93932,-34.969903],[-54.958608,-34.973403],[-54.951772,-34.952895],[-54.962229,-34.93963],[-54.975738,-34.928481],[-54.99356,-34.920994],[-55.03307,-34.916762],[-55.035471,-34.912856],[-55.034535,-34.906508],[-55.041127,-34.897638],[-55.060374,-34.887791],[-55.082143,-34.883966],[-55.129791,-34.885919],[-55.22175,-34.903741],[-55.260243,-34.897638],[-55.286488,-34.876235],[-55.338287,-34.81878],[-55.376943,-34.801446],[-55.468204,-34.795402],[-55.509636,-34.799065],[-55.561173,-34.787834],[-55.601794,-34.772415],[-55.646731,-34.7811],[-55.693448,-34.764741],[-55.756503,-34.782666],[-55.792051,-34.774134],[-55.889101,-34.803475],[-56.004052,-34.869102],[-56.069634,-34.901003],[-56.105198,-34.898416],[-56.135633,-34.912829],[-56.149892,-34.920343],[-56.156088,-34.941188],[-56.17729,-34.916325],[-56.213002,-34.907693],[-56.204661,-34.898696],[-56.203455,-34.887503],[-56.214589,-34.879588],[-56.230551,-34.87775],[-56.236508,-34.892884],[-56.256337,-34.906183],[-56.287976,-34.903489],[-56.311269,-34.906183],[-56.342763,-34.883966],[-56.402943,-34.85475],[-56.418446,-34.843032],[-56.420766,-34.82822],[-56.386848,-34.80187],[-56.361282,-34.796636],[-56.37612,-34.782729],[-56.448432,-34.758272],[-56.485088,-34.75355],[-56.520444,-34.754821],[-56.5419,-34.767022],[-56.558013,-34.765069],[-56.646362,-34.722642],[-56.713544,-34.707037],[-56.795289,-34.698492],[-56.873891,-34.67018],[-56.890696,-34.660089],[-56.904164,-34.635512],[-56.919749,-34.623224],[-56.95287,-34.603448],[-56.997417,-34.564069],[-57.042717,-34.538125],[-57.057425,-34.527127],[-57.055898,-34.513442],[-57.062408,-34.506524],[-57.08316,-34.493585],[-57.101959,-34.475844],[-57.120025,-34.462986],[-57.151964,-34.450932],[-57.203198,-34.442073],[-57.292158,-34.440333],[-57.346942,-34.443459],[-57.3652,-34.43044],[-57.411428,-34.431506],[-57.436974,-34.444576],[-57.44913,-34.431538],[-57.474663,-34.429541],[-57.537914,-34.453614],[-57.569475,-34.426504],[-57.594997,-34.425473],[-57.624177,-34.430452],[-57.7203,-34.463373],[-57.738535,-34.461318],[-57.764115,-34.474295],[-57.793302,-34.472197],[-57.82251,-34.475109],[-57.855354,-34.470967],[-57.845585,-34.462979],[-57.854048,-34.447882],[-57.882019,-34.440724],[-57.90019,-34.416525],[-57.8976,-34.376339],[-57.92276,-34.353692],[-57.942738,-34.326267],[-58.016916,-34.253106],[-58.049794,-34.240004],[-58.061391,-34.224705],[-58.076975,-34.19199],[-58.094594,-34.17783],[-58.119374,-34.169203],[-58.196197,-34.159438],[-58.20873,-34.147638],[-58.220326,-34.11004],[-58.231842,-34.0888],[-58.316518,-33.986505],[-58.334828,-33.973321],[-58.372426,-33.95436],[-58.388824,-33.942071],[-58.402699,-33.922784],[-58.410024,-33.902276],[-58.434641,-33.784926],[-58.439361,-33.6985],[-58.425771,-33.612888],[-58.438344,-33.551446],[-58.433217,-33.527765],[-58.419586,-33.508233],[-58.385365,-33.47031],[-58.37857,-33.448663],[-58.384877,-33.429132],[-58.412587,-33.409601],[-58.418935,-33.389907],[-58.412587,-33.371677],[-58.397206,-33.355645],[-58.361195,-33.325779],[-58.350738,-33.305759],[-58.349233,-33.28281],[-58.366038,-33.196059],[-58.366933,-33.153741],[-58.351389,-33.121677],[-58.310292,-33.108819],[-58.217356,-33.113539],[-58.174428,-33.110447],[-58.137766,-33.095147],[-58.100168,-33.065606],[-58.08373,-33.04754],[-58.076975,-33.030694],[-58.075307,-33.007501],[-58.070668,-32.989516],[-58.055816,-32.951837],[-58.048492,-32.911716],[-58.057118,-32.881768],[-58.077219,-32.857843],[-58.120473,-32.819268],[-58.130767,-32.802667],[-58.136138,-32.784356],[-58.137766,-32.763442],[-58.135854,-32.718357],[-58.137685,-32.695571],[-58.145172,-32.678155],[-58.137766,-32.670668],[-58.14623,-32.644952],[-58.157216,-32.575128],[-58.169097,-32.560805],[-58.177113,-32.545017],[-58.197418,-32.469822],[-58.199724,-32.444789],[-58.189958,-32.433936],[-58.164946,-32.389495],[-58.101591,-32.31136],[-58.096527,-32.280974],[-58.106914,-32.251829],[-58.17523,-32.174107],[-58.186547,-32.15292],[-58.180863,-32.132456],[-58.158797,-32.101554],[-58.148306,-32.0629],[-58.145309,-32.01789],[-58.14903,-31.975205],[-58.158797,-31.943889],[-58.190319,-31.913296],[-58.202618,-31.893143],[-58.196004,-31.872575],[-58.168615,-31.846014],[-58.152854,-31.835988],[-58.13084,-31.827824],[-58.083453,-31.819762],[-58.059268,-31.811494],[-58.048881,-31.797128],[-57.988626,-31.642822],[-57.979583,-31.598794],[-57.986818,-31.554145],[-58.013328,-31.52562],[-58.050793,-31.500815],[-58.075236,-31.475184],[-58.062575,-31.444281],[-58.043558,-31.430639],[-58.005938,-31.411001],[-57.990228,-31.399323],[-57.980513,-31.380512],[-57.975552,-31.33514],[-57.966354,-31.314573],[-57.935606,-31.290285],[-57.914832,-31.252458],[-57.905117,-31.240986],[-57.905014,-31.215044],[-57.911732,-31.170603],[-57.899019,-31.126471],[-57.87375,-31.093088],[-57.855249,-31.058982],[-57.863311,-31.012266],[-57.905479,-30.958833],[-57.911732,-30.947361],[-57.90398,-30.929687],[-57.885325,-30.918835],[-57.842795,-30.909223],[-57.819644,-30.9116],[-57.807242,-30.90757],[-57.796132,-30.868399],[-57.796028,-30.816206],[-57.801868,-30.773314],[-57.817887,-30.712026],[-57.826207,-30.689702],[-57.848531,-30.647947],[-57.863311,-30.62862],[-57.88579,-30.589863],[-57.889769,-30.550796],[-57.877109,-30.514829],[-57.849617,-30.48527],[-57.652729,-30.329104],[-57.631077,-30.297064],[-57.623739,-30.2581],[-57.63795,-30.215105],[-57.642466,-30.193092],[-57.602793,-30.190517]];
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
 aircraftMap=L.map('renou-aircraft-map',{scrollWheelZoom:false,preferCanvas:true}).setView(URUGUAY_CENTER,5);
 L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',{subdomains:['a','b','c'],maxZoom:13,attribution:'© OpenStreetMap'}).addTo(aircraftMap);
 L.polygon(URUGUAY_BORDER.map(([lon,lat])=>[lat,lon]),{color:'#55c8ff',weight:2,opacity:.8,fill:false,interactive:false}).addTo(aircraftMap);
 aircraftLayer=L.layerGroup().addTo(aircraftMap);
 const legend=L.control({position:'bottomleft'});
 legend.onAdd=function(){
  const box=L.DomUtil.create('div','renou-map-legend-aircraft');
  box.innerHTML='<strong style="display:block;margin-bottom:6px;color:#fff;font-size:11px">CLASIFICACIÓN DE AERONAVES</strong>'+
   '<div style="display:flex;flex-wrap:wrap;gap:6px 12px">'+[
    ['#38bdf8','Comercial'],['#4ade80','Privada / liviana'],['#fb923c','Carga'],
    ['#f87171','Militar'],['#c084fc','Helicóptero'],['#facc15','Sin clasificar']
   ].map(([c,t])=>'<span style="display:inline-flex;align-items:center;gap:5px;white-space:nowrap"><i style="display:inline-block;width:10px;height:10px;border-radius:50%;background:'+c+';box-shadow:0 0 5px '+c+'"></i>'+t+'</span>').join('')+'</div>';
  box.style.cssText='background:rgba(4,17,30,.94);color:#eaf4fb;padding:8px 10px;border:1px solid rgba(130,190,220,.55);border-radius:7px;box-shadow:0 2px 10px #0009;font:10px/1.4 Arial,sans-serif;max-width:280px';
  L.DomEvent.disableClickPropagation(box);return box;
 };
 legend.addTo(aircraftMap);
}
function aircraftVisual(a){
 const type=String(a.aircraft_type||'').toUpperCase();
 const callsign=String(a.callsign||'').toUpperCase();
 if(/HELI|ROTOR|H[0-9A-Z]{2,3}/.test(type))return {color:'#c084fc',label:'Helicóptero'};
 if(/MIL|F-\d|A-\d|C-130|T-\d/.test(type)||/^(FAU|FAD|ARM)/.test(callsign))return {color:'#f87171',label:'Militar'};
 if(/CARGO|FREIGHT|B77L|B763F|A306|A332F|A333F/.test(type)||/^(FDX|UPS|GTI|ABR|CLX|DHK)/.test(callsign))return {color:'#fb923c',label:'Carga'};
 if(/B7|A3|E[17]|CRJ|MD-|DC-|AT[47] /.test(type)||/^(UAL|AAL|DAL|AMX|ARG|AVA|CMP|LAN|TAM|JBU|IBE|AZU|GLO|SKR)/.test(callsign))return {color:'#38bdf8',label:'Comercial'};
 if(/C[12]?[0-9]{2}|PA[0-9]{2}|BE[0-9]{2}|SR[0-9]{2}|DA[0-9]{2}/.test(type))return {color:'#4ade80',label:'Privada / liviana'};
 return {color:'#facc15',label:'Sin clasificar'};
}
function renderAircraft(){
 const list=$('renou-aircraft-list'),count=$('renou-aircraft-count');
 if(aircraftMap)aircraftMap.setView(URUGUAY_CENTER,5);
 if(aircraftLayer)aircraftLayer.clearLayers();
 const visible=aircraftCache.filter(a=>Number.isFinite(a.lat)&&Number.isFinite(a.lon))
  .filter(a=>a.seen_seconds===null||a.seen_seconds<=300)
  .filter(a=>!a.on_ground)
  .sort((a,b)=>(a.seen_seconds??999)-(b.seen_seconds??999));
 const nationalCount=visible.filter(a=>pointInUruguay(a.lat,a.lon)).length;
 const regionalCount=visible.length-nationalCount;
 if(count)count.textContent=visible.length+' aeronaves en la región · '+nationalCount+' en Uruguay · '+regionalCount+' fuera de Uruguay · posiciones de hasta 5 min';
 visible.forEach(a=>{
  if(!aircraftLayer)return;
  const visual=aircraftVisual(a);
  const heading=Number.isFinite(a.heading)?a.heading:0;
  const planeSvg='<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32" aria-hidden="true"><g transform="rotate('+heading+' 16 16)"><path d="M16 2.5c-.9 0-1.5.8-1.7 1.8l-1.5 10.1-8.2 4.5v2.2l8.7-2.2-.7 6.2-2.8 2v1.5l6.2-1.5 6.2 1.5v-1.5l-2.8-2-.7-6.2 8.7 2.2v-2.2l-8.2-4.5-1.5-10.1c-.2-1-.8-1.8-1.7-1.8z" fill="'+visual.color+'" stroke="#071827" stroke-width="1.2" stroke-linejoin="round"/></g></svg>';
  const icon=L.divIcon({html:planeSvg,className:'renou-aircraft-plane-icon',iconSize:[32,32],iconAnchor:[16,16]});
  const marker=L.marker([a.lat,a.lon],{icon,keyboard:true,title:(a.callsign||a.icao)+' · '+visual.label});
  const zone=pointInUruguay(a.lat,a.lon)?'Dentro de Uruguay':'Región cercana · fuera de Uruguay';
  const ago=Number.isFinite(a.seen_seconds)?'Antigüedad de posición: '+Math.round(a.seen_seconds)+' s':'Antigüedad de posición no informada';
  marker.bindPopup('<b>'+esc(a.callsign||a.icao)+'</b><br>'+esc(a.registration||a.aircraft_type||'Identificación parcial')+
   '<br>Zona: '+zone+'<br>Tipo visual: '+visual.label+
   '<br>Altitud: '+(a.altitude_m===null?'--':Math.round(a.altitude_m)+' m')+
   '<br>Velocidad: '+(a.speed_kmh===null?'--':Math.round(a.speed_kmh)+' km/h')+
   '<br>Rumbo: '+(a.heading===null?'--':Math.round(a.heading)+'°')+
   '<br>Posición: '+a.lat.toFixed(4)+', '+a.lon.toFixed(4)+'<br>'+ago);
  marker.addTo(aircraftLayer);
 });
 if(list)list.innerHTML=visible.length?visible.slice(0,50).map(a=>'<div class="renou-ob-row"><strong>'+esc(a.callsign||a.icao)+' · '+(pointInUruguay(a.lat,a.lon)?'Uruguay':'Región')+'</strong><small>'+
  esc(a.registration||a.aircraft_type||'')+' · '+(a.altitude_m===null?'Alt. --':Math.round(a.altitude_m)+' m')+
  ' · '+(a.speed_kmh===null?'Vel. --':Math.round(a.speed_kmh)+' km/h')+
  ' · '+(a.heading===null?'Rumbo --':Math.round(a.heading)+'°')+
  ' · Posición hace '+(a.seen_seconds===null?'?':Math.round(a.seen_seconds)+' s')+'</small></div>').join(''):
  '<div class="renou-ob-empty">No hay aeronaves con posición ADS-B reciente en el área regional consultada. Esto no descarta aeronaves sin transpondedor ADS-B o sin cobertura receptora.</div>';
}
async function loadAircraft(force=false){
 if(aircraftBusy)return;
 if(!force&&Date.now()-lastAircraftAt<AIRCRAFT_TTL)return;
 aircraftBusy=true;
 const status=$('renou-aircraft-status'),button=$('renou-aircraft-refresh');
 if(button)button.disabled=true;
 if(status)status.textContent='Actualizando posiciones ADS-B de Uruguay y la región cercana…';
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
  if(status)status.textContent='Fuente: '+(data.source||'ADS-B')+' · última consulta '+stamp+cache+'. Pantalla consultada cada 3 s; la fuente ADS-B renueva posiciones según su caché y disponibilidad.';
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
 const w=Math.max(280,c.clientWidth||600),h=Math.max(300,Math.min(420,w*.78)),dpr=window.devicePixelRatio||1;
 c.width=Math.round(w*dpr);c.height=Math.round(h*dpr);c.style.height=h+'px';
 const ctx=c.getContext('2d');ctx.setTransform(dpr,0,0,dpr,0,0);
 const cx=w/2,cy=h/2,r=Math.min(w*.36,h*.37);
 ctx.clearRect(0,0,w,h);
 const ring=(ratio,color,dash=[])=>{ctx.beginPath();ctx.setLineDash(dash);ctx.strokeStyle=color;ctx.lineWidth=1;ctx.arc(cx,cy,r*ratio,0,Math.PI*2);ctx.stroke();};
 ring(1,'rgba(130,190,220,.7)');ring(.66,'rgba(130,190,220,.28)',[4,4]);ring(.33,'rgba(130,190,220,.22)',[3,5]);ctx.setLineDash([]);
 ctx.strokeStyle='rgba(130,190,220,.3)';ctx.lineWidth=1;
 ctx.beginPath();ctx.moveTo(cx-r-12,cy);ctx.lineTo(cx+r+12,cy);ctx.moveTo(cx,cy-r-12);ctx.lineTo(cx,cy+r+12);ctx.stroke();
 ctx.fillStyle='#e8f4fd';ctx.font='bold 12px Inter';ctx.textAlign='center';ctx.textBaseline='middle';
 ctx.fillText('N',cx,cy-r-19);ctx.fillText('E',cx+r+19,cy);ctx.fillText('S',cx,cy+r+19);ctx.fillText('O',cx-r-19,cy);
 ctx.fillStyle='#8ba3bc';ctx.font='10px Inter';ctx.fillText('30°',cx+5,cy-r*.66-8);ctx.fillText('60°',cx+5,cy-r*.33-8);
 const names={Sun:'Sol',Moon:'Luna',Mercury:'Mercurio',Venus:'Venus',Mars:'Marte',Jupiter:'Júpiter',Saturn:'Saturno'};
 items.filter(x=>Number.isFinite(x.alt)&&x.alt>=0).forEach(x=>{
  const az=x.az*Math.PI/180,rr=r*(90-x.alt)/90,px=cx+rr*Math.sin(az),py=cy-rr*Math.cos(az);
  const color=x.body==='Sun'?'#ffc94d':x.body==='Moon'?'#e7edf4':'#65d8ff';
  ctx.beginPath();ctx.fillStyle=color;ctx.shadowColor=color;ctx.shadowBlur=9;
  ctx.arc(px,py,x.body==='Sun'||x.body==='Moon'?6:4.5,0,Math.PI*2);ctx.fill();ctx.shadowBlur=0;
  ctx.fillStyle='#f3f8fc';ctx.font='bold 10px Inter';ctx.textAlign='left';ctx.textBaseline='bottom';ctx.fillText(names[x.body]||x.body,px+8,py-5);
 });
 ctx.fillStyle='#a9bfd0';ctx.font='10px Inter';ctx.textAlign='center';ctx.textBaseline='top';ctx.fillText('Centro = arriba (cenit) · borde = horizonte',cx,h-17);
}
function renderSky(){
 const {name,coords}=observer(),date=new Date(),out=$('renou-sky-status'),list=$('renou-sky-list');
 try{
  const items=skyPositions(date,coords[0],coords[1]);drawSky(items);
  const names={Sun:'Sol',Moon:'Luna',Mercury:'Mercurio',Venus:'Venus',Mars:'Marte',Jupiter:'Júpiter',Saturn:'Saturno'};
  if(list)list.innerHTML=items.map(x=>{
   const above=x.alt>=0,altitude=Math.abs(x.alt).toFixed(1)+'°';
   return '<div class="renou-sky-item"><span class="renou-sky-dot '+x.body.toLowerCase()+'"></span><div class="renou-sky-copy"><strong>'+names[x.body]+'</strong><small>'+(above?'Sobre el horizonte':'Bajo el horizonte')+' · '+(above?'Altitud ':'Bajo horizonte ')+altitude+' · Azimut '+x.az.toFixed(0)+'°'+(x.phase!==null?' · Iluminación '+x.phase.toFixed(0)+'%':'')+'</small></div><span class="renou-sky-state '+(above?'is-up':'is-down')+'">'+(above?'SOBRE HORIZONTE':'BAJO HORIZONTE')+'</span></div>';
  }).join('');
  if(out)out.textContent='Ubicación: '+name+' · '+date.toLocaleString('es-UY')+' · Se recalcula cada 3 segundos.';
 }catch(e){if(out)out.textContent=e.message;}
}
function init(){
 const dept=$('renou-observer-dept'),weather=$('renou-weather-dept');
 if(dept&&weather){dept.innerHTML=weather.innerHTML;dept.value=weather.value||'Montevideo';}
 if(dept)dept.addEventListener('change',()=>{renderSky();});
 if(weather&&dept)weather.addEventListener('change',()=>{dept.value=weather.value;renderSky();});
 const refresh=$('renou-aircraft-refresh');if(refresh)refresh.addEventListener('click',()=>loadAircraft(true));
 initAircraftMap();renderSky();loadAircraft(true);
 window.setInterval(()=>{if(document.visibilityState==='visible')loadAircraft(true);},3_000);
 window.setInterval(renderSky,3_000);
 document.addEventListener('visibilitychange',()=>{if(!document.hidden){if(Date.now()-lastAircraftAt>=3_000)loadAircraft(true);renderSky();}});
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
