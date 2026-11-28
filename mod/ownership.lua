local api={}
function api.new(read,write,alive,same,identity)
 local records={};same=same or function(a,b)return a==b end;identity=identity or function(o)return o end
 local function restore(r)
  if not alive(r.object)then return end
  for key,value in pairs(r.applied)do if same(read(r.object,key),value)then write(r.object,key,r.original[key])end end
 end
 return {set=function(object,key,value)
  local id=identity(object);local r=records[id]
  if not r then r={object=object,original={},applied={}};records[id]=r end
  local current=read(object,key);local prior=r.applied[key]
  if prior==nil or not same(current,prior)then r.original[key]=current end
  if not same(current,value)then write(object,key,value)end;r.applied[key]=value
 end,restore=function()for object,r in pairs(records)do restore(r);records[object]=nil end end}
end
return api
