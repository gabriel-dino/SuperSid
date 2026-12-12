local Enemies=require("src.expedition_enemies")
local Terrain=require("src.expedition_terrain")
local Expedition={}
Expedition.worlds={
    {name="Prehistoric Jungle",biome="jungle",enemies={"babydino","poisonfrog","squirrel","mosquito","giantbeetle","walkingcactus"},
        bosses={"canopyqueen","sporeking"},levels={"Under giant leaves","Fernfall","Spore bridges","The hanging garden","The queen's canopy",
        "Rain on the ruins","Hollow mushrooms","A tangle of vines","The green cascade","Court of the Spore King"}},
    {name="Dinosaur Valley",biome="dinosaur",enemies={"pterodactyl","sabertooth","armadillo","stonedino","cavemonster","giantbat"},
        bosses={"thunderhorn","fossilking"},levels={"Valley of footprints","Amber ravine","Wing shadows","Ruins of the herd","Thunderhorn's pass",
        "The basalt arch","Echoes under stone","The lava grotto","Steps of the ancients","Fossil throne"}},
    {name="Frozen Ocean",biome="ocean",enemies={"crab","giantpenguin","prehistoricfish","jellyfish","icespider","frozenmonkey"},
        bosses={"tidewarden","icebergqueen"},levels={"Drift ice harbor","Below the floes","Sealight cavern","The broken shelf","Tide Warden's den",
        "Tunnels of blue","Adrift at dusk","The singing narrows","A sea of glass","Palace of the Iceberg Queen"}},
    {name="Volcano Mountain",biome="volcano",enemies={"lavamonster","firegolem","lavadragon","walkingcactus","stonedino","crystalmonster"},
        bosses={"cinderheart","calderakeeper"},levels={"Foot of the caldera","Cinder crossing","Boiling terraces","Road of embers","Cinderheart",
        "Sulfur steps","Blackglass tunnel","The red river","On the rim","The Caldera Keeper"}},
    {name="Final Ice Age",biome="iceage",enemies={"mammoth","snowsnake","skeleton","snowwolf","icegolem","icedragon","burstsnowball","shadowsloth"},
        bosses={"glaciergiant","ancientfrost"},levels={"The windward trail","Mammoth country","Cracks in the glacier","Snow without footsteps","The Glacier Giant",
        "Silent caverns","The last whiteout","Steps beneath the ice","Shadows at dawn","Ancient Frost"}}
}

-- Each route has its own sequence of landmarks. Heights and spacing stay inside Sid's base jump.
local routes={"rmbw","wmrrm","brmbw","mwwrbm","rmwbr","bmmwrr","rrwbm","wbrmbw","mrbwrm","brmwwrb"}

function Expedition.create(index,difficulty)
    local n=index-26
    local worldIndex=math.floor(n/10)+1
    local leg=n%10+1
    local world=Expedition.worlds[worldIndex]
    local level={index=index,name=world.levels[leg],biome=world.biome,world=world.name,
        height=540,platforms={},coins={},ammo={},hearts={},grenades={},enemies={},decorations={},difficulty=difficulty}
    local function tile(kind,x,y,w,h)
        local entry={kind=kind,x=x,y=y,w=w,h=h}
        level.platforms[#level.platforms+1]=entry
        return entry
    end
    local function pickup(key,x,y,w,h)
        local items=level[key]
        items[#items+1]={x=x,y=y,w=w,h=h,id=key..(#items+1)}
    end
    local function enemy(id,x,y,lo,hi)
        local e=Enemies.new(id,x,y,lo,hi,#level.enemies+1)
        level.enemies[#level.enemies+1]=e
        return e
    end
    local function ground(x,y,w)
        return tile((worldIndex==3 or worldIndex==5) and "ice" or "ground",x,y,w,540-y)
    end
    local x=0
    local y=426
    ground(x,y,380)
    level.spawn={x=48,y=y-43}
    x=380
    local route=routes[leg]
    for i=1,#route do
        local landmark=route:sub(i,i)
        local gap=landmark=="w" and 92 or landmark=="m" and 84 or 66
        if worldIndex==3 and landmark=="w" then
            gap=160
            tile("water",x,425,gap,115)
            tile("ledge",x+5,509,gap-10,15)
            tile("float",x+54,427,52,12)
            if (i+leg)%2==0 then
                tile("ice",x+12,449,36,13)
                pickup("coins",x+20,481,12,16)
                pickup("coins",x+45,481,12,16)
            end
            enemy("prehistoricfish",x+60,472,x+8,x+gap-8)
        elseif worldIndex==3 then
            tile("water",x,452,gap,88)
            tile("float",x+13,427,gap-26,12)
        elseif worldIndex==4 or worldIndex==2 and landmark=="w" then
            tile("lava",x,454,gap,86)
            if worldIndex==4 then tile("burning",x+12,422,gap-24,12) end
        elseif worldIndex==5 then
            tile("crumble",x+12,423,gap-24,13)
        elseif worldIndex==1 and landmark=="m" then
            tile("moving",x+8,401,68,13)
        elseif worldIndex==1 then
            tile("vines",x+14,446,gap-28,94)
        end
        x=x+gap
        y=426-((i+leg)%3)*12
        if worldIndex==3 then y=426 end
        local w=310+((leg*23+i*47)%110)
        ground(x,y,w)
        local upper=tile(worldIndex==4 and "burning" or worldIndex==5 and "crumble" or "ledge",
            x+90,y-(landmark=="r" and 90 or 68),114,15)
        if landmark=="m" or landmark=="b" then tile("ledge",x+167,upper.y-72,96,12) end
        for offset=37,w-35,46 do pickup("coins",x+offset,y-31,12,16) end
        for offset=15,100,36 do pickup("coins",upper.x+offset,upper.y-29,12,16) end
        pickup("ammo",x+34,y-23,18,22)
        pickup("hearts",x+w-54,y-19,20,18)
        local id=world.enemies[(leg+i*2-2)%#world.enemies+1]
        local spec=Enemies.catalog[id]
        local enemyY=spec.gait=="swim" and upper.y-20 or spec.flying and y-109 or y-spec.h
        if spec.gait~="swim" then enemy(id,x+w-130,enemyY,x+130,x+w-24) end
        if worldIndex==2 and landmark=="r" then tile("rocks",x+80,111,70,y-111) end
        local decor=worldIndex==1 and {"giantshroom","waterfall","fern"} or worldIndex==2 and {"ruin","ruin","fern"} or
            worldIndex==3 and {"iceberg","crystal","iceflower"} or worldIndex==4 and {"basalt","ruin","basalt"} or
            {"iceberg","crystal","basalt"}
        level.decorations[#level.decorations+1]={kind=decor[(leg+i-2)%#decor+1],x=x+16,y=y-1}
        if i==math.ceil(#route/2) then level.checkpoint={x=x+21,y=y-60,w=18,h=60} end
        x=x+w
    end
    local boss=leg%5==0 and world.bosses[leg==5 and 1 or 2]
    ground(x,y,boss and 760 or 250)
    if boss then
        local spec=Enemies.catalog[boss]
        level.checkpoint={x=x+45,y=y-60,w=18,h=60}
        level.armory={x=x+110,y=y-31,w=27,h=31}
        pickup("hearts",x+154,y-22,20,18)
        pickup("grenades",x+195,y-20,14,18)
        pickup("hearts",x+675,y-22,20,18)
        tile("ledge",x+220,y-86,102,13)
        tile("ledge",x+530,y-86,94,13)
        enemy(boss,x+465,y-spec.h,x+240,x+638)
    end
    level.width=x+(boss and 760 or 250)
    level.goal={x=level.width-76,y=y-92,w=42,h=92}
    Terrain.attach(level)
    return level
end

return Expedition
