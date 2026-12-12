local Ability=require("src.abilities")
local Custom=require("src.custom_levels")
local Editor=require("src.editor")
local Enemies=require("src.expedition_enemies")
local Game=require("src.game")
local Levels=require("src.levels")
local Save=require("src.save")
local Shop=require("src.shop")
local Terrain=require("src.expedition_terrain")
local silent={play=function() end}

local function gameAt(index)
    local save=Save.defaults()
    local game=Game.new(save,silent)
    game:start(index)
    return game,save
end

-- Drive normal inputs from spawn to the finish, including live enemies and boss gates.
local function traverse(game,save,fps)
    local p=game.player
    for frame=1,60*fps do
        local tile=p.platform
        if tile and tile.x+tile.w<game.level.width and tile.x+tile.w-(p.x+p.w)<12 then game:jump() end
        if p.swimming and frame%math.floor(fps*.4)==0 then game:jump() end
        local enemy,boss
        for _,e in ipairs(game.level.enemies) do
            local spec=Enemies.catalog[e.kind]
            if e.hp>0 then
                if spec.phases then boss=e end
                if (not spec.flying or e.y+e.h>p.y+14) and math.abs(e.y+e.h/2-p.y-p.h/2)<82 and
                    e.x>p.x-20 and (not enemy or e.x<enemy.x) then enemy=e end
            end
        end
        local dx=enemy and enemy.x-p.x or math.huge
        local shoot=dx>0 and dx<305 and enemy.y+enemy.h>=p.y+14 and enemy.y<p.y+24
        if p.onGround and dx>27 and dx<92 and (not shoot or save.ammo==0) then game:jump() end
        local right,left=true,false
        local armory=game.level.armory
        if boss and p.x>armory.x and boss.x-p.x<390 then
            local distance=boss.x-p.x
            shoot=distance>0 and boss.y+boss.h>=p.y+14 and boss.y<p.y+24
            right=distance>260 and p.facing==1
            left=distance<155 and p.x>armory.x+18
            if shoot and p.facing<0 and not left then right=true end
            if save.ammo==0 then right=false; left=p.x>armory.x+4 end
            if save.grenades>0 and distance>110 and distance<215 then game:throwGrenade() end
            for _,shot in ipairs(game.enemyShots) do
                if p.onGround and shot.vx<0 and shot.x>p.x+15 and shot.x<p.x+67 and
                    shot.y>p.y and shot.y<p.y+p.h then game:jump() end
            end
            if boss.windup and boss.pattern=="pillar" and math.abs(boss.targetX-p.x-p.w/2)<36 then
                right=true; left=false
            end
        end
        game:update(1/fps,{right=right,left=left,shoot=shoot,glide=true})
        if game.finished or game.dead then return end
    end
end

return function(test)
test("all 50 expanded trails can be cleared with enemies and no purchases at 30, 60 and 144 FPS",function()
    for _,fps in ipairs({30,60,144}) do
        local game,save=gameAt(26)
        for index=26,75 do
            -- Every trail is also selectable with a fresh inventory and baseline health.
            game,save=gameAt(index)
            traverse(game,save,fps)
            assert(game.finished,("level %d at %d FPS stopped at x=%.1f, %d hearts"):format(index,fps,game.player.x,game.player.health))
            assert(save.unlocked==math.min(75,index+1) and not save.checkpoint)
            assert(save.completed==(index==75))
        end
    end
end)

test("five expanded worlds use all 30 new enemies, ten guardians and nine terrain types",function()
    local enemyKinds,bossKinds,terrainKinds,names={},{},{},{}
    for index=1,Levels.count do
        local level=Levels.create(index)
        assert(not names[level.name]); names[level.name]=true
        if index>25 then
            local world=Levels.worlds[math.floor((index-26)/10)+1]
            assert(level.biome==world.biome and level.world==world.name)
            for _,tile in ipairs(level.platforms) do
                assert(tile.x>=0 and tile.x+tile.w<=level.width and tile.y>=0 and tile.y+tile.h<=540)
                terrainKinds[tile.kind]=true
            end
            for _,enemy in ipairs(level.enemies) do
                local spec=Enemies.catalog[enemy.kind]
                assert(enemy.hp==spec.hp and enemy.x>=enemy.min and enemy.x+enemy.w<=enemy.max)
                if spec.phases then
                    assert(index%5==0 and not bossKinds[spec.id] and spec.phases==(index==75 and 3 or 2))
                    bossKinds[spec.id]=true
                else enemyKinds[spec.id]=true end
            end
        end
    end
    assert(Levels.count==75 and #Enemies.order==40)
    for _,spec in ipairs(Enemies.order) do assert(enemyKinds[spec.id] or bossKinds[spec.id],spec.id) end
    for _,kind in ipairs(Terrain.order) do assert(terrainKinds[kind],kind) end
end)

test("expedition checkpoints restore after loading and normal enemy rewards cannot repeat on retry",function()
    local game,save=gameAt(26)
    local checkpoint=game.level.checkpoint
    game.player.x,game.player.y=checkpoint.x,checkpoint.y
    game:update(1/60,{})
    assert(save.checkpoint)
    local enemy=game.level.enemies[1]
    game:defeat(enemy)
    local coins=save.coins
    assert(coins>0 and enemy.defeatTime)
    assert(Save.write(save))
    save=Save.load()
    game=Game.new(save,silent)
    game:start(26)
    assert(game.player.x==checkpoint.x and game.level.checkpoint.active)
    game:defeat(game.level.enemies[1])
    assert(save.coins==coins)
    game:start(27)
    assert(not save.checkpoint and not next(save.collected))
end)

test("Ancient Frost gates the finish, presents three phases and awards its coins once across saves",function()
    local game,save=gameAt(75)
    local e=game.level.enemies[#game.level.enemies]
    game.player.x,game.player.y=game.level.goal.x,game.level.goal.y
    game:update(1/60,{})
    assert(not game.finished and game.bossAlive)
    for phase=2,3 do
        game:damageEnemy(e,99)
        assert(e.hp>0 and e.phase==phase)
        local guarded=e.hp
        game:damageEnemy(e,99)
        assert(e.hp==guarded)
        for _=1,45 do game:update(1/60,{}) end
    end
    game:damageEnemy(e,99)
    game:update(1/60,{})
    assert(game.finished and save.completed and save.bosses.ancientfrost and e.hp==0)
    local coins=save.coins
    assert(Save.write(save))
    save=Save.load()
    assert(save.completed and save.bosses.ancientfrost)
    game=Game.new(save,silent)
    game:start(75)
    game:defeat(game.level.enemies[#game.level.enemies])
    assert(save.coins==coins)
end)

test("moving platforms carry Sid, crumbling terrain reforms, and water changes movement",function()
    local game=gameAt(27)
    local tile
    for _,p in ipairs(game.level.features) do if p.kind=="moving" then tile=p; break end end
    assert(tile)
    local p=game.player
    p.x,p.y=tile.x+15,tile.y-p.h
    game:update(1/60,{})
    assert(p.platform==tile)
    local relative=p.x-tile.x
    for _=1,20 do game:update(1/60,{}) end
    assert(p.platform==tile and math.abs(p.x-tile.x-relative)<.001)
    game:start(66)
    for _,t in ipairs(game.level.features) do if t.kind=="crumble" then tile=t; break end end
    p=game.player
    p.x,p.y=tile.x+3,tile.y-p.h
    for _=1,38 do game:update(1/60,{}) end
    assert(tile.gone and p.platform~=tile)
    -- Return to safe ground and give the platform its regeneration time.
    p.x,p.y,p.vy=game.level.spawn.x,game.level.spawn.y,0
    for _=1,165 do game:update(1/60,{}) end
    assert(not tile.gone and not tile.breakAt)
    game:start(47)
    for _,t in ipairs(game.level.features) do if t.kind=="water" and t.w==160 then tile=t; break end end
    p=game.player
    p.x,p.y=tile.x+103,tile.y+29
    game:jump(); game:update(1/60,{glide=true,right=true})
    assert(p.swimming and p.vy<0 and p.vx==140)
end)

test("all 20 techniques activate, use their effect and keep a cooldown",function()
    for _,spec in ipairs(Ability.items) do
        local game,save=gameAt(1)
        save.equipped.technique=spec.id
        local p=game.player
        p.onGround=true
        p.health=2
        if spec.id=="pound" then p.onGround=false; p.y=p.y-40 end
        assert(game:useAbility(),spec.id)
        assert(p.abilityCooldown>0 and not game:useAbility(),spec.id)
        if spec.duration>0 then assert(p.abilityTime==spec.duration) end
        if spec.id=="dash" then game:update(1/60,{}); assert(p.vx>400)
        elseif spec.id=="superjump" then assert(p.vy==-705 and not p.onGround)
        elseif spec.id=="pound" then assert(p.vy>600)
        elseif spec.id=="roll" then game:update(1/60,{}); assert(p.vx>300)
        elseif spec.id=="flight" then game:update(1/60,{glide=true}); assert(p.vy<0)
        elseif spec.id=="speedboost" then game:update(1/60,{right=true}); assert(p.vx>240)
        elseif spec.id=="invisibility" then game:update(1/60,{}); assert(p.hidden)
        elseif spec.id=="healing" then assert(p.health==3)
        elseif spec.id=="giant" then assert(p.h==62)
        elseif spec.id=="mini" then assert(p.h==28)
        elseif spec.id=="iceshield" then game:hurt("stone"); assert(p.health==2 and not p.ability)
        elseif spec.id=="fireshield" then game:hurt("fire"); assert(p.health==2)
        elseif spec.id=="boomerang" then assert(game.shots[1].boomerang)
        elseif spec.id=="iceblast" then assert(game.shots[1].frost and game.shots[1].remainingHits==3)
        elseif spec.id=="fireexplosion" then assert(#game.explosions==1) end
    end
    assert(#Ability.items==20)
end)

test("all 50 new shop items stay owned and equipped technique survives save/load",function()
    local save=Save.defaults()
    save.coins=12000
    for i=37,#Shop.items do
        local item=Shop.items[i]
        assert(Shop.buy(save,item) and save.owned[item.id])
    end
    assert(Save.write(save))
    local loaded=Save.load()
    assert(loaded.equipped.technique=="mini" and loaded.coins==save.coins)
    for i=37,86 do assert(loaded.owned[Shop.items[i].id]) end
end)

test("editor places new terrain and all actors in a version 4 level that loads and plays",function()
    local editor=Editor.new()
    local level=editor.level
    level.sky="587298"
    level.biome="ocean"
    for i,kind in ipairs(Terrain.order) do
        editor:selectTool(kind)
        editor:begin(i*96,240); editor:move(i*96+24,264); editor:finish()
    end
    for i,spec in ipairs(Enemies.order) do
        editor:selectTool(spec.id)
        local x=1080+(i-1)*24
        assert(editor:place(spec.id,x,spec.flying and 192 or 432),spec.id)
    end
    editor:selectTool("checkpoint")
    assert(editor:place("checkpoint",940,432))
    local data=assert(Custom.encode(level))
    assert(data:match("^SUPER_SID_LEVEL\t4"))
    local imported=assert(Custom.decode(data))
    assert(imported.sky==level.sky and #imported.enemies==40 and #imported.platforms==10)
    local filename=assert(Custom.store(imported))
    local saved=assert(Custom.load(filename))
    local game,save=gameAt(4)
    assert(game:startCustom(saved))
    for _=1,60 do game:update(1/60,{right=true}) end
    assert(not game.dead and game.custom and #game.level.features==8 and save.level==4)
end)
end
