-- Demon frame: the pet frame in Blizzard's own art with a wider health bar (name and health on it,
-- stance above until 2026-12-16, now a happiness face left of the portrait for hunter pets), a thin mana line and a cast bar under it. His design, 2026-10-23 (simulator
-- mock-ups _mock_db_tw / _mock_db_cb / _mock_db_move). Holding Alt out of combat lays an invisible
-- drag area over the demon frame and over Blizzard's pet action bar; Alt + left drag moves that piece.
-- No box, no label: his word 2026-11-05 (was Ctrl with a blue box and a switch in Options).
--
-- Patterns taken from shipping Forever addons:
--   * Blizzard's pet frame is switched off the way oUF does it in ShestakUI_Forever
--     (Libs/oUF/Blizzard.lua, handleFrame): UnregisterAllEvents and the "alwaysBlocked" roleset.
--   * Moving a Blizzard bar: a mover box over it and SetPoint out of combat, re-applied when the
--     game places the bar again, as AnyMoveForever does (AnyMoveForever.lua, Apply / Register).
--     The pet bar is only touched once he has moved it; until then it is Blizzard's, untouched.
--   * Health, power and the cast bar follow the Forever display rules (foreverman recipes 1-3,
--     and Plate:UpdateCast): every secret goes straight into a widget, a formatter or SetText.
local ADDON, ns = ...

local UNIT = "pet"
local BAR_WIDTH = 150
local PORTRAIT = 37

-- Time left on a cast, one decimal, counted by the client (as on the plates).
local castTimeFormat
if C_StringUtil and C_StringUtil.CreateNumericRuleFormatter then
	castTimeFormat = C_StringUtil.CreateNumericRuleFormatter()
	castTimeFormat:SetBreakpoints({
		{ threshold = 0, format = "%.1f", step = 0.1, rounding = Enum.NumericRuleFormatRounding.Up },
	})
end

local frame              -- the demon frame (a secure unit button: click targets the pet)
local movers = {}        -- name -> invisible drag area shown while Alt is held
local barHooked = false

local function Plain(value)
	if issecretvalue(value) then return nil end
	return value
end

local function Edge(parent, target, level)
	local edge = CreateFrame("Frame", nil, parent)
	edge:SetPoint("TOPLEFT", target, "TOPLEFT", -1, 1)
	edge:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", 1, -1)
	edge:SetFrameLevel(level)
	for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT", true }, { "BOTTOMLEFT", "BOTTOMRIGHT", true },
		{ "TOPLEFT", "BOTTOMLEFT", false }, { "TOPRIGHT", "BOTTOMRIGHT", false } }) do
		local line = edge:CreateTexture(nil, "OVERLAY")
		line:SetColorTexture(0.55, 0.55, 0.58, 1)
		line:SetPoint(side[1])
		line:SetPoint(side[2])
		if side[3] then line:SetHeight(1) else line:SetWidth(1) end
	end
	return edge
end

local function Text(parent, size, point, x)
	local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	fs:SetFont(ns.FetchFont("Friz Quadrata TT"), size, "OUTLINE")
	fs:SetPoint(point, x, 0)
	fs:SetWordWrap(false)
	return fs
end

-- Bar fills and ring are retail's art, as Deno Retail Frames draws the player frame: Forever answers
-- the frame atlases from its own bronze "-c60" sheet, and his frames wear retail's. The fills are the
-- player frame's retail fills (Media/, cut by Deno Retail Frames from interface/hud/uiunitframe2x.blp).
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local RETAIL_SHEET, SHEET_W, SHEET_H = 4642466, 2048, 1024
local TOT_RING = { 1113, 1353, 315, 413 }   -- ui-hud-unitframe-targetoftarget-portraiton on that sheet (2x)
-- The gold circle in that art (measured on the art, 2x pixels x 10-88, y 6-83): centre and size in
-- frame units. The bar slots start inside the circle's right side, so a straight cut always took a
-- grey piece of them along (the "square" he saw, 2026-12-16); a round mask keeps only the circle.
local RING_X, RING_Y, RING_SIZE = 24.5, -22.25, 40.5

local function Bar(parent, file)
	local bar = CreateFrame("StatusBar", nil, parent)
	bar:SetStatusBarTexture(file)
	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(0, 0, 0, 0.75)
	return bar
end

------------------------------------------------------------------------------------------
-- Building
------------------------------------------------------------------------------------------
local function Build()
	frame = CreateFrame("Button", "DenoNameplatePetFrame", UIParent, "SecureUnitButtonTemplate")
	frame:SetSize(PORTRAIT + 7 + BAR_WIDTH + 2, 62)
	frame:SetAttribute("unit", UNIT)
	frame:SetAttribute("*type1", "target")
	frame:SetAttribute("*type2", "togglemenu")
	frame:RegisterForClicks("AnyUp")
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)

	-- portrait in a circle, and the left (round) part of the pet frame's ring
	local portrait = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
	portrait:SetSize(PORTRAIT, PORTRAIT)
	portrait:SetPoint("TOPLEFT", 5, -5)
	local mask = frame:CreateMaskTexture()
	mask:SetAtlas("CircleMaskScalable")
	mask:SetAllPoints(portrait)
	portrait:AddMaskTexture(mask)
	frame.portrait = portrait

	-- the round left part of the pet frame's ring; the rest of that art is the small frame's bar slots
	local ring = frame:CreateTexture(nil, "ARTWORK")
	local part = 0.375   -- the whole circle (ends at x 88 of 240); the mask below cuts the slots off
	local left, right, top, bottom = TOT_RING[1], TOT_RING[2], TOT_RING[3], TOT_RING[4]
	local cut = left + (right - left) * part
	ring:SetTexture(RETAIL_SHEET)
	ring:SetTexCoord(left / SHEET_W, cut / SHEET_W, top / SHEET_H, bottom / SHEET_H)
	ring:SetSize((cut - left) / 2, (bottom - top) / 2)
	ring:SetPoint("TOPLEFT", 0, 0)
	local ringMask = frame:CreateMaskTexture()
	ringMask:SetAtlas("CircleMaskScalable")
	ringMask:SetSize(RING_SIZE, RING_SIZE)
	ringMask:SetPoint("CENTER", frame, "TOPLEFT", RING_X, RING_Y)
	ring:AddMaskTexture(ringMask)

	-- Pet happiness left of the portrait (his ask, 2026-12-16): Blizzard's own indicator, the face
	-- the pet window shows, with its tooltip (damage %, loyalty, diet). It updates itself on
	-- UNIT_HAPPINESS / UNIT_PET and hides for pets that are not a hunter's.
	local ok, happiness = pcall(CreateFrame, "Frame", nil, frame, "PetFrameHappinessTemplate")
	if ok and happiness then
		happiness:SetSize(20, 19)
		happiness:SetPoint("RIGHT", frame, "TOPLEFT", 4, RING_Y)
		happiness:Hide()
		frame.happiness = happiness

		-- Click the face to feed (his ask, 2026-12-16). Addon code may not cast, so a secure macro
		-- button lies over the face: "/cast Feed Pet" then "/use <bag> <slot>" of the best food,
		-- set out of combat only (the way Hunter's Field Guide feeds from its pet page). It is the
		-- pet frame's child, not the face's: the face hides itself in combat, which would be blocked.
		-- Anchored to the pet frame at the face's spot, never to the face itself: a secure frame
		-- anchored to a frame makes that frame protected in combat, and then the face's own
		-- self:Show()/Hide() on UNIT_HAPPINESS was blocked ("DenoNameplate was blocked from
		-- calling Frame:Show()", his report 2026-12-20).
		local feed = CreateFrame("Button", nil, frame, "SecureActionButtonTemplate")
		feed:SetSize(20, 19)
		feed:SetPoint("RIGHT", frame, "TOPLEFT", 4, RING_Y)
		feed:SetFrameLevel(happiness:GetFrameLevel() + 2)
		feed:RegisterForClicks("LeftButtonUp")
		feed:SetAttribute("useOnKeyDown", false)
		feed:SetAttribute("type", "macro")
		feed:SetAttribute("macrotext", "")
		feed:SetScript("OnEnter", function(self) ns.PetFeedTooltip(self) end)
		feed:SetScript("OnLeave", GameTooltip_Hide)
		frame.feed = feed
	end

	local health = Bar(frame, MEDIA .. "pet-health.tga")
	health:SetSize(BAR_WIDTH, 12)
	health:SetPoint("BOTTOMLEFT", portrait, "RIGHT", 2, -4)
	frame.health = health
	local power = Bar(frame, MEDIA .. "pet-mana.tga")
	power:SetSize(BAR_WIDTH, 5)
	power:SetPoint("TOPLEFT", health, "BOTTOMLEFT", 0, -1)
	frame.power = power
	-- Pet experience under the focus line, same size (his ask, 2026-12-20): GetPetExperience, the
	-- game's own XP fill. Hidden while the pet has no XP to earn (not a hunter pet, or at the cap).
	local xp = Bar(frame, ns.WHITE)
	if C_Texture.GetAtlasInfo("UI-HUD-ExperienceBar-Fill-Experience") then
		xp:GetStatusBarTexture():SetAtlas("UI-HUD-ExperienceBar-Fill-Experience")
	else
		xp:SetStatusBarColor(0.58, 0.0, 0.55)
	end
	xp:SetSize(BAR_WIDTH, 5)
	xp:SetPoint("TOPLEFT", power, "BOTTOMLEFT", 0, -3)
	xp:Hide()
	Edge(xp, xp, xp:GetFrameLevel() + 3)
	frame.xp = xp
	local edge = CreateFrame("Frame", nil, frame)
	edge:SetPoint("TOPLEFT", health, "TOPLEFT", 0, 0)
	edge:SetPoint("BOTTOMRIGHT", power, "BOTTOMRIGHT", 0, 0)
	Edge(frame, edge, health:GetFrameLevel() + 3)

	local over = CreateFrame("Frame", nil, health)
	over:SetAllPoints()
	over:SetFrameLevel(health:GetFrameLevel() + 5)
	frame.name = Text(over, 9, "LEFT", 4)
	frame.name:SetPoint("RIGHT", health, "RIGHT", -40, 0)
	frame.name:SetJustifyH("LEFT")
	frame.healthText = Text(over, 9, "RIGHT", -4)
	-- The pet's mode line above the bar ("Assist", "Defensive", ...) is gone: his ask, 2026-12-16.

	-- cast bar under the mana line, Blizzard's cast fill, icon to its left
	local cast = Bar(frame, ns.WHITE)
	if C_Texture.GetAtlasInfo("ui-castingbar-filling-standard") then
		cast:GetStatusBarTexture():SetAtlas("ui-castingbar-filling-standard")
	else
		cast:SetStatusBarColor(1, 0.7, 0)
	end
	cast:SetSize(BAR_WIDTH - 12, 9)
	cast:SetPoint("TOPRIGHT", power, "BOTTOMRIGHT", 0, -3)
	cast:Hide()
	Edge(cast, cast, cast:GetFrameLevel() + 3)
	cast.icon = cast:CreateTexture(nil, "ARTWORK")
	cast.icon:SetSize(10, 10)
	cast.icon:SetPoint("RIGHT", cast, "LEFT", -2, 0)
	cast.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local castOver = CreateFrame("Frame", nil, cast)
	castOver:SetAllPoints()
	castOver:SetFrameLevel(cast:GetFrameLevel() + 5)
	cast.text = Text(castOver, 8, "LEFT", 3)
	cast.text:SetPoint("RIGHT", cast, "RIGHT", -24, 0)
	cast.text:SetJustifyH("LEFT")
	cast.time = Text(castOver, 8, "RIGHT", -3)
	if castTimeFormat then
		cast.timeBinding = C_DurationUtil.CreateDurationTextBinding()
		cast.timeBinding:SetFormatter(castTimeFormat)
		cast.timeBinding:SetFontString(cast.time)
		cast.timeBinding:SetUpdateInterval(0.1)
		cast.timeBinding:SetEnabled(false)
	end
	frame.cast = cast
end

------------------------------------------------------------------------------------------
-- Feeding
------------------------------------------------------------------------------------------
local FEED_PET = 6991

-- How well a pet eats food by level (the classic rule, as cMaNGOS Pet::GetCurrentFoodBenefitLevel has
-- it): within 5 levels full, within 10 half, within 14 a little, more than 14 below the pet's level
-- it will not eat it at all. Forever is assumed to keep that rule (not measured).
local TIERS = {
	{ text = "best food for its level", r = 0.2, g = 0.85, b = 0.2 },
	{ text = "good food, a little low level", r = 0.95, g = 0.8, b = 0.1 },
	{ text = "poor food, low level", r = 0.95, g = 0.5, b = 0.1 },
}
local function FoodTier(petLevel, foodLevel)
	if type(petLevel) ~= "number" or type(foodLevel) ~= "number" then return 2 end
	if petLevel <= foodLevel + 5 then return 1 end
	if petLevel <= foodLevel + 10 then return 2 end
	if petLevel <= foodLevel + 14 then return 3 end
	return nil
end

-- The food to give: what the game says the pet eats, the best level tier first, then the biggest
-- pile. Also says whether there was food it eats that is all too low level.
local function BestFood()
	if not (C_PetInfo and C_PetInfo.CanPetEatItem and C_Container) then return end
	local petLevel = Plain(UnitLevel(UNIT))
	local foods, best, tooLow = {}, nil, false
	-- NUM_TOTAL_EQUIPPED_BAG_SLOTS takes in the reagent bag (bag 5); NUM_BAG_SLOTS stops at 4.
	for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4 do
		for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local id = info and Plain(info.itemID)
			if id then
				local food = foods[id]
				if food == nil then
					local ok, eats = pcall(C_PetInfo.CanPetEatItem, id)
					food = false
					if ok and Plain(eats) == true then
						local name, _, _, itemLevel = C_Item.GetItemInfo(id)
						local tier = FoodTier(petLevel, Plain(itemLevel))
						if tier then
							food = { bag = bag, slot = slot, count = 0, tier = tier, level = Plain(itemLevel) or 0,
								name = Plain(name) or Plain(info.itemName) or "food", icon = Plain(info.iconFileID) }
						else
							tooLow = true
						end
					end
					foods[id] = food
				end
				if food then food.count = food.count + (Plain(info.stackCount) or 1) end
			end
		end
	end
	for _, food in pairs(foods) do
		if food and (not best or food.tier < best.tier
			or (food.tier == best.tier and (food.count > best.count
			or (food.count == best.count and food.level < best.level)))) then
			best = food
		end
	end
	return best, tooLow
end

local function UpdateFeed()
	local feed = frame and frame.feed
	if not feed then return end
	if InCombatLockdown() then
		feed.pending = true
		return
	end
	feed.pending = false
	local spell = C_Spell.GetSpellName(FEED_PET)
	local best, tooLow
	if spell and Plain(UnitExists(UNIT)) and C_SpellBook.IsSpellKnown(FEED_PET) then best, tooLow = BestFood() end
	feed.food, feed.tooLow = best, tooLow
	feed:SetAttribute("macrotext", best and ("/cast %s\n/use %d %d"):format(spell, best.bag, best.slot) or "")
end

-- The face's own tooltip (mood, damage, loyalty, diet), then what a click feeds.
function ns.PetFeedTooltip(owner)
	local happiness = frame.happiness
	if not happiness:IsShown() or not happiness.tooltipData then return end
	happiness:OnEnter()   -- Blizzard's lines, anchored on the face (the same spot as this button)
	local feed = frame.feed
	local food = feed.food
	GameTooltip_AddBlankLineToTooltip(GameTooltip)
	if InCombatLockdown() then
		GameTooltip_AddNormalLine(GameTooltip, "Feeding waits until combat ends.")
	elseif food then
		local tier = TIERS[food.tier]
		GameTooltip_AddHighlightLine(GameTooltip, ("Click: feed %s (%d left)"):format(food.name, food.count))
		GameTooltip:AddLine(tier.text, tier.r, tier.g, tier.b)
	elseif feed.tooLow then
		GameTooltip:AddLine("All the food it eats in your bags is too low level for it.", 1, 0.3, 0.3, true)
	else
		GameTooltip:AddLine("No food it eats in your bags.", 1, 0.3, 0.3, true)
	end
	GameTooltip:Show()
end

local function UpdateHealth()
	local health = frame.health
	health:SetMinMaxValues(0, UnitHealthMax(UNIT))
	health:SetValue(UnitHealth(UNIT))
	frame.healthText:SetText(AbbreviateNumbers(UnitHealth(UNIT)))
end

local function UpdatePower()
	frame.power:SetMinMaxValues(0, UnitPowerMax(UNIT))
	frame.power:SetValue(UnitPower(UNIT))
end

-- The cast bar sits under the XP line while it shows, else under the focus line.
-- A pet at its master's level earns no XP, so the line hides until he levels past it (his ask,
-- 2026-12-23).
local function UpdateXP()
	local xp = frame.xp
	local cur, max = GetPetExperience()
	cur, max = Plain(cur), Plain(max)
	local shown = type(cur) == "number" and type(max) == "number" and max > 0
	local petLevel, myLevel = Plain(UnitLevel(UNIT)), Plain(UnitLevel("player"))
	if petLevel and myLevel and petLevel >= myLevel then shown = false end
	if shown then
		xp:SetMinMaxValues(0, max)
		xp:SetValue(cur)
	end
	xp:SetShown(shown)
	frame.cast:ClearAllPoints()
	frame.cast:SetPoint("TOPRIGHT", shown and xp or frame.power, "BOTTOMRIGHT", 0, -3)
end

local function StopCast()
	local cast = frame.cast
	cast:Hide()
	if cast.timeBinding then cast.timeBinding:SetEnabled(false) end
end

local function UpdateCast()
	local cast = frame.cast
	local name, _, texture = UnitCastingInfo(UNIT)
	local duration, direction
	if type(name) ~= "nil" then
		duration = UnitCastingDuration(UNIT)
		direction = Enum.StatusBarTimerDirection.ElapsedTime
	else
		name, _, texture = UnitChannelInfo(UNIT)
		if type(name) ~= "nil" then
			duration = UnitChannelDuration(UNIT)
			direction = Enum.StatusBarTimerDirection.RemainingTime
		end
	end
	if type(name) == "nil" or type(duration) == "nil" then
		StopCast()
		return
	end
	cast:SetTimerDuration(duration, Enum.StatusBarInterpolation.Immediate, direction)
	if cast.timeBinding then
		cast.timeBinding:SetDuration(duration)
		cast.timeBinding:SetEnabled(true)
	end
	cast.text:SetText(name)
	cast.icon:SetTexture(texture)
	cast:Show()
end

local function UpdateAll()
	if not frame then return end
	SetPortraitTexture(frame.portrait, UNIT)
	frame.name:SetText(UnitName(UNIT))
	UpdateHealth()
	UpdatePower()
	UpdateXP()
	UpdateCast()
	if frame.happiness then frame.happiness:UpdateHappiness() end
	UpdateFeed()
end

local CAST_EVENTS = {
	UNIT_SPELLCAST_START = true, UNIT_SPELLCAST_CHANNEL_START = true, UNIT_SPELLCAST_DELAYED = true,
	UNIT_SPELLCAST_CHANNEL_UPDATE = true, UNIT_SPELLCAST_STOP = true, UNIT_SPELLCAST_CHANNEL_STOP = true,
	UNIT_SPELLCAST_INTERRUPTED = true, UNIT_SPELLCAST_FAILED = true,
}

local function OnEvent(_, event)
	if event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
		UpdateHealth()
	elseif event == "UNIT_POWER_UPDATE" or event == "UNIT_MAXPOWER" or event == "UNIT_DISPLAYPOWER" then
		UpdatePower()
	elseif event == "UNIT_PET_EXPERIENCE" then
		UpdateXP()
	elseif CAST_EVENTS[event] then
		UpdateCast()
	elseif event == "BAG_UPDATE_DELAYED" or event == "PLAYER_REGEN_ENABLED" then
		UpdateFeed()
	else
		UpdateAll()
	end
end

------------------------------------------------------------------------------------------
-- Positions. Saved as the frame's centre in UIParent units (as AnyMoveForever does).
------------------------------------------------------------------------------------------
local function PlaceAt(target, position)
	local ratio = UIParent:GetEffectiveScale() / target:GetEffectiveScale()
	target:ClearAllPoints()
	target:SetPoint("CENTER", UIParent, "BOTTOMLEFT", position.x * ratio, position.y * ratio)
end

local function PlaceFrame()
	if InCombatLockdown() then return end
	local position = ns.db.general.pet.framePosition
	if position then
		PlaceAt(frame, position)
	else
		-- Blizzard's spot for the pet frame: under the player frame, a little in
		frame:ClearAllPoints()
		frame:SetPoint("TOPLEFT", PlayerFrame, "BOTTOMLEFT", 15, 3)
	end
end

local applyingBar = false
local function PlaceBar()
	local position = ns.db.general.pet.barPosition
	if not position or not PetActionBar or InCombatLockdown() then return end
	applyingBar = true
	PlaceAt(PetActionBar, position)
	applyingBar = false
end

-- Only once he has moved the pet bar: the game places it again on layout changes, so put it back.
local function HookBar()
	if barHooked or not PetActionBar then return end
	barHooked = true
	hooksecurefunc(PetActionBar, "SetPoint", function()
		if not applyingBar and ns.db.general.pet.barPosition then
			if InCombatLockdown() then ns.petBarPending = true else PlaceBar() end
		end
	end)
end

------------------------------------------------------------------------------------------
-- Alt + drag
------------------------------------------------------------------------------------------
local function Mover(name, target, onDrop)
	local mover = CreateFrame("Button", nil, UIParent)
	mover:SetFrameStrata("DIALOG")
	mover:SetMovable(true)
	mover:SetClampedToScreen(true)
	mover:RegisterForDrag("LeftButton")
	mover:Hide()   -- nothing drawn: the piece itself is what he sees moving
	-- The drag area is invisible, so the piece follows it while dragging; saved on drop.
	local function Follow(self)
		local t = target()
		local cx, cy = self:GetCenter()
		if not t or not cx or InCombatLockdown() then return end
		local ratio = self:GetEffectiveScale() / UIParent:GetEffectiveScale()
		applyingBar = true
		PlaceAt(t, { x = cx * ratio, y = cy * ratio })
		applyingBar = false
	end
	local function Drop(self)
		if not self.dragging then return end
		self.dragging = false
		self:SetScript("OnUpdate", nil)
		self:StopMovingOrSizing()
		if InCombatLockdown() then return end
		local cx, cy = self:GetCenter()
		if not cx then return end
		local ratio = self:GetEffectiveScale() / UIParent:GetEffectiveScale()
		onDrop({ x = cx * ratio, y = cy * ratio })
		self.place()
	end
	mover:SetScript("OnDragStart", function(self)
		if InCombatLockdown() then return end
		self.dragging = true
		self:StartMoving()
		self:SetScript("OnUpdate", Follow)
	end)
	mover:SetScript("OnDragStop", Drop)
	-- Alt let go (or combat) before the mouse button: keep where it was dragged to.
	mover:SetScript("OnHide", Drop)
	mover.place = function()
		local t = target()
		if not t then return end
		local cx, cy = t:GetCenter()
		local width, height = t:GetSize()
		if not cx then return end
		local ratio = t:GetEffectiveScale() / mover:GetEffectiveScale()
		mover:ClearAllPoints()
		mover:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx * ratio, cy * ratio)
		mover:SetSize(math.max(width * ratio, 40), math.max(height * ratio, 20))
	end
	movers[name] = mover
	return mover
end

local function ShowMovers(show)
	show = show and not InCombatLockdown()
	for name, mover in pairs(movers) do
		local target = name == "frame" and frame or PetActionBar
		if show and target and target:IsVisible() then
			mover.place()
			mover:Show()
		else
			mover:Hide()
		end
	end
end

local function BuildMovers()
	Mover("frame", function() return frame end, function(position)
		ns.db.general.pet.framePosition = position
		PlaceFrame()
	end)
	Mover("bar", function() return PetActionBar end, function(position)
		ns.db.general.pet.barPosition = position
		HookBar()
		PlaceBar()
	end)
end

------------------------------------------------------------------------------------------
-- Blizzard's pet frame, switched off while ours is on (ShestakUI_Forever's oUF way)
------------------------------------------------------------------------------------------
local function DisableBlizzardPetFrame()
	if not PetFrame then return end
	PetFrame:UnregisterAllEvents()
	if PetFrame.SetRolesets then PetFrame:SetRolesets("alwaysBlocked") end
	for _, bar in ipairs({ PetFrameHealthBar, PetFrameManaBar }) do
		if bar then bar:UnregisterAllEvents() end
	end
end

------------------------------------------------------------------------------------------
-- Start: called from Core a frame after login, out of combat.
------------------------------------------------------------------------------------------
local watcher = CreateFrame("Frame")

function ns.StartPetFrame()
	local pet = ns.db.general.pet
	if InCombatLockdown() then
		ns.petStartPending = true
		return
	end
	ns.petStartPending = false
	BuildMovers()
	if pet.barPosition then
		HookBar()
		PlaceBar()
	end
	watcher:RegisterEvent("MODIFIER_STATE_CHANGED")
	watcher:RegisterEvent("PLAYER_REGEN_DISABLED")
	watcher:RegisterEvent("PLAYER_REGEN_ENABLED")
	watcher:SetScript("OnEvent", function(_, event, key, down)
		if event == "MODIFIER_STATE_CHANGED" then
			if key == "LALT" or key == "RALT" then ShowMovers(down == 1) end
		elseif event == "PLAYER_REGEN_DISABLED" then
			ShowMovers(false)
		elseif event == "PLAYER_REGEN_ENABLED" then
			if ns.petBarPending then
				ns.petBarPending = false
				PlaceBar()
			end
		end
	end)

	if not pet.enabled then return end
	Build()
	DisableBlizzardPetFrame()
	PlaceFrame()
	RegisterUnitWatch(frame)
	frame:SetScript("OnEvent", OnEvent)
	frame:SetScript("OnShow", UpdateAll)
	for _, event in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_POWER_UPDATE", "UNIT_MAXPOWER",
		"UNIT_DISPLAYPOWER", "UNIT_NAME_UPDATE", "UNIT_PORTRAIT_UPDATE", "UNIT_MODEL_CHANGED" }) do
		frame:RegisterUnitEvent(event, UNIT)
	end
	for event in pairs(CAST_EVENTS) do frame:RegisterUnitEvent(event, UNIT) end
	frame:RegisterUnitEvent("UNIT_PET", "player")
	frame:RegisterUnitEvent("UNIT_LEVEL", UNIT, "player")
	frame:RegisterEvent("BAG_UPDATE_DELAYED")
	frame:RegisterEvent("PLAYER_REGEN_ENABLED")
	frame:RegisterEvent("PLAYER_ENTERING_WORLD")
	frame:RegisterEvent("UNIT_PET_EXPERIENCE")
	UpdateAll()
end

-- Options: put both pieces back where the game had them.
function ns.ResetPetPositions()
	if InCombatLockdown() then
		ns.Notice("Leave combat first, then reset the demon frame and pet buttons.")
		return
	end
	local pet = ns.db.general.pet
	pet.framePosition = nil
	local hadBar = pet.barPosition ~= nil
	pet.barPosition = nil
	if frame then PlaceFrame() end
	if hadBar then
		ns.AskReload("The demon frame is back in its place. The pet buttons go back to the game's spot after a reload.")
	end
end
