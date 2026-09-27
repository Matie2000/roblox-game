--!nonstrict
-- Иконки интерфейса. Одно место на весь проект, как Audio для звука.
--
-- ОТКУДА ВЗЯТЫ. Два источника, и у них разная природа:
--
-- 1. «Free Icon Pack v3.1 (Basic)» @gvesster (сентябрь 2026, владелец
--    принёс архив: «более мультяшные и покрасивее»). ЦВЕТНЫЕ мультяшные
--    иконки с тёмной обводкой — вариант «1st Outline» (глянец + обводка,
--    под наш стиль «студы» с чёрными контурами). Залиты через upload_image
--    с локального http как есть, 256×256. Лицензия: коммерческое
--    использование разрешено, авторство по желанию; перекрашивать
--    и перепродавать нельзя. Цвет у них СВОЙ, поэтому color = белый —
--    ImageColor3 умножает, и белый ничего не меняет. Красить их кодом
--    нельзя: умножение на цвет только затемнит картинку.
--
-- 2. game-icons.net (CC BY 3.0) — ОДНОЦВЕТНЫЕ СИЛУЭТЫ, перекрашенные
--    в белый с полем ~8.6% (22 пикселя на 256, 44 на 512); цвет задаёт
--    код через color. Остались там, где в паке иконки нет: велосипед,
--    десять локаций индекса (кактус, папоротник, волна, лотос, гриб,
--    кольцо-планета, парящая платформа — в паке отсутствуют, а мешать
--    два стиля в одном ряду закладок нельзя), лейка, спринклер, теплица.
--    При публикации нужна строка авторства game-icons.net.
--
-- У силуэтов свой цвет, и он не равен цвету кнопки. Если иконка
-- сливается с фоном, менять надо ФОН, а не иконку.

local Icons = {}

-- id — залито в это место (placeId 125315137002891), поэтому играет сразу
-- и разрешений не требует.
Icons.list = {
	-- угол экрана (пак: часы, жёлтый кед, зелёные купюры, золотая монета)
	timer    = { id = "rbxassetid://139273494169120", color = Color3.fromRGB(255, 255, 255) },
	speed    = { id = "rbxassetid://70526331687398",  color = Color3.fromRGB(255, 255, 255) },
	money    = { id = "rbxassetid://137003881222340", color = Color3.fromRGB(255, 255, 255) },
	income   = { id = "rbxassetid://124429732184250", color = Color3.fromRGB(255, 255, 255) },

	-- левое меню (пак: золотой пакет, синяя книга, молния, красный подарок, шестерёнка)
	shop     = { id = "rbxassetid://109340757280114", color = Color3.fromRGB(255, 255, 255) },
	index    = { id = "rbxassetid://122371207751484", color = Color3.fromRGB(255, 255, 255) },
	speedup  = { id = "rbxassetid://75280866060452", color = Color3.fromRGB(255, 255, 255) },
	daily    = { id = "rbxassetid://104956556296559",  color = Color3.fromRGB(255, 255, 255) },
	settings = { id = "rbxassetid://79397469384882", color = Color3.fromRGB(255, 255, 255) },

	-- правое меню и прилавки (пак: колос — «растёт», рюкзак, сундук, зелёный
	-- домик — «мой огород», комета-трейл, лист, замок; велосипед — силуэт)
	seed     = { id = "rbxassetid://108262134788028",  color = Color3.fromRGB(255, 255, 255) },
	bag      = { id = "rbxassetid://95823981837050", color = Color3.fromRGB(255, 255, 255) },
	store    = { id = "rbxassetid://120581558718462", color = Color3.fromRGB(255, 255, 255) },
	plot     = { id = "rbxassetid://125224853501878", color = Color3.fromRGB(255, 255, 255) },
	trail    = { id = "rbxassetid://116874508210971", color = Color3.fromRGB(255, 255, 255) },
	bike     = { id = "rbxassetid://83113950380721",  color = Color3.fromRGB( 79, 184, 240) },
	-- гиря (game-icons.net, delapouite/weight, CC BY 3.0) — лавка и слот
	-- снарядов вместо велосипеда (26 сентября 2026)
	lift     = { id = "rbxassetid://105933944874821", color = Color3.fromRGB(255, 255, 255) },
	leaf     = { id = "rbxassetid://123448319822173", color = Color3.fromRGB(255, 255, 255) },
	-- семечко с ростком — своё, в стиле пака (tools/ui-art.py; в паке нет ни
	-- семечка, ни ростка): закладка и окно Seeds (27 сентября 2026)
	seedling = { id = "rbxassetid://109106580802734", color = Color3.fromRGB(255, 255, 255) },
	lock     = { id = "rbxassetid://75201843163864",  color = Color3.fromRGB(255, 255, 255) },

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

	-- Локации 9–10 (20 сентября 2026): Cosmos и Sky Islands. Тот же приём —
	-- game-icons.net, белые на прозрачном, залиты через upload_image
	-- с локального http: ringed-planet (Lorc), floating-platforms (Delapouite).
	biome9   = { id = "rbxassetid://105388335020138", color = Color3.fromRGB(190, 150, 255) },
	biome10  = { id = "rbxassetid://91720570142331",  color = Color3.fromRGB(255, 226, 120) },

	-- Гир и прочее. bat — меч из пака (биты там нет; на вывеске GEAR SHOP
	-- меч читается «оружие»), shovel — лопата из пака; остальное силуэты.
	bat         = { id = "rbxassetid://119453271949860",  color = Color3.fromRGB(255, 255, 255) },
	shovel      = { id = "rbxassetid://70851360249657", color = Color3.fromRGB(255, 255, 255) },
	sprinkler   = { id = "rbxassetid://71667147569563",  color = Color3.fromRGB( 95, 200, 255) },
	wateringcan = { id = "rbxassetid://77110281495151",  color = Color3.fromRGB(127, 212, 192) },
	greenhouse  = { id = "rbxassetid://72221157803245",  color = Color3.fromRGB(143, 216, 112) },
}

-- Есть ли такая иконка. По этому же признаку кирпичики отличают имя иконки
-- от эмодзи: у растений своих картинок пока нет, и там по-прежнему смайлик.
-- Значок Robux из того же пака: зелёный, с обводкой. Widgets.ROBUX_ICON
-- берёт его отсюда; штатный rbxasset://textures/ui/common/robux.png — запас.
Icons.robux = "rbxassetid://117883045023006"

function Icons.get(name: any)
	return type(name) == "string" and Icons.list[name] or nil
end

return Icons
