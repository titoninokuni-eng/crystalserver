SpiritTalents = SpiritTalents or {}

local T = SpiritTalents
T.version = 2
T.opcode = 72
T.maxLevel = 100
T.maxTotal = 50
T.maxNeutral = 10
T.maxLegion = 40
T.legionChoiceLevel = 20
T.effectSubId = 9120
T.storage = {
	legion = 760001,
	piercingBonus = 760010,
	dodgeBonus = 760011,
	physicalDefenseReductionChance = 760012,
	magicDefenseReductionChance = 760013,
	physicalAttackReductionChance = 760014,
	magicAttackReductionChance = 760015,
	nodeBase = 760100,
}
T.keys = { legion = "spirit-talents.legion", history = "spirit-talents.history" }
T.legions = { neutral = 0, nature = 1, sun = 2, cosmos = 3, darkness = 4, frost = 5 }
T.legionNames = {
	[T.legions.neutral] = "Espirito",
	[T.legions.sun] = "Espirito Solar",
	[T.legions.nature] = "Espirito Primordial",
	[T.legions.frost] = "Espirito Nordico",
	[T.legions.cosmos] = "Espirito Cosmico",
	[T.legions.darkness] = "Espirito Sombrio",
}
T.nodes = {}

function T.record(player, action, detail)
	local previous = tostring(player:kv():get(T.keys.history) or "")
	local entry = string.format("%d:%s:%s", os.time(), action, detail)
	local history = previous == "" and entry or (previous .. ";" .. entry)
	if #history > 4000 then history = history:sub(#history - 3999) end
	player:kv():set(T.keys.history, history)
end

local neutralNames = {
	"Centelha Vital", "Reserva Astral", "Passo Etéreo", "Instinto", "Foco",
	"Vigor", "Clareza", "Impulso", "Tenacidade", "Percepcao",
	"Essencia Densa", "Mente Serena", "Fluxo", "Impacto", "Protecao",
	"Persistencia", "Convergencia", "Despertar", "Potencial", "Transcendencia",
}

local natureThemes = {
	{ "Seiva Ancestral", "maxHealth", 1 }, { "Fonte Silvestre", "maxMana", 1 },
	{ "Garras de Espinho", "melee", 1 }, { "Olhar do Predador", "distance", 1 },
	{ "Sabedoria do Bosque", "magic", 1 }, { "Passos de Fauno", "speed", 2 },
	{ "Casca Viva", "shield", 1 }, { "Semente Renovadora", "healing", 1 },
	{ "Veneno Primordial", "earthDamage", 1 }, { "Raizes Profundas", "earthResist", 1 },
}

local neutralStarts = { [1] = true, [5] = true, [9] = true, [13] = true, [17] = true }
local neutralConnections = {
	[1] = { 2, 4 }, [2] = { 1, 3 }, [3] = { 2, 4 }, [4] = { 3, 1 },
	[5] = { 6, 8 }, [6] = { 5, 7 }, [7] = { 6, 8 }, [8] = { 7, 5 },
	[9] = { 10, 12 }, [10] = { 9, 11 }, [11] = { 10, 12 }, [12] = { 11, 9 },
	[13] = { 14, 16 }, [14] = { 13, 15 }, [15] = { 14, 16 }, [16] = { 15, 13 },
	[17] = { 18, 20 }, [18] = { 17, 19 }, [19] = { 18, 20 }, [20] = { 19, 17 },
}

local function addNode(node)
	T.nodes[node.id] = node
end

for id, name in ipairs(neutralNames) do
	local branchStart = math.floor((id - 1) / 4) * 4 + 1
	local layer = id - branchStart + 1
	local effectTypes = { "maxHealth", "maxMana", "speed", "melee", "magic" }
	addNode({
		id = id, legion = T.legions.neutral, layer = layer, x = math.floor((id - 1) / 4) + 1, y = layer,
		cost = layer * 100, prerequisite = nil, connections = neutralConnections[id], startsAtRoot = neutralStarts[id],
		name = name, description = "Fortalece a forma espiritual.",
		effect = { type = effectTypes[((id - 1) % #effectTypes) + 1], value = layer },
	})
end

for position = 1, 80 do
	local id = 20 + position
	local layer = math.floor((position - 1) / 10) + 1
	local theme = natureThemes[((position - 1) % #natureThemes) + 1]
	addNode({
		id = id, legion = T.legions.nature, layer = layer, x = ((position - 1) % 10) + 1, y = layer,
		cost = layer * 250, prerequisite = position > 10 and id - 10 or nil,
		name = string.format("%s %s", theme[1], ({ "I", "II", "III", "IV", "V", "VI", "VII", "VIII" })[layer]),
		description = "Manifestacao da Legiao Primordial.", effect = { type = theme[2], value = theme[3] * layer },
	})
end

function Player.getSpiritLegion(self)
	local legion = self:getStorageValue(T.storage.legion)
	if legion < 0 then
		legion = tonumber(self:kv():get(T.keys.legion)) or T.legions.neutral
		self:setStorageValue(T.storage.legion, legion)
	end
	return legion
end

function Player.chooseSpiritLegion(self, legion)
	legion = tonumber(legion)
	if self:getSpiritLegion() ~= T.legions.neutral
		or not T.legionNames[legion]
		or legion == T.legions.neutral
		or self:getLevel() < T.legionChoiceLevel then
		return false
	end
	self:setStorageValue(T.storage.legion, legion)
	T.record(self, "legion", tostring(legion))
	if SpiritAttributes and SpiritAttributes.onChooseLegion then
		SpiritAttributes.onChooseLegion(self, legion)
	end
	return true
end

function T.getLegionName(legion)
	return T.legionNames[legion] or "Espirito Desconhecido"
end

function Player.hasSpiritTalent(self, id)
	local storageId = T.storage.nodeBase + id
	if self:getStorageValue(storageId) == 1 then return true end
	-- One-time migration from the initial KV prototype.
	if self:kv():get("spirit-talents.node." .. id) == true then
		self:setStorageValue(storageId, 1)
		return true
	end
	return false
end

function T.getLearned(player)
	local learned, neutral, legion, spent = {}, 0, 0, 0
	for id, node in pairs(T.nodes) do
		if player:hasSpiritTalent(id) then
			learned[#learned + 1] = id
			spent = spent + node.cost
			if node.legion == T.legions.neutral then neutral = neutral + 1 else legion = legion + 1 end
		end
	end
	table.sort(learned)
	return learned, neutral, legion, spent
end

function T.learn(player, id)
	local node = T.nodes[tonumber(id)]
	if not node then return false, "No inexistente." end
	if player:hasSpiritTalent(node.id) then return false, "Este no ja esta ativo." end
	local learned, neutral, legion = T.getLearned(player)
	if #learned >= T.maxTotal then return false, "Limite total de 50 nos atingido." end
	if node.legion == T.legions.neutral and neutral >= T.maxNeutral then return false, "Limite de 10 nos neutros atingido." end
	if node.legion ~= T.legions.neutral then
		if player:getSpiritLegion() ~= node.legion then return false, "Este no pertence a outra legiao." end
		if legion >= T.maxLegion then return false, "Limite de 40 nos da legiao atingido." end
	end
	if node.legion == T.legions.neutral and not node.startsAtRoot then
		local hasConnectedTalent = false
		for _, connectedId in ipairs(node.connections or {}) do
			if player:hasSpiritTalent(connectedId) then
				hasConnectedTalent = true
				break
			end
		end
		if not hasConnectedTalent then return false, "Aprenda primeiro um no conectado." end
	elseif node.prerequisite and not player:hasSpiritTalent(node.prerequisite) then
		return false, "Pre-requisito nao aprendido."
	end
	if player:getSoulEssence() < node.cost then return false, "Soul Essence insuficiente." end
	if not player:removeSoulEssence(node.cost) then return false, "Falha ao debitar Soul Essence." end
	player:setStorageValue(T.storage.nodeBase + node.id, 1)
	T.record(player, "learn", string.format("%d,%d", node.id, node.cost))
	T.applyEffects(player)
	return true, node.name .. " ativado."
end

function T.getEffectTotals(player)
	local totals = {
		maxHealth = 0, maxMana = 0, speed = 0, melee = 0, distance = 0,
		magic = 0, shield = 0, attackPower = 0, defensePower = 0,
		physicalAttack = 0, magicAttack = 0, physicalDefense = 0,
		magicDefense = 0, earthDamage = 0, earthResist = 0,
		fireAttack = 0, fireDefense = 0, holyAttack = 0, holyDefense = 0,
		iceAttack = 0, iceDefense = 0, windAttack = 0, windDefense = 0,
		darkAttack = 0, darkDefense = 0, curseAttack = 0, curseDefense = 0,
		earthAttack = 0, earthDefense = 0, poisonAttack = 0, poisonDefense = 0,
		darkEnergyAttack = 0, darkEnergyDefense = 0,
		gravityAttack = 0, gravityDefense = 0,
		piercingChance = 0, dodgeChance = 0,
		physicalDefenseReductionChance = 0, magicDefenseReductionChance = 0,
		physicalAttackReductionChance = 0, magicAttackReductionChance = 0,
	}
	for id, node in pairs(T.nodes) do
		if player:hasSpiritTalent(id) and totals[node.effect.type] ~= nil then
			totals[node.effect.type] = totals[node.effect.type] + node.effect.value
		end
	end
	return totals
end

function T.applyEffects(player)
	player:removeCondition(CONDITION_ATTRIBUTES, CONDITIONID_DEFAULT, T.effectSubId)
	local totals = T.getEffectTotals(player)
	player:setStorageValue(T.storage.piercingBonus, math.max(0, totals.piercingChance))
	player:setStorageValue(T.storage.dodgeBonus, math.max(0, totals.dodgeChance))
	player:setStorageValue(T.storage.physicalDefenseReductionChance, math.max(0, totals.physicalDefenseReductionChance))
	player:setStorageValue(T.storage.magicDefenseReductionChance, math.max(0, totals.magicDefenseReductionChance))
	player:setStorageValue(T.storage.physicalAttackReductionChance, math.max(0, totals.physicalAttackReductionChance))
	player:setStorageValue(T.storage.magicAttackReductionChance, math.max(0, totals.magicAttackReductionChance))
	local condition = Condition(CONDITION_ATTRIBUTES, CONDITIONID_DEFAULT, T.effectSubId)
	condition:setParameter(CONDITION_PARAM_TICKS, -1)
	condition:setParameter(CONDITION_PARAM_STAT_MAXHITPOINTSPERCENT, 100 + totals.maxHealth)
	condition:setParameter(CONDITION_PARAM_STAT_MAXMANAPOINTSPERCENT, 100 + totals.maxMana)
	condition:setParameter(CONDITION_PARAM_SKILL_MELEEPERCENT, 100 + totals.melee)
	condition:setParameter(CONDITION_PARAM_SKILL_DISTANCEPERCENT, 100 + totals.distance)
	condition:setParameter(CONDITION_PARAM_SKILL_SHIELDPERCENT, 100 + totals.shield)
	condition:setParameter(CONDITION_PARAM_STAT_MAGICPOINTSPERCENT, 100 + totals.magic)
	condition:setParameter(CONDITION_PARAM_SPEED, totals.speed)
	player:addCondition(condition)
end

function T.respec(player)
	local learned, _, _, spent = T.getLearned(player)
	if #learned == 0 then return false, "Nao ha talentos para redistribuir." end
	local price = 1000 * #learned * #learned
	if not player:removeMoneyBank(price) then return false, "Ouro insuficiente para o respec." end
	for _, id in ipairs(learned) do
		player:setStorageValue(T.storage.nodeBase + id, -1)
		player:kv():remove("spirit-talents.node." .. id)
	end
	player:addSoulEssence(spent)
	T.record(player, "respec", string.format("%d,%d,%d", #learned, spent, price))
	T.applyEffects(player)
	return true, string.format("Respec concluido: %d Soul Essence devolvida por %d gold.", spent, price)
end
