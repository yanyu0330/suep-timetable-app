/* 上电课表 · 跨平台共享界面（Web / Android / Windows） */
'use strict';

const DAY_NAMES = ['周一','周二','周三','周四','周五','周六','周日'];
const DAY_SHORT = ['一','二','三','四','五','六','日'];
const PERIODS = [
  ['08:20','09:05'],['09:10','09:55'],['10:10','10:55'],['11:00','11:45'],
  ['11:50','12:30'],['13:20','14:05'],['14:10','14:55'],['15:10','15:55'],
  ['16:00','16:45'],['16:50','17:30'],['18:15','19:00'],['19:05','19:50'],['19:55','20:35']
];
const PALETTE = ['#3E6BFF','#FF7A59','#22A67A','#8B5CF6','#F0A43A','#E45C8C','#2AA7C8','#6C7A92'];
const THEMES = {
  dawn:   {name:'晨光', sub:'暖白与海蓝', a:'#dcecff', b:'#fff2dd', h:'#2f6bff', accent:'#2f6bff', accent2:'#5b8cff', ink:'#15223b', muted:'#6b7891', card:'rgba(255,255,255,.86)', cardSolid:'#ffffff', line:'rgba(24,45,84,.10)', field:'rgba(245,248,255,.9)', dark:false},
  ocean:  {name:'深海', sub:'深海军蓝', a:'#071a2f', b:'#0d2b4a', h:'#4da3ff', accent:'#4da3ff', accent2:'#6fd0ff', ink:'#eaf3ff', muted:'#9fb3cf', card:'rgba(16,43,68,.82)', cardSolid:'#102b44', line:'rgba(160,200,255,.13)', field:'rgba(255,255,255,.055)', dark:true},
  paper:  {name:'纸墨', sub:'米白纸张', a:'#f6f1e6', b:'#e8dec9', h:'#a46b3a', accent:'#a46b3a', accent2:'#c08a55', ink:'#3a2f23', muted:'#827363', card:'rgba(255,250,240,.88)', cardSolid:'#fffaf0', line:'rgba(70,55,35,.12)', field:'rgba(255,255,255,.55)', dark:false},
  forest: {name:'松林', sub:'雾绿与苔色', a:'#eaf7ee', b:'#f7fbf0', h:'#2f8f5b', accent:'#2f8f5b', accent2:'#57ad7c', ink:'#1f3327', muted:'#6d8275', card:'rgba(255,255,255,.86)', cardSolid:'#ffffff', line:'rgba(35,80,55,.11)', field:'rgba(242,250,244,.9)', dark:false},
  sakura: {name:'晚樱', sub:'粉色渐变', a:'#fff0f6', b:'#f6f0ff', h:'#d9578a', accent:'#d9578a', accent2:'#e785aa', ink:'#3a2438', muted:'#927f8d', card:'rgba(255,255,255,.87)', cardSolid:'#ffffff', line:'rgba(100,50,80,.10)', field:'rgba(255,247,251,.9)', dark:false},
  midnight:{name:'夜航', sub:'纯黑与电光蓝', a:'#06080f', b:'#0d1220', h:'#5aa7ff', accent:'#5aa7ff', accent2:'#7ad0ff', ink:'#f2f6ff', muted:'#93a2bd', card:'rgba(20,26,43,.84)', cardSolid:'#141a2b', line:'rgba(150,190,255,.13)', field:'rgba(255,255,255,.05)', dark:true}
};
const STORE_KEY = 'suep.cross.v1';
const $ = (s, root = document) => root.querySelector(s);
const $$ = (s, root = document) => Array.from(root.querySelectorAll(s));
const uid = () => Math.random().toString(36).slice(2, 9);
const esc = (s = '') => String(s).replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));

function icon(name, cls = '') {
  const p = {
    calendar: '<rect x="3" y="5" width="18" height="16" rx="3"/><path d="M8 3v4M16 3v4M3 10h18"/>',
    sparkles: '<path d="M12 3l1.6 4.4L18 9l-4.4 1.6L12 15l-1.6-4.4L6 9l4.4-1.6L12 3z"/><path d="M19 15l.8 2.2L22 18l-2.2.8L19 21l-.8-2.2L16 18l2.2-.8L19 15z"/>',
    todo: '<rect x="3" y="4" width="18" height="16" rx="3"/><path d="M7 9l2 2 4-4M7 15h6M15 15h2"/>',
    mail: '<rect x="3" y="5" width="18" height="14" rx="3"/><path d="M3 7l9 6 9-6"/>',
    user: '<circle cx="12" cy="8" r="4"/><path d="M4 21c1-4 4-6 8-6s7 2 8 6"/>',
    palette: '<path d="M12 3a9 9 0 100 18h1.5a2.5 2.5 0 000-5H12a2 2 0 01-2-2 2 2 0 012-2h2a6 6 0 006-6c0-1.7-3.6-3-8-3z"/><circle cx="7.5" cy="9" r="1"/><circle cx="10" cy="6.5" r="1"/><circle cx="15" cy="6.5" r="1"/>',
    plus: '<path d="M12 5v14M5 12h14"/>',
    left: '<path d="M15 18l-6-6 6-6"/>',
    right: '<path d="M9 18l6-6-6-6"/>',
    close: '<path d="M6 6l12 12M18 6L6 18"/>',
    download: '<path d="M12 3v12M7 10l5 5 5-5M4 21h16"/>',
    upload: '<path d="M12 21V9M7 14l5-5 5 5M4 3h16"/>',
    install: '<path d="M12 3v10M8 9l4 4 4-4"/><rect x="4" y="16" width="16" height="5" rx="2"/>',
    link: '<path d="M10 13a5 5 0 007 0l2-2a5 5 0 00-7-7l-1 1"/><path d="M14 11a5 5 0 00-7 0l-2 2a5 5 0 007 7l1-1"/>',
    trash: '<path d="M4 7h16M9 7V5h6v2M7 7l1 13h8l1-13"/>',
    edit: '<path d="M4 20h4L19 9l-4-4L4 16v4z"/><path d="M14 6l4 4"/>',
    sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/>',
    book: '<path d="M4 4h7a3 3 0 013 3v14a3 3 0 00-3-3H4V4z"/><path d="M20 4h-3a3 3 0 00-3 3v14a3 3 0 013-3h3V4z"/>',
    clock: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
    back: '<path d="M15 18l-6-6 6-6"/>',
    search: '<circle cx="11" cy="11" r="7"/><path d="M20 20l-4-4"/>',
    alert: '<path d="M12 3l9 17H3L12 3z"/><path d="M12 9v5M12 17v.5"/>',
    info: '<circle cx="12" cy="12" r="9"/><path d="M12 11v6M12 7v.5"/>',
    qq: '<path d="M8 8a4 4 0 018 0c0 2 2 4 2 7a3 3 0 01-5 2 5 5 0 01-4 0 3 3 0 01-5-2c0-3 2-5 2-7z"/><path d="M9 6c0-1.5 1-3 3-3s3 1.5 3 3"/>'
  }[name] || '';
  return '<svg class="' + cls + '" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + p + '</svg>';
}

function pad(n){ return String(n).padStart(2,'0'); }
function dateKey(d){ return d.getFullYear()+'-'+pad(d.getMonth()+1)+'-'+pad(d.getDate()); }
function parseDate(s){ const [y,m,d] = String(s||'').split('-').map(Number); return new Date(y||2026,(m||9)-1,d||14); }
function addDays(d,n){ const x = new Date(d); x.setDate(x.getDate()+n); return x; }
function fmtMD(d){ return (d.getMonth()+1)+'月'+d.getDate()+'日'; }
function fmtRange(a,b){ return (a.getMonth()+1)+'/'+a.getDate()+' – '+(b.getMonth()+1)+'/'+b.getDate(); }
function weekdayIndex(d){ const w = d.getDay(); return w === 0 ? 7 : w; }

function defaultState(){
  const c = (name,teacher,room,weekday,start,end,weeks,color)=>({id:uid(),name,teacher,room,weekday,start,end,weeks,color});
  return {
    settings:{
      studentName:'上电同学', studentID:'2026xxxxxx', semesterName:'2026-2027 学年第一学期',
      semesterStart:'2026-09-14', totalWeeks:20, theme:'dawn', mailAddress:'', customBg:''
    },
    courses:[
      c('高等数学A(1)','贺君燕','三教411',1,3,4,[3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18],'#3E6BFF'),
      c('大学英语B听说','付宁','三教208',4,1,2,[3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18],'#2AA7C8'),
      c('C语言程序设计','张安勤','二教304',5,1,2,[4,5,6,7,8,9,10,11,12,13,14,15,16,17,18],'#22A67A'),
      c('高等数学A(1)','贺君燕','三教411',3,3,4,[3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18],'#3E6BFF'),
      c('高等数学A(1)','贺君燕','三教411',5,3,4,[3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18],'#3E6BFF'),
      c('大学英语B读写','付宁','三教208',1,6,7,[3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18],'#E45C8C'),
      c('体育1(手球)','徐强','风雨操场',3,6,7,[3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18],'#6C7A92'),
      c('中国近现代史纲要','吴浩南','三教411',3,8,9,[3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18],'#8B5CF6'),
      c('大学生职业发展与就业指导','齐永晓','三教411',4,6,7,[3,4,5,6,7,8,9,10],'#F0A43A'),
      c('计算机科学导论','李红娇','三教201',5,6,7,[3,4,5,6,7,8,9,10],'#FF7A59'),
      c('线性代数B','朱凤林','三教411',4,8,9,[3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18],'#22A67A'),
      c('绿色电网与低碳系统','李晓露','三教101',7,5,5,[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16],'#2AA7C8'),
      c('军事技能','薛正豪','风雨操场',6,1,2,[1,2],'#6C7A92'),
      c('军事理论','薛正豪','三教201',6,3,4,[1,2],'#F0A43A'),
      c('音乐剧基础训练','罗黛','活动中心107',4,11,12,[5,6,7,8,9,10,11,12,13,14,15],'#E45C8C'),
      c('人工智能基础','张超','线上',6,3,3,[5,6,7,8,9,10,11,12,13,14,15],'#FF7A59'),
      c('人工智能入门实践','张安勤','线上',6,4,4,[18,19],'#8B5CF6')
    ],
    todos:[
      {id:uid(),title:'完成高数第 10 章习题',courseName:'高等数学A(1)',priority:2,due:dateKey(new Date()),done:false},
      {id:uid(),title:'英语 Unit 8 听力精听',courseName:'大学英语B读写',priority:1,due:dateKey(addDays(new Date(),1)),done:false},
      {id:uid(),title:'提交工程制图作业',courseName:'',priority:1,due:dateKey(addDays(new Date(),2)),done:false},
      {id:uid(),title:'整理计算机科学导论笔记',courseName:'计算机科学导论',priority:0,due:dateKey(addDays(new Date(),3)),done:false},
      {id:uid(),title:'复习线性代数第 3 章',courseName:'线性代数B',priority:0,due:dateKey(addDays(new Date(),4)),done:false}
    ],
    resources:[
      {id:uid(),title:'高等数学 · 同步辅导与习题',provider:'智慧树',courseName:'高等数学A(1)',url:'https://www.zhihuishu.com'},
      {id:uid(),title:'大学英语 · 课程空间',provider:'学习通',courseName:'大学英语B读写',url:'https://i.chaoxing.com'},
      {id:uid(),title:'电路原理 · 国家精品课',provider:'中国大学MOOC',courseName:'电路原理',url:'https://www.icourse163.org'},
      {id:uid(),title:'C 语言程序设计 · 实验指导',provider:'学习通',courseName:'C语言程序设计',url:'https://i.chaoxing.com'}
    ],
    plans:[]
  };
}

let state = loadState();
if (/Android/i.test(navigator.userAgent)) {
  document.documentElement.classList.add('android');
  try {
    const sb = window.Android && Android.statusBarHeight ? Android.statusBarHeight() : 0;
    if (sb > 0) document.documentElement.style.setProperty('--android-status', sb + 'px');
  } catch (e) {}
}
const INITIAL_TAB = (new URLSearchParams(location.search).get('tab') || location.hash.replace(/^#/, '')).toLowerCase();
let currentTab = ['timetable','study','todo','mail','profile'].includes(INITIAL_TAB) ? INITIAL_TAB : 'timetable';
let viewWeek = null;
let todoFilter = 'all';
let deferredInstallPrompt = null;
let swRegistration = null;
const IS_IOS = /iPad|iPhone|iPod/.test(navigator.userAgent) ||
  (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
const IS_ANDROID = /Android/i.test(navigator.userAgent);

function isStandalone(){
  return window.matchMedia('(display-mode: standalone)').matches || navigator.standalone === true;
}
function syncStandaloneClass(){
  const standalone = isStandalone();
  document.documentElement.classList.toggle('standalone', standalone);
  return standalone;
}
syncStandaloneClass();

function loadState(){
  try {
    const raw = localStorage.getItem(STORE_KEY);
    if (!raw) return defaultState();
    const d = JSON.parse(raw);
    const base = defaultState();
    return {
      settings: Object.assign(base.settings, d.settings || {}),
      courses: Array.isArray(d.courses) ? d.courses : base.courses,
      todos: Array.isArray(d.todos) ? d.todos : base.todos,
      resources: Array.isArray(d.resources) ? d.resources : base.resources,
      plans: Array.isArray(d.plans) ? d.plans : []
    };
  } catch(e){ return defaultState(); }
}
function saveState(){ try{ localStorage.setItem(STORE_KEY, JSON.stringify(state)); }catch(e){ toast('本地存储已满，请删除自定义背景'); } }
function settings(){ return state.settings; }
function courseById(id){ return state.courses.find(c => c.id === id); }

function currentWeek(){
  const start = parseDate(settings().semesterStart);
  const now = new Date();
  const diff = Math.floor((new Date(now.getFullYear(),now.getMonth(),now.getDate()) - start) / 86400000);
  const w = Math.floor(diff / 7) + 1;
  return Math.max(1, Math.min(settings().totalWeeks, w || 1));
}
function weekStart(week){ return addDays(parseDate(settings().semesterStart), (week - 1) * 7); }
function dateFor(week, weekday){ return addDays(weekStart(week), weekday - 1); }
function active(course, week){ return (course.weeks || []).includes(week); }

function fmtWeeks(weeks){
  const a = Array.from(new Set(weeks || [])).sort((x,y)=>x-y);
  if (!a.length) return '未设置';
  const out = []; let s = a[0], p = a[0];
  for (let i=1;i<a.length;i++){
    if (a[i] === p + 1) { p = a[i]; continue; }
    out.push(s === p ? String(s) : s + '-' + p); s = p = a[i];
  }
  out.push(s === p ? String(s) : s + '-' + p);
  return out.join(',') + '周';
}
function parseWeeks(text, total){
  const n = total || settings().totalWeeks;
  const out = new Set();
  String(text || '').replace(/[，、；;]/g,' ').split(/\s+/).forEach(part => {
    if (!part) return;
    if (/单/.test(part)) { for (let i=1;i<=n;i+=2) out.add(i); return; }
    if (/双/.test(part)) { for (let i=2;i<=n;i+=2) out.add(i); return; }
    const m = part.match(/(\d+)\s*[-~至]\s*(\d+)/);
    if (m) { const a=+m[1], b=+m[2]; for(let i=Math.max(1,a);i<=Math.min(n,b);i++) out.add(i); return; }
    if (/^\d+$/.test(part)) out.add(+part);
  });
  return Array.from(out).sort((a,b)=>a-b);
}

function applyTheme(){
  const t = THEMES[settings().theme] || THEMES.dawn;
  const r = document.documentElement.style;
  r.setProperty('--accent', t.accent); r.setProperty('--accent-2', t.accent2);
  r.setProperty('--ink', t.ink); r.setProperty('--muted', t.muted);
  r.setProperty('--bg1', t.a); r.setProperty('--bg2', t.b);
  r.setProperty('--card', t.card); r.setProperty('--card-solid', t.cardSolid);
  r.setProperty('--line', t.line); r.setProperty('--field', t.field);
  document.body.dataset.dark = t.dark ? '1' : '0';
  const meta = document.querySelector('meta[name=theme-color]');
  if (meta) meta.setAttribute('content', t.a);
  const bg = settings().customBg;
  if (bg) {
    r.setProperty('--custom-bg', 'url("' + bg + '")');
    r.setProperty('--custom-opacity', t.dark ? '.30' : '.22');
  } else {
    r.setProperty('--custom-bg', 'none'); r.setProperty('--custom-opacity', '0');
  }
}
function setTheme(id){
  if (!THEMES[id]) return;
  settings().theme = id; saveState(); applyTheme(); render();
}
function toast(message){
  const el = $('#toast'); if (!el) return;
  el.textContent = message; el.classList.add('show');
  clearTimeout(el._timer); el._timer = setTimeout(()=>el.classList.remove('show'), 2200);
}
function greet(){
  const h = new Date().getHours();
  return h < 6 ? '夜深了' : h < 11 ? '早上好' : h < 14 ? '中午好' : h < 18 ? '下午好' : '晚上好';
}
function renderTopbar(){
  const s = settings();
  const top = $('#topbar');
  if (!top) return;
  const installButton = isStandalone() ? '' :
    '<button class="icon-btn install" data-action="install-pwa" title="安装到桌面" aria-label="安装到桌面">' + icon('install') + '</button>';
  top.innerHTML =
    '<div class="brand">' +
      '<div class="brand-mark">' + icon('calendar') + '</div>' +
      '<div><h1>上电课表</h1><small title="' + esc(s.semesterName) + ' · 第 ' + currentWeek() + ' 周"><span class="semester">' + esc(s.semesterName) + '</span><span class="topbar-dot"> · </span><span>第 ' + currentWeek() + ' 周</span></small></div>' +
    '</div>' +
    '<div class="top-actions">' +
      installButton +
      '<button class="icon-btn" data-action="theme" title="主题">' + icon('palette') + '</button>' +
      '<button class="icon-btn" data-action="add-course" title="添加课程">' + icon('plus') + '</button>' +
    '</div>';
}
function renderTabbar(){
  const items = [
    ['timetable','课表','calendar'],
    ['study','学习','sparkles'],
    ['todo','待办','todo'],
    ['mail','邮箱','mail'],
    ['profile','我的','user']
  ];
  $('#tabbar').innerHTML = items.map(([id,label,ic]) =>
    '<button class="tab ' + (currentTab===id?'active':'') + '" data-tab="' + id + '">' + icon(ic) + '<span>' + label + '</span></button>'
  ).join('');
}

function weekPills(){
  const cw = currentWeek(), total = settings().totalWeeks;
  const today = new Date();
  let html = '';
  for (let w=1; w<=total; w++){
    const a = weekStart(w), b = addDays(a,6);
    const isToday = today >= a && today <= addDays(b,1);
    html += '<button class="week-pill ' + (w===viewWeek?'current':'') + ' ' + (isToday?'today':'') + '" data-week="' + w + '">' +
      '<b>' + w + '</b><span>' + (a.getMonth()+1) + '/' + a.getDate() + '</span>' +
      (isToday ? '<i class="dot"></i>' : '') + '</button>';
  }
  return html;
}

function timetableHTML(){
  const cw = currentWeek();
  const week = viewWeek || cw;
  const today = new Date();
  const todayIdx = weekdayIndex(today);
  const inCurrentWeek = week === cw;
  const items = state.courses.filter(c => active(c, week)).sort((a,b)=>a.weekday-b.weekday || a.start-b.start);
  const todayCourses = inCurrentWeek ? state.courses.filter(c => c.weekday === todayIdx && active(c, week)).sort((a,b)=>a.start-b.start) : [];
  const ws = addDays(weekStart(week), -0);

  let grid = '<div class="corner">节</div>';
  for (let d=0; d<7; d++){
    const date = dateFor(week, d+1);
    grid += '<div class="day-head ' + (inCurrentWeek && d+1===todayIdx?'today':'') + '" style="grid-column:' + (d+2) + ';grid-row:1">' +
      '<b>' + DAY_NAMES[d] + '</b><span>' + (date.getMonth()+1) + '/' + date.getDate() + '</span></div>';
  }
  for (let p=0; p<13; p++){
    grid += '<div class="time-cell" style="grid-row:' + (p+2) + '"><b>' + (p+1) + '</b><span>' + PERIODS[p][0] + '</span><span>' + PERIODS[p][1] + '</span></div>';
    for (let d=0; d<7; d++){
      grid += '<div class="slot ' + (inCurrentWeek && d+1===todayIdx?'today':'') + '" style="grid-column:' + (d+2) + ';grid-row:' + (p+2) + '"></div>';
    }
  }
  items.forEach(c => {
    const span = Math.max(1, c.end - c.start + 1);
    const showTeacher = span >= 2;
    grid += '<div class="course-block ' + (span===1?'short':'') + '" data-action="edit-course" data-id="' + c.id + '" ' +
      'style="--c:' + esc(c.color) + ';grid-column:' + (c.weekday+1) + ';grid-row:' + (c.start+1) + '/span ' + span + '">' +
      '<b>' + esc(c.name) + '</b>' +
      '<span>' + esc(c.room || '教室待定') + '</span>' +
      (showTeacher ? '<span>' + esc(c.teacher || '教师待定') + '</span>' : '') +
      '<span class="weeks">' + esc(fmtWeeks(c.weeks)) + '</span>' +
    '</div>';
  });

  const legend = ['#3E6BFF','#FF7A59','#22A67A','#8B5CF6','#F0A43A','#E45C8C'].map(hex =>
    '<span><i style="background:' + hex + '"></i>' + (state.courses.find(c=>c.color===hex)?.name || '课程') + '</span>'
  ).join('');

  let todayHTML = '';
  if (!todayCourses.length){
    todayHTML = '<div class="today-card card"><div class="today-icon">' + icon('sun') + '</div><div><b style="font-size:15px">今天没有课</b><p class="small muted" style="margin-top:4px">适合整理笔记，或推进一项复习任务。</p></div></div>';
  } else {
    todayHTML = '<div class="today-card card" style="display:block;padding:14px"><div class="row between" style="margin-bottom:10px"><b style="font-size:14px">今天 · ' + DAY_NAMES[todayIdx-1] + '</b><span class="small muted">' + todayCourses.length + ' 节</span></div><div class="today-list">' +
      todayCourses.map(c => '<button class="today-item" style="--c:' + esc(c.color) + '" data-action="edit-course" data-id="' + c.id + '">' +
        '<span class="time">' + PERIODS[c.start-1][0] + ' – ' + PERIODS[c.end-1][1] + '</span><b>' + esc(c.name) + '</b><small>' + esc(c.room || '教室待定') + ' · ' + esc(c.teacher || '') + '</small></button>').join('') +
      '</div></div>';
  }

  return '<section class="hero card">' +
      '<div><h2>' + greet() + '，' + esc(settings().studentName) + '</h2><p>' + fmtMD(today) + ' ' + DAY_NAMES[todayIdx-1] + ' · 第 ' + cw + ' 周</p></div>' +
      '<div class="hero-badge">' + (inCurrentWeek ? '本周' : '第 ' + week + ' 周') + '</div>' +
    '</section>' +
    '<section class="week-card card">' +
      '<div class="week-top"><button class="week-arrow left" data-action="prev-week">' + icon('left') + '</button>' +
        '<div><h3>第 ' + week + ' 周</h3><span class="range">' + fmtRange(ws, addDays(ws,6)) + '</span></div>' +
        '<button class="week-arrow right" data-action="next-week">' + icon('right') + '</button></div>' +
      '<div class="week-pills" id="week-pills">' + weekPills() + '</div>' +
    '</section>' +
    todayHTML +
    '<div class="section-head"><h3>周课表 <span class="sub">' + items.length + ' 门次</span></h3>' +
      '<div class="row"><button class="btn ghost" data-action="import">' + icon('upload') + '导入</button><button class="btn ghost" data-action="add-course">+ 加课</button></div></div>' +
    '<div class="timetable-wrap"><div class="timetable">' + grid + '</div></div>' +
    '<div class="legend">' + legend + '</div>';
}

function viewTimetable(){
  if (!viewWeek) viewWeek = currentWeek();
  viewWeek = Math.max(1, Math.min(settings().totalWeeks, viewWeek));
  return timetableHTML();
}


function dueLabel(s){
  if (!s) return '未安排';
  const d = parseDate(s); const now = new Date();
  const a = new Date(now.getFullYear(),now.getMonth(),now.getDate());
  const b = new Date(d.getFullYear(),d.getMonth(),d.getDate());
  const diff = Math.round((b-a)/86400000);
  if (diff < 0) return '逾期 ' + Math.abs(diff) + ' 天';
  if (diff === 0) return '今天';
  if (diff === 1) return '明天';
  return (d.getMonth()+1) + '/' + d.getDate();
}
function todoRow(t){
  return '<div class="list-item" data-id="' + t.id + '">' +
    '<button class="mini-btn" data-action="toggle-todo" data-id="' + t.id + '" style="color:' + (t.done?'var(--ok)':'var(--muted)') + '">' +
      (t.done ? '✓' : '○') + '</button>' +
    '<div class="grow"><b style="' + (t.done?'text-decoration:line-through;opacity:.55':'') + '">' + esc(t.title) + '</b>' +
      '<small>' + (t.courseName ? '<span class="pill accent">' + esc(t.courseName) + '</span> ' : '') +
      '<span class="pill ' + (t.priority===2?'danger':t.priority===1?'warn':'') + '">' + (t.priority===2?'重要':t.priority===1?'普通':'低') + '</span> ' +
      '<span class="muted">' + dueLabel(t.due) + '</span></small></div>' +
    '<div class="trail"><button class="mini-btn" data-action="delete-todo" data-id="' + t.id + '">' + icon('trash') + '</button></div>' +
  '</div>';
}
function viewTodo(){
  const now = new Date(); const todayKey = dateKey(now);
  const done = state.todos.filter(t=>t.done);
  const pending = state.todos.filter(t=>!t.done);
  const overdue = pending.filter(t => t.due && parseDate(t.due) < new Date(now.getFullYear(),now.getMonth(),now.getDate()));
  const today = pending.filter(t => t.due === todayKey);
  let list = state.todos.slice().sort((a,b)=>(a.done?1:0)-(b.done?1:0) || String(a.due||'9999').localeCompare(String(b.due||'9999')));
  if (todoFilter==='today') list = today;
  else if (todoFilter==='overdue') list = overdue;
  else if (todoFilter==='done') list = done;
  const rows = list.length ? list.map(todoRow).join('') : '<div class="empty"><div class="big">✓</div><b>没有符合条件的待办</b><p>添加一件今天能完成的小事。</p></div>';
  const pct = state.todos.length ? Math.round(done.length/state.todos.length*100) : 0;
  return '<section class="hero card"><div><h2>待办清单</h2><p>今天也一件一件完成</p></div><button class="icon-btn" data-action="add-todo" style="background:var(--accent);color:#fff;border-color:transparent">'+icon('plus')+'</button></section>' +
    '<section class="card"><div class="row between"><div><b style="font-size:20px">' + done.length + '/' + state.todos.length + '</b><p class="small muted" style="margin-top:5px">已完成 · ' + pct + '%</p></div>' +
      '<div class="hero-badge">' + overdue.length + ' 逾期</div></div>' +
      '<div class="stat-grid" style="margin-top:14px"><div class="stat"><b>' + pending.length + '</b><span>待完成</span></div><div class="stat"><b>' + overdue.length + '</b><span>已逾期</span></div><div class="stat"><b>' + done.length + '</b><span>已完成</span></div><div class="stat"><b>' + today.length + '</b><span>今天</span></div></div></section>' +
    '<div class="chips">' + [['all','全部'],['today','今天'],['overdue','逾期'],['done','已完成']].map(([k,n])=>'<button class="chip '+(todoFilter===k?'active':'')+'" data-filter="'+k+'">'+n+'</button>').join('') + '</div>' +
    '<div class="list">' + rows + '</div>' +
    '<div class="tip">' + icon('info') + '<span>在「学习」里制定复习路线，会自动把阶段任务加入这里。</span></div>';
}

function resourceRow(r){
  return '<div class="list-item"><div class="lead" style="color:var(--accent)">' + icon(r.provider==='智慧树'?'book':'link') + '</div>' +
    '<div class="grow"><b>' + esc(r.title) + '</b><small>' + esc(r.provider) + ' · ' + esc(r.courseName || '未关联课程') + '</small></div>' +
    '<div class="trail"><button class="mini-btn" data-action="open-resource" data-id="' + r.id + '">' + icon('link') + '</button>' +
    '<button class="mini-btn" data-action="delete-resource" data-id="' + r.id + '">' + icon('trash') + '</button></div></div>';
}
function planCard(p){
  const total = p.stages ? p.stages.length : 0;
  const done = state.todos.filter(t=>t.planId===p.id && t.done).length;
  return '<div class="card tight"><div class="row between"><div><b>' + esc(p.title) + '</b><p class="small muted" style="margin-top:4px">' + esc(p.courseName) + ' · 考试 ' + esc(p.examDate||'') + '</p></div><span class="pill accent">' + done + '/' + total + ' 阶段</span></div>' +
    '<div style="margin-top:10px">' + (p.stages||[]).map((s,i)=>'<div class="row" style="padding:7px 0;border-top:1px solid var(--line)"><span class="pill ' + (i<done?'ok':'') + '">' + (i+1) + '</span><div class="grow"><b style="font-size:12px">' + esc(s.title) + '</b><small class="muted" style="display:block;font-size:10px;margin-top:2px">' + esc(s.detail||'') + '</small></div></div>').join('') + '</div>' +
    '<button class="btn danger block" style="margin-top:10px" data-action="delete-plan" data-id="' + p.id + '">删除这条路线</button></div>';
}
function viewStudy(){
  const plans = state.plans || [];
  return '<section class="hero card"><div><h2>学习空间</h2><p>把课程、资源和复习计划放在一起</p></div><button class="icon-btn" data-action="add-resource" style="background:var(--accent);color:#fff;border-color:transparent">'+icon('plus')+'</button></section>' +
    '<section class="card"><div class="stat-grid"><div class="stat"><b>' + state.resources.length + '</b><span>学习资源</span></div><div class="stat"><b>' + plans.length + '</b><span>复习路线</span></div><div class="stat"><b>' + state.todos.filter(t=>t.planId&&!t.done).length + '</b><span>路线任务</span></div><div class="stat"><b>' + state.courses.length + '</b><span>课程</span></div></div></section>' +
    '<div class="section-head"><h3>学习资源 <span class="sub">' + state.resources.length + ' 个</span></h3><button class="btn ghost" data-action="add-resource">+ 添加</button></div>' +
    '<div class="list">' + (state.resources.length?state.resources.map(resourceRow).join(''):'<div class="empty"><div class="big">▤</div><b>还没有学习资源</b><p>把课件、网课或资料链接收藏到这里。</p></div>') + '</div>' +
    '<div class="section-head"><h3>复习路线 <span class="sub">按考试日期拆解</span></h3><button class="btn ghost" data-action="add-plan">+ 制定</button></div>' +
    (plans.length ? plans.map(planCard).join('') : '<div class="card"><div class="empty" style="padding:18px"><div class="big">↗</div><b>制定第一条复习路线</b><p>诊断 → 基础回顾 → 专题突破 → 模拟冲刺</p></div></div>');
}

function viewMail(){
  const addr = settings().mailAddress || '';
  return '<section class="hero card"><div><h2>校园邮箱</h2><p>上海电力大学学生邮箱 · 网易企业邮</p></div><div class="icon-btn" style="color:var(--accent)">' + icon('mail') + '</div></section>' +
    '<section class="card"><div class="row"><div class="lead" style="width:48px;height:48px;border-radius:15px;background:color-mix(in srgb,var(--accent) 12%,transparent);color:var(--accent);display:grid;place-items:center">' + icon('mail') + '</div><div class="grow"><b style="font-size:16px">' + (addr ? esc(addr) : '学号@mail.shiep.edu.cn') + '</b><p class="small muted" style="margin-top:4px">在浏览器中登录网页邮箱，收发课程通知与作业邮件。</p></div></div>' +
      '<button class="btn block" style="margin-top:14px" data-action="open-mail">' + icon('mail') + '进入邮箱</button></section>' +
    '<section class="card"><div class="section-head" style="margin:0 0 12px"><h3>我的邮箱账号</h3></div>' +
      '<div class="field"><label>邮箱地址</label><input id="mail-address" class="input" placeholder="例：2026xxxxxx@mail.shiep.edu.cn" value="' + esc(addr) + '"></div>' +
      '<button class="btn soft block" data-action="save-mail">保存账号</button><p class="hint" style="margin-top:9px">只保存邮箱地址，不保存密码；网页登录状态由浏览器管理。</p></section>' +
    '<section class="card"><div class="row"><span class="pill ok">隐私</span><b>登录与隐私</b></div><p class="hint" style="margin-top:10px">邮箱在系统浏览器中打开，App 不读取、不存储邮箱密码；登录 Cookie 由浏览器保存。</p>' +
      '<div class="divider"></div><div class="row between small"><span class="muted">网页版</span><b>mail.shiep.edu.cn</b></div><div class="row between small" style="margin-top:9px"><span class="muted">学生邮箱</span><b>学号@mail.shiep.edu.cn</b></div><div class="row between small" style="margin-top:9px"><span class="muted">IMAP</span><b>imap.shiep.edu.cn</b></div></section>';
}

function installCardHTML(){
  const installed = isStandalone();
  const title = installed ? '已安装到桌面' : '安装到桌面';
  const text = installed
    ? '当前以独立窗口运行，课表、待办和学习资源离线也能打开。'
    : '装到桌面后全屏打开，不受浏览器地址栏干扰；断网也能查看已缓存的课表。';
  const button = installed
    ? '<button class="btn soft block" style="margin-top:12px" data-action="check-update">检查更新</button>'
    : '<button class="btn block" style="margin-top:12px" data-action="install-pwa">' + icon('install') + (IS_IOS ? '查看添加到主屏幕步骤' : '安装上电课表') + '</button>';
  const hint = installed
    ? '数据仍只保存在本机；清除网站数据会丢失，重要课表请先导出 JSON。'
    : (IS_IOS ? 'iPhone / iPad 请用 Safari 打开，点分享 → 添加到主屏幕。' : '安装不需要应用商店；数据仍只保存在本机。');
  return '<section class="card install-card">' +
    '<div class="row" style="align-items:flex-start"><div class="install-mark">' + icon(installed ? 'calendar' : 'install') + '</div>' +
      '<div class="grow"><div class="row between"><b style="font-size:16px">' + title + '</b><span class="pill ' + (installed ? 'ok' : 'accent') + '">' + (installed ? '独立应用' : 'PWA') + '</span></div>' +
      '<p class="small muted" style="margin-top:5px;line-height:1.55">' + text + '</p></div></div>' +
    button +
    '<p class="hint" style="margin-top:8px">' + hint + '</p>' +
  '</section>';
}

function installSteps(){
  if (IS_IOS) return [
    ['1', '用 Safari 打开本页', '微信、Chrome 内不能添加，请先复制链接到 Safari。'],
    ['2', '点底部分享按钮', '就是方框带向上箭头的图标。'],
    ['3', '选择「添加到主屏幕」', '确认名称后点「添加」，桌面就会出现上电课表。']
  ];
  if (IS_ANDROID) return [
    ['1', '用 Chrome 打开本页', '其他浏览器可能没有安装入口。'],
    ['2', '点右上角「⋮」菜单', '选择「安装应用」或「添加到主屏幕」。'],
    ['3', '确认安装', '之后从桌面图标打开，就是独立窗口。']
  ];
  return [
    ['1', '看地址栏右侧', 'Chrome / Edge 出现安装图标时，直接点它。'],
    ['2', '或打开浏览器菜单', '选择「安装上电课表 / 安装应用」。'],
    ['3', '确认安装', '会作为独立窗口打开，并可固定到程序坞或任务栏。']
  ];
}

function openInstallHelp(){
  const steps = installSteps().map(s =>
    '<div class="install-step"><i>' + s[0] + '</i><div><b>' + s[1] + '</b><p>' + s[2] + '</p></div></div>'
  ).join('');
  openSheet(sheetHead('安装到桌面') +
    '<div class="install-hero"><div class="install-mark">' + icon('install') + '</div><div><b style="font-size:17px">上电课表 · PWA</b><p class="small muted" style="margin-top:4px">可安装、可离线；不需要应用商店。</p></div></div>' +
    '<div class="install-steps">' + steps + '</div>' +
    (IS_IOS ? '<button class="btn soft block" style="margin-top:12px" data-action="copy-link">' + icon('link') + '复制链接去 Safari 打开</button>' : '') +
    '<p class="hint" style="margin-top:12px">安装后课表离线可看；课表、待办等数据只存在本机。清除浏览器网站数据或卸载会丢失，建议在「我的 → 数据」里导出 JSON 备份。</p>'
  );
}

async function installPWA(){
  if (isStandalone()) { toast('已经在独立窗口中运行'); return; }
  if (deferredInstallPrompt) {
    const promptEvent = deferredInstallPrompt;
    deferredInstallPrompt = null;
    try {
      promptEvent.prompt();
      const choice = await promptEvent.userChoice;
      toast(choice && choice.outcome === 'accepted' ? '正在安装…' : '已取消安装');
    } catch (e) {
      openInstallHelp();
    }
    render();
    return;
  }
  openInstallHelp();
}

async function checkForUpdates(){
  if (!('serviceWorker' in navigator)) { toast('当前浏览器不支持离线缓存'); return; }
  try {
    const reg = swRegistration || await navigator.serviceWorker.getRegistration();
    if (!reg) { toast('离线缓存尚未就绪，请联网刷新一次'); return; }
    await reg.update();
    toast('已检查更新，下次打开生效');
  } catch (e) {
    toast('检查更新失败，请稍后再试');
  }
}

function fallbackCopy(text, done){
  const ta = document.createElement('textarea');
  ta.value = text;
  ta.setAttribute('readonly', '');
  ta.style.position = 'fixed';
  ta.style.left = '-9999px';
  ta.style.opacity = '0';
  document.body.appendChild(ta);
  ta.select();
  try { document.execCommand('copy'); done(); } catch (e) { alert(text); }
  ta.remove();
}

function copyCurrentLink(){
  const text = location.href;
  const done = () => toast('链接已复制，请到 Safari 打开');
  if (navigator.clipboard && window.isSecureContext) {
    navigator.clipboard.writeText(text).then(done).catch(() => fallbackCopy(text, done));
  } else {
    fallbackCopy(text, done);
  }
}

async function registerServiceWorker(){
  if (!('serviceWorker' in navigator)) return;
  if (location.protocol !== 'https:' && !['localhost', '127.0.0.1', '::1'].includes(location.hostname)) return;
  try {
    swRegistration = await navigator.serviceWorker.register('sw.js');
    swRegistration.addEventListener('updatefound', () => {
      const worker = swRegistration.installing;
      if (!worker) return;
      worker.addEventListener('statechange', () => {
        if (worker.state === 'installed' && navigator.serviceWorker.controller) {
          toast('新版本已缓存，下次打开生效');
        }
      });
    });
  } catch (e) {
    console.warn('Service worker registration failed', e);
  }
}

function viewProfile(){
  const s = settings();
  const totalCredits = 0;
  return '<section class="card"><div class="row"><div class="avatar">' + esc((s.studentName||'上').slice(0,1)) + '</div><div class="grow"><b style="font-size:20px">' + esc(s.studentName) + '</b><p class="small muted" style="margin-top:4px">' + esc(s.studentID) + '</p><p class="small" style="margin-top:4px;color:var(--accent)">' + esc(s.semesterName) + '</p></div></div>' +
    '<div class="stat-grid" style="margin-top:16px"><div class="stat"><b>' + state.courses.length + '</b><span>门课程</span></div><div class="stat"><b>' + state.resources.length + '</b><span>个资源</span></div><div class="stat"><b>' + state.todos.filter(t=>!t.done).length + '</b><span>待办</span></div><div class="stat"><b>' + (state.plans||[]).length + '</b><span>路线</span></div></div></section>' +
    installCardHTML() +
    '<section class="card"><div class="section-head" style="margin:0 0 12px"><h3>学期与个人信息</h3></div>' +
      '<div class="field"><label>姓名</label><input class="input" data-setting="studentName" value="' + esc(s.studentName) + '"></div>' +
      '<div class="field"><label>学号</label><input class="input" data-setting="studentID" value="' + esc(s.studentID) + '"></div>' +
      '<div class="field"><label>学期名称</label><input class="input" data-setting="semesterName" value="' + esc(s.semesterName) + '"></div>' +
      '<div class="inline"><div class="field"><label>开学日期</label><input type="date" class="input" data-setting="semesterStart" value="' + esc(s.semesterStart) + '"></div>' +
      '<div class="field"><label>总周数</label><input type="number" min="1" max="30" class="input" data-setting="totalWeeks" value="' + s.totalWeeks + '"></div></div>' +
      '<p class="hint">修改后自动保存，课表周次会同步更新。</p></section>' +
    '<section class="card"><div class="row between"><div><b>外观主题</b><p class="small muted" style="margin-top:3px">' + (THEMES[s.theme]||THEMES.dawn).name + ' · ' + (s.customBg?'已设置自定义背景':'6 套主题') + '</p></div><button class="btn soft" data-action="theme">更换</button></div>' +
      '<div class="row wrap" style="margin-top:12px">' + Object.entries(THEMES).map(([k,t])=>'<span class="swatch '+(s.theme===k?'on':'')+'" style="--s:linear-gradient(145deg,'+t.a+','+t.b+')" title="'+t.name+'"></span>').join('') + '</div></section>' +
    '<section class="card"><div class="section-head" style="margin:0 0 12px"><h3>数据</h3></div>' +
      '<div class="row wrap"><button class="btn soft" data-action="export">' + icon('download') + '导出 JSON</button><button class="btn soft" data-action="import-json">' + icon('upload') + '导入备份</button><button class="btn danger" data-action="reset">恢复示例</button><button class="btn danger" data-action="clear">清空全部</button></div>' +
      '<p class="hint" style="margin-top:12px">数据只保存在本机浏览器/应用内，不上传服务器。卸载应用会清除数据，重要课表请导出备份。</p></section>' +
    '<section class="card"><div class="section-head" style="margin:0 0 10px"><h3>关于</h3></div><p class="small muted" style="line-height:1.7">上电课表 0.1 跨平台版 · 非学校官方 App。教务系统、校园邮箱通过官方网页登录；不代理、不破解、不上传账号密码。</p>' +
      '<div class="row" style="margin-top:10px"><span class="pill">Android</span><span class="pill">Windows</span><span class="pill">本地数据</span></div></section>';
}

let editingCourseId = null;

function openSheet(html){
  const modal = $('#modal');
  modal.innerHTML = '<div class="sheet">' + html + '</div>';
  modal.hidden = false;
  document.body.style.overflow = 'hidden';
}
function closeSheet(){
  $('#modal').hidden = true;
  $('#modal').innerHTML = '';
  document.body.style.overflow = '';
}
function sheetHead(title){
  return '<div class="sheet-head"><h3>' + title + '</h3><button class="mini-btn" data-action="close-sheet">' + icon('close') + '</button></div>';
}
function options(n, selected, labels){
  let s = '';
  for (let i=1;i<=n;i++) s += '<option value="' + i + '"' + (i===selected?' selected':'') + '>' + (labels?labels[i-1]:i) + '</option>';
  return s;
}

function openCourseEditor(id){
  editingCourseId = id || null;
  const c = id ? courseById(id) : {name:'',teacher:'',room:'',weekday:1,start:1,end:2,weeks:Array.from({length:Math.min(16,settings().totalWeeks)},(_,i)=>i+1),color:PALETTE[state.courses.length%PALETTE.length]};
  if (!c) return;
  const weeks = new Set(c.weeks || []);
  let weekGrid = '';
  for (let i=1;i<=settings().totalWeeks;i++) weekGrid += '<button class="week-num ' + (weeks.has(i)?'on':'') + '" data-week-toggle="' + i + '">' + i + '</button>';
  openSheet(sheetHead(id?'编辑课程':'添加课程') +
    '<div class="field"><label>课程名称</label><input id="ce-name" class="input" value="' + esc(c.name) + '" placeholder="例：高等数学A(1)"></div>' +
    '<div class="inline"><div class="field"><label>教师姓名</label><input id="ce-teacher" class="input" value="' + esc(c.teacher||'') + '" placeholder="教师"></div>' +
    '<div class="field"><label>上课教室</label><input id="ce-room" class="input" value="' + esc(c.room||'') + '" placeholder="例：三教411"></div></div>' +
    '<div class="inline"><div class="field"><label>星期</label><select id="ce-day" class="input">' + options(7,c.weekday,DAY_NAMES) + '</select></div>' +
    '<div class="field"><label>节次</label><div class="row"><select id="ce-start" class="input">' + options(13,c.start,PERIODS.map((p,i)=>'第'+(i+1)+'节')) + '</select><span class="muted">—</span><select id="ce-end" class="input">' + options(13,c.end,PERIODS.map((p,i)=>'第'+(i+1)+'节')) + '</select></div></div></div>' +
    '<div class="field"><label>上课周次</label><div class="weeks" id="ce-weeks">' + weekGrid + '</div>' +
      '<div class="row" style="margin-top:8px"><button class="btn ghost" data-action="weeks-all">全选</button><button class="btn ghost" data-action="weeks-odd">单周</button><button class="btn ghost" data-action="weeks-even">双周</button><button class="btn ghost" data-action="weeks-none">清空</button></div></div>' +
    '<div class="field"><label>课程颜色</label><div class="swatches">' + PALETTE.map(hex=>'<button class="swatch '+(hex===c.color?'on':'')+'" style="--s:'+hex+'" data-color="'+hex+'"></button>').join('') + '</div></div>' +
    '<button class="btn block" data-action="save-course">保存课程</button>' +
    (id?'<button class="btn danger block" style="margin-top:9px" data-action="delete-course">删除课程</button>':'')
  );
}

function openTheme(){
  const cur = settings().theme, bg = settings().customBg;
  const cards = Object.entries(THEMES).map(([k,t]) =>
    '<button class="theme-card '+(cur===k?'on':'')+'" data-theme="'+k+'">' +
      '<div class="theme-preview" style="--a:'+t.a+';--b:'+t.b+';--h:'+t.h+'"><i class="w60"></i><i class="w40"></i><div class="mini"><i></i><i class="hot"></i><i></i></div></div>' +
      '<div class="theme-name">'+t.name+'<span>'+(cur===k?'使用中':'')+'</span></div></button>'
  ).join('');
  openSheet(sheetHead('主题与背景') +
    '<p class="small muted" style="margin:-4px 0 14px">给课表换一种心情，也可以从相册选一张自己的照片。</p>' +
    '<div class="theme-grid">' + cards + '</div>' +
    '<div class="divider"></div>' +
    '<div class="custom-bg"><div class="thumb" style="'+(bg?'background-image:url('+bg+')':'')+'"></div><div class="grow"><b style="font-size:13px">自定义背景</b><p class="small muted" style="margin-top:3px">从相册选一张照片，自动压缩后只保存在本机。</p></div></div>' +
    '<div class="row" style="margin-top:10px"><button class="btn soft grow" data-action="pick-bg">' + icon('upload') + '选择图片</button>' + (bg?'<button class="btn danger" data-action="remove-bg">移除</button>':'') + '</div>' +
    '<p class="hint" style="margin-top:12px">背景图片会压缩到 1280px 内，保存在本地存储；不会上传。</p>'
  );
}

function parseImport(text){
  const rows = [];
  String(text || '').split(/\r?\n/).forEach(raw => {
    const line = raw.trim(); if (!line || /课程名称|教师|教室|节次/.test(line) && line.split(/[|｜\t]/).length < 4) return;
    let parts = line.split(/\s*[|｜\t]\s*/).filter(Boolean);
    if (parts.length < 4) return;
    const name = parts[0].trim(), teacher = (parts[1]||'').trim(), room = (parts[2]||'').trim();
    let when = parts[3].trim(), weeksText = (parts[4]||'').trim();
    if (!/周/.test(when) && parts[4]) { when = parts[4]; weeksText = parts[5] || ''; }
    const dm = when.match(/(?:周|星期|礼拜)([一二三四五六日天])/);
    if (!dm) return;
    const day = '一二三四五六日'.indexOf(dm[1]) + 1 || 7;
    let start = 0, end = 0;
    const span = when.match(/(\d+)\s*[-~至]\s*(\d+)\s*节/);
    if (span) { start = +span[1]; end = +span[2]; }
    else { const one = when.match(/第?\s*(\d+)\s*节/); if (one) { start = end = +one[1]; } }
    if (!start) return;
    const weeks = parseWeeks(weeksText || ('1-' + settings().totalWeeks));
    rows.push({id:uid(),name,teacher,room,weekday:day,start,end,weeks,color:PALETTE[rows.length%PALETTE.length]});
  });
  return rows;
}
function openImport(){
  openSheet(sheetHead('导入课表') +
    '<p class="small muted" style="margin:-4px 0 10px">从教务系统复制课程行，格式：课程 | 教师 | 教室 | 周一 1-2节 | 1-16周。也可以先在 Excel 里整理。</p>' +
    '<div class="field"><textarea id="import-text" placeholder="高等数学A(1) | 贺君燕 | 三教411 | 周一 3-4节 | 3-18周&#10;大学英语B听说 | 付宁 | 三教208 | 周四 1-2节 | 3-18周"></textarea></div>' +
    '<label class="row small" style="gap:7px;margin-bottom:12px"><input id="import-replace" type="checkbox" checked> 覆盖现有课表（取消则追加）</label>' +
    '<button class="btn block" data-action="save-import">' + icon('upload') + '解析并导入</button>' +
    '<p class="hint" style="margin-top:10px">Android/Windows 目前使用粘贴导入；教务系统网页登录仍在手机/电脑浏览器完成。图片识别暂未包含在跨平台版。</p>'
  );
}

function openTodoEditor(id){
  const t = id ? state.todos.find(x=>x.id===id) : {title:'',courseName:'',priority:1,due:dateKey(new Date()),done:false};
  if (!t) return;
  openSheet(sheetHead(id?'编辑待办':'添加待办') +
    '<div class="field"><label>待办内容</label><input id="te-title" class="input" value="' + esc(t.title) + '" placeholder="例：完成高数第 10 章习题"></div>' +
    '<div class="inline"><div class="field"><label>关联课程</label><input id="te-course" class="input" value="' + esc(t.courseName||'') + '" placeholder="可选"></div>' +
    '<div class="field"><label>截止日期</label><input id="te-due" type="date" class="input" value="' + esc(t.due||'') + '"></div></div>' +
    '<div class="field"><label>优先级</label><select id="te-priority" class="input"><option value="0"'+(t.priority===0?' selected':'')+'>低</option><option value="1"'+(t.priority===1?' selected':'')+'>普通</option><option value="2"'+(t.priority===2?' selected':'')+'>重要</option></select></div>' +
    '<button class="btn block" data-action="save-todo" data-id="' + (id||'') + '">保存待办</button>' +
    (id?'<button class="btn danger block" style="margin-top:9px" data-action="delete-todo-editor" data-id="'+id+'">删除待办</button>':'')
  );
}

function openResourceEditor(){
  openSheet(sheetHead('添加学习资源') +
    '<div class="field"><label>标题</label><input id="re-title" class="input" placeholder="例：高等数学 · 同步辅导"></div>' +
    '<div class="field"><label>链接</label><input id="re-url" class="input" placeholder="https://..." inputmode="url"></div>' +
    '<div class="inline"><div class="field"><label>平台</label><select id="re-provider" class="input"><option>智慧树</option><option>学习通</option><option>中国大学MOOC</option><option>其他</option></select></div>' +
    '<div class="field"><label>关联课程</label><select id="re-course" class="input"><option value="">不关联</option>' + state.courses.map(c=>'<option>'+esc(c.name)+'</option>').join('') + '</select></div></div>' +
    '<button class="btn block" data-action="save-resource">保存资源</button>'
  );
}

function openPlanEditor(){
  openSheet(sheetHead('制定复习路线') +
    '<p class="small muted" style="margin:-4px 0 12px">把大目标拆成每天能完成的小步，自动生成 4 个阶段和待办。</p>' +
    '<div class="field"><label>复习课程</label><select id="pe-course" class="input">' + state.courses.map(c=>'<option>'+esc(c.name)+'</option>').join('') + '</select></div>' +
    '<div class="field"><label>考试日期</label><input id="pe-exam" type="date" class="input" value="' + dateKey(addDays(new Date(),30)) + '"></div>' +
    '<div class="card tight" style="margin-bottom:12px"><b style="font-size:12px">将自动生成</b>' +
      [['诊断','用一套真题定位薄弱章节，整理错题清单。'],['基础回顾','按章节过一遍核心概念、公式与典型例题。'],['专题突破','针对高频考点做专题练习，每个专题至少 20 题。'],['模拟冲刺','隔天一套模拟卷，严格计时并复盘。']].map((s,i)=>'<div class="row" style="padding:7px 0;border-top:1px solid var(--line)"><span class="pill accent">'+(i+1)+'</span><div><b style="font-size:12px">'+s[0]+'</b><small class="muted" style="display:block;font-size:10px;margin-top:2px">'+s[1]+'</small></div></div>').join('') + '</div>' +
    '<button class="btn block" data-action="save-plan">生成复习路线</button>'
  );
}

function openExternal(url){
  if (!url) return;
  if (window.desktop && window.desktop.openExternal) { window.desktop.openExternal(url); return; }
  if (window.Android && window.Android.openUrl) { window.Android.openUrl(url); return; }
  window.open(url, '_blank', 'noopener');
}
function exportJSON(){
  const text = JSON.stringify(state, null, 2);
  if (window.Android && window.Android.saveText) { window.Android.saveText('suep-timetable-backup.json', text); toast('已准备保存备份'); return; }
  const blob = new Blob([text], {type:'application/json'});
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob);
  a.download = 'suep-timetable-backup.json';
  a.click(); setTimeout(()=>URL.revokeObjectURL(a.href), 3000);
  toast('已导出备份');
}
function importJSON(file){
  const reader = new FileReader();
  reader.onload = () => {
    try {
      const d = JSON.parse(reader.result);
      if (!d || !Array.isArray(d.courses)) throw new Error('格式不正确');
      state = Object.assign(defaultState(), d);
      saveState(); applyTheme(); render(); toast('已导入备份');
    } catch(e){ alert('导入失败：' + e.message); }
  };
  reader.readAsText(file);
}
function compressImage(file){
  const reader = new FileReader();
  reader.onload = () => {
    const img = new Image();
    img.onload = () => {
      const max = 1280;
      const scale = Math.min(1, max / Math.max(img.width, img.height));
      const canvas = document.createElement('canvas');
      canvas.width = Math.round(img.width * scale); canvas.height = Math.round(img.height * scale);
      canvas.getContext('2d').drawImage(img, 0, 0, canvas.width, canvas.height);
      settings().customBg = canvas.toDataURL('image/jpeg', .78);
      saveState(); applyTheme(); closeSheet(); render(); toast('背景已保存');
    };
    img.src = reader.result;
  };
  reader.readAsDataURL(file);
}

function render(){
  applyTheme();
  renderTopbar();
  renderTabbar();
  const views = {timetable:viewTimetable,study:viewStudy,todo:viewTodo,mail:viewMail,profile:viewProfile};
  $('#view').innerHTML = (views[currentTab] || viewTimetable)();
  if (currentTab === 'timetable') {
    requestAnimationFrame(() => {
      const wrap = $('#week-pills'), cur = $('.week-pill.current');
      if (wrap && cur) wrap.scrollLeft = Math.max(0, cur.offsetLeft - 16);
    });
  }
}

function syncURL(){
  if (location.protocol === 'file:') return;
  try {
    const url = new URL(location.href);
    if (currentTab === 'timetable') url.searchParams.delete('tab');
    else url.searchParams.set('tab', currentTab);
    history.replaceState(null, '', url.pathname + url.search + url.hash);
  } catch (e) {}
}

function navigate(tab){
  if (!['timetable','study','todo','mail','profile'].includes(tab)) tab = 'timetable';
  currentTab = tab;
  if (tab === 'timetable' && !viewWeek) viewWeek = currentWeek();
  syncURL();
  render();
  window.scrollTo({top:0,behavior:'smooth'});
}

document.addEventListener('click', e => {
  const tab = e.target.closest('[data-tab]');
  if (tab) { navigate(tab.dataset.tab); return; }
  const week = e.target.closest('[data-week]');
  if (week) { viewWeek = +week.dataset.week; render(); return; }
  const filter = e.target.closest('[data-filter]');
  if (filter) { todoFilter = filter.dataset.filter; render(); return; }
  const theme = e.target.closest('[data-theme]');
  if (theme) { closeSheet(); setTheme(theme.dataset.theme); return; }
  const color = e.target.closest('[data-color]');
  if (color) { $$('.swatch').forEach(x=>x.classList.remove('on')); color.classList.add('on'); return; }
  const wt = e.target.closest('[data-week-toggle]');
  if (wt) { wt.classList.toggle('on'); return; }
  if (e.target.closest('[data-action="close-sheet"]') || e.target.id === 'modal') { closeSheet(); return; }
  const el = e.target.closest('[data-action]');
  if (!el) return;
  const action = el.dataset.action;
  if (action === 'theme') openTheme();
  else if (action === 'install-pwa') installPWA();
  else if (action === 'check-update') checkForUpdates();
  else if (action === 'copy-link') copyCurrentLink();
  else if (action === 'add-course') openCourseEditor(null);
  else if (action === 'edit-course') openCourseEditor(el.dataset.id);
  else if (action === 'prev-week') { viewWeek = Math.max(1, (viewWeek||currentWeek())-1); render(); }
  else if (action === 'next-week') { viewWeek = Math.min(settings().totalWeeks, (viewWeek||currentWeek())+1); render(); }
  else if (action === 'import') openImport();
  else if (action === 'add-todo') openTodoEditor(null);
  else if (action === 'toggle-todo') { const t=state.todos.find(x=>x.id===el.dataset.id); if(t){t.done=!t.done;saveState();render();} }
  else if (action === 'delete-todo') { if(confirm('删除这条待办？')){state.todos=state.todos.filter(x=>x.id!==el.dataset.id);saveState();render();} }
  else if (action === 'add-resource') openResourceEditor();
  else if (action === 'open-resource') { const r=state.resources.find(x=>x.id===el.dataset.id); openExternal(r&&r.url); }
  else if (action === 'delete-resource') { if(confirm('删除这个资源？')){state.resources=state.resources.filter(x=>x.id!==el.dataset.id);saveState();render();} }
  else if (action === 'add-plan') openPlanEditor();
  else if (action === 'delete-plan') { if(confirm('删除这条复习路线及其待办？')){state.plans=(state.plans||[]).filter(p=>p.id!==el.dataset.id);state.todos=state.todos.filter(t=>t.planId!==el.dataset.id);saveState();render();} }
  else if (action === 'open-mail') openExternal('https://mail.shiep.edu.cn');
  else if (action === 'save-mail') { settings().mailAddress=$('#mail-address').value.trim();saveState();toast('邮箱地址已保存'); }
  else if (action === 'export') exportJSON();
  else if (action === 'import-json') $('#fileInput').click();
  else if (action === 'reset') { if(confirm('恢复示例数据？当前课表会被覆盖。')){state=defaultState();saveState();applyTheme();render();toast('已恢复示例数据');} }
  else if (action === 'clear') { if(confirm('清空全部课表、待办和资源？此操作不可撤销。')){state={settings:settings(),courses:[],todos:[],resources:[],plans:[]};saveState();render();toast('已清空');} }
  else if (action === 'pick-bg') $('#imageInput').click();
  else if (action === 'remove-bg') { settings().customBg='';saveState();closeSheet();applyTheme();render(); }
  else if (action === 'weeks-all') $$('.week-num').forEach(x=>x.classList.add('on'));
  else if (action === 'weeks-odd') $$('.week-num').forEach(x=>x.classList.toggle('on', (+x.dataset.weekToggle)%2===1));
  else if (action === 'weeks-even') $$('.week-num').forEach(x=>x.classList.toggle('on', (+x.dataset.weekToggle)%2===0));
  else if (action === 'weeks-none') $$('.week-num').forEach(x=>x.classList.remove('on'));
  else if (action === 'save-course') saveCourse();
  else if (action === 'delete-course') { if(confirm('删除这门课程？')){state.courses=state.courses.filter(c=>c.id!==editingCourseId);saveState();closeSheet();render();} }
  else if (action === 'save-import') doImport();
  else if (action === 'save-todo') saveTodo(el.dataset.id);
  else if (action === 'delete-todo-editor') { state.todos=state.todos.filter(x=>x.id!==el.dataset.id);saveState();closeSheet();render(); }
  else if (action === 'save-resource') saveResource();
  else if (action === 'save-plan') savePlan();
});

document.addEventListener('change', e => {
  const f = e.target.closest('[data-setting]');
  if (f) {
    const key = f.dataset.setting;
    settings()[key] = key === 'totalWeeks' ? Math.max(1, Math.min(30, +f.value || 20)) : f.value;
    if (key === 'semesterStart' || key === 'totalWeeks') viewWeek = currentWeek();
    saveState(); render(); return;
  }
  if (e.target.id === 'fileInput' && e.target.files[0]) { importJSON(e.target.files[0]); e.target.value=''; }
  if (e.target.id === 'imageInput' && e.target.files[0]) { compressImage(e.target.files[0]); e.target.value=''; }
});

function saveCourse(){
  const name = $('#ce-name').value.trim();
  if (!name) { alert('请填写课程名称'); return; }
  const start = +$('#ce-start').value, end = +$('#ce-end').value;
  const weeks = $$('.week-num.on').map(x=>+x.dataset.weekToggle).sort((a,b)=>a-b);
  if (!weeks.length) { alert('请至少选择一个上课周次'); return; }
  const color = $('.swatch.on')?.dataset.color || PALETTE[0];
  const data = {name,teacher:$('#ce-teacher').value.trim(),room:$('#ce-room').value.trim(),weekday:+$('#ce-day').value,start:Math.min(start,end),end:Math.max(start,end),weeks,color};
  if (editingCourseId) Object.assign(courseById(editingCourseId), data);
  else state.courses.push(Object.assign({id:uid()}, data));
  saveState(); closeSheet(); render(); toast('课程已保存');
}
function doImport(){
  const rows = parseImport($('#import-text').value);
  if (!rows.length) { alert('没有识别到课程。请按「课程 | 教师 | 教室 | 周一 1-2节 | 1-16周」每行一门填写。'); return; }
  const replace = $('#import-replace').checked;
  state.courses = replace ? rows : state.courses.concat(rows);
  saveState(); closeSheet(); render(); toast('已导入 ' + rows.length + ' 门次课程');
}
function saveTodo(id){
  const title = $('#te-title').value.trim();
  if (!title) { alert('请填写待办内容'); return; }
  const data = {title,courseName:$('#te-course').value.trim(),due:$('#te-due').value,priority:+$('#te-priority').value,done:false};
  if (id) Object.assign(state.todos.find(x=>x.id===id), data);
  else state.todos.push(Object.assign({id:uid()}, data));
  saveState(); closeSheet(); render(); toast('待办已保存');
}
function saveResource(){
  const title = $('#re-title').value.trim(), url = $('#re-url').value.trim();
  if (!title || !url) { alert('请填写标题和链接'); return; }
  if (!/^https?:\/\//i.test(url)) { alert('链接需要以 http:// 或 https:// 开头'); return; }
  state.resources.push({id:uid(),title,url,provider:$('#re-provider').value,courseName:$('#re-course').value});
  saveState(); closeSheet(); render(); toast('资源已添加');
}
function savePlan(){
  const course = $('#pe-course').value;
  const exam = $('#pe-exam').value;
  if (!course || !exam) { alert('请选择课程和考试日期'); return; }
  const stages = [
    {title:'诊断',detail:'用一套真题定位薄弱章节，整理错题清单。'},
    {title:'基础回顾',detail:'按章节过一遍核心概念、公式与典型例题。'},
    {title:'专题突破',detail:'针对高频考点做专题练习，每个专题至少 20 题。'},
    {title:'模拟冲刺',detail:'隔天一套模拟卷，严格计时并复盘。'}
  ];
  const plan = {id:uid(),title:course + ' · 期末冲刺',courseName:course,examDate:exam,stages};
  state.plans = state.plans || []; state.plans.push(plan);
  const start = new Date(); const end = parseDate(exam);
  const total = Math.max(1, Math.round((end - start) / 86400000));
  stages.forEach((s,i) => {
    const due = addDays(start, Math.round(total * (i+1) / 4));
    state.todos.push({id:uid(),title:course + ' · ' + s.title, courseName:course, priority:1, due:dateKey(due), done:false, planId:plan.id, stageTitle:s.title});
  });
  saveState(); closeSheet(); render(); toast('复习路线已生成，4 个阶段已加入待办');
}

document.addEventListener('keydown', e => { if (e.key === 'Escape') closeSheet(); });
window.addEventListener('resize', () => {});

window.addEventListener('beforeinstallprompt', e => {
  e.preventDefault();
  deferredInstallPrompt = e;
  if (document.readyState !== 'loading' && $('#view')) {
    renderTopbar();
    if (currentTab === 'profile') render();
  }
});
window.addEventListener('appinstalled', () => {
  deferredInstallPrompt = null;
  syncStandaloneClass();
  toast('已安装到桌面');
  render();
});
const standaloneQuery = window.matchMedia('(display-mode: standalone)');
const onStandaloneChange = () => { syncStandaloneClass(); if ($('#view')) render(); };
if (standaloneQuery.addEventListener) standaloneQuery.addEventListener('change', onStandaloneChange);
else if (standaloneQuery.addListener) standaloneQuery.addListener(onStandaloneChange);

window.addEventListener('offline', () => toast('当前离线，已显示离线缓存'));
window.addEventListener('online', () => toast('网络已恢复'));

window.addEventListener('DOMContentLoaded', () => { syncStandaloneClass(); applyTheme(); render(); registerServiceWorker(); });
applyTheme();
render();
registerServiceWorker();
