-- HOTFIX17: explicit per-mission receipts. A queued row is NEVER a disk receipt.
local M={}
local function clone(t) local o={};for k,v in pairs(t or {}) do o[k]=type(v)=='table' and clone(v) or v end;return o end
function M.new(store)
    local api={};local records={};local order={};local loaded=false;local dirty=false;local err
    local function item(id)
        id=tostring(id);local r=records[id]
        if not r then r={id=id};records[id]=r;order[#order+1]=id end
        while #order>64 do records[table.remove(order,1)]=nil end
        return r
    end
    function api:mark(id,event,extra)
        if not id then return end
        -- Replaying legacy history must not evict current-session receipts.
        if event=='ingested' and not records[tostring(id)] then return end
        local r=item(id);extra=extra or {}
        if event=='measured' then r.measured=true;r.qualification=extra.qualification;r.count=extra.count;r.seconds=extra.seconds
        elseif event=='queued' then r.queued=extra.ok==true;r.queue_error=extra.ok~=true and 'not enqueued' or nil
        elseif event=='journal' then r.tsv_written=true;r.offset=extra.offset;r.epoch=extra.epoch;r.tsv_closed=true
        elseif event=='ingested' then r.ingested=extra.ok==true;r.ingest_error=extra.ok~=true and 'profile missing in journal' or nil
        end
        dirty=true
    end
    function api:tick(model,quiet)
        if quiet~=true then return false end
        if not loaded then
            local saved,why=store:load()
            if not saved then err=why;return false end
            if saved.schema~=nil and saved.schema~=1 then err='unknown receipt schema';return false end
            local staged,staged_order=records,order
            records=type(saved.records)=='table' and saved.records or {};order=type(saved.order)=='table' and saved.order or {}
            for _,id in ipairs(staged_order) do local dest=item(id);for k,v in pairs(staged[id]) do dest[k]=v end end
            loaded=true
        end
        if model and model.ready and not model.model_error and model.generation and model.generation>0 then
            for _,r in pairs(records) do
                if r.tsv_written and r.ingested and not r.checkpoint_generation and type(r.offset)=='number'
                    and r.epoch==model.checkpoint_epoch and model.offset>=r.offset and model.checkpoint_verified==true then
                    r.checkpoint_generation=model.generation;r.checkpoint_slot=model.snapshot_slot;r.checkpoint_verified=true;dirty=true
                end
            end
        end
        if dirty then
            local ok,why=store:save({schema=1,records=records,order=order})
            if ok then dirty=false;err=nil else err=tostring(why) end
        end
        return err==nil
    end
    function api:status()
        local out=clone(records);local latest=order[#order]
        for _,r in pairs(out) do
            r.phase=r.checkpoint_generation and 'CHECKPOINT_VERIFIED' or (r.tsv_written and 'TSV_WRITTEN' or (r.measured and 'MEASURED' or 'UNKNOWN'))
        end
        return {schema=1,records=out,latest_id=latest,latest=latest and out[latest],
            ledger_generation=store.generation,ledger_error=err,ledger_dirty=dirty,
            semantics='write/close + A/B checksum readback; not a guarantee against power loss'}
    end
    return api
end
return M
