--!nonstrict
-- Площадка лавок: Testbed.SHOP_STYLES (Z −7000). Один ряд — все шесть
-- киосков площади из `ReplicatedStorage.Shared.ShopStand`, ровно то, что
-- сервер ставит на площадь, с кругом подхода и подписью. Первый заход
-- показывал три стиля (киоск, шатёр, автомат — в git до 71ffa5e);
-- владелец выбрал киоск и попросил «намного больше деталей», серые
-- постаменты из места снесены.
--
-- Запуск: скопировать ОДНИМ файлом в src/shared/ShopStyleTool.luau, дать
-- Rojo секунды две, в консоли Studio (Edit):
--   local c = game.ReplicatedStorage.Shared.ShopStyleTool:Clone(); c.Parent = workspace; require(c)(); c:Destroy()
-- после — файл удалить (файл, не папку). Смотреть со стороны большего Z.
return function()
	local RS = game:GetService("ReplicatedStorage")
	local ShopList = require(RS.Shared.Shops)
	-- клон, чтобы обойти кеш require после правки строителя
	local sc = RS.Shared.ShopStand:Clone(); sc.Parent = workspace
	local ShopStand = require(sc)

	local tb = workspace:FindFirstChild("Testbed") or workspace
	local old = tb:FindFirstChild("SHOP_STYLES"); if old then old:Destroy() end
	local root = Instance.new("Folder"); root.Name = "SHOP_STYLES"; root.Parent = tb
	local Z = -7000
	local floor = Instance.new("Part")
	floor.Name = "Floor"; floor.Anchored = true; floor.Size = Vector3.new(400, 1, 70)
	floor.Position = Vector3.new(0, 0.5, Z + 8); floor.Color = Color3.fromRGB(226, 222, 214); floor.Material = Enum.Material.Concrete; floor.Parent = root
	for _, spec in ipairs(ShopList.stands) do
		local m = Instance.new("Model"); m.Name = spec.id; m.Parent = root
		ShopStand.build(m, spec, CFrame.new(spec.x, 1, Z), { zone = true })
	end
	sc:Destroy()
	local n = 0
	for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
	print(("[ShopStyles] SHOP_STYLES built, %d parts"):format(n))
end
