--!nocheck
-- ПЕРЕСБОРКА СТЕНДА. Запускается из командной строки Studio в режиме Edit
-- (вставить целиком, поправить последнюю строку). Берёт СВЕЖИЙ реестр
-- растений клонированием — `require` кеширует модуль на сессию, и без
-- клона стенд показывал бы старый код.
--
-- Что делает для каждого слота биома: сносит модель, стоящую на этом
-- постаменте (по положению, не по имени — имя могло смениться при
-- перестановке слотов), строит новую, увеличивает вдвое, сажает на
-- постамент по габаритной коробке, переписывает подпись-биллборд и плашку
-- на земле из `Testbed.Labels` по имени модели. Постамент семечка —
-- `SeedStands/Seed<slot>`, растения — `PlantStands/Plant<slot>`; плашка
-- семечка лежит на +46 по Z от постамента, растения — на +82.
--
--   rebuild(1, "1_MEADOW")                      -- весь ряд
--   rebuild(2, "2_TROPICS", { CocoaTree = true }) -- только названные

local RS = game:GetService("ReplicatedStorage")
local tb = workspace.Testbed
local Labels = require(tb.Labels)
local pc = RS.Shared.Plants:Clone()
pc.Parent = workspace
local ok, Plants = pcall(require, pc)
pc:Destroy()
if not ok then
	error("require failed: " .. tostring(Plants))
end
local Common = Plants.Common
Common.detail = 1

local function rebuild(biome, folderName, names)
	local f = tb[folderName]
	local set = Plants.biomes[biome]
	local out = {}
	-- Полная пересборка ряда после перестановки слотов: снести всё сразу.
	-- Иначе на постаменте, куда переехало другое растение, старый жилец
	-- остаётся стоять под новым — снос по постаменту ловит только модель,
	-- которая там стояла до перестановки, а не ту, что приехала.
	if not names then
		for _, ch in ipairs(f:GetChildren()) do
			if ch:IsA("Model") and (ch.Name:sub(1, 5) == "Seed_" or ch.Name:sub(1, 6) == "Plant_") then
				ch:Destroy()
			end
		end
	end
	for _, e in ipairs(set.order) do
		for kind, name in pairs({ seeds = e.seed, plants = e.plant }) do
			if not names or names[name] then
				local prefix = (kind == "seeds") and "Seed_" or "Plant_"
				local padName = ((kind == "seeds") and "Seed" or "Plant") .. e.slot
				local pad = f[(kind == "seeds") and "SeedStands" or "PlantStands"][padName]
				for _, ch in ipairs(f:GetChildren()) do
					if ch:IsA("Model") and ch.Name:sub(1, #prefix) == prefix then
						local cf = ch:GetBoundingBox()
						if math.abs(cf.Position.X - pad.Position.X) < 20 and math.abs(cf.Position.Z - pad.Position.Z) < 30 then
							ch:Destroy()
						end
					end
				end
				local model, err = Plants.build(biome, kind, name)
				if not model then
					out[#out + 1] = name .. " FAILED: " .. tostring(err)
				else
					model:ScaleTo(2)
					Common.seat(model, pad)
					model.Parent = f
					local cf, size = model:GetBoundingBox()
					local n = 0
					for _, d in ipairs(model:GetDescendants()) do
						if d:IsA("BasePart") then
							n += 1
						end
					end
					local label = Labels.names[name] or name
					for _, ch in ipairs(f:GetChildren()) do
						if ch.Name == "Tag" and math.abs(ch.Position.X - pad.Position.X) < 1 and math.abs(ch.Position.Z - pad.Position.Z) < 1 then
							ch.Position = Vector3.new(ch.Position.X, cf.Position.Y + size.Y / 2 + 14, ch.Position.Z)
							local t = ch:FindFirstChildWhichIsA("TextLabel", true)
							if t then
								t.Text = label
							end
						elseif ch.Name == "Plate" and math.abs(ch.Position.X - pad.Position.X) < 1 and ch.Size.X < 120 then
							local wantZ = (kind == "seeds") and (pad.Position.Z + 46) or (pad.Position.Z + 82)
							if math.abs(ch.Position.Z - wantZ) < 3 then
								local t = ch:FindFirstChildWhichIsA("TextLabel", true)
								if t then
									t.Text = label
								end
							end
						end
					end
					out[#out + 1] = ("%s %d parts %.0fx%.0fx%.0f"):format(name, n, size.X / 2, size.Y / 2, size.Z / 2)
				end
			end
		end
	end
	return table.concat(out, "\n")
end

print(rebuild(1, "1_MEADOW"))
