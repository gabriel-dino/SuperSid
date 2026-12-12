local Custom=require("src.custom_levels")
local Editor=require("src.editor")
local Enemies=require("src.expedition_enemies")
local R=require("src.render")
local Shop=require("src.shop")
local Smoke={}

local function click(x,y,touch)
    local w,h=love.graphics.getDimensions()
    local scale=math.min(w/960,h/540)
    x,y=x*scale+(w-960*scale)/2,y*scale+(h-540*scale)/2
    if touch then love.touchpressed(1,x,y); love.touchreleased(1)
    else love.mousepressed(x,y,1); love.mousereleased(x,y,1) end
end

function Smoke.draw(time)
    R.panel("Expedition field guide","New enemies and guardians")
    for i,spec in ipairs(Enemies.order) do
        local x=38+((i-1)%8)*114
        local y=133+math.floor((i-1)/8)*76
        R.rect(x,y,107,70,"FBF8EE",6)
        local e=Enemies.new(spec.id,x+33,y+4,0,960,i)
        e.h,e.w=math.min(42,e.h),math.min(42,e.w)
        e.facing=1
        R.enemy(e,time)
        R.text(spec.name,x+2,y+49,10,"415C50",103,"center")
    end
end

function Smoke.update(n,app,save,api)
    if n==552 then api.view("expedition-gallery")
    elseif n>=560 and n<=592 and n%8==0 then
        local world=(n-560)/8
        api.start(26+world*10)
        local g=api.game()
        g.player.x=465; g.player.y=340; g.camera=165
        if world==0 then
            love.keypressed("f")
            assert(g.player.ability=="dash","Keyboard ability control failed")
        end
    elseif n==600 then
        api.start(75)
        local g=api.game()
        local boss=g.level.enemies[#g.level.enemies]
        g.player.x=boss.x-250; g.player.y=boss.homeY; g.camera=boss.x-480
        g:damageEnemy(boss,4)
        assert(boss.phase==2)
        click(415,464,true)
        assert(g.player.ability=="dash","Touch ability control failed")
    elseif n==608 then
        api.route()
        app.routePage=5
        love.keypressed("pagedown")
        assert(app.routePage==6)
    elseif n==616 then
        click(870,296)
        assert(api.game().level.index==75 and app.state=="playing","Last trail route card failed")
        api.view("shop")
        app.shopSelection=77
    elseif n==624 then
        save.coins=2500
        for index=37,#Shop.items do
            app.shopSelection=index
            love.keypressed("return")
            assert(save.owned[Shop.items[index].id])
        end
        app.shopSelection=48
    elseif n==632 then
        api.view("editor")
        app.editor=Editor.new(nil,nil,save.owned)
        app.editor:selectTool("ancientfrost")
    elseif n==636 then
        click(176+600*.6,128+430*.6)
        click(340,479)
        love.textinput("#829EB7")
        love.keypressed("return")
        assert(app.editor.level.sky=="829EB7")
        app.editor.filename="expedition-smoke.sidlevel"
        assert(app.editor:save())
        local level=assert(Custom.load(app.editor.filename))
        assert(level.enemies[1].kind=="ancientfrost")
        love.keypressed("f5")
        assert(api.game().custom and api.game().level.sky=="829EB7")
    elseif n==640 then
        api.screenshotDone()
        love.event.quit(0)
    end
end
return Smoke
