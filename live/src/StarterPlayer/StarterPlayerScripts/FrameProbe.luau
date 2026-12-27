-- A single Studio-client window. Only aggregates and relative timings leave this module.
local Probe={}
Probe.__index=Probe
function Probe.start(now,queue)
    return setmetatable({
        startTime=now,queue=queue,frames=0,stalls=0,worst=0,worstAt=0,
        arrivals=0,gap=0,updateMax=0,renderMax=0,camMax=0,rootMax=0,
        lastAge=-1,worstCam=0,worstRoot=-1,worstPending=0,worstBusy=false,worstBlocked=false,
    },Probe)
end
function Probe:arrival(now)
    if self.lastUpdate then self.gap=math.max(self.gap,now-self.lastUpdate) end
    self.lastUpdate=now
    self.arrivals+=1
end
function Probe:updated(elapsed)
    self.updateMax=math.max(self.updateMax,elapsed)
end
function Probe:frame(now,dt,camera,uid,root,renderElapsed)
    self.renderMax=math.max(self.renderMax,renderElapsed)
    if self.camera then
        local cam=(camera-self.camera).Magnitude
        local move=if root and self.root and uid==self.uid then (root-self.root).Magnitude else -1
        self.frames+=1
        self.camMax=math.max(self.camMax,cam)
        self.rootMax=math.max(self.rootMax,move)
        if dt>=.1 then self.stalls+=1 end
        if dt>self.worst then
            self.worst,self.worstAt=dt,now-self.startTime
            self.worstCam,self.worstRoot=cam,move
            self.lastAge=if self.lastUpdate then now-self.lastUpdate else -.001
            self.worstPending,self.worstBusy,self.worstBlocked=self.queue(now)
        end
    end
    self.camera,self.uid,self.root=camera,uid,root
    if now-self.startTime<15 then return end
    return string.format("D01 window_s=%.2f intervals=%d gaps_ge100ms=%d max_ms=%.1f at_s=%.2f updates=%d max_arrival_gap_ms=%.1f max_update_ms=%.1f max_render_hook_ms=%.1f max_camera_step=%.2f max_root_step=%.2f worst_frame_camera_step=%.2f root_step=%.2f state_age_ms=%.1f pending_groups=%d busy=%s backoff=%s",
        now-self.startTime,self.frames,self.stalls,self.worst*1000,self.worstAt,self.arrivals,self.gap*1000,
        self.updateMax*1000,self.renderMax*1000,self.camMax,self.rootMax,self.worstCam,self.worstRoot,
        self.lastAge*1000,self.worstPending,tostring(self.worstBusy),tostring(self.worstBlocked))
end
return Probe
