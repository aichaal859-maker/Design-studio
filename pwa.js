(()=>{
const btn=document.getElementById('installAia'), guide=document.getElementById('installGuide'), splash=document.getElementById('appSplash');
let promptEvent=null; const standalone=()=>matchMedia('(display-mode: standalone)').matches||navigator.standalone===true;
const arabic=()=>localStorage.lang==='ar';
function refresh(){btn.textContent=arabic()?'تثبيت تطبيق AÏA':'Install AÏA app';btn.hidden=standalone();}
window.addEventListener('beforeinstallprompt',e=>{e.preventDefault();promptEvent=e;refresh()});
window.addEventListener('appinstalled',()=>{promptEvent=null;btn.hidden=true});
btn.onclick=async()=>{if(promptEvent){const p=promptEvent;promptEvent=null;await p.prompt();await p.userChoice;refresh();return;} const a=arabic();guide.dir=a?'rtl':'ltr';guide.querySelector('h2').textContent=a?'تثبيت AÏA':'Install AÏA';guide.querySelector('p').textContent=a?'آيفون: افتحي الموقع في Safari، اضغطي مشاركة ثم إضافة إلى الشاشة الرئيسية. أندرويد: افتحي Chrome ثم القائمة واختاري تثبيت التطبيق أو إضافة إلى الشاشة الرئيسية.':'iPhone: open in Safari, tap Share, then Add to Home Screen. Android: open in Chrome, open the menu and choose Install app or Add to Home screen.';guide.querySelector('button').textContent=a?'إغلاق':'Close';guide.showModal();};guide.querySelector('button').onclick=()=>guide.close();
new MutationObserver(refresh).observe(document.documentElement,{attributes:true,attributeFilter:['lang','dir']});document.getElementById('langAR').addEventListener('click',refresh);document.getElementById('langEN').addEventListener('click',refresh);refresh();
if(standalone()){document.body.classList.add('installed-app');if(!sessionStorage.getItem('aiaSplash')){sessionStorage.setItem('aiaSplash','1');splash.hidden=false;setTimeout(()=>splash.hidden=true,matchMedia('(prefers-reduced-motion: reduce)').matches?100:950);}}
if('serviceWorker' in navigator)navigator.serviceWorker.register('./sw.js').catch(e=>console.warn('AIA offline setup:',e));
})();
