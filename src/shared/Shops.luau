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
-- Где стоят лавки
----------------------------------------------------------------
-- Площадь между последним огородом и входом в коридор: Z 400..500.
-- Игрок проходит мимо всех трёх и по дороге за семечками, и обратно.
Shops.stands = {
	{ id = "market", title = "MARKET",     sub = "Sell your harvest", x = -142, z = 452, accent = Color3.fromRGB( 96, 200,  44), glyph = "💰" },
	{ id = "speed",  title = "SPEED SHOP", sub = "Faster legs",       x =    0, z = 452, accent = Color3.fromRGB(246, 176,  28), glyph = "⚡" },
	{ id = "bikes",  title = "BIKE SHOP",  sub = "Train while you sit", x =  142, z = 452, accent = Color3.fromRGB( 46, 168, 232), glyph = "🚲" },
}

return Shops
