local M={}
local MAX_BYTES=1024*1024
local HEADER={"schema","class","native_id","context","agreement","tier","preference","penance_priority","comment"}
local CLASS={veteran=true,zealot=true,psyker=true,ogryn=true,adamant=true,cryptic=true,broker=true,any=true}
local CONTEXT={ANY=true,FAMILY_SELECTOR=true,GENERIC_LEGENDARY=true,CLASS_GENERIC=true,COMBAT_ABILITY=true,
    GRENADE_ABILITY=true,TALENT=true,SELECTED_FAMILY_OR_BASIC=true,ALL_FAMILIES_BASIC_POOL=true}
local TIER={S=20,A=12,B=4,C=-4,D=-12}
local function csv(text)
    if type(text)~="string" or #text>MAX_BYTES or text:find("%z") then return nil,"CSV_SIZE_OR_ENCODING" end
    if text:sub(1,3)=="\239\187\191" then text=text:sub(4) end
    local records,row,field={}, {}, {}
    local quoted,closed=false,false
    local position=1
    local function finish_field()
        row[#row+1]=table.concat(field)
        field={}
        closed=false
    end
    local function finish_row()
        finish_field()
        if #row~=1 or row[1]~="" then records[#records+1]=row end
        row={}
    end
    while position<=#text do
        local char=text:sub(position,position)
        if quoted then
            if char=='"' then
                if text:sub(position+1,position+1)=='"' then field[#field+1]='"';position=position+1
                else quoted,closed=false,true end
            else field[#field+1]=char end
        elseif char=="," then finish_field()
        elseif char=="\n" or char=="\r" then
            finish_row()
            if char=="\r" and text:sub(position+1,position+1)=="\n" then position=position+1 end
        elseif char=='"' and not closed and #field==0 then quoted=true
        elseif closed or char=='"' then return nil,"CSV_QUOTING"
        else field[#field+1]=char end
        position=position+1
    end
    if quoted then return nil,"CSV_QUOTING" end
    finish_row()
    return records
end

function M.parse(text,catalog,families)
    local records,reason=csv(text)
    if not records then return nil,reason end
    if not records[1] or #records[1]~=#HEADER then return nil,"CSV_HEADER" end
    for i,name in ipairs(HEADER) do if records[1][i]~=name then return nil,"CSV_HEADER" end end
    local prefs,seen={},{}
    local result={applied=0,obsolete=0,blank=0}
    for i=2,#records do
        local r=records[i]
        local schema,cls,id,context,agree,tier,preference,priority,comment=unpack(r)
        if #r~=#HEADER or schema~="SMART_MORTIS_PREFS_1" or not CLASS[cls] or not CONTEXT[context]
            or not id:match("^[%w_]+$") or #id>160 or #comment>4000
            or (agree~="" and agree~="TAK" and agree~="NIE" and agree~="DO_SPRAWDZENIA")
            or (tier~="" and not TIER[tier])
            or (preference~="" and preference~="PREFERUJ" and preference~="UNIKAJ")
            or (priority~="" and not priority:match("^[%w_]+$")) then
            return nil,"CSV_INVALID_ROW_"..i
        end
        -- Workbook IDs are stable hordes_family_* keys; the native family
        -- selector exposes short keys. Only family context accepts the alias.
        if context=="FAMILY_SELECTOR" then id=id:gsub("^hordes_family_","") end
        local key=cls..":"..id..":"..context
        if seen[key] then return nil,"CSV_DUPLICATE_ROW_"..i end
        seen[key]=true
        local registry=context=="FAMILY_SELECTOR" and families or catalog
        if not registry or not registry[id] then result.obsolete=result.obsolete+1
        elseif agree=="" and tier=="" and preference=="" and priority=="" and comment=="" then result.blank=result.blank+1
        else
            prefs[key]={tier=tier,preference=preference,priority=priority,agreement=agree,comment=comment}
            result.applied=result.applied+1
        end
    end
    if #records>1 and result.applied+result.blank==0 then return nil,"CSV_CATALOG_INCOMPATIBLE" end
    return prefs,result
end

function M.bias(prefs,class,id,route,objectives)
    if type(prefs)~="table" or type(class)~="string" then return 0 end
    -- Native planner uses a diagnostic route name; the stable CSV schema
    -- uses FAMILY_SELECTOR. Resolve the same legal current offer key.
    if route=="NATIVE_FAMILY_SELECTOR" then route="FAMILY_SELECTOR" end
    local p=prefs[class..":"..id..":"..route] or prefs[class..":"..id..":ANY"]
        or prefs["any:"..id..":"..route] or prefs["any:"..id..":ANY"]
    if type(p)~="table" then return 0 end
    local points=TIER[p.tier] or 0
    if p.preference=="PREFERUJ" then points=points+25
    elseif p.preference=="UNIKAJ" then points=points-35 end
    if p.priority and p.priority~="" then
        for _,o in ipairs(objectives or {}) do
            if o.id==p.priority and o.mortis_eligibility=="PROGRESS_CONFIRMED" and type(o.remaining)=="number" and o.remaining>0 then
                points=points+10
                break
            end
        end
    end
    return points
end

return M
