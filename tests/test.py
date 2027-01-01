# Test buiten het spel: nagemaakte spelfuncties om de echte mod heen. Gebruik: python test.py <luau.exe> <tijdelijke map>
import subprocess,sys,os,glob,re
D=os.path.dirname(os.path.abspath(__file__)); X=D+'/../native/scripts'; L=sys.argv[1]; T=sys.argv[2]
rd=lambda p:open(p,encoding='utf8').read().replace('--!nonstrict','')
src='local W={}\nlocal vise={}\nlocal MODS={}\nlocal cache={}\nlocal function require(n) if not cache[n] then cache[n]=MODS[n]() end return cache[n] end\n'
for p in glob.glob(X+'/lib/brandstof_*.luau'):
    k=os.path.basename(p)[:-5]
    if k!='brandstof_melding': src+=f'MODS["{k}"]=function()\n{rd(p)}\nend\n'
assert 'local WORK = 11 ' in src; src=src.replace('local WORK = 11 ','local WORK = 90 ') # hier 10 beelden per seconde, in het spel 60
# De echte omtrekken eerst los proberen; daarna krijgt Wild Hog in de nagemaakte wereld een ruim vak, want daar staan de muren en paden van de gevallen.
velden=open(X+'/lib/brandstof_lucht.luau',encoding='utf8').read(); velden=velden[velden.index('local FIELDS'):]; velden=velden[:velden.index('\n}')+2]
p=os.path.join(T,'velden_test.luau'); open(p,'w',encoding='utf8').write('local K=(function()\nlocal function require() return {} end\n'+rd(X+'/lib/brandstof_kern.luau')+'\nend)()\n'+velden+'\n'+rd(D+'/velden.luau'))
u=subprocess.run([L,p],capture_output=True,text=True,encoding='utf8'); print(u.stdout,u.stderr)
if 'velden goed' not in u.stdout: sys.exit(1)
src,k=re.subn(r'(name = "Wild Hog Airfield", x = -7245, y = 3379), edge = \{[^}]*\}',r'\1, r = 550',src); assert k==1
src+='MODS["brandstof_melding"]=function() return {new=function() return {show=function(s) W.said=s table.insert(W.all,s) end} end} end\n'
# Elke tekst die de mod laat zien staat in de woordenlijst, en niets daarin is over.
code=''.join(rd(p) for p in glob.glob(X+'/lib/brandstof_*.luau') if 'woorden' not in p); lijst=rd(X+'/lib/brandstof_woorden.luau')
woorden=re.findall(r'^\t\["([^"]+)"\] = \{',lijst,re.M); assert len(woorden)==len(set(woorden))>40
mist=[w for c in re.findall(r'\bT\(((?:if [^"]*)?"[^"]+"(?: else "[^"]+")?)',code) for w in re.findall(r'"([^"]+)"',c) if w not in woorden]; assert not mist,mist
over=[w for w in woorden if '"'+w+'"' not in code]; assert not over,over
J=D+"/../../yacht-life/scripts"
if os.path.exists(J):
    mod=lambda n,b: f'MODS["{n}"]=function()\n'+b+'\nend\n'
    src+=mod('jacht_tanken_kern',rd(J+'/lib/jacht_tanken_kern.luau'))
    src+=mod('yl_notice','return {new=function() return {show=function(s) table.insert(W.all,"J:"..s) end, clear=function() end} end}')
    src+=mod('yl_fleet','return {water=function() return nil end, ground=function() return 5 end}')
jacht='local JACHT=function(vise)\n'+rd(J+'/jacht_tanken.luau')+'\nend\n' if os.path.exists(J) else 'local JACHT=nil\n'
src+=rd(D+'/test_wereld.luau')+'\nlocal function LAAD()\n cache={} '+rd(X+'/brandstof.luau').replace('-- The general settings,','if W.inst then W.inst(ALL, BOAT, AIR) end --',1)+'\nend\n'+jacht+rd(D+'/test_gevallen.luau')
p=os.path.join(T,'brandstof_test.luau'); open(p,'w',encoding='utf8').write(src)
r=subprocess.run([L,p],capture_output=True,text=True,timeout=100); print(r.stdout[-6000:],r.stderr[-3000:])
if r.returncode: sys.exit(r.returncode)
p=os.path.join(T,'slang_test.luau'); open(p,'w',encoding='utf8').write('local Slang=(function()\n'+rd(X+'/lib/brandstof_slang.luau')+'\nend)()\n'+rd(D+'/slang.luau'))
u=subprocess.run([sys.argv[1],p],capture_output=True,text=True,encoding='utf8'); print('\n'.join(l for l in (u.stdout+u.stderr).splitlines() if not l.startswith('PUNT')))
if 'slang goed' not in u.stdout: sys.exit(1)
