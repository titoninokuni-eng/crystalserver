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
	{ id = SPIRIT_ELEMENT_FIRE, key = "fire", label = "Fogo" },
	{ id = SPIRIT_ELEMENT_HOLY, key = "holy", label = "Divino" },
	{ id = SPIRIT_ELEMENT_ICE, key = "ice", label = "Gelo" },
	{ id = SPIRIT_ELEMENT_WIND, key = "wind", label = "Vento" },
	{ id = SPIRIT_ELEMENT_DARK, key = "dark", label = "Sombrio" },
	{ id = SPIRIT_ELEMENT_CURSE, key = "curse", label = "Maldicoes" },
	{ id = SPIRIT_ELEMENT_EARTH, key = "earth", label = "Terra" },
	{ id = SPIRIT_ELEMENT_POISON, key = "poison", label = "Veneno" },
	{ id = SPIRIT_ELEMENT_DARK_ENERGY, key = "darkEnergy", label = "Energia Escura" },
	{ id = SPIRIT_ELEMENT_GRAVITY, key = "gravity", label = "Gravidade" },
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
	local attackPower = player:getSpiritBaseAttackPower()
	local defensePower = player:getSpiritBaseDefensePower()
	local physicalAttack = player:getSpiritPhysicalAttack()
	local magicAttack = player:getSpiritMagicAttack()
	local physicalDefense = player:getSpiritPhysicalDefense()
	local magicDefense = player:getSpiritMagicDefense()
	local vocation = player:getVocation()

	-- Keep bonuses granted by equipment and talents above the native spirit bases.
	local criticalChanceBonus = math.max(0, player:getEffectiveSkillLevel(SKILL_CRITICAL_HIT_CHANCE) - A.config.baseCriticalChance)
	local criticalDamageBonus = math.max(0, player:getEffectiveSkillLevel(SKILL_CRITICAL_HIT_DAMAGE) - A.config.baseCriticalDamage)

	local elementalAttack = {}
	local elementalDefense = {}
	local weaponElementalPower = {}
	for _, element in ipairs(A.elements) do
		elementalAttack[element.key] = player:getSpiritElementAttack(element.id)
		elementalDefense[element.key] = player:getSpiritElementDefense(element.id)
		weaponElementalPower[element.key] = 0
	end
	local elementKeyByCombatType = {
		[COMBAT_FIREDAMAGE] = "fire", [COMBAT_HOLYDAMAGE] = "holy",
		[COMBAT_ICEDAMAGE] = "ice", [COMBAT_DEATHDAMAGE] = "dark",
		[COMBAT_EARTHDAMAGE] = "earth", [COMBAT_ENERGYDAMAGE] = "darkEnergy",
	}
	for _, slot in ipairs({ CONST_SLOT_RIGHT, CONST_SLOT_LEFT }) do
		local item = player:getSlotItem(slot)
		if item then
			local itemType = ItemType(item:getId())
			local elementKey = elementKeyByCombatType[itemType:getElementType()]
			if elementKey then
				weaponElementalPower[elementKey] = weaponElementalPower[elementKey] + itemType:getElementDamage()
			end
		end
	end

	return {
		attackPower = attackPower,
		defensePower = defensePower,
		health = player:getHealth(),
		maxHealth = player:getMaxHealth(),
		mana = player:getMana(),
		maxMana = player:getMaxMana(),
		maxHealthFlatBonus = talents.maxHealthFlat or 0,
		maxHealthPercentBonus = talents.maxHealth or 0,
		maxManaFlatBonus = talents.maxManaFlat or 0,
		maxManaPercentBonus = talents.maxMana or 0,
		physicalAttack = physicalAttack,
		magicAttack = magicAttack,
		physicalDefense = physicalDefense,
		magicDefense = magicDefense,
		physicalReduction = math.floor((physicalDefense * 100) / (100 + physicalDefense)),
		magicReduction = math.floor((magicDefense * 100) / (100 + magicDefense)),
		criticalChance = A.config.baseCriticalChance + criticalChanceBonus,
		criticalDamage = A.config.baseCriticalDamage + criticalDamageBonus,
		piercingChance = A.config.basePiercingChance + (talents.piercingChance or 0),
		dodgeChance = A.config.baseDodgeChance + (talents.dodgeChance or 0),
		physicalDefenseReductionChance = A.config.basePhysicalDefenseReductionChance + (talents.physicalDefenseReductionChance or 0),
		magicDefenseReductionChance = A.config.baseMagicDefenseReductionChance + (talents.magicDefenseReductionChance or 0),
		physicalAttackReductionChance = A.config.basePhysicalAttackReductionChance + (talents.physicalAttackReductionChance or 0),
		magicAttackReductionChance = A.config.baseMagicAttackReductionChance + (talents.magicAttackReductionChance or 0),
		attackSpeed = player:getSpiritAttackSpeed(),
		movementSpeed = player:getSpeed(),
		healthRegenerationAmount = math.floor(vocation:getHealthGainAmount() * 1000 / math.max(1, vocation:getHealthGainTicks())) + math.max(0, player:getStorageValue(760023)),
		healthRegenerationTicks = 1000,
		manaRegenerationAmount = math.floor(vocation:getManaGainAmount() * 1000 / math.max(1, vocation:getManaGainTicks())) + math.max(0, player:getStorageValue(760024)),
		manaRegenerationTicks = 1000,
		lifeLeechAmount = player:getEffectiveSkillLevel(SKILL_LIFE_LEECH_AMOUNT),
		manaLeechAmount = player:getEffectiveSkillLevel(SKILL_MANA_LEECH_AMOUNT),
		elementalAttack = elementalAttack,
		elementalDefense = elementalDefense,
		weaponElementalPower = weaponElementalPower,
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
