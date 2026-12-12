local Terrain={}
Terrain.order={"ice","moving","float","crumble","burning","water","lava","vines","rocks"}
Terrain.names={ice="Ice",moving="Moving platform",float="Floating ice",crumble="Crumbling ice",
    burning="Burning ledge",water="Water",lava="Lava",vines="Vines",rocks="Rockfall"}
Terrain.biomes={"jungle","dinosaur","ocean","volcano","iceage"}
Terrain.passable={water=true,lava=true,vines=true,rocks=true}
Terrain.solid={ground=true,ice=true}
Terrain.oneWay={ledge=true,moving=true,float=true,crumble=true,burning=true}

function Terrain.supports(tile)
    return not Terrain.passable[tile.kind] and not tile.gone
end

function Terrain.update(game,dt,overlaps)
    local p=game.player
    local submerged=false
    for _,tile in ipairs(game.level.features or {}) do
        if tile.kind=="moving" or tile.kind=="float" then
            tile.baseX=tile.baseX or tile.x
            tile.baseY=tile.baseY or tile.y
            local x=tile.baseX
            local y=tile.baseY
            if tile.kind=="moving" then
                local amplitude=math.min(56,tile.baseX,game.level.width-tile.baseX-tile.w)
                x=x+math.sin(game.time*1.25)*amplitude
            else
                y=y+math.sin(game.time*2)*math.min(9,tile.baseY,540-tile.baseY-tile.h)
            end
            if p.platform==tile then p.x=p.x+x-tile.x; p.y=p.y+y-tile.y end
            tile.x,tile.y=x,y
        elseif tile.kind=="crumble" then
            if tile.gone then
                if game.time>=tile.restoreAt and not overlaps(p,tile) then tile.gone=false; tile.breakAt=nil end
            elseif p.platform==tile or tile.breakAt then
                tile.breakAt=tile.breakAt or game.time+.58
                if game.time>=tile.breakAt then tile.gone=true; tile.restoreAt=game.time+2.6 end
            end
        elseif tile.kind=="burning" then
            local cycle=(game.time+tile.x*.01)%3.6
            tile.warning=cycle>=1.8 and cycle<2.55
            tile.hot=cycle>=2.55
            if tile.hot and p.platform==tile then game:hurt("fire") end
        elseif tile.kind=="rocks" then
            local cycle=(game.time+tile.x*.012)%3.8
            tile.warning=cycle>=1.85 and cycle<2.65
            tile.rockY=cycle>=2.65 and tile.y+(cycle-2.65)*570 or nil
            if tile.rockY and tile.rockY<tile.y+tile.h and
                overlaps(p,{x=tile.x+tile.w/2-12,y=tile.rockY,w=24,h=26}) then game:hurt("stone") end
        elseif overlaps(p,tile) then
            if tile.kind=="water" then submerged=true
            elseif tile.kind=="lava" then game:hurt("fire")
            elseif tile.kind=="vines" then game:hurt("venom") end
        end
    end
    for i=#game.expThreats,1,-1 do
        local threat=game.expThreats[i]
        threat.life=threat.life-dt
        if threat.life<=0 then table.remove(game.expThreats,i)
        elseif overlaps(p,threat) then game:hurt(threat.element) end
    end
    p.swimming=submerged
end

function Terrain.attach(level)
    level.features={}
    for _,tile in ipairs(level.platforms) do
        if Terrain.names[tile.kind] and tile.kind~="ice" then
            level.features[#level.features+1]=tile
        end
    end
end

return Terrain
