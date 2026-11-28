local mod={manages_status=true}
local adapter=require('adapter')
local started,elapsed,last
local function report(ctx,state,message)
 local value=state..message
 if value~=last then ctx.report(state,message);ctx.log(message);last=value end
end
function mod.on_start(ctx)
 assert(ctx.world_ready,'需要 AzurLua 0.2.12 或更新的运行时脚本')
 started=false;elapsed=0;last=nil
 report(ctx,'waiting_game','等待搭建小游戏；进入后直接点击鼠标搭建')
end
function mod.on_tick(ctx,dt)
 elapsed=elapsed+math.min(dt,1);if elapsed<.03 then return end;elapsed=0
 if not started then if not ctx.world_ready()then return end;adapter.start(ctx);started=true end
 local r=adapter.update(ctx)
 if r.state=='active'then
  report(ctx,'active','搭建必定成功；直接点击鼠标搭建；当前分数 '..(r.score or 0))
 else
  report(ctx,r.state,r.state=='finished'and'本轮搭建已结束；原参数已还原'or'等待搭建小游戏；进入后直接点击鼠标搭建')
 end
end
function mod.on_stop(ctx)
 if started then adapter.stop(ctx)end;started=false;return true
end
return mod
