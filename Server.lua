-- GameServer (ServerScriptService)
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Lighting=game:GetService("Lighting")
local Debris=game:GetService("Debris")

local ADMIN="ABCD36880"
local DAY_SECONDS=60 -- 1 วันในเกม (กลางวันครึ่งหนึ่ง กลางคืนครึ่งหนึ่ง)
local SHOP={{id="sword",name="ดาบ",price=150},{id="gun",name="ปืน",price=400},{id="ammo",name="กระสุน 10 นัด",price=40},{id="med",name="ยา",price=30}}
local SELL={wood=5,food=8,herb=15}
local WEAPON={knife={dmg=15,range=11,cd=.5,size=Vector3.new(.2,.35,2),color=Color3.fromRGB(190,190,200)},
 sword={dmg=35,range=14,cd=.7,size=Vector3.new(.2,.4,4.5),color=Color3.fromRGB(230,230,240)},
 gun={dmg=50,range=150,cd=1,size=Vector3.new(.35,.5,3),color=Color3.fromRGB(60,45,35)}}
local NAMES={knife="มีด",sword="ดาบ",gun="ปืน"}
local UP={maxHp=20,maxSta=20,maxMana=20,maxSan=20,def=2}

local remote=Instance.new("RemoteEvent") remote.Name="R" remote.Parent=RS
local day=Instance.new("IntValue") day.Name="Day" day.Value=1 day.Parent=RS
local world=Instance.new("Folder") world.Name="World" world.Parent=workspace
local assets=game:GetService("ServerStorage"):FindFirstChild("Assets")
local enemies,cool={},{}
local night=false

local function rgb(r,g,b) return Color3.fromRGB(r,g,b) end
local function msg(p,t) remote:FireClient(p,"msg",t) end
local function get(p,k) return p:GetAttribute(k) or 0 end
local function add(p,k,n) p:SetAttribute(k,get(p,k)+n) end
local function alive(p)
 local c=p.Character local h=c and c:FindFirstChildOfClass("Humanoid")
 local r=c and c:FindFirstChild("HumanoidRootPart")
 if h and r and h.Health>0 then return r,h end
end
local function flat(v) return Vector3.new(v.X,0,v.Z) end

-- โมเดลจาก Toolbox: ใส่ใน ServerStorage.Assets (สคริปต์ที่ติดมาจะถูกลบกันไวรัส)
local function asset(name)
 local a=assets and assets:FindFirstChild(name)
 if not a then return end
 local c=a:Clone()
 for _,d in c:GetDescendants() do if d:IsA("LuaSourceContainer") then d:Destroy() end end
 return c
end

local function part(size,pos,color,mat,parent,class)
 local p=Instance.new(class or "Part") p.Anchored=true p.Size=size
 p.CFrame=typeof(pos)=="CFrame" and pos or CFrame.new(pos)
 p.Color=color p.Material=mat or Enum.Material.SmoothPlastic p.Parent=parent or world
 return p
end
local function label(p,text)
 local g=Instance.new("BillboardGui") g.Name="Tag" g.Size=UDim2.fromOffset(150,28) g.StudsOffset=Vector3.new(0,4,0) g.MaxDistance=90 g.Parent=p
 local t=Instance.new("TextLabel") t.Size=UDim2.fromScale(1,1) t.BackgroundTransparency=1 t.TextColor3=rgb(255,225,150)
 t.TextStrokeTransparency=0 t.Font=Enum.Font.GothamBold t.TextScaled=true t.Text=text t.Parent=g
 return t
end
local function prompt(p,text,fn,hold)
 local x=Instance.new("ProximityPrompt") x.ActionText=text x.HoldDuration=hold or 0 x.RequiresLineOfSight=false x.MaxActivationDistance=12 x.Parent=p
 x.Triggered:Connect(function(pl) if alive(pl) then fn(pl,x) end end)
 return x
end
local function xp(p,n)
 add(p,"xp",n)
 while get(p,"xp")>=get(p,"level")*40 do
  add(p,"xp",-get(p,"level")*40) add(p,"level",1) add(p,"points",2) msg(p,"เลเวลอัพ! ได้ 2 แต้มอัพเกรด")
 end
end

---------------- สร้างโลก ----------------
local wood,thatch=rgb(120,75,40),rgb(150,60,40)
part(Vector3.new(900,4,900),Vector3.new(0,-2,0),rgb(65,110,50),Enum.Material.Grass)
part(Vector3.new(110,.2,110),Vector3.new(0,.1,0),rgb(170,130,85),Enum.Material.Ground)
local spawnPad=Instance.new("SpawnLocation") spawnPad.Anchored=true spawnPad.Size=Vector3.new(8,1,8) spawnPad.Position=Vector3.new(0,.5,18) spawnPad.Parent=world

local function house(x,z)
 for _,dx in {-7,7} do for _,dz in {-5,5} do part(Vector3.new(1,6,1),Vector3.new(x+dx,3,z+dz),wood,Enum.Material.Wood) end end
 part(Vector3.new(16,1,12),Vector3.new(x,6,z),wood,Enum.Material.WoodPlanks)
 part(Vector3.new(14,6,1),Vector3.new(x,9.5,z-4.5),wood,Enum.Material.WoodPlanks)
 for _,dx in {-6.5,6.5} do part(Vector3.new(1,6,8),Vector3.new(x+dx,9.5,z-1),wood,Enum.Material.WoodPlanks) end
 for _,s in {1,-1} do
  part(Vector3.new(18,6,7),CFrame.new(x,15.5,z+s*3.5)*CFrame.Angles(0,s==1 and math.pi or 0,0),thatch,Enum.Material.WoodPlanks,world,"WedgePart")
 end
end
house(-36,-22) house(36,-22) house(-34,34) house(34,34)

local function stall(x,text,action,fn)
 local c=part(Vector3.new(8,3,3),Vector3.new(x,1.5,0),wood,Enum.Material.WoodPlanks)
 for _,dx in {-4,4} do part(Vector3.new(.5,8,.5),Vector3.new(x+dx,4,-2),wood) end
 part(Vector3.new(10,.5,6),Vector3.new(x,8,-1),thatch,Enum.Material.Fabric)
 label(c,text) prompt(c,action,fn)
 return c
end
local shop=stall(-18,"ร้านค้าหมู่บ้าน","ซื้อของ",function(p) remote:FireClient(p,"shop",SHOP) end)
stall(18,"จุดรับซื้อของป่า","ขายทั้งหมด",function(p)
 local total=0
 for k,v in SELL do total+=get(p,k)*v p:SetAttribute(k,0) end
 add(p,"money",total) msg(p,total>0 and ("ขายได้ "..total.." บาท") or "ยังไม่มีของขาย")
end)
for i=-4,4 do for _,z in {-44,-34} do part(Vector3.new(.4,8,.4),Vector3.new(i*1.6,4,z),rgb(50,50,55),Enum.Material.Metal) end end
label(part(Vector3.new(14,1,11),Vector3.new(0,8.5,-39),wood),"คุกหมู่บ้าน (พาโจรกลับมา)")

local function respawnable(obj,hit,action,item,n,hold)
 prompt(hit,action,function(p)
  if not obj.Parent then return end
  obj.Parent=nil add(p,item,n) xp(p,8) msg(p,action.."สำเร็จ +"..n)
  task.delay(25,function() obj.Parent=world end)
 end,hold)
end
local function spot(min,max)
 local a,d=math.random()*math.pi*2,math.random(min,max)
 return Vector3.new(math.cos(a)*d,0,math.sin(a)*d)
end
for i=1,110 do
 local pos=spot(75,250)
 local blocked=false
 for j=0,7 do local a=j*math.pi/4+.4 if (pos-Vector3.new(math.cos(a)*145,0,math.sin(a)*145)).Magnitude<15 then blocked=true end end
 if blocked then continue end
 local m=asset("Tree")
 if m and m:IsA("Model") then
  for _,d in m:GetDescendants() do if d:IsA("BasePart") then d.Anchored=true end end
  m:PivotTo(CFrame.new(pos+Vector3.new(0,m:GetExtentsSize().Y/2,0)))
 else
  m=Instance.new("Model")
  m.PrimaryPart=part(Vector3.new(2,12,2),pos+Vector3.new(0,6,0),wood,Enum.Material.Wood,m)
  part(Vector3.new(10,8,10),pos+Vector3.new(0,14,0),rgb(40,math.random(80,120),45),Enum.Material.Grass,m).Shape=Enum.PartType.Ball
 end
 m.Parent=world
 local hit=m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart",true)
 if hit then respawnable(m,hit,"ตัดฟืน","wood",2,1.5) end
end
for i=1,80 do
 local herb=i%2==0
 local b=part(Vector3.new(2,2,2),spot(65,230)+Vector3.new(0,1,0),herb and rgb(90,230,140) or rgb(220,80,60),Enum.Material.Grass)
 b.Shape=Enum.PartType.Ball b.CanCollide=false
 label(b,herb and "ว่านป่า" or "เห็ดและผลไม้")
 respawnable(b,b,herb and "เก็บว่าน" or "เก็บอาหาร",herb and "herb" or "food",1,.6)
end

local stands={}
for i=0,7 do
 local a=i*math.pi/4+.4
 local x,z=math.cos(a)*145,math.sin(a)*145
 for _,dx in {-4.5,4.5} do for _,dz in {-4.5,4.5} do part(Vector3.new(.8,16,.8),Vector3.new(x+dx,8,z+dz),wood,Enum.Material.Wood) end end
 label(part(Vector3.new(10,1,10),Vector3.new(x,16,z),wood,Enum.Material.WoodPlanks),"ห้าง")
 for _,dx in {-5,5} do part(Vector3.new(.5,2.5,10),Vector3.new(x+dx,17.7,z),wood) end
 part(Vector3.new(10,2.5,.5),Vector3.new(x,17.7,z-5),wood)
 local t=part(Vector3.new(2,18,2),Vector3.new(x,9,z+6),wood,Enum.Material.Wood,world,"TrussPart")
 table.insert(stands,{center=Vector3.new(x,19,z),ladder=Vector3.new(x,3,z+8)})
end

local rock=rgb(75,72,70)
part(Vector3.new(44,24,4),Vector3.new(0,12,-352),rock,Enum.Material.Slate)
for _,x in {-22,22} do part(Vector3.new(4,24,36),Vector3.new(x,12,-334),rock,Enum.Material.Slate) end
part(Vector3.new(48,4,40),Vector3.new(0,26,-334),rock,Enum.Material.Slate)
local hermit=part(Vector3.new(3,4,2),Vector3.new(0,2,-344),rgb(190,110,40),Enum.Material.Fabric)
part(Vector3.new(2,2,2),Vector3.new(0,5,-344),rgb(220,180,140)).Shape=Enum.PartType.Ball
local fire=Instance.new("PointLight") fire.Color=rgb(255,170,80) fire.Range=45 fire.Brightness=2 fire.Parent=hermit
label(hermit,"ฤาษี (ค่าครู: ว่าน 5)")
prompt(hermit,"เรียนอาคม",function(p)
 if p:GetAttribute("magic") then return msg(p,"เจ้ามีอาคมแล้ว") end
 if get(p,"herb")<5 then return msg(p,"นำว่านป่ามา 5 ต้นเป็นค่าครู") end
 add(p,"herb",-5) p:SetAttribute("magic",true) msg(p,"ได้รับอาคม! ลงไปสู้ผีได้แล้ว กด Q หรือปุ่มอาคม")
end,2)

---------------- ศัตรู ----------------
local GHOSTS={{"ผีกระสือ",rgb(200,40,60)},{"ผีปอบ",rgb(90,110,80)},{"เปรต",rgb(150,150,170)},{"สิ่งผิดปกติ",rgb(15,10,20)}}
local function makeEnemy(kind,pos,level,forced)
 local g=GHOSTS[math.random(#GHOSTS)]
 local ghost=kind=="ghost"
 local m=asset(ghost and "Ghost" or "Bandit")
 if not (m and m:IsA("Model")) then
  m=Instance.new("Model")
  local color=ghost and g[2] or rgb(70,55,45)
  m.PrimaryPart=part(Vector3.new(2,3,1),Vector3.new(0,3,0),color,nil,m)
  part(Vector3.new(1.4,1.4,1.4),Vector3.new(0,5.2,0),ghost and color or rgb(200,150,110),nil,m)
  for _,x in {-.6,.6} do part(Vector3.new(.7,2,.8),Vector3.new(x,.6,0),color,nil,m) part(Vector3.new(.6,2.6,.7),Vector3.new(x*2.4,3,0),color,nil,m) end
  if ghost then for _,x in {-.3,.3} do part(Vector3.new(.25,.2,.1),Vector3.new(x,5.4,-.75),rgb(255,30,30),Enum.Material.Neon,m) end end
 end
 m.PrimaryPart=m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart",true)
 for _,d in m:GetDescendants() do if d:IsA("BasePart") then d.Anchored=true d.CanCollide=false end end
 m:PivotTo(CFrame.new(pos)) m.Parent=world
 local hp=ghost and 40+25*level or 60+10*level
 local name=ghost and g[1] or "โจรป่า"
 enemies[m]={ghost=ghost,hp=hp,name=name,dmg=ghost and 6+2*level or 5+level,speed=ghost and 9 or 11,cd=0,forced=forced,
  tag=label(m.PrimaryPart,name.." "..hp)}
end
local function remove(m) enemies[m]=nil m:Destroy() end

local function damage(p,m,amount)
 local e,r=enemies[m],alive(p)
 if not e or not r or e.down then return end
 if e.ghost and not p:GetAttribute("magic") then
  local away=flat(m:GetPivot().Position-r.Position).Unit
  local to=m:GetPivot().Position+away*30
  m:PivotTo(CFrame.new(to.X,3,to.Z))
  return msg(p,"ไล่ผีไปได้ชั่วคราว ต้องมีอาคมถึงจะปราบได้")
 end
 e.hp-=amount e.tag.Text=e.name.." "..math.max(0,math.floor(e.hp))
 if e.hp>0 then return end
 if e.ghost then remove(m) xp(p,30) msg(p,"ปราบผีสำเร็จ!") return end
 e.down=true e.tag.Text="โจรหมดแรง (กดมัด)"
 prompt(m.PrimaryPart,"มัดโจร",function(pl,x) e.carrier=pl x:Destroy() msg(pl,"พาโจรกลับหมู่บ้าน") end,1.5)
end

local function hurt(p,d) local _,h=alive(p) if h then h:TakeDamage(math.max(1,d-get(p,"def"))) end end

local total=0
Run.Heartbeat:Connect(function(dt)
 total+=dt*24/DAY_SECONDS
 local clock=(6+total)%24
 Lighting.ClockTime=clock
 day.Value=1+math.floor(total/24)
 night=clock<6 or clock>=18
 for m,e in enemies do
  if not m.Parent or not m.PrimaryPart then remove(m) continue end
  if e.ghost and not night and not e.forced then remove(m) continue end
  local pos=m:GetPivot().Position
  if e.down then
   local c=e.carrier
   if c then
    local r=alive(c)
    if not r then e.carrier=nil
     prompt(m.PrimaryPart,"มัดโจร",function(pl,x) e.carrier=pl x:Destroy() end,1.5)
    else
     m:PivotTo(r.CFrame*CFrame.new(0,0,3))
     if flat(r.Position).Magnitude<55 then add(c,"money",120) xp(c,40) msg(c,"ส่งโจรเข้าคุก ได้ 120 บาท") remove(m) end
    end
   end
   continue
  end
  local target,best=nil,e.ghost and 200 or 35
  for _,p in Players:GetPlayers() do
   local r=alive(p)
   if r and (e.forced or flat(r.Position).Magnitude>60) then
    local d=(r.Position-pos).Magnitude
    if d<best then best,target=d,r end
   end
  end
  if not target then continue end
  local goal,speed=target.Position,e.speed
  if target.Position.Y>12 then
   for _,s in stands do
    if flat(target.Position-s.center).Magnitude<9 then
     if flat(pos-s.ladder).Magnitude>1.5 then
      if pos.Y<5 then goal=s.ladder end
     elseif pos.Y<target.Position.Y-1 then goal,speed=Vector3.new(s.ladder.X,target.Position.Y+3,s.ladder.Z),2.5 end
    end
   end
  end
  local d=goal-pos
  if d.Magnitude>1 then
   local to=pos+d.Unit*speed*dt
   local look=flat(d).Magnitude>.1 and flat(d).Unit or Vector3.zAxis
   m:PivotTo(CFrame.lookAt(to,to+look))
  end
  if (target.Position-pos).Magnitude<6 and os.clock()>e.cd then
   e.cd=os.clock()+1.5
   local p=Players:GetPlayerFromCharacter(target.Parent)
   if p then hurt(p,e.dmg) end
  end
 end
end)

task.spawn(function()
 while true do
  task.wait(7)
  local ghosts,bandits=0,0
  for _,e in enemies do if e.ghost then ghosts+=1 else bandits+=1 end end
  for _,p in Players:GetPlayers() do
   local r=alive(p)
   if night and r and flat(r.Position).Magnitude>60 and ghosts<#Players:GetPlayers()*3 then
    local at=r.Position+spot(35,45)
    makeEnemy("ghost",Vector3.new(at.X,3,at.Z),get(p,"level")) ghosts+=1
   end
  end
  if not night and bandits<3 and Players:GetPlayers()[1] then makeEnemy("bandit",spot(100,220)+Vector3.new(0,3,0),get(Players:GetPlayers()[1],"level")) end
 end
end)

task.spawn(function()
 while true do
  local dt=task.wait(.25)
  for _,p in Players:GetPlayers() do
   local r,h=alive(p)
   if not r then continue end
   local run=p:GetAttribute("sprint") and h.MoveDirection.Magnitude>0 and get(p,"sta")>1
   h.WalkSpeed=run and 26 or 16
   local inf=p:GetAttribute("inf")
   p:SetAttribute("sta",inf and get(p,"maxSta") or math.clamp(get(p,"sta")+(run and -10 or 7)*dt,0,get(p,"maxSta")))
   p:SetAttribute("mana",math.min(get(p,"mana")+3*dt,get(p,"maxMana")))
   local change=3
   if night and flat(r.Position).Magnitude>60 then
    change=r.Position.Y>12 and -.5 or (p:GetAttribute("magic") and 0 or -7)
   end
   p:SetAttribute("san",math.clamp(get(p,"san")+change*dt,0,get(p,"maxSan")))
   if get(p,"san")<=0 then h:TakeDamage(5*dt) end
  end
 end
end)

---------------- ผู้เล่น ----------------
local function giveTool(p,id)
 local bag=p:FindFirstChildOfClass("Backpack")
 if not bag or bag:FindFirstChild(NAMES[id]) or (p.Character and p.Character:FindFirstChild(NAMES[id])) then return end
 local t=asset(NAMES[id]=="มีด" and "Knife" or id=="sword" and "Sword" or "Gun")
 if not (t and t:IsA("Tool")) then
  t=Instance.new("Tool")
  local h=part(WEAPON[id].size,Vector3.zero,WEAPON[id].color,Enum.Material.Metal,t)
  h.Name="Handle" h.Anchored=false h.CanCollide=false
  t.GripPos=Vector3.new(0,0,WEAPON[id].size.Z/3)
 end
 t.Name=NAMES[id] t.CanBeDropped=false t:SetAttribute("id",id) t.Parent=bag
end
local function refill(p)
 local _,h=alive(p)
 if h then h.MaxHealth=get(p,"maxHp") h.Health=h.MaxHealth end
 p:SetAttribute("sta",get(p,"maxSta")) p:SetAttribute("mana",get(p,"maxMana")) p:SetAttribute("san",get(p,"maxSan"))
end
local function join(p)
 for k,v in {money=100,wood=0,food=1,herb=0,med=1,ammo=0,level=1,xp=0,points=0,maxHp=100,maxSta=100,maxMana=100,maxSan=100,def=0} do p:SetAttribute(k,v) end
 p:SetAttribute("IsAdmin",p.Name==ADMIN)
 local function setup(c)
  c:WaitForChild("Humanoid") c:WaitForChild("HumanoidRootPart") p:WaitForChild("Backpack") task.wait(.3)
  refill(p) giveTool(p,"knife")
  for _,id in {"sword","gun"} do if p:GetAttribute("has_"..id) then giveTool(p,id) end end
 end
 p.CharacterAdded:Connect(setup)
 if p.Character then task.spawn(setup,p.Character) end
end
Players.PlayerAdded:Connect(join)
for _,p in Players:GetPlayers() do join(p) end

local function nearest(pos,range)
 local found,best=nil,range
 for m in enemies do
  local d=(m:GetPivot().Position-pos).Magnitude
  if d<best then found,best=m,d end
 end
 return found
end

local function admin(p,act,name,value)
 if p.Name~=ADMIN then return end
 value=tostring(value or "")
 if act=="unban" then
  local ok=pcall(function() Players:UnbanAsync({UserIds={Players:GetUserIdFromNameAsync(value)},ApplyToUniverse=true}) end)
  return msg(p,ok and "ปลดแบนแล้ว" or "ปลดแบนไม่สำเร็จ")
 end
 local t=Players:FindFirstChild(tostring(name))
 if not t then return msg(p,"ไม่พบผู้เล่น") end
 local r,h=alive(t) local me=alive(p)
 local n=math.clamp(math.floor(tonumber(value) or 100),1,100000)
 if act=="goto" and r and me then me.CFrame=r.CFrame*CFrame.new(0,0,4)
 elseif act=="bring" and r and me then r.CFrame=me.CFrame*CFrame.new(0,0,-4)
 elseif act=="kick" and t~=p then t:Kick("ถูกแอดมินเตะออกจากเกม")
 elseif act=="ban" and t~=p then
  local ok,err=pcall(function() Players:BanAsync({UserIds={t.UserId},Duration=-1,DisplayReason="ถูกแบนโดยแอดมิน",PrivateReason="admin panel",ApplyToUniverse=true}) end)
  msg(p,ok and "แบนแล้ว" or ("แบนไม่สำเร็จ: "..tostring(err)))
 elseif act=="kill" and h then h.Health=0
 elseif act=="heal" then refill(t)
 elseif act=="inf" then t:SetAttribute("inf",not t:GetAttribute("inf")) msg(p,"สแตมินาไม่จำกัด: "..(t:GetAttribute("inf") and "เปิด" or "ปิด"))
 elseif act=="level" then t:SetAttribute("points",get(t,"points")+math.max(0,n-get(t,"level"))*2) t:SetAttribute("level",n)
 elseif act=="magic" then t:SetAttribute("magic",true)
 elseif act=="ghost" and r then makeEnemy("ghost",Vector3.new(r.Position.X+20,3,r.Position.Z),get(t,"level"),true)
 elseif act=="bandit" and r then makeEnemy("bandit",r.Position+Vector3.new(20,0,0),get(t,"level"))
 elseif act=="sword" or act=="gun" then t:SetAttribute("has_"..act,true) giveTool(t,act)
 elseif table.find({"money","wood","food","herb","med","ammo"},act) then add(t,act,n)
 end
end

remote.OnServerEvent:Connect(function(p,cmd,a,b,c)
 if cmd=="admin" then return admin(p,a,b,c) end
 local r,h=alive(p)
 if not r then return end
 if cmd=="sprint" then p:SetAttribute("sprint",a==true)
 elseif cmd=="attack" then
  local tool=p.Character:FindFirstChildOfClass("Tool")
  local id=tool and tool:GetAttribute("id")
  local w=WEAPON[id]
  if not w or os.clock()<(cool[p] or 0) then return end
  cool[p]=os.clock()+w.cd
  if id=="gun" then
   if get(p,"ammo")<1 then return msg(p,"กระสุนหมด ซื้อที่ร้านค้า") end
   add(p,"ammo",-1)
   if typeof(a)=="Vector3" then
    local m=nearest(a,8)
    if m and (m:GetPivot().Position-r.Position).Magnitude<w.range then damage(p,m,w.dmg+get(p,"level")*2) end
   end
  else
   local s=Instance.new("StringValue") s.Name="toolanim" s.Value="Slash" s.Parent=tool -- อนิเมชั่นฟันของ Roblox
   local m=nearest(r.Position,w.range)
   if m then damage(p,m,w.dmg+get(p,"level")*2) end
  end
 elseif cmd=="magic" then
  if not p:GetAttribute("magic") then return msg(p,"ต้องเรียนอาคมกับฤาษีในถ้ำก่อน") end
  if get(p,"mana")<30 then return msg(p,"มานาไม่พอ") end
  add(p,"mana",-30)
  local b=part(Vector3.one*30,r.Position,rgb(255,200,60),Enum.Material.ForceField)
  b.Shape=Enum.PartType.Ball b.CanCollide=false Debris:AddItem(b,.4)
  for m in enemies do if (m:GetPivot().Position-r.Position).Magnitude<20 then damage(p,m,35+get(p,"level")*10) end end
 elseif cmd=="buy" and (r.Position-shop.Position).Magnitude<25 then
  for _,item in SHOP do
   if item.id==a then
    if p:GetAttribute("has_"..item.id) then return msg(p,"มีแล้ว") end
    if get(p,"money")<item.price then return msg(p,"เงินไม่พอ") end
    add(p,"money",-item.price)
    if a=="sword" or a=="gun" then p:SetAttribute("has_"..a,true) giveTool(p,a) else add(p,a,a=="ammo" and 10 or 1) end
    msg(p,"ซื้อ"..item.name.."แล้ว")
   end
  end
 elseif cmd=="eat" and get(p,"food")>0 then add(p,"food",-1) add(p,"sta",40) h.Health+=15
 elseif cmd=="med" and get(p,"med")>0 then add(p,"med",-1) h.Health+=50 add(p,"san",30)
 elseif cmd=="up" and UP[a] and get(p,"points")>0 then
  add(p,"points",-1) add(p,a,UP[a])
  if a=="maxHp" then h.MaxHealth=get(p,a) end
 elseif cmd=="home" and day.Value>=2 then r.CFrame=CFrame.new(0,4,18)
 end
end)
Players.PlayerRemoving:Connect(function(p)
 cool[p]=nil
 for m,e in enemies do if e.carrier==p then remove(m) end end
end)
