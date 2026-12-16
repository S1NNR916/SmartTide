-- Mission-local observation of companion response quality.
-- Native ACK, attributed damage and order issue are separate events.
local M={}
local function finite(x)
    return type(x)=='number' and x==x and x>-math.huge and x<math.huge
end
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
function M.new()
    local s={by_kind={},stats={acked=0,hits=0,slow=0,unverified=0}}
    local function entry(kind)
        kind=tostring(kind or 'unknown')
        local e=s.by_kind[kind]
        if not e then e={latencies={},hit_latencies={},acked=0,hits=0};s.by_kind[kind]=e end
        return e
    end
    local function append(t,value)
        if not finite(value) or value<0 or value>8 then return end
        t[#t+1]=value
        if #t>24 then table.remove(t,1) end
        return true
    end
    local function p90(t)
        if #t==0 then return nil end
        local sorted={}
        for i,v in ipairs(t) do sorted[i]=v end
        table.sort(sorted)
        return sorted[math.max(1,math.ceil(#sorted*.90))]
    end
    local function ack_p90(e)
        if e.ack_p90_dirty35~=false then
            e.ack_p90_value35=p90(e.latencies);e.ack_p90_dirty35=false
        end
        return e.ack_p90_value35
    end
    local function hit_p90(e)
        if e.hit_p90_dirty35~=false then
            e.hit_p90_value35=p90(e.hit_latencies);e.hit_p90_dirty35=false
        end
        return e.hit_p90_value35
    end
    function s:ack(kind,latency)
        if not finite(latency) or latency<0 or latency>6.2 then return end
        local e=entry(kind)
        append(e.latencies,latency);e.ack_p90_dirty35=true
        e.acked=e.acked+1
        self.stats.acked=self.stats.acked+1
        if latency>2 then self.stats.slow=self.stats.slow+1 end
    end
    function s:hit(kind,latency,damage)
        if not finite(damage) or damage<=0 then return end
        local e=entry(kind)
        if append(e.hit_latencies,latency) then e.hit_p90_dirty35=true end
        e.hits=e.hits+1
        self.stats.hits=self.stats.hits+1
    end
    function s:unknown()
        self.stats.unverified=self.stats.unverified+1
    end
    function s:ack_timeout(kind)
        local e=self.by_kind[tostring(kind or "unknown")]
        if not e or #e.latencies<4 then return 2.60 end
        -- Observed high-tail replication delay; never shorten a safe timeout.
        return clamp((ack_p90(e) or 2.2)+0.35,2.60,3.25)
    end
    function s:summary()
        local r={acked=self.stats.acked,hits=self.stats.hits,slow=self.stats.slow,
            unverified=self.stats.unverified,max_p90=0,hit_p90=0,profiles=0}
        for _,e in pairs(self.by_kind) do
            r.profiles=r.profiles+1
            r.max_p90=math.max(r.max_p90,ack_p90(e) or 0)
            r.hit_p90=math.max(r.hit_p90,hit_p90(e) or 0)
        end
        return r
    end
    function s:reset()
        self.by_kind={}
        self.stats={acked=0,hits=0,slow=0,unverified=0}
    end
    return s
end
return M
