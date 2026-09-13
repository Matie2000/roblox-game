-- Площадка мутаций: Testbed.MUTATIONS, два ряда (золотая сакура и яблоня)
-- по семь колонок — без мутации и шесть мутаций из Seeds.mutations, каждая
-- с подписью «вид · мутация · ×множитель · шанс». Модели НЕ в масштабе
-- стенда (×2), а в высоту средней грядки, 36 студов: эффекты мутации
-- меряются от коробки модели, и судить о них надо в том размере, в каком
-- их увидит игрок. Вставить в консоль Studio целиком (режим Edit);
-- перестраивать после любой правки Plants/Mutate.luau.
local RS = game:GetService("ReplicatedStorage")
local pc = RS.Shared.Plants:Clone(); pc.Name = "PlantsMutClone"; pc.Parent = workspace
local Plants = require(pc)
local Mutate = require(pc.Mutate)
local Seeds = require(RS.Shared.Seeds:Clone())
local tb = workspace.Testbed
local old = tb:FindFirstChild("MUTATIONS"); if old then old:Destroy() end
local root = Instance.new("Folder"); root.Name = "MUTATIONS"; root.Parent = tb
local Z0 = -5940
local floor = Instance.new("Part")
floor.Name = "Floor"; floor.Anchored = true; floor.Size = Vector3.new(900, 1, 420)
floor.Position = Vector3.new(0, 0.5, Z0 - 90); floor.Color = Color3.fromRGB(60, 66, 80); floor.Material = Enum.Material.Slate
floor.Parent = root
local muts = { "none" }
for _, m in ipairs(Seeds.mutations) do if m.id ~= "none" then table.insert(muts, m.id) end end
local species = { { 5, "GoldenSakura", "Золотая сакура" }, { 1, "AppleTree", "Яблоня" } }
for r, sp in ipairs(species) do
	local z = Z0 - (r - 1) * 200
	for i, mut in ipairs(muts) do
		local x = -390 + (i - 1) * 130
		local stand = Instance.new("Part")
		stand.Name = "Stand"; stand.Anchored = true; stand.Shape = Enum.PartType.Cylinder
		stand.Size = Vector3.new(3.6, 90, 90); stand.CFrame = CFrame.new(x, 2.8, z) * CFrame.Angles(0, 0, math.rad(90))
		stand.Color = Color3.fromRGB(84, 90, 108); stand.Material = Enum.Material.Concrete; stand.Parent = root
		local m = Plants.build(sp[1], "plants", sp[2])
		if m then
			Mutate.apply(m, mut, { lights = true, rate = 1.5 })
			local _, natural = m:GetBoundingBox()
			m:ScaleTo(36 / natural.Y)
			local cf, size = m:GetBoundingBox()
			m:PivotTo(m:GetPivot() + Vector3.new(x - cf.X, 4.6 - (cf.Y - size.Y / 2), z - cf.Z))
			for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.Anchored = true; d.CanCollide = false end end
			m.Name = ("%s_%s"):format(sp[2], mut)
			m.Parent = root
			local tag = Instance.new("Part"); tag.Name = "Tag"; tag.Anchored = true; tag.Transparency = 1; tag.CanCollide = false
			tag.Size = Vector3.new(1, 1, 1); tag.Position = Vector3.new(x, size.Y + 12, z); tag.Parent = root
			local gui = Instance.new("BillboardGui"); gui.Size = UDim2.fromOffset(220, 56); gui.AlwaysOnTop = false; gui.MaxDistance = 420; gui.Adornee = tag; gui.Parent = tag
			local mm = Seeds.mutation(mut)
			local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.fromScale(1, 1); lbl.BackgroundTransparency = 1; lbl.TextScaled = true
			lbl.Font = Enum.Font.FredokaOne; lbl.TextColor3 = mm.color
			lbl.Text = ("%s · %s\n×%d · %.1f%%"):format(sp[3], mm.label, mm.mult, mm.weight / Seeds.mutationTotal * 100)
			lbl.Parent = gui
			local st = Instance.new("UIStroke"); st.Thickness = 3; st.Color = Color3.fromRGB(8, 12, 18); st.Parent = lbl
		end
	end
end
pc:Destroy()
print("MUTATIONS rebuilt")
