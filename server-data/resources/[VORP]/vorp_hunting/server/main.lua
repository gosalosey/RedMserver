local VorpCore = exports.vorp_core:GetCore()

-- skills (sb_skills): XP for the work, and a small bonus at higher levels; does nothing if sb_skills is not running
local function skillOn() return GetResourceState('sb_skills') == 'started' end
local function skillAdd(src, s, n) if skillOn() then pcall(function() exports.sb_skills:Add(src, s, n) end) end end
local function skillPerk(src, s) if not skillOn() then return 1 end local ok, v = pcall(function() return exports.sb_skills:Perk(src, s) end) return ok and tonumber(v) or 1 end
local function skillLucky(src, s) if not skillOn() then return false end local ok, v = pcall(function() return exports.sb_skills:Lucky(src, s) end) return ok and v == true end

CreateThread(function()
	-- only register if jobs are actually goinbg to be used
	if VorpCore.RegisterJobs then
	   if Config.joblocked then
		  local jobs <const> = {}
		  for _, job in ipairs(Config.Butchers) do
			  if job.butcherjob and job.butcherjob ~= "" then
				  jobs[job.butcherjob] = {}
			  end
		  end

		  if next(jobs) then
			  VorpCore.RegisterJobs(jobs, GetCurrentResourceName())
		  end
	   end
	else
			--print("update vorp core register jobs not found")
	end		
end)

local function giveReward(_source, context, data, skipfinal)
	local Character = VorpCore.getUser(_source).getUsedCharacter

	if Config.joblocked then -- security check
		for _, value in ipairs(Config.Butchers) do
			if Character.job == value.butcherjob then
				TriggerClientEvent("vorp_hunting:lock", _source)
				VorpCore.NotifyObjective(_source, "is job locked", 4000)
				break
			end
		end
	end

	local money, gold, rolPoints, xp = 0, 0, 0, 0
	local givenItem, givenAmount, givenDisplay = {}, {}, {}
	local animal, found
	if context == "skinned" then
		animal = Config.SkinnableAnimals[data.model]
		if animal then
			found = true
			givenItem = animal.givenItem or {}
			givenAmount = animal.givenAmount or {}
			givenDisplay = animal.givenDisplay or {}
			money = animal.money or 0
			gold = animal.gold or 0
			rolPoints = animal.rolPoints or 0
			xp = animal.xp or 0
		end
	elseif context == "pelt" then
		animal = Config.Animals[data.model]
		if animal then
			found = true
			money = animal.money or 0
			gold = animal.gold or 0
			rolPoints = animal.rolPoints or 0
			xp = animal.xp or 0

			local multiplier = 1.0
			if (animal.poorQualityMultiplier and animal.poor) and (data.quality == animal.poor) then
				multiplier = animal.poorQualityMultiplier
			elseif (animal.goodQualityMultiplier and animal.good) and (data.quality == animal.good) then
				multiplier = animal.goodQualityMultiplier
			elseif (animal.perfectQualityMultiplier and animal.perfect) and (data.quality == animal.perfect) then
				multiplier = animal.perfectQualityMultiplier
			end

			money = money * multiplier
			gold = gold * multiplier
			rolPoints = rolPoints * multiplier
			xp = xp * multiplier
		end
	elseif context == "carcass" then
		animal = Config.Animals[data.model]
		if animal then
			found = true
			givenItem = animal.givenItem or {}
			givenAmount = animal.givenAmount or {}
			givenDisplay = animal.givenDisplay or {}
			money = animal.money or 0
			gold = animal.gold or 0
			rolPoints = animal.rolPoints or 0
			xp = animal.xp or 0
		end
	end

	if found then
		local tier                                      -- for sb_huntboard: 1 poor, 2 good, 3 perfect pelt
		if context == "pelt" and animal then
			tier = (data.quality == animal.perfect and 3) or (data.quality == animal.good and 2) or 1
		end
		TriggerEvent("sb_huntboard:sold", _source, animal.name, tier, context)
		money = money * skillPerk(_source, 'hunting')
		skillAdd(_source, 'hunting', context == 'skinned' and 5 or 12)
		local monies = {}
		local moneylinux = (math.floor(money * 100) / 100)
		if context ~= "skinned" and animal and animal.name and GetResourceState('sb_rol') == 'started' then pcall(function() exports.sb_rol:Hunted(_source, animal.name, context == "pelt" and data.quality == animal.perfect) end) end
		if money > 0 and context ~= "skinned" and not skipfinal and GetResourceState('sb_business') == 'started' then pcall(function() exports.sb_business:NpcSaleAt('butcher', _source, money) end) end
		if Config.Linux == true then
			if money ~= 0 then
				table.insert(monies, Config.Language.dollar .. moneylinux)
				Character.addCurrency(0, money)
			end
		else
			if money ~= 0 then
				table.insert(monies, Config.Language.dollar .. money)
				Character.addCurrency(0, money)
			end
		end

		if gold ~= 0 then
			table.insert(monies, gold .. " gold")
			Character.addCurrency(1, gold)
		end

		if rolPoints ~= 0 then
			table.insert(monies, rolPoints .. " rolPoints")
			Character.addCurrency(2, rolPoints)
		end

		if xp ~= 0 then
			Character.addXp(xp)
		end

		local Webhook = "" -- Set your webhook URL here


		if #monies > 0 then
			VorpCore.AddWebhook("Hunting", Webhook,
				GetPlayerName(_source) .. " " .. "player received" .. table.concat(monies, ", "), nil, nil, nil, nil, nil)
			VorpCore.NotifyObjective(_source, Config.Language.AnimalSold .. table.concat(monies, ", "), 4000)
		end

		if not skipfinal then
			local entity1 = NetworkGetEntityFromNetworkId(data.netid)
			DeleteEntity(entity1)
			TriggerClientEvent("vorp_hunting:finalizeReward", _source, data.entity, data.horse)
		end

		if #givenItem ~= #givenAmount then
			print('Error: Please ensure givenItem and givenAmount have the same length in the items config.')
		elseif (givenItem ~= nil) and (#givenItem > 0) then
			local formattedGivenItems = {}
			local total = 0

			for k, v in ipairs(givenItem) do
				local nmb = 0

				if type(givenAmount[k]) == "table" then
					nmb = math.random(tonumber(givenAmount[k][1]) or 0, tonumber(givenAmount[k][2]) or 1)
				else
					if givenAmount[k] > 0 then
						nmb = givenAmount[k]
					else
						nmb = math.random(Config.ItemQuantity.Min, Config.ItemQuantity.Max)
					end
				end

				formattedGivenItems[k] = {
					nmb = nmb,
					item = v
				}

				total = total + nmb

				-- Check if there is enough to add, if not send message
				local canCarryInv = exports.vorp_inventory:canCarryItem(_source, v, nmb)
				if not canCarryInv then
					VorpCore.NotifyObjective(_source, Config.Language.FullInventory, 4000)
					TriggerClientEvent("vorp_hunting:unlock", _source)
					return
				end
			end

			-- Give items
			local validDisplays = #givenItem == #givenDisplay
			local givenMsg = ""

			if #formattedGivenItems > 0 then
				if context == "skinned" then
					givenMsg = Config.Language.SkinnableAnimalstowed
				else
					givenMsg = "You received "
				end
				if not validDisplays then givenMsg = givenMsg .. "items..." end
			end

			for k, v in pairs(formattedGivenItems) do
				if validDisplays then
					if k > 1 then
						givenMsg = givenMsg .. Config.Language.join .. givenDisplay[k] .. ((v.nmb > 1) and "s" or "")
					else
						givenMsg = givenMsg .. givenDisplay[k] .. ((v.nmb > 1) and "s" or "")
					end
				end
				exports.vorp_inventory:addItem(_source, v.item, v.nmb)
			end

			if givenMsg ~= "" then
				VorpCore.AddWebhook("Hunting", Webhook, GetPlayerName(_source) .. " player received" .. givenMsg)
				VorpCore.NotifyRightTip(_source, givenMsg, 5000)
			end
		end
	end
	TriggerClientEvent("vorp_hunting:unlock", _source)
end

-- security: the client only says what it is selling. The server checks the player stands at a butcher (pelt / carcass),
-- the animal and pelt quality are real, and the event is not spammed. Skinning in the field is left as it was.
local lastReward = {}
local function atButcher(src)
	local ped = GetPlayerPed(src)
	if not ped or ped == 0 then return false end
	local p = GetEntityCoords(ped)
	for _, b in ipairs(Config.Butchers) do
		if #(p - b.coords) <= (b.radius or 3.0) + 7.0 then return true end
	end
	return false
end
RegisterServerEvent("vorp_hunting:giveReward", function(context, data, ...)
	local src = source
	if type(data) ~= "table" or (context ~= "pelt" and context ~= "carcass" and context ~= "skinned") then return end
	local now = GetGameTimer()
	if lastReward[src] and now - lastReward[src] < 1500 then TriggerClientEvent("vorp_hunting:unlock", src) return end
	lastReward[src] = now
	if context ~= "skinned" then
		if not atButcher(src) then TriggerClientEvent("vorp_hunting:unlock", src) return end
		local a = Config.Animals[data.model]
		if not a then TriggerClientEvent("vorp_hunting:unlock", src) return end
		if context == "pelt" and data.quality ~= a.poor and data.quality ~= a.good and data.quality ~= a.perfect then TriggerClientEvent("vorp_hunting:unlock", src) return end
		if context == "carcass" and data.netid then
			local ent = NetworkGetEntityFromNetworkId(data.netid)
			if ent and ent ~= 0 and DoesEntityExist(ent) then
				if #(GetEntityCoords(ent) - GetEntityCoords(GetPlayerPed(src))) > 15.0 then TriggerClientEvent("vorp_hunting:unlock", src) return end
			end
		end
	end
	giveReward(src, context, data)
end)
AddEventHandler("playerDropped", function() lastReward[source] = nil end)

-- the hunting wagon (sb_wagonwork): what a carcass or pelt is called, and selling it later with the same pay as by hand
local function known(context, model, quality)
	local a = Config.Animals[model]
	if not a then return nil end
	if context == "pelt" and (quality == nil or (quality ~= a.poor and quality ~= a.good and quality ~= a.perfect)) then return nil end
	return a
end
exports("AnimalName", function(context, model, quality) local a = known(context, model, quality) return a and a.name or nil end)
exports("SellStored", function(src, context, model, quality)
	if not known(context, model, quality) then return false end
	giveReward(src, context, { model = model, quality = quality }, true)
	return true
end)
