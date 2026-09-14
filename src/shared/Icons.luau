--!nonstrict
-- Иконки интерфейса. Одно место на весь проект, как Audio для звука.
--
-- ОТКУДА ВЗЯТЫ. Два бесплатных набора: game-icons.net (4180 штук, CC BY 3.0)
-- и Kenney Game Icons (общественное достояние). Оба отдают ОДНОЦВЕТНЫЕ
-- СИЛУЭТЫ, цветных версий там нет вообще.
--
-- ПОЭТОМУ СИЛУЭТ БЕЛЫЙ, А ЦВЕТ ЗАДАЁТ КОД. Исходники чёрные, а Roblox
-- красит картинку УМНОЖЕНИЕМ через ImageColor3: чёрное умножается в чёрное
-- при любом цвете. Перед загрузкой каждый силуэт перекрашен в белый
-- с сохранением альфы и вписан в 256×256 с полем в 22 пикселя — иконка
-- сидит в тёмном гнезде, и вплотную к рамке ей тесно.
--
-- У КАЖДОЙ ИКОНКИ СВОЙ ЦВЕТ, И ОН НЕ РАВЕН ЦВЕТУ КНОПКИ. Шестерёнка серая,
-- деньги зелёные, велосипед синий. Если иконка сливается с фоном, под
-- которым лежит, менять надо ФОН, а не иконку: гнездо темнеет до нейтрального.
-- Отсюда правило для витрин — гнездо карточки больше не подкрашивается
-- цветом товара, иначе жёлтая молния тонула бы в жёлтом гнезде.

local Icons = {}

-- id — залито в это место (placeId 125315137002891), поэтому играет сразу
-- и разрешений не требует.
Icons.list = {
	-- угол экрана
	timer    = { id = "rbxassetid://109640664670244", color = Color3.fromRGB(240, 210, 122) },
	speed    = { id = "rbxassetid://75959933623132",  color = Color3.fromRGB(127, 212, 255) },
	money    = { id = "rbxassetid://112904527925948", color = Color3.fromRGB( 95, 216, 106) },
	income   = { id = "rbxassetid://129521059256268", color = Color3.fromRGB(168, 232,  92) },

	-- левое меню
	shop     = { id = "rbxassetid://135080771997767", color = Color3.fromRGB(214, 226, 245) },
	index    = { id = "rbxassetid://102430318626065", color = Color3.fromRGB(126, 200, 250) },
	speedup  = { id = "rbxassetid://129858961163429", color = Color3.fromRGB(255, 195,  61) },
	daily    = { id = "rbxassetid://88974752661407",  color = Color3.fromRGB(255, 122, 122) },
	settings = { id = "rbxassetid://135355020076208", color = Color3.fromRGB(154, 166, 189) },

	-- правое меню и прилавки
	seed     = { id = "rbxassetid://74782772668166",  color = Color3.fromRGB(143, 224, 112) },
	bag      = { id = "rbxassetid://103075298069950", color = Color3.fromRGB(232, 148,  74) },
	store    = { id = "rbxassetid://126833431982884", color = Color3.fromRGB(192, 138,  80) },
	plot     = { id = "rbxassetid://133880310605947", color = Color3.fromRGB(232, 192,  90) },
	trail    = { id = "rbxassetid://106704416652038", color = Color3.fromRGB(197, 140, 255) },
	bike     = { id = "rbxassetid://83113950380721",  color = Color3.fromRGB( 79, 184, 240) },
	leaf     = { id = "rbxassetid://140326503431168", color = Color3.fromRGB( 79, 175,  63) },
	lock     = { id = "rbxassetid://93767049138182",  color = Color3.fromRGB(138, 147, 166) },

	-- Локации — закладки индекса (сентябрь 2026, «обнови иконки индекса»:
	-- прежде стояли смайлики). game-icons.net, белые на прозрачном, залиты
	-- через upload_image с локального http: wheat, cactus, fern, wave-crest,
	-- lotus-flower, spotted-mushroom, crystal-growth, volcano.
	biome1   = { id = "rbxassetid://94822793550183",  color = Color3.fromRGB(240, 208,  96) },
	biome2   = { id = "rbxassetid://123604121709825", color = Color3.fromRGB(240, 186, 110) },
	biome3   = { id = "rbxassetid://95291821422128",  color = Color3.fromRGB(110, 220, 110) },
	biome4   = { id = "rbxassetid://125048812912486", color = Color3.fromRGB( 96, 200, 250) },
	biome5   = { id = "rbxassetid://137335478471529", color = Color3.fromRGB(255, 160, 200) },
	biome6   = { id = "rbxassetid://117017136050150", color = Color3.fromRGB(210, 130, 255) },
	biome7   = { id = "rbxassetid://140195853566276", color = Color3.fromRGB(160, 230, 255) },
	biome8   = { id = "rbxassetid://97937344080565",  color = Color3.fromRGB(255, 150,  70) },

	-- Товары панели SHOP. Сама панель пока макет с выдуманным набором,
	-- и когда набор станет настоящим, часть этих строк уедет вместе с ним.
	bat         = { id = "rbxassetid://71282852991824",  color = Color3.fromRGB(216, 164, 106) },
	shovel      = { id = "rbxassetid://130986499050197", color = Color3.fromRGB(200, 210, 224) },
	sprinkler   = { id = "rbxassetid://71667147569563",  color = Color3.fromRGB( 95, 200, 255) },
	wateringcan = { id = "rbxassetid://77110281495151",  color = Color3.fromRGB(127, 212, 192) },
	greenhouse  = { id = "rbxassetid://72221157803245",  color = Color3.fromRGB(143, 216, 112) },
}

-- Есть ли такая иконка. По этому же признаку кирпичики отличают имя иконки
-- от эмодзи: у растений своих картинок пока нет, и там по-прежнему смайлик.
function Icons.get(name: any)
	return type(name) == "string" and Icons.list[name] or nil
end

return Icons
