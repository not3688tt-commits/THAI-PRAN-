-- GameClient (StarterPlayerScripts)
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Lighting=game:GetService("Lighting")
local p=Players.LocalPlayer
local remote=RS:WaitForChild("R")
local day=RS:WaitForChild("Day")
local mobile=UIS.TouchEnabled and not UIS.KeyboardEnabled
local DARK,GOLD,CREAM=Color3.fromRGB(24,36,30),Color3.fromRGB(214,170,80),Color3.fromRGB(245,236,214)

local function make(class,props,parent) local o=Instance.new(class) for k,v in props do o[k]=v end o.Parent=parent return o end
local gui=make("ScreenGui",{Name="HunterUI",ResetOnSpawn=false},p:WaitForChild("PlayerGui"))
local function style(o,radius)
 make("UICorner",{CornerRadius=radius or UDim.new(0,10)},o)
 make("UIStroke",{Color=GOLD,Thickness=1.5,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},o)
end
local function panel(size,pos,parent)
 local f=make("Frame",{Size=size,Position=pos,BackgroundColor3=DARK,BackgroundTransparency=.1},parent or gui) style(f) return f
end
local function text(t,size,pos,parent,ts)
 return make("TextLabel",{Text=t,Size=size,Position=pos,BackgroundTransparency=1,TextColor3=CREAM,Font=Enum.Font.GothamBold,TextSize=ts or 14,TextWrapped=true},parent)
end
local function button(t,size,pos,parent,fn,round)
 local b=make("TextButton",{Text=t,Size=size,Position=pos,BackgroundColor3=DARK,TextColor3=CREAM,Font=Enum.Font.GothamBold,TextSize=mobile and 14 or 15,TextWrapped=true},parent)
 style(b,round and UDim.new(1,0))
 b.Activated:Connect(function() fn(b) end)
 return b
end

-- หลอดสถานะ (มือถือ: ซ้ายบน / คอม: ซ้ายล่าง)
local hud=mobile and panel(UDim2.fromOffset(180,104),UDim2.fromOffset(8,56)) or panel(UDim2.fromOffset(290,148),UDim2.new(0,16,1,-164))
local bars={}
for i,v in {{"เลือด",Color3.fromRGB(190,60,55)},{"สแตมินา",Color3.fromRGB(200,160,50)},{"มานา",Color3.fromRGB(60,110,200)},{"สติ",Color3.fromRGB(130,80,175)}} do
 local h=mobile and 20 or 29
 local back=make("Frame",{Size=UDim2.new(1,-16,0,h),Position=UDim2.fromOffset(8,8+(i-1)*(h+4)),BackgroundColor3=Color3.fromRGB(10,16,13),BorderSizePixel=0},hud)
 make("UICorner",{},back)
 local fill=make("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=v[2],BorderSizePixel=0},back) make("UICorner",{},fill)
 bars[i]={fill=fill,label=text("",UDim2.fromScale(1,1),UDim2.new(),back,mobile and 12 or 14),name=v[1]}
end
local top=panel(UDim2.fromOffset(mobile and 270 or 420,32),UDim2.new(.5,mobile and -135 or -210,0,8))
local info=text("",UDim2.fromScale(1,1),UDim2.new(),top,mobile and 12 or 15)
local warn=text("",UDim2.new(.8,0,0,26),UDim2.new(.1,0,0,44),gui,mobile and 13 or 18) warn.TextStrokeTransparency=0
local toast=text("",UDim2.new(.7,0,0,40),UDim2.new(.15,0,.22,0),gui,mobile and 16 or 20) toast.TextStrokeTransparency=0

-- หน้าต่างรายการ (ร้านค้า กระเป๋า แอดมิน)
local win=panel(mobile and UDim2.new(.6,0,.78,0) or UDim2.fromOffset(420,470),UDim2.fromScale(.5,.5))
win.AnchorPoint=Vector2.new(.5,.5) win.Visible=false win.ZIndex=2 gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
local title=text("",UDim2.new(1,-50,0,36),UDim2.fromOffset(10,4),win,18) title.TextColor3=GOLD
button("X",UDim2.fromOffset(34,30),UDim2.new(1,-42,0,7),win,function() win.Visible=false end)
local box=make("TextBox",{Size=UDim2.new(1,-20,0,32),Position=UDim2.fromOffset(10,44),PlaceholderText="จำนวน / เลเวล / ชื่อปลดแบน",Text="",BackgroundColor3=CREAM,TextColor3=DARK,Font=Enum.Font.Gotham,TextSize=15,ClearTextOnFocus=false},win) style(box)
local list=make("ScrollingFrame",{BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new()},win)
make("UIListLayout",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder},list)
local function open(name,entries,withBox)
 title.Text=name box.Visible=withBox==true
 list.Position=UDim2.fromOffset(10,withBox and 82 or 44)
 list.Size=UDim2.new(1,-20,1,withBox and -90 or -52)
 for _,c in list:GetChildren() do if c:IsA("TextButton") then c:Destroy() end end
 for i,e in entries do button(e[1],UDim2.new(1,-8,0,36),UDim2.new(),list,e[2] or function() end).LayoutOrder=i end
 win.Visible=true
end

local function A(k) return p:GetAttribute(k) or 0 end
local function bag()
 local e={{"ฟืน "..A("wood").."   อาหาร "..A("food").."   ว่าน "..A("herb")},{"ยา "..A("med").."   กระสุน "..A("ammo").."   แต้ม "..A("points")}}
 local function act(t,cmd,arg) table.insert(e,{t,function() remote:FireServer(cmd,arg) task.delay(.3,function() if win.Visible then bag() end end) end}) end
 act("กินอาหาร","eat") act("ใช้ยา","med")
 for _,u in {{"maxHp","เลือด"},{"maxSta","สแตมินา"},{"maxMana","มานา"},{"maxSan","สติ"},{"def","ป้องกัน"}} do act("อัพ"..u[2].."  ("..A(u[1])..")","up",u[1]) end
 open("กระเป๋าพราน",e)
end

local target=p
local flying,velocity,attach=false,nil,nil
local function fly()
 if flying then flying=false velocity:Destroy() attach:Destroy() return end
 local r=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
 if not r then return end
 attach=make("Attachment",{},r)
 velocity=make("LinearVelocity",{Attachment0=attach,MaxForce=1e9,VectorVelocity=Vector3.zero},r)
 flying=true
end
local function adminMenu()
 if not p:GetAttribute("IsAdmin") then return end
 if not target.Parent then target=p end
 local e={{"เป้าหมาย: "..target.Name.." (แตะเพื่อเปลี่ยน)",function()
  local all=Players:GetPlayers()
  target=all[(table.find(all,target) or 0)%#all+1] adminMenu()
 end},{"บิน เปิด/ปิด",fly}}
 for _,a in {{"goto","วาร์ปไปหา"},{"bring","ดึงมาหาฉัน"},{"heal","ฮีล"},{"inf","สแตมินาไม่จำกัด"},{"level","ตั้งเลเวล"},{"magic","ให้อาคม"},
  {"money","เสกเงิน"},{"wood","เสกฟืน"},{"food","เสกอาหาร"},{"herb","เสกว่าน"},{"med","เสกยา"},{"ammo","เสกกระสุน"},{"sword","เสกดาบ"},{"gun","เสกปืน"},
  {"ghost","เสกผี"},{"bandit","เสกโจร"},{"kill","ฆ่า"},{"kick","เตะออก"},{"ban","แบน"},{"unban","ปลดแบน (พิมพ์ชื่อในช่อง)"}} do
  table.insert(e,{a[2],function() remote:FireServer("admin",a[1],target.Name,box.Text) end})
 end
 open("แผงแอดมิน",e,true)
end

local sprint=false
local function setSprint(on) sprint=on remote:FireServer("sprint",on) end
local function cast() remote:FireServer("magic") end
local door=button("🚪 ออกได้แล้ว",UDim2.fromOffset(120,34),UDim2.new(1,-132,0,mobile and 100 or 60),gui,function() remote:FireServer("home") end)
if mobile then
 button("วิ่ง",UDim2.fromOffset(64,64),UDim2.new(1,-175,1,-85),gui,function(b) setSprint(not sprint) b.BackgroundColor3=sprint and GOLD or DARK end,true)
 button("อาคม",UDim2.fromOffset(64,64),UDim2.new(1,-150,1,-165),gui,cast,true)
 button("กระเป๋า",UDim2.fromOffset(58,58),UDim2.new(1,-70,0,142),gui,bag,true)
else
 button("กระเป๋า [B]",UDim2.fromOffset(120,38),UDim2.new(1,-136,1,-100),gui,bag)
 button("อาคม [Q]",UDim2.fromOffset(120,38),UDim2.new(1,-136,1,-54),gui,cast)
 text("Shift วิ่ง   คลิกเพื่อโจมตี   E โต้ตอบ",UDim2.fromOffset(290,20),UDim2.new(0,16,1,-188),gui,12)
end
if p:GetAttribute("IsAdmin")==nil then p:GetAttributeChangedSignal("IsAdmin"):Wait() end
if p:GetAttribute("IsAdmin") then
 button(mobile and "ADMIN" or "ADMIN [P]",UDim2.fromOffset(90,32),UDim2.new(1,-102,0,mobile and 56 or 104),gui,adminMenu)
end

UIS.InputBegan:Connect(function(i,busy)
 if busy then return end
 if i.KeyCode==Enum.KeyCode.LeftShift then setSprint(true)
 elseif i.KeyCode==Enum.KeyCode.Q then cast()
 elseif i.KeyCode==Enum.KeyCode.B then if win.Visible then win.Visible=false else bag() end
 elseif i.KeyCode==Enum.KeyCode.P then adminMenu()
 end
end)
UIS.InputEnded:Connect(function(i) if i.KeyCode==Enum.KeyCode.LeftShift then setSprint(false) end end)

local mouse=p:GetMouse()
local function hook(c)
 flying=false
 local function tool(t)
  if t:IsA("Tool") and not t:GetAttribute("hooked") then
   t:SetAttribute("hooked",true)
   t.Activated:Connect(function() remote:FireServer("attack",mouse.Hit.Position) end)
  end
 end
 c.ChildAdded:Connect(tool)
 for _,t in c:GetChildren() do tool(t) end
end
p.CharacterAdded:Connect(hook)
if p.Character then hook(p.Character) end

local toastId=0
remote.OnClientEvent:Connect(function(kind,data)
 if kind=="msg" then
  toastId+=1 local id=toastId toast.Text=data
  task.delay(3,function() if id==toastId then toast.Text="" end end)
 elseif kind=="shop" then
  local e={}
  for _,item in data do table.insert(e,{item.name.."  "..item.price.." บาท",function() remote:FireServer("buy",item.id) end}) end
  open("ร้านค้าหมู่บ้าน",e)
 end
end)

Run.RenderStepped:Connect(function()
 local c=p.Character
 local h=c and c:FindFirstChildOfClass("Humanoid")
 if not h then return end
 local values={{h.Health,h.MaxHealth},{A("sta"),A("maxSta")},{A("mana"),A("maxMana")},{A("san"),A("maxSan")}}
 for i,v in values do
  bars[i].fill.Size=UDim2.fromScale(math.clamp(v[1]/math.max(v[2],1),0,1),1)
  bars[i].label.Text=bars[i].name.." "..math.floor(v[1]).."/"..math.floor(v[2])
 end
 local t=Lighting.ClockTime
 local night=t<6 or t>=18
 info.Text=string.format("วันที่ %d  %02d:%02d  |  %d บาท  |  Lv.%d",day.Value,math.floor(t),math.floor(t%1*60),A("money"),A("level"))
 warn.Text=night and (p:GetAttribute("magic") and "กลางคืน: อาคมคุ้มครอง ลงไปปราบผีได้" or "กลางคืน: ขึ้นห้าง ห้ามลงพื้น! ฟันไล่สิ่งที่ปีนขึ้นมา") or ""
 warn.TextColor3=Color3.fromRGB(255,120,100)
 door.Visible=day.Value>=2
 if flying and velocity.Parent then
  local look=workspace.CurrentCamera.CFrame.LookVector
  local move=h.MoveDirection
  local forward=Vector3.new(look.X,0,look.Z)
  local y=forward.Magnitude>0 and look.Y*move:Dot(forward.Unit) or 0
  velocity.VectorVelocity=(move+Vector3.new(0,y,0))*70
 end
end)
