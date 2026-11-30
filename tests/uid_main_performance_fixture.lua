return{on_start=function(ctx)
 local ready=false;local reads=0;local values={mode='hide',name_enabled=true,custom_name='新名称'}
 local bridge=require('bridge');local production=require('production')
 local sub={world_ready=function()return ready end,setting=function(k,d)reads=reads+1;local v=values[k];if v==nil then return d end;return v end,report=function()end,log=function()end}
 production.on_start(sub);for i=1,60 do production.on_tick(sub,1/90)end
 assert(bridge.starts==0 and reads==0,'Cold-start interface discovery or INI polling')
 ready=true;production.on_tick(sub,.5);assert(bridge.starts==1 and bridge.installs==1 and bridge.configures==1)
 reads=0;for i=1,180 do production.on_tick(sub,1/90)end
 assert(reads<=40,'Configuration still polled every frame: '..reads)
 assert(bridge.configures==1,'Unchanged settings repeatedly reconfigured render state')
 values.mode='custom';values.custom_uid='000123';production.on_tick(sub,.3);assert(bridge.configures==2,'Changed configuration not applied within poll interval')
 production.on_stop(sub);assert(bridge.stops==1)
 ctx.write_state('proof.txt','PASS no cold-start UI/config reads; bounded INI polling; unchanged render state not reconfigured; changed settings applied; stop restored')
end}
