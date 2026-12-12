local Levels=require("src.levels")
local Actors=require("src.actors")
local Custom=require("src.custom_levels")
local Animation=require("src.sid_animation")
local Eagles=require("src.eagles")
local Grenades=require("src.grenades")
local Terrain=require("src.expedition_terrain")
local Enemies=require("src.expedition_enemies")
local Ability=require("src.abilities")
local Gear=require("src.expedition_shop")
local Game={}
Game.__index=Game
local function overlaps(a,b)
    return a.x<b.x+b.w and b.x<a.x+a.w and a.y<b.y+b.h and b.y<a.y+a.h
end
Game.overlaps=overlaps
function Game.new(save,audio)
    return setmetatable({save=save,audio=audio,time=0,particles={},shots={},camera=0,touch={},jumpBuffer=0},Game)
end
function Game:start(index,retry)
    if self.campaignSave then self.save=self.campaignSave; self.campaignSave=nil end
    self.custom=false; self.sourceCustom=nil
    if not retry and index~=self.save.level then self.save.collected={}; self.save.checkpoint=false end
    self.save.level=index
    self.level=Levels.create(index)
    self:resetPlayer()
end
function Game:startCustom(level,retry)
    local runtime,message=Custom.runtime(level)
    if not runtime then return nil,message end
    if not self.campaignSave then self.campaignSave=self.save end
    if not retry then
        self.save=Custom.copy(self.campaignSave)
        self.save.collected={}; self.save.checkpoint=false
    end
    self.custom=true; self.sourceCustom=Custom.copy(level); self.level=runtime
    self:resetPlayer()
    return true
end
function Game:useAbility()
    return Ability.use(self)
end
function Game:resetPlayer()
    local maxHealth=self.save.equipped.charm=="heart" and 4 or 3
    local armor=Gear.catalog[self.save.equipped.armor]
    self.player={x=self.level.spawn.x,y=self.level.spawn.y,w=23,h=43,vx=0,vy=0,facing=1,health=maxHealth,maxHealth=maxHealth,
        onGround=false,coyote=0,invincible=0,fireTimer=0,sitting=false,magnetTime=30,gliding=false,
        walkPhase=0,walking=false,airJumpsUsed=0,trailTimer=0,
        abilityCooldown=0,abilityTime=0,armorCharges=armor and 1 or 0,
        bananaShield=self.save.equipped.charm=="shield" and 1 or 0}
    if self.save.checkpoint and self.level.checkpoint then
        self.player.x=self.level.checkpoint.x
        self.player.y=self.level.checkpoint.y-10
        self.level.checkpoint.active=true
    end
    self.camera=math.max(0,math.min(self.level.width-960,self.player.x-250))
    self.expThreats={}; self.shots={}; self.enemyShots={}; self.particles={}; self.thrownGrenades={}; self.explosions={}; self.time=0; self.jumpBuffer=0
    self.bossAlive=false; self.finished=false; self.dead=false; self.earned=0; self.kills=0
    self.companion={x=self.player.x-28,y=self.player.y-12}
    self.save.ammo=math.max(5,self.save.ammo)
    self.save.grenades=self.save.grenades or 0
    for index,e in ipairs(self.level.enemies) do
        e.facing=Actors.facing(e.vx)
        e.id=e.id or "enemy"..index
    end
    for _,items in ipairs({self.level.coins,self.level.ammo,self.level.hearts or {},self.level.grenades or {}}) do
        for _,item in ipairs(items) do item.taken=self.save.collected[item.id]==true end
    end
end
function Game:burst(x,y,color,count)
    for i=1,count or 8 do
        self.particles[#self.particles+1]={x=x,y=y,vx=(i%2==0 and -1 or 1)*(25+i*12),vy=-40-i*13,life=.55,max=.55,color=color}
    end
end
function Game:jump() self.jumpBuffer=.14 end
function Game:throwGrenade()
    if self.dead or self.finished or (self.save.grenades or 0)==0 then return false end
    self.save.grenades=0
    self.thrownGrenades[#self.thrownGrenades+1]=Grenades.new(self.player)
    self.audio.play("throw")
    return true
end
function Game:damageEnemy(e,damage,element)
    if e.hp<=0 then return end
    local spec=Enemies.catalog[e.kind]
    if spec and element and element==spec.element then damage=math.max(1,damage-1) end
    if spec and spec.phases then
        if e.phaseGuard and e.phaseGuard>self.time then return end
        local floorHP=Enemies.phaseThreshold(spec,e.phase)
        damage=math.max(0,math.min(damage,e.hp-floorHP))
        if floorHP>0 and e.hp-damage==floorHP then e.phaseGuard=self.time+.7 end
    end
    if e.hp<=damage then self:defeat(e)
    else
        e.hp=e.hp-damage
        if spec and spec.phases then Enemies.advancePhase(e,self) end
    end
end
function Game:explodeGrenade(g)
    local x,y=g.x+g.w/2,g.y+g.h/2
    for _,e in ipairs(self.level.enemies) do
        if e.hp>0 and Grenades.hits(x,y,e) then self:damageEnemy(e,Grenades.damage) end
    end
    self.explosions[#self.explosions+1]={x=x,y=y,radius=Grenades.radius,life=.4,max=.4}
    self:burst(x,y,{1,.65,.22},22); self.audio.play("explosion")
end
function Game:shoot()
    local p=self.player
    if p.fireTimer>0 then return end
    if self.save.ammo<=0 then p.fireTimer=.25; self.notice="Out of sparks! Find an ammo pouch or visit the shop."; self.noticeTime=2; return end
    self.save.ammo=self.save.ammo-1
    local gun=self.save.equipped.gun
    p.fireTimer=gun=="turbo" and .16 or gun=="quick" and .3 or .55
    local special=self.save.equipped.special
    local weapon=Gear.catalog[special]
    local count=weapon and weapon.count or special=="spread" and 3 or 1
    for i=1,count do
        self.shots[#self.shots+1]={x=p.x+p.w/2+p.facing*15,y=p.y+14,w=10,h=10,vx=p.facing*400,
            vy=(i-(count+1)/2)*(weapon and weapon.spread or 105),
            life=weapon and weapon.life or 1.6,frost=special=="frost",meteor=special=="meteor",color=weapon and weapon.color,element=weapon and weapon.element,
            damage=weapon and weapon.damage or special=="meteor" and 2 or 1,
            remainingHits=weapon and weapon.hits or special=="pierce" and 2 or 1,hit={}}
    end
    self.audio.play("shoot")
end
function Game:throwBanana(e)
    if (e.bananasLeft or 0)<=0 then return end
    local facing=Actors.facing(e.vx,e.facing)
    self.enemyShots[#self.enemyShots+1]={x=e.x+e.w/2+facing*17,y=e.y+7,w=12,h=9,
        vx=facing*(160+self.level.index*4),vy=-105,life=2.4,rotation=0}
    e.bananasLeft=e.bananasLeft-1; e.bananasThrown=(e.bananasThrown or 0)+1
    e.throwTimer=e.bananaCooldown or self.level.difficulty.bananaCooldown
end
function Game:hurt(element)
    local p=self.player
    if p.invincible>0 or p.ability=="fireshield" and element=="fire" then return end
    local armor=Gear.catalog[self.save.equipped.armor]
    local shield=p.ability=="iceshield"
    if shield or p.armorCharges>0 and armor and armor.element==element then
        if shield then p.ability=nil; p.abilityTime=0
        else p.armorCharges=p.armorCharges-1 end
        p.invincible=.6
        self:burst(p.x+p.w/2,p.y+p.h/2,{.66,.82,.86},10)
        if shield then
            for _,e in ipairs(self.level.enemies) do
                if e.hp>0 and not e.icy and math.abs(e.x-p.x)<65 and math.abs(e.y-p.y)<65 then e.frozen=.8 end
            end
        end
        return
    end
    p.health=p.health-1; p.invincible=1.5; p.vy=-220
    self.audio.play("hurt"); self:burst(p.x,p.y,{.8,.28,.2},10)
    if p.health<=0 then self.dead=true end
end
function Game:defeat(e)
    if e.hp<=0 then return end
    e.hp=0; self.kills=self.kills+1
    local reward=(e.kind=="bird" or e.kind=="eagle") and 10 or e.kind=="monkey" and 5 or 0
    local spec=Enemies.catalog[e.kind]
    if spec then
        reward=spec.reward
        if spec.phases and not self.custom then
            self.save.bosses=self.save.bosses or {}
            if self.save.bosses[e.kind] then reward=0 end
            self.save.bosses[e.kind]=true
        end
        e.defeatTime=self.time
        self:burst(e.x+e.w/2,e.y+e.h/2,{.87,.74,.52},spec.phases and 28 or 9)
    end
    if reward>0 and e.id and not (spec and spec.phases and not self.custom) then
        if self.save.collected[e.id] then reward=0 else self.save.collected[e.id]=true end
    end
    self.save.coins=self.save.coins+reward
    self.earned=self.earned+reward
    if reward>0 then self.audio.play("coin") end
end
function Game:update(dt,input)
    if self.dead or self.finished then return end
    dt=math.min(dt,1/30)
    self.time=self.time+dt
    local p=self.player
    p.invincible=math.max(0,p.invincible-dt)
    p.fireTimer=math.max(0,p.fireTimer-dt)
    Ability.advance(self,dt)
    if self.level.features then Terrain.update(self,dt,overlaps) end
    self.jumpBuffer=math.max(0,self.jumpBuffer-dt)
    self.noticeTime=math.max(0,(self.noticeTime or 0)-dt)
    if p.onGround then p.coyote=.11 else p.coyote=math.max(0,p.coyote-dt) end
    local direction=(input.right and 1 or 0)-(input.left and 1 or 0)
    local boots=Gear.catalog[self.save.equipped.boots]
    local speed=boots and boots.speed or self.save.equipped.boots=="sprint" and 240 or 195
    if p.swimming then speed=140 end
    if p.slowTime then
        p.slowTime=math.max(0,p.slowTime-dt)
        if p.slowTime>0 then speed=speed*.72 end
    end
    if p.ability=="speedboost" then speed=speed*1.35 end
    local target=direction*speed
    if p.platform and (p.platform.kind=="ice" or p.platform.kind=="float") then
        p.vx=p.vx+(target-p.vx)*math.min(1,dt*10)
    else p.vx=target end
    if p.ability=="dash" then p.vx=p.abilityFacing*490; p.vy=0
    elseif p.ability=="roll" then p.vx=p.abilityFacing*330
    elseif p.ability=="pound" then p.vx=0 end
    if p.wallPush then
        p.wallPush=p.wallPush-dt
        if p.wallPush>0 then p.vx=p.wallPushVX else p.wallPush=nil end
    end
    p.facing=Actors.facing(p.vx,p.facing)
    local airJumps=p.ability=="triplejump" and 2 or self.save.equipped.ability=="doublejump" and 1 or 0
    if p.swimming and self.jumpBuffer>0 then
        p.vy=-250; self.jumpBuffer=0
    elseif self.jumpBuffer>0 and p.coyote>0 then
        p.vy=boots and -boots.jump or self.save.equipped.boots=="boots" and -575 or -530
        p.onGround=false; p.coyote=0; self.jumpBuffer=0; self.audio.play("jump")
    elseif self.jumpBuffer>0 and p.ability=="walljump" and p.wall then
        p.vy=-495; p.wallPush=.18; p.wallPushVX=-p.wall*220
        self.jumpBuffer=0; self.audio.play("jump")
    elseif self.jumpBuffer>0 and p.airJumpsUsed<airJumps and p.ability~="pound" then
        p.vy=-500; p.airJumpsUsed=p.airJumpsUsed+1; p.onGround=false
        self.jumpBuffer=0; self.audio.play("jump")
        self:burst(p.x+p.w/2,p.y+p.h,{.65,.83,.9},6)
    end
    if input.shoot then self:shoot() end
    local previousX=p.x
    p.x=p.x+p.vx*dt
    p.x=math.max(0,math.min(self.level.width-p.w,p.x))
    p.wall=nil
    for _,tile in ipairs(self.level.platforms) do
        if Terrain.solid[tile.kind] and overlaps(p,tile) then
            if p.vx>0 then p.x=tile.x-p.w; p.wall=1
            elseif p.vx<0 then p.x=tile.x+tile.w; p.wall=-1 end
        end
    end
    local top=p.y
    local bottom=p.y+p.h
    p.vy=p.vy+1260*dt
    if p.swimming then
        local swimTarget=input.glide and -185 or input.sit and 130 or 45
        p.vy=p.vy+(swimTarget-p.vy)*math.min(1,dt*11)
    end
    if p.ability=="wallclimb" and p.wall and input.glide then p.vy=-150 end
    if p.ability=="flight" and input.glide and not p.swimming then p.vy=-145 end
    p.gliding=not p.swimming and p.ability~="pound" and self.save.equipped.parachute=="parachute" and input.glide==true and p.vy>0 and not p.onGround
    if p.gliding then p.vy=math.min(p.vy,95) end
    p.y=p.y+p.vy*dt
    p.onGround=false; p.platform=nil
    local landing
    local ceiling
    for _,tile in ipairs(self.level.platforms) do
        if Terrain.supports(tile) and p.vy>=0 and p.x+p.w>tile.x and p.x<tile.x+tile.w and bottom<=tile.y+1 and p.y+p.h>=tile.y then
            if not landing or tile.y<landing.y then landing=tile end
        end
        if p.vy<0 and Terrain.solid[tile.kind] and p.x+p.w>tile.x and p.x<tile.x+tile.w and
            top>=tile.y+tile.h-1 and p.y<=tile.y+tile.h then
            if not ceiling or tile.y+tile.h>ceiling.y+ceiling.h then ceiling=tile end
        end
    end
    if landing then p.y=landing.y-p.h; p.vy=0; p.onGround=true; p.platform=landing; p.gliding=false; p.airJumpsUsed=0; Ability.landed(self) end
    if ceiling then p.y=ceiling.y+ceiling.h; p.vy=0 end
    if p.y<0 then p.y=0; p.vy=math.max(0,p.vy) end
    p.sitting=input.sit==true and p.onGround and direction==0
    local travelled=math.abs(p.x-previousX)
    p.walking=p.onGround and travelled>.001
    if p.walking then
        p.walkPhase=(p.walkPhase+travelled/Animation.stride*math.pi*2)%(math.pi*2)
    else p.walkPhase=0 end
    p.trailTimer=math.max(0,p.trailTimer-dt)
    local trail=Gear.catalog[self.save.equipped.trail]
    if p.walking and (trail or self.save.equipped.trail=="comet") and p.trailTimer==0 then
        p.trailTimer=trail and trail.interval or .08
        self.particles[#self.particles+1]={x=p.x+p.w/2-p.facing*10,y=p.y+p.h-3,
            vx=-p.facing*20,vy=-35,life=.42,max=.42,color=trail and trail.color or {.95,.77,.39},kind=trail and trail.shape or "star"}
    end
    if p.y>590 then p.health=0; self.dead=true; self.audio.play("hurt") end
    local magnet=self.save.equipped.magnet=="magnet" and p.magnetTime>0
    if magnet then p.magnetTime=math.max(0,p.magnetTime-dt) end
    for _,coin in ipairs(self.level.coins) do
        if magnet and not coin.taken then
            local dx=p.x+p.w/2-(coin.x+coin.w/2)
            local dy=p.y+p.h/2-(coin.y+coin.h/2)
            local distance=math.sqrt(dx*dx+dy*dy)
            if distance>0 and distance<=120 then
                local step=math.min(distance,280*dt)
                coin.x=coin.x+dx/distance*step; coin.y=coin.y+dy/distance*step
            end
        end
        if not coin.taken and overlaps(p,coin) then
            coin.taken=true; self.save.collected[coin.id]=true
            local value=self.save.equipped.charm=="lucky" and 2 or 1
            self.save.coins=self.save.coins+value; self.earned=self.earned+value
            self.audio.play("coin"); self:burst(coin.x+6,coin.y,{.91,.62,.13},5)
        end
    end
    for _,ammo in ipairs(self.level.ammo) do
        if not ammo.taken and self.save.ammo<99 and overlaps(p,ammo) then
            ammo.taken=true; self.save.collected[ammo.id]=true
            self.save.ammo=math.min(99,self.save.ammo+5); self.audio.play("ammo")
            self.notice="+5 fireballs. Make them count!"; self.noticeTime=2
        end
    end
    for _,heart in ipairs(self.level.hearts or {}) do
        if not heart.taken and p.health<p.maxHealth and p.health>0 and overlaps(p,heart) then
            heart.taken=true; self.save.collected[heart.id]=true
            p.health=math.min(p.maxHealth,p.health+1)
            self.notice="+1 heart. Ready to keep going!"; self.noticeTime=2
            self.audio.play("heal"); self:burst(heart.x+10,heart.y,{.85,.35,.34},8)
        end
    end
    for _,grenade in ipairs(self.level.grenades or {}) do
        if not grenade.taken and self.save.grenades==0 and overlaps(p,grenade) then
            grenade.taken=true; self.save.collected[grenade.id]=true; self.save.grenades=1
            self.notice="Grenade found! Press G or GRENADE to throw. Fuse: 3 seconds."; self.noticeTime=3
            self.audio.play("ammo")
        end
    end
    if self.level.armory and self.save.ammo==0 and overlaps(p,self.level.armory) then
        self.save.ammo=5; self.audio.play("ammo")
    end
    local bossAlive=false
    for _,e in ipairs(self.level.enemies) do
        if e.hp>0 then
            local spec=Enemies.catalog[e.kind]
            if spec and spec.phases then bossAlive=true end
            e.frozen=math.max(0,(e.frozen or 0)-dt)
            if e.frozen==0 then
                if spec then Enemies.update(e,dt,self)
                elseif e.kind=="eagle" then Eagles.update(e,dt,self.time,p)
                else
                    -- A short wind-up makes each of the monkey's three throws readable.
                    if not e.throwWindup then e.x=e.x+e.vx*dt end
                    if e.x<e.min then e.x=e.min; e.vx=math.abs(e.vx)
                    elseif e.x+e.w>e.max then e.x=e.max-e.w; e.vx=-math.abs(e.vx) end
                    e.facing=Actors.facing(e.vx,e.facing)
                    if e.kind=="bird" then e.y=e.homeY+math.sin(self.time*2+e.phase)*24
                    elseif e.kind=="snowball" then e.y=e.homeY-math.abs(math.sin(self.time*4+(e.phase or 0)))*17 end
                    if e.kind=="monkey" then
                        if e.bananasLeft==nil then e.bananasLeft=3; e.throwTimer=1 end
                        if e.throwWindup then
                            e.throwWindup=e.throwWindup-dt
                            if e.throwWindup<=0 then self:throwBanana(e); e.throwWindup=nil end
                        else
                            e.throwTimer=math.max(0,(e.throwTimer or 0)-dt)
                            local distance=p.x+p.w/2-(e.x+e.w/2)
                            if not p.hidden and e.bananasLeft>0 and e.throwTimer==0 and distance*e.facing>35 and
                                math.abs(distance)<330 and math.abs(p.y-e.y)<100 then e.throwWindup=.32 end
                        end
                    end
                end
            end
            if overlaps(p,e) and not Ability.contact(self,e) then
                if p.vy>50 and bottom<=e.y+12 then
                    if spec then self:damageEnemy(e,1) else self:defeat(e) end
                    p.vy=-310; self:burst(e.x,e.y,{.23,.36,.3},8); self.audio.play("hurt")
                else self:hurt(spec and spec.element) end
            end
        end
    end
    for i=#self.shots,1,-1 do
        local s=self.shots[i]
        if s.boomerang and s.life<=s.returnAt+1 then
            local dx=p.x+p.w/2-s.x
            local dy=p.y+p.h/2-s.y
            local distance=math.max(1,math.sqrt(dx*dx+dy*dy))
            s.vx,s.vy=dx/distance*365,dy/distance*365
            if distance<13 then s.life=0 end
        end
        s.x=s.x+s.vx*dt; s.y=s.y+s.vy*dt; s.life=s.life-dt
        for _,e in ipairs(self.level.enemies) do
            if s.life>0 and e.hp>0 and not s.hit[e] and overlaps(s,e) then
                s.hit[e]=true
                if e.kind=="eagle" then
                    -- An eagle always takes two bullet hits, including meteor and frost.
                    if s.frost then e.frozen=3; e.chilled=true end
                    self:damageEnemy(e,1)
                elseif s.frost and not e.icy and not e.chilled then e.frozen=3; e.chilled=true
                else
                    self:damageEnemy(e,s.damage,s.element or s.meteor and "fire" or nil)
                end
                s.remainingHits=s.remainingHits-1
                if s.remainingHits==0 then s.life=0 end
                self:burst(e.x+12,e.y+10,s.frost and {.4,.8,.9} or {.92,.5,.18},8)
                if s.life<=0 then break end
            end
        end
        for _,tile in ipairs(self.level.platforms) do
            if Terrain.supports(tile) and overlaps(s,tile) then s.life=0; break end
        end
        if s.life<=0 then table.remove(self.shots,i) end
    end
    for i=#self.enemyShots,1,-1 do
        local s=self.enemyShots[i]
        s.x=s.x+s.vx*dt; s.y=s.y+s.vy*dt; s.vy=s.vy+(s.gravity or 330)*dt
        s.rotation=s.rotation+dt*9; s.life=s.life-dt
        for _,fire in ipairs(self.shots) do
            if overlaps(s,fire) then s.life=0; self:burst(s.x,s.y,{.93,.72,.2},5); break end
        end
        for _,tile in ipairs(self.level.platforms) do if Terrain.supports(tile) and overlaps(s,tile) then s.life=0; break end end
        if s.life>0 and overlaps(p,s) then
            s.life=0
            if not s.element and p.bananaShield>0 then
                p.bananaShield=p.bananaShield-1; self:burst(p.x,p.y,{.5,.8,.8},8)
                self.notice="Banana blocked! Your umbrella saved the day."; self.noticeTime=2
            else
                local health=p.health
                self:hurt(s.element)
                if s.effect=="slow" and p.health<health then p.slowTime=1.1 end
            end
        end
        if s.life<=0 then table.remove(self.enemyShots,i) end
    end
    for i=#self.explosions,1,-1 do
        local blast=self.explosions[i]; blast.life=blast.life-dt
        if blast.life<=0 then table.remove(self.explosions,i) end
    end
    for i=#self.thrownGrenades,1,-1 do
        local grenade=self.thrownGrenades[i]
        if Grenades.update(grenade,dt,self.level) then
            table.remove(self.thrownGrenades,i); self:explodeGrenade(grenade)
        end
    end
    for i=#self.particles,1,-1 do
        local q=self.particles[i]
        q.life=q.life-dt; q.x=q.x+q.vx*dt; q.y=q.y+q.vy*dt; q.vy=q.vy+380*dt
        if q.life<=0 then table.remove(self.particles,i) end
    end
    local checkpoint=self.level.checkpoint
    if checkpoint and not checkpoint.active and overlaps(p,checkpoint) then
        checkpoint.active=true; self.save.checkpoint=true
        self.notice="Checkpoint! A little closer to home."; self.noticeTime=3
        self.audio.play("ammo")
    end
    self.bossAlive=bossAlive
    if bossAlive and overlaps(p,self.level.goal) then
        self.notice="Defeat the guardian to open the trail."; self.noticeTime=1
    end
    if not self.dead and not bossAlive and overlaps(p,self.level.goal) then
        self.finished=true; self.audio.play("win")
        if not self.custom then
            self.save.best[self.level.index]=math.max(tonumber(self.save.best[self.level.index]) or 0,self.earned)
            self.save.unlocked=math.max(self.save.unlocked,math.min(Levels.count,self.level.index+1))
            self.save.checkpoint=false; self.save.collected={}
            if self.level.index==Levels.count then self.save.completed=true
            else self.save.level=self.level.index+1 end
        end
    end
    if self.save.equipped.companion=="chick" then
        local targetX=p.x+p.w/2-p.facing*38
        local targetY=p.y+9+math.sin(self.time*5)*6
        self.companion.x=self.companion.x+(targetX-self.companion.x)*math.min(1,dt*6)
        self.companion.y=self.companion.y+(targetY-self.companion.y)*math.min(1,dt*6)
    end
    local target=math.max(0,math.min(self.level.width-960,p.x-300))
    self.camera=self.camera+(target-self.camera)*math.min(1,dt*7)
end
return Game
