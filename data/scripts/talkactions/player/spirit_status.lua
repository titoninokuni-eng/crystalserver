local status = TalkAction("!status")

function status.onSay(player)
	local attributes = SpiritAttributes.get(player)
	local lines = {
		"========== STATUS ESPIRITUAL ==========",
		string.format("Nivel: %d", player:getLevel()),
		string.format("Forma: %s", SpiritTalents.getLegionName(player:getSpiritLegion())),
		string.format("Soul Essence: %d", player:getSoulEssence()),
		"",
		"[ATRIBUTOS PRIMARIOS]",
		string.format("Poder de Ataque Base: %d", attributes.attackPower),
		string.format("Poder de Defesa Base: %d", attributes.defensePower),
		"",
		"[RECURSOS]",
		string.format("HP: %d / %d", attributes.health, attributes.maxHealth),
		string.format("Vida maxima fixa: +%d", attributes.maxHealthFlatBonus),
		string.format("Vida maxima percentual: +%d%%", attributes.maxHealthPercentBonus),
		string.format("Mana: %d / %d", attributes.mana, attributes.maxMana),
		string.format("Mana maxima fixa: +%d", attributes.maxManaFlatBonus),
		string.format("Mana maxima percentual: +%d%%", attributes.maxManaPercentBonus),
		string.format("Regeneracao de Vida: %s", SpiritAttributes.formatRegeneration(attributes.healthRegenerationAmount, attributes.healthRegenerationTicks)),
		string.format("Regeneracao de Mana: %s", SpiritAttributes.formatRegeneration(attributes.manaRegenerationAmount, attributes.manaRegenerationTicks)),
		"",
		"[OFENSIVOS]",
		string.format("Ataque Fisico: %d", attributes.physicalAttack),
		string.format("Ataque Magico: %d", attributes.magicAttack),
		string.format("Chance de Critico: %s", SpiritAttributes.formatPercent(attributes.criticalChance)),
		string.format("Dano Critico: +%s", SpiritAttributes.formatPercent(attributes.criticalDamage)),
		string.format("Chance de Dano Perfurante: %s", SpiritAttributes.formatPercent(attributes.piercingChance)),
		string.format("Chance de Reduzir Defesa Fisica: %s", SpiritAttributes.formatPercent(attributes.physicalDefenseReductionChance)),
		string.format("Chance de Reduzir Defesa Magica: %s", SpiritAttributes.formatPercent(attributes.magicDefenseReductionChance)),
		string.format("Chance de Reduzir Ataque Fisico: %s", SpiritAttributes.formatPercent(attributes.physicalAttackReductionChance)),
		string.format("Chance de Reduzir Ataque Magico: %s", SpiritAttributes.formatPercent(attributes.magicAttackReductionChance)),
		string.format("Velocidade de Ataque: %.2fs", attributes.attackSpeed / 1000),
		string.format("Vampirismo: %s (chance %s)", SpiritAttributes.formatPercent(attributes.lifeLeechAmount), SpiritAttributes.formatPercent(attributes.lifeLeechChance)),
		string.format("Mana Leech: %s (chance %s)", SpiritAttributes.formatPercent(attributes.manaLeechAmount), SpiritAttributes.formatPercent(attributes.manaLeechChance)),
		"",
		"[DEFENSIVOS]",
		string.format("Defesa Fisica: %d (%d%% de reducao)", attributes.physicalDefense, attributes.physicalReduction),
		string.format("Defesa Magica: %d (%d%% de reducao)", attributes.magicDefense, attributes.magicReduction),
		string.format("Chance de Evasao: %s", SpiritAttributes.formatPercent(attributes.dodgeChance)),
		"",
		"[MOBILIDADE]",
		string.format("Velocidade de Movimento: %d", attributes.movementSpeed),
	}

	lines[#lines + 1] = ""
	lines[#lines + 1] = "[ATAQUES ELEMENTAIS]"
	for _, element in ipairs(SpiritAttributes.elements) do
		lines[#lines + 1] = string.format("%s: +%d%%", element.label, attributes.elementalAttack[element.key])
	end

	lines[#lines + 1] = ""
	lines[#lines + 1] = "[DEFESAS ELEMENTAIS]"
	for _, element in ipairs(SpiritAttributes.elements) do
		lines[#lines + 1] = string.format("%s: %d%%", element.label, attributes.elementalDefense[element.key])
	end

	player:showTextDialog(34266, table.concat(lines, "\n"))
	return false
end

status:separator(" ")
status:groupType("normal")
status:register()
