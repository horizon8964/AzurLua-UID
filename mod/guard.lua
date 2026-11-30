return [==[
local api={}
function api.validate(mode,value)
 assert(mode=='original' or mode=='hide' or mode=='custom','Unknown UID display mode')
 value=tostring(value or '')
 if mode=='custom' then assert(#value>=1 and #value<=20 and value:match('^%d+$'),'Custom UID must contain 1-20 ASCII digits') end
 return mode,value
end
function api.format(original,value)
 local parts,changed={},false
 local position=1
 while position<=#original do
  local first,last=original:find('<[^>]*>',position)
  local stop=first and first-1 or #original
  local text=original:sub(position,stop)
  if not changed then local count;text,count=text:gsub('%d+',value,1);changed=count>0 end
  parts[#parts+1]=text
  if not first then break end
  parts[#parts+1]=original:sub(first,last);position=last+1
 end
 if not changed then return original:match('^[Uu][Ii][Dd]') and 'UID:'..value or value end
 return table.concat(parts)
end
-- Retain only UI properties we own; external changes become the new originals.
function api.new(read,write,alive,identity,format,validate)
 format=format or api.format;validate=validate or api.validate
 local records={}
 local keys={'enabled','text'}
 local function release(r)
  if alive(r.object) then for key,value in pairs(r.applied) do if read(r.object,key)==value then write(r.object,key,r.original[key]) end end end
 end
 return {
  apply=function(objects,mode,value)
   validate(mode,value)
   local count=0
   for _,object in ipairs(objects) do if alive(object) then
    local id=identity(object);local r=records[id]
    if not r or not alive(r.object) then r={object=object,original={},applied={}};records[id]=r end
    for _,key in ipairs(keys) do
     local prior=r.applied[key];local nextValue
     if key=='enabled'and mode=='hide'then nextValue=false elseif key=='text'and mode=='custom'then nextValue=value end
     if prior~=nil or nextValue~=nil then
     local current=read(object,key)
     if prior~=nil and current~=prior then r.original[key]=current end
     if nextValue~=nil then
      if prior==nil then r.original[key]=current end
      if key=='text' then
       if prior~=nil and current==prior and r.value==value then nextValue=prior
       else nextValue=format(r.original[key],value) end
       r.value=value
      end
      if current~=nextValue then write(object,key,nextValue) end
      r.applied[key]=nextValue
     elseif prior~=nil then
      if current==prior then write(object,key,r.original[key]) end
      r.applied[key]=nil;r.original[key]=nil;if key=='text'then r.value=nil end
     end
     end
    end
    count=count+1
   end end
   for id,r in pairs(records) do if not alive(r.object) then records[id]=nil end end
   return count
  end,
  restore=function()for id,r in pairs(records) do release(r);records[id]=nil end end,
 }
end
return api
]==]
