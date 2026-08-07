SpiritTalents = SpiritTalents or {}

local T = SpiritTalents
T.version = 6
T.opcode = 72
T.maxLevel = 100
T.maxTotal = 50
T.maxNeutral = 10
T.maxLegion = 40
T.legionChoiceLevel = 20
T.effectSubId = 9120
T.regenerationSubId = 9121
T.speedSubId = 9122
T.storage = {
	legion = 760001,
	piercingBonus = 760010,
	dodgeBonus = 760011,
	physicalDefenseReductionChance = 760012,
	magicDefenseReductionChance = 760013,
	physicalAttackReductionChance = 760014,
	magicAttackReductionChance = 760015,
	attackPowerBonus = 760016,
	defensePowerBonus = 760017,
	physicalAttackBonus = 760018,
	magicAttackBonus = 760019,
	physicalDefenseBonus = 760020,
	magicDefenseBonus = 760021,
	attackSpeedBonus = 760022,
	healthRegeneration = 760023,
	manaRegeneration = 760024,
	physicalAttackPercent = 760025,
	magicAttackPercent = 760026,
	physicalDefensePercent = 760027,
	criticalChanceBonus = 760028,
	criticalDamageBonus = 760029,
	lifeLeechAmount = 760030,
	manaLeechAmount = 760031,
	elementAttackBase = 761000,
	elementDefenseBase = 761100,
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

local neutralNodes = {
	{ "Vitalidade", 100, "maxHealth", 1, "+1% de Vida Maxima" },
	{ "Reserva Astral", 250, "maxMana", 1, "+1% de Mana Maxima" },
	{ "Resistencia Elemental", 500, "allElementDefense", 1, "+1% em todas as Defesas Elementais" },
	{ "Agilidade de Combate", 250, "attackSpeed", 100, "+1% de Velocidade de Ataque" },
	{ "Foco Astral", 100, "maxMana", 1, "+1% de Mana Maxima" },
	{ "Ruina Mistica", 250, "magicDefenseReductionChance", 100, "1% de chance de reduzir a Defesa Magica do alvo em qualquer ataque" },
	{ "Fratura Corporal", 500, "physicalDefenseReductionChance", 100, "1% de chance de reduzir a Defesa Fisica do alvo em qualquer ataque" },
	{ "Precisao Critica", 250, "criticalChance", 100, "+1% de Chance Critica" },
	{ "Couraca", 100, "physicalDefensePercent", 100, "+1% de Defesa Fisica" },
	{ "Mente Expandida", 250, "maxMana", 2, "+2% de Mana Maxima" },
	{ "Instinto Evasivo", 500, "dodgeChance", 100, "+1% de Chance de Evasao" },
	{ "Manto Elemental", 250, "allElementDefense", 1, "+1% em todas as Defesas Elementais" },
	{ "Essencia Vital", 100, "maxHealth", 1, "+1% de Vida Maxima" },
	{ "Fluxo de Mana", 250, "manaRegenerationPercent", 1, "+1% da Mana Maxima regenerada por segundo" },
	{ "Drenagem Astral", 500, "manaLeechAmount", 100, "+1% de Drenagem de Mana" },
	{ "Impacto Critico", 250, "criticalDamage", 100, "+1% de Dano Critico" },
	{ "Passo Etereo", 100, "speed", 10, "+10 de Velocidade" },
	{ "Potencia Mistica", 250, "magicAttackPercent", 100, "+1% de Dano Magico" },
	{ "Vampirismo", 500, "lifeLeechAmount", 100, "+1% de Vampirismo" },
	{ "Potencia Corporal", 250, "physicalAttackPercent", 100, "+1% de Dano Fisico" },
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

for id, definition in ipairs(neutralNodes) do
	local branchStart = math.floor((id - 1) / 4) * 4 + 1
	local layer = id - branchStart + 1
	addNode({
		id = id, legion = T.legions.neutral, layer = layer, x = math.floor((id - 1) / 4) + 1, y = layer,
		cost = definition[2], prerequisite = nil, connections = neutralConnections[id], startsAtRoot = neutralStarts[id],
		name = definition[1], description = definition[5],
		effect = { type = definition[3], value = definition[4] },
	})
end

-- Primordial vertical tree (bottom to top). Tier 7 deliberately has four
-- terminal alternatives (83-86), keeping the legion catalog at exactly 80
-- nodes while the remaining 28 tier-7 nodes merge into 14 tier-8 nodes.
local primordialTiers = {
	{ 21, 21 }, { 22, 23 }, { 24, 26 }, { 27, 30 },
	{ 31, 38 }, { 39, 54 }, { 55, 86 }, { 87, 100 },
}

local primordialParents = {
	[22] = { 21 }, [23] = { 21 },
	[24] = { 22 }, [25] = { 22, 23 }, [26] = { 23 },
	[27] = { 24 }, [28] = { 24, 25 }, [29] = { 25, 26 }, [30] = { 26 },
}

for parent = 27, 30 do
	local firstChild = 31 + (parent - 27) * 2
	primordialParents[firstChild] = { parent }
	primordialParents[firstChild + 1] = { parent }
end
for parent = 31, 38 do
	local firstChild = 39 + (parent - 31) * 2
	primordialParents[firstChild] = { parent }
	primordialParents[firstChild + 1] = { parent }
end
for parent = 39, 54 do
	local firstChild = 55 + (parent - 39) * 2
	primordialParents[firstChild] = { parent }
	primordialParents[firstChild + 1] = { parent }
end
for child = 87, 100 do
	local firstParent = 55 + (child - 87) * 2
	primordialParents[child] = { firstParent, firstParent + 1 }
end

for tier, range in ipairs(primordialTiers) do
	for id = range[1], range[2] do
		local position = id - 20
		local theme = natureThemes[((position - 1) % #natureThemes) + 1]
		addNode({
			id = id, legion = T.legions.nature, layer = tier,
			x = id - range[1] + 1, y = tier, cost = tier * 250,
			prerequisites = primordialParents[id],
			name = string.format("%s T%d", theme[1], tier),
			description = "Manifestacao da Legiao Primordial.",
			effect = { type = theme[2], value = theme[3] * tier },
		})
	end
end

-- The remaining legions reuse the validated 80-node/8-tier graph. Their
-- effects are intentionally data-driven placeholders and can be rebalanced
-- without changing persistence, IDs or prerequisite validation.
local legionCatalogs = {
	{
		first = 101, legion = T.legions.sun, label = "Solar",
		themes = {
			{ "Chama Ascendente", "attackPower", 1 }, { "Luz Incandescente", "magicAttack", 1 },
			{ "Furia Solar", "fireAttack", 1 }, { "Julgamento Luminoso", "holyAttack", 1 },
			{ "Coracao Radiante", "maxHealth", 1 }, { "Manto de Brasas", "physicalDefense", 1 },
			{ "Escudo Sagrado", "magicDefense", 1 }, { "Pele Ignea", "fireDefense", 1 },
			{ "Bencao da Aurora", "holyDefense", 1 }, { "Raio Perfurante", "piercingChance", 1 },
		},
	},
	{
		first = 181, legion = T.legions.cosmos, label = "Cosmica",
		themes = {
			{ "Pulso Estelar", "magicAttack", 1 }, { "Materia Escura", "darkEnergyAttack", 1 },
			{ "Poco Gravitacional", "gravityAttack", 1 }, { "Reserva Astral", "maxMana", 1 },
			{ "Passo Dimensional", "speed", 2 }, { "Mente do Infinito", "magicDefense", 1 },
			{ "Vazio Protetor", "darkEnergyDefense", 1 }, { "Orbita Estavel", "gravityDefense", 1 },
			{ "Desvio Espacial", "dodgeChance", 1 }, { "Convergencia", "attackPower", 1 },
		},
	},
	{
		first = 261, legion = T.legions.darkness, label = "Sombria",
		themes = {
			{ "Pacto Sombrio", "attackPower", 1 }, { "Toque da Morte", "darkAttack", 1 },
			{ "Marca Maldita", "curseAttack", 1 }, { "Sangue Profano", "maxHealth", 1 },
			{ "Golpe Oculto", "piercingChance", 1 }, { "Forma de Sombra", "dodgeChance", 1 },
			{ "Manto Escuro", "darkDefense", 1 }, { "Selo Amaldicoado", "curseDefense", 1 },
			{ "Fraqueza Corporal", "physicalAttackReductionChance", 1 },
			{ "Ruina Mistica", "magicDefenseReductionChance", 1 },
		},
	},
	{
		first = 341, legion = T.legions.frost, label = "Nordica",
		themes = {
			{ "Forca do Inverno", "defensePower", 1 }, { "Lamina Glacial", "iceAttack", 1 },
			{ "Sopro Boreal", "windAttack", 1 }, { "Sangue de Gigante", "maxHealth", 1 },
			{ "Couraca Runica", "physicalDefense", 1 }, { "Vontade Ancestral", "magicDefense", 1 },
			{ "Pele de Gelo", "iceDefense", 1 }, { "Manto dos Ventos", "windDefense", 1 },
			{ "Passo na Nevasca", "dodgeChance", 1 },
			{ "Impacto Congelante", "physicalDefenseReductionChance", 1 },
		},
	},
}

for _, catalog in ipairs(legionCatalogs) do
	local shift = catalog.first - 21
	for tier, range in ipairs(primordialTiers) do
		for relativeId = range[1], range[2] do
			local id = relativeId + shift
			local position = relativeId - 20
			local theme = catalog.themes[((position - 1) % #catalog.themes) + 1]
			local prerequisites
			if primordialParents[relativeId] then
				prerequisites = {}
				for _, parentId in ipairs(primordialParents[relativeId]) do
					prerequisites[#prerequisites + 1] = parentId + shift
				end
			end
			addNode({
				id = id, legion = catalog.legion, layer = tier,
				x = relativeId - range[1] + 1, y = tier, cost = tier * 250,
				prerequisites = prerequisites,
				name = string.format("%s T%d", theme[1], tier),
				description = string.format("Manifestacao da Legiao %s.", catalog.label),
				effect = { type = theme[2], value = theme[3] * tier },
			})
		end
	end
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
	elseif node.prerequisites then
		local hasPreviousConnection = false
		for _, prerequisiteId in ipairs(node.prerequisites) do
			if player:hasSpiritTalent(prerequisiteId) then
				hasPreviousConnection = true
				break
			end
		end
		if not hasPreviousConnection then return false, "Aprenda primeiro um no conectado da camada anterior." end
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
		allElementDefense = 0,
		piercingChance = 0, dodgeChance = 0,
		physicalDefenseReductionChance = 0, magicDefenseReductionChance = 0,
		physicalAttackReductionChance = 0, magicAttackReductionChance = 0,
		attackSpeed = 0, healthRegeneration = 0, manaRegeneration = 0, manaRegenerationPercent = 0,
		maxHealthFlat = 0, maxManaFlat = 0,
		physicalAttackPercent = 0, magicAttackPercent = 0, physicalDefensePercent = 0,
		criticalChance = 0, criticalDamage = 0,
		lifeLeechAmount = 0, manaLeechAmount = 0,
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
	player:setStorageValue(T.storage.attackPowerBonus, math.max(0, totals.attackPower))
	player:setStorageValue(T.storage.defensePowerBonus, math.max(0, totals.defensePower))
	player:setStorageValue(T.storage.physicalAttackBonus, math.max(0, totals.physicalAttack))
	player:setStorageValue(T.storage.magicAttackBonus, math.max(0, totals.magicAttack))
	player:setStorageValue(T.storage.physicalDefenseBonus, math.max(0, totals.physicalDefense))
	player:setStorageValue(T.storage.magicDefenseBonus, math.max(0, totals.magicDefense))
	player:setStorageValue(T.storage.attackSpeedBonus, math.max(0, totals.attackSpeed))
	player:setStorageValue(T.storage.physicalAttackPercent, math.max(0, totals.physicalAttackPercent))
	player:setStorageValue(T.storage.magicAttackPercent, math.max(0, totals.magicAttackPercent))
	player:setStorageValue(T.storage.physicalDefensePercent, math.max(0, totals.physicalDefensePercent))
	player:setStorageValue(T.storage.criticalChanceBonus, math.max(0, totals.criticalChance))
	player:setStorageValue(T.storage.criticalDamageBonus, math.max(0, totals.criticalDamage))
	player:setStorageValue(T.storage.lifeLeechAmount, math.max(0, totals.lifeLeechAmount))
	player:setStorageValue(T.storage.manaLeechAmount, math.max(0, totals.manaLeechAmount))
	player:setStorageValue(T.storage.healthRegeneration, math.max(0, totals.healthRegeneration))
	local manaRegeneration = math.max(0, totals.manaRegeneration)
	local elementalTypes = {
		"wind", "fire", "holy", "ice", "dark",
		"curse", "earth", "poison", "darkEnergy", "gravity",
	}
	for index, key in ipairs(elementalTypes) do
		local attack = totals[key .. "Attack"] or 0
		local defense = (totals[key .. "Defense"] or 0) + totals.allElementDefense
		if key == "earth" then
			attack = attack + (totals.earthDamage or 0)
			defense = defense + (totals.earthResist or 0)
		end
		player:setStorageValue(T.storage.elementAttackBase + index - 1, attack)
		player:setStorageValue(T.storage.elementDefenseBase + index - 1, defense)
	end
	local condition = Condition(CONDITION_ATTRIBUTES, CONDITIONID_DEFAULT, T.effectSubId)
	condition:setParameter(CONDITION_PARAM_TICKS, -1)
	condition:setParameter(CONDITION_PARAM_STAT_MAXHITPOINTSPERCENT, 100 + totals.maxHealth)
	condition:setParameter(CONDITION_PARAM_STAT_MAXMANAPOINTSPERCENT, 100 + totals.maxMana)
	condition:setParameter(CONDITION_PARAM_STAT_MAXHITPOINTS, totals.maxHealthFlat)
	condition:setParameter(CONDITION_PARAM_STAT_MAXMANAPOINTS, totals.maxManaFlat)
	condition:setParameter(CONDITION_PARAM_SKILL_MELEEPERCENT, 100 + totals.melee)
	condition:setParameter(CONDITION_PARAM_SKILL_DISTANCEPERCENT, 100 + totals.distance)
	condition:setParameter(CONDITION_PARAM_SKILL_SHIELDPERCENT, 100 + totals.shield)
	condition:setParameter(CONDITION_PARAM_STAT_MAGICPOINTSPERCENT, 100 + totals.magic)
	player:addCondition(condition)
	player:removeCondition(CONDITION_HASTE, CONDITIONID_DEFAULT, T.speedSubId)
	if totals.speed > 0 then
		local speed = Condition(CONDITION_HASTE, CONDITIONID_DEFAULT, T.speedSubId)
		speed:setParameter(CONDITION_PARAM_TICKS, -1)
		speed:setParameter(CONDITION_PARAM_SPEED, totals.speed)
		player:addCondition(speed)
	end
	if totals.manaRegenerationPercent > 0 then
		manaRegeneration = manaRegeneration + math.max(1, math.floor(player:getMaxMana() * totals.manaRegenerationPercent / 100 + 0.5))
	end
	player:setStorageValue(T.storage.manaRegeneration, manaRegeneration)
	player:removeCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT, T.regenerationSubId)
	if totals.healthRegeneration > 0 or manaRegeneration > 0 then
		local regeneration = Condition(CONDITION_REGENERATION, CONDITIONID_DEFAULT, T.regenerationSubId)
		regeneration:setParameter(CONDITION_PARAM_TICKS, -1)
		regeneration:setParameter(CONDITION_PARAM_HEALTHTICKS, 1000)
		regeneration:setParameter(CONDITION_PARAM_HEALTHGAIN, totals.healthRegeneration)
		regeneration:setParameter(CONDITION_PARAM_MANATICKS, 1000)
		regeneration:setParameter(CONDITION_PARAM_MANAGAIN, manaRegeneration)
		player:addCondition(regeneration)
	end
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
