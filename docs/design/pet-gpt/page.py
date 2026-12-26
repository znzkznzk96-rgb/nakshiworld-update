import sys,base64,html;import os;H=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,H);sys.dont_write_bytecode=True
from data import *
C={'D':'#8d97a6','C':'#3f9a58','B':'#2f78c4','A':'#7a4cc0','S':'#b98414','SS':'#c4402f','SSS':'#2a3a78'}
o=[];last=''
for i,p in enumerate(P):
    k,name,g=p[:3]
    if g!=last:
        o.append(('</div></section>' if last else '')+'<section style="--c:%s"><h2>%s</h2><div class="g">'%(C[g],GN[g]));last=g
    b=base64.b64encode(open('/tmp/petp/ref/%02d %s.png'%(i+1,name),'rb').read()).decode()
    t=''.join('<p>%s</p>'%html.escape(x) for x in prompt(p))
    o.append('<article id="%s"><img src="data:image/png;base64,%s" width="1024" height="1024" alt="지금 %s 그림"><div class="m"><h3>%s</h3><button type="button">프롬프트 복사</button></div><details><summary>글 보기</summary><div class="t">%s</div></details></article>'%(k.replace('_','-'),b,name,name,t))
o.append('</div></section>')
page='''<!DOCTYPE html>
<html lang="ko"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>펫 다시 그리기 프롬프트</title>
<meta name="claude:search" content="낚시월드 펫 스물두 마리를 GPT로 다시 그릴 때 쓰는 프롬프트 모음. 펫마다 지금 그림과 프롬프트 복사 단추가 있고, 복사한 펫은 표시가 남는다. 등급별 색 띠로 나뉜 목록 페이지.">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Do+Hyeon&family=Noto+Sans+KR:wght@400;700&display=swap">
<style>
:root{color-scheme:light dark;--bg:light-dark(#e9f1f4,#0f1c2e);--ink:light-dark(#16243a,#eef3f7);--card:light-dark(#ffffff,#1a2b42);--dim:light-dark(#4b5d74,#a9b9cc);--go:#e0592a}
:root[data-theme=light]{color-scheme:light}:root[data-theme=dark]{color-scheme:dark}
*{box-sizing:border-box;min-width:0}
body{margin:0;background:var(--bg);color:var(--ink);font:16px/1.6 "Noto Sans KR",system-ui,sans-serif;overflow-x:clip;word-break:keep-all;overflow-wrap:anywhere}
h1,h2,h3{font-family:"Do Hyeon","Noto Sans KR",sans-serif;font-weight:400;margin:0;line-height:1.1}
p{margin:0}
@media (prefers-reduced-motion:reduce){*,*::before,*::after{animation:none!important;transition:none!important}}
</style></head><body>
<style>
header{background:#14506b;color:#fff;padding:30px 16px 26px}header>div{max-width:920px;margin:0 auto}
h1{font-size:38px}ol{margin:18px 0 0;padding:0;list-style:none;display:grid;gap:10px}
li{padding:12px 14px;background:#0f3e54}li b{color:#ffd977;font-weight:700}
</style>
<header><div><h1>펫 다시 그리기 프롬프트</h1>
<ol><li><b>먼저 한 마리만</b> 뽑아서 대화로 보내 주세요. 게임에 넣어 보고 맞는지 확인한 뒤에 나머지를 뽑는 게 안전해요.</li>
<li>GPT에 <b>그 펫의 지금 그림</b>을 붙이고, 아래에서 복사한 프롬프트를 그대로 붙여 넣으면 돼요. 그림은 대화에 따로 보내 드린 파일을 쓰세요.</li>
<li>한 마리에 그림 한 장이에요. 걷기, 일하기, 재주가 한 장에 네 칸씩 들어가요.</li></ol></div></header>
<style>
main{max-width:952px;margin:0 auto;padding:4px 16px 48px}
section{margin-top:26px}h2{font-size:26px;color:#fff;background:var(--c);padding:9px 14px 7px}
.g{display:grid;gap:10px;margin-top:10px;grid-template-columns:repeat(auto-fill,minmax(min(100%,290px),1fr));align-items:start}
article{background:var(--card);padding:12px;display:grid;grid-template-columns:92px 1fr;gap:0 14px;align-items:center}
article img{width:92px;height:92px;image-rendering:pixelated}
h3{font-size:24px}.m{display:grid;gap:8px}
button{appearance:none;border:0;background:var(--go);color:#fff;font:700 16px/1 "Noto Sans KR",system-ui,sans-serif;min-height:46px;padding:0 14px;cursor:pointer}
button.ok{background:#2c7a4c}button:active{filter:brightness(.88)}button:focus-visible,summary:focus-visible{outline:3px solid #ffd977;outline-offset:2px}
details{grid-column:1/-1}summary{min-height:44px;display:flex;align-items:center;color:var(--dim);cursor:pointer;list-style:none;text-decoration:underline;text-underline-offset:4px}summary::-webkit-details-marker{display:none}
.t{display:grid;gap:12px;padding:4px 0 6px;font-size:15px;-webkit-user-select:text;user-select:text}
.f{margin-top:34px;background:var(--card);padding:18px 16px}.f h2{background:none;color:inherit;padding:0 0 10px}.f p+p{margin-top:10px}
</style>
<main>'''+''.join(o)+'''
<div class="f"><h2>잘 안 나올 때 GPT에 이렇게 말해 보세요</h2>
<p>칸이 어긋나거나 마리 수가 안 맞으면 “첫째 줄 네 칸만 크게 다시 그려 줘”라고 하고, 줄마다 한 장씩 받아도 돼요.</p>
<p>생김새가 달라지면 “첨부한 그림과 색, 장식이 달라졌어. 처음 그림 그대로 다시 그려 줘”라고 해 주세요.</p>
<p>배경에 얼룩이나 그림자가 생기면 “배경을 한 가지 색으로만 다시 칠해 줘”라고 해 주세요.</p></div>
</main>
<script>
{const K='pet-prompt-copied-v1';let done=[];try{done=JSON.parse(localStorage.getItem(K))||[]}catch(e){}
const mark=(a,b)=>{b.classList.add('ok');b.textContent='복사했어요 · 다시 복사'};
document.querySelectorAll('article').forEach(a=>{const b=a.querySelector('button'),t=a.querySelector('.t'),d=a.querySelector('details');
 if(done.includes(a.id))mark(a,b);
 b.addEventListener('click',async()=>{const s=[...t.children].map(p=>p.textContent).join('\\n\\n');let ok=false;
  try{await navigator.clipboard.writeText(s);ok=true}catch(e){const x=document.createElement('textarea');x.value=s;x.style.cssText='position:fixed;inset:0 auto auto 0;opacity:0';document.body.append(x);x.select();try{ok=document.execCommand('copy')}catch(e){}x.remove()}
  if(ok){mark(a,b);if(!done.includes(a.id)){done.push(a.id);try{localStorage.setItem(K,JSON.stringify(done))}catch(e){}}}
  else{d.open=true;const r=document.createRange();r.selectNodeContents(t);const g=getSelection();g.removeAllRanges();g.addRange(r);b.textContent='글을 골라 뒀어요. 길게 눌러 복사하세요'}})})}
</script></body></html>'''
open('/tmp/petp/index.html','w',encoding='utf-8').write(page);print(len(page)//1024,'KB')
