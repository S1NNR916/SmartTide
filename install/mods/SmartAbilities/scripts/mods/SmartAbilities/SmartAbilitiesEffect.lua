-- Per-mission native impact evidence for automatic F/G.
-- Native action, weapon/resource consumption and proven damage are distinct.
-- Exact damage-profile names are sourced from the Darktide damage templates.
-- NEXT24: add_attack_result is also called locally and carries no projectile or
-- transaction identity. Matching owner/profile/time is LOCAL_ONLY correlation;
-- it never licenses automatic tactical training or server-effect confirmation.
local M={}
local allowed={
    veteran_frag_grenade={frag_grenade=true,close_frag_grenade=true},
    veteran_krak_grenade={krak_grenade=true,close_krak_grenade=true,krak_grenade_impact=true},
    adamant_grenade={adamant_grenade=true,close_adamant_grenade=true},
    adamant_grenade_improved={adamant_grenade=true,close_adamant_grenade=true},
    zealot_throwing_knives={zealot_throwing_knives=true},
    psyker_throwing_knives={psyker_throwing_knives=true,psyker_throwing_knives_aimed=true,
        psyker_throwing_knives_aimed_pierce=true,psyker_throwing_knives_pierce=true},
    arc_grenade={arc_grenade=true,arc_grenade_chain_jump_damage=true,
        cryptic_arc_grenade_shock_damage=true},
    broker_tox_grenade={broker_tox_grenade=true},
    -- NEXT31: exact active item/projectile/explosion fields from 1.13.4.
    -- These observations remain LOCAL_ONLY and never train automatic credit.
    broker_flash_grenade={broker_flash_grenade=true,broker_flash_grenade_close=true},
    broker_flash_grenade_improved={broker_flash_grenade=true,broker_flash_grenade_close=true},
    broker_missile_launcher={broker_missile_launcher_impact=true,
        broker_missile_launcher_explosion=true,broker_missile_launcher_explosion_close=true},
    psyker_smite={psyker_smite_kill=true},
    psyker_chain_lightning={psyker_protectorate_channel_chain_lightning_activated=true},
    -- Exact supplied projectile/explosion fields, still LOCAL_ONLY report
    -- correlation: these names do not prove automatic or server causality.
    ogryn_grenade_friend_rock={ogryn_friendly_rock_impact=true},
    ogryn_grenade_box={ogryn_grenade_box_impact=true},
    ogryn_grenade_frag={ogryn_grenade=true,close_ogryn_grenade=true},
    ogryn_grenade_box_cluster={ogryn_box_cluster_frag_grenade=true,ogryn_box_cluster_close_frag_grenade=true,
        ogryn_grenade_box_cluster_impact=true},
    cryptic_chordclaw={chordclaw_main=true,chordclaw_horizontal=true,chordclaw_stab_bleed=true},
}
local function finite(n) return type(n)=='number' and n==n and n>-math.huge and n<math.huge end
function M.supported(id) return type(id)=='string' and allowed[id]~=nil end
function M.new()
    local s={pending={},stats={native=0,confirmed=0,unknown=0,unsupported=0,
        reports=0,damage=0,kills=0,targets=0,ambiguous=0,expired=0,local_only=0,automatic_attribution_unknown=0},by_id={}}
    function s:reset()
        self.pending={}
        self.stats={native=0,confirmed=0,unknown=0,unsupported=0,
            reports=0,damage=0,kills=0,targets=0,ambiguous=0,expired=0,local_only=0,automatic_attribution_unknown=0}
        self.by_id={}
    end
    local function per(self,id)
        local a=self.by_id[id]
        if not a then a={native=0,proven=0,unknown=0,hits=0,kills=0,damage=0,targets=0};self.by_id[id]=a end
        return a
    end
    function s:open(id,now,owner,context)
        if type(id)~='string' or not finite(now) or owner==nil then return false end
        self:expire(now)
        if #self.pending>=12 then table.remove(self.pending,1);self.stats.unknown=self.stats.unknown+1 end
        local a=per(self,id)
        a.native=a.native+1;self.stats.native=self.stats.native+1
        if not M.supported(id) then self.stats.unsupported=self.stats.unsupported+1 end
        local ttl=id=='cryptic_chordclaw' and 2.7 or 7.0
        self.pending[#self.pending+1]={id=id,t=now,until_t=now+ttl,owner=owner,
            native=true,verified=false,targets=setmetatable({}, {__mode='k'}),
            killed_targets=setmetatable({}, {__mode='k'}),context=context}
        return true
    end
    function s:hit(profile,target,attacker,damage,result,now,details,report44)
        -- A backwards observer clock invalidates previous windows immediately;
        -- they must not become eligible again when the clock catches up.
        if finite(now) then self:expire(now) end
        if type(profile)~='string' or not target or not attacker or not finite(now)
            or not finite(damage) or damage<=0
            or result~='damaged' and result~='died' then return false,'invalid' end
        local found,count=nil,0
        for i=1,#self.pending do
            local p=self.pending[i]
            if p.owner==attacker and now>=p.t and now<=p.until_t
                and allowed[p.id] and allowed[p.id][profile] then
                found=p;count=count+1
            end
        end
        -- Two overlapping identical native profiles cannot be attributed safely.
        if count~=1 then
            if count>1 then self.stats.ambiguous=self.stats.ambiguous+1 end
            return false,count>1 and 'ambiguous' or 'not-attributable'
        end
        -- A duplicated terminal server event cannot grant the same native
        -- ability a second elimination (or a second damage sum). Real damage
        -- ticks before death remain legal; do not deduplicate by victim alone.
        if found.killed_targets[target] then
            return false,'already-confirmed-death'
        end
        if result=='died' then found.killed_targets[target]=true end
        self.stats.reports=self.stats.reports+1
        self.stats.damage=self.stats.damage+damage
        local a=per(self,found.id)
        a.hits=a.hits+1;a.damage=a.damage+damage
        if report44 then
            a.last_report44=report44.id
            if report44.useful~=nil then
                a.useful44=(a.useful44 or 0)+report44.useful;a.overkill44=(a.overkill44 or 0)+report44.overkill
                self.stats.useful44=(self.stats.useful44 or 0)+report44.useful;self.stats.overkill44=(self.stats.overkill44 or 0)+report44.overkill
            else a.unknown44=(a.unknown44 or 0)+damage;self.stats.unknown_damage44=(self.stats.unknown_damage44 or 0)+damage end
        end
        if result=='died' then a.kills=a.kills+1;self.stats.kills=self.stats.kills+1 end
        if not found.targets[target] then
            found.targets[target]=true
            a.targets=a.targets+1;self.stats.targets=self.stats.targets+1
        end
        if not found.verified then
            found.verified=true
            self.stats.confirmed=self.stats.confirmed+1
            a.proven=a.proven+1
        end
        self.stats.local_only=self.stats.local_only+1
        self.stats.automatic_attribution_unknown=self.stats.automatic_attribution_unknown+1
        -- Keep the first two legacy return values and local-profile counters.
        -- `confirmed` / by_id.proven are legacy profile-match counts, not
        -- confirmed automatic effects. The third return used to feed a
        -- tactical learner despite the missing emission identity.
        -- Detailed scalar records are opt-in; ordinary report handling does
        -- not allocate a telemetry table per damage tick.
        if details~=true then return true,found.id,nil end
        return true,found.id,nil,{id=found.id,profile=profile,damage=damage,
            result=result,at=now,time_domain='main',status='LOCAL_ONLY',
            report_id=report44 and report44.id,useful=report44 and report44.useful,overkill=report44 and report44.overkill,
            transaction_attribution='UNKNOWN',server_effect='UNKNOWN',
            source='AttackReportManager.add_attack_result'}
    end
    function s:expire(now)
        if not finite(now) then return end
        for i=#self.pending,1,-1 do
            local p=self.pending[i]
            if now>=p.until_t or now<p.t then
                if not p.verified then
                    self.stats.unknown=self.stats.unknown+1
                    per(self,p.id).unknown=per(self,p.id).unknown+1
                end
                self.stats.expired=self.stats.expired+1
                table.remove(self.pending,i)
            end
        end
    end
    function s:observe_pbb_ammo(amount)
        if not finite(amount) or amount<=0 then return false end
        self.stats.pbb_ammo_effects=(self.stats.pbb_ammo_effects or 0)+1
        self.stats.pbb_ammo_recovered=(self.stats.pbb_ammo_recovered or 0)+amount
        return true
    end
    function s:summary()
        local r={}
        for k,v in pairs(self.stats) do r[k]=v end
        r.pending=#self.pending
        return r
    end
    return s
end
return M
