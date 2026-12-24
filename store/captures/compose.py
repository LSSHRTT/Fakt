import base64
d='/tmp/claude-0/s/863262074015/scratchpad/cap14/'; A='/home/user/Fakt/app/assets/'
u=lambda p:'file://'+p
P=[
('1','📸 Une photo suffit','Tu paies<br><b>trop cher ?</b>','Réponse claire en une phrase.','c_mobile','fakto_happy'),
('2','💸 En un coup d’œil','Vois ce que tu<br><b>peux récupérer.</b>','Et par quelle facture commencer.','c_home',''),
('3','⚡ Forfait · box · électricité · gaz','Toutes tes factures.<br><b>Triées pour toi.</b>','Celles qui peuvent baisser en premier.','c_bills',''),
('4','🔎 PDF, photo, plusieurs pages','Scanne.<br><b>Fakto lit pour toi.</b>','Une erreur ? Tu corriges.','r_lecture','fakto_searching'),
('5','📅 Abonnements et échéances','Tes abonnements<br><b>au même endroit.</b>','Et les dates à ne pas rater.','c_cal',''),
('6','🤝 Sans fausse économie','Bien placé ?<br><b>On te le dit aussi.</b>','Quand ton prix est bon.','c_ok','fakto_ok'),
]
css='''@font-face{font-family:Sora;src:url(%s);font-weight:100 800}*{box-sizing:border-box;margin:0}
body{width:1320px;height:2868px;overflow:hidden;font-family:Sora;color:#F4FFF9;position:relative;background:radial-gradient(1100px 760px at 18%% -4%%,#0E6B45 0,transparent 70%%),radial-gradient(900px 1100px at 108%% 62%%,#083a3a 0,transparent 70%%),#010604}
.pill{display:inline-block;background:#1BFF8B;color:#02140b;font-weight:700;font-size:42px;padding:20px 40px;border-radius:60px;box-shadow:0 0 70px #1bff8b66}
.t{position:absolute;left:0;right:0;top:150px;text-align:center}
h1{font-size:122px;line-height:1.1;letter-spacing:-.045em;font-weight:800;margin-top:46px}h1 b{background:linear-gradient(90deg,#1BFF8B,#8DFFCB);-webkit-background-clip:text;color:transparent;font-weight:800;padding-bottom:.12em}
p{font-size:50px;color:#B7CFC4;margin-top:26px;font-weight:500}
.ph{position:absolute;left:155px;top:800px;width:1010px;border:16px solid #4a514e;outline:3px solid #1f2422;border-radius:150px;background:#000;box-shadow:0 0 170px #1bff8b40;overflow:hidden}
.ph img{display:block;width:100%%}
.sb{position:absolute;top:0;left:0;right:0;height:140px;font-weight:700;font-size:44px}.sb span{position:absolute;left:104px;top:44px}.isl{position:absolute;left:50%%;top:32px;width:300px;height:84px;margin-left:-150px;background:#000;border-radius:50px}
.sb svg{position:absolute;right:92px;top:50px}
.fk{position:absolute;width:350px;right:-4px;top:645px;filter:drop-shadow(0 24px 50px #000a)}
'''%u(A+'fonts/Sora.ttf')
sig='<svg width="150" height="42" viewBox="0 0 150 42" fill="#fff"><rect x="0" y="26" width="9" height="14" rx="3"/><rect x="14" y="19" width="9" height="21" rx="3"/><rect x="28" y="11" width="9" height="29" rx="3"/><rect x="42" y="3" width="9" height="37" rx="3"/><rect x="78" y="6" width="60" height="32" rx="10" fill="none" stroke="#fff" stroke-width="4"/><rect x="84" y="12" width="48" height="20" rx="5"/><rect x="141" y="16" width="5" height="12" rx="2"/></svg>'
for n,pill,h,sub,img,fk in P:
    open(d+f's{n}.html','w').write(f'<meta charset=utf-8><style>{css}</style><div class=t><span class=pill>{pill}</span><h1>{h}</h1><p>{sub}</p></div><div class=ph><img src="{u(d+img+".png")}"><div class=sb><span>9:41</span><i class=isl></i>{sig}</div></div>'+(f'<img class=fk src="{u(A+"mascot/"+fk+".png")}">' if fk else ''))
