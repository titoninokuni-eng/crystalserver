SpiritAttributes = SpiritAttributes or {}

local A = SpiritAttributes

-- All balance-sensitive defaults live here. Internal percentage values use
-- hundredths (1000 = 10.00%) to match the Crystal combat engine.
A.config = {
	baseAttackPower = 10,
	baseDefensePower = 10,
	baseHealth = 150,
	baseMana = 150,
	baseCriticalChance = 1000,
	baseCriticalDamage = 3500,
	basePiercingChance = 200,
	baseDodgeChance = 200,
	basePhysicalDefenseReductionChance = 0,
	baseMagicDefenseReductionChance = 0,
	basePhysicalAttackReductionChance = 0,
	baseMagicAttackReductionChance = 0,
	baseAttackSpeed = 2000,
	-- Crystal adds two speed points at level 1, so base 208 displays as 210.
	baseMovementSpeed = 210,
	defensePercentPerPoint = 1,
	maximumDefensePercent = 80,
}

-- Stable logical damage schools. The legion names are presentation names;
-- persisted legion IDs remain unchanged for backward compatibility.
A.elements = {
	{ key = "fire", label = "Fogo", legion = "Fogo", native = true },
	{ key = "holy", label = "Holy", legion = "Fogo", native = true },
	{ key = "ice", label = "Gelo", legion = "Nordica", native = true },
	{ key = "wind", label = "Vento", legion = "Nordica", native = false },
	{ key = "dark", label = "Dark", legion = "Sombras", native = true },
	{ key = "curse", label = "Maldicoes", legion = "Sombras", native = false },
	{ key = "earth", label = "Terra", legion = "Primordial", native = true },
	{ key = "poison", label = "Veneno", legion = "Primordial", native = false },
	{ key = "darkEnergy", label = "Energia Escura", legion = "Vazio", native = true },
	{ key = "gravity", label = "Gravidade", legion = "Vazio", native = false },
}

-- Gains applied for each level reached. Level 1 starts from the configured
-- bases; levels 2 through 20 always use the neutral Spirit row.
A.levelGrowth = {
	[0] = { attackPower = 1, defensePower = 1, health = 5, mana = 5 },
	[1] = { attackPower = 1, defensePower = 3, health = 15, mana = 5 }, -- Primordial
	[2] = { attackPower = 3, defensePower = 1, health = 8, mana = 12 }, -- Solar
	[3] = { attackPower = 2, defensePower = 2, health = 1, mana = 19 }, -- Cosmico
	[4] = { attackPower = 3, defensePower = 1, health = 12, mana = 8 }, -- Sombrio
	[5] = { attackPower = 2, defensePower = 2, health = 10, mana = 10 }, -- Nordico
}

A.vocationByLegion = {
	[0] = 0,
	[1] = 2, -- Primordial
	[2] = 1, -- Solar
	[3] = 4, -- Cosmico
	[4] = 9, -- Sombrio
	[5] = 3, -- Nordico
}

function A.syncVocation(player, forcedLegion)
	local legion = forcedLegion or player:getSpiritLegion()
	local vocationId = A.vocationByLegion[legion] or 0
	if player:getVocation():getId() ~= vocationId then
		player:setVocation(Vocation(vocationId))
	end
	return vocationId
end

function A.getGrowthForLevel(player, reachedLevel, forcedLegion)
	if reachedLevel <= 20 then
		return A.levelGrowth[0]
	end
	local legion = forcedLegion or player:getSpiritLegion()
	return A.levelGrowth[legion] or A.levelGrowth[0]
end

function A.getProgressionTotals(player)
	local totals = { attackPower = 0, defensePower = 0 }
	for reachedLevel = 2, player:getLevel() do
		local growth = A.getGrowthForLevel(player, reachedLevel)
		totals.attackPower = totals.attackPower + growth.attackPower
		totals.defensePower = totals.defensePower + growth.defensePower
	end
	return totals
end

-- If a player managed to pass level 20 before choosing, convert the neutral
-- HP/Mana gains for those levels to the newly selected legion exactly once.
function A.onChooseLegion(player, legion)
	A.syncVocation(player, legion)
	local levelsAfterChoice = math.max(0, player:getLevel() - 20)
	if levelsAfterChoice == 0 then
		return
	end
	local neutral = A.levelGrowth[0]
	local chosen = A.levelGrowth[legion]
	local healthDelta = (chosen.health - neutral.health) * levelsAfterChoice
	local manaDelta = (chosen.mana - neutral.mana) * levelsAfterChoice
	player:setMaxHealth(player:getMaxHealth() + healthDelta)
	player:setMaxMana(player:getMaxMana() + manaDelta)
	player:addHealth(math.max(0, healthDelta))
	player:addMana(math.max(0, manaDelta))
end

local function talentTotals(player)
	if SpiritTalents and SpiritTalents.getEffectTotals then
		return SpiritTalents.getEffectTotals(player)
	end
	return {}
end

function A.get(player)
	local talents = talentTotals(player)
	local progression = A.getProgressionTotals(player)
	local attackPower = A.config.baseAttackPower + progression.attackPower + (talents.attackPower or 0)
	local defensePower = A.config.baseDefensePower + progression.defensePower + (talents.defensePower or 0)
	local physicalAttack = attackPower + (talents.physicalAttack or 0)
	local magicAttack = attackPower + (talents.magicAttack or 0)
	local physicalDefense = defensePower + (talents.physicalDefense or 0)
	local magicDefense = defensePower + (talents.magicDefense or 0)
	local vocation = player:getVocation()

	-- Keep bonuses granted by equipment and talents above the native spirit bases.
	local criticalChanceBonus = math.max(0, player:getSkillLevel(SKILL_CRITICAL_HIT_CHANCE) - A.config.baseCriticalChance)
	local criticalDamageBonus = math.max(0, player:getSkillLevel(SKILL_CRITICAL_HIT_DAMAGE) - A.config.baseCriticalDamage)

	local elementalAttack = {}
	local elementalDefense = {}
	for _, element in ipairs(A.elements) do
		elementalAttack[element.key] = talents[element.key .. "Attack"] or 0
		elementalDefense[element.key] = talents[element.key .. "Defense"] or 0
	end
	-- Compatibility with the first Nature/Primordial node definitions.
	elementalAttack.earth = elementalAttack.earth + (talents.earthDamage or 0)
	elementalDefense.earth = elementalDefense.earth + (talents.earthResist or 0)

	return {
		attackPower = attackPower,
		defensePower = defensePower,
		health = player:getHealth(),
		maxHealth = player:getMaxHealth(),
		mana = player:getMana(),
		maxMana = player:getMaxMana(),
		physicalAttack = physicalAttack,
		magicAttack = magicAttack,
		physicalDefense = physicalDefense,
		magicDefense = magicDefense,
		physicalReduction = math.min(A.config.maximumDefensePercent, physicalDefense * A.config.defensePercentPerPoint),
		magicReduction = math.min(A.config.maximumDefensePercent, magicDefense * A.config.defensePercentPerPoint),
		criticalChance = A.config.baseCriticalChance + criticalChanceBonus,
		criticalDamage = A.config.baseCriticalDamage + criticalDamageBonus,
		piercingChance = A.config.basePiercingChance + (talents.piercingChance or 0),
		dodgeChance = A.config.baseDodgeChance + (talents.dodgeChance or 0),
		physicalDefenseReductionChance = A.config.basePhysicalDefenseReductionChance + (talents.physicalDefenseReductionChance or 0),
		magicDefenseReductionChance = A.config.baseMagicDefenseReductionChance + (talents.magicDefenseReductionChance or 0),
		physicalAttackReductionChance = A.config.basePhysicalAttackReductionChance + (talents.physicalAttackReductionChance or 0),
		magicAttackReductionChance = A.config.baseMagicAttackReductionChance + (talents.magicAttackReductionChance or 0),
		attackSpeed = vocation:getAttackSpeed(),
		movementSpeed = player:getSpeed(),
		healthRegenerationAmount = vocation:getHealthGainAmount(),
		healthRegenerationTicks = vocation:getHealthGainTicks(),
		manaRegenerationAmount = vocation:getManaGainAmount(),
		manaRegenerationTicks = vocation:getManaGainTicks(),
		lifeLeechChance = player:getSkillLevel(SKILL_LIFE_LEECH_CHANCE),
		lifeLeechAmount = player:getSkillLevel(SKILL_LIFE_LEECH_AMOUNT),
		manaLeechChance = player:getSkillLevel(SKILL_MANA_LEECH_CHANCE),
		manaLeechAmount = player:getSkillLevel(SKILL_MANA_LEECH_AMOUNT),
		elementalAttack = elementalAttack,
		elementalDefense = elementalDefense,
	}
end

function A.formatPercent(hundredths)
	return string.format("%.2f%%", hundredths / 100)
end

function A.formatRegeneration(amount, ticks)
	if amount <= 0 or ticks <= 0 then
		return "0"
	end
	return string.format("%d a cada %.2fs", amount, ticks / 1000)
end
