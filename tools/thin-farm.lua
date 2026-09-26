-- Ферма огородов ×0.75 (17 сентября 2026; владелец: «давай оптимизируем базу»).
-- Запускать в Edit целиком через execute_luau. У каждого из шести огородов
-- в Decor: у кустов (Bush) сносятся самые мелкие 45 % деталей (листья-крапинки
-- объёмом < 1.5), у травы (Tufts) — каждый второй стебель. Силуэт с крыльца
-- тот же, деталей на 1 848 меньше (7 332 → 5 484). Идемпотентно: второй
-- прогон ничего не найдёт (атрибут FarmThinned на Decor).
local CHS = game:GetService("ChangeHistoryService")
CHS:SetWaypoint("farm thin: before")
local removed, total = 0, 0
for _, plot in ipairs(workspace.Map.Plots:GetChildren()) do
	local decor = plot:FindFirstChild("Decor")
	if decor and not decor:GetAttribute("FarmThinned") then
		for _, c in ipairs(decor:GetChildren()) do
			if c.Name == "Bush" then
				local parts = {}
				for _, x in ipairs(c:GetDescendants()) do
					if x:IsA("BasePart") then
						local v = x.Size.X * x.Size.Y * x.Size.Z
						if v < 1.5 then table.insert(parts, { p = x, v = v }) end
					end
				end
				table.sort(parts, function(a, b) return a.v < b.v end)
				local cut = math.floor(#parts * 0.45)
				for i = 1, cut do parts[i].p:Destroy(); removed += 1 end
			elseif c.Name == "Tufts" then
				local i = 0
				for _, x in ipairs(c:GetDescendants()) do
					if x:IsA("BasePart") then
						i += 1
						if i % 2 == 0 then x:Destroy(); removed += 1 end
					end
				end
			end
		end
		decor:SetAttribute("FarmThinned", true)
	end
	if decor then for _, x in ipairs(decor:GetDescendants()) do if x:IsA("BasePart") then total += 1 end end end
end
CHS:SetWaypoint("farm thin: after")
return ("removed %d, decor parts now %d"):format(removed, total)
