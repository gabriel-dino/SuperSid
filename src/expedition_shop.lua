local Ability=require("src.abilities")
local Gear={items={},catalog={}}
local function item(id,name,kind,category,description,cost,details)
    details.id,details.name,details.kind=id,name,kind
    details.category,details.description,details.cost=category,description,cost
    Gear.items[#Gear.items+1]=details
    Gear.catalog[id]=details
end

local hats={
    {"leafcap","Fern cap","598264","A6BB77","leaf"},
    {"fossilcap","Fossil cap","AA9879","E8D0A7","horn"},
    {"icehood","Ice hood","688FAD","DCEBF2","hood"},
    {"ashhelm","Basalt helmet","655C65","C47B51","helmet"},
    {"aurorahalo","Aurora halo","8AB8B3","DBBAF0","halo"},
    {"plumcap","Plum cap","9D687F","E8A6A7","leaf"},
}
for _,v in ipairs(hats) do
    item(v[1],v[2],"hat","HATS","Headwear for the expedition.",32,{color=v[3],trim=v[4],shape=v[5]})
end

local outfits={
    {"vinecape","Vine cape","58815D","BDCB8D","cape"},
    {"fossilvest","Fossil vest","A68A6B","EEE3C5","vest"},
    {"diverwrap","Diver wrap","4E819A","97C9C4","wrap"},
    {"cindercoat","Cinder coat","9B5449","EEA862","vest"},
    {"snowmantle","Snow mantle","7285A9","DEE5F5","cape"},
}
for _,v in ipairs(outfits) do
    item(v[1],v[2],"outfit","OUTFITS","An outfit for Sid's next trail.",36,{color=v[3],trim=v[4],shape=v[5]})
end

for _,v in ipairs({
    {"olivefur","Fern green","B1BD82"},{"rosefur","Wild rose","E5A4AD"},
    {"sandfur","Dune gold","D9C08E"},{"frostfur","Glacier silver","B7D9E7"},{"duskfur","Dusk blue","9DADD5"},
}) do
    item(v[1],v[2],"color","COLORS","Tint Sid's fur.",23,{color=v[3]})
end

item("reedshot","Reed splitter","special","SPECIAL FIRE","Two close sparks. Each pierces two foes.",49,
    {count=2,spread=40,life=1.4,damage=1,hits=2,color="87A762"})
item("flare","Caldera flare","special","SPECIAL FIRE","A short-range spark dealing three damage.",57,
    {count=1,spread=0,life=.52,damage=3,hits=1,color="D77B50",element="fire"})
item("pearls","Pearl fan","special","SPECIAL FIRE","Four wide sparks for one ammo.",60,
    {count=4,spread=75,life=1.2,damage=1,hits=1,color="9FB9DE"})
item("prismshot","Prism lance","special","SPECIAL FIRE","A long-range spark that pierces four foes.",64,
    {count=1,spread=0,life=2,damage=1,hits=4,color="BC91CF"})

item("marshsoles","Marsh soles","boots","BOOTS","Run at 216. Jump to higher ledges.",44,{speed=216,jump=554})
item("cliffsoles","Cliff soles","boots","BOOTS","Jump higher at standard running speed.",62,{speed=195,jump=615})
item("blizzardsoles","Blizzard soles","boots","BOOTS","Run at 257 with a standard jump.",70,{speed=257,jump=530})

item("cinderguard","Cinder guard","armor","ARMOR","Block one fire hit per attempt.",56,{element="fire"})
item("peltshell","Frost guard","armor","ARMOR","Block one ice hit per attempt.",52,{element="ice"})
item("shaleshell","Stone guard","armor","ARMOR","Block one rock hit per attempt.",54,{element="stone"})

item("pollensteps","Pollen steps","trail","TRAILS","Scatter golden pollen as you walk.",38,{color="DEC77E",shape="pollen",interval=.055})
item("snowsteps","Flurry steps","trail","TRAILS","Leave tiny snowflakes as you walk.",38,{color="BADEEF",shape="star",interval=.075})
item("embersteps","Ember steps","trail","TRAILS","Scatter cinders as you walk.",42,{color="DD8558",shape="ember",interval=.06})
item("pearlsteps","Pearl steps","trail","TRAILS","Leave floating bubbles as you walk.",42,{color="8ACAC4",shape="bubble",interval=.09})

for _,spec in ipairs(Ability.items) do
    Gear.items[#Gear.items+1]=spec
    Gear.catalog[spec.id]=spec
end
return Gear
