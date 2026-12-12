local Actors=require("src.actors")
local Enemies={catalog={},order={}}

-- The attack and gait are independent so the editor and campaign use the same actors.
local function add(id,name,shape,color,w,h,hp,speed,gait,attack,element)
    local spec={id=id,name=name,shape=shape,color=color,w=w,h=h,hp=hp,speed=speed,gait=gait,
        attack=attack,element=element,reward=2+hp,flying=gait=="fly" or gait=="swim"}
    Enemies.catalog[id]=spec
    Enemies.order[#Enemies.order+1]=spec
    return spec
end
add("babydino","Baby dinosaur","raptor","90AB65",30,28,1,55,"hop","leap")
add("mammoth","Angry mammoth","mammoth","997855",46,42,3,39,"walk","quake")
add("sabertooth","Sabertooth tiger","cat","DB9D52",40,28,2,70,"walk","rush")
add("icespider","Ice spider","spider","8BBBCB",34,21,2,52,"walk","web","ice")
add("snowsnake","Snow snake","snake","AEC3DD",37,17,1,68,"slither","spit","ice")
add("pterodactyl","Pterodactyl","wings","A37C91",42,24,2,52,"fly","dive")
add("lavamonster","Lava monster","flame","D4703E",36,37,2,44,"hop","lob","fire")
add("giantpenguin","Giant penguin","penguin","517181",33,42,2,44,"walk","slide","ice")
add("skeleton","Frozen skeleton","bones","DDDCC9",25,39,2,46,"walk","fan","ice")
add("crab","Prehistoric crab","crab","C98463",34,23,2,57,"walk","pinch")
add("armadillo","Rolling armadillo","shell","A38A71",32,26,2,45,"walk","slide")
add("poisonfrog","Poison frog","frog","7BA759",30,24,1,47,"hop","spit","venom")
add("giantbat","Giant bat","bat","77718E",38,22,1,80,"fly","screech")
add("icegolem","Ice golem","golem","93BFCF",43,44,3,35,"walk","quake","ice")
add("firegolem","Fire golem","golem","B75A40",45,46,3,32,"walk","pillar","fire")
add("snowwolf","Snow wolf","wolf","9DAFB8",42,27,2,78,"walk","leap","ice")
add("squirrel","Angry squirrel","squirrel","B58356",28,30,1,66,"hop","lob")
add("mosquito","Giant mosquito","insect","B6A77B",32,20,1,73,"fly","sting")
add("cavemonster","Cave monster","cave","766D79",35,37,3,36,"walk","screech")
add("walkingcactus","Walking cactus","cactus","6F9565",29,38,2,38,"walk","fan","fire")
add("icedragon","Ice dragon","dragon","779DBB",51,30,3,54,"fly","beam","ice")
add("lavadragon","Lava dragon","dragon","BA5944",52,33,3,60,"fly","fan","fire")
add("stonedino","Stone dinosaur","raptor","847F71",47,43,3,37,"walk","rush")
add("frozenmonkey","Frozen monkey","monkey","86AFCB",27,29,2,58,"hop","lob","ice")
add("burstsnowball","Exploding snowball","orb","D7E5F0",27,27,1,58,"walk","burst","ice")
add("giantbeetle","Giant beetle","beetle","6C8C64",36,23,2,62,"walk","pinch")
add("jellyfish","Flying jellyfish","jelly","B497C6",34,32,1,34,"fly","pillar")
add("prehistoricfish","Prehistoric fish","fish","528FA0",35,24,2,52,"swim","sting")
add("crystalmonster","Crystal monster","crystal","9B8DBD",37,41,3,32,"walk","beam")
add("shadowsloth","Shadow sloth","sloth","665477",29,42,3,54,"walk","blink")

local function boss(id,name,shape,color,hp,gait,element,attacks,final)
    local spec=add(id,name,shape,color,final and 92 or 72,final and 88 or 65,hp,35,gait,attacks[1],element)
    spec.attacks=attacks
    spec.phases=final and 3 or 2
    spec.reward=final and 100 or 35
end
boss("canopyqueen","Canopy Queen","beetle","567054",7,"walk",nil,{"lob","rush","pillar"})
boss("sporeking","Spore King","mushroom","A85570",8,"walk",nil,{"fan","leap","burst"})
boss("thunderhorn","Thunderhorn","horn","A68760",8,"walk",nil,{"rush","quake","fan"})
boss("fossilking","Fossil King","bones","D3BD9E",9,"walk",nil,{"pillar","leap","beam"})
boss("tidewarden","Tide Warden","crab","508E99",8,"walk","ice",{"pinch","web","lob"})
boss("icebergqueen","Iceberg Queen","penguin","537992",9,"walk","ice",{"slide","fan","quake"})
boss("cinderheart","Cinderheart","flame","B9553E",9,"walk","fire",{"pillar","burst","rush"})
boss("calderakeeper","Caldera Keeper","dragon","AB523C",10,"walk","fire",{"beam","fan","leap"})
boss("glaciergiant","Glacier Giant","crystal","7D9DC7",10,"walk","ice",{"quake","web","screech"})
boss("ancientfrost","Ancient Frost","sloth","566696",12,"walk","ice",{"lob","blink","pillar","fan","quake"},true)

function Enemies.new(id,x,y,lo,hi,serial)
    local spec=assert(Enemies.catalog[id])
    return {kind=id,x=x,y=y,w=spec.w,h=spec.h,homeY=y,min=lo,max=hi,vx=spec.speed,
        hp=spec.hp,maxHP=spec.hp,icy=spec.element=="ice",cooldown=1+serial%5*.26,
        phase=1,cycle=0,id="expeditionEnemy"..serial}
end

local function clamp(n,lo,hi)
    return math.max(lo,math.min(hi,n))
end

local function projectile(game,x,y,vx,vy,element,gravity,life,size,effect)
    size=size or 10
    game.enemyShots[#game.enemyShots+1]={x=x,y=y,w=size,h=size,vx=vx,vy=vy,
        element=element or "stone",effect=effect,gravity=gravity or 0,life=life or 2.2,rotation=0}
end

local function aim(e,p,speed)
    local dx=p.x+p.w/2-(e.x+e.w/2)
    local dy=p.y+p.h/2-(e.y+e.h/2)
    local dist=math.max(1,math.sqrt(dx*dx+dy*dy))
    return dx/dist*speed,dy/dist*speed
end

local function strike(e,spec,game)
    local kind=e.pattern
    local x,y=e.x+e.w/2,e.y+e.h*.48
    local speed=1+(e.phase-1)*.2
    local element=spec.element
    if kind=="leap" or kind=="rush" or kind=="slide" or kind=="dive" or kind=="sting" or kind=="pinch" then
        local rates={leap=135,rush=215,slide=200,dive=170,sting=195,pinch=116}
        e.lunge=.55
        e.lungeVX=e.facing*rates[kind]*speed
    elseif kind=="blink" then
        e.x=clamp(e.targetX+e.facing*80,e.min,e.max-e.w)
        game:burst(e.x+e.w/2,y,{.68,.56,.82},12)
    elseif kind=="pillar" then
        game.expThreats[#game.expThreats+1]={x=e.targetX-16,y=e.targetY-66,w=32,h=84,
            life=.48,element=element or "stone"}
    elseif kind=="burst" then
        for i=0,5 do
            local angle=i*math.pi/3
            projectile(game,x,y,math.cos(angle)*115*speed,math.sin(angle)*115*speed,element,90,1.3,8)
        end
    elseif kind=="quake" then
        for _,sign in ipairs({-1,1}) do
            projectile(game,x,e.homeY+e.h-13,sign*165*speed,0,element,0,1.9,12)
        end
    elseif kind=="lob" then
        projectile(game,x,y,e.facing*117*speed,-155,element,390,1.9,13)
    else
        local rates={web=83,spit=145,fan=130,screech=180,beam=240}
        local vx,vy=aim(e,{x=e.targetX,y=e.targetY,w=0,h=0},rates[kind]*speed)
        if kind=="fan" or kind=="beam" then
            local spread=kind=="fan" and 37 or 12
            for i=-1,1 do projectile(game,x,y,vx,vy+i*spread,element,0,1.7,kind=="beam" and 7 or 10) end
        else
            projectile(game,x,y,vx,vy,element,0,kind=="web" and 2.9 or 1.5,kind=="screech" and 17 or 10,kind=="web" and "slow" or nil)
        end
    end
end

function Enemies.phaseThreshold(spec,phase)
    if phase>=spec.phases then return 0 end
    if spec.phases==2 then return math.floor(spec.hp/2) end
    return phase==1 and math.ceil(spec.hp*2/3) or math.floor(spec.hp/3)
end

function Enemies.advancePhase(e,game)
    local spec=Enemies.catalog[e.kind]
    if not spec.phases or e.hp>Enemies.phaseThreshold(spec,e.phase) then return end
    e.phase=e.phase+1
    e.windup=nil
    e.lunge=nil
    e.cycle=e.phase
    e.cooldown=.65
    game:burst(e.x+e.w/2,e.y+e.h*.5,{.94,.72,.44},20)
end

function Enemies.update(e,dt,game)
    local spec=Enemies.catalog[e.kind]
    local p=game.player
    if e.windup then
        e.windup=e.windup-dt
        if e.windup<=0 then
            e.windup=nil
            strike(e,spec,game)
        end
        return
    end
    if e.lunge then
        local progress=1-e.lunge/.55
        e.x=clamp(e.x+e.lungeVX*dt,e.min,e.max-e.w)
        local rise=e.pattern=="leap" and -55 or e.pattern=="dive" and 56 or e.pattern=="sting" and 23 or 0
        e.y=e.homeY+math.sin(progress*math.pi)*rise
        e.lunge=e.lunge-dt
        if e.lunge<=0 then e.lunge=nil; e.vx=e.facing*spec.speed end
        return
    end
    local distance=p.x+p.w/2-(e.x+e.w/2)
    local inRange=math.abs(distance)<(spec.phases and 350 or spec.flying and 165 or 205) and
        math.abs(p.y+p.h/2-e.y-e.h/2)<185 and not p.hidden
    e.x=e.x+e.vx*dt
    if e.x<e.min then e.x=e.min; e.vx=math.abs(e.vx)
    elseif e.x+e.w>e.max then e.x=e.max-e.w; e.vx=-math.abs(e.vx) end
    e.facing=Actors.facing(e.vx,e.facing)
    local t=game.time+e.id:byte(#e.id)*.2
    local gait=spec.gait
    local offset=gait=="fly" and math.sin(t*3)*18 or gait=="swim" and math.sin(t*2)*10 or
        gait=="hop" and -math.abs(math.sin(t*4))*19 or gait=="slither" and math.sin(t*5)*3 or 0
    e.y=e.homeY+offset
    e.cooldown=math.max(0,e.cooldown-dt)
    if inRange and e.cooldown==0 then
        e.facing=distance<0 and -1 or 1
        e.targetX=p.x+p.w/2
        e.targetY=p.y+p.h/2
        e.cycle=e.cycle+1
        local count=spec.phases and math.min(#spec.attacks,e.phase==3 and 5 or e.phase+1)
        e.pattern=count and spec.attacks[(e.cycle-1)%count+1] or spec.attack
        e.windup=spec.phases and .7 or .52
        e.cooldown=spec.phases and (2.3-(e.phase-1)*.24) or 3.3+spec.w*.016
    end
end

return Enemies
