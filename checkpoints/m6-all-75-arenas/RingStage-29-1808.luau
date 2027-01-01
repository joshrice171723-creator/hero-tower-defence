-- One unit of simulation equals one Roblox stud. The 160 x 90 viewing plane
-- is registered to the two original 1672 x 941 background paintings.
local Stage={}
Stage.names={"Storm Raid","Falling Sanctum","Wyrmglass Forge","Leviathan Choir","Sunspire Grand Prix","The Thirteenth Hour","Foxfire Hollow"}
Stage.art={"Ships","Temple","Wyrmglass","Leviathan","Drift","Orrery","Wildwood"}
local Motion=require(script.Parent.RingMotion)
for id=8,17 do
    local map=Motion.design(id)
    Stage.names[id]=map.name
    Stage.art[id]=map.id
end
local regionalDefinitions={{mapId=18,regionId=1,node=1,index=1,name="Royal Causeway",region="Crown Meadow",worldReference="campaign-world-final",crop={0.23,0.77},tone="C5D777",material="gold-green limestone",archetype="balanced",mechanic="stable",mechanicConfig={period=7.13,warning=1.3,wind=13.5,bounce=87,lavaLow=-43,lavaHigh=-14,shrinkMin=74,targetHP=4},segments={{id=1,a=-57,b=57,c=-11,d=-11,kind="stable",amp=0,period=0,phase=0},{id=2,a=-65,b=-48,c=-20,d=-20,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=48,b=65,c=-20,d=-20,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-37,b=-16,c=-1,d=-1,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=16,b=35,c=2,d=2,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-8.0},{30,-8.0}},rivals={"Hmkg","Emoo","O00A"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=19,regionId=1,node=2,index=2,name="Crown Gardens",region="Crown Meadow",worldReference="campaign-world-final",crop={0.245,0.788},tone="C5D777",material="gold-green limestone",archetype="vertical",mechanic="bounce",mechanicConfig={period=7.63,warning=1.3,wind=14.5,bounce=87,lavaLow=-43,lavaHigh=-12,shrinkMin=74,targetHP=2},segments={{id=1,a=-60,b=60,c=-9,d=-9,kind="stable",amp=0,period=0,phase=0},{id=2,a=-68,b=-51,c=-18,d=-18,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=51,b=68,c=-18,d=-18,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-39,b=-15,c=2,d=2,kind="bounce",amp=0,period=0,phase=0},{id=5,a=-15,b=9,c=12,d=12,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=20,b=42,c=6,d=6,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-6.0},{30,-6.0}},rivals={"H00P","Edem","Hmkg"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=20,regionId=1,node=3,index=3,name="Bell Tower Crossing",region="Crown Meadow",worldReference="campaign-world-final",crop={0.26,0.752},tone="C5D777",material="gold-green limestone",archetype="dynamic",mechanic="moving",mechanicConfig={period=8.13,warning=1.3,wind=15.5,bounce=87,lavaLow=-43,lavaHigh=-10,shrinkMin=74,targetHP=3},segments={{id=1,a=-54,b=54,c=-7,d=-7,kind="stable",amp=0,period=0,phase=0},{id=2,a=-62,b=-45,c=-16,d=-16,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=45,b=62,c=-16,d=-16,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-16,b=6,c=5,d=5,kind="moving",amp=8,period=6.1,phase=0.4},{id=5,a=-27,b=-12,c=10,d=10,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=14,b=28,c=6,d=6,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-4.0},{30,-4.0}},rivals={"Emoo","HC23","H00P"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=21,regionId=1,node=4,index=4,name="Gilded Ramparts",region="Crown Meadow",worldReference="campaign-world-final",crop={0.275,0.77},tone="C5D777",material="gold-green limestone",archetype="hazard",mechanic="wind",mechanicConfig={period=8.63,warning=1.3,wind=16.5,bounce=87,lavaLow=-43,lavaHigh=-13,shrinkMin=74,targetHP=4},segments={{id=1,a=-57,b=57,c=-10,d=-10,kind="stable",amp=0,period=0,phase=0},{id=2,a=-65,b=-48,c=-19,d=-19,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=48,b=65,c=-19,d=-19,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-33,b=-13,c=7,d=7,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=13,b=35,c=9,d=9,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-15,b=1,c=15,d=15,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-7.0},{30,-7.0}},rivals={"Edem","O00A","Emoo"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=22,regionId=1,node=5,index=5,name="Knight's Trial",region="Crown Meadow",worldReference="campaign-world-final",crop={0.29,0.788},tone="C5D777",material="gold-green limestone",archetype="signature",mechanic="breakable",mechanicConfig={period=9.13,warning=1.3,wind=17.5,bounce=87,lavaLow=-43,lavaHigh=-11,shrinkMin=74,targetHP=2},segments={{id=1,a=-60,b=60,c=-8,d=-8,kind="stable",amp=0,period=0,phase=0},{id=2,a=-68,b=-51,c=-17,d=-17,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=51,b=68,c=-17,d=-17,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-21,b=3,c=0,d=0,kind="breakable",amp=9,period=6.7,phase=0.3},{id=5,a=-35,b=-22,c=8,d=8,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=22,b=36,c=6,d=6,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-5.0},{30,-5.0}},rivals={"HC23","Hmkg","Edem"},boss=true,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=23,regionId=2,node=1,index=6,name="Rivergate Steps",region="Rivergate March",worldReference="campaign-world-final",crop={0.13,0.68},tone="77C6D6",material="wet blue slate",archetype="balanced",mechanic="stable",mechanicConfig={period=7.26,warning=1.5,wind=14.0,bounce=90,lavaLow=-43,lavaHigh=-14,shrinkMin=78,targetHP=2},segments={{id=1,a=-63,b=63,c=-11,d=-11,kind="stable",amp=0,period=0,phase=0},{id=2,a=-71,b=-54,c=-20,d=-20,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=54,b=71,c=-20,d=-20,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-39,b=-18,c=0,d=0,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=18,b=37,c=4,d=4,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-8.0},{30,-8.0}},rivals={"H00U","E00A","UC13"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=24,regionId=2,node=2,index=7,name="Floodgate Terrace",region="Rivergate March",worldReference="campaign-world-final",crop={0.145,0.698},tone="77C6D6",material="wet blue slate",archetype="vertical",mechanic="vertical",mechanicConfig={period=7.76,warning=1.5,wind=15.0,bounce=90,lavaLow=-43,lavaHigh=-17,shrinkMin=78,targetHP=3},segments={{id=1,a=-66,b=6.5,c=-14,d=-14,kind="stable",amp=0,period=0,phase=0},{id=2,a=11.5,b=66,c=-14,d=-14,kind="stable",amp=0,period=0,phase=0},{id=3,a=-3,b=21,c=-25,d=-25,kind="stable",amp=0,period=0,phase=0},{id=4,a=-74,b=-57,c=-23,d=-23,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=57,b=74,c=-23,d=-23,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-41,b=-17,c=-2,d=-2,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-3,b=21,c=8,d=8,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=22,b=44,c=2,d=2,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-11.0},{30,-11.0}},rivals={"HC30","H00P","Hamg"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=25,regionId=2,node=3,index=8,name="Ferry Crossing",region="Rivergate March",worldReference="campaign-world-final",crop={0.16,0.662},tone="77C6D6",material="wet blue slate",archetype="dynamic",mechanic="moving",mechanicConfig={period=8.26,warning=1.5,wind=16.0,bounce=90,lavaLow=-43,lavaHigh=-15,shrinkMin=78,targetHP=4},segments={{id=1,a=-60,b=2.5,c=-13,d=-12,kind="stable",amp=0,period=0,phase=0},{id=2,a=11.5,b=60,c=-12,d=-11,kind="stable",amp=0,period=0,phase=0},{id=3,a=-5,b=19,c=-23,d=-23,kind="stable",amp=0,period=0,phase=0},{id=4,a=-68,b=-51,c=-21,d=-21,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=51,b=68,c=-21,d=-21,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-4,b=18,c=1,d=1,kind="moving",amp=9,period=6.7,phase=0.8},{id=7,a=-29,b=-14,c=6,d=6,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=16,b=30,c=2,d=2,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-9.52},{30,-8.6186}},rivals={"E00A","UC13","H00U"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=26,regionId=2,node=4,index=9,name="Cascade Gust",region="Rivergate March",worldReference="campaign-world-final",crop={0.175,0.68},tone="77C6D6",material="wet blue slate",archetype="hazard",mechanic="wind",mechanicConfig={period=8.76,warning=1.5,wind=17.0,bounce=90,lavaLow=-43,lavaHigh=-13,shrinkMin=78,targetHP=2},segments={{id=1,a=-63,b=2.5,c=-10,d=-10,kind="stable",amp=0,period=0,phase=0},{id=2,a=7.5,b=63,c=-10,d=-11,kind="stable",amp=0,period=0,phase=0},{id=3,a=-7,b=17,c=-21,d=-21,kind="stable",amp=0,period=0,phase=0},{id=4,a=-71,b=-54,c=-19,d=-19,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=54,b=71,c=-19,d=-19,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-35,b=-15,c=2,d=2,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=15,b=37,c=4,d=4,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=-3,b=13,c=10,d=10,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-7.0},{30,-7.4054}},rivals={"H00P","Hamg","HC30"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=27,regionId=2,node=5,index=10,name="Sluice Bastion",region="Rivergate March",worldReference="campaign-world-final",crop={0.19,0.698},tone="77C6D6",material="wet blue slate",archetype="signature",mechanic="falling",mechanicConfig={period=9.26,warning=1.5,wind=18.0,bounce=90,lavaLow=-43,lavaHigh=-16,shrinkMin=78,targetHP=3},segments={{id=1,a=-66,b=-1.5,c=-14,d=-13,kind="stable",amp=0,period=0,phase=0},{id=2,a=7.5,b=66,c=-13,d=-13,kind="stable",amp=0,period=0,phase=0},{id=3,a=-9,b=15,c=-24,d=-24,kind="stable",amp=0,period=0,phase=0},{id=4,a=-74,b=-57,c=-22,d=-22,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=57,b=74,c=-22,d=-22,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-9,b=15,c=-4,d=-4,kind="falling",amp=10,period=7.4,phase=0.6},{id=7,a=-37,b=-24,c=4,d=4,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=24,b=38,c=2,d=2,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-10.4419},{30,-10.0}},rivals={"UC13","H00U","E00A"},boss=true,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=28,regionId=3,node=1,index=11,name="Fern Ridge",region="Verdant Highlands",worldReference="campaign-world-final",crop={0.09,0.56},tone="78B86D",material="moss granite",archetype="balanced",mechanic="stable",mechanicConfig={period=7.39,warning=1.1,wind=14.5,bounce=93,lavaLow=-43,lavaHigh=-11,shrinkMin=70,targetHP=3},segments={{id=1,a=-53,b=53,c=-8,d=-8,kind="stable",amp=0,period=0,phase=0},{id=2,a=-61,b=-44,c=-17,d=-17,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=44,b=61,c=-17,d=-17,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-41,b=-20,c=4,d=4,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=20,b=39,c=6,d=6,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-5.0},{30,-5.0}},rivals={"H00R","EC02","E00B"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=29,regionId=3,node=2,index=12,name="Canopy Stair",region="Verdant Highlands",worldReference="campaign-world-final",crop={0.105,0.578},tone="78B86D",material="moss granite",archetype="vertical",mechanic="bounce",mechanicConfig={period=7.89,warning=1.1,wind=15.5,bounce=93,lavaLow=-43,lavaHigh=-9,shrinkMin=70,targetHP=4},segments={{id=1,a=-47,b=47,c=-6,d=-6,kind="stable",amp=0,period=0,phase=0},{id=2,a=-55,b=-38,c=-15,d=-15,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=38,b=55,c=-15,d=-15,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-28,b=-4,c=7,d=7,kind="bounce",amp=0,period=0,phase=0},{id=5,a=-16,b=8,c=17,d=17,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=9,b=31,c=11,d=11,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-3.0},{30,-3.0}},rivals={"O00A","EC34","H00R"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=30,regionId=3,node=3,index=13,name="Rootway Bridge",region="Verdant Highlands",worldReference="campaign-world-final",crop={0.12,0.542},tone="78B86D",material="moss granite",archetype="dynamic",mechanic="disappear",mechanicConfig={period=8.39,warning=1.1,wind=16.5,bounce=93,lavaLow=-43,lavaHigh=-12,shrinkMin=70,targetHP=2},segments={{id=1,a=-50,b=50,c=-9,d=-9,kind="stable",amp=0,period=0,phase=0},{id=2,a=-58,b=-41,c=-18,d=-18,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=41,b=58,c=-18,d=-18,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-17,b=5,c=-1,d=-1,kind="disappear",amp=10,period=7.3,phase=0.0},{id=5,a=-31,b=-16,c=4,d=4,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=18,b=32,c=0,d=0,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-6.0},{30,-6.0}},rivals={"EC02","E00D","O00A"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=31,regionId=3,node=4,index=14,name="Pollen Gale",region="Verdant Highlands",worldReference="campaign-world-final",crop={0.135,0.56},tone="78B86D",material="moss granite",archetype="hazard",mechanic="wind",mechanicConfig={period=8.89,warning=1.1,wind=17.5,bounce=93,lavaLow=-43,lavaHigh=-10,shrinkMin=70,targetHP=3},segments={{id=1,a=-53,b=53,c=-7,d=-7,kind="stable",amp=0,period=0,phase=0},{id=2,a=-61,b=-44,c=-16,d=-16,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=44,b=61,c=-16,d=-16,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-37,b=-17,c=6,d=6,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=17,b=39,c=8,d=8,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-16,b=0,c=14,d=14,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-4.0},{30,-4.0}},rivals={"EC34","E00B","EC02"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=32,regionId=3,node=5,index=15,name="Briar Crown",region="Verdant Highlands",worldReference="campaign-world-final",crop={0.15,0.578},tone="78B86D",material="moss granite",archetype="signature",mechanic="breakable",mechanicConfig={period=9.39,warning=1.1,wind=18.5,bounce=93,lavaLow=-43,lavaHigh=-8,shrinkMin=70,targetHP=4},segments={{id=1,a=-47,b=47,c=-5,d=-5,kind="stable",amp=0,period=0,phase=0},{id=2,a=-55,b=-38,c=-14,d=-14,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=38,b=55,c=-14,d=-14,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-22,b=2,c=5,d=5,kind="breakable",amp=11,period=8.1,phase=0.8999999999999999},{id=5,a=-24,b=-11,c=13,d=13,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=11,b=25,c=11,d=11,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-2.0},{30,-2.0}},rivals={"E00D","H00R","EC34"},boss=true,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=33,regionId=4,node=1,index=16,name="Petal Steps",region="Blossom Cascades",worldReference="campaign-world-final",crop={0.18,0.42},tone="E7A9CF",material="rose stone",archetype="balanced",mechanic="stable",mechanicConfig={period=7.52,warning=1.3,wind=15.0,bounce=96,lavaLow=-43,lavaHigh=-11,shrinkMin=74,targetHP=4},segments={{id=1,a=-58,b=58,c=-8,d=-8,kind="stable",amp=0,period=0,phase=0},{id=2,a=-66,b=-49,c=-17,d=-17,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=49,b=66,c=-17,d=-17,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-43,b=-22,c=5,d=5,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=22,b=41,c=8,d=8,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-5.0},{30,-5.0}},rivals={"EC34","E00C","HC08"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=34,regionId=4,node=2,index=17,name="Sakura Arches",region="Blossom Cascades",worldReference="campaign-world-final",crop={0.195,0.438},tone="E7A9CF",material="rose stone",archetype="vertical",mechanic="vertical",mechanicConfig={period=8.02,warning=1.3,wind=16.0,bounce=96,lavaLow=-43,lavaHigh=-14,shrinkMin=74,targetHP=2},segments={{id=1,a=-52,b=-3.0,c=-11,d=-11,kind="stable",amp=0,period=0,phase=0},{id=2,a=1.0,b=52,c=-11,d=-12,kind="stable",amp=0,period=0,phase=0},{id=3,a=-13,b=11,c=-22,d=-22,kind="stable",amp=0,period=0,phase=0},{id=4,a=-60,b=-43,c=-20,d=-20,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=43,b=60,c=-20,d=-20,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-30,b=-6,c=-3,d=-3,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-13,b=11,c=7,d=7,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=11,b=33,c=1,d=1,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-8.0},{30,-8.5686}},rivals={"E00D","Edem","H00U"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=35,regionId=4,node=3,index=18,name="Blossom Drift",region="Blossom Cascades",worldReference="campaign-world-final",crop={0.21,0.402},tone="E7A9CF",material="rose stone",archetype="dynamic",mechanic="moving",mechanicConfig={period=8.52,warning=1.3,wind=17.0,bounce=96,lavaLow=-43,lavaHigh=-12,shrinkMin=74,targetHP=3},segments={{id=1,a=-55,b=2.0,c=-10,d=-9,kind="stable",amp=0,period=0,phase=0},{id=2,a=10.0,b=55,c=-9,d=-9,kind="stable",amp=0,period=0,phase=0},{id=3,a=-6,b=18,c=-20,d=-20,kind="stable",amp=0,period=0,phase=0},{id=4,a=-63,b=-46,c=-18,d=-18,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=46,b=63,c=-18,d=-18,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-5,b=17,c=0,d=0,kind="moving",amp=11,period=7.9,phase=0.4},{id=7,a=-33,b=-18,c=5,d=5,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=20,b=34,c=1,d=1,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-6.5614},{30,-6.0}},rivals={"E00C","HC08","EC34"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=36,regionId=4,node=4,index=19,name="Petal Downburst",region="Blossom Cascades",worldReference="campaign-world-final",crop={0.225,0.42},tone="E7A9CF",material="rose stone",archetype="hazard",mechanic="wind",mechanicConfig={period=9.02,warning=1.3,wind=18.0,bounce=96,lavaLow=-43,lavaHigh=-15,shrinkMin=74,targetHP=4},segments={{id=1,a=-58,b=2.0,c=-12,d=-12,kind="stable",amp=0,period=0,phase=0},{id=2,a=6.0,b=58,c=-12,d=-11,kind="stable",amp=0,period=0,phase=0},{id=3,a=-8,b=16,c=-23,d=-23,kind="stable",amp=0,period=0,phase=0},{id=4,a=-66,b=-49,c=-21,d=-21,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=49,b=66,c=-21,d=-21,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-39,b=-19,c=2,d=2,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=19,b=41,c=4,d=4,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=-4,b=12,c=10,d=10,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-9.0},{30,-8.5385}},rivals={"Edem","H00U","E00D"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=37,regionId=4,node=5,index=20,name="Lantern Crown",region="Blossom Cascades",worldReference="campaign-world-final",crop={0.24,0.438},tone="E7A9CF",material="rose stone",archetype="signature",mechanic="falling",mechanicConfig={period=9.52,warning=1.3,wind=19.0,bounce=96,lavaLow=-43,lavaHigh=-13,shrinkMin=74,targetHP=2},segments={{id=1,a=-52,b=-2.0,c=-11,d=-10,kind="stable",amp=0,period=0,phase=0},{id=2,a=6.0,b=52,c=-10,d=-11,kind="stable",amp=0,period=0,phase=0},{id=3,a=-10,b=14,c=-21,d=-21,kind="stable",amp=0,period=0,phase=0},{id=4,a=-60,b=-43,c=-19,d=-19,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=43,b=60,c=-19,d=-19,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-10,b=14,c=1,d=1,kind="falling",amp=8,period=8.8,phase=0.0},{id=7,a=-26,b=-13,c=9,d=9,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=13,b=27,c=7,d=7,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-7.56},{30,-7.5217}},rivals={"HC08","EC34","E00C"},boss=true,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=38,regionId=5,node=1,index=21,name="Frozen Quay",region="Glacial Lake",worldReference="campaign-world-final",crop={0.13,0.29},tone="A4DCEC",material="blue ice",archetype="balanced",mechanic="slippery",mechanicConfig={period=7.65,warning=1.5,wind=15.5,bounce=84,lavaLow=-43,lavaHigh=-17,shrinkMin=78,targetHP=2},segments={{id=1,a=-67,b=67,c=-14,d=-14,kind="stable",amp=0,period=0,phase=0},{id=2,a=-75,b=-58,c=-23,d=-23,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=58,b=75,c=-23,d=-23,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-30,b=-9,c=-6,d=-6,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=9,b=28,c=-2,d=-2,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-11.0},{30,-11.0}},rivals={"U008","HC33","E00A"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=39,regionId=5,node=2,index=22,name="Ice Shelf Ladder",region="Glacial Lake",worldReference="campaign-world-final",crop={0.145,0.308},tone="A4DCEC",material="blue ice",archetype="vertical",mechanic="bounce",mechanicConfig={period=8.15,warning=1.5,wind=16.5,bounce=84,lavaLow=-43,lavaHigh=-15,shrinkMin=78,targetHP=3},segments={{id=1,a=-61,b=61,c=-12,d=-12,kind="stable",amp=0,period=0,phase=0},{id=2,a=-69,b=-52,c=-21,d=-21,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=52,b=69,c=-21,d=-21,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-32,b=-8,c=-3,d=-3,kind="bounce",amp=0,period=0,phase=0},{id=5,a=-19,b=5,c=7,d=7,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=13,b=35,c=1,d=1,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-9.0},{30,-9.0}},rivals={"EC11","Hamg","U008"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=40,regionId=5,node=3,index=23,name="Drift Floes",region="Glacial Lake",worldReference="campaign-world-final",crop={0.16,0.272},tone="A4DCEC",material="blue ice",archetype="dynamic",mechanic="moving",mechanicConfig={period=8.65,warning=1.5,wind=17.5,bounce=84,lavaLow=-43,lavaHigh=-18,shrinkMin=78,targetHP=4},segments={{id=1,a=-64,b=64,c=-15,d=-15,kind="stable",amp=0,period=0,phase=0},{id=2,a=-72,b=-55,c=-24,d=-24,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=55,b=72,c=-24,d=-24,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-11,b=11,c=-5,d=-5,kind="moving",amp=7,period=5.5,phase=0.8},{id=5,a=-35,b=-20,c=0,d=0,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=22,b=36,c=-4,d=-4,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-12.0},{30,-12.0}},rivals={"HC33","Ulic","EC11"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=41,regionId=5,node=4,index=24,name="Glasswind Basin",region="Glacial Lake",worldReference="campaign-world-final",crop={0.175,0.29},tone="A4DCEC",material="blue ice",archetype="hazard",mechanic="wind",mechanicConfig={period=9.15,warning=1.5,wind=18.5,bounce=84,lavaLow=-43,lavaHigh=-16,shrinkMin=78,targetHP=2},segments={{id=1,a=-67,b=67,c=-13,d=-13,kind="stable",amp=0,period=0,phase=0},{id=2,a=-75,b=-58,c=-22,d=-22,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=58,b=75,c=-22,d=-22,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-26,b=-6,c=2,d=2,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=6,b=28,c=4,d=4,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-10,b=6,c=10,d=10,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-10.0},{30,-10.0}},rivals={"Hamg","E00A","HC33"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=42,regionId=5,node=5,index=25,name="Lake Shatter",region="Glacial Lake",worldReference="campaign-world-final",crop={0.19,0.308},tone="A4DCEC",material="blue ice",archetype="signature",mechanic="breakable",mechanicConfig={period=9.65,warning=1.5,wind=19.5,bounce=84,lavaLow=-43,lavaHigh=-19,shrinkMin=78,targetHP=3},segments={{id=1,a=-61,b=61,c=-16,d=-16,kind="stable",amp=0,period=0,phase=0},{id=2,a=-69,b=-52,c=-25,d=-25,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=52,b=69,c=-25,d=-25,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-16,b=8,c=-4,d=-4,kind="breakable",amp=9,period=6.0,phase=0.3},{id=5,a=-28,b=-15,c=4,d=4,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=15,b=29,c=2,d=2,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-13.0},{30,-13.0}},rivals={"Ulic","U008","Hamg"},boss=true,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=43,regionId=6,node=1,index=26,name="Snowline Fort",region="Frostpeak Range",worldReference="campaign-world-final",crop={0.17,0.17},tone="C7E4F5",material="granite snow",archetype="balanced",mechanic="slippery",mechanicConfig={period=7.78,warning=1.1,wind=16.0,bounce=87,lavaLow=-43,lavaHigh=-11,shrinkMin=70,targetHP=3},segments={{id=1,a=-44,b=44,c=-8,d=-8,kind="stable",amp=0,period=0,phase=0},{id=2,a=-52,b=-35,c=-17,d=-17,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=35,b=52,c=-17,d=-17,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-32,b=-11,c=1,d=1,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=11,b=30,c=3,d=3,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-5.0},{30,-5.0}},rivals={"U008","HC33","EC11"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=44,regionId=6,node=2,index=27,name="Summit Stair",region="Frostpeak Range",worldReference="campaign-world-final",crop={0.185,0.188},tone="C7E4F5",material="granite snow",archetype="vertical",mechanic="vertical",mechanicConfig={period=8.28,warning=1.1,wind=17.0,bounce=87,lavaLow=-43,lavaHigh=-9,shrinkMin=70,targetHP=4},segments={{id=1,a=-47,b=1.5,c=-6,d=-6,kind="stable",amp=0,period=0,phase=0},{id=2,a=8.5,b=47,c=-6,d=-5,kind="stable",amp=0,period=0,phase=0},{id=3,a=-7,b=17,c=-17,d=-17,kind="stable",amp=0,period=0,phase=0},{id=4,a=-55,b=-38,c=-15,d=-15,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=38,b=55,c=-15,d=-15,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-34,b=-10,c=4,d=4,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-7,b=17,c=14,d=14,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=15,b=37,c=8,d=8,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-3.0},{30,-2.4416}},rivals={"H00S","UC09","Otch"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=45,regionId=6,node=3,index=28,name="Avalanche Traverse",region="Frostpeak Range",worldReference="campaign-world-final",crop={0.2,0.152},tone="C7E4F5",material="granite snow",archetype="dynamic",mechanic="falling",mechanicConfig={period=8.78,warning=1.1,wind=18.0,bounce=87,lavaLow=-43,lavaHigh=-7,shrinkMin=70,targetHP=2},segments={{id=1,a=-50,b=-2.5,c=-5,d=-4,kind="stable",amp=0,period=0,phase=0},{id=2,a=8.5,b=50,c=-4,d=-5,kind="stable",amp=0,period=0,phase=0},{id=3,a=-9,b=15,c=-15,d=-15,kind="stable",amp=0,period=0,phase=0},{id=4,a=-58,b=-41,c=-13,d=-13,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=41,b=58,c=-13,d=-13,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-8,b=14,c=7,d=7,kind="falling",amp=8,period=6.1,phase=0.0},{id=7,a=-37,b=-22,c=12,d=12,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=24,b=38,c=8,d=8,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-1.5789},{30,-1.5181}},rivals={"HC33","EC11","U008"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=46,regionId=6,node=4,index=29,name="Whiteout Pass",region="Frostpeak Range",worldReference="campaign-world-final",crop={0.215,0.17},tone="C7E4F5",material="granite snow",archetype="hazard",mechanic="wind",mechanicConfig={period=9.28,warning=1.1,wind=19.0,bounce=87,lavaLow=-43,lavaHigh=-10,shrinkMin=70,targetHP=3},segments={{id=1,a=-44,b=6.5,c=-7,d=-7,kind="stable",amp=0,period=0,phase=0},{id=2,a=13.5,b=44,c=-7,d=-7,kind="stable",amp=0,period=0,phase=0},{id=3,a=-2,b=22,c=-18,d=-18,kind="stable",amp=0,period=0,phase=0},{id=4,a=-52,b=-35,c=-16,d=-16,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=35,b=52,c=-16,d=-16,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-28,b=-8,c=9,d=9,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=8,b=30,c=11,d=11,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=2,b=18,c=17,d=17,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-4.0},{30,-4.0}},rivals={"UC09","Otch","H00S"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=47,regionId=6,node=5,index=30,name="Peak Breaker",region="Frostpeak Range",worldReference="campaign-world-final",crop={0.23,0.188},tone="C7E4F5",material="granite snow",archetype="signature",mechanic="breakable",mechanicConfig={period=9.78,warning=1.1,wind=20.0,bounce=87,lavaLow=-43,lavaHigh=-8,shrinkMin=70,targetHP=4},segments={{id=1,a=-47,b=2.5,c=-6,d=-5,kind="stable",amp=0,period=0,phase=0},{id=2,a=13.5,b=47,c=-5,d=-4,kind="stable",amp=0,period=0,phase=0},{id=3,a=-4,b=20,c=-16,d=-16,kind="stable",amp=0,period=0,phase=0},{id=4,a=-55,b=-38,c=-14,d=-14,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=38,b=55,c=-14,d=-14,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-4,b=20,c=8,d=8,kind="breakable",amp=10,period=6.7,phase=0.6},{id=7,a=-30,b=-17,c=16,d=16,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=17,b=31,c=14,d=14,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-2.6566},{30,-1.5075}},rivals={"EC11","U008","HC33"},boss=true,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=48,regionId=7,node=1,index=31,name="Cloud Stair",region="Skyreach Pass",worldReference="campaign-world-final",crop={0.27,0.24},tone="92CAE9",material="wind-worn stone",archetype="balanced",mechanic="stable",mechanicConfig={period=7.91,warning=1.3,wind=16.5,bounce=90,lavaLow=-43,lavaHigh=-10,shrinkMin=74,targetHP=4},segments={{id=1,a=-47,b=47,c=-7,d=-7,kind="stable",amp=0,period=0,phase=0},{id=2,a=-55,b=-38,c=-16,d=-16,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=38,b=55,c=-16,d=-16,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-34,b=-13,c=3,d=3,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=13,b=32,c=6,d=6,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-4.0},{30,-4.0}},rivals={"H00S","Edem","OC03"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=49,regionId=7,node=2,index=32,name="Eagle Eyrie",region="Skyreach Pass",worldReference="campaign-world-final",crop={0.285,0.258},tone="92CAE9",material="wind-worn stone",archetype="vertical",mechanic="bounce",mechanicConfig={period=8.41,warning=1.3,wind=17.5,bounce=90,lavaLow=-43,lavaHigh=-13,shrinkMin=74,targetHP=2},segments={{id=1,a=-50,b=-8.0,c=-10,d=-10,kind="stable",amp=0,period=0,phase=0},{id=2,a=0.0,b=50,c=-10,d=-11,kind="stable",amp=0,period=0,phase=0},{id=3,a=-16,b=8,c=-21,d=-21,kind="stable",amp=0,period=0,phase=0},{id=4,a=-58,b=-41,c=-19,d=-19,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=41,b=58,c=-19,d=-19,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-36,b=-12,c=1,d=1,kind="bounce",amp=0,period=0,phase=0},{id=7,a=-16,b=8,c=11,d=11,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=17,b=39,c=5,d=5,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-7.0},{30,-7.6}},rivals={"Emoo","HC08","H00S"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=50,regionId=7,node=3,index=33,name="Sky Ferries",region="Skyreach Pass",worldReference="campaign-world-final",crop={0.3,0.222},tone="92CAE9",material="wind-worn stone",archetype="dynamic",mechanic="moving",mechanicConfig={period=8.91,warning=1.3,wind=18.5,bounce=90,lavaLow=-43,lavaHigh=-11,shrinkMin=74,targetHP=3},segments={{id=1,a=-53,b=-12.0,c=-9,d=-8,kind="stable",amp=0,period=0,phase=0},{id=2,a=0.0,b=53,c=-8,d=-8,kind="stable",amp=0,period=0,phase=0},{id=3,a=-18,b=6,c=-19,d=-19,kind="stable",amp=0,period=0,phase=0},{id=4,a=-61,b=-44,c=-17,d=-17,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=44,b=61,c=-17,d=-17,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-17,b=5,c=4,d=4,kind="moving",amp=9,period=6.7,phase=0.4},{id=7,a=-39,b=-24,c=9,d=9,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=26,b=40,c=5,d=5,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-5.439},{30,-5.0}},rivals={"Edem","Vesp","Emoo"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=51,regionId=7,node=4,index=34,name="Crosswind Gate",region="Skyreach Pass",worldReference="campaign-world-final",crop={0.315,0.24},tone="92CAE9",material="wind-worn stone",archetype="hazard",mechanic="wind",mechanicConfig={period=9.41,warning=1.3,wind=19.5,bounce=90,lavaLow=-43,lavaHigh=-9,shrinkMin=74,targetHP=4},segments={{id=1,a=-47,b=-3.0,c=-6,d=-6,kind="stable",amp=0,period=0,phase=0},{id=2,a=5.0,b=47,c=-6,d=-5,kind="stable",amp=0,period=0,phase=0},{id=3,a=-11,b=13,c=-17,d=-17,kind="stable",amp=0,period=0,phase=0},{id=4,a=-55,b=-38,c=-15,d=-15,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=38,b=55,c=-15,d=-15,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-30,b=-10,c=11,d=11,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=10,b=32,c=13,d=13,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=-7,b=9,c=19,d=19,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-3.0},{30,-2.4048}},rivals={"HC08","OC03","Edem"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=52,regionId=7,node=5,index=35,name="Suspended Sanctum",region="Skyreach Pass",worldReference="campaign-world-final",crop={0.33,0.258},tone="92CAE9",material="wind-worn stone",archetype="signature",mechanic="disappear",mechanicConfig={period=9.91,warning=1.3,wind=20.5,bounce=90,lavaLow=-43,lavaHigh=-12,shrinkMin=74,targetHP=2},segments={{id=1,a=-50,b=-7.0,c=-10,d=-9,kind="stable",amp=0,period=0,phase=0},{id=2,a=5.0,b=50,c=-9,d=-10,kind="stable",amp=0,period=0,phase=0},{id=3,a=-13,b=11,c=-20,d=-20,kind="stable",amp=0,period=0,phase=0},{id=4,a=-58,b=-41,c=-18,d=-18,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=41,b=58,c=-18,d=-18,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-13,b=11,c=-1,d=-1,kind="disappear",amp=11,period=7.4,phase=0.8999999999999999},{id=7,a=-32,b=-19,c=7,d=7,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=19,b=33,c=5,d=5,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-6.5349},{30,-6.5556}},rivals={"Vesp","H00S","HC08"},boss=true,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=53,regionId=8,node=1,index=36,name="Sunlit Terrace",region="Sunspire Dunes",worldReference="campaign-world-final",crop={0.36,0.235},tone="F3CC7D",material="sandstone bronze",archetype="balanced",mechanic="stable",mechanicConfig={period=8.04,warning=1.5,wind=17.0,bounce=93,lavaLow=-43,lavaHigh=-17,shrinkMin=78,targetHP=2},segments={{id=1,a=-63,b=63,c=-14,d=-14,kind="stable",amp=0,period=0,phase=0},{id=2,a=-71,b=-54,c=-23,d=-23,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=54,b=71,c=-23,d=-23,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-36,b=-15,c=-3,d=-3,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=15,b=34,c=1,d=1,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-11.0},{30,-11.0}},rivals={"HC06","EC01","HC10"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=54,regionId=8,node=2,index=37,name="Dune Towers",region="Sunspire Dunes",worldReference="campaign-world-final",crop={0.375,0.253},tone="F3CC7D",material="sandstone bronze",archetype="vertical",mechanic="vertical",mechanicConfig={period=8.54,warning=1.5,wind=18.0,bounce=93,lavaLow=-43,lavaHigh=-15,shrinkMin=78,targetHP=3},segments={{id=1,a=-66,b=66,c=-12,d=-12,kind="stable",amp=0,period=0,phase=0},{id=2,a=-74,b=-57,c=-21,d=-21,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=57,b=74,c=-21,d=-21,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-38,b=-14,c=0,d=0,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=-4,b=20,c=10,d=10,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=19,b=41,c=4,d=4,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-9.0},{30,-9.0}},rivals={"Hmkg","OC25","O00C"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=55,regionId=8,node=3,index=38,name="Sandstone Shift",region="Sunspire Dunes",worldReference="campaign-world-final",crop={0.39,0.217},tone="F3CC7D",material="sandstone bronze",archetype="dynamic",mechanic="disappear",mechanicConfig={period=9.04,warning=1.5,wind=19.0,bounce=93,lavaLow=-43,lavaHigh=-18,shrinkMin=78,targetHP=4},segments={{id=1,a=-69,b=69,c=-15,d=-15,kind="stable",amp=0,period=0,phase=0},{id=2,a=-77,b=-60,c=-24,d=-24,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=60,b=77,c=-24,d=-24,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-5,b=17,c=-2,d=-2,kind="disappear",amp=10,period=7.3,phase=0.8},{id=5,a=-26,b=-11,c=3,d=3,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=13,b=27,c=-1,d=-1,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-12.0},{30,-12.0}},rivals={"EC01","HC10","HC06"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=56,regionId=8,node=4,index=39,name="Sirocco Gate",region="Sunspire Dunes",worldReference="campaign-world-final",crop={0.405,0.235},tone="F3CC7D",material="sandstone bronze",archetype="hazard",mechanic="wind",mechanicConfig={period=9.54,warning=1.5,wind=20.0,bounce=93,lavaLow=-43,lavaHigh=-16,shrinkMin=78,targetHP=2},segments={{id=1,a=-63,b=63,c=-13,d=-13,kind="stable",amp=0,period=0,phase=0},{id=2,a=-71,b=-54,c=-22,d=-22,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=54,b=71,c=-22,d=-22,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-32,b=-12,c=-1,d=-1,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=12,b=34,c=1,d=1,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-4,b=12,c=7,d=7,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-10.0},{30,-10.0}},rivals={"OC25","O00C","Hmkg"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=57,regionId=8,node=5,index=40,name="Sunspire Crown",region="Sunspire Dunes",worldReference="campaign-world-final",crop={0.42,0.253},tone="F3CC7D",material="sandstone bronze",archetype="signature",mechanic="falling",mechanicConfig={period=10.04,warning=1.5,wind=21.0,bounce=93,lavaLow=-43,lavaHigh=-14,shrinkMin=78,targetHP=3},segments={{id=1,a=-66,b=66,c=-11,d=-11,kind="stable",amp=0,period=0,phase=0},{id=2,a=-74,b=-57,c=-20,d=-20,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=57,b=74,c=-20,d=-20,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-1,b=23,c=-2,d=-2,kind="falling",amp=8,period=8.1,phase=0.0},{id=5,a=-34,b=-21,c=6,d=6,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=21,b=35,c=4,d=4,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-8.0},{30,-8.0}},rivals={"HC10","HC06","EC01"},boss=true,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=58,regionId=9,node=1,index=41,name="Relic Causeway",region="Sandstone Ruins",worldReference="campaign-world-final",crop={0.41,0.405},tone="E4B16C",material="weathered ochre",archetype="balanced",mechanic="stable",mechanicConfig={period=8.17,warning=1.1,wind=17.5,bounce=96,lavaLow=-43,lavaHigh=-6,shrinkMin=70,targetHP=3},segments={{id=1,a=-53,b=53,c=-3,d=-3,kind="stable",amp=0,period=0,phase=0},{id=2,a=-61,b=-44,c=-12,d=-12,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=44,b=61,c=-12,d=-12,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-38,b=-17,c=9,d=9,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=17,b=36,c=11,d=11,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,0.0},{30,0.0}},rivals={"UC31","Ulic","H00P"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=59,regionId=9,node=2,index=42,name="Obelisk Steps",region="Sandstone Ruins",worldReference="campaign-world-final",crop={0.425,0.423},tone="E4B16C",material="weathered ochre",archetype="vertical",mechanic="bounce",mechanicConfig={period=8.67,warning=1.1,wind=18.5,bounce=96,lavaLow=-43,lavaHigh=-9,shrinkMin=70,targetHP=4},segments={{id=1,a=-56,b=-7.0,c=-6,d=-6,kind="stable",amp=0,period=0,phase=0},{id=2,a=-3.0,b=56,c=-6,d=-5,kind="stable",amp=0,period=0,phase=0},{id=3,a=-17,b=7,c=-17,d=-17,kind="stable",amp=0,period=0,phase=0},{id=4,a=-64,b=-47,c=-15,d=-15,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=47,b=64,c=-15,d=-15,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-40,b=-16,c=7,d=7,kind="bounce",amp=0,period=0,phase=0},{id=7,a=-17,b=7,c=17,d=17,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=21,b=43,c=11,d=11,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-3.0},{30,-2.4407}},rivals={"UC13","OC35","UC31"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=60,regionId=9,node=3,index=43,name="Ancient Lift",region="Sandstone Ruins",worldReference="campaign-world-final",crop={0.44,0.387},tone="E4B16C",material="weathered ochre",archetype="dynamic",mechanic="moving",mechanicConfig={period=9.17,warning=1.1,wind=19.5,bounce=96,lavaLow=-43,lavaHigh=-7,shrinkMin=70,targetHP=2},segments={{id=1,a=-50,b=-11.0,c=-5,d=-4,kind="stable",amp=0,period=0,phase=0},{id=2,a=-3.0,b=50,c=-4,d=-5,kind="stable",amp=0,period=0,phase=0},{id=3,a=-19,b=5,c=-15,d=-15,kind="stable",amp=0,period=0,phase=0},{id=4,a=-58,b=-41,c=-13,d=-13,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=41,b=58,c=-13,d=-13,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-18,b=4,c=4,d=4,kind="moving",amp=11,period=7.9,phase=0.0},{id=7,a=-28,b=-13,c=9,d=9,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=15,b=29,c=5,d=5,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-1.4872},{30,-1.6226}},rivals={"Ulic","HC24","UC13"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=61,regionId=9,node=4,index=44,name="Dust Chamber",region="Sandstone Ruins",worldReference="campaign-world-final",crop={0.455,0.405},tone="E4B16C",material="weathered ochre",archetype="hazard",mechanic="wind",mechanicConfig={period=9.67,warning=1.1,wind=20.5,bounce=96,lavaLow=-43,lavaHigh=-10,shrinkMin=70,targetHP=3},segments={{id=1,a=-53,b=-11.0,c=-7,d=-7,kind="stable",amp=0,period=0,phase=0},{id=2,a=-7.0,b=53,c=-7,d=-7,kind="stable",amp=0,period=0,phase=0},{id=3,a=-21,b=3,c=-18,d=-18,kind="stable",amp=0,period=0,phase=0},{id=4,a=-61,b=-44,c=-16,d=-16,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=44,b=61,c=-16,d=-16,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-34,b=-14,c=6,d=6,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=14,b=36,c=8,d=8,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=-17,b=-1,c=14,d=14,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-4.0},{30,-4.0}},rivals={"OC35","H00P","Ulic"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=62,regionId=9,node=5,index=45,name="Scarab Tribunal",region="Sandstone Ruins",worldReference="campaign-world-final",crop={0.47,0.423},tone="E4B16C",material="weathered ochre",archetype="signature",mechanic="target",mechanicConfig={period=10.17,warning=1.1,wind=21.5,bounce=96,lavaLow=-43,lavaHigh=-8,shrinkMin=70,targetHP=4},segments={{id=1,a=-56,b=-6.0,c=-6,d=-5,kind="stable",amp=0,period=0,phase=0},{id=2,a=2.0,b=56,c=-5,d=-4,kind="stable",amp=0,period=0,phase=0},{id=3,a=-14,b=10,c=-16,d=-16,kind="stable",amp=0,period=0,phase=0},{id=4,a=-64,b=-47,c=-14,d=-14,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=47,b=64,c=-14,d=-14,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-14,b=10,c=5,d=5,kind="breakable",amp=9,period=8.8,phase=0.3},{id=7,a=-36,b=-23,c=13,d=13,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=23,b=37,c=11,d=11,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-2.48},{30,-1.4815}},rivals={"HC24","UC31","OC35"},boss=true,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=63,regionId=10,node=1,index=46,name="Lagoon Terrace",region="Sapphire Oasis",worldReference="campaign-world-final",crop={0.47,0.64},tone="67D5CB",material="turquoise stone",archetype="balanced",mechanic="stable",mechanicConfig={period=8.3,warning=1.3,wind=18.0,bounce=84,lavaLow=-43,lavaHigh=-14,shrinkMin=74,targetHP=4},segments={{id=1,a=-59,b=59,c=-11,d=-11,kind="stable",amp=0,period=0,phase=0},{id=2,a=-67,b=-50,c=-20,d=-20,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=50,b=67,c=-20,d=-20,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-40,b=-19,c=2,d=2,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=19,b=38,c=5,d=5,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-8.0},{30,-8.0}},rivals={"H00U","EC02","E00A"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=64,regionId=10,node=2,index=47,name="Palm Canopy",region="Sapphire Oasis",worldReference="campaign-world-final",crop={0.485,0.658},tone="67D5CB",material="turquoise stone",archetype="vertical",mechanic="bounce",mechanicConfig={period=8.8,warning=1.3,wind=19.0,bounce=84,lavaLow=-43,lavaHigh=-12,shrinkMin=74,targetHP=2},segments={{id=1,a=-62,b=4.0,c=-9,d=-9,kind="stable",amp=0,period=0,phase=0},{id=2,a=10.0,b=62,c=-9,d=-10,kind="stable",amp=0,period=0,phase=0},{id=3,a=-5,b=19,c=-20,d=-20,kind="stable",amp=0,period=0,phase=0},{id=4,a=-70,b=-53,c=-18,d=-18,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=53,b=70,c=-18,d=-18,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-27,b=-3,c=-1,d=-1,kind="bounce",amp=0,period=0,phase=0},{id=7,a=-5,b=19,c=9,d=9,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=8,b=30,c=3,d=3,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-6.0},{30,-6.3846}},rivals={"HC30","E00C","Hamg"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=65,regionId=10,node=3,index=48,name="Waterwheel Crossing",region="Sapphire Oasis",worldReference="campaign-world-final",crop={0.5,0.622},tone="67D5CB",material="turquoise stone",archetype="dynamic",mechanic="moving",mechanicConfig={period=9.3,warning=1.3,wind=20.0,bounce=84,lavaLow=-43,lavaHigh=-15,shrinkMin=74,targetHP=3},segments={{id=1,a=-56,b=0.0,c=-13,d=-12,kind="stable",amp=0,period=0,phase=0},{id=2,a=10.0,b=56,c=-12,d=-12,kind="stable",amp=0,period=0,phase=0},{id=3,a=-7,b=17,c=-23,d=-23,kind="stable",amp=0,period=0,phase=0},{id=4,a=-64,b=-47,c=-21,d=-21,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=47,b=64,c=-21,d=-21,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-6,b=16,c=-3,d=-3,kind="moving",amp=7,period=5.5,phase=0.4},{id=7,a=-30,b=-15,c=2,d=2,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=17,b=31,c=-2,d=-2,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-9.5357},{30,-9.0}},rivals={"EC02","E00A","H00U"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=66,regionId=10,node=4,index=49,name="Oasis Wind",region="Sapphire Oasis",worldReference="campaign-world-final",crop={0.515,0.64},tone="67D5CB",material="turquoise stone",archetype="hazard",mechanic="wind",mechanicConfig={period=9.8,warning=1.3,wind=21.0,bounce=84,lavaLow=-43,lavaHigh=-13,shrinkMin=74,targetHP=4},segments={{id=1,a=-59,b=0.0,c=-10,d=-10,kind="stable",amp=0,period=0,phase=0},{id=2,a=6.0,b=59,c=-10,d=-9,kind="stable",amp=0,period=0,phase=0},{id=3,a=-9,b=15,c=-21,d=-21,kind="stable",amp=0,period=0,phase=0},{id=4,a=-67,b=-50,c=-19,d=-19,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=50,b=67,c=-19,d=-19,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-36,b=-16,c=4,d=4,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=16,b=38,c=6,d=6,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=-5,b=11,c=12,d=12,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-7.0},{30,-6.5472}},rivals={"E00C","Hamg","HC30"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=67,regionId=10,node=5,index=50,name="Fountain Vault",region="Sapphire Oasis",worldReference="campaign-world-final",crop={0.53,0.658},tone="67D5CB",material="turquoise stone",archetype="signature",mechanic="breakable",mechanicConfig={period=10.3,warning=1.3,wind=22.0,bounce=84,lavaLow=-43,lavaHigh=-16,shrinkMin=74,targetHP=2},segments={{id=1,a=-62,b=-4.0,c=-14,d=-13,kind="stable",amp=0,period=0,phase=0},{id=2,a=6.0,b=62,c=-13,d=-14,kind="stable",amp=0,period=0,phase=0},{id=3,a=-11,b=13,c=-24,d=-24,kind="stable",amp=0,period=0,phase=0},{id=4,a=-70,b=-53,c=-22,d=-22,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=53,b=70,c=-22,d=-22,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-11,b=13,c=-2,d=-2,kind="breakable",amp=10,period=6.0,phase=0.6},{id=7,a=-23,b=-10,c=6,d=6,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=10,b=24,c=4,d=4,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-10.4483},{30,-10.4286}},rivals={"E00A","H00U","EC02"},boss=true,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=68,regionId=11,node=1,index=51,name="Basalt Rim",region="Ignis Volcano",worldReference="campaign-world-final",crop={0.535,0.247},tone="F58E44",material="obsidian ember",archetype="balanced",mechanic="stable",mechanicConfig={period=8.43,warning=1.5,wind=18.5,bounce=87,lavaLow=-43,lavaHigh=-13,shrinkMin=78,targetHP=2},segments={{id=1,a=-57,b=57,c=-10,d=-10,kind="stable",amp=0,period=0,phase=0},{id=2,a=-65,b=-48,c=-19,d=-19,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=48,b=65,c=-19,d=-19,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-42,b=-21,c=-2,d=-2,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=21,b=40,c=2,d=2,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-7.0},{30,-7.0}},rivals={"HC10","OC04","U006"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=69,regionId=11,node=2,index=52,name="Cinder Ladders",region="Ignis Volcano",worldReference="campaign-world-final",crop={0.55,0.265},tone="F58E44",material="obsidian ember",archetype="vertical",mechanic="vertical",mechanicConfig={period=8.93,warning=1.5,wind=19.5,bounce=87,lavaLow=-43,lavaHigh=-11,shrinkMin=78,targetHP=3},segments={{id=1,a=-60,b=-6.5,c=-8,d=-8,kind="stable",amp=0,period=0,phase=0},{id=2,a=-1.5,b=60,c=-8,d=-8,kind="stable",amp=0,period=0,phase=0},{id=3,a=-16,b=8,c=-19,d=-19,kind="stable",amp=0,period=0,phase=0},{id=4,a=-68,b=-51,c=-17,d=-17,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=51,b=68,c=-17,d=-17,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-29,b=-5,c=1,d=1,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-16,b=8,c=11,d=11,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=10,b=32,c=5,d=5,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-5.0},{30,-5.0}},rivals={"OC25","O00C","HC10"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=70,regionId=11,node=3,index=53,name="Magma Lift",region="Ignis Volcano",worldReference="campaign-world-final",crop={0.565,0.229},tone="F58E44",material="obsidian ember",archetype="dynamic",mechanic="moving",mechanicConfig={period=9.43,warning=1.5,wind=20.5,bounce=87,lavaLow=-43,lavaHigh=-9,shrinkMin=78,targetHP=4},segments={{id=1,a=-54,b=-10.5,c=-7,d=-6,kind="stable",amp=0,period=0,phase=0},{id=2,a=-1.5,b=54,c=-6,d=-5,kind="stable",amp=0,period=0,phase=0},{id=3,a=-18,b=6,c=-17,d=-17,kind="stable",amp=0,period=0,phase=0},{id=4,a=-62,b=-45,c=-15,d=-15,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=45,b=62,c=-15,d=-15,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-17,b=5,c=4,d=4,kind="moving",amp=8,period=6.1,phase=0.8},{id=7,a=-32,b=-17,c=9,d=9,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=19,b=33,c=5,d=5,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-3.4483},{30,-2.4324}},rivals={"OC04","Vesp","OC25"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=71,regionId=11,node=4,index=54,name="Lava Ascent",region="Ignis Volcano",worldReference="campaign-world-final",crop={0.58,0.247},tone="F58E44",material="obsidian ember",archetype="hazard",mechanic="lava",mechanicConfig={period=9.93,warning=1.5,wind=21.5,bounce=87,lavaLow=-43,lavaHigh=-12,shrinkMin=78,targetHP=2},segments={{id=1,a=-57,b=-10.5,c=-9,d=-9,kind="stable",amp=0,period=0,phase=0},{id=2,a=-5.5,b=57,c=-9,d=-10,kind="stable",amp=0,period=0,phase=0},{id=3,a=-20,b=4,c=-20,d=-20,kind="stable",amp=0,period=0,phase=0},{id=4,a=-65,b=-48,c=-18,d=-18,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=48,b=65,c=-18,d=-18,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-38,b=-18,c=6,d=6,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=18,b=40,c=8,d=8,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=-16,b=0,c=14,d=14,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-6.0},{30,-6.568}},rivals={"O00C","U006","OC04"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=72,regionId=11,node=5,index=55,name="Crater Crown",region="Ignis Volcano",worldReference="campaign-world-final",crop={0.595,0.265},tone="F58E44",material="obsidian ember",archetype="signature",mechanic="breakable",mechanicConfig={period=10.43,warning=1.5,wind=22.5,bounce=87,lavaLow=-43,lavaHigh=-10,shrinkMin=78,targetHP=3},segments={{id=1,a=-60,b=-14.5,c=-8,d=-7,kind="stable",amp=0,period=0,phase=0},{id=2,a=-5.5,b=60,c=-7,d=-7,kind="stable",amp=0,period=0,phase=0},{id=3,a=-22,b=2,c=-18,d=-18,kind="stable",amp=0,period=0,phase=0},{id=4,a=-68,b=-51,c=-16,d=-16,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=51,b=68,c=-16,d=-16,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-22,b=2,c=5,d=5,kind="breakable",amp=11,period=6.7,phase=0.8999999999999999},{id=7,a=-25,b=-12,c=13,d=13,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=12,b=26,c=11,d=11,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-4.3407},{30,-4.0}},rivals={"Vesp","HC10","O00C"},boss=true,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=73,regionId=12,node=1,index=56,name="Foundry Gate",region="Ashen Forge",worldReference="campaign-world-final",crop={0.65,0.46},tone="EEA75A",material="forged black metal",archetype="balanced",mechanic="stable",mechanicConfig={period=8.56,warning=1.1,wind=19.0,bounce=90,lavaLow=-43,lavaHigh=-9,shrinkMin=70,targetHP=3},segments={{id=1,a=-63,b=63,c=-6,d=-6,kind="stable",amp=0,period=0,phase=0},{id=2,a=-71,b=-54,c=-15,d=-15,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=54,b=71,c=-15,d=-15,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-44,b=-23,c=3,d=3,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=23,b=42,c=5,d=5,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-3.0},{30,-3.0}},rivals={"EC01","UC09","OC27"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=74,regionId=12,node=2,index=57,name="Anvil Stair",region="Ashen Forge",worldReference="campaign-world-final",crop={0.665,0.478},tone="EEA75A",material="forged black metal",archetype="vertical",mechanic="bounce",mechanicConfig={period=9.06,warning=1.1,wind=20.0,bounce=90,lavaLow=-43,lavaHigh=-12,shrinkMin=70,targetHP=4},segments={{id=1,a=-57,b=57,c=-9,d=-9,kind="stable",amp=0,period=0,phase=0},{id=2,a=-65,b=-48,c=-18,d=-18,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=48,b=65,c=-18,d=-18,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-31,b=-7,c=1,d=1,kind="bounce",amp=0,period=0,phase=0},{id=5,a=-4,b=20,c=11,d=11,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=12,b=34,c=5,d=5,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-6.0},{30,-6.0}},rivals={"O009","OC25","HC24"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=75,regionId=12,node=3,index=58,name="Chain Conveyor",region="Ashen Forge",worldReference="campaign-world-final",crop={0.68,0.442},tone="EEA75A",material="forged black metal",archetype="dynamic",mechanic="moving",mechanicConfig={period=9.56,warning=1.1,wind=21.0,bounce=90,lavaLow=-43,lavaHigh=-10,shrinkMin=70,targetHP=2},segments={{id=1,a=-60,b=60,c=-7,d=-7,kind="stable",amp=0,period=0,phase=0},{id=2,a=-68,b=-51,c=-16,d=-16,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=51,b=68,c=-16,d=-16,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-5,b=17,c=4,d=4,kind="moving",amp=9,period=6.7,phase=0.0},{id=5,a=-34,b=-19,c=9,d=9,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=21,b=35,c=5,d=5,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-4.0},{30,-4.0}},rivals={"UC09","OC27","EC01"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=76,regionId=12,node=4,index=59,name="Furnace Spill",region="Ashen Forge",worldReference="campaign-world-final",crop={0.695,0.46},tone="EEA75A",material="forged black metal",archetype="hazard",mechanic="lava",mechanicConfig={period=10.06,warning=1.1,wind=22.0,bounce=90,lavaLow=-43,lavaHigh=-8,shrinkMin=70,targetHP=3},segments={{id=1,a=-63,b=63,c=-5,d=-5,kind="stable",amp=0,period=0,phase=0},{id=2,a=-71,b=-54,c=-14,d=-14,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=54,b=71,c=-14,d=-14,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-40,b=-20,c=11,d=11,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=20,b=42,c=13,d=13,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-4,b=12,c=19,d=19,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-2.0},{30,-2.0}},rivals={"OC25","HC24","O009"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=77,regionId=12,node=5,index=60,name="Forgemaster's Crucible",region="Ashen Forge",worldReference="campaign-world-final",crop={0.71,0.478},tone="EEA75A",material="forged black metal",archetype="signature",mechanic="target",mechanicConfig={period=10.56,warning=1.1,wind=23.0,bounce=90,lavaLow=-43,lavaHigh=-11,shrinkMin=70,targetHP=4},segments={{id=1,a=-57,b=57,c=-8,d=-8,kind="stable",amp=0,period=0,phase=0},{id=2,a=-65,b=-48,c=-17,d=-17,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=48,b=65,c=-17,d=-17,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-10,b=14,c=5,d=5,kind="breakable",amp=8,period=7.4,phase=0.0},{id=5,a=-27,b=-14,c=13,d=13,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=14,b=28,c=11,d=11,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-5.0},{30,-5.0}},rivals={"OC27","EC01","UC09"},boss=true,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=78,regionId=13,node=1,index=61,name="Ember Quay",region="Ember Coast",worldReference="campaign-world-final",crop={0.62,0.65},tone="E48B61",material="black coastal basalt",archetype="balanced",mechanic="stable",mechanicConfig={period=8.69,warning=1.3,wind=19.5,bounce=93,lavaLow=-43,lavaHigh=-18,shrinkMin=74,targetHP=4},segments={{id=1,a=-60,b=60,c=-15,d=-15,kind="stable",amp=0,period=0,phase=0},{id=2,a=-68,b=-51,c=-24,d=-24,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=51,b=68,c=-24,d=-24,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-31,b=-10,c=-5,d=-5,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=10,b=29,c=-2,d=-2,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-12.0},{30,-12.0}},rivals={"U006","O00A","OC26"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=79,regionId=13,node=2,index=62,name="Cliff Steps",region="Ember Coast",worldReference="campaign-world-final",crop={0.635,0.668},tone="E48B61",material="black coastal basalt",archetype="vertical",mechanic="vertical",mechanicConfig={period=9.19,warning=1.3,wind=20.5,bounce=93,lavaLow=-43,lavaHigh=-16,shrinkMin=74,targetHP=2},segments={{id=1,a=-54,b=-10.5,c=-13,d=-13,kind="stable",amp=0,period=0,phase=0},{id=2,a=-3.5,b=54,c=-13,d=-14,kind="stable",amp=0,period=0,phase=0},{id=3,a=-19,b=5,c=-24,d=-24,kind="stable",amp=0,period=0,phase=0},{id=4,a=-62,b=-45,c=-22,d=-22,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=45,b=62,c=-22,d=-22,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-33,b=-9,c=-2,d=-2,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-19,b=5,c=8,d=8,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=14,b=36,c=2,d=2,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-10.0},{30,-10.5826}},rivals={"H00U","EC01","U006"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=80,regionId=13,node=3,index=63,name="Cinder Ferry",region="Ember Coast",worldReference="campaign-world-final",crop={0.65,0.632},tone="E48B61",material="black coastal basalt",archetype="dynamic",mechanic="moving",mechanicConfig={period=9.69,warning=1.3,wind=21.5,bounce=93,lavaLow=-43,lavaHigh=-19,shrinkMin=74,targetHP=3},segments={{id=1,a=-57,b=-5.5,c=-17,d=-16,kind="stable",amp=0,period=0,phase=0},{id=2,a=5.5,b=57,c=-16,d=-16,kind="stable",amp=0,period=0,phase=0},{id=3,a=-12,b=12,c=-27,d=-27,kind="stable",amp=0,period=0,phase=0},{id=4,a=-65,b=-48,c=-25,d=-25,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=48,b=65,c=-25,d=-25,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-11,b=11,c=-4,d=-4,kind="moving",amp=10,period=7.3,phase=0.4},{id=7,a=-36,b=-21,c=1,d=1,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=23,b=37,c=-3,d=-3,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-13.4757},{30,-13.0}},rivals={"O00A","UC31","H00U"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=81,regionId=13,node=4,index=64,name="Ashgust Shore",region="Ember Coast",worldReference="campaign-world-final",crop={0.665,0.65},tone="E48B61",material="black coastal basalt",archetype="hazard",mechanic="wind",mechanicConfig={period=10.19,warning=1.3,wind=22.5,bounce=93,lavaLow=-43,lavaHigh=-17,shrinkMin=74,targetHP=4},segments={{id=1,a=-60,b=-5.5,c=-14,d=-14,kind="stable",amp=0,period=0,phase=0},{id=2,a=1.5,b=60,c=-14,d=-13,kind="stable",amp=0,period=0,phase=0},{id=3,a=-14,b=10,c=-25,d=-25,kind="stable",amp=0,period=0,phase=0},{id=4,a=-68,b=-51,c=-23,d=-23,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=51,b=68,c=-23,d=-23,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-27,b=-7,c=3,d=3,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=7,b=29,c=5,d=5,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=-10,b=6,c=11,d=11,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-11.0},{30,-10.5128}},rivals={"EC01","OC26","O00A"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=82,regionId=13,node=5,index=65,name="Obsidian Dock",region="Ember Coast",worldReference="campaign-world-final",crop={0.68,0.668},tone="E48B61",material="black coastal basalt",archetype="signature",mechanic="falling",mechanicConfig={period=10.69,warning=1.3,wind=23.5,bounce=93,lavaLow=-43,lavaHigh=-15,shrinkMin=74,targetHP=2},segments={{id=1,a=-54,b=-9.5,c=-13,d=-12,kind="stable",amp=0,period=0,phase=0},{id=2,a=1.5,b=54,c=-12,d=-13,kind="stable",amp=0,period=0,phase=0},{id=3,a=-16,b=8,c=-23,d=-23,kind="stable",amp=0,period=0,phase=0},{id=4,a=-62,b=-45,c=-21,d=-21,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=45,b=62,c=-21,d=-21,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-16,b=8,c=-4,d=-4,kind="falling",amp=9,period=8.1,phase=0.3},{id=7,a=-29,b=-16,c=4,d=4,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=16,b=30,c=2,d=2,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-9.4607},{30,-9.5429}},rivals={"UC31","U006","EC01"},boss=true,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=83,regionId=14,node=1,index=66,name="Isle Landing",region="Skywatch Isles",worldReference="campaign-world-final",crop={0.9,0.53},tone="B3A6F0",material="pale aether stone",archetype="balanced",mechanic="stable",mechanicConfig={period=8.82,warning=1.5,wind=20.0,bounce=96,lavaLow=-43,lavaHigh=-10,shrinkMin=78,targetHP=2},segments={{id=1,a=-50,b=50,c=-7,d=-7,kind="stable",amp=0,period=0,phase=0},{id=2,a=-58,b=-41,c=-16,d=-16,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=41,b=58,c=-16,d=-16,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-33,b=-12,c=4,d=4,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=12,b=31,c=8,d=8,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-4.0},{30,-4.0}},rivals={"Vesp","OC32","O00D"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=84,regionId=14,node=2,index=67,name="Aether Stair",region="Skywatch Isles",worldReference="campaign-world-final",crop={0.915,0.548},tone="B3A6F0",material="pale aether stone",archetype="vertical",mechanic="bounce",mechanicConfig={period=9.32,warning=1.5,wind=21.0,bounce=96,lavaLow=-43,lavaHigh=-13,shrinkMin=78,targetHP=3},segments={{id=1,a=-44,b=-1.5,c=-10,d=-10,kind="stable",amp=0,period=0,phase=0},{id=2,a=7.5,b=44,c=-10,d=-10,kind="stable",amp=0,period=0,phase=0},{id=3,a=-9,b=15,c=-21,d=-21,kind="stable",amp=0,period=0,phase=0},{id=4,a=-52,b=-35,c=-19,d=-19,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=35,b=52,c=-19,d=-19,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-35,b=-11,c=2,d=2,kind="bounce",amp=0,period=0,phase=0},{id=7,a=-9,b=15,c=12,d=12,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=16,b=38,c=6,d=6,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-7.0},{30,-7.0}},rivals={"H00S","E00D","Edem"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=85,regionId=14,node=3,index=68,name="Skywatch Shuttle",region="Skywatch Isles",worldReference="campaign-world-final",crop={0.93,0.512},tone="B3A6F0",material="pale aether stone",archetype="dynamic",mechanic="moving",mechanicConfig={period=9.82,warning=1.5,wind=22.0,bounce=96,lavaLow=-43,lavaHigh=-11,shrinkMin=78,targetHP=4},segments={{id=1,a=-47,b=3.5,c=-9,d=-8,kind="stable",amp=0,period=0,phase=0},{id=2,a=16.5,b=47,c=-8,d=-7,kind="stable",amp=0,period=0,phase=0},{id=3,a=-2,b=22,c=-19,d=-19,kind="stable",amp=0,period=0,phase=0},{id=4,a=-55,b=-38,c=-17,d=-17,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=38,b=55,c=-17,d=-17,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-1,b=21,c=5,d=5,kind="moving",amp=11,period=7.9,phase=0.8},{id=7,a=-38,b=-23,c=10,d=10,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=25,b=39,c=6,d=6,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-5.6634},{30,-4.5574}},rivals={"OC32","O00D","Vesp"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=86,regionId=14,node=4,index=69,name="Gale Circuit",region="Skywatch Isles",worldReference="campaign-world-final",crop={0.93,0.53},tone="B3A6F0",material="pale aether stone",archetype="hazard",mechanic="wind",mechanicConfig={period=10.32,warning=1.5,wind=23.0,bounce=96,lavaLow=-43,lavaHigh=-14,shrinkMin=78,targetHP=2},segments={{id=1,a=-50,b=3.5,c=-11,d=-11,kind="stable",amp=0,period=0,phase=0},{id=2,a=12.5,b=50,c=-11,d=-12,kind="stable",amp=0,period=0,phase=0},{id=3,a=-4,b=20,c=-22,d=-22,kind="stable",amp=0,period=0,phase=0},{id=4,a=-58,b=-41,c=-20,d=-20,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=41,b=58,c=-20,d=-20,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-29,b=-9,c=1,d=1,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=9,b=31,c=3,d=3,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=0,b=16,c=9,d=9,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-8.0},{30,-8.4667}},rivals={"E00D","Edem","H00S"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=87,regionId=14,node=5,index=70,name="Vanishing Causeway",region="Skywatch Isles",worldReference="campaign-world-final",crop={0.93,0.548},tone="B3A6F0",material="pale aether stone",archetype="signature",mechanic="disappear",mechanicConfig={period=10.82,warning=1.5,wind=24.0,bounce=96,lavaLow=-43,lavaHigh=-12,shrinkMin=78,targetHP=3},segments={{id=1,a=-44,b=-0.5,c=-10,d=-9,kind="stable",amp=0,period=0,phase=0},{id=2,a=12.5,b=44,c=-9,d=-9,kind="stable",amp=0,period=0,phase=0},{id=3,a=-6,b=18,c=-20,d=-20,kind="stable",amp=0,period=0,phase=0},{id=4,a=-52,b=-35,c=-18,d=-18,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=35,b=52,c=-18,d=-18,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-6,b=18,c=0,d=0,kind="disappear",amp=10,period=8.8,phase=0.6},{id=7,a=-31,b=-18,c=8,d=8,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=18,b=32,c=6,d=6,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-6.6782},{30,-6.0}},rivals={"O00D","Vesp","OC32"},boss=true,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=88,regionId=15,node=1,index=71,name="Citadel Gate",region="Violet Citadel",worldReference="campaign-world-final",crop={0.82,0.22},tone="B78AF4",material="violet obsidian",archetype="balanced",mechanic="stable",mechanicConfig={period=8.95,warning=1.1,wind=20.5,bounce=84,lavaLow=-43,lavaHigh=-8,shrinkMin=70,targetHP=3},segments={{id=1,a=-48,b=48,c=-5,d=-5,kind="stable",amp=0,period=0,phase=0},{id=2,a=-56,b=-39,c=-14,d=-14,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=39,b=56,c=-14,d=-14,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-35,b=-14,c=7,d=7,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=14,b=33,c=9,d=9,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-2.0},{30,-2.0}},rivals={"Vesp","UC28","HC22"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=89,regionId=15,node=2,index=72,name="Arcane Spires",region="Violet Citadel",worldReference="campaign-world-final",crop={0.835,0.238},tone="B78AF4",material="violet obsidian",archetype="vertical",mechanic="vertical",mechanicConfig={period=9.45,warning=1.1,wind=21.5,bounce=84,lavaLow=-43,lavaHigh=-6,shrinkMin=70,targetHP=4},segments={{id=1,a=-51,b=-10.0,c=-3,d=-3,kind="stable",amp=0,period=0,phase=0},{id=2,a=-4.0,b=51,c=-3,d=-2,kind="stable",amp=0,period=0,phase=0},{id=3,a=-19,b=5,c=-14,d=-14,kind="stable",amp=0,period=0,phase=0},{id=4,a=-59,b=-42,c=-12,d=-12,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=42,b=59,c=-12,d=-12,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-37,b=-13,c=10,d=10,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-19,b=5,c=20,d=20,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=18,b=40,c=14,d=14,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,0.0},{30,0.6182}},rivals={"Udre","Ulic","Vesp"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=90,regionId=15,node=3,index=73,name="Eclipse Steps",region="Violet Citadel",worldReference="campaign-world-final",crop={0.85,0.202},tone="B78AF4",material="violet obsidian",archetype="dynamic",mechanic="disappear",mechanicConfig={period=9.95,warning=1.1,wind=22.5,bounce=84,lavaLow=-43,lavaHigh=-9,shrinkMin=70,targetHP=2},segments={{id=1,a=-54,b=-14.0,c=-7,d=-6,kind="stable",amp=0,period=0,phase=0},{id=2,a=-4.0,b=54,c=-6,d=-7,kind="stable",amp=0,period=0,phase=0},{id=3,a=-21,b=3,c=-17,d=-17,kind="stable",amp=0,period=0,phase=0},{id=4,a=-62,b=-45,c=-15,d=-15,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=45,b=62,c=-15,d=-15,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-20,b=2,c=2,d=2,kind="disappear",amp=7,period=5.5,phase=0.0},{id=7,a=-25,b=-10,c=7,d=7,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=12,b=26,c=3,d=3,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-3.4},{30,-3.5862}},rivals={"UC28","OC32","Udre"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=91,regionId=15,node=4,index=74,name="Closing Ward",region="Violet Citadel",worldReference="campaign-world-final",crop={0.865,0.22},tone="B78AF4",material="violet obsidian",archetype="hazard",mechanic="shrink",mechanicConfig={period=10.45,warning=1.1,wind=23.5,bounce=84,lavaLow=-43,lavaHigh=-7,shrinkMin=70,targetHP=3},segments={{id=1,a=-48,b=-5.0,c=-4,d=-4,kind="stable",amp=0,period=0,phase=0},{id=2,a=1.0,b=48,c=-4,d=-4,kind="stable",amp=0,period=0,phase=0},{id=3,a=-14,b=10,c=-15,d=-15,kind="stable",amp=0,period=0,phase=0},{id=4,a=-56,b=-39,c=-13,d=-13,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=39,b=56,c=-13,d=-13,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-31,b=-11,c=9,d=9,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=11,b=33,c=11,d=11,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=-10,b=6,c=17,d=17,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-1.0},{30,-1.0}},rivals={"Ulic","HC22","UC28"},boss=false,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"},{mapId=92,regionId=15,node=5,index=75,name="Throne of Twilight",region="Violet Citadel",worldReference="campaign-world-final",crop={0.88,0.238},tone="B78AF4",material="violet obsidian",archetype="signature",mechanic="target",mechanicConfig={period=10.95,warning=1.1,wind=24.5,bounce=84,lavaLow=-43,lavaHigh=-10,shrinkMin=70,targetHP=4},segments={{id=1,a=-51,b=-9.0,c=-8,d=-7,kind="stable",amp=0,period=0,phase=0},{id=2,a=1.0,b=51,c=-7,d=-6,kind="stable",amp=0,period=0,phase=0},{id=3,a=-16,b=8,c=-18,d=-18,kind="stable",amp=0,period=0,phase=0},{id=4,a=-59,b=-42,c=-16,d=-16,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=42,b=59,c=-16,d=-16,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-16,b=8,c=3,d=3,kind="breakable",amp=11,period=6.0,phase=0.8999999999999999},{id=7,a=-33,b=-20,c=11,d=11,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=20,b=34,c=9,d=9,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-30,-4.5},{30,-3.42}},rivals={"OC32","Vesp","Ulic"},boss=true,qaStatus="PROTOTYPE",visualStatus="ATLAS_DERIVED_CANVAS_NOT_NATIVE_APPROVED"}}
local regionalRegions={{id=1,name="Crown Meadow",worldX=0.26,worldY=0.77,atlas="campaign-world-final",biome="green castle terrace and grasslands",material="gold-green limestone",tone="C5D777",neighbors={2},identityStatus="PROVISIONAL_DESIGN_FROM_ACTUAL_ATLAS"},{id=2,name="Rivergate March",worldX=0.16,worldY=0.68,atlas="campaign-world-final",biome="river chasm, waterfalls, small stone keeps",material="wet blue slate",tone="77C6D6",neighbors={1,3},identityStatus="PROVISIONAL_DESIGN_FROM_ACTUAL_ATLAS"},{id=3,name="Verdant Highlands",worldX=0.12,worldY=0.56,atlas="campaign-world-final",biome="green climbing ridges and wooded plateau",material="moss granite",tone="78B86D",neighbors={2,4},identityStatus="PROVISIONAL_DESIGN_FROM_ACTUAL_ATLAS"},{id=4,name="Blossom Cascades",worldX=0.21,worldY=0.42,atlas="campaign-world-final",biome="pink flowering cliffs and cascading falls",material="rose stone",tone="E7A9CF",neighbors={3,5},identityStatus="PROVISIONAL_DESIGN_FROM_ACTUAL_ATLAS"},{id=5,name="Glacial Lake",worldX=0.16,worldY=0.29,atlas="campaign-world-final",biome="icy blue basin below snowy ridges",material="blue ice",tone="A4DCEC",neighbors={4,6},identityStatus="PROVISIONAL_DESIGN_FROM_ACTUAL_ATLAS"},{id=6,name="Frostpeak Range",worldX=0.2,worldY=0.17,atlas="campaign-world-final",biome="snow peaks and frozen cliff faces",material="granite snow",tone="C7E4F5",neighbors={5,7},identityStatus="PROVISIONAL_DESIGN_FROM_ACTUAL_ATLAS"},{id=7,name="Skyreach Pass",worldX=0.3,worldY=0.24,atlas="campaign-world-final",biome="high connecting mountain saddle and sky bridges",material="wind-worn stone",tone="92CAE9",neighbors={6,8},identityStatus="PROVISIONAL_DESIGN_FROM_ACTUAL_ATLAS"},{id=8,name="Sunspire Dunes",worldX=0.39,worldY=0.235,atlas="campaign-world-final",biome="gold desert expanse, sunlit mesas",material="sandstone bronze",tone="F3CC7D",neighbors={7,9},identityStatus="PROVISIONAL_DESIGN_FROM_ACTUAL_ATLAS"},{id=9,name="Sandstone Ruins",worldX=0.44,worldY=0.405,atlas="campaign-world-final",biome="desert ruins and pyramid coastline",material="weathered ochre",tone="E4B16C",neighbors={8,10},identityStatus="PROVISIONAL_DESIGN_FROM_ACTUAL_ATLAS"},{id=10,name="Sapphire Oasis",worldX=0.5,worldY=0.64,atlas="campaign-world-final",biome="turquoise lagoon, greenery and desert transition",material="turquoise stone",tone="67D5CB",neighbors={9,11},identityStatus="PROVISIONAL_DESIGN_FROM_ACTUAL_ATLAS"},{id=11,name="Ignis Volcano",worldX=0.565,worldY=0.247,atlas="campaign-world-final",biome="fiery crater and glowing volcanic channels",material="obsidian ember",tone="F58E44",neighbors={10,12},identityStatus="PROVISIONAL_DESIGN_FROM_ACTUAL_ATLAS"},{id=12,name="Ashen Forge",worldX=0.68,worldY=0.46,atlas="campaign-world-final",biome="dark industrial volcanic mountains",material="forged black metal",tone="EEA75A",neighbors={11,13},identityStatus="PROVISIONAL_DESIGN_FROM_ACTUAL_ATLAS"},{id=13,name="Ember Coast",worldX=0.65,worldY=0.65,atlas="campaign-world-final",biome="dark volcanic coastal cliffs meeting ocean",material="black coastal basalt",tone="E48B61",neighbors={12,14},identityStatus="PROVISIONAL_DESIGN_FROM_ACTUAL_ATLAS"},{id=14,name="Skywatch Isles",worldX=0.93,worldY=0.53,atlas="campaign-world-final",biome="floating islands and violet coastal sky",material="pale aether stone",tone="B3A6F0",neighbors={13,15},identityStatus="PROVISIONAL_DESIGN_FROM_ACTUAL_ATLAS"},{id=15,name="Violet Citadel",worldX=0.85,worldY=0.22,atlas="campaign-world-final",biome="purple magic fortress and dramatic storm",material="violet obsidian",tone="B78AF4",neighbors={14},identityStatus="PROVISIONAL_DESIGN_FROM_ACTUAL_ATLAS"}}

-- Regional stage definitions appended without altering arena IDs 1–17.
local function freezeTree(v)
    for _,item in v do if type(item)=="table" then freezeTree(item) end end
    return table.freeze(v)
end
freezeTree(regionalDefinitions)
local pilotLayouts=freezeTree({[83]={id=83,segments={{id=1,a=-63,b=71,c=-6,d=-6,kind="stable",amp=0,period=0,phase=0},{id=2,a=-77,b=-63,c=-17,d=-6,kind="stable",amp=0,period=0,phase=0},{id=3,a=71,b=82,c=-6,d=-10,kind="stable",amp=0,period=0,phase=0},{id=4,a=-47,b=-27,c=10,d=10,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=23,b=47,c=22,d=22,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-88,b=-61,c=-35,d=-35,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=65,b=91,c=-16,d=-16,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-45,-3},{50,-3},{-12,-3},{18,-3}},viewHalfX=100,viewHalfY=56.25,blastX=132,blastDown=-68,blastUp=72,jumpCeiling=43,mechanic="skywatch"},[84]={id=84,segments={{id=1,a=-61,b=-27,c=-14,d=-14,kind="stable",amp=0,period=0,phase=0},{id=2,a=27,b=61,c=-10,d=-10,kind="stable",amp=0,period=0,phase=0},{id=3,a=-34,b=-8,c=13,d=13,kind="stable",amp=0,period=0,phase=0},{id=4,a=8,b=34,c=25,d=25,kind="stable",amp=0,period=0,phase=0},{id=5,a=-45,b=-26,c=38,d=38,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=26,b=45,c=50,d=50,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-10,b=10,c=59,d=59,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=-69,b=-51,c=-30,d=-30,kind="oneWay",amp=0,period=0,phase=0},{id=9,a=49,b=68,c=-27,d=-27,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-43,-11},{43,-7},{-21,16},{21,28}},viewHalfX=128,viewHalfY=72,blastX=160,blastDown=-68,blastUp=109,jumpCeiling=80,mechanic="skywatch"},[85]={id=85,segments={{id=1,a=-85,b=-37,c=5,d=5,kind="stable",amp=0,period=0,phase=0},{id=2,a=37,b=85,c=5,d=5,kind="stable",amp=0,period=0,phase=0},{id=3,a=-47,b=-21,c=-19,d=-19,kind="stable",amp=0,period=0,phase=0},{id=4,a=21,b=47,c=-19,d=-19,kind="stable",amp=0,period=0,phase=0},{id=5,a=-56,b=-29,c=28,d=28,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=29,b=56,c=28,d=28,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-96,b=-77,c=-29,d=-29,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=77,b=96,c=-29,d=-29,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-58,8},{58,8},{-33,-16},{33,-16}},viewHalfX=104,viewHalfY=58.5,blastX=136,blastDown=-68,blastUp=78,jumpCeiling=49,mechanic="skywatch"},[86]={id=86,segments={{id=1,a=-65,b=-26,c=-8,d=-8,kind="stable",amp=0,period=0,phase=0},{id=2,a=26,b=65,c=-8,d=-8,kind="stable",amp=0,period=0,phase=0},{id=3,a=-38,b=-7,c=15,d=15,kind="stable",amp=0,period=0,phase=0},{id=4,a=7,b=38,c=15,d=15,kind="stable",amp=0,period=0,phase=0},{id=5,a=-13,b=13,c=37,d=37,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-30,b=30,c=-26,d=-26,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-76,b=-60,c=-26,d=-26,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=59,b=76,c=-26,d=-26,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-47,-5},{47,-5},{-22,18},{22,18}},viewHalfX=96,viewHalfY=54,blastX=128,blastDown=-68,blastUp=87,jumpCeiling=58,mechanic="skywatch"},[87]={id=87,segments={{id=1,a=-88,b=-36,c=-4,d=-4,kind="stable",amp=0,period=0,phase=0},{id=2,a=36,b=88,c=-4,d=-4,kind="stable",amp=0,period=0,phase=0},{id=3,a=-36,b=-18,c=4,d=4,kind="lightPath",amp=0,period=0,phase=0},{id=4,a=-18,b=0,c=13,d=13,kind="lightPath",amp=0,period=0,phase=0},{id=5,a=0,b=18,c=13,d=13,kind="lightPath",amp=0,period=0,phase=0},{id=6,a=18,b=36,c=4,d=4,kind="lightPath",amp=0,period=0,phase=0},{id=7,a=-31,b=-11,c=-22,d=-22,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=11,b=31,c=-22,d=-22,kind="oneWay",amp=0,period=0,phase=0},{id=9,a=-98,b=-78,c=-30,d=-30,kind="oneWay",amp=0,period=0,phase=0},{id=10,a=77,b=98,c=-30,d=-30,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-65,-1},{65,-1},{-43,-1},{43,-1}},viewHalfX=108,viewHalfY=60.75,blastX=140,blastDown=-68,blastUp=65,jumpCeiling=36,mechanic="skywatch"},[88]={id=88,segments={{id=1,a=-76,b=76,c=-10,d=-10,kind="stable",amp=0,period=0,phase=0},{id=2,a=-42,b=-5,c=12,d=12,kind="stable",amp=0,period=0,phase=0},{id=3,a=5,b=42,c=12,d=12,kind="stable",amp=0,period=0,phase=0},{id=4,a=-60,b=-40,c=3,d=3,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=40,b=60,c=3,d=3,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-12,b=12,c=31,d=31,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-85,b=-66,c=-26,d=-26,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=66,b=85,c=-26,d=-26,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-53,-7},{53,-7},{-19,15},{19,15}},viewHalfX=96,viewHalfY=54,blastX=128,blastDown=-68,blastUp=81,jumpCeiling=52,mechanic="citadel"},[89]={id=89,segments={{id=1,a=-67,b=-28,c=4,d=4,kind="stable",amp=0,period=0,phase=0},{id=2,a=28,b=67,c=-3,d=-3,kind="stable",amp=0,period=0,phase=0},{id=3,a=-39,b=-9,c=24,d=24,kind="stable",amp=0,period=0,phase=0},{id=4,a=9,b=39,c=24,d=24,kind="stable",amp=0,period=0,phase=0},{id=5,a=-47,b=-27,c=42,d=42,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=27,b=47,c=42,d=42,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-11,b=11,c=55,d=55,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=-77,b=-60,c=-23,d=-23,kind="oneWay",amp=0,period=0,phase=0},{id=9,a=55,b=75,c=-23,d=-23,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-47,7},{44,0},{-24,27},{24,27}},viewHalfX=124,viewHalfY=69.75,blastX=156,blastDown=-68,blastUp=105,jumpCeiling=76,mechanic="citadel"},[90]={id=90,segments={{id=1,a=-74,b=-33,c=7,d=7,kind="stable",amp=0,period=0,phase=0},{id=2,a=33,b=74,c=7,d=7,kind="stable",amp=0,period=0,phase=0},{id=3,a=-46,b=-19,c=26,d=26,kind="stable",amp=0,period=0,phase=0},{id=4,a=19,b=46,c=26,d=26,kind="stable",amp=0,period=0,phase=0},{id=5,a=-33,b=33,c=4,d=4,kind="clockHand",amp=0,period=0,phase=0},{id=6,a=-26,b=26,c=-20,d=-20,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-86,b=-65,c=-25,d=-25,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=65,b=86,c=-25,d=-25,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-51,10},{51,10},{-33,29},{33,29}},viewHalfX=96,viewHalfY=54,blastX=128,blastDown=-68,blastUp=76,jumpCeiling=47,mechanic="citadel"},[91]={id=91,segments={{id=1,a=-88,b=88,c=-11,d=-11,kind="stable",amp=0,period=0,phase=0},{id=2,a=-58,b=-30,c=9,d=9,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=30,b=58,c=9,d=9,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-18,b=18,c=25,d=25,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=-98,b=-78,c=-30,d=-30,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=78,b=98,c=-30,d=-30,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-64,-8},{64,-8},{-24,-8},{24,-8}},viewHalfX=108,viewHalfY=60.75,blastX=140,blastDown=-68,blastUp=75,jumpCeiling=46,mechanic="citadel"},[92]={id=92,segments={{id=1,a=-84,b=-41,c=1,d=1,kind="stable",amp=0,period=0,phase=0},{id=2,a=41,b=84,c=1,d=1,kind="stable",amp=0,period=0,phase=0},{id=3,a=-42,b=-6,c=-19,d=-19,kind="stable",amp=0,period=0,phase=0},{id=4,a=6,b=42,c=-19,d=-19,kind="stable",amp=0,period=0,phase=0},{id=5,a=-36,b=-12,c=24,d=24,kind="stable",amp=0,period=0,phase=0},{id=6,a=12,b=36,c=24,d=24,kind="stable",amp=0,period=0,phase=0},{id=7,a=-41,b=41,c=9,d=9,kind="wardBridge",amp=0,period=0,phase=0},{id=8,a=-15,b=15,c=46,d=46,kind="oneWay",amp=0,period=0,phase=0},{id=9,a=-96,b=-76,c=-35,d=-35,kind="oneWay",amp=0,period=0,phase=0},{id=10,a=76,b=96,c=-35,d=-35,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-63,4},{63,4},{-27,-16},{27,-16}},viewHalfX=108,viewHalfY=60.75,blastX=140,blastDown=-68,blastUp=96,jumpCeiling=67,mechanic="citadel"},[68]={id=68,segments={{id=1,a=-53,b=53,c=-5,d=-5,kind="stable",amp=0,period=0,phase=0},{id=2,a=-66,b=-53,c=-20,d=-5,kind="stable",amp=0,period=0,phase=0},{id=3,a=53,b=68,c=-5,d=-18,kind="stable",amp=0,period=0,phase=0},{id=4,a=-47,b=-23,c=14,d=14,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=24,b=49,c=11,d=11,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-72,b=-55,c=-29,d=-29,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=16,b=32,c=-24,d=-24,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-39,-2},{42,-2},{-16,-2},{16,-2}},viewHalfX=80,viewHalfY=45,blastX=112,blastDown=-68,blastUp=65,jumpCeiling=36,mechanic="ignis"},[69]={id=69,segments={{id=1,a=-58,b=-28,c=-5,d=-5,kind="stable",amp=0,period=0,phase=0},{id=2,a=28,b=59,c=-1,d=-1,kind="stable",amp=0,period=0,phase=0},{id=3,a=-33,b=-10,c=12,d=12,kind="stable",amp=0,period=0,phase=0},{id=4,a=10,b=33,c=24,d=24,kind="stable",amp=0,period=0,phase=0},{id=5,a=-39,b=-22,c=40,d=40,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=22,b=39,c=44,d=44,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-10,b=11,c=55,d=55,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=-67,b=-50,c=-24,d=-24,kind="oneWay",amp=0,period=0,phase=0},{id=9,a=47,b=68,c=-22,d=-22,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-43,-2},{44,2},{-21,15},{22,27}},viewHalfX=124,viewHalfY=69.75,blastX=156,blastDown=-68,blastUp=105,jumpCeiling=76,mechanic="ignis"},[70]={id=70,segments={{id=1,a=-78,b=-28,c=3,d=3,kind="stable",amp=0,period=0,phase=0},{id=2,a=28,b=78,c=3,d=3,kind="stable",amp=0,period=0,phase=0},{id=3,a=-48,b=-20,c=19,d=19,kind="stable",amp=0,period=0,phase=0},{id=4,a=20,b=48,c=19,d=19,kind="stable",amp=0,period=0,phase=0},{id=5,a=-20,b=20,c=-12,d=-12,kind="plug",amp=0,period=0,phase=0},{id=6,a=-14,b=14,c=36,d=36,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-88,b=-69,c=-25,d=-25,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=66,b=87,c=-25,d=-25,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-55,6},{55,6},{-35,22},{35,22}},viewHalfX=96,viewHalfY=54,blastX=128,blastDown=-68,blastUp=86,jumpCeiling=57,mechanic="ignis"},[72]={id=72,segments={{id=1,a=-75,b=-29,c=-9,d=-9,kind="stable",amp=0,period=0,phase=0},{id=2,a=29,b=75,c=-9,d=-9,kind="stable",amp=0,period=0,phase=0},{id=3,a=-33,b=33,c=10,d=10,kind="stable",amp=0,period=0,phase=0},{id=4,a=-50,b=-29,c=27,d=27,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=29,b=50,c=27,d=27,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-13,b=13,c=-20,d=-20,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-82,b=-64,c=-29,d=-29,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=62,b=83,c=-29,d=-29,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-51,-6},{51,-6},{-19,13},{19,13}},viewHalfX=92,viewHalfY=51.75,blastX=124,blastDown=-68,blastUp=77,jumpCeiling=48,mechanic="ignis"},[73]={id=73,segments={{id=1,a=-91,b=-39,c=-10,d=-10,kind="stable",amp=0,period=0,phase=0},{id=2,a=-39,b=39,c=-10,d=-10,kind="stable",amp=0,period=0,phase=0},{id=3,a=39,b=91,c=-10,d=-10,kind="stable",amp=0,period=0,phase=0},{id=4,a=-71,b=-45,c=9,d=9,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=-12,b=13,c=19,d=19,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=45,b=71,c=5,d=5,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-99,b=-79,c=-27,d=-27,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=76,b=99,c=-28,d=-28,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-67,-7},{67,-7},{-24,-7},{24,-7}},viewHalfX=108,viewHalfY=60.75,blastX=140,blastDown=-68,blastUp=69,jumpCeiling=40,mechanic="ashen"},[74]={id=74,segments={{id=1,a=-69,b=-26,c=5,d=5,kind="stable",amp=0,period=0,phase=0},{id=2,a=26,b=69,c=5,d=5,kind="stable",amp=0,period=0,phase=0},{id=3,a=-27,b=27,c=-18,d=-18,kind="stable",amp=0,period=0,phase=0},{id=4,a=-38,b=-12,c=23,d=23,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=12,b=38,c=23,d=23,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-10,b=10,c=40,d=40,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-80,b=-63,c=-16,d=-16,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=61,b=82,c=-16,d=-16,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-48,8},{48,8},{-20,-15},{20,-15}},viewHalfX=96,viewHalfY=54,blastX=128,blastDown=-68,blastUp=90,jumpCeiling=61,mechanic="ashen"},[75]={id=75,segments={{id=1,a=-86,b=-36,c=-4,d=-4,kind="stable",amp=0,period=0,phase=0},{id=2,a=36,b=86,c=-4,d=-4,kind="stable",amp=0,period=0,phase=0},{id=3,a=-43,b=43,c=-18,d=-18,kind="stable",amp=0,period=0,phase=0},{id=4,a=-27,b=-6,c=10,d=10,kind="cargo",amp=0,period=0,phase=0},{id=5,a=6,b=27,c=10,d=10,kind="cargo",amp=0,period=0,phase=0},{id=6,a=-16,b=16,c=29,d=29,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-97,b=-77,c=-27,d=-27,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=74,b=96,c=-27,d=-27,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-60,-1},{60,-1},{-24,-15},{24,-15}},viewHalfX=108,viewHalfY=60.75,blastX=140,blastDown=-68,blastUp=79,jumpCeiling=50,mechanic="ashen"},[76]={id=76,segments={{id=1,a=-65,b=-23,c=16,d=16,kind="stable",amp=0,period=0,phase=0},{id=2,a=23,b=65,c=16,d=16,kind="stable",amp=0,period=0,phase=0},{id=3,a=-34,b=-3,c=-16,d=-16,kind="stable",amp=0,period=0,phase=0},{id=4,a=3,b=34,c=-16,d=-16,kind="stable",amp=0,period=0,phase=0},{id=5,a=-45,b=-24,c=0,d=0,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=24,b=45,c=0,d=0,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-15,b=15,c=33,d=33,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=-75,b=-59,c=-3,d=-3,kind="oneWay",amp=0,period=0,phase=0},{id=9,a=59,b=75,c=-3,d=-3,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-44,19},{44,19},{-32,3},{32,3}},viewHalfX=88,viewHalfY=49.5,blastX=120,blastDown=-68,blastUp=83,jumpCeiling=54,mechanic="ashen"},[77]={id=77,segments={{id=1,a=-77,b=77,c=-12,d=-12,kind="stable",amp=0,period=0,phase=0},{id=2,a=-40,b=-7,c=9,d=9,kind="stable",amp=0,period=0,phase=0},{id=3,a=7,b=40,c=9,d=9,kind="stable",amp=0,period=0,phase=0},{id=4,a=-19,b=19,c=32,d=32,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=-65,b=-47,c=17,d=17,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=47,b=65,c=17,d=17,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-86,b=-68,c=-27,d=-27,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=58,b=80,c=-27,d=-27,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-57,-9},{57,-9},{-21,12},{21,12}},viewHalfX=96,viewHalfY=54,blastX=128,blastDown=-68,blastUp=82,jumpCeiling=53,mechanic="ashen"},[78]={id=78,segments={{id=1,a=-66,b=70,c=-2,d=-2,kind="stable",amp=0,period=0,phase=0},{id=2,a=-55,b=-27,c=-20,d=-20,kind="surfShelf",amp=0,period=0,phase=0},{id=3,a=21,b=56,c=-20,d=-20,kind="surfShelf",amp=0,period=0,phase=0},{id=4,a=-9,b=9,c=15,d=15,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=-76,b=-58,c=-28,d=-28,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=58,b=77,c=-28,d=-28,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-45,1},{50,1},{-16,1},{18,1}},viewHalfX=88,viewHalfY=49.5,blastX=120,blastDown=-68,blastUp=65,jumpCeiling=36,mechanic="ember"},[79]={id=79,segments={{id=1,a=-62,b=-38,c=-17,d=-17,kind="stable",amp=0,period=0,phase=0},{id=2,a=-38,b=-13,c=-9,d=-1,kind="stable",amp=0,period=0,phase=0},{id=3,a=-13,b=13,c=-1,d=7,kind="stable",amp=0,period=0,phase=0},{id=4,a=13,b=39,c=7,d=15,kind="stable",amp=0,period=0,phase=0},{id=5,a=39,b=63,c=15,d=15,kind="stable",amp=0,period=0,phase=0},{id=6,a=-37,b=-19,c=20,d=20,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=24,b=42,c=33,d=33,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=-76,b=-56,c=-30,d=-30,kind="oneWay",amp=0,period=0,phase=0},{id=9,a=2,b=23,c=-23,d=-23,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-47,-14},{45,18},{-15,1.36},{16,10.9231}},viewHalfX=88,viewHalfY=49.5,blastX=120,blastDown=-68,blastUp=83,jumpCeiling=54,mechanic="ember"},[80]={id=80,segments={{id=1,a=-79,b=-22,c=3,d=3,kind="stable",amp=0,period=0,phase=0},{id=2,a=22,b=75,c=9,d=9,kind="stable",amp=0,period=0,phase=0},{id=3,a=-23,b=23,c=-9,d=-9,kind="wakeBridge",amp=0,period=0,phase=0},{id=4,a=-32,b=32,c=26,d=26,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=-86,b=-68,c=-24,d=-24,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=65,b=85,c=-21,d=-21,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-55,6},{50,12},{-34,6},{29,12}},viewHalfX=96,viewHalfY=54,blastX=128,blastDown=-68,blastUp=76,jumpCeiling=47,mechanic="ember"},[81]={id=81,segments={{id=1,a=-66,b=73,c=-13,d=-13,kind="stable",amp=0,period=0,phase=0},{id=2,a=-38,b=-8,c=8,d=8,kind="stable",amp=0,period=0,phase=0},{id=3,a=8,b=38,c=8,d=8,kind="stable",amp=0,period=0,phase=0},{id=4,a=-13,b=14,c=26,d=26,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=-76,b=-59,c=-29,d=-29,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=29,b=53,c=-29,d=-29,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-46,-10},{52,-10},{-20,11},{21,11}},viewHalfX=84,viewHalfY=47.25,blastX=116,blastDown=-68,blastUp=76,jumpCeiling=47,mechanic="ember"},[82]={id=82,segments={{id=1,a=-74,b=-36,c=6,d=6,kind="stable",amp=0,period=0,phase=0},{id=2,a=36,b=74,c=6,d=6,kind="stable",amp=0,period=0,phase=0},{id=3,a=-30,b=30,c=-10,d=-10,kind="stable",amp=0,period=0,phase=0},{id=4,a=-36,b=-6,c=6,d=6,kind="strain",amp=0,period=0,phase=0},{id=5,a=6,b=36,c=6,d=6,kind="strain",amp=0,period=0,phase=0},{id=6,a=-18,b=18,c=25,d=25,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-86,b=-67,c=-21,d=-21,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=67,b=86,c=-21,d=-21,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-56,9},{56,9},{-19,-7},{19,-7}},viewHalfX=96,viewHalfY=54,blastX=128,blastDown=-68,blastUp=75,jumpCeiling=46,mechanic="ember"},[63]={id=63,segments={{id=1,a=-51,b=-12,c=-5,d=-5,kind="stable",amp=0,period=0,phase=0},{id=2,a=12,b=51,c=-5,d=-5,kind="stable",amp=0,period=0,phase=0},{id=3,a=-12,b=12,c=-10,d=-10,kind="pontoon",amp=0,period=0,phase=0},{id=4,a=-19,b=19,c=11,d=11,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=-60,b=-42,c=-21,d=-21,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=42,b=60,c=-21,d=-21,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-35,-2},{35,-2},{-18,-2},{18,-2}},viewHalfX=80,viewHalfY=45,blastX=112,blastDown=-68,blastUp=65,jumpCeiling=36,mechanic="oasis"},[64]={id=64,segments={{id=1,a=-65,b=-30,c=3,d=3,kind="stable",amp=0,period=0,phase=0},{id=2,a=30,b=65,c=9,d=9,kind="stable",amp=0,period=0,phase=0},{id=3,a=-42,b=-11,c=-13,d=-13,kind="stable",amp=0,period=0,phase=0},{id=4,a=11,b=42,c=-13,d=-13,kind="stable",amp=0,period=0,phase=0},{id=5,a=-30,b=30,c=20,d=20,kind="rope",amp=0,period=0,phase=0},{id=6,a=-51,b=-31,c=30,d=30,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=31,b=51,c=37,d=37,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=-74,b=-56,c=-28,d=-28,kind="oneWay",amp=0,period=0,phase=0},{id=9,a=56,b=74,c=-28,d=-28,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-48,6},{47,12},{-28,-10},{24,-10}},viewHalfX=96,viewHalfY=54,blastX=128,blastDown=-68,blastUp=87,jumpCeiling=58,mechanic="oasis"},[65]={id=65,segments={{id=1,a=-72,b=-25,c=-5,d=-5,kind="stable",amp=0,period=0,phase=0},{id=2,a=25,b=72,c=-5,d=-5,kind="stable",amp=0,period=0,phase=0},{id=3,a=-44,b=-18,c=16,d=16,kind="stable",amp=0,period=0,phase=0},{id=4,a=18,b=44,c=16,d=16,kind="stable",amp=0,period=0,phase=0},{id=5,a=-12,b=12,c=5,d=5,kind="wheel",amp=0,period=0,phase=0},{id=6,a=-12,b=12,c=35,d=35,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-80,b=-64,c=-24,d=-24,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=64,b=80,c=-24,d=-24,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-50,-2},{50,-2},{-32,19},{32,19}},viewHalfX=88,viewHalfY=49.5,blastX=120,blastDown=-68,blastUp=85,jumpCeiling=56,mechanic="oasis"},[66]={id=66,segments={{id=1,a=-78,b=-24,c=-10,d=-10,kind="stable",amp=0,period=0,phase=0},{id=2,a=24,b=76,c=5,d=5,kind="stable",amp=0,period=0,phase=0},{id=3,a=-24,b=24,c=-10,d=5,kind="sailDeck",amp=0,period=0,phase=0},{id=4,a=-40,b=40,c=-25,d=-25,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=-58,b=-28,c=11,d=11,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=36,b=57,c=23,d=23,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-85,b=-67,c=-28,d=-28,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=58,b=78,c=-18,d=-18,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-53,-7},{52,8},{-32,-7},{31,8}},viewHalfX=96,viewHalfY=54,blastX=128,blastDown=-68,blastUp=73,jumpCeiling=44,mechanic="oasis"},[67]={id=67,segments={{id=1,a=-66,b=-24,c=4,d=4,kind="stable",amp=0,period=0,phase=0},{id=2,a=24,b=66,c=8,d=8,kind="stable",amp=0,period=0,phase=0},{id=3,a=-45,b=-13,c=-17,d=-17,kind="stable",amp=0,period=0,phase=0},{id=4,a=13,b=45,c=-17,d=-17,kind="stable",amp=0,period=0,phase=0},{id=5,a=-13,b=13,c=-5,d=-5,kind="tide",amp=0,period=0,phase=0},{id=6,a=-21,b=21,c=25,d=25,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-72,b=-52,c=-31,d=-31,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=52,b=72,c=-30,d=-30,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-48,7},{43,11},{-28,-14},{28,-14}},viewHalfX=80,viewHalfY=45,blastX=112,blastDown=-68,blastUp=75,jumpCeiling=46,mechanic="oasis"},[58]={id=58,segments={{id=1,a=-69,b=-19,c=-18,d=-4,kind="stable",amp=0,period=0,phase=0},{id=2,a=-19,b=21,c=-4,d=0,kind="stable",amp=0,period=0,phase=0},{id=3,a=21,b=66,c=0,d=3,kind="stable",amp=0,period=0,phase=0},{id=4,a=-49,b=-24,c=15,d=15,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=25,b=45,c=20,d=20,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-78,b=-59,c=-31,d=-31,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=13,b=34,c=-19,d=-19,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-49,-9.4},{47,4.73333},{-18,-0.9},{17,2.6}},viewHalfX=88,viewHalfY=49.5,blastX=120,blastDown=-68,blastUp=70,jumpCeiling=41,mechanic="sandstone"},[59]={id=59,segments={{id=1,a=-55,b=-23,c=-9,d=-9,kind="stable",amp=0,period=0,phase=0},{id=2,a=23,b=55,c=-9,d=-9,kind="stable",amp=0,period=0,phase=0},{id=3,a=-26,b=26,c=11,d=11,kind="stable",amp=0,period=0,phase=0},{id=4,a=-37,b=-18,c=29,d=29,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=18,b=37,c=29,d=29,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-66,b=-48,c=-26,d=-26,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=45,b=64,c=-26,d=-26,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-39,-6},{39,-6},{-14,14},{14,14}},viewHalfX=80,viewHalfY=45,blastX=112,blastDown=-68,blastUp=79,jumpCeiling=50,mechanic="sandstone"},[60]={id=60,segments={{id=1,a=-76,b=-31,c=1,d=1,kind="stable",amp=0,period=0,phase=0},{id=2,a=31,b=76,c=-5,d=-5,kind="stable",amp=0,period=0,phase=0},{id=3,a=-49,b=-17,c=17,d=17,kind="stable",amp=0,period=0,phase=0},{id=4,a=17,b=49,c=20,d=20,kind="stable",amp=0,period=0,phase=0},{id=5,a=-16,b=16,c=-7,d=-7,kind="lift",amp=0,period=0,phase=0},{id=6,a=-29,b=-9,c=37,d=37,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=9,b=29,c=40,d=40,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=-83,b=-62,c=-24,d=-24,kind="oneWay",amp=0,period=0,phase=0},{id=9,a=59,b=82,c=-27,d=-27,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-54,4},{55,-2},{-34,20},{34,23}},viewHalfX=96,viewHalfY=54,blastX=128,blastDown=-68,blastUp=90,jumpCeiling=61,mechanic="sandstone"},[61]={id=61,segments={{id=1,a=-68,b=-24,c=-8,d=-8,kind="stable",amp=0,period=0,phase=0},{id=2,a=-24,b=24,c=-8,d=-8,kind="stable",amp=0,period=0,phase=0},{id=3,a=24,b=68,c=-8,d=-8,kind="stable",amp=0,period=0,phase=0},{id=4,a=-52,b=-31,c=12,d=12,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=-11,b=11,c=23,d=23,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=30,b=52,c=12,d=12,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-78,b=-60,c=-27,d=-27,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=8,b=25,c=-23,d=-23,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-48,-5},{49,-5},{-18,-5},{18,-5}},viewHalfX=88,viewHalfY=49.5,blastX=120,blastDown=-68,blastUp=73,jumpCeiling=44,mechanic="sandstone"},[62]={id=62,segments={{id=1,a=-73,b=-43,c=-16,d=-16,kind="stable",amp=0,period=0,phase=0},{id=2,a=-43,b=-21,c=-16,d=1,kind="stable",amp=0,period=0,phase=0},{id=3,a=-21,b=21,c=1,d=1,kind="stable",amp=0,period=0,phase=0},{id=4,a=21,b=43,c=1,d=-16,kind="stable",amp=0,period=0,phase=0},{id=5,a=43,b=73,c=-16,d=-16,kind="stable",amp=0,period=0,phase=0},{id=6,a=-39,b=-22,c=9,d=9,kind="flipper",amp=0,period=0,phase=0},{id=7,a=22,b=39,c=9,d=9,kind="flipper",amp=0,period=0,phase=0},{id=8,a=-14,b=14,c=30,d=30,kind="oneWay",amp=0,period=0,phase=0},{id=9,a=-82,b=-66,c=-31,d=-31,kind="oneWay",amp=0,period=0,phase=0},{id=10,a=66,b=82,c=-31,d=-31,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-54,-13},{54,-13},{-21,4},{21,4}},viewHalfX=92,viewHalfY=51.75,blastX=124,blastDown=-68,blastUp=80,jumpCeiling=51,mechanic="sandstone"},[53]={id=53,segments={{id=1,a=-76,b=71,c=-12,d=-12,kind="stable",amp=0,period=0,phase=0},{id=2,a=-60,b=-35,c=10,d=10,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=31,b=55,c=1,d=1,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-84,b=-65,c=-27,d=-27,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=36,b=60,c=-30,d=-30,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-54,-9},{48,-9},{-18,-9},{17,-9}},viewHalfX=92,viewHalfY=51.75,blastX=124,blastDown=-68,blastUp=65,jumpCeiling=36,mechanic="sunspire"},[54]={id=54,segments={{id=1,a=-70,b=-32,c=-10,d=-10,kind="stable",amp=0,period=0,phase=0},{id=2,a=32,b=70,c=-10,d=-10,kind="stable",amp=0,period=0,phase=0},{id=3,a=-41,b=-8,c=8,d=8,kind="stable",amp=0,period=0,phase=0},{id=4,a=8,b=41,c=8,d=8,kind="stable",amp=0,period=0,phase=0},{id=5,a=-49,b=-28,c=25,d=25,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=28,b=49,c=25,d=25,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-15,b=15,c=41,d=41,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=-80,b=-61,c=-26,d=-26,kind="oneWay",amp=0,period=0,phase=0},{id=9,a=59,b=80,c=-26,d=-26,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-52,-7},{52,-7},{-23,11},{24,11}},viewHalfX=100,viewHalfY=56.25,blastX=132,blastDown=-68,blastUp=91,jumpCeiling=62,mechanic="sunspire"},[55]={id=55,segments={{id=1,a=-68,b=-25,c=3,d=3,kind="stable",amp=0,period=0,phase=0},{id=2,a=25,b=68,c=3,d=3,kind="stable",amp=0,period=0,phase=0},{id=3,a=-42,b=42,c=-19,d=-19,kind="stable",amp=0,period=0,phase=0},{id=4,a=-51,b=-31,c=17,d=17,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=31,b=51,c=17,d=17,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-81,b=-62,c=-19,d=-19,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=56,b=72,c=-26,d=-26,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-49,6},{49,6},{-23,-16},{22,-16}},viewHalfX=92,viewHalfY=51.75,blastX=124,blastDown=-68,blastUp=67,jumpCeiling=38,mechanic="sunspire"},[56]={id=56,segments={{id=1,a=-77,b=77,c=-11,d=-11,kind="stable",amp=0,period=0,phase=0},{id=2,a=-43,b=-4,c=13,d=13,kind="stable",amp=0,period=0,phase=0},{id=3,a=4,b=43,c=20,d=20,kind="stable",amp=0,period=0,phase=0},{id=4,a=-65,b=-49,c=3,d=3,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=45,b=62,c=8,d=8,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-85,b=-69,c=-26,d=-26,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=62,b=82,c=-24,d=-24,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-56,-8},{56,-8},{-18,16},{19,23}},viewHalfX=96,viewHalfY=54,blastX=128,blastDown=-68,blastUp=70,jumpCeiling=41,mechanic="sunspire"},[57]={id=57,segments={{id=1,a=-81,b=-34,c=-15,d=-15,kind="stable",amp=0,period=0,phase=0},{id=2,a=34,b=81,c=-15,d=-15,kind="stable",amp=0,period=0,phase=0},{id=3,a=-40,b=40,c=0,d=0,kind="stable",amp=0,period=0,phase=0},{id=4,a=-36,b=-17,c=19,d=19,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=17,b=36,c=19,d=19,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-10,b=10,c=34,d=34,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-89,b=-72,c=-31,d=-31,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=62,b=82,c=-31,d=-31,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-60,-12},{60,-12},{-21,3},{21,3}},viewHalfX=100,viewHalfY=56.25,blastX=132,blastDown=-68,blastUp=84,jumpCeiling=55,mechanic="sunspire"},[48]={id=48,segments={{id=1,a=-74,b=72,c=-15,d=-15,kind="stable",amp=0,period=0,phase=0},{id=2,a=-45,b=-9,c=0,d=7,kind="stable",amp=0,period=0,phase=0},{id=3,a=-9,b=38,c=7,d=21,kind="stable",amp=0,period=0,phase=0},{id=4,a=38,b=58,c=21,d=21,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=-65,b=-48,c=10,d=10,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-83,b=-64,c=-30,d=-30,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=19,b=41,c=-30,d=-30,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-51,-12},{56,-12},{-22,7.47222},{21,18.9362}},viewHalfX=92,viewHalfY=51.75,blastX=124,blastDown=-68,blastUp=71,jumpCeiling=42,mechanic="skyreach"},[49]={id=49,segments={{id=1,a=-67,b=-33,c=15,d=15,kind="stable",amp=0,period=0,phase=0},{id=2,a=33,b=67,c=-5,d=-5,kind="stable",amp=0,period=0,phase=0},{id=3,a=-38,b=-12,c=0,d=0,kind="stable",amp=0,period=0,phase=0},{id=4,a=12,b=38,c=16,d=16,kind="stable",amp=0,period=0,phase=0},{id=5,a=-46,b=-27,c=34,d=34,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=25,b=44,c=39,d=39,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-8,b=9,c=52,d=52,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=-77,b=-57,c=-13,d=-13,kind="oneWay",amp=0,period=0,phase=0},{id=9,a=51,b=74,c=-24,d=-24,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-51,18},{47,-2},{-25,3},{24,19}},viewHalfX=116,viewHalfY=65.25,blastX=148,blastDown=-68,blastUp=102,jumpCeiling=73,mechanic="skyreach"},[50]={id=50,segments={{id=1,a=-84,b=-34,c=4,d=4,kind="stable",amp=0,period=0,phase=0},{id=2,a=34,b=84,c=4,d=4,kind="stable",amp=0,period=0,phase=0},{id=3,a=-48,b=-24,c=-18,d=-18,kind="stable",amp=0,period=0,phase=0},{id=4,a=24,b=48,c=-18,d=-18,kind="stable",amp=0,period=0,phase=0},{id=5,a=-16,b=16,c=4,d=4,kind="cable",amp=0,period=0,phase=0},{id=6,a=-44,b=-22,c=21,d=21,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=22,b=44,c=21,d=21,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=-92,b=-76,c=-22,d=-22,kind="oneWay",amp=0,period=0,phase=0},{id=9,a=75,b=92,c=-22,d=-22,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-58,7},{58,7},{-36,-15},{36,-15}},viewHalfX=100,viewHalfY=56.25,blastX=132,blastDown=-68,blastUp=71,jumpCeiling=42,mechanic="skyreach"},[51]={id=51,segments={{id=1,a=-75,b=64,c=-11,d=-11,kind="stable",amp=0,period=0,phase=0},{id=2,a=-43,b=-9,c=9,d=9,kind="stable",amp=0,period=0,phase=0},{id=3,a=9,b=43,c=9,d=9,kind="stable",amp=0,period=0,phase=0},{id=4,a=-13,b=13,c=30,d=30,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=-85,b=-66,c=-28,d=-28,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=31,b=62,c=-24,d=-24,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-53,-8},{47,-8},{-25,12},{24,12}},viewHalfX=96,viewHalfY=54,blastX=128,blastDown=-68,blastUp=80,jumpCeiling=51,mechanic="skyreach"},[52]={id=52,segments={{id=1,a=-79,b=-38,c=5,d=5,kind="stable",amp=0,period=0,phase=0},{id=2,a=38,b=79,c=5,d=5,kind="stable",amp=0,period=0,phase=0},{id=3,a=-61,b=-25,c=24,d=24,kind="stable",amp=0,period=0,phase=0},{id=4,a=25,b=61,c=24,d=24,kind="stable",amp=0,period=0,phase=0},{id=5,a=-38,b=38,c=-1,d=-1,kind="pivotBlade",amp=0,period=0,phase=0},{id=6,a=-87,b=-69,c=-23,d=-23,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=69,b=87,c=-23,d=-23,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-56,8},{56,8},{-41,27},{41,27}},viewHalfX=96,viewHalfY=54,blastX=128,blastDown=-68,blastUp=74,jumpCeiling=45,mechanic="skyreach"},[43]={id=43,segments={{id=1,a=-67,b=-20,c=19,d=-13,kind="downhill",amp=0,period=0,phase=0},{id=2,a=-20,b=20,c=-13,d=-13,kind="stable",amp=0,period=0,phase=0},{id=3,a=20,b=72,c=-13,d=25,kind="rough",amp=0,period=0,phase=0},{id=4,a=-58,b=-40,c=28,d=28,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=35,b=59,c=37,d=37,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-77,b=-60,c=-10,d=-10,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=12,b=32,c=-29,d=-29,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-43,5.65957},{48,10.4615},{-15,-10},{16,-10}},viewHalfX=96,viewHalfY=54,blastX=128,blastDown=-68,blastUp=87,jumpCeiling=58,mechanic="frostpeak"},[44]={id=44,segments={{id=1,a=-72,b=-31,c=-11,d=-11,kind="stable",amp=0,period=0,phase=0},{id=2,a=31,b=72,c=-9,d=-9,kind="stable",amp=0,period=0,phase=0},{id=3,a=-40,b=1,c=8,d=8,kind="stable",amp=0,period=0,phase=0},{id=4,a=1,b=41,c=22,d=22,kind="stable",amp=0,period=0,phase=0},{id=5,a=-32,b=-5,c=35,d=35,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=12,b=37,c=47,d=47,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-85,b=-66,c=-27,d=-27,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=20,b=38,c=-23,d=-23,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-53,-8},{50,-6},{-20,11},{23,25}},viewHalfX=108,viewHalfY=60.75,blastX=140,blastDown=-68,blastUp=97,jumpCeiling=68,mechanic="frostpeak"},[45]={id=45,segments={{id=1,a=-61,b=-24,c=12,d=12,kind="stable",amp=0,period=0,phase=0},{id=2,a=24,b=62,c=16,d=16,kind="stable",amp=0,period=0,phase=0},{id=3,a=-30,b=30,c=-12,d=-12,kind="stable",amp=0,period=0,phase=0},{id=4,a=-42,b=-21,c=-2,d=-2,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=19,b=42,c=2,d=2,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-12,b=14,c=27,d=27,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-73,b=-54,c=-22,d=-22,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=51,b=73,c=-19,d=-19,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-42,15},{46,19},{-20,-9},{19,-9}},viewHalfX=84,viewHalfY=47.25,blastX=116,blastDown=-68,blastUp=77,jumpCeiling=48,mechanic="frostpeak"},[46]={id=46,segments={{id=1,a=-78,b=-36,c=-7,d=-7,kind="stable",amp=0,period=0,phase=0},{id=2,a=-36,b=34,c=-11,d=-11,kind="stable",amp=0,period=0,phase=0},{id=3,a=34,b=79,c=-3,d=-3,kind="stable",amp=0,period=0,phase=0},{id=4,a=-63,b=-47,c=11,d=11,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=-11,b=13,c=18,d=18,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=44,b=63,c=12,d=12,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-85,b=-67,c=-26,d=-26,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=57,b=79,c=-23,d=-23,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-55,-4},{56,0},{-20,-8},{18,-8}},viewHalfX=96,viewHalfY=54,blastX=128,blastDown=-68,blastUp=68,jumpCeiling=39,mechanic="frostpeak"},[47]={id=47,segments={{id=1,a=-65,b=-21,c=11,d=11,kind="stable",amp=0,period=0,phase=0},{id=2,a=21,b=65,c=11,d=11,kind="stable",amp=0,period=0,phase=0},{id=3,a=-32,b=32,c=-12,d=-12,kind="stable",amp=0,period=0,phase=0},{id=4,a=-41,b=-18,c=30,d=30,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=18,b=41,c=30,d=30,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-15,b=15,c=44,d=44,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-77,b=-58,c=-25,d=-25,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=14,b=31,c=-27,d=-27,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-46,14},{46,14},{-17,-9},{17,-9}},viewHalfX=100,viewHalfY=56.25,blastX=132,blastDown=-68,blastUp=94,jumpCeiling=65,mechanic="frostpeak"},[38]={id=38,segments={{id=1,a=-83,b=-46,c=-6,d=-6,kind="rough",amp=0,period=0,phase=0},{id=2,a=-46,b=46,c=-6,d=-6,kind="slick",amp=0,period=0,phase=0},{id=3,a=46,b=83,c=-6,d=-6,kind="rough",amp=0,period=0,phase=0},{id=4,a=-28,b=-13,c=8,d=8,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=28,b=46,c=11,d=11,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-87,b=-65,c=-25,d=-25,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=13,b=36,c=-23,d=-23,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-57,-3},{57,-3},{-19,-3},{19,-3}},viewHalfX=96,viewHalfY=54,blastX=128,blastDown=-68,blastUp=65,jumpCeiling=36,mechanic="glacial"},[39]={id=39,segments={{id=1,a=-51,b=51,c=-14,d=-14,kind="stable",amp=0,period=0,phase=0},{id=2,a=-38,b=-8,c=0,d=12,kind="slickSlope",amp=0,period=0,phase=0},{id=3,a=8,b=40,c=24,d=11,kind="slickSlope",amp=0,period=0,phase=0},{id=4,a=-25,b=-1,c=31,d=31,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=18,b=41,c=43,d=43,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-61,b=-43,c=-28,d=-28,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=8,b=27,c=-29,d=-29,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-37,-11},{39,-11},{-20,10.2},{19,22.5312}},viewHalfX=100,viewHalfY=56.25,blastX=132,blastDown=-68,blastUp=93,jumpCeiling=64,mechanic="glacial"},[40]={id=40,segments={{id=1,a=-65,b=-19,c=-1,d=-1,kind="stable",amp=0,period=0,phase=0},{id=2,a=19,b=68,c=-5,d=-5,kind="stable",amp=0,period=0,phase=0},{id=3,a=-15,b=-2,c=-13,d=-13,kind="floe",amp=0,period=0,phase=0},{id=4,a=2,b=16,c=-13,d=-13,kind="floe",amp=0,period=0,phase=0},{id=5,a=-18,b=18,c=13,d=13,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-49,b=-30,c=-22,d=-22,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=28,b=51,c=-24,d=-24,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-49,2},{51,-2},{-26,2},{28,-2}},viewHalfX=80,viewHalfY=45,blastX=112,blastDown=-68,blastUp=65,jumpCeiling=36,mechanic="glacial"},[41]={id=41,segments={{id=1,a=-74,b=74,c=-16,d=-16,kind="stable",amp=0,period=0,phase=0},{id=2,a=-64,b=-22,c=8,d=8,kind="stable",amp=0,period=0,phase=0},{id=3,a=22,b=64,c=8,d=8,kind="stable",amp=0,period=0,phase=0},{id=4,a=-14,b=14,c=25,d=25,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=-87,b=-67,c=-31,d=-31,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=66,b=86,c=-31,d=-31,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-54,-13},{57,-13},{-38,11},{38,11}},viewHalfX=96,viewHalfY=54,blastX=128,blastDown=-68,blastUp=75,jumpCeiling=46,mechanic="glacial"},[42]={id=42,segments={{id=1,a=-40,b=40,c=-5,d=-5,kind="stable",amp=0,period=0,phase=0},{id=2,a=-59,b=-40,c=-7,d=-5,kind="fracture",amp=0,period=0,phase=0},{id=3,a=40,b=59,c=-5,d=-7,kind="fracture",amp=0,period=0,phase=0},{id=4,a=-30,b=-13,c=10,d=10,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=13,b=30,c=10,d=10,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-67,b=-49,c=-20,d=-20,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=4,b=23,c=-22,d=-22,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-29,-2},{29,-2},{-13,-2},{13,-2}},viewHalfX=80,viewHalfY=45,blastX=112,blastDown=-68,blastUp=65,jumpCeiling=36,mechanic="glacial"},[33]={id=33,segments={{id=1,a=-70,b=-40,c=-18,d=-18,kind="stable",amp=0,period=0,phase=0},{id=2,a=-40,b=-14,c=-11,d=-4,kind="stable",amp=0,period=0,phase=0},{id=3,a=-14,b=14,c=-4,d=4,kind="stable",amp=0,period=0,phase=0},{id=4,a=14,b=40,c=4,d=12,kind="stable",amp=0,period=0,phase=0},{id=5,a=40,b=69,c=12,d=12,kind="stable",amp=0,period=0,phase=0},{id=6,a=-19,b=-1,c=20,d=20,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=28,b=46,c=31,d=31,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=-57,b=-34,c=-32,d=-32,kind="oneWay",amp=0,period=0,phase=0},{id=9,a=3,b=26,c=-17,d=-17,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-52,-15},{52,15},{-16,-1.53846},{17,7.92308}},viewHalfX=80,viewHalfY=45,blastX=112,blastDown=-68,blastUp=81,jumpCeiling=52,mechanic="blossom"},[34]={id=34,segments={{id=1,a=-70,b=70,c=-9,d=-9,kind="stable",amp=0,period=0,phase=0},{id=2,a=-63,b=-34,c=13,d=13,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=31,b=58,c=18,d=18,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-10,b=10,c=32,d=32,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=-78,b=-56,c=-27,d=-27,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=0,b=22,c=-24,d=-24,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-51,-6},{48,-6},{-17,-6},{17,-6}},viewHalfX=88,viewHalfY=49.5,blastX=120,blastDown=-68,blastUp=82,jumpCeiling=53,mechanic="blossom"},[35]={id=35,segments={{id=1,a=-64,b=-30,c=-3,d=-3,kind="stable",amp=0,period=0,phase=0},{id=2,a=29,b=65,c=5,d=5,kind="stable",amp=0,period=0,phase=0},{id=3,a=-31,b=-13,c=-17,d=-17,kind="stable",amp=0,period=0,phase=0},{id=4,a=13,b=31,c=-17,d=-17,kind="stable",amp=0,period=0,phase=0},{id=5,a=-12,b=12,c=-9,d=-9,kind="raft",amp=0,period=0,phase=0},{id=6,a=-39,b=1,c=19,d=19,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=1,b=39,c=19,d=19,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=-70,b=-52,c=-23,d=-23,kind="oneWay",amp=0,period=0,phase=0},{id=9,a=46,b=68,c=-20,d=-20,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-44,0},{46,8},{-23,-14},{22,-14}},viewHalfX=80,viewHalfY=45,blastX=112,blastDown=-68,blastUp=69,jumpCeiling=40,mechanic="blossom"},[36]={id=36,segments={{id=1,a=-61,b=61,c=-15,d=-15,kind="stable",amp=0,period=0,phase=0},{id=2,a=-48,b=-15,c=10,d=10,kind="stable",amp=0,period=0,phase=0},{id=3,a=16,b=49,c=5,d=5,kind="stable",amp=0,period=0,phase=0},{id=4,a=-14,b=14,c=28,d=28,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=-70,b=-51,c=-29,d=-29,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=20,b=41,c=-30,d=-30,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-43,-12},{41,-12},{-25,13},{26,8}},viewHalfX=80,viewHalfY=45,blastX=112,blastDown=-68,blastUp=78,jumpCeiling=49,mechanic="blossom"},[37]={id=37,segments={{id=1,a=-73,b=-27,c=8,d=8,kind="stable",amp=0,period=0,phase=0},{id=2,a=27,b=73,c=8,d=8,kind="stable",amp=0,period=0,phase=0},{id=3,a=-27,b=0,c=8,d=8,kind="chime",amp=0,period=0,phase=0},{id=4,a=0,b=27,c=8,d=8,kind="chime",amp=0,period=0,phase=0},{id=5,a=-36,b=-4,c=-13,d=-13,kind="stable",amp=0,period=0,phase=0},{id=6,a=4,b=36,c=-13,d=-13,kind="stable",amp=0,period=0,phase=0},{id=7,a=-51,b=-29,c=26,d=26,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=29,b=51,c=26,d=26,kind="oneWay",amp=0,period=0,phase=0},{id=9,a=-84,b=-64,c=-19,d=-19,kind="oneWay",amp=0,period=0,phase=0},{id=10,a=57,b=80,c=-19,d=-19,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-52,11},{52,11},{-20,-10},{20,-10}},viewHalfX=92,viewHalfY=51.75,blastX=124,blastDown=-68,blastUp=76,jumpCeiling=47,mechanic="blossom"},[28]={id=28,segments={{id=1,a=-60,b=60,c=-12,d=-12,kind="stable",amp=0,period=0,phase=0},{id=2,a=-38,b=-13,c=-4,d=9,kind="stable",amp=0,period=0,phase=0},{id=3,a=-13,b=13,c=9,d=9,kind="stable",amp=0,period=0,phase=0},{id=4,a=13,b=42,c=9,d=-5,kind="stable",amp=0,period=0,phase=0},{id=5,a=-49,b=-37,c=23,d=23,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-70,b=-49,c=-25,d=-25,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=23,b=44,c=-27,d=-27,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-44,-9},{46,-9},{-15,10.96},{15,11.0345}},viewHalfX=80,viewHalfY=45,blastX=112,blastDown=-68,blastUp=77,jumpCeiling=48,mechanic="verdant",plantControls={},patches={}},[29]={id=29,segments={{id=1,a=-49,b=49,c=-15,d=-15,kind="stable",amp=0,period=0,phase=0},{id=2,a=-29,b=1,c=2,d=2,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=6,b=31,c=13,d=13,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-48,b=-12,c=24,d=24,kind="leaf",amp=0,period=0,phase=0},{id=5,a=12,b=45,c=37,d=37,kind="leaf",amp=0,period=0,phase=0},{id=6,a=-16,b=11,c=50,d=50,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-56,b=-36,c=-29,d=-29,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=28,b=47,c=-24,d=-24,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-31,-12},{34,-12},{-7,5},{12,16}},viewHalfX=116,viewHalfY=65.25,blastX=148,blastDown=-68,blastUp=104,jumpCeiling=75,mechanic="verdant",plantControls={},patches={}},[30]={id=30,segments={{id=1,a=-67,b=-28,c=2,d=2,kind="stable",amp=0,period=0,phase=0},{id=2,a=29,b=72,c=-4,d=-4,kind="stable",amp=0,period=0,phase=0},{id=3,a=-29,b=-4,c=-16,d=-16,kind="stable",amp=0,period=0,phase=0},{id=4,a=4,b=29,c=-16,d=-16,kind="stable",amp=0,period=0,phase=0},{id=5,a=-29,b=29,c=12,d=12,kind="growth",amp=0,period=0,phase=0},{id=6,a=-48,b=-30,c=21,d=21,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=36,b=55,c=17,d=17,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=-77,b=-61,c=-23,d=-23,kind="oneWay",amp=0,period=0,phase=0},{id=9,a=-3,b=16,c=-31,d=-31,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-43,5},{47,-1},{-21,-13},{17,-13}},viewHalfX=88,viewHalfY=49.5,blastX=120,blastDown=-68,blastUp=75,jumpCeiling=46,mechanic="verdant",plantControls={{id=1,a=-5,b=5,c=12,d=24}},patches={}},[31]={id=31,segments={{id=1,a=-73,b=73,c=-16,d=-16,kind="stable",amp=0,period=0,phase=0},{id=2,a=-34,b=35,c=4,d=4,kind="stable",amp=0,period=0,phase=0},{id=3,a=-56,b=-36,c=18,d=18,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=37,b=59,c=14,d=14,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=-72,b=-51,c=-29,d=-29,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=48,b=77,c=-31,d=-31,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-51,-13},{53,-13},{-19,7},{17,7}},viewHalfX=88,viewHalfY=49.5,blastX=120,blastDown=-68,blastUp=72,jumpCeiling=43,mechanic="verdant",plantControls={{id=1,a=-28,b=-20,c=4,d=13},{id=2,a=18,b=26,c=4,d=13}},patches={{id=1,a=-38,b=-9,c=-16,d=-9},{id=2,a=9,b=38,c=-16,d=-9}}},[32]={id=32,segments={{id=1,a=-65,b=-22,c=2,d=2,kind="stable",amp=0,period=0,phase=0},{id=2,a=24,b=65,c=6,d=6,kind="stable",amp=0,period=0,phase=0},{id=3,a=-24,b=24,c=18,d=18,kind="stable",amp=0,period=0,phase=0},{id=4,a=-50,b=-28,c=30,d=30,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=29,b=50,c=34,d=34,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-15,b=9,c=-14,d=-14,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-72,b=-52,c=-17,d=-17,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=36,b=57,c=-15,d=-15,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-44,5},{44,9},{-18,21},{20,21}},viewHalfX=88,viewHalfY=49.5,blastX=120,blastDown=-68,blastUp=88,jumpCeiling=59,mechanic="verdant",plantControls={{id=1,a=-26,b=-19,c=18,d=31},{id=2,a=19,b=26,c=18,d=31}},patches={}},[23]={id=23,segments={{id=1,a=-71,b=-28,c=-4,d=-4,kind="stable",amp=0,period=0,phase=0},{id=2,a=35,b=77,c=3,d=3,kind="stable",amp=0,period=0,phase=0},{id=3,a=-38,b=43,c=-19,d=-19,kind="stable",amp=0,period=0,phase=0},{id=4,a=-13,b=12,c=13,d=13,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=-81,b=-57,c=-25,d=-25,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=51,b=70,c=-17,d=-17,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-47,-1},{54,6},{-19,-16},{21,-16}},viewHalfX=92,viewHalfY=51.75,blastX=124,blastDown=-68,blastUp=65,jumpCeiling=36,mechanic="water",channels={{a=-36,b=42,c=-19,d=-10,id=1}},controls={}},[24]={id=24,segments={{id=1,a=-73,b=-21,c=7,d=7,kind="stable",amp=0,period=0,phase=0},{id=2,a=21,b=66,c=7,d=7,kind="stable",amp=0,period=0,phase=0},{id=3,a=-60,b=-8,c=-16,d=-16,kind="stable",amp=0,period=0,phase=0},{id=4,a=8,b=55,c=-16,d=-16,kind="stable",amp=0,period=0,phase=0},{id=5,a=-18,b=18,c=24,d=24,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-75,b=-53,c=-32,d=-32,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=42,b=67,c=-28,d=-28,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-48,10},{39,10},{-23,-13},{23,-13}},viewHalfX=84,viewHalfY=47.25,blastX=116,blastDown=-68,blastUp=74,jumpCeiling=45,mechanic="water",channels={{a=-59,b=-8,c=-16,d=-8,id=1},{a=8,b=54,c=-16,d=-8,id=2}},controls={{x=0,y=28.5,id=1,r=4}}},[25]={id=25,segments={{id=1,a=-73,b=-31,c=-2,d=-2,kind="stable",amp=0,period=0,phase=0},{id=2,a=37,b=79,c=-8,d=-8,kind="stable",amp=0,period=0,phase=0},{id=3,a=-20,b=20,c=-13,d=-13,kind="stable",amp=0,period=0,phase=0},{id=4,a=-36,b=-15,c=8,d=8,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=19,b=43,c=-1,d=-1,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-42,b=-22,c=-31,d=-31,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=55,b=79,c=-25,d=-25,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-47,1},{56,-5},{-14,-10},{13,-10}},viewHalfX=88,viewHalfY=49.5,blastX=120,blastDown=-68,blastUp=65,jumpCeiling=36,mechanic="water",channels={{a=-65,b=70,c=-36,d=-20,id=1},{a=-20,b=20,c=-13,d=-6,id=2}},controls={}},[26]={id=26,segments={{id=1,a=-73,b=-27,c=11,d=11,kind="stable",amp=0,period=0,phase=0},{id=2,a=27,b=73,c=11,d=11,kind="stable",amp=0,period=0,phase=0},{id=3,a=-37,b=37,c=-24,d=-24,kind="stable",amp=0,period=0,phase=0},{id=4,a=-59,b=-36,c=-6,d=-6,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=36,b=59,c=-6,d=-6,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-15,b=15,c=31,d=31,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-84,b=-66,c=-15,d=-15,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=57,b=81,c=-9,d=-9,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-49,14},{49,14},{-19,-21},{19,-21}},viewHalfX=92,viewHalfY=51.75,blastX=124,blastDown=-68,blastUp=81,jumpCeiling=52,mechanic="water",channels={{a=-12,b=12,c=-24,d=42,id=1}},controls={}},[27]={id=27,segments={{id=1,a=-70,b=-25,c=11,d=11,kind="stable",amp=0,period=0,phase=0},{id=2,a=25,b=70,c=11,d=11,kind="stable",amp=0,period=0,phase=0},{id=3,a=-48,b=-4,c=-13,d=-13,kind="stable",amp=0,period=0,phase=0},{id=4,a=4,b=48,c=-13,d=-13,kind="stable",amp=0,period=0,phase=0},{id=5,a=-27,b=27,c=27,d=27,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-65,b=-43,c=-29,d=-29,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=45,b=64,c=-30,d=-30,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-46,14},{43,14},{-20,-10},{20,-10}},viewHalfX=80,viewHalfY=45,blastX=112,blastDown=-68,blastUp=77,jumpCeiling=48,mechanic="water",channels={{a=-47,b=-4,c=-13,d=-5,id=1},{a=4,b=47,c=-13,d=-5,id=2}},controls={{x=-44,y=16,id=1,r=4},{x=44,y=16,id=2,r=4}}},[18]={id=18,segments={{id=1,a=-76,b=64,c=-9,d=-9,kind="stable",amp=0,period=0,phase=0},{id=2,a=-62,b=-37,c=8,d=8,kind="oneWay",amp=0,period=0,phase=0},{id=3,a=26,b=49,c=1,d=1,kind="oneWay",amp=0,period=0,phase=0},{id=4,a=-86,b=-67,c=-26,d=-26,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=40,b=66,c=-22,d=-22,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-49,-6},{43,-6},{-17,-6},{14,-6}},viewHalfX=96,viewHalfY=54,blastX=128,blastDown=-68,blastUp=65,jumpCeiling=36,mechanic="stable"},[19]={id=19,segments={{id=1,a=-54,b=-24,c=-7,d=-7,kind="stable",amp=0,period=0,phase=0},{id=2,a=24,b=54,c=-7,d=-7,kind="stable",amp=0,period=0,phase=0},{id=3,a=-27,b=27,c=-14,d=-14,kind="stable",amp=0,period=0,phase=0},{id=4,a=-47,b=-28,c=11,d=11,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=32,b=48,c=17,d=17,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-33,b=-15,c=-28,d=-28,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=41,b=58,c=-23,d=-23,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-41,-4},{37,-4},{-12,-11},{13,-11}},viewHalfX=80,viewHalfY=45,blastX=112,blastDown=-68,blastUp=67,jumpCeiling=38,mechanic="stable",covers={{id=1,a=-21,b=-17,c=-14,d=2,hp=2,solid=false},{id=2,a=17,b=21,c=-14,d=2,hp=2,solid=false}}},[20]={id=20,segments={{id=1,a=-66,b=-28,c=10,d=10,kind="stable",amp=0,period=0,phase=0},{id=2,a=28,b=66,c=10,d=10,kind="stable",amp=0,period=0,phase=0},{id=3,a=-48,b=-10,c=-12,d=-12,kind="stable",amp=0,period=0,phase=0},{id=4,a=10,b=48,c=-12,d=-12,kind="stable",amp=0,period=0,phase=0},{id=5,a=-63,b=-45,c=31,d=31,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=42,b=60,c=26,d=26,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-17,b=17,c=2,d=2,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=-77,b=-57,c=-30,d=-30,kind="oneWay",amp=0,period=0,phase=0},{id=9,a=19,b=39,c=-29,d=-29,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-45,13},{45,13},{-25,-9},{25,-9}},viewHalfX=88,viewHalfY=49.5,blastX=120,blastDown=-68,blastUp=81,jumpCeiling=52,mechanic="stable"},[21]={id=21,segments={{id=1,a=-64,b=-23,c=-11,d=4,kind="stable",amp=0,period=0,phase=0},{id=2,a=-23,b=22,c=4,d=4,kind="stable",amp=0,period=0,phase=0},{id=3,a=22,b=49,c=4,d=4,kind="stable",amp=0,period=0,phase=0},{id=4,a=-15,b=18,c=19,d=19,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=54,b=74,c=-7,d=-7,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-70,b=-48,c=-26,d=-26,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=8,b=32,c=-22,d=-22,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-51,-3.2439},{36,7},{-17,7},{12,7}},viewHalfX=84,viewHalfY=47.25,blastX=116,blastDown=-68,blastUp=69,jumpCeiling=40,mechanic="stable"},[22]={id=22,segments={{id=1,a=-73,b=-34,c=-16,d=-4,kind="stable",amp=0,period=0,phase=0},{id=2,a=-34,b=34,c=-4,d=-4,kind="stable",amp=0,period=0,phase=0},{id=3,a=34,b=73,c=-4,d=-16,kind="stable",amp=0,period=0,phase=0},{id=4,a=-57,b=-40,c=10,d=10,kind="oneWay",amp=0,period=0,phase=0},{id=5,a=39,b=57,c=10,d=10,kind="oneWay",amp=0,period=0,phase=0},{id=6,a=-14,b=14,c=22,d=22,kind="oneWay",amp=0,period=0,phase=0},{id=7,a=-82,b=-58,c=-32,d=-32,kind="oneWay",amp=0,period=0,phase=0},{id=8,a=58,b=82,c=-32,d=-32,kind="oneWay",amp=0,period=0,phase=0}},spawns={{-56,-7.76923},{56,-7.76923},{-23,-1},{23,-1}},viewHalfX=92,viewHalfY=51.75,blastX=124,blastDown=-68,blastUp=72,jumpCeiling=43,mechanic="stable",covers={{id=1,a=-44,b=-37,c=-8,d=7,hp=3,solid=true},{id=2,a=37,b=44,c=-8,d=7,hp=3,solid=true}}}})
function Stage.layout(id,state)
    return state and state.v3 and pilotLayouts[id] or nil
end
function Stage.supportsV3(id) return pilotLayouts[id]~=nil end
freezeTree(regionalRegions)
Stage.trainingCount=17
Stage.regions=regionalRegions
function Stage.regional(id)
    if type(id)~="number" or id%1~=0 then return nil end
    return regionalDefinitions[id-17]
end
for _,d in regionalDefinitions do
    Stage.names[d.mapId]=d.name
    Stage.art[d.mapId]="RegionalAtlas"
end
function Stage.regionalNode(index)
    if type(index)~="number" or index%1~=0 then return nil end
    return regionalDefinitions[index]
end
local function regionalFrame(id,t,state)
    local d=assert(Stage.regional(id))
    local m=state or {}
    local v3=Stage.layout(id,state)
    local cfg=d.mechanicConfig
    local mechanic=v3 and v3.mechanic or d.mechanic
    local phase=t%cfg.period
    local warning=phase>=cfg.period-cfg.warning
    local segments,byID,ghosts={}, {}, {}
    for _,v in (v3 and v3.segments or d.segments) do
        local x,y=0,0
        local active=true
        local a,b,c,d=v.a,v.b,v.c,v.d
        local warn=false
        local age
        if v.kind=="lightPath" then
            local path={3,4,5,6,5,4}
            local phase=t%1.4
            local index=math.floor(t/1.4)%#path+1
            local current,next=path[index],path[index%#path+1]
            active=math.abs(v.id-current)<=1
            warn=active and phase>=1.08 and math.abs(v.id-next)>1
        elseif v.kind=="clockHand" then
            local phase=t%8
            local tilt=12*math.sin(t*2*math.pi/8)
            c,d=c+tilt,d-tilt
            warn=phase>=5.1 and phase<5.8
            active=phase<5.8
        elseif v.kind=="wardBridge" then
            local side=m.wardSide or 1
            c,d=if side==1 then 1 else 24,if side==1 then 24 else 1
            active=m.wardAt~=nil and t>=m.wardAt+1.8
            warn=m.wardAt~=nil and not active
        elseif v.kind=="plug" then
            local phase=t%10
            local rise=math.clamp((phase-2.5)/2,0,1)*(1-math.clamp((phase-6)/2.5,0,1))
            y=31*rise
            if rise>.98 then c,d=c+2*math.sin(t*1.5),d-2*math.sin(t*1.5) end
            warn=phase>=1.6 and phase<2.5
        elseif v.kind=="cargo" then x=m.cargoX or 0
        elseif v.kind=="surfShelf" then
            local phase=t%9
            warn=phase>=2 and phase<3
            active=phase<3 or phase>=6.3
        elseif v.kind=="wakeBridge" then
            local phase=t%9
            local u=math.clamp((phase-3.1)/2.6,0,1)
            if phase>=3.1 and phase<5.7 then
                local tilt=6*math.sin(u*math.pi*3)*(1-u)
                c,d=c+tilt,d-tilt
            end
            warn=phase>=2 and phase<3.1
        elseif v.kind=="strain" then
            local at=m.strainAt and m.strainAt[v.id]
            warn=at~=nil and t<at+1.1
            active=not at or warn
        elseif v.kind=="rope" then
            -- Six collision segments share one authored continuous rope.
            -- Fixed endpoints and a smooth parabola avoid an invisible gap.
            local sag=m.ropeSag or 0
            for i=1,6 do
                local u,w=(i-1)/6,i/6
                local row={id=v.id*100+i,surface=v.id,a=a+(b-a)*u,b=a+(b-a)*w,
                    c=c-sag*4*u*(1-u),d=d-sag*4*w*(1-w),stable=false,oneWay=true,moving=true,mechanic="rope",gravity=1,jumpCeiling=v3 and v3.jumpCeiling}
                table.insert(segments,row);byID[row.id]=row
            end
            continue
        elseif v.kind=="wheel" then
            for i=1,4 do
                local phase=t*2*math.pi/11+(i-1)*math.pi/2
                local cx,cy=18*math.cos(phase),5+18*math.sin(phase)
                local row={id=v.id*100+i,surface=v.id*100+i,a=cx-7,b=cx+7,c=cy,d=cy,stable=false,oneWay=true,moving=true,mechanic="wheel",gravity=1,jumpCeiling=v3 and v3.jumpCeiling}
                table.insert(segments,row);byID[row.id]=row
            end
            continue
        elseif v.kind=="pontoon" then
            y=m.pontoonOffset or 0
        elseif v.kind=="tide" then
            y=.5+12.5*math.sin(t*2*math.pi/12)
        elseif v.kind=="sailDeck" then
            active=m.sailDeckOpen==true
            if m.sailDeckAt then
                if t>=m.sailDeckAt then active=m.sailDeckNext==true else warn=true end
            end
        elseif v.kind=="lift" then
            y=(m.liftY or -7)+7
        elseif v.kind=="cable" then
            x=18*math.sin((m.cableTime or 0)*2*math.pi/9)
        elseif v.kind=="pivotBlade" then
            local tilt=m.bladeTilt or 0
            c,d=c+tilt,d-tilt
        elseif v.kind=="floe" then
            x=m.floeX and m.floeX[v.id] or 0
        elseif v.kind=="fracture" then
            local at=m.fractureAt and m.fractureAt[v.id]
            warn=at~=nil and t<at+1.2
            active=not at or warn
        elseif v.kind=="raft" then
            x=m.raftX or 0
        elseif v.kind=="chime" then
            local phase=t%8
            local side=if phase<4 then 3 else 4
            local cycle=phase%4
            warn=v.id==side and cycle>=2.1 and cycle<3
            active=not (v.id==side and cycle>=3)
        elseif v.kind=="leaf" then
            local tilt=m.leafTilt and m.leafTilt[v.id] or 0
            c,d=c+tilt,d-tilt
            warn=math.abs(tilt)>4.9
        elseif v.kind=="growth" then
            local fraction=m.vineAt and math.clamp((t-m.vineAt)/2.2,0,1) or 0
            local midpoint=(a+b)/2
            -- Both endpoints start at the sap node. The chosen rail grows
            -- farther first; after full growth both sides connect.
            local near=math.min(1,fraction*1.6)
            local far=math.clamp((fraction-.28)/.72,0,1)
            if (m.vineSide or 1)>0 then a=midpoint-(midpoint-a)*far;b=midpoint+(b-midpoint)*near
            else a=midpoint-(midpoint-a)*near;b=midpoint+(b-midpoint)*far end
            active=b-a>=3
        elseif v.kind=="moving" then
            local q=(t+v.phase)*2*math.pi/v.period
            x=v.amp*math.sin(q)
            y=3*math.sin(q*.5)
        elseif v.kind=="disappear" then
            local q=(t+v.phase)%v.period
            warn=q>v.period*.48 and q<v.period*.66
            active=q<v.period*.66
        elseif v.kind=="falling" then
            local started=m.crumbleAt and m.crumbleAt[tostring(v.id)]
            if started then
                age=t-started
                warn=age>=0 and age<1.1
                if age>=1.1 then y=-math.min(60,(age-1.1)^2*28) end
                active=age<2.05 or age>=6
                if age>=6 then y=0 end
            end
        elseif v.kind=="breakable" then
            local broken=m.brokenAt and m.brokenAt[tostring(v.id)]
            if broken then active=t>=broken+6 end
        end
        local row={id=v.id,surface=v.id,a=a+x,b=b+x,c=c+y,d=d+y,
            stable=v.kind=="stable" or v.kind=="oneWay" or v.kind=="bounce" or v.kind=="wardBridge" or v.kind=="lightPath" or v.kind=="surfShelf" or v.kind=="strain" or v.kind=="sailDeck" or v.kind=="flipper" or v.kind=="downhill" or v.kind=="slick" or v.kind=="rough" or v.kind=="slickSlope" or (v.kind=="growth" and m.vineAt and t-m.vineAt>=2.2),
            oneWay=v.kind~="stable" and v.kind~="downhill" and v.kind~="slick" and v.kind~="rough" and v.kind~="slickSlope",moving=v.kind=="moving" or v.kind=="falling" or v.kind=="leaf" or v.kind=="raft" or v.kind=="floe" or v.kind=="cable" or v.kind=="pivotBlade" or v.kind=="lift" or v.kind=="pontoon" or v.kind=="tide" or v.kind=="plug" or v.kind=="cargo" or v.kind=="wakeBridge" or v.kind=="clockHand" or (v.kind=="growth" and active and t-(m.vineAt or t)<2.2),
            mechanic=v.kind,warning=warn,gravity=1,jumpCeiling=v3 and v3.jumpCeiling}
        if active then table.insert(segments,row);byID[row.id]=row else table.insert(ghosts,row) end
    end
    local f={id=id,segments=segments,byID=byID,ghosts=ghosts,cycle=math.floor(t/cfg.period),warning=warning,phase=phase,
        mechanic=mechanic,config=cfg}
    if v3 then
        f.v3=true; f.viewHalfX=v3.viewHalfX; f.viewHalfY=v3.viewHalfY
        f.blastX=v3.blastX; f.blastDown=math.min(v3.blastDown,-v3.viewHalfY-20); f.blastUp=math.max(v3.blastUp,v3.viewHalfY+20); f.jumpCeiling=v3.jumpCeiling
        if v3.channels then
            f.channels,f.waterValves={},{}
            for _,z in v3.channels do
                local vx,vy=0,0
                if id==23 then vx=13
                elseif id==24 then
                    local selected=m.waterBranch or 1
                    local before=m.waterPrevious or selected
                    if m.waterReady and t<m.waterReady then selected=before end
                    vx=if z.id==selected then (if z.id==1 then -20 else 20) else 0
                elseif id==25 then vx=if z.id==1 then 21 else -4
                elseif id==26 then vy=-42
                elseif id==27 then
                    -- Signed pressure decays smoothly to neutral without
                    -- storing a second mutable time source.
                    local pressure=(m.waterPressure or 0)*math.exp(-math.max(0,t-(m.waterChanged or t))/6)
                    vx=(if z.id==1 then -1 else 1)*(12+(if z.id==1 then pressure else -pressure))
                end
                table.insert(f.channels,{id=z.id,a=z.a,b=z.b,c=z.c,d=z.d,vx=vx,vy=vy})
            end
            for _,z in v3.controls do
                table.insert(f.waterValves,{id=z.id,x=z.x,y=z.y,r=z.r,ready=t>=(m.waterLock or 0),pending=m.waterReady and t<m.waterReady})
            end
        end
        f.covers={}
        if id==84 then f.aetherRings={{a=-24,b=-10,c=-18,d=40},{a=10,b=24,c=-3,d=58}}
        elseif id==85 then
            local phase=t*2*math.pi/6.8
            local angle=.95*math.sin(phase)
            f.hook={x=46*math.sin(angle),y=34-46*math.cos(angle),r=5}
            f.landings={{x=-43,y=5},{x=43,y=5}}
        elseif id==86 then f.galeCircuit=true
        elseif id==89 then
            f.arcaneGates={{id=1,x=-23,y=29.5,r=5},{id=2,x=23,y=29.5,r=5}}
        elseif id==91 then
            f.blastX=math.max(68,v3.blastX-math.max(0,t-12)*.72)
        elseif id==92 then
            local ready=not m.wardAt or t<m.wardAt+1.8
            f.wardCrystals={{id=1,x=-22.5,y=31,r=6,ready=ready},{id=2,x=22.5,y=31,r=6,ready=ready}}
            f.wardCharging=m.wardAt and t<m.wardAt+1.8
        end
        if id==68 then f.hotFissures={{a=-66,b=-55,c=-20,d=-5},{a=55,b=68,c=-18,d=-5}};byID[2].hazard=true;byID[3].hazard=true
        elseif id==69 then
            local phase=t%7
            f.fumarole={warning=phase>=2 and phase<3.5,active=phase>=3.5 and phase<4.15,cycle=math.floor(t/7)}
        elseif id==70 then f.plugPressure=math.clamp((t%10-2.5)/2,0,1)*(1-math.clamp((t%10-6)/2.5,0,1))
        elseif id==72 then
            local cycle=math.floor(t/3)
            local i=cycle%5+1
            local zones={{-63,-52,-9,12},{-41,-32,-9,12},{-5,5,10,28},{32,41,-9,12},{52,63,-9,12}}
            local z=zones[i]
            f.vent={a=z[1],b=z[2],c=z[3],d=z[4],warning=t%3<1.5,active=t%3>=1.5 and t%3<2.35,cycle=cycle}
        elseif id==73 then
            local phase=t%9
            f.beltSpeed=if phase<1.1 or phase>=7 then 0 else 19
        elseif id==74 then
            local phase=t%9
            f.pressWarning=phase>=2 and phase<3.5
            if phase>=3.5 and phase<6 then table.insert(f.covers,{id=1,a=-13,b=13,c=-18,d=-10,hp=3,maxHp=3,solid=true,fixed=true}) end
        elseif id==75 then
            f.cargoSwitch={x=0,y=34.5,r=5,ready=t>=(m.cargoReady or 0)}
            f.cargoVelocity=m.cargoV or 0
        elseif id==76 then
            f.drainValve={x=0,y=38.5,r=5,ready=t>=(m.furnaceReady or 0)}
            local age=m.furnaceDrainAt and t-m.furnaceDrainAt
            local relief=if age then math.clamp(age/.9,0,1)*(1-math.clamp((age-5)/1.2,0,1)) else 0
            f.spillY=-12-20*relief
            for _,deck in segments do if math.min(deck.c,deck.d)<f.spillY and deck.a>=-36 and deck.b<=36 then deck.hazard=true end end
        elseif id==77 then
            local primed=m.cruciblePrimeAt and t-m.cruciblePrimeAt<5
            local ready=t>=(m.crucibleReady or 0)
            f.crucibleControls={{id=1,x=-29,y=14.5,r=5,ready=ready and not primed},{id=2,x=29,y=14.5,r=5,ready=ready and primed}}
            if m.cruciblePourAt and t<m.cruciblePourAt+2.4 then f.pour={warning=t<m.cruciblePourAt+.8,serial=m.crucibleSerial} end
        elseif id==78 then f.surfHigh=t%9>=3 and t%9<6.3;f.surfWarning=t%9>=2 and t%9<3
        elseif id==80 then f.wakeWarning=t%9>=2 and t%9<3.1;f.wakeActive=t%9>=3.1 and t%9<5.7
        elseif id==81 then f.steam={warning=t%9>=2 and t%9<3.7,active=t%9>=3.7 and t%9<4.4,cycle=math.floor(t/9)}
        elseif id==82 then f.strain=m.strain or {}
        end
        if id==63 then f.pontoonY=-10+(m.pontoonOffset or 0)
        elseif id==64 then f.ropeSag=m.ropeSag or 0
        elseif id==65 then f.wheelSpokes=true
        elseif id==66 then f.sailWinch={x=-28,y=-4.5,r=5,ready=t>=(m.sailDeckReady or 0),pending=m.sailDeckAt and t<m.sailDeckAt}
        elseif id==67 then f.tideY=-4.5+12.5*math.sin(t*2*math.pi/12)
        end
        if id==58 then f.shelterRoof={byID[4],byID[5]}
        elseif id==59 then
            f.glyphFirst=if m.glyphAt and t-m.glyphAt<6 then m.glyphFirst else nil
            f.glyphGateOpen=t<(m.glyphOpen or 0)
            if not f.glyphGateOpen then table.insert(f.covers,{id=1,a=-4,b=4,c=11,d=21,hp=3,maxHp=3,solid=true,fixed=true}) end
        elseif id==60 then
            f.liftCalls={{id=1,x=-25,y=23,r=5,ready=not m.liftTarget},{id=2,x=25,y=26,r=5,ready=not m.liftTarget}}
            f.liftTarget=m.liftTarget;f.liftY=m.liftY or -7
        elseif id==61 then
            local open=m.doorOpen or 1
            if m.doorAt and t>=m.doorAt then open=m.doorNext or open end
            f.doorGlyphs={{id=1,x=-23.5,y=1,r=5,ready=open~=1 and (not m.doorAt or t>=m.doorAt+.8)},
                {id=2,x=23.5,y=1,r=5,ready=open~=2 and (not m.doorAt or t>=m.doorAt+.8)}}
            f.doorWarning=m.doorAt and t<m.doorAt
            local closed=3-open
            table.insert(f.covers,{id=closed,a=if closed==1 then -26 else 21,b=if closed==1 then -21 else 26,c=-8,d=10,hp=3,maxHp=3,solid=true,doorLink=true})
        elseif id==62 then
            f.flipperControls={}
            for i=1,2 do
                local at=m.flipperAt and m.flipperAt[i]
                table.insert(f.flipperControls,{id=i,x=if i==1 then -27.5 else 27.5,y=14.5,r=5,ready=not at or t>=at+4,
                    active=at and t>=at+.35 and t<at+2.3,warning=at and t<at+.35,serial=m.flipperSerial and m.flipperSerial[i] or 0})
            end
        end
        if id==53 then
            f.heat=m.heat or {0,0};f.sunStrip={a=-23,b=23,c=-12,d=-4}
        elseif id==54 then
            local offset=12*math.sin(t*2*math.pi/12)
            f.shadows={{a=-41+offset,b=-17+offset,c=-9,d=43},{a=17-offset,b=41-offset,c=-9,d=43}}
        elseif id==55 then
            f.sandProgress=m.sandProgress or 0
            if f.sandProgress>=1 then table.insert(f.covers,{id=1,a=-7,b=7,c=-19,d=6,hp=3,maxHp=3,solid=true,fixed=true}) end
        elseif id==56 then
            local phase=t%9;local cycle=math.floor(t/9)
            local dir=if cycle%2==0 then 1 else -1
            if phase>=1.5 and phase<2.5 then f.sunSweep={x=-dir*58,dir=dir,warning=true,cycle=cycle}
            elseif phase>=2.5 and phase<6.5 then f.sunSweep={x=dir*(-58+(phase-2.5)/4*116),dir=dir,cycle=cycle} end
        elseif id==57 then
            f.mirrors={{id=1,x=-31.5,y=24,r=5,ready=t>=(m.mirrorReady or 0)},{id=2,x=31.5,y=24,r=5,ready=t>=(m.mirrorReady or 0)}}
            if m.mirrorAt and t<m.mirrorAt+2.3 then
                f.sunRay={a=if m.mirrorSide==1 then -36 else 8,b=if m.mirrorSide==1 then -8 else 36,c=-2,d=8,warning=t<m.mirrorAt+.8,serial=m.mirrorSerial}
            end
        end
        if id==48 then f.shelterRoof={byID[2],byID[3]}
        elseif id==49 then f.thermal=true
        elseif id==50 then f.cableBrake={x=0,y=27,r=5,ready=t>=(m.cableReady or 0),paused=t<(m.cablePause or 0)}
        elseif id==51 then f.sailLatch={x=0,y=35.5,r=5,ready=t>=(m.sailReady or 0)};f.sailSide=m.sailSide or 1
        end
        if id==45 then
            local phase=t%10
            f.avalancheWarning=phase>=2 and phase<4
            if phase>=4 and phase<=6.6 then
                local u=(phase-4)/2.6
                f.avalanche={x=-17+22*u,y=38-50*u,r=7,cycle=math.floor(t/10)}
            end
        elseif id==46 then
            f.saddleWind=true
        elseif id==47 then
            f.cornice={x=-12,y=37,r=6,ready=not m.corniceAt}
            local age=m.corniceAt and t-m.corniceAt
            if age and age<1.55 then
                f.corniceFall={x=-16,y=if age<.8 then 37 else 37-49*math.clamp((age-.8)/.75,0,1)}
            elseif age and age<7.5 then
                table.insert(f.covers,{id=1,a=-25,b=-7,c=-12,d=-2,hp=3,maxHp=3,solid=true,fixed=true})
            end
        end
        if id==41 then
            f.sphere={x=m.sphereX or 0,y=-9,r=6,dir=math.sign(m.sphereV or 25),ready=t>=(m.sphereReady or 0)}
        elseif id==42 then
            f.fractureSeams={{id=2,x=-40,y=-1,r=4.5},{id=3,x=40,y=-1,r=4.5}}
        end
        if id==34 then
            f.bell={x=0,y=5.5,r=8,ready=t>=(m.bellReady or 0)}
            if m.bellAt and t<m.bellAt+2.25 then f.sonicDistance=math.max(0,t-m.bellAt-.25)*29 end
        elseif id==35 then
            f.raftDir=m.raftDir or 1
            f.raftTrigger={x=(m.raftX or 0)+f.raftDir*9,y=-9}
        elseif id==36 then
            local phase=t%7
            f.petalWarning=phase>=1.3 and phase<2.2
            f.petalActive=phase>=2.2 and phase<=4.8
        elseif id==37 then
            f.chimeSide=if t%8<4 then 1 else 2
            f.chimeWarning=t%4>=2.1
        end
        if v3.plantControls then
            f.plantControls,f.pollen={},{}
            local thorn=m.thornSide or 1
            if m.thornAt and t>=m.thornAt then thorn=m.thornNext or thorn end
            for _,z in v3.plantControls do
                local ready=if id==30 then not m.vineAt elseif id==31 then t>=(m.pollenReady and m.pollenReady[z.id] or 0) else id==32 and z.id==thorn and (not m.thornAt or t>=m.thornAt+.8)
                table.insert(f.plantControls,{id=z.id,x=(z.a+z.b)/2,y=(z.c+z.d)/2,r=4,ready=ready})
                if id==32 and z.id==thorn then
                    table.insert(f.covers,{id=z.id,a=z.a,b=z.b,c=z.c,d=z.d,hp=3,maxHp=3,solid=true,linked=true})
                end
            end
            if id==32 then f.thornWarning=m.thornAt and t<m.thornAt end
            for _,z in v3.patches do
                if m.pollenUntil and t<(m.pollenUntil[z.id] or 0) then
                    table.insert(f.pollen,{id=z.id,a=z.a,b=z.b,c=z.c,d=z.d})
                end
            end
        end
        for _,z in v3.covers or {} do
            local hp=m.coverHP and m.coverHP[z.id] or z.hp
            if hp>0 then table.insert(f.covers,{id=z.id,a=z.a,b=z.b,c=z.c,d=z.d,hp=hp,maxHp=z.hp,solid=z.solid}) end
        end
    end
    if mechanic=="lava" then
        local u=math.clamp((phase-cfg.period*.2)/(cfg.period*.36),0,1)
        local down=math.clamp((phase-cfg.period*.77)/(cfg.period*.23),0,1)
        f.lavaY=cfg.lavaLow+((m.lavaHigh or cfg.lavaHigh)-cfg.lavaLow)*u*(1-down)
    elseif mechanic=="wind" then
        f.wind=if phase>cfg.period*.20 and phase<cfg.period*.68 then cfg.wind*(if f.cycle%2==0 then 1 else -1) else 0
    elseif mechanic=="shrink" then
        f.blastX=math.max(cfg.shrinkMin,99-math.max(0,t-20)*.55)
    elseif mechanic=="target" then
        f.targets={}
        for i,x in m.targetXs or {-34,0,34} do
            local hp=m.targetHP and m.targetHP[i] or cfg.targetHP
            local z=if m.targetXs then -math.huge else -5
            for _,seg in segments do if x>=seg.a and x<=seg.b and (not m.targetXs or seg.id<=2) then z=math.max(z,seg.c+(seg.d-seg.c)*(x-seg.a)/(seg.b-seg.a)) end end
            if z==-math.huge then z=-5 end
            table.insert(f.targets,{x=x,y=z+4,r=3,hp=hp,index=i,maxHp=m.targetMaxHP or cfg.targetHP})
        end
    end
    if m.waypoints and m.waypointIndex then f.waypoint=m.waypoints[m.waypointIndex] end
    return f
end
-- Lava Ascent (71): scrolling coordinates are camera-relative, while the
-- monotonic scroll value records the physical climb. The authored survival
-- scenarios with an explicit lavaHigh retain their original legacy rules.
local ascentChunks=freezeTree({{{-72,-28,8},{27,72,10},{-52,-10,20},{10,53,21},{-32,12,32},{14,55,33},{-61,-18,43},{19,60,44},{-70,-28,56},{28,70,56}},{{-67,-25,5},{25,69,6},{-46,46,16},{-69,-25,27},{21,66,31},{-36,4,39},{12,52,45},{-66,-22,54},{24,66,54}},{{-65,-25,5},{25,66,6},{-37,12,17},{14,54,20},{-21,24,30},{-68,-24,41},{18,64,40},{-45,8,52},{9,49,54}},{{-68,-24,6},{24,68,6},{-50,56,19},{-65,-28,32},{29,67,32},{-42,43,44},{-66,-22,55},{22,66,55}},{{-64,-22,5},{22,64,6},{-54,-12,15},{8,58,20},{-32,16,27},{22,58,33},{-63,-20,37},{-43,2,48},{8,48,52},{-14,14,59}},{{-64,-22,6},{22,64,6},{-43,43,17},{-65,-24,29},{24,65,29},{-48,-3,40},{5,51,43},{-67,-26,53},{26,67,54}}})
local ASCENT_RATE, ASCENT_GRACE, ASCENT_CHUNK = 2.5, 3, 60
local ASCENT_START, ASCENT_LAVA = -20, -38
function Stage.isAscent(id,state)
    return id==71 and (not state or (state.lavaHigh==nil and not state.legacyAscent))
end
function Stage.ascentScroll(id,t,state)
    return if Stage.isAscent(id,state) then math.max(0,(t or 0)-ASCENT_GRACE)*ASCENT_RATE else 0
end
local function ascentFrame(t,state)
    local scroll=Stage.ascentScroll(71,t,state)
    local segments,byID={},{}
    local function add(id,a,b,worldY,isStart)
        local y=worldY+ASCENT_START-scroll
        if y < -68 or y > 72 then return end
        -- IDs stay stable across sampling and while a chunk scrolls. Inactive
        -- chunks below the real blast zone are never instantiated or retained.
        local seg={id=id,surface=id,a=a,b=b,c=y,d=y,stable=true,oneWay=not isStart,
            moving=scroll>0,mechanic=if isStart then "stable" else "oneWay",gravity=1}
        table.insert(segments,seg);byID[id]=seg
    end
    add(9999,-72,72,0,true)
    local low=math.max(0,math.floor((scroll-48)/ASCENT_CHUNK))
    local high=math.max(low,math.floor((scroll+92)/ASCENT_CHUNK))
    for chunk=low,high do
        local rows=ascentChunks[chunk%#ascentChunks+1]
        for i,v in rows do add(10000+chunk*32+i,v[1],v[2],chunk*ASCENT_CHUNK+v[3],false) end
    end
    return {id=71,segments=segments,byID=byID,ghosts={},cycle=math.floor(t/ASCENT_CHUNK),phase=t,
        mechanic="ascent",config=Stage.regional(71).mechanicConfig,ascent=true,scrollY=scroll,
        lavaY=ASCENT_LAVA,blastX=112,blastDown=ASCENT_LAVA-18,blastUp=ASCENT_LAVA+118,
        warning=t>=ASCENT_GRACE}
end
function Stage.frame(id,t,state)
    if Stage.isAscent(id,state) then return ascentFrame(t or 0,state) end
    if Stage.regional(id) then return regionalFrame(id,t or 0,state) end
    return Motion.frame(id,t,state)
end
function Stage.design(id)
    return Stage.regional(id) or Motion.design(id)
end
function Stage.regionalCue(id,t,state,frame)
    local f=frame or regionalFrame(id,t or 0,state)
    local d=Stage.regional(id)
    if f.ascent then return if f.warning then "Climb! Lava adds damage and launches upward" else "The climb starts in 3 seconds",f.warning end
    for _,seg in f.segments do
        if seg.warning then return "Platform warning — move to stable ground",true end
    end
    local mechanic=f.mechanic
    if f.v3 then
        if id==53 and f.heat then
            return string.format("HEAT P1 %d%% · P2 %d%% — cross or seek shade",math.floor((f.heat[1] or 0)*100),math.floor((f.heat[2] or 0)*100)),math.max(f.heat[1] or 0,f.heat[2] or 0)>.7
        end
        return ({[18]="Read the open lane and watch the return ledges",[19]="Trellises block shots — use melee to clear them",[22]="Breach barricades to open a shortcut",[23]="Ride the shallow ford current; dry banks are safe",[24]="Strike the upper valve to redirect flow",[25]="Fast outer current; sheltered inner eddy",[26]="The marked waterfall pulls airborne fighters down",[27]="Strike either valve to redistribute basin pressure",[28]="Choose the raised root bridge or tunnel beneath it",[29]="Leaf decks tilt under your weight",[30]="Strike the sap node to grow a new crossing",[31]="Strike pods to seed temporary sticky ground",[32]="Hit the active thorn knot to shift the barrier",[33]="Read the stairs: intercept below or chase upward",[34]="Strike the bell; jump over the traveling sound waves",[35]="Stand on the marked raft end to move it",[36]="Petal curtain slows airborne travel; use the sheltered floor",[37]="Watch the alternating bridge chimes before crossing",[38]="Slide across ice; brake on snowy ends",[39]="Land downhill on slick ramps or brake on rough shelves",[40]="Land with momentum to nudge the floating ice together",[41]="Strike the sphere to reverse it; stay clear of its path",[42]="Heavy hits fracture the marked outer seams",[43]="Use downhill gravity; rough uphill footing brakes",[44]="Pick the switchback and intercept at the summit",[45]="Watch the rumble, then escape the downhill snow front",[46]="Sustained ridge wind; step into the sheltered lee pockets",[47]="Strike the cornice support to create temporary cover",[48]="Take the exposed ridge or sheltered tunnel",[49]="Steer into the thermal to climb; steer out to descend",[50]="Hit the brake to stop the moving carriage",[51]="Strike the latch to redirect the local wind",[52]="Shift your weight to torque the central blade",[53]="Cross the sun strip before heat builds",[54]="Follow moving tower shade on the upper decks",[55]="Stand on the sand to reveal the buried wall",[56]="Follow the traveling sunlight sweep or climb to shade",[57]="Hit a mirror to redirect the narrow sun ray",[58]="Use the sloping relic route or high ledge",[59]="Step on both glyph plates to open the shared gate",[60]="Strike a station crystal to call the lift",[61]="Hit a door glyph to open it and close its twin",[62]="Strike a pivot, then land on the charged flipper",[63]="Ride the pontoon lower; unload it to rise",[64]="Rope sags under riders, fixed ends stay put",[65]="Ride a rotating spoke and release at your dock",[66]="Strike the winch to furl or unfurl the sail crossing",[67]="Wait for the floating platform to dock at the tide",[68]="Stay on cooled rock; hot fissures punish contact",[69]="Watch fumarole warning, then ride the optional upward pulse",[70]="Magma pressure lifts and lowers the plug",[72]="Five vents pulse in order; choose the next cooled gap",[73]="Ride the start-stop furnace conveyor",[74]="Time the press or climb the safe steps",[75]="Hit the switch to reverse the cargo slabs",[76]="Hit the drain to lower the furnace spill temporarily",[77]="Prime the crucible, then strike release before it expires",[78]="Wait for surf to retreat from low shelves",[79]="Chain short steps or take the long elevated jump",[80]="Wait out the wake before riding the rocking bridge",[81]="Watch the wave; shelter from the delayed steam pulse",[82]="Spread repeated landings across brittle tiles",[83]="Use the high ramp or deep return based on your launch angle",[84]="Ride either ring column to its paired elevation",[85]="Jump near the swinging hook; jump again to release",[86]="Ride the curved wind circuit; leave through the marked exits",[87]="Follow the traveling fragments or take the low islands",[88]="Read elevated attack lanes or approach across the center",[89]="Jump by a rune gate to transpose to the matching spire",[90]="The moving clock hand fades after warning",[91]="The boundary contracts slowly; move toward the ward center",[92]="Charge a bridge crystal; the other can reroute it before solid",[20]="Choose the high route or the low crossing",[21]="Hold the narrow rampart threshold"})[id],false
    end
    if mechanic=="lava" then return if f.lavaY>d.mechanicConfig.lavaLow+5 then "Magma rising — stay on high platforms" else "Magma cycle — climb before the surge",f.lavaY>d.mechanicConfig.lavaLow+5 end
    if mechanic=="wind" then return if f.wind~=0 then "Crosswind active — steer against the gust" else "A gust approaches — watch the sky",f.wind~=0 end
    if mechanic=="shrink" then return "Arena boundary closes after 20 seconds — stay central",t>=18 end
    if mechanic=="target" then return "Strike the crystal markers to shatter them",false end
    return ({stable="Stable lanes — ringout at either edge",vertical="Climb the staggered ledges",bounce="Spring platforms — launch upward",moving="Moving platforms — time your landing",
        falling="Ledges crumble after standing on them",breakable="Strike brittle ledges to break them",disappear="Platforms cycle in and out",slippery="Ice — brake early"})[mechanic] or "Stay on the arena",false
end

local pi=math.pi
local function p(i,a,b,c,d)
    return {id=i,a=a,b=b,c=c,d=d or c}
end
-- All transforms and pivots are measured in the source painting's pixels.
-- Positive rotation is clockwise in picture space. Time is match time.
local TAU=2*math.pi
local order={3,1,4,2,5}
local function smooth(x)
    x=math.clamp(x,0,1)
    return x*x*(3-2*x)
end
local function tide(t)
    local v=t%16
    return smooth((v-2)/5)-smooth((v-10)/5)
end
local layouts={}
function Stage.pivot(id,which)
    if id>=8 then return Motion.pivot(id,which) end
    local center=layouts[id].centers[which]
    return center[1],center[2]
end
function Stage.clockSolid(t)
    return math.abs(math.sin(TAU*t/60))<=.47
end
function Stage.clockWarning(t)
    if not Stage.clockSolid(t) then return 0 end
    local remaining=math.asin(.47)*60/TAU-((t+15)%30-15)
    return math.clamp(1-remaining/1.3,0,1)
end
function Stage.motion(id,t,which,state)
    if id>=8 then return Motion.transform(id,t,which,state) end
    if id==4 then
        if which==3 then return 0,235*tide(t),0 end
        if which==4 then return 0,-167*tide(t-8),0 end
    elseif id==5 then
        local a=TAU*t/(18+which)
        local dir=if which%2==1 then 1 else -1
        return dir*32*math.sin(a),dir*16*(1-math.cos(a)),0
    elseif id==6 then
        if which==4 then return 0,0,TAU*(t%60)/60 end
        if which==3 then return 0,0,0 end
        local u=math.clamp((t%25-18)/7,0,1)
        local q=if math.floor(t/25)%2==0 then smooth(u) else 1-smooth(u)
        local dir=if which==1 then 1 else -1
        return dir*1210.5*q,-dir*68*math.sin(math.pi*u)^2,0
    end
    return 0,0,0
end
function Stage.spring(id,t,which)
    local pulse=math.floor((t+2)/10)
    local age=t-pulse*10
    if id==7 and pulse>0 and order[(pulse-1)%#order+1]==which then
        if age<0 then return "warning",(age+2)/2,pulse end
        if age<2 then return "active",age/2,pulse end
    end
    return "idle",0,0
end

-- Bend IDs stay fixed while a whole artist-drawn surface translates or turns.
-- Keeping both endpoint heights avoids a staircase at the joints.
local function register(id,width,height,west,east,lines)
    local data={height=height,segments={},centers={},ranges={},moving=id>=4 and id<=6}
    for surface,line in lines do
        local pts=line.points
        local f,l=pts[1],pts[#pts]
        local center=if id==6 and surface==4 then {835,275} else {(f[1]+l[1])/2,(f[2]+l[2])/2}
        data.centers[surface]=center
        local start=#data.segments+1
        for i=1,#pts-1 do
            local a,b=pts[i],pts[i+1]
            local s=p(#data.segments+1,160*(a[1]/width-.5),160*(b[1]/width-.5),
                90*(.5-a[2]/height),90*(.5-b[2]/height))
            s.surface,s.stable,s.oneWay=surface,true,line.through
            s.leftJoin,s.rightJoin=i>1,i<#pts-1
            if id==6 then
                -- No committed drop relies on the hand or a swapping shelf.
                s.stable=surface==3
                s.oneWay=surface~=3
            elseif id==5 then
                -- Additional width for the maximum lateral travel during a fall.
                s.driftPad=1.4
            elseif id==4 then
                s.stable=surface~=3
                s.oneWay=surface==3
            end
            table.insert(data.segments,table.freeze(s))
        end
        data.ranges[surface]={first=start,last=#data.segments,points=pts}
    end
    local function ready(pixel)
        local x=160*(pixel/width-.5)
        local h,surface=-math.huge,nil
        for _,s in data.segments do
            if x>=s.a and x<=s.b then
                local v=s.c+(s.d-s.c)*(x-s.a)/(s.b-s.a)
                if v>h then h,surface=v,s.surface end
            end
        end
        assert(h> -40 and h<33,"Invalid Ringout spawn")
        return {x,h+3,surface}
    end
    data.spawns={ready(west),ready(east)}
    table.freeze(data.segments)
    layouts[id]=data
end

local function dock(data,segments,which)
    -- The ends of the arch overlap the fixed piers in the source painting.
    -- Transfer at the inner lip, not at the back of the overlap.
    local l=data.ranges[1].last
    local r=data.ranges[2].first
    local span=data.ranges[which]
    for i=span.first,span.last do
        local s=segments[i]
        if s.a<=segments[l].b and segments[l].b<=s.b then
            s.leftDock=l
            segments[l].rightDock=i
        end
        if s.a<=segments[r].a and segments[r].a<=s.b then
            s.rightDock=r
            segments[r].leftDock=i
        end
    end
end
local function sampleMotion(data,id,t)
    if not data.moving then return data.segments end
    if data.tick==t then return data.cached end
    local out=table.create(#data.segments)
    for which,range in data.ranges do
        if id==6 and which==4 and not Stage.clockSolid(t) then continue end
        local dx,dy,a=Stage.motion(id,t,which)
        local cx,cy=Stage.pivot(id,which)
        local cos,sin=math.cos(a),math.sin(a)
        local point=range.points[1]
        local x=160*((cx+dx+cos*(point[1]-cx)-sin*(point[2]-cy))/1672-.5)
        local y=90*(.5-(cy+dy+sin*(point[1]-cx)+cos*(point[2]-cy))/data.height)
        for i=range.first,range.last do
            local row=table.clone(data.segments[i])
            point=range.points[i-range.first+2]
            local u=160*((cx+dx+cos*(point[1]-cx)-sin*(point[2]-cy))/1672-.5)
            local v=90*(.5-(cy+dy+sin*(point[1]-cx)+cos*(point[2]-cy))/data.height)
            if x<u then
                row.a,row.b,row.c,row.d=x,u,y,v
            else
                row.a,row.b,row.c,row.d=u,x,v,y
                row.leftJoin,row.rightJoin=row.rightJoin,row.leftJoin
                row.reversed=true
            end
            out[i]=row
            x,y=u,v
        end
    end
    if id==4 then
        if tide(t)>=.995 then dock(data,out,3)
        elseif tide(t-8)>=.995 then dock(data,out,4) end
    end
    data.cached,data.tick=out,t
    return out
end
register(3,1672,940,456,1216,{
    {through=true,points={{105,342},{605,342}}},
    {through=true,points={{1072,392},{1557,392}}},
    {through=true,points={{112,475},{167,498},{184,517},{209,534},{245,546},{287,564},{427,570},{606,573},{792,574},{1026,574},{1244,571},{1368,564},{1406,549},{1459,536},{1482,521},{1503,497},{1561,474}}},
    {through=false,points={{640,779},{969,779}}},
})
register(4,1672,941,420,1252,{
    {through=true,points={{0,544},{61,539},{632,539}}},
    {through=true,points={{1033,540},{1613,539},{1672,545}}},
    {through=true,points={{514,309},{593,308},{648,303},{699,294},{757,286},{803,282},{823,269},{837,266},{848,269},{870,282},{916,286},{974,294},{1028,303},{1087,308},{1157,309}}},
    {through=false,points={{602,707},{1068,707}}},
})
register(5,1672,941,345,1327,{
    {through=false,points={{50,559},{525,559}}},
    {through=true,points={{448,379},{839,379}}},
    {through=true,points={{872,265},{1260,265}}},
    {through=false,points={{1173,477},{1606,477}}},
    {through=false,points={{662,633},{1062,633}}},
})
register(6,1672,941,460,1212,{
    {through=true,points={{90,419},{373,419}}},
    {through=true,points={{1301,419},{1583,419}}},
    {through=false,points={{246,641},{1426,641}}},
    {through=true,points={{512,280},{581,266},{603,260},{628,275},{797,275},{835,262},{866,275},{950,275},{981,264},{1017,264},{1036,245},{1069,232},{1093,239},{1112,255},{1128,275},{1178,280}}},
})
register(7,1672,941,468,1204,{
    {through=true,points={{0,351},{39,348},{303,348},{333,351},{360,358},{377,368},{386,378}}},
    {through=true,points={{220,558},{231,546},{254,535},{282,526},{320,522},{588,522},{613,525},{638,533},{655,546}}},
    {through=false,points={{406,705},{422,691},{444,679},{473,668},{506,659},{540,653},{584,651},{1085,651},{1128,654},{1165,662},{1193,672},{1219,682},{1237,695},{1245,707}}},
    {through=true,points={{1008,545},{1020,536},{1045,527},{1076,522},{1343,522},{1378,526},{1402,533},{1421,541},{1437,554}}},
    {through=true,points={{1280,377},{1290,366},{1308,356},{1332,351},{1369,348},{1634,348},{1672,352}}},
})
function Stage.surfaceOf(id,segment)
    if Stage.regional(id) then return segment end
    if id>=8 then return Motion.surfaceOf(id,segment) end
    local data=layouts[id]
    return if data and segment then data.segments[segment].surface else segment
end
local function line(i,x,y,u,v)
    return p(i,(x/1672-.5)*160,(u/1672-.5)*160,(.5-y/941)*90,(.5-v/941)*90)
end
local fixed={
    {
        line(1,0,246,207,281), -- stern
        line(2,207,281,269,383),
        line(3,389,423,593,429), -- griffin
        line(4,267,741,559,747), -- recovery boat
        line(5,737,641,1040,616), -- freight wing
        line(6,1040,616,1549,615), -- cabin
        line(7,1549,615,1672,601),
        line(8,1139,415,1458,390), -- upper deck
        line(9,1458,390,1508,369),
        line(10,1508,369,1672,367)
    },
    {
        line(1,0,157,218,220),
        line(2,218,220,409,251),
        line(3,409,251,525,253),
        line(4,525,253,624,216),
        line(5,0,493,179,528),
        line(6,179,528,330,514),
        line(7,330,514,449,459),
        p(8,(449/1672-.5)*160,-17.15,(.5-459/941)*90,1),
        p(9,28.2,42.1,-5.7,-5.85),
        line(10,1276,532,1393,435),
        line(11,1393,435,1502,432),
        line(12,1502,432,1559,403),
        line(13,1559,403,1672,404),
        line(14,751,670,999,670), -- altar
        line(15,999,670,1113,692),
        line(16,619,817,880,818) -- last-chance stone
    }
}
-- Extra foreground tops use the same 1672 x 941 plate coordinates.
-- The two central gaps and the lower recovery platforms remain separate.
local detail={
    {
        line(12,0,461,339,475), -- waist deck
        line(13,339,475,389,423),
        line(14,0,618,262,690), -- low recovery spar
        line(15,0,137,184,171), -- stern turret
        line(16,175,216,226,236),
        line(17,266,301,531,230), -- bowsprit
        line(18,927,211,973,206), -- crane arm
        line(19,973,206,1236,262),
        line(20,1327,258,1441,267), -- gun deck
        line(21,1441,267,1594,260),
        line(22,1497,170,1558,145), -- forward turret
        line(23,1558,145,1672,140),
        line(24,1006,380,1154,372), -- lookout
        line(25,1078,496,1139,415), -- prow
        line(26,269,383,352,383), -- stair landing
        line(27,352,383,389,423)
    },
    {
        line(19,1276,532,1538,542), -- stone shelf in front of the stairs
        line(20,1116,370,1317,354), -- lion terrace
        line(21,1506,270,1644,236), -- shrine roof
        line(22,175,528,239,568), -- west cliff
        line(23,239,568,370,658),
        line(24,202,714,342,694), -- last lower lip
        line(25,535,563,621,545), -- broken pillar
        line(26,1113,692,1151,692) -- visible altar cap below the right hinge
    }
}
-- A bottom ledge stays solid even if a moving surface passes below it.
local bottom={
    {[4]=true,[5]=true,[6]=true,[7]=true,[14]=true},
    {[16]=true,[19]=true,[24]=true,[25]=true,[26]=true}
}
for id=1,2 do
    for _,collection in {fixed[id],detail[id]} do
        for _,s in collection do
            s.oneWay=not bottom[id][s.id]
            s.stable=true
        end
    end
end
Stage.bridgeLimit=.63
-- Rigid pendulum with a level sling. Three-dimensional supports and the
-- collision line sample this same arc. No independent tween drives play.
function Stage.sling(t)
    local angle=-.49+.555*math.sin(t*.96)
    return 10.5+8.27*math.sin(angle),10.3-8.27*math.cos(angle)
end
local function ease(a)
    a=math.clamp(a,0,1)
    return a*a*(3-2*a)
end
function Stage.bridge(t)
    local s=t%16
    local open=ease((s-9.2)/1.25)-ease((s-13.1)/1.85)
    local warning=if s>7.6 and s<9.2 then (s-7.6)/1.6 else 0
    return open*1.21,warning
end
local function incline(id,x,y,u,v,r,baseRight)
    local dx,dy=u-x,v-y
    local a,b=x+math.cos(r)*dx-math.sin(r)*dy,y+math.cos(r)*dy+math.sin(r)*dx
    if baseRight then return p(id,a,x,b,y) end
    return p(id,x,a,y,b)
end
function Stage.sample(id,time,state)
    if Stage.regional(id) then return Stage.frame(id,time,state).segments end
    if id>=8 then return Motion.frame(id,time,state).segments end
    local data=layouts[id]
    if data then return sampleMotion(data,id,time or 0) end
    local floors=table.clone(fixed[id])
    if id==1 then
        local x,y=Stage.sling(time)
        table.insert(floors,p(11,x-15,x+15,y))
    else
        local angle=Stage.bridge(time)
        if angle<Stage.bridgeLimit then
            table.insert(floors,incline(17,-17.15,1,-1.24,-5.7,-angle,false))
            table.insert(floors,incline(18,29.38,-5.7,10.24,-5.5,angle,true))
        end
    end
    for i=#fixed[id]+1,#floors do
        floors[i].oneWay=true
        floors[i].moving=true
    end
    for _,s in detail[id] do table.insert(floors,s) end
    return floors
end
function Stage.spawn(id,side,time,state)
    if Stage.isAscent(id,state) then
        local x=({-51,51,-17,17})[side] or 0
        if (time or 0)<=ASCENT_GRACE then return x,ASCENT_START+3,1 end
        local f=ascentFrame(time,state)
        local best,bx,by=math.huge,nil,nil
        for _,deck in f.segments do
            if deck.c < f.lavaY+14 or deck.c > 24 or deck.b-deck.a<9 then continue end
            local candidate=math.clamp(x,deck.a+4,deck.b-4)
            local score=math.abs(candidate-x)*1.2+math.abs(deck.c)
            if score<best then best,bx,by=score,candidate,deck.c end
        end
        if bx then return bx,by+3,1 end
        -- A validated ascent chunk always has a visible return shelf. If a
        -- future authoring edit breaks that invariant, use the nearest actual
        -- safe segment rather than spawning in lava or at a fictional point.
        for _,deck in f.segments do
            if deck.c>f.lavaY+8 and deck.c<40 then return (deck.a+deck.b)/2,deck.c+3,1 end
        end
        error("Lava Ascent missing safe reserve shelf")
    end
    local region=Stage.regional(id)
    local v3=Stage.layout(id,state)
    if v3 then return v3.spawns[side][1],v3.spawns[side][2],1 end
    if region then return region.spawns[side][1],region.spawns[side][2],1 end
    if id>=8 then return Motion.spawn(id,side,time,state) end
    local data=layouts[id]
    if data then
        local point=data.spawns[side]
        local dx,dy=Stage.motion(id,time or 0,point[3])
        return point[1]+dx*160/1672,point[2]-dy*90/data.height
    end
    if id==1 then return side==1 and -36 or 40,side==1 and 7.4 or -10.4 end
    return side==1 and -36 or 42,side==1 and 4.5 or -2.2
end

-- Concise player guidance reads the current simulation clock and map state.
-- The result never predicts a hit, changes a platform, or reveals a fighter.
local caps={"West high cap","West low cap","Center cap","East low cap","East high cap"}
function Stage.cue(id,time,state,frame)
    local t=time or 0
    local s=state or {}
    if Stage.regional(id) then return Stage.regionalCue(id,t,s,frame) end
    if id==1 then
        return "Ride the swinging cargo for a return route",false
    elseif id==2 then
        local angle,warn=Stage.bridge(t)
        if angle>=Stage.bridgeLimit then return "Bridge open — jump across the gap",true end
        if warn>0 then return "Bridge about to open — jump off",true end
        return "Bridge opens periodically — watch the bells",false
    elseif id==3 then
        return "Fight on the high ledges or recover below",false
    elseif id==4 then
        if tide(t)>=.995 then return "Upper arch docked — cross the center",false end
        if tide(t-8)>=.995 then return "Low deck docked — cross the center",false end
        return "Tidal decks rise and sink — time your jump",false
    elseif id==5 then
        return "Moving platforms — time your next landing",false
    elseif id==6 then
        if not Stage.clockSolid(t) then return "Clock hand has no footing — jump to a deck",true end
        if Stage.clockWarning(t)>0 then return "Clock hand about to fade — jump off",true end
        return "Clock hand and side decks move",false
    elseif id==7 then
        for which=1,5 do
            local mode=Stage.spring(id,t,which)
            if mode=="warning" then return caps[which].." charging — jump clear",true end
            if mode=="active" then return caps[which].." launching — ride or avoid",true end
        end
        return "Glowing mushroom caps launch fighters",false
    elseif id<8 or id>17 then
        return "",false
    end
    local f=frame or Motion.frame(id,t,s)
    if id==8 then
        if f.brakeOpen then return "Hit the glowing brake before the drop",true end
        if f.braked then return "Brake locked — the middle car stays high",false end
        if f.phase>=4 and f.phase<8 then return "Middle car dropping / low — jump the gap",true end
        if f.phase>=8 and f.phase<10 then return "Middle car rising — ride upward",false end
        return "Middle train car drops — hit the brake",false
    elseif id==9 then
        if f.reverseAllowed then return "Ice ball — jump or strike its core",false end
        return "Core deflected — jump over the ice ball",true
    elseif id==10 then
        if s.hookSlot then return "Hook occupied — rider can jump to release",false end
        return "Falling? Jump near hook; jump to release",false
    elseif id==11 then
        if f.drainOpen then return "Magma warning — hit an upper drain wheel",true end
        if f.drained and f.phase>=6 and f.phase<17 then return "Drain open — stay above the lava line",false end
        if f.phase>=6 and f.phase<17 then return "Magma high — climb to the upper decks",true end
        return "Watch the lamps — magma rises",false
    elseif id==12 then
        if f.inkReady then return "Hit a gold ring to paint new platforms",false end
        if f.inkAge>=9 then return "Ink fading — jump to stone arches",true end
        if f.inkAge<4.4 then return "Ink platforms forming — follow the brush",false end
        return "Painted paths are solid — jump between them",false
    elseif id==13 then
        if math.abs(f.tilt)>5 then
            return "Sword sinking "..(if f.tilt>0 then "right" else "left").." — balance near the gem",true
        end
        return "Your weight tilts the sword — jump to shift it",false
    elseif id==14 then
        if f.reverseCue then return "Wheel about to reverse — check your landing",true end
        if f.reversing then return "Wheel reversing — cabins change direction",true end
        if f.starReady then return "Strike the tent star to reverse the wheel",false end
        return "Ride a cabin — tent roof stays fixed",false
    elseif id==15 then
        if s.gateSlot then return "Gravity crossing active — wait at a crystal",false end
        return "Jump beside your crystal to reverse gravity",false
    elseif id==16 then
        if f.ripple then return "Tail flick incoming — ride or jump clear",true end
        if f.flick then return "Tail launching — steer toward the back",true end
        if f.lift>0 then return "Tail moving — watch your landing",false end
        return "Low tail is a recovery route",false
    elseif id==17 then
        for _,flip in f.flips do
            if flip.fire then return "Stone flipper firing — ride or jump clear",true end
            if flip.age>=0 and flip.age<.45 then return "Pivot charged — flipper about to launch",true end
        end
        if f.flips[1].ready or f.flips[2].ready then return "Hit a turquoise pivot to fire its flipper",false end
        return "Flippers cooling — use ramps and bumpers",false
    end
    return "",false
end

return Stage
