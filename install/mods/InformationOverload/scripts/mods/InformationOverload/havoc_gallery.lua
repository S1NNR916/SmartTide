-- Havoc slideshow backed by the local screenshot manifest.
local mod=get_mod("information_overload")
local index=mod:io_dofile("InformationOverload/scripts/mods/InformationOverload/havoc_gallery_index")
local G={}
-- each picture held 3 seconds, then the next fades in over it in 1.5, the one under it kept whole until the new one is in; a clicked step
-- fades in half a second
G.HOLD,G.FADE,G.CLICK=3,1.5,.5
-- a picture still loading is waited for 15 seconds past its hold at most, so a load that never ends cannot stop the round
G.WAIT=15
-- a dot for each picture in its bottom right: 7 square, 5 apart, 12 in from the right and 10 up from the foot, the one showing gold and
-- the two in a fade dimming and brightening with their pictures
G.DOT,G.GAP,G.RIGHT,G.FOOT=7,5,12,10
G.GOLD,G.DIM={255,232,198,102},{90,182,190,170}
G.PICTURE="content/ui/materials/base/ui_default_base"
-- The native promise can be shared. Leave its observer attached when a request
-- expires and count it until settlement, so every returned URL is released once.
local MAX_OUTSTANDING=3
local function release(loader,url)
 if loader and type(url)=="string"then pcall(loader.unload_texture,loader,url)end
end
local function dependency()
 local assets=get_mod("SimpleAssets")
 local loader=Managers and Managers.url_loader
 if not (assets and type(assets.load_texture)=="function"and loader and type(loader.unload_texture)=="function")then return end
 if assets.is_enabled then
  local ok,enabled=pcall(assets.is_enabled,assets)
  if not ok or not enabled then return end
 end
 return assets,loader
end
function G.new()
 return setmetatable({shots={},failed={},outstanding={},generation=0},{__index=G})
end
function G:retire(failed)
 local request=self.pending
 if request and failed then self.failed[request.item[1]]=true end
 self.pending=nil
 self.waited=0
end
function G:load(item)
 local assets,loader=self.assets,self.loader
 local request={generation=self.generation,item=item,loader=loader,age=0}
 self.pending=request
 self.outstanding[request]=true
 local function done(result,fulfilled)
  if not self.outstanding[request]then return end
  self.outstanding[request]=nil
  local reference=type(result)=="table"and result.url
  if self.pending~=request or self.generation~=request.generation then
   release(loader,reference)
   if self.failed[item[1]]==request then self.failed[item[1]]=nil end
   return
  end
  local current_assets,current_loader=dependency()
  local valid=fulfilled and type(reference)=="string"and result.is_ok~=false and result.texture
  if valid and current_assets==assets and current_loader==loader then
   self.shots[#self.shots+1]={url=reference,loader=loader,texture=result.texture,w=item[2],h=item[3]}
  else
   release(loader,reference)
  end
  self:retire(not valid)
 end
 local ok,promise=pcall(assets.load_texture,"mods/InformationOverload/assets/havoc_gallery/"..item[1])
 if not (ok and type(promise)=="table"and type(promise.next)=="function")then
  done(nil,false)
  return
 end
 local linked=pcall(promise.next,promise,function(result)done(result,true)end,function(reason)done(reason,false)end)
 -- A failed attachment could have registered an observer before throwing.
 -- Retire that request under the same budget as a request that never settles.
 if not linked and self.pending==request then self:retire(true)end
end
function G:want(map,dt)
 local assets,loader=dependency()
 if self.assets~=assets or self.loader~=loader then
  self:clear()
  self.assets,self.loader,self.failed=assets,loader,{}
 end
 local list=assets and type(map)=="string"and index[map]
 if not list then if self.map then self:clear()end;return false end
 if self.map~=map then
  self:clear()
  self.map,self.next=map,1
 end
 local request=self.pending
 if request then
  request.age=request.age+math.max(0,dt or 0)
  if request.age>=G.WAIT then
   self.failed[request.item[1]]=request
   self:retire(false)
   return true
  end
 end
 if not self.pending then
  local n=0
  for _ in pairs(self.outstanding)do n=n+1 end
  if n<MAX_OUTSTANDING then
   local i=self.next
   while i<=#list do
    local item=list[i]
    local blocked=self.failed[item[1]]
    if not blocked then
     for old in pairs(self.outstanding)do
      if old.loader==loader and old.item==item then blocked=true;break end
     end
    end
    self.next=i+1
    if not blocked then self:load(item);break end
    i=i+1
   end
  end
 end
 return true
end
function G:coming()return self.pending~=nil end
function G:busy()return self.map~=nil end
function G:clear()
 self.generation=self.generation+1
 self:retire(false)
 for _,shot in ipairs(self.shots)do release(shot.loader,shot.url)end
 self.map,self.next,self.shots=nil,nil,{}
 self:reset()
end
-- back to the game's own picture, from the start of its hold
function G:reset()self.cur,self.nxt,self.since,self.q,self.led,self.waited=nil,nil,0,0,false,0 end
-- the pictures in turn all the time: 1 the game's own, then each screenshot; nil with nothing loaded. With the mouse over a held picture
-- stays and its hold starts again, so leaving gives it a whole hold; a fade under way when the mouse comes runs on to the picture coming,
-- then that one stays. The last loaded picture holds on while the next is still coming, so no fade runs to a picture not yet in, for
-- WAIT at most until that load ends, after which the round goes on with the pictures in. A fade
-- runs dir 1 forward or -1 back over dur, and q more clicked steps follow it one picture at a time. One table is filled each frame, read only
-- in that frame
function G:step(over,dt)
 local n=1+#self.shots
 if n<2 then self:reset();return nil end
 if not self.cur then self.cur,self.since,self.q=1,0,0 else self.since=self.since+(dt or 0)end
 for _=1,2*n+2 do
  if not self.nxt then if over then self.since=0;break end;if self.since<G.HOLD then break end
   if self.cur==n and self:coming()and self.waited<G.WAIT then self.waited=self.waited+self.since-G.HOLD;self.since=G.HOLD;break end
   self.since=self.since-G.HOLD;self.nxt,self.dir,self.dur,self.led=self.cur%n+1,1,G.FADE,false
  else if self.since<self.dur then break end;self.since=self.since-self.dur;self.cur,self.nxt=self.nxt,nil
   if self.q~=0 then local d=self.q>0 and 1 or -1;self.q=self.q-d;self.nxt,self.dir=(self.cur-1+d)%n+1,d else self.led=false end end
 end
 local o=self.out or {};self.out=o
 o.n,o.cur,o.nxt,o.a=n,self.cur,self.nxt,self.nxt and math.min(1,self.since/self.dur)or 0
 return o
end
-- a click steps one picture, d 1 forward or -1 back, round at both ends, and the hold starts again once it is in. Held, the step fades
-- in at once. In a fade the step counts from the picture showing more, or from the last click's picture: one the fade is heading for
-- hurries the fade and follows it, one behind turns the fade round where it stands; nothing jumps, none is passed, and at most once round
function G:click(d)
 local n=1+#self.shots
 if not self.cur or n<2 or (d~=1 and d~=-1)then return false end
 if not self.nxt then self.nxt,self.dir,self.q,self.dur,self.since,self.led=(self.cur-1+d)%n+1,d,0,G.CLICK,0,true;return true end
 local a=math.min(1,self.since/self.dur)
 local t=(self.led and self.dir+self.q or (a<.5 and 0 or self.dir))+d
 if t*self.dir>0 then self.q=t-self.dir else self.cur,self.nxt,self.dir,self.q,a=self.nxt,self.cur,-self.dir,t,1-a end
 local m=n-1;if self.q>m then self.q=m elseif self.q<-m then self.q=-m end
 self.dur,self.since,self.led=G.CLICK,a*G.CLICK,true
 return true
end
-- a w by h box covered by an iw by ih picture, cut equally from both sides and never stretched
function G.crop(w,h,iw,ih)
 local ra,ia=w/h,iw/ih
 if ra>ia then local m=(1-ia/ra)/2;return {{0,m},{1,1-m}}end
 local m=(1-ra/ia)/2;return {{m,0},{1-m,1}}
end
-- two picture layers just over the game's own on its node, z its layer, and a dot for each of the n pictures over them
function G.build(UIWidget,node,w,h,z,n)
 local function pic(id,at)return {pass_type="texture_uv",value=G.PICTURE,style_id=id,style={visible=false,color={255,255,255,255},offset={0,0,at},size={w,h},uvs={{0,0},{1,1}},material_values={}}}end
 local passes={pic("lo",z+1),pic("hi",z+2)}
 for i=1,n do local c=G.DIM
  passes[#passes+1]={pass_type="rect",style_id="dot"..i,style={color={c[1],c[2],c[3],c[4]},offset={w-G.RIGHT-G.DOT-(n-i)*(G.DOT+G.GAP),h-G.FOOT-G.DOT,z+3},size={G.DOT,G.DOT}}}
 end
 local wd=UIWidget.init("io_havoc_gallery",UIWidget.create_definition(passes,node,{},{w,h}))
 wd.visible=true;wd.io_n,wd.io_w,wd.io_h=n,w,h;return wd
end
local function show(st,shot,a,w,h)
 st.visible=shot~=nil and a>0;if not st.visible then st.material_values.texture_map=nil;return end
 if shot.cw~=w or shot.ch~=h then shot.uv,shot.cw,shot.ch=G.crop(w,h,shot.w,shot.h),w,h end
 st.material_values.texture_map=shot.texture;st.uvs=shot.uv;st.color[1]=math.floor(255*a+.5)
end
-- a step drawn: the screenshot under stays whole while the next fades in over it; back to the game's own, it fades out over the game's
-- picture instead, which shows the same; the leaving picture's dot dims as the coming one's brightens, with the picture
function G:paint(wd,s)
 local w,h,st,sh=wd.io_w,wd.io_h,wd.style,self.shots
 show(st.lo,s.cur>1 and sh[s.cur-1]or nil,s.nxt==1 and 1-s.a or 1,w,h)
 show(st.hi,s.nxt and s.nxt>1 and sh[s.nxt-1]or nil,s.a,w,h)
 for i=1,wd.io_n do local d=st["dot"..i].color;local t=i==s.cur and 1-s.a or i==s.nxt and s.a or 0
  for k=1,4 do d[k]=math.floor(G.DIM[k]+(G.GOLD[k]-G.DIM[k])*t+.5)end end
end
return G
