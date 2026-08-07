SoulEssence = SoulEssence or {}

SoulEssence.storageKey = "soul-essence"
SoulEssence.storageId = 760000
SoulEssence.maxValue = 2147483647
-- Soul Essence earned per final experience point from a creature.
-- 1.0 means an exact 1 XP = 1 Soul Essence relationship.
SoulEssence.huntRate = 1.0

function SoulEssence.getHuntReward(player, target, experience)
	local monsterType = target and target:getType()
	local raceId = monsterType and monsterType:raceId() or 0
	if raceId <= 0 then return 0 end
	if experience <= 0 then return 0 end
	return math.floor(experience * SoulEssence.huntRate)
end

local function normalizeAmount(amount)
	amount = tonumber(amount)
	if not amount or amount ~= amount then
		return nil
	end

	return math.floor(amount)
end

function Player.getSoulEssence(self)
	local balance = self:getStorageValue(SoulEssence.storageId)
	if balance < 0 then
		-- One-time migration from the initial KV prototype.
		balance = normalizeAmount(self:kv():get(SoulEssence.storageKey)) or 0
		self:setStorageValue(SoulEssence.storageId, math.max(0, balance))
	end
	return math.max(0, balance)
end

function Player.addSoulEssence(self, amount)
	amount = normalizeAmount(amount)
	if not amount or amount <= 0 then
		return false
	end

	local balance = self:getSoulEssence()
	if amount > SoulEssence.maxValue - balance then
		return false
	end

	self:setStorageValue(SoulEssence.storageId, balance + amount)
	return true
end

function Player.removeSoulEssence(self, amount)
	amount = normalizeAmount(amount)
	if not amount or amount <= 0 then
		return false
	end

	local balance = self:getSoulEssence()
	if amount > balance then
		return false
	end

	self:setStorageValue(SoulEssence.storageId, balance - amount)
	return true
end
