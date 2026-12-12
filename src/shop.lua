local Shop = {}
Shop.items = {
    {id="ammo",name="Pocket fire",category="SUPPLIES",description="Five more fireballs. Ready to go.",cost=8,kind="ammo",icon="ammo"},
    {id="beanie",name="Cozy beanie",category="HATS",description="A little warmth for a long walk.",cost=18,kind="hat",icon="hat"},
    {id="explorer",name="Trail explorer",category="HATS",description="Adventure looks good on you.",cost=30,kind="hat",icon="hat"},
    {id="mint",name="Mint condition",category="COLORS",description="A fresh coat of forest green.",cost=20,kind="color",icon="color"},
    {id="berry",name="Berry brave",category="COLORS",description="A very sweet shade of purple.",cost=20,kind="color",icon="color"},
    {id="ember",name="Golden hour",category="COLORS",description="Bring your own sunshine.",cost=20,kind="color",icon="color"},
    {id="quick",name="Quick spark",category="BLASTERS",description="Fire every 0.30s instead of 0.55s.",cost=45,kind="gun",icon="gun"},
    {id="turbo",name="Wildfire",category="BLASTERS",description="A speedy 0.16s between shots.",cost=80,kind="gun",icon="gun"},
    {id="spread",name="Triple trouble",category="SPECIAL FIRE",description="Three fireballs for one ammo.",cost=55,kind="special",icon="special"},
    {id="frost",name="Frost spark",category="SPECIAL FIRE",description="Freeze enemies with icy fire.",cost=40,kind="special",icon="special"},
    {id="witch",name="Midnight witch",category="HALLOWEEN",description="A pointy hat. A magical attitude.",cost=35,kind="hat",icon="witch"},
    {id="pumpkin",name="Pumpkin party",category="HALLOWEEN",description="The coziest costume in the patch.",cost=45,kind="outfit",icon="pumpkin"},
    {id="arctic",name="Arctic blue",category="COLORS",description="A cool new look for the summit.",cost=25,kind="color",icon="color"},
    {id="crown",name="Little royalty",category="HATS",description="A golden crown for a small hero.",cost=50,kind="hat",icon="hat"},
    {id="scarf",name="Winter wanderer",category="OUTFITS",description="A long, cozy scarf for snowy days.",cost=30,kind="outfit",icon="scarf"},
    {id="meteor",name="Meteor spark",category="SPECIAL FIRE",description="Double damage. Melt ice in one hit.",cost=65,kind="special",icon="special"},
    {id="pierce",name="Trailblazer",category="SPECIAL FIRE",description="Each fireball hits up to two foes.",cost=60,kind="special",icon="special"},
    {id="boots",name="Spring boots",category="GEAR",description="Jump higher to reach lofty ledges.",cost=55,kind="boots",icon="boots"},
    {id="heart",name="Brave heart",category="CHARMS",description="Start each attempt with 4 hearts.",cost=70,kind="charm",icon="heart"},
    {id="shield",name="Banana umbrella",category="CHARMS",description="Block one banana per attempt.",cost=45,kind="charm",icon="shield"},
    {id="magnet",name="Coin magnet",category="GEAR",description="Pull nearby coins for 30s per try.",cost=40,kind="magnet",icon="magnet"},
    {id="parachute",name="Leaf parachute",category="GEAR",description="Hold jump while falling to glide.",cost=60,kind="parachute",icon="parachute"},
    {id="chick",name="Little companion",category="COMPANIONS",description="A friendly chick follows Sid.",cost=150,kind="companion",icon="bird"},
    {id="deco_woodland",name="Woodland pack",category="EDITOR DECORATIONS",description="Mushrooms, ferns and flowers.",cost=50,kind="decoration",icon="flower"},
    {id="deco_crystals",name="Crystal pack",category="EDITOR DECORATIONS",description="Crystals, ice flowers and sparkles.",cost=50,kind="decoration",icon="crystal"},
    {id="deco_trail",name="Trail signs pack",category="EDITOR DECORATIONS",description="Signs, lanterns and banners.",cost=50,kind="decoration",icon="sign"},
    {id="doublejump",name="Cloud step",category="ABILITIES",description="Press jump again for an air jump.",cost=120,kind="ability",icon="boots"},
    {id="sprint",name="Trail runners",category="BOOTS",description="Walk faster: 240 instead of 195.",cost=65,kind="boots",icon="boots"},
    {id="lucky",name="Lucky coin",category="CHARMS",description="Each collected coin is worth two.",cost=90,kind="charm",icon="coin"},
    {id="ammo15",name="Big spark pouch",category="SUPPLIES",description="Fifteen fireballs for a long trail.",cost=20,kind="ammo",amount=15,icon="ammo"},
    {id="tophat",name="Trail gentleman",category="HATS",description="A tall hat with a golden ribbon.",cost=35,kind="hat",icon="hat"},
    {id="flowerhat",name="Flower crown",category="HATS",description="A little garden for Sid's head.",cost=28,kind="hat",icon="flower"},
    {id="ocean",name="Ocean breeze",category="COLORS",description="A deep blue shade for the trail.",cost=25,kind="color",icon="color"},
    {id="lavender",name="Lavender dream",category="COLORS",description="A soft purple for a brave sloth.",cost=25,kind="color",icon="color"},
    {id="raincoat",name="Rainy-day hero",category="OUTFITS",description="A bright yellow trail raincoat.",cost=50,kind="outfit",icon="outfit"},
    {id="comet",name="Comet footsteps",category="TRAILS",description="Leave little stars while walking.",cost=45,kind="trail",icon="star"},
}
for _,item in ipairs(require("src.expedition_shop").items) do Shop.items[#Shop.items+1]=item end
Shop.pageSize=12
function Shop.page(index) return math.floor((index-1)/Shop.pageSize)+1 end
function Shop.pageCount() return math.ceil(#Shop.items/Shop.pageSize) end
function Shop.equipped(save,item)
    if item.kind=="decoration" then return save.owned[item.id]==true end
    return item.kind~="ammo" and save.equipped[item.kind]==item.id
end
function Shop.buy(save,item)
    if item.kind=="ammo" then
        if save.ammo>=99 then return false,"Your pockets are full." end
        if save.coins<item.cost then return false,"Collect a few more coins first." end
        save.coins=save.coins-item.cost
        local amount=item.amount or 5
        save.ammo=math.min(99,save.ammo+amount)
        return true,"+"..amount.." fireballs. Ready for the trail!"
    end
    if item.kind=="decoration" then
        if save.owned[item.id] then return true,"Already unlocked in the Level editor." end
        if save.coins<item.cost then return false,"Collect a few more coins first." end
        save.coins=save.coins-item.cost; save.owned[item.id]=true
        return true,"Decoration pack unlocked! Use Decor in the Level editor."
    end
    if save.owned[item.id] then
        if Shop.equipped(save,item) then save.equipped[item.kind]=nil
        else save.equipped[item.kind]=item.id end
        return true,Shop.equipped(save,item) and "Looking good, Sid." or "Back to the classics."
    end
    if save.coins<item.cost then return false,"Collect a few more coins first." end
    save.coins=save.coins-item.cost
    save.owned[item.id]=true
    save.equipped[item.kind]=item.id
    return true,"Yours! Equipped and ready."
end
return Shop
