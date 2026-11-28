local bridge=require('bridge')
local api={}
local env,guard,node,page,rule,unity
local function run(ctx,s,args)return bridge.execute(ctx.game,env,s,'@AzurLua/jenga',args)end
local function alive(ctx,o)
 if not o then return false end
 local ok,id=pcall(ctx.game.invoke,o,'GetInstanceID',{})
 if not ok then return true end
 return ctx.game.invoke(unity,'op_Implicit',{'UnityEngine.Object'},o)==true
end
local function restoreRule(ctx)
 if not rule then return end
 local g=ctx.game
 local ok=pcall(function()
  if g.invoke(rule.list,'get_Count',{})>rule.index then
   local r=g.invoke(rule.list,'get_Item',{'System.Int32'},rule.index)
   if g.get(r,'result')==2 and math.abs(g.get(r,'threshold')-rule.applied)<.00001 then g.set(r,'threshold',rule.original);g.invoke(rule.list,'set_Item',rule.setter,rule.index,r)end
  end
 end)
 rule=nil
 return ok
end
function api.start(ctx)
 env=bridge.environment(ctx.game);unity=ctx.game.find('UnityEngine','Object')
 local g=ctx.game
 guard=require('ownership').new(g.get,g.set,
 function(o)return alive(ctx,o)end,nil,function(o)return tostring(o)..':'..g.invoke(o,'GetHashCode',{})end)
 node=nil;page=nil;rule=nil
end
function api.pause(ctx)
 restoreRule(ctx);if guard then guard.restore()end;node=nil;page=nil
end
local function patchRule(ctx)
 local g=ctx.game;local list=g.get(node,'m_ParsedScoreRules');local id=g.invoke(list,'GetHashCode',{})
 if rule and rule.id~=id then restoreRule(ctx)end
 if not rule then
  for i=0,g.invoke(list,'get_Count',{})-1 do local r=g.invoke(list,'get_Item',{'System.Int32'},i)
   if g.get(r,'result')==2 and g.get(r,'score')>0 then
    local setter;for _,m in ipairs(g.methods(list))do if m.name=='set_Item'and m.params[1]=='System.Int32'then setter=m.params;break end end
    assert(setter,'Placement rule setter unavailable');rule={list=list,id=id,index=i,original=g.get(r,'threshold'),applied=0,setter=setter};break
   end
  end
  assert(rule,'Native success rule unavailable')
 end
 local r=g.invoke(rule.list,'get_Item',{'System.Int32'},rule.index)
 assert(g.get(r,'result')==2,'Placement rules changed; retry this game')
 local current=g.get(r,'threshold');if math.abs(current-rule.applied)>.00001 then rule.original=current end
 if current~=0 then g.set(r,'threshold',0);g.invoke(rule.list,'set_Item',rule.setter,rule.index,r)end
end
function api.update(ctx)
 local g=ctx.game
 local rows=run(ctx,[=[local p=C_UIMgr.GetPage('pageDieDieLe');if not p or not p.bOpen then return end;local a=CS.UnityEngine.Resources.FindObjectsOfTypeAll(typeof(CS.Azur.Gameplay.Graph.Blueprint.PlayableItemControllerComponet));local rows={p};for i=0,a.Length-1 do if a[i].gameObject.activeInHierarchy then rows[#rows+1]=a[i]end end;return table.unpack(rows)]=])
 if not rows[1]then api.pause(ctx);return {state='waiting_game'}end;page=rows[1]
 if not node then
  for i=2,rows.n do local c=rows[i];local callback=g.get(c,'OnPlacementEvaluated')
   if callback then local target=g.invoke(callback,'get_Target',{});local ok,value=pcall(g.get,target,'<>4__this');if ok and value and tostring(value)=='Azur.Gameplay.Graph.Blueprint.PuzzleJengaInitNode'then node=value;break end end
  end
 end
 if not node then return {state='waiting_piece'}end
 if g.get(node,'m_IsSettlementState')or not g.get(node,'m_IsPlayPlayable')then api.pause(ctx);return {state='finished'}end
 -- Keep the native placement and settlement flow; change only alignment and its classification threshold.
 patchRule(ctx)
 local c=g.get(node,'m_CurSculptureComponet');if not alive(ctx,c)then return {state='waiting_piece'}end
 if g.get(c,'m_IsMoving')or g.get(c,'m_IsFalling')then
  guard.set(c,'m_HorizontalRadius',0);guard.set(c,'m_VerticalRadius',0);guard.set(c,'m_MissThreshold',0)
  run(ctx,[=[local go,initial=__args[0],__args[1];local p=go.transform.position;go.transform.position=CS.UnityEngine.Vector3(initial.x,p.y,initial.z)]=],{g.get(c,'m_SculptureGo'),g.get(c,'m_InitialPosition')})
 end
 return {state='active',moving=g.get(c,'m_IsMoving'),falling=g.get(c,'m_IsFalling'),token=g.invoke(c,'GetInstanceID',{})..':'..g.get(c,'m_CurPlaceSuccIndex'),score=g.get(node,'m_AccumulatedScore')}
end
function api.stop(ctx)api.pause(ctx);env=nil;guard=nil end
return api
