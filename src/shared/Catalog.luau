-- Cosmetic catalog. Drinks change liquid color only: same capacity, pour rate and cup.
-- icon: shop card art (assets/ui/icons2/drink_<id>.png, sliced from assets/ui/sheets/sheet1_drinks.webp).
local Catalog = {}

Catalog.drinks = {
	{ id = "water", name = "Water", price = 0, color = Color3.fromHex("2FA8FF"), icon = "rbxassetid://78279218988698" },
	{ id = "tangerine", name = "Tangerine Pop", price = 150, color = Color3.fromHex("FF8A1E"), icon = "rbxassetid://131091356430892" },
	{ id = "grape", name = "Grape Fizz", price = 275, color = Color3.fromHex("8E44E0"), icon = "rbxassetid://125951077409282" },
	{ id = "blueraz", name = "Blue Raspberry", price = 350, color = Color3.fromHex("1F5BFF"), icon = "rbxassetid://139661971306476" },
	{ id = "cherrycola", name = "Cherry Cola", price = 450, color = Color3.fromHex("8B1428"), icon = "rbxassetid://106812463211268" },
	{ id = "sourapple", name = "Sour Apple", price = 550, color = Color3.fromHex("7CE03A"), icon = "rbxassetid://131468173612015" },
	{ id = "peach", name = "Peach Cream", price = 650, color = Color3.fromHex("FFB38A"), icon = "rbxassetid://80223169938999" },
	{ id = "strawlem", name = "Strawberry Lemonade", price = 800, color = Color3.fromHex("FF6F9C"), icon = "rbxassetid://99349121307077" },
}

-- HUD art (assets/ui/icons2/hud_*.png, from sheets/sheet2_hud.webp). Spares are for upcoming menus.
Catalog.ICON_CASH = "rbxassetid://102129374406238"
Catalog.ICON_SHOP = "rbxassetid://139653982754691"
Catalog.ICONS = {
	coin = "rbxassetid://110841721332530",
	gift = "rbxassetid://119876007847035",
	wheel = "rbxassetid://125268809077404",
	chair = "rbxassetid://105690488908437",
	troll = "rbxassetid://89742211120037",
	settings = "rbxassetid://109808203415077",
	trophy = "rbxassetid://110400745396305",
	power = "rbxassetid://119198545762557",
	stop = "rbxassetid://116276564601993",
	star = "rbxassetid://139093241895298",
	perfect = "rbxassetid://129965750346752", -- sheet3_abilities_prizes.webp
	steal = "rbxassetid://124722873866718",
	gem = "rbxassetid://96555121865272",
	-- Top match HUD (sheet6b_hud_parts.webp)
	cupEmpty = "rbxassetid://125064369449261",
	cupLiquid = "rbxassetid://129137167357683", -- white mask, tinted to the drink
	medallion = "rbxassetid://122968644081895",
	check = "rbxassetid://72107865350973",
	ribbon = "rbxassetid://112260873275286",
	ribbonRays = "rbxassetid://120222303457639",
	crown = "rbxassetid://128957527175890",
	youTag = "rbxassetid://125850442142568",
}
-- Prize roll art by Config.PRIZES tier: coin sack, cash bag, chest, gold bars, crown.
Catalog.PRIZE_ICONS = {
	"rbxassetid://84869702772461",
	"rbxassetid://91652490213432",
	"rbxassetid://89696458591247",
	"rbxassetid://139767891538507",
	"rbxassetid://73938657772444",
}

Catalog.byId = {}
for _, d in Catalog.drinks do
	Catalog.byId[d.id] = d
end

-- Chair skins (docs/chair-art-prompts.md: tiers and prices). model: ReplicatedStorage.PoLModels child.
-- role: the Style.ROLES ramp for the tier (Common done, Rare info, Epic purple, Legendary premium, Mythic pink).
Catalog.chairs = {
	{ id = "default", name = "Corner Diner", tier = "Common", role = "done", price = 0, model = "Chair_Default" },
	{ id = "candy", name = "Candy", tier = "Rare", role = "info", price = 750, model = "Chair_Candy" },
	{ id = "gamer", name = "Gamer", tier = "Epic", role = "purple", price = 1500, model = "Chair_Gamer" },
	{ id = "throne", name = "Throne", tier = "Legendary", role = "premium", price = 3000, model = "Chair_Throne" },
	{ id = "lava", name = "Lava", tier = "Legendary", role = "premium", price = 4000, model = "Chair_Lava" },
	{ id = "cloud", name = "Cloud", tier = "Mythic", role = "pink", price = 7500, model = "Chair_Cloud" },
}
Catalog.chairById = {}
for _, c in Catalog.chairs do
	Catalog.chairById[c.id] = c
end

function Catalog.color(id)
	local d = Catalog.byId[id]
	return d and d.color or Catalog.drinks[1].color
end

return Catalog
