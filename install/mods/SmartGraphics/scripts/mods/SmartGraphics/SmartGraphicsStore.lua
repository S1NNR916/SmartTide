-- HOTFIX17: bounded A/B data snapshots, explicit IO injected by the Hub host.
-- No executable deserialization. Never calls Application / changes settings.
local M={VERSION=1}
local LIMIT=262144
local function finite(v) return type(v)=='number' and v==v and math.abs(v)<1e100 end
local function hash(s)
    local h=7
    for i=1,#s do h=(h*31+s:byte(i))%2147483647 end
    return h
end
M.hash=hash
local function encode(v,depth,seen,budget)
    depth=depth or 0;seen=seen or {};budget=budget or {n=0}
    budget.n=budget.n+1
    assert(depth<=14 and budget.n<=18000,'snapshot too complex')
    local t=type(v)
    if t=='string' then assert(#v<=32768,'string limit');return 's'..#v..':'..v end
    if t=='number' then assert(finite(v),'invalid number');return 'n'..string.format('%.17g',v)..';' end
    if t=='boolean' then return v and 't' or 'f' end
    assert(t=='table' and not seen[v],'unsupported/cyclic value')
    seen[v]=true
    local keys={}
    for k in pairs(v) do
        assert(type(k)=='string' or finite(k),'invalid key');keys[#keys+1]=k
    end
    table.sort(keys,function(a,b)
        if type(a)~=type(b) then return type(a)<type(b) end
        return a<b
    end)
    local out={'a'..#keys..':'}
    for _,k in ipairs(keys) do
        out[#out+1]=encode(k,depth+1,seen,budget);out[#out+1]=encode(v[k],depth+1,seen,budget)
    end
    seen[v]=nil
    return table.concat(out)
end
local function decode(s)
    local pos,nodes=1,0
    local function number_until(delim)
        local e=s:find(delim,pos,true);assert(e and e-pos<=30,'bad length')
        local v=tonumber(s:sub(pos,e-1));assert(finite(v),'bad number');pos=e+1;return v
    end
    local parse
    parse=function(depth)
        nodes=nodes+1;assert(depth<=14 and nodes<=18000,'decode limit')
        local t=s:sub(pos,pos);pos=pos+1
        if t=='t' then return true elseif t=='f' then return false end
        if t=='n' then return number_until(';') end
        if t=='s' then
            local len=number_until(':');assert(len>=0 and len==math.floor(len) and len<=32768 and pos+len-1<=#s,'bad string')
            local v=s:sub(pos,pos+len-1);pos=pos+len;return v
        end
        assert(t=='a','bad token')
        local len=number_until(':');assert(len>=0 and len<=18000 and len==math.floor(len),'bad table')
        local out={}
        for _=1,len do
            local k=parse(depth+1)
            assert(type(k)=='string' or finite(k),'bad key')
            assert(out[k]==nil,'duplicate key');out[k]=parse(depth+1)
        end
        return out
    end
    local value=parse(0);assert(pos==#s+1,'trailing bytes');return value
end
M.encode=encode;M.decode=decode
function M.new(io_api,prefix)
    local self={generation=0,last_error=nil,loaded=false,path=nil}
    local function read(path)
        local ok,file,open_error,open_code=pcall(io_api.open,path,'rb')
        if not ok then return nil,'open error',true end
        if not file then
            if open_code==2 or tostring(open_error):find('No such file',1,true) then return nil,'absent',false end
            return nil,'unreadable: '..tostring(open_error),true
        end
        local success,data=pcall(file.read,file,LIMIT+512)
        pcall(file.close,file)
        if not success or type(data)~='string' or #data>LIMIT+256 then return nil,'read/size error',true end
        local g,l,h,body=data:match('^SG17\t1\t(%d+)\t(%d+)\t(%d+)\n(.*)$')
        g,l,h=tonumber(g),tonumber(l),tonumber(h)
        if not g or g<1 or g>1e9 or not l or l>LIMIT or l~=#body or hash(body)~=h then return nil,'checksum/header',true end
        local valid,value=pcall(decode,body)
        if not valid or type(value)~='table' then return nil,'decode',true end
        return {generation=g,data=value,raw=data,path=path},nil,true
    end
    function self:load()
        local a,ae,ax=read(prefix..'_A.dat');local b,be,bx=read(prefix..'_B.dat')
        local best=a and b and (a.generation>b.generation and a or b) or a or b
        self.loaded=true
        if best then self.generation=best.generation;self.path=best.path;self.last_error=nil;return best.data end
        if ax or bx then self.last_error='No valid A/B snapshot: '..tostring(ae)..' / '..tostring(be);return nil,self.last_error end
        return {}
    end
    function self:save(value)
        if not self.loaded then return false,'store not loaded' end
        local ok,body=pcall(encode,value)
        if not ok or #body>LIMIT then self.last_error='snapshot encoding/limit';return false,self.last_error end
        local gen=self.generation+1
        local path=prefix..(gen%2==0 and '_A.dat' or '_B.dat')
        local data=string.format('SG17\t1\t%d\t%d\t%d\n',gen,#body,hash(body))..body
        local opened,file=pcall(io_api.open,path,'wb')
        if not opened or not file then self.last_error='cannot create '..path;return false,self.last_error end
        local written,err=pcall(function()
            assert(file:write(data),'write failed')
            if type(file.flush)=='function' then assert(file:flush(),'flush failed') end
            assert(file:close(),'close failed')
        end)
        if not written then pcall(file.close,file);self.last_error=tostring(err);return false,self.last_error end
        local verified,why=read(path)
        if not verified or verified.generation~=gen or verified.raw~=data then
            self.last_error='readback failed: '..tostring(why);return false,self.last_error
        end
        self.generation=gen;self.path=path;self.last_error=nil
        return true
    end
    return self
end
return M
