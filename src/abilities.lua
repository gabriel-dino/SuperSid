local Terrain=require("src.expedition_terrain")
local Ability={items={},catalog={}}
local function technique(id,name,description,cost,cooldown,duration)
    local spec={id=id,name=name,description=description,cost=cost,cooldown=cooldown,duration=duration or 0,
        kind="technique",category="ABILITIES"}
    Ability.items[#Ability.items+1]=spec
    Ability.catalog[id]=spec
end
technique("dash","Dash","Burst forward. Works in midair.",24,3,.18)
technique("walljump","Wall jump","Kick away from solid walls.",26,4,4)
technique("pound","Ground pound","Strike below you. Use in midair.",30,4,1.3)
technique("iceshield","Ice shield","Block one hit. Chill nearby foes.",32,9,6)
technique("fireshield","Fire shield","Ignore fire damage for four seconds.",36,12,4)
technique("superjump","Super jump","Leap high from the ground.",38,6)
technique("invisibility","Invisibility","Enemies lose track of you.",42,12,4)
technique("speedboost","Speed boost","Run faster for four seconds.",42,10,4)
technique("iceblast","Ice blast","Launch a piercing frost shard.",44,5)
technique("fireexplosion","Fire explosion","Blast nearby foes. Fireproof foes resist.",49,8)
technique("boomerang","Boomerang","Throw a returning weapon.",44,5)
technique("triplejump","Triple jump","Gain two air jumps for six seconds.",52,11,6)
technique("wallclimb","Wall climbing","Hold jump against a wall to climb.",48,10,5)
technique("roll","Rolling attack","Roll through foes on the ground.",48,6,.45)
technique("flight","Temporary flight","Hold jump to rise for three seconds.",66,14,3)
technique("freezeall","Freeze enemies","Freeze nearby enemies in place.",54,9)
technique("lightning","Lightning attack","Strike up to three nearby foes.",61,9)
technique("healing","Healing power","Recover one missing heart.",65,15)
technique("giant","Giant Sid","Grow larger and damage foes on contact.",66,13,5)
technique("mini","Mini Sid","Shrink to squeeze under low ceilings.",54,10,5)

function Ability.selected(game)
    return Ability.catalog[game.save.equipped.technique] or (game.level.world and Ability.catalog.dash)
end

local function resize(game,w,h)
    local p=game.player
    local x=math.max(0,math.min(game.level.width-w,p.x+(p.w-w)/2))
    local fit={x=x,y=p.y+p.h-h,w=w,h=h}
    for _,tile in ipairs(game.level.platforms) do
        if Terrain.solid[tile.kind] and game.overlaps(fit,tile) then return false end
    end
    p.x,p.y,p.w,p.h=fit.x,fit.y,fit.w,fit.h
    return true
end

local function projectile(game,id)
    local p=game.player
    local returning=id=="boomerang"
    game.shots[#game.shots+1]={x=p.x+p.w/2+p.facing*15,y=p.y+p.h*.3,w=12,h=10,
        vx=p.facing*(returning and 300 or 425),vy=0,life=returning and 1.65 or 1.2,
        frost=not returning,boomerang=returning,returnAt=returning and .52 or nil,
        damage=1,remainingHits=returning and 5 or 3,hit={}}
end

local function nearby(game,radius,callback)
    local p=game.player
    local x,y=p.x+p.w/2,p.y+p.h/2
    for _,e in ipairs(game.level.enemies) do
        if e.hp>0 and (e.x+e.w/2-x)^2+(e.y+e.h/2-y)^2<=radius^2 then callback(e) end
    end
end

function Ability.use(game)
    local p=game.player
    local spec=Ability.selected(game)
    if not spec or game.dead or game.finished or p.abilityCooldown>0 or p.abilityTime>0 then return false end
    local id=spec.id
    if (id=="superjump" or id=="roll") and not p.onGround then return false end
    if id=="pound" and (p.onGround or p.swimming) then return false end
    if id=="healing" and p.health>=p.maxHealth then return false end
    if id=="giant" and not resize(game,37,62) then return false end
    if id=="mini" then resize(game,15,28) end
    p.ability=id
    p.abilityTime=spec.duration
    p.abilityCooldown=spec.cooldown
    p.abilityFacing=p.facing
    p.abilityHits={}
    if id=="dash" then p.vy=0
    elseif id=="pound" then p.vy=640
    elseif id=="superjump" then
        p.vy=-705; p.onGround=false; p.coyote=0; game.jumpBuffer=0
    elseif id=="iceblast" or id=="boomerang" then projectile(game,id)
    elseif id=="fireexplosion" then
        nearby(game,120,function(e) game:damageEnemy(e,3,"fire") end)
        game.explosions[#game.explosions+1]={x=p.x+p.w/2,y=p.y+p.h/2,radius=120,life=.4,max=.4}
        game.audio.play("explosion")
    elseif id=="freezeall" then
        nearby(game,166,function(e) if not e.icy then e.frozen=e.maxHP and math.min(2,7/e.maxHP) or 3 end end)
    elseif id=="lightning" then
        local count=0
        nearby(game,190,function(e)
            if count<3 then
                count=count+1
                game:damageEnemy(e,2)
                game:burst(e.x+e.w/2,e.y,{1,.86,.54},15)
            end
        end)
    elseif id=="healing" then
        p.health=math.min(p.maxHealth,p.health+1)
        game.audio.play("heal")
    end
    game:burst(p.x+p.w/2,p.y+p.h/2,{.66,.82,.86},10)
    return true
end

function Ability.advance(game,dt)
    local p=game.player
    p.abilityCooldown=math.max(0,p.abilityCooldown-dt)
    p.abilityTime=math.max(0,p.abilityTime-dt)
    if p.abilityTime==0 and p.ability then
        if (p.ability=="mini" or p.ability=="giant") and not resize(game,23,43) then return end
        p.ability=nil
    end
    p.hidden=p.ability=="invisibility"
end

function Ability.landed(game)
    local p=game.player
    if p.ability~="pound" then return end
    nearby(game,85,function(e) game:damageEnemy(e,2) end)
    game:burst(p.x+p.w/2,p.y+p.h,{.78,.65,.49},18)
    p.abilityTime=0
    p.ability=nil
end

function Ability.contact(game,e)
    local p=game.player
    if p.ability=="roll" or p.ability=="giant" or p.ability=="pound" then
        if not p.abilityHits[e] then
            p.abilityHits[e]=true
            game:damageEnemy(e,2)
        end
        return true
    end
end

return Ability
