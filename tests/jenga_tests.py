import pathlib,subprocess,time
import os
loader=pathlib.Path(os.environ["AZURLUA_LOADER_ROOT"]).resolve()
p=pathlib.Path(__file__).resolve().parents[1];root=p/'build'/('jenga-tests-'+str(time.time_ns()));d=root/'mods/probe';d.mkdir(parents=True);(root/'runtime').mkdir()
(root/'runtime/bootstrap.lua').write_bytes((loader/'runtime/bootstrap.lua').read_bytes());(d/'mod.ini').write_text('[mod]\napi=azlua1\nid=probe\nentry=main.lua\nenabled=true\n')
for name in ['main','adapter','ownership']:(d/('production.lua'if name=='main'else name+'.lua')).write_bytes((p/'mod'/str(name+'.lua')).read_bytes())
(d/'input.lua').write_text('return {focused=function(ctx)return ctx.game.focused end,typing=function(ctx)return ctx.game.typing end}')
(d/'bridge.lua').write_text('''return {environment=function(g)assert(g.ready,'Cold game Lua access');return {}end,execute=function(g,env,source,chunk,args)
 if args then local go,initial=args[1],args[2];go.position.x=initial.x;go.position.z=initial.z;return {n=0}end
 if not g.open then return {n=0}end;return {n=2,g.page,g.controller}
end}''')
(d/'main.lua').write_text(r'''
local main=require('production')
return {on_start=function(ctx)
 local nextid=0;local function obj(t)nextid=nextid+1;t.id=nextid;return t end
 local rules=obj{items={{threshold=.9,result=2,score=1},{threshold=.5,result=1,score=1},{threshold=0,result=0,score=0}}}
 local node=obj{m_ParsedScoreRules=rules,m_AccumulatedScore=0,m_IsPlayPlayable=true,m_IsSettlementState=false}
 setmetatable(node,{__tostring=function()return 'Azur.Gameplay.Graph.Blueprint.PuzzleJengaInitNode'end})
 local closure={['<>4__this']=node};local callback={target=closure}
 local function piece()return obj{unity=true,m_IsMoving=true,m_IsFalling=false,m_HorizontalRadius=1.25,m_VerticalRadius=.4,m_MissThreshold=.5,m_CurPlaceSuccIndex=0,OnPlacementEvaluated=callback,m_SculptureGo={position={x=8,y=10,z=9}},m_InitialPosition={x=2,y=10,z=3}}end
 local c=piece();node.m_CurSculptureComponet=c
 local action={};local page={m_btnPlace={m_value=action}}
 local g={ready=false,focused=true,typing=false,open=true,page=page,controller=c,drops=0}
 g.find=function()return 'UnityObject'end;g.get=function(o,k)return o[k]end;g.set=function(o,k,v)o[k]=v end
 g.methods=function()return {{name='set_Item',params={'System.Int32','Rule'}}}end
 g.invoke=function(o,k,signature,...)
  local a={...}
  if k=='GetInstanceID'then if not o.unity then error('No instance ID')end;return o.id end
  if k=='GetHashCode'then return o.id end
  if k=='op_Implicit'then return not a[1].dead end
  if k=='get_Target'then return o.target end
  if k=='get_Count'then return #o.items end
  if k=='get_Item'then local r=o.items[a[1]+1];return {threshold=r.threshold,result=r.result,score=r.score}end
  if k=='set_Item'then o.items[a[1]+1]={threshold=a[2].threshold,result=a[2].result,score=a[2].score};return end
  if k=='Invoke'then assert(o==action);g.drops=g.drops+1;g.controller.m_IsMoving=false;g.controller.m_IsFalling=true;return end
  error('Unexpected native method '..k)
 end
 local held=false;local setting={};local states={}
 local sub={game=g,world_ready=function()return g.ready end,key_down=function(vk)return vk==120 and held end,setting=function(k,v)if setting[k]~=nil then return setting[k]end;return v end,log=function()end,report=function(s,m)states[#states+1]=s end}
 main.on_start(sub);for i=1,4 do main.on_tick(sub,.1)end;assert(c.m_HorizontalRadius==1.25,'Cold start changed minigame')
 g.ready=true;main.on_tick(sub,.1)
 assert(c.m_HorizontalRadius==0 and c.m_VerticalRadius==0 and c.m_MissThreshold==0 and rules.items[1].threshold==0,'Guarantee settings not applied')
 assert(c.m_SculptureGo.position.x==2 and c.m_SculptureGo.position.z==3 and c.m_SculptureGo.position.y==10,'Horizontal alignment changed drop height')
 assert(node.m_AccumulatedScore==0 and rules.items[1].score==1 and rules.items[2].threshold==.5,'Score/reward values were changed directly')
 for i=1,15 do main.on_tick(sub,.1)end;assert(g.drops==0,'Enabled mod auto-clicked without F9')
 held=true;for i=1,20 do main.on_tick(sub,.1)end;assert(g.drops==0,'Mouse-only module reacted to F9')
 local old=c;c=piece();node.m_CurSculptureComponet=c;g.controller=c;g.focused=false
 for i=1,15 do main.on_tick(sub,.1)end;assert(g.drops==0,'Mouse-only module clicked in the background')
 assert(c.m_HorizontalRadius==0 and c.m_SculptureGo.position.x==2,'Next piece was not automatically aligned')
 g.open=false;main.on_tick(sub,.1)
 assert(c.m_HorizontalRadius==1.25 and old.m_HorizontalRadius==1.25 and rules.items[1].threshold==.9,'Leaving minigame did not restore all owned parameters')
 g.open=true;c.m_IsMoving=true;c.m_IsFalling=false;main.on_tick(sub,.1);rules.items[1].threshold=.7;c.m_HorizontalRadius=2.5
 main.on_stop(sub);assert(rules.items[1].threshold==.7 and c.m_HorizontalRadius==2.5,'Stop replaced another writer')
 assert(c.m_VerticalRadius==.4 and c.m_MissThreshold==.5,'Stop failed to restore unchanged owned fields')
 main.on_stop(sub)
 ctx.write_state('proof.txt','PASS cold readiness, scoped perfect classification/alignment, unchanged height/score/reward rules, mouse-only/no keyboard or automatic clicks, next-piece continuation, page-exit restoration and foreign writer preservation')
end}
''',encoding='utf8')
r=subprocess.run([str(loader/'build/VMFixture.exe'),str(root)],capture_output=True,timeout=8);assert r.returncode==0,(r.stdout,r.stderr)
proof=root/'state/probe/proof.txt';assert proof.exists(),(root/'status.json').read_text(encoding='utf8');print(proof.read_text(encoding='utf8'));print('Jenga evidence:',root)
