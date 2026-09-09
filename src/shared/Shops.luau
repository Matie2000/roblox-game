--!nonstrict
-- Прайс-лист лавок на площади. Лежит в общих, потому что цены нужны и серверу,
-- который списывает деньги, и интерфейсу, который их рисует.
--
-- Три лавки:
--   Market — продаёт всё со склада, единственный способ превратить урожай
--            в деньги. Растения на грядке капают сами, но собранное лежит
--            мёртвым грузом, пока его не донесёшь сюда.
--   Speed  — уровни скорости за деньги, цена растёт по проценту.
--   Bikes  — велосипед. Сидя на нём уровни скорости капают сами, поэтому
--            велосипед это не транспорт, а тренажёр.

local Shops = {}

----------------------------------------------------------------
-- Скорость
----------------------------------------------------------------
-- Один уровень даёт четыре процента к базовой скорости. Множители за Robux
-- живут отдельно и умножаются поверх: купленное за деньги не обесценивает
-- купленное за Robux и наоборот.
Shops.speedPerLevel = 0.04
Shops.speedBase = 140
Shops.speedGrowth = 1.28
Shops.speedMaxLevel = 60

function Shops.speedCost(level: number): number
	return math.floor(Shops.speedBase * (Shops.speedGrowth ^ level))
end

----------------------------------------------------------------
-- Велосипеды
----------------------------------------------------------------
-- rate — уровней в минуту, пока сидишь. Ступени вчетверо дороже и вдвое
-- быстрее: пересесть выгодно, но не мгновенно окупается.
Shops.bikes = {
	{ id = 1, name = "Rusty Bike",  cost = 1500,    rate = 1.0,  color = Color3.fromRGB(148, 106,  72) },
	{ id = 2, name = "City Bike",   cost = 12000,   rate = 2.0,  color = Color3.fromRGB( 74, 156, 210) },
	{ id = 3, name = "Sport Bike",  cost = 90000,   rate = 4.0,  color = Color3.fromRGB(226,  84,  74) },
	{ id = 4, name = "Carbon Bike", cost = 600000,  rate = 8.0,  color = Color3.fromRGB( 52,  56,  68) },
	{ id = 5, name = "Neon Bike",   cost = 4000000, rate = 16.0, color = Color3.fromRGB(120, 236, 200) },
}

function Shops.bike(id: number?)
	for _, b in ipairs(Shops.bikes) do
		if b.id == id then return b end
	end
	return nil
end

function Shops.nextBike(owned: number?)
	return Shops.bike((owned or 0) + 1)
end

----------------------------------------------------------------
-- Рюкзак
----------------------------------------------------------------
-- Пятьдесят мест на старте, дальше по десять за раз. Цена растёт круче
-- скорости: место в рюкзаке это запас, а не прирост, и покупать его должно
-- быть выгодно не сразу.
Shops.bagStart = 50
Shops.bagStep = 10
Shops.bagMax = 250
Shops.bagBase = 3500
Shops.bagGrowth = 1.55

function Shops.bagCost(size: number): number
	local steps = math.max(0, math.floor((size - Shops.bagStart) / Shops.bagStep))
	return math.floor(Shops.bagBase * (Shops.bagGrowth ^ steps))
end

----------------------------------------------------------------
-- Где стоят лавки
----------------------------------------------------------------
-- Площадка размечена в самом месте: шесть готовых постаментов 34×26 на Z=424
-- по X −180, −125, −70, 70, 125, 180, верх на Y=2.9. Лавки садятся ровно на
-- них, а не на выдуманные координаты — иначе прилавок висит над плиткой.
-- Два постамента оставлены пустыми под то, что появится дальше.
Shops.slotZ = 424
Shops.slotY = 2.9
Shops.stands = {
	{ id = "market", title = "MARKET",     sub = "Sell your harvest",    x = -180, accent = Color3.fromRGB( 96, 200,  44), glyph = "💰" },
	{ id = "bag",    title = "BACKPACK",   sub = "+10 slots",            x =  -70, accent = Color3.fromRGB(228, 130,  42), glyph = "🎒" },
	{ id = "speed",  title = "SPEED SHOP", sub = "Faster legs",          x =   70, accent = Color3.fromRGB(246, 176,  28), glyph = "⚡" },
	{ id = "bikes",  title = "BIKE SHOP",  sub = "Train while you sit",  x =  180, accent = Color3.fromRGB( 46, 168, 232), glyph = "🚲" },
}

return Shops
