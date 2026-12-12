local Enemies=require("src.expedition_enemies")
local Terrain=require("src.expedition_terrain")
local View={}
local elements={ice="91CEDF",fire="EB8D4F",stone="BC9276",venom="9DAB61"}
View.elements=elements

function View.weather(R,biome,camera,time,p)
    local lg=love.graphics
    if biome=="jungle" then
        for i=-1,6 do
            local x=i*185-(camera*.43)%185
            local y=176+(i%3)*26
            R.rect(x+60,y,13,390-y,p.far)
            R.color(p.far)
            lg.ellipse("fill",x+62,y,80,32)
            R.rect(x-12,y+4,142,12,p.far,4)
        end
        R.color("E2F0D8",.45)
        for i=1,38 do
            local x=(i*161-time*96)%960
            local y=(i*71+time*263)%540
            lg.line(x,y,x-5,y+13)
        end
    elseif biome=="dinosaur" or biome=="volcano" then
        local x=650-(camera*.16)%480
        local top=biome=="volcano" and 168 or 226
        R.color(p.far)
        lg.polygon("fill",x-216,435,x-45,top,x+47,top,x+219,435)
        R.color(p.ground,.44)
        lg.polygon("fill",x-45,top,x+47,top,x+102,336,x+36,296,x+8,328)
        if biome=="volcano" then
            local flare=(1+math.sin(time*1.6))*.5
            R.rect(x-42,top-4,83,9,"CC7153",2)
            for i=1,35 do
                local t=(time*(.8+i%4*.17)+i*.063)%1
                local offset=(i%2==0 and 1 or -1)*(i%8)*t*(11+flare*10)
                R.color(i%3==0 and "FFE0A0" or "ED9762",1-t)
                lg.circle("fill",x+offset,top-230*t*(1-t)*2,2+i%3)
            end
        end
    elseif biome=="ocean" or biome=="iceage" then
        for i=-1,6 do
            local x=i*198-(camera*.33)%198
            local y=270+i%3*29+math.sin(time+i)*3
            R.color(p.far)
            lg.polygon("fill",x,y+141,x+52,y,x+94,y+38,x+158,y+20,x+192,y+141)
            R.color(p.edge,.64)
            lg.polygon("fill",x+52,y,x+94,y+38,x+158,y+20,x+117,y+65,x+50,y+78)
        end
        local blizzard=biome=="iceage"
        for i=1,blizzard and 66 or 26 do
            local x=(i*181+time*(blizzard and 137 or 20))%960
            local y=(i*77+time*(blizzard and 35 or 17))%540
            R.rect(x,y,blizzard and 7 or 3,2,p.edge,1)
        end
    end
end

function View.tile(R,tile,time)
    local kind=tile.kind
    if not Terrain.names[kind] then return false end
    if tile.gone then return true end
    local x,y,w,h=tile.x,tile.y,tile.w,tile.h
    local lg=love.graphics
    if kind=="water" or kind=="lava" then
        local water=kind=="water"
        R.color(water and "5CA7BB" or "BB543B",water and .7 or .94)
        lg.rectangle("fill",x,y,w,h)
        for j=0,math.ceil(w/8)-1 do
            local dy=math.sin(time*(water and 4 or 6)+j*.55)*3
            R.rect(x+j*8,y+3+dy,math.min(8,w-j*8),4,water and "B4DFE4" or "FFB16A")
        end
        for j=1,math.max(1,math.floor(w/25)) do
            local phase=(time*.6+j*.27)%1
            R.color(water and "D9F1F1" or "F8B674",1-phase)
            lg.circle(water and "line" or "fill",x+(j*.43%1)*w,y+math.max(3,9+(1-phase)*(h-16)),2+j%3)
        end
    elseif kind=="vines" then
        for i=0,math.floor((w-1)/12) do
            local offset=i*12
            local sway=math.sin(time*2+i)*3
            R.color("516E4D")
            lg.line(x+offset,y+h,x+offset+sway,y+h*.45,x+offset,y+5)
            R.color("8DA460")
            lg.polygon("fill",x+offset-4,y+12,x+offset,y,x+offset+4,y+12)
        end
    elseif kind=="rocks" then
        if tile.warning then
            R.color("E8AA62",.44)
            lg.rectangle("fill",x+w/2-13,y,26,h)
            R.text("!",x+w/2-3,y+10,18,"B95A3D")
        end
        if tile.rockY and tile.rockY<y+h then
            R.color("776453")
            lg.polygon("fill",x+w/2-12,tile.rockY+11,x+w/2-5,tile.rockY,x+w/2+8,tile.rockY+2,
                x+w/2+12,tile.rockY+15,x+w/2+4,tile.rockY+25,x+w/2-9,tile.rockY+20)
        end
        if not tile.warning and not tile.rockY then R.rect(x+w/2-9,y,18,8,"776453",2) end
    else
        local isIce=kind=="ice" or kind=="float" or kind=="crumble"
        local edge=isIce and "DFEEF3" or kind=="burning" and (tile.hot and "FF9A5E" or tile.warning and "E8B064" or "B48260") or "C5D29E"
        R.rect(x,y,w,h,isIce and "779DB1" or kind=="burning" and "774F4B" or "567B64",3)
        R.rect(x,y,w,math.min(6,h),edge,2)
        for i=13,w-9,24 do
            R.color(edge,.58)
            lg.line(x+i,y+8,x+i+4,y+11,x+i-2,y+math.min(h-1,18))
        end
        if tile.breakAt then
            R.color("354D62")
            lg.line(x+w*.53,y+1,x+w*.44,y+6,x+w*.58,y+10,x+w*.49,y+h)
        end
        if kind=="moving" then R.text("<  >",x,y+1,10,"3E5F50",w,"center") end
        if tile.hot then
            for i=8,w-5,13 do
                local lift=8+math.sin(time*13+i)*4
                R.color("FFAA60")
                lg.polygon("fill",x+i-4,y,x+i+1,y-lift,x+i+4,y)
            end
        end
    end
    return true
end

function View.scenery(R,object,time)
    local lg=love.graphics
    local x,y,kind=object.x,object.y,object.kind
    if kind=="giantshroom" then
        R.rect(x+23,y-89,15,88,"B6A385",4)
        R.color("AB6667")
        lg.arc("fill","closed",x+30,y-81,47,math.pi,math.pi*2)
        for i=1,4 do R.rect(x+i*15-8,y-104-i%2*13,8,7,"E3BA9E",3) end
    elseif kind=="waterfall" then
        R.color("91CDCC",.75)
        lg.rectangle("fill",x,y-270,42,270)
        for i=1,11 do
            local phase=(i*.081+time*.6)%1
            R.rect(x+(i*19)%39,y-265+phase*260,2,7+i%4*3,"C9E9DF",1)
        end
        for i=1,5 do R.rect(x-15+i*11,y-3+math.sin(time*5+i)*4,17,5,"D7EFE5",2) end
    elseif kind=="ruin" then
        for i=1,4 do
            R.rect(x,y-i*22,23,20,"968970",2)
            R.rect(x+62,y-i*22,23,20,"968970",2)
        end
        R.rect(x-6,y-100,97,15,"B3A58A",2)
        R.rect(x+37,y-96,14,7,"796D5C",2)
    elseif kind=="basalt" or kind=="iceberg" then
        local ice=kind=="iceberg"
        R.color(ice and "90B8CF" or "777484")
        lg.polygon("fill",x-8,y,x+18,y-72,x+38,y-53,x+53,y-85,x+75,y)
        R.color(ice and "D1E6EF" or "938794")
        lg.polygon("fill",x+18,y-72,x+38,y-53,x+30,y-20,x+4,y-15)
    else return false end
    return true
end

function View.enemy(R,e,time)
    local spec=Enemies.catalog[e.kind]
    if not spec then return false end
    local age=e.defeatTime and time-e.defeatTime
    if e.hp<=0 and (not age or age>.56) then return true end
    local lg=love.graphics
    local phase=e.frozen and e.frozen>0 and 0 or time*(e.lunge and 18 or 8)+e.x*.05
    local step=math.sin(phase)
    local paint=e.windup and math.floor(time*15)%2==0 and "F0BA69" or e.frozen and e.frozen>0 and "B8E6EC" or spec.color
    local dark="41424A"
    local bright=spec.element and elements[spec.element] or "F0DBAD"
    if e.windup then
        R.text("!",e.x,e.y-27,19,"D2754A",e.w,"center")
        if e.pattern=="pillar" then
            R.color("E78464",.48)
            lg.rectangle("fill",e.targetX-16,e.targetY-66,32,84,5,5)
        end
    end
    lg.push()
    lg.translate(e.x+e.w/2,e.y+e.h)
    local scale=age and math.max(.03,1-age/.56) or 1
    if age then lg.rotate(age*(spec.phases and 2.5 or 5)*(e.facing or 1)) end
    if e.lunge and (spec.shape=="shell" or spec.shape=="orb") then lg.rotate(step*.8) end
    lg.scale((e.facing or 1)*e.w/40*scale,e.h/40*scale)
    local function oval(x,y,rx,ry,c) R.color(c); lg.ellipse("fill",x,y,rx,ry) end
    local function polygon(c,...) R.color(c); lg.polygon("fill",...) end
    local function box(x,y,w,h,c,r) R.rect(x,y,w,h,c,r or 0) end
    local function leg(x,offset)
        box(x+offset,-9,6,9,dark,2)
    end
    local shape=spec.shape
    if shape=="spider" or shape=="crab" or shape=="beetle" then
        for i=0,3 do
            local x=-17+i*8
            polygon(dark,x,-20,x-8+step*4,-9,x-10+step*5,-1,x-3,-8,x+4,-17)
        end
        oval(-4,-17,18,14,paint)
        oval(12,-15,9,10,paint)
        if shape=="crab" then
            polygon(paint,9,-14,18,-8,26,-18,22,-24,18,-19,16,-24,13,-21)
            box(-7,-30,4,10,dark); box(9,-31,4,11,dark)
            oval(-5,-30,3,4,bright); oval(11,-31,3,4,bright)
        elseif shape=="beetle" then
            polygon(dark,12,-23,27,-26,21,-17,13,-17)
            box(-11,-28,3,24,dark,1); box(-20,-19,18,2,bright)
        else
            for i=0,2 do oval(13+i*3,-18+i*2,2,2,bright) end
        end
    elseif shape=="wings" or shape=="bat" or shape=="dragon" or shape=="insect" then
        local wing=-15+step*14
        polygon(paint,2,-13,-10,wing-15,-22,wing-9,-14,-8,2,-6)
        polygon(dark,-3,-12,-12,wing-9,-19,wing-7,-11,-10)
        oval(1,-13,15,7,paint)
        oval(12,-18,8,7,paint)
        if shape=="wings" then
            polygon(bright,13,-19,26,-16,16,-12)
            polygon(paint,7,-24,3,-34,17,-24)
        elseif shape=="bat" then
            polygon(paint,6,-21,6,-32,12,-22,15,-32,17,-21)
            box(13,-14,2,4,bright)
        elseif shape=="dragon" then
            polygon(paint,-10,-15,-24,-23,-21,-13,-9,-8)
            polygon(bright,5,-21,1,-32,12,-24,14,-33,17,-24)
            box(12,-17,11,6,paint,2)
        else
            polygon(bright,16,-17,28,-15,16,-13)
            for i=1,3 do box(-13+i*4,-17,2,8,dark) end
        end
    elseif shape=="fish" or shape=="snake" or shape=="jelly" then
        if shape=="fish" then
            polygon(paint,-9,-16,-23,-27+step*3,-21,-10,-25,-4,-9,-10)
            oval(2,-16,17,12,paint)
            polygon(bright,-2,-24,-8,-37,10,-24); box(9,-12,10,2,bright)
        elseif shape=="snake" then
            for i=0,4 do oval(-16+i*7,-7+step*math.sin(i)*5,8,6,paint) end
            oval(13,-16,8,8,paint)
            box(18,-12,6,1,"D18583")
        else
            for i=0,4 do
                polygon(paint,-15+7*i,-18,-11+7*i,-17,-13+7*i+step*4,-1,-17+7*i+step*4,-9)
            end
            oval(0,-24,19,14,paint)
            oval(4,-27,10,5,bright)
        end
    elseif shape=="cat" or shape=="wolf" or shape=="mammoth" or shape=="horn" or shape=="raptor" then
        leg(-13,step*4); leg(9,-step*4)
        oval(-4,-17,16,11,paint)
        oval(12,-23,9,10,paint)
        if shape=="mammoth" then
            box(15,-24,7,25,paint,3); oval(9,-23,8,11,dark)
            polygon(bright,13,-18,24,-14,29,-20,26,-11,15,-11)
        elseif shape=="horn" then
            polygon(bright,12,-25,27,-32,20,-21,27,-20,16,-16)
            oval(4,-25,6,13,paint)
        elseif shape=="raptor" then
            polygon(paint,-8,-24,-27,-34,-22,-23,-9,-12)
            box(11,-23,12,9,paint,2); box(2,-14,9,4,bright,1)
        else
            polygon(paint,6,-27,7,-39,13,-30,17,-38,18,-27)
            polygon(paint,-12,-18,-25,-22+step*5,-26,-16+step*5,-11,-13)
            box(11,-24,12,8,paint,2)
            if shape=="cat" then polygon(bright,15,-18,19,-18,17,-8) end
            if shape=="wolf" then box(19,-23,5,4,dark,1) end
        end
    elseif shape=="shell" or shape=="orb" or shape=="frog" or shape=="squirrel" or shape=="penguin" then
        leg(-12,step*3); leg(8,-step*3)
        if shape=="shell" or shape=="orb" then
            oval(-2,-18,16,16,paint)
            oval(10,-14,9,8,paint)
            if shape=="shell" then
                for i=0,3 do box(-12+i*6,-30+i%2*5,2,17,dark,1) end
            else
                oval(-7,-25,6,5,bright)
                polygon(dark,-15,-11,-7,-15,-10,-10,-4,-6)
            end
        elseif shape=="frog" then
            oval(-3,-13,17,10,paint); oval(10,-21,10,10,paint)
            oval(13,-28,5,5,bright); oval(-4,-13,8,5,bright)
        elseif shape=="squirrel" then
            oval(-13,-25+step*3,9,15,paint); oval(2,-13,10,12,paint)
            oval(10,-24,8,9,paint); polygon(paint,5,-28,8,-39,11,-30)
            oval(13,-10,4,6,bright)
        else
            oval(0,-17,14,22,paint); oval(4,-14,9,13,bright)
            polygon("D5A361",12,-27,23,-23,13,-19)
            polygon(paint,-6,-26,-18,-15+step*4,-16,-7+step*4,-5,-16)
        end
    else
        leg(-11,step*3); leg(7,-step*3)
        if shape=="bones" then
            box(-7,-28,13,20,paint,2)
            for i=1,3 do box(-12,-27+i*5,21,3,bright) end
            box(0,-40,17,15,paint,4); box(7,-30,12,3,dark)
        elseif shape=="golem" or shape=="flame" or shape=="crystal" then
            polygon(paint,-17,-8,-18,-25,-8,-34,12,-32,20,-20,16,-5,1,-2)
            polygon(bright,-10,-25,-12,-39,-3,-34,4,-40,15,-33,19,-20)
            if shape=="crystal" then polygon(paint,-17,-23,-20,-42,-6,-36,-12,-20,12,-31,18,-16,11,-11)
            elseif shape=="flame" then polygon(bright,-14,-28,-15,-42+step*4,-4,-37,4,-48-step*4,11,-35,17,-39,18,-22) end
            box(-13,-17,11,7,dark,2); box(7,-15,12,7,dark,2)
        elseif shape=="cactus" then
            box(-9,-36,22,31,paint,7)
            box(-20,-28,11,15,paint,5); box(12,-24,9,15,paint,4)
            for i=1,4 do box(-7+i*5,-22+i%2*6,2,7,bright) end
        elseif shape=="mushroom" then
            box(-8,-27,19,25,bright,4)
            oval(0,-28,22,13,paint)
            for i=0,3 do oval(i*9-14,-32+i%2*4,3,3,bright) end
        else
            oval(0,-15,13,15,paint); oval(7,-29,13,11,paint)
            oval(11,-26,8,6,bright)
            box(-15,-21+step*3,11,19,paint,4); box(11,-21-step*3,10,17,paint,4)
            if shape=="monkey" then oval(-12,-32,5,5,bright); oval(20,-32,5,5,bright)
            elseif shape=="sloth" then box(5,-35,15,5,dark,2); box(10,-26,7,5,dark,2)
            else polygon(bright,-2,-34,-5,-43,7,-37,15,-42,17,-34) end
        end
    end
    local eyes={jelly=-24,snake=-18,fish=-18,spider=-18,crab=-18,beetle=-20,wings=-21,bat=-21,
        dragon=-21,insect=-21,cat=-25,wolf=-25,mammoth=-28,horn=-26,raptor=-25,shell=-16,orb=-18,
        frog=-28,squirrel=-25,penguin=-28,bones=-35,golem=-31,flame=-30,crystal=-31,cactus=-30,
        mushroom=-20,monkey=-29,sloth=-32,cave=-31}
    local eye=eyes[shape] or -21
    oval(13,eye,3.8,3.6,"FFF4DC")
    oval(14,eye,1.9,2.1,dark)
    if spec.phases then
        polygon("E7BA66",-12,-39,-12,-46,-6,-42,0,-49,7,-42,12,-46,12,-39)
        box(-12,-40,24,3,"795943")
    end
    lg.pop()
    return true
end

function View.bossBar(R,game)
    for _,e in ipairs(game.level.enemies) do
        local spec=Enemies.catalog[e.kind]
        if spec and spec.phases and e.hp>0 and math.abs(e.x-game.player.x)<530 then
            R.rect(283,111,394,45,"FBF8EE",7)
            R.text(spec.name,295,115,14,"41424A")
            R.text("PHASE "..e.phase.." / "..spec.phases,535,119,10,"76665B",128,"right")
            R.rect(295,137,370,9,"DFD7CB",3)
            R.rect(295,137,370*e.hp/spec.hp,9,"B36A59",3)
            for i=1,spec.phases-1 do
                local x=295+370*i/spec.phases
                R.rect(x,137,2,9,"F4EDDD")
            end
            return
        end
    end
end
return View
