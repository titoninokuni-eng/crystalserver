SpiritCombat = SpiritCombat or {}

SpiritCombat.PHYSICAL = "physical"
SpiritCombat.MAGIC = "magic"
SpiritCombat.elements = {
	physical = SPIRIT_ELEMENT_PHYSICAL, fire = SPIRIT_ELEMENT_FIRE,
	holy = SPIRIT_ELEMENT_HOLY, ice = SPIRIT_ELEMENT_ICE,
	dark = SPIRIT_ELEMENT_DARK, curse = SPIRIT_ELEMENT_CURSE,
	earth = SPIRIT_ELEMENT_EARTH, poison = SPIRIT_ELEMENT_POISON,
	darkEnergy = SPIRIT_ELEMENT_DARK_ENERGY, gravity = SPIRIT_ELEMENT_GRAVITY,
}

-- Configures a new player skill using percentages of the consolidated Spirit
-- attribute. Example: configure(combat, MAGIC, 200) deals exactly 200% magic
-- attack. Pass different min/max percentages only when intentional variance is
-- desired. Flat values are added after scaling and before target defense.
function SpiritCombat.configure(combat, damageSchool, minPercent, maxPercent, minFlat, maxFlat, element)
	if damageSchool ~= SpiritCombat.PHYSICAL and damageSchool ~= SpiritCombat.MAGIC then
		error("SpiritCombat.configure: damageSchool must be SpiritCombat.PHYSICAL or SpiritCombat.MAGIC")
	end
	if not combat then
		error("SpiritCombat.configure: combat is required")
	end

	minPercent = tonumber(minPercent) or 100
	maxPercent = tonumber(maxPercent) or minPercent
	minFlat = tonumber(minFlat) or 0
	maxFlat = tonumber(maxFlat) or minFlat
	local formula = damageSchool == SpiritCombat.PHYSICAL
		and COMBAT_FORMULA_SPIRIT_PHYSICAL
		or COMBAT_FORMULA_SPIRIT_MAGIC
	combat:setFormula(formula, minPercent / 100, minFlat, maxPercent / 100, maxFlat)
	if element ~= nil then
		combat:setParameter(COMBAT_PARAM_SPIRIT_ELEMENT, element)
	end
	return combat
end

function SpiritCombat.reductionPercent(defense)
	defense = math.max(0, tonumber(defense) or 0)
	return (defense * 100) / (100 + defense)
end

function SpiritCombat.damageAfterDefense(rawDamage, defense)
	rawDamage = math.max(0, tonumber(rawDamage) or 0)
	defense = math.max(0, tonumber(defense) or 0)
	if rawDamage == 0 then
		return 0
	end
	return math.max(1, math.ceil((rawDamage * 100) / (100 + defense)))
end
