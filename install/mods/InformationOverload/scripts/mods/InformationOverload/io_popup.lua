-- Information Overload: modal confirmation drawn over the panel.
-- The game's popup cannot animate its text, so I/O draws this one over the panel; it takes every click and key while it is up.
local mod=get_mod("information_overload")
local base="InformationOverload/scripts/mods/InformationOverload/"
local UIWidget=require("scripts/managers/ui/ui_widget")
local D=mod:io_dofile(base.."io_view_definitions")
local PL=mod.io_locale_pl
local C,F=D.c,D.font
local P={};P.__index=P
local W,BW,BH,CX=640,380,46,660
-- o: title, lines, buttons {{label,fn},...} with the first gold, and cancel, run by Back, Esc and right click
function P.new(view,o)
 local self=setmetatable({o=o,view=view,opened=view.now or 0},P)
 local n=#o.lines;local h=40+44+16+n*28+28+#o.buttons*(BH+10)+30
 local y=math.floor((D.panel_size[2]-h)/2);self.box={CX-W/2,y,W,h}
 self.buttons={};local by=y+40+44+16+n*28+28
 for i,b in ipairs(o.buttons)do self.buttons[i]={x=CX-BW/2,y=by+(i-1)*(BH+10),w=BW,h=BH,label=b[1],fn=b[2],main=i==1}end
 self:frame()
 return self
end
-- the dimmed screen, the box and its buttons; drawn again only when the button under the pointer changes
function P:frame()
 local cv=D.canvas();local b=self.box
 cv.z=0;cv:rect(-1300,-1110,3920,3080,D.rgba(0,0,0,.72))
 cv.z=1;cv:rect(b[1],b[2],b[3],b[4],C.pop);cv.z=2;cv:edges(b[1],b[2],b[3],b[4],1,C.frame);cv:corners(b[1]-1,b[2]-1,b[3]+2,b[4]+2,C.corner)
 self.lines={}
 local function line(text,y,h,size,font,color,n)
  cv:text(text,b[1]+20,y,b[3]-40,h,size,color,"center",font)
  self.lines[#self.lines+1]={id="t"..cv.n,alpha=color[1],delay=n*.06}
 end
 line(PL.upper(self.o.title),b[2]+40,44,30,F.title,C.gold,0)
 for i,text in ipairs(self.o.lines)do line(text,b[2]+100+(i-1)*28,28,18,F.medium,C.value,i)end
 for i,k in ipairs(self.buttons)do local on=self.hover==i
  cv.z=2;cv:rect(k.x,k.y,k.w,k.h,on and C.fill_h or C.fill);cv.z=3;cv:edges(k.x,k.y,k.w,k.h,1,k.main and C.gold or on and C.hover or C.frame)
  cv:text(PL.upper(k.label),k.x,k.y,k.w,k.h,20,k.main and C.gold or C.value,"center",F.title)
 end
 self:release()
 self.under,self.over=cv:widgets("io_popup_frame",80)
 self:tick(self.view,self.view.now)
end
function P:release()
 local r=self.view and self.view._ui_renderer
 for _,widget in ipairs({self.under or false,self.over or false})do if widget and r then pcall(UIWidget.destroy,r,widget)end end
 self.under,self.over=nil,nil
end
function P:tick(view,t)
 self.view=view
 if not self.over then return end
 local elapsed=(t or self.opened)-self.opened
 for _,line in ipairs(self.lines)do
  local style=self.over.style[line.id]
  if style and style.text_color then
   style.text_color[1]=math.floor(math.max(0,math.min(1,(elapsed-line.delay)/.18))*line.alpha)
  end
 end
end
function P:at(x,y)if not x then return end;for i,k in ipairs(self.buttons)do if x>=k.x and x<k.x+k.w and y>=k.y and y<k.y+k.h then return i end end end
function P:point(x,y)local i=self:at(x,y);if i~=self.hover then self.hover=i;self:frame()end end
-- a click on a button closes the popup and does what it says; a click anywhere else does nothing
function P:click(view,x,y)local i=self:at(x,y);if not i then return end;self:close(view);local fn=self.buttons[i].fn;if fn then fn()end end
function P:back(view)self:close(view);if self.o.cancel then self.o.cancel()end end
function P:close(view)self.view=view or self.view;if view and view.io_modal==self then view.io_modal=nil end;self:release() end
function P:draw(view,renderer)
 if self.under then UIWidget.draw(self.under,renderer)end;if self.over then UIWidget.draw(self.over,renderer)end
end
return P
