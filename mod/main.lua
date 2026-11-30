local mod={manages_status=true}
local bridge=require('bridge')
local environment,configured,elapsed,state,probeElapsed
local function execute(ctx,source)return bridge.execute(ctx.game,environment,source,'@AzurLua/uid.display')end
function mod.on_start(ctx)
 environment=nil;configured=nil;elapsed=0;state=nil;probeElapsed=0
 ctx.report('ready','等待界面环境')
end
function mod.on_tick(ctx,dt)
 if not environment then
  probeElapsed=probeElapsed+math.min(dt,1);if probeElapsed<.5 then return end;probeElapsed=0
  if ctx.world_ready and not ctx.world_ready()then return end
  local ready,value=pcall(bridge.environment,ctx.game);if not ready then return end
  environment=value;execute(ctx,require('render'))
 end
 elapsed=elapsed+math.min(dt,1);if configured and elapsed<.25 then return end;elapsed=0
 local mode=tostring(ctx.setting('mode','hide'));local value=tostring(ctx.setting('custom_uid','123456789'))
 local valid=(mode=='original' or mode=='hide' or mode=='custom') and (mode~='custom' or #value>=1 and #value<=20 and value:match('^%d+$'))
 if not valid then mode='original';value='123456789' end
 if mode~='custom' then value='123456789' end
 local name=ctx.setting('name_enabled',false) and tostring(ctx.setting('custom_name','')) or ''
 local nameLength=utf8.len(name)
 local nameValid=nameLength and nameLength<=32 and not name:find('[%z\1-\31\127<>]') and (name=='' or name:find('%S'))
 if not nameValid then name='' end
 local key=mode..':'..value..':'..name
 if key~=configured then
  execute(ctx,"assert(__AZURLUA_UID_DISPLAY).configure('"..mode.."','"..value.."',"..(name=='' and 'nil' or string.format('%q',name))..")");configured=key
 end
 local rows=execute(ctx,"local s=assert(__AZURLUA_UID_DISPLAY);assert(not s.error,s.error);return #s.targets,s.discoveryMode")
 local message=not valid and 'UID 配置无效，已恢复原始显示' or mode=='original' and 'UID 已恢复原始显示' or (rows[1] or 0)==0 and '等待 UID 界面控件' or mode=='hide' and 'UID 已隐藏（绘制前应用）' or 'UID 已使用自定义数字显示（绘制前应用）'
 if name~='' then message=message..'；玩家名称已自定义' elseif not nameValid then message=message..'；名称配置无效，保留原名' end
 if rows[2]=='compatibility'then message=message..'；使用兼容界面扫描'end
 if state~=message then state=message;ctx.report('active',message) end
end
function mod.on_stop(ctx)
 if environment then execute(ctx,'local s=__AZURLUA_UID_DISPLAY;if s then s.dispose() end');environment=nil end
 return true
end
return mod
