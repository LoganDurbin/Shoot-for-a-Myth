--!strict
-- Cosmetics: balls, shot trails, shot explosions and dribble styles (how the
-- Basketball tool dribbles; procedural until dribble animations exist). Each
-- category has one
-- default every player owns; the rest come from the cash shop (Shop stall),
-- the ball wheel, and later Robux and rewards. Ids are saved in player data:
-- never rename or remove a shipped id. Prices and odds are drafts (*tune*).
--
-- Looks only for now; balls with small stats are a later candidate (a ball
-- that changes a random outcome and is bought with Robux would be a paid
-- random item).

local Rarities = require(script.Parent.Rarities)

export type Category = "Ball" | "Trail" | "Explosion" | "Dribble"
export type Source = "Default" | "Shop" | "Wheel" | "Index" | "Rebirth" | "Streak" -- Index: the full-Index reward; Rebirth: the first rebirth; Streak: the first 7-day login streak

export type BallLook = {
	Color: Color3,
	Material: Enum.Material,
	Glow: Color3?, -- a small light inside the ball
}

export type TrailLook = {
	Colors: { Color3 }, -- spread evenly along the trail, head to tail
	Lifetime: number,
	LightEmission: number,
}

export type ExplosionLook = {
	Colors: { Color3 },
	Count: number,
	Speed: number,
	Size: number,
	Texture: string,
	Light: boolean, -- particles glow
}

-- A dribble drawn without an animation: the ball bounces from the hand to
-- the floor and back (Pattern "Right"), or from one hand across to the other
-- (Pattern "Crossover"). Period: seconds per bounce while moving (standing
-- still is slower). HandHeight: studs below the hip the ball is caught.
export type DribbleLook = {
	Pattern: "Right" | "Crossover",
	Period: number,
	HandHeight: number,
	Color: Color3, -- menu swatch
}

export type Item = {
	Id: string,
	Category: Category,
	Name: string,
	Rarity: Rarities.RarityId, -- frame colour in menus and the wheel
	Source: Source,
	Price: number?, -- cash, for Shop items
	Ball: BallLook?,
	Trail: TrailLook?,
	Explosion: ExplosionLook?,
	Dribble: DribbleLook?,
}

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local Cosmetics = {}

Cosmetics.Categories = { "Ball", "Trail", "Explosion", "Dribble" } :: { Category }
Cosmetics.CategoryNames = { Ball = "Balls", Trail = "Trails", Explosion = "Explosions", Dribble = "Dribbles" }

Cosmetics.Defaults = {
	Ball = "ClassicBall",
	Trail = "ClassicTrail",
	Explosion = "NoExplosion",
	Dribble = "ClassicDribble",
} :: { [Category]: string }

Cosmetics.List = {
	-- Balls
	{
		Id = "ClassicBall",
		Category = "Ball",
		Name = "Classic",
		Rarity = "Common",
		Source = "Default",
		Ball = { Color = Color3.fromRGB(230, 110, 30), Material = Enum.Material.SmoothPlastic },
	},
	{
		Id = "StreetBall",
		Category = "Ball",
		Name = "Street",
		Rarity = "Uncommon",
		Source = "Shop",
		Price = 5000,
		Ball = { Color = Color3.fromRGB(150, 70, 35), Material = Enum.Material.Fabric },
	},
	{
		Id = "ChromeBall",
		Category = "Ball",
		Name = "Chrome",
		Rarity = "Uncommon",
		Source = "Wheel",
		Ball = { Color = Color3.fromRGB(200, 205, 215), Material = Enum.Material.Metal },
	},
	{
		Id = "IceBall",
		Category = "Ball",
		Name = "Ice",
		Rarity = "Rare",
		Source = "Wheel",
		Ball = { Color = Color3.fromRGB(160, 220, 255), Material = Enum.Material.Ice },
	},
	{
		Id = "GoldBall",
		Category = "Ball",
		Name = "Gold",
		Rarity = "Epic",
		Source = "Wheel",
		Ball = { Color = Color3.fromRGB(255, 200, 50), Material = Enum.Material.Foil },
	},
	{
		Id = "LavaBall",
		Category = "Ball",
		Name = "Lava",
		Rarity = "Legendary",
		Source = "Wheel",
		Ball = {
			Color = Color3.fromRGB(255, 80, 20),
			Material = Enum.Material.Neon,
			Glow = Color3.fromRGB(255, 120, 40),
		},
	},
	{
		Id = "CollectorBall",
		Category = "Ball",
		Name = "Collector",
		Rarity = "Secret",
		Source = "Index",
		Ball = {
			Color = Color3.fromRGB(255, 220, 130),
			Material = Enum.Material.Neon,
			Glow = Color3.fromRGB(255, 235, 170),
		},
	},
	{
		Id = "GalaxyBall",
		Category = "Ball",
		Name = "Galaxy",
		Rarity = "Mythic",
		Source = "Wheel",
		Ball = {
			Color = Color3.fromRGB(120, 60, 255),
			Material = Enum.Material.Neon,
			Glow = Color3.fromRGB(170, 110, 255),
		},
	},

	-- Trails
	{
		Id = "ClassicTrail",
		Category = "Trail",
		Name = "Classic",
		Rarity = "Common",
		Source = "Default",
		Trail = { Colors = { Color3.new(1, 1, 1), Color3.fromRGB(230, 110, 30) }, Lifetime = 0.35, LightEmission = 0.6 },
	},
	{
		Id = "StreakBurst",
		Category = "Explosion",
		Name = "Streak Burst",
		Rarity = "Mythic",
		Source = "Streak",
		Explosion = {
			Colors = { Color3.fromRGB(255, 90, 60), Color3.fromRGB(255, 200, 60), Color3.fromRGB(255, 255, 255) },
			Count = 90,
			Speed = 26,
			Size = 1,
			Texture = FIRE,
			Light = true,
		},
	},
	{
		Id = "RebornTrail",
		Category = "Trail",
		Name = "Reborn",
		Rarity = "Legendary",
		Source = "Rebirth",
		Trail = {
			Colors = { Color3.fromRGB(255, 240, 190), Color3.fromRGB(160, 90, 255) },
			Lifetime = 0.5,
			LightEmission = 0.9,
		},
	},
	{
		Id = "FireTrail",
		Category = "Trail",
		Name = "Fire",
		Rarity = "Rare",
		Source = "Shop",
		Price = 12000,
		Trail = {
			Colors = { Color3.fromRGB(255, 240, 120), Color3.fromRGB(255, 120, 20), Color3.fromRGB(200, 20, 10) },
			Lifetime = 0.5,
			LightEmission = 1,
		},
	},
	{
		Id = "FrostTrail",
		Category = "Trail",
		Name = "Frost",
		Rarity = "Rare",
		Source = "Shop",
		Price = 12000,
		Trail = { Colors = { Color3.new(1, 1, 1), Color3.fromRGB(110, 210, 255) }, Lifetime = 0.5, LightEmission = 0.8 },
	},
	{
		Id = "RainbowTrail",
		Category = "Trail",
		Name = "Rainbow",
		Rarity = "Legendary",
		Source = "Shop",
		Price = 75000,
		Trail = {
			Colors = {
				Color3.fromRGB(255, 70, 70),
				Color3.fromRGB(255, 200, 60),
				Color3.fromRGB(90, 230, 90),
				Color3.fromRGB(70, 160, 255),
				Color3.fromRGB(190, 90, 255),
			},
			Lifetime = 0.7,
			LightEmission = 0.9,
		},
	},

	-- Explosions (on a make, at the rim)
	{
		Id = "NoExplosion",
		Category = "Explosion",
		Name = "None",
		Rarity = "Common",
		Source = "Default",
	},
	{
		Id = "SparkExplosion",
		Category = "Explosion",
		Name = "Sparks",
		Rarity = "Uncommon",
		Source = "Shop",
		Price = 8000,
		Explosion = {
			Colors = { Color3.fromRGB(255, 230, 120), Color3.fromRGB(255, 160, 40) },
			Count = 70,
			Speed = 20,
			Size = 0.9,
			Texture = SPARKLE,
			Light = true,
		},
	},
	{
		Id = "ConfettiExplosion",
		Category = "Explosion",
		Name = "Confetti",
		Rarity = "Rare",
		Source = "Shop",
		Price = 20000,
		Explosion = {
			Colors = {
				Color3.fromRGB(255, 80, 120),
				Color3.fromRGB(80, 200, 255),
				Color3.fromRGB(255, 220, 60),
				Color3.fromRGB(120, 255, 120),
			},
			Count = 90,
			Speed = 18,
			Size = 0.8,
			Texture = SPARKLE,
			Light = false,
		},
	},
	{
		Id = "InfernoExplosion",
		Category = "Explosion",
		Name = "Inferno",
		Rarity = "Epic",
		Source = "Shop",
		Price = 50000,
		Explosion = {
			Colors = { Color3.fromRGB(255, 200, 80), Color3.fromRGB(255, 70, 20) },
			Count = 60,
			Speed = 14,
			Size = 2.4,
			Texture = FIRE,
			Light = true,
		},
	},
	{
		Id = "StormExplosion",
		Category = "Explosion",
		Name = "Storm Cloud",
		Rarity = "Epic",
		Source = "Shop",
		Price = 50000,
		Explosion = {
			Colors = { Color3.fromRGB(120, 130, 160), Color3.fromRGB(60, 70, 100) },
			Count = 45,
			Speed = 9,
			Size = 3.2,
			Texture = SMOKE,
			Light = false,
		},
	},
	-- Dribble styles
	{
		Id = "ClassicDribble",
		Category = "Dribble",
		Name = "Classic",
		Rarity = "Common",
		Source = "Default",
		Dribble = { Pattern = "Right", Period = 0.5, HandHeight = 0.3, Color = Color3.fromRGB(160, 165, 180) },
	},
	{
		Id = "LowDribble",
		Category = "Dribble",
		Name = "Low Handle",
		Rarity = "Rare",
		Source = "Shop",
		Price = 15000,
		Dribble = { Pattern = "Right", Period = 0.3, HandHeight = 1.1, Color = Color3.fromRGB(90, 200, 255) },
	},
	{
		Id = "CrossoverDribble",
		Category = "Dribble",
		Name = "Crossover",
		Rarity = "Epic",
		Source = "Shop",
		Price = 40000,
		Dribble = { Pattern = "Crossover", Period = 0.45, HandHeight = 0.5, Color = Color3.fromRGB(190, 110, 255) },
	},
} :: { Item }

Cosmetics.ById = {} :: { [string]: Item }
for _, item in Cosmetics.List do
	assert(Cosmetics.ById[item.Id] == nil, `Duplicate cosmetic id {item.Id}`)
	assert(item.Source ~= "Shop" or item.Price ~= nil, `Shop item {item.Id} needs a Price`)
	Cosmetics.ById[item.Id] = item
end
for category, id in Cosmetics.Defaults do
	local item = Cosmetics.ById[id]
	assert(item and item.Category == category and item.Source == "Default", `Bad default for {category}`)
end

-- The equipped item for a category, falling back to the default for an
-- unknown id or a missing value (e.g. an attribute not yet replicated).
function Cosmetics.Resolve(category: Category, id: unknown): Item
	local item = if type(id) == "string" then Cosmetics.ById[id] else nil
	if item and item.Category == category then
		return item
	end
	return Cosmetics.ById[Cosmetics.Defaults[category]]
end

-- Player attribute that carries a player's equipped item, so every client
-- can draw their shots with it.
function Cosmetics.AttributeName(category: Category): string
	return `Equipped{category}`
end

return Cosmetics
