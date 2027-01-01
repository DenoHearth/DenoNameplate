-- Range in yards for hunters (his ask, 2026-12-16: "I want range numbers"; he picked mock-up 2):
-- a dark box left of the target's health bar, in the same style as the level box, with the
-- distance in yards. Green: Auto Shot can fire (8-35 yd, SpellRange 114). Red: too close, the
-- dead zone under 8 yd. Grey: too far, or out of Auto Shot's reach for another reason.
--
-- Addons cannot read where an enemy stands on Forever (UnitPosition answers only for the player
-- and the group), so the distance is a step between range checks, the way NameplateDistance
-- (Nedyar, MIT) and Stakeout's Range.lua do it on Forever:
--   * item use ranges (C_Item.IsItemInRange), item list as in LibRangeCheck-3.0;
--   * the interaction distances (CheckInteractDistance 3 and 4);
--   * Auto Shot itself (C_Spell.IsSpellInRange 75): in range means 8-35 yd.
-- What those authors measured on Forever and this file relies on: the checks answer plain values
-- on hostile units in open-world combat; many listed items answer nothing at all on this client;
-- a check answers nothing (nil, not false) once the unit is out of its range, so a check that has
-- answered for this unit before reads its later nothing as "out of range". A call that throws or
-- a secret answer tells nothing.
--
-- 1.9.0 (his ask, 2026-12-16: use what Distance to Target does): every yard, not only steps.
-- Distance to Target (jlblancolb, MIT) showed how: the game does give the player's own position
-- in the open world (UnitPosition "player"), so each step answer read from a new spot is a new
-- circle round the player; its particle filter (Estimator.lua, copied unchanged) combines those
-- circles over time into one number. Its author measured on Forever: about half a yard off,
-- within 2 yd 90% of the time. Also taken from it: the exact distance where the game gives one
-- (UnitDistanceSquared: group members in the open world, a few NPCs), every spellbook spell with
-- a range as an extra check, and its measured edges (items and spells flip 2.25 yd past their
-- listed range; interact 3 and 4 at 9.85 and 29.9 yd centre to centre, any race).
-- Shown: "27 yd" estimate, "~27 yd" when the filter is unsure, "<5 yd" in melee, the top of the
-- step ("30 yd") where the game hides the player's position (dungeons), "45+ yd" past the
-- longest check. Not seen in game yet.
local ADDON, ns = ...
local E = ns.Estimator

local AUTO_SHOT = 75
local AUTO_MIN, AUTO_MAX = 8, 35
local INF = math.huge
local TICK = 0.1

local GREEN = { 0.16, 0.9, 0.35 }
local RED = { 1, 0.18, 0.14 }
local GREY = { 0.66, 0.66, 0.72 }

-- Items with a known use range on hostile units, in yards: LibRangeCheck-3.0's list for Era and Forever
-- (its 100-yard test items left out), every range checked against Forever's own game data (ItemEffect ->
-- SpellMisc -> SpellRange, build 70888). Dropped from LibRangeCheck's list: Lord Valthalak's Amulet 22048
-- (listed 20, really 150 yd: it said "in range" at any distance and froze the box on 20 yd, his report
-- 2026-12-16), Gnomish Shrink Ray 10716 (second effect reaches anywhere), Smolderweb's Eye 228576 (self only);
-- Smolderweb's Eye 13213 moved from 30 to 40. Items the client does not know are skipped.
local HOSTILE_ITEMS = {
	[5] = {
		8149,    -- Voodoo Charm
		15826,   -- Curative Animal Salve
		16308,   -- Northridge Crowbar
		17117,   -- Rat Catcher's Flute
		22259,   -- Unbestowed Friendship Bracelet
		22432,   -- Devilsaur Barb
		206466,  -- Prairie Crown
		208760,  -- Glade Crown
		208855,  -- Rainbow Fin Albacore Chum
		209027,  -- Crab Treats
		209057,  -- Prototype Engine
		213036,  -- Water of Elune'ara
		221199,  -- Satyrweed Tincture
		225943,  -- Rancid Hunk of Flesh
	},
	[10] = {
		9606,    -- Treant Muisek Vessel
		9618,    -- Wildkin Muisek Vessel
		9619,    -- Hippogryph Muisek Vessel
		9620,    -- Faerie Dragon Muisek Vessel
		9621,    -- Mountain Giant Muisek Vessel
		10699,   -- Yeh'kinya's Bramble
		17626,   -- Frostwolf Muzzle
		17689,   -- Stormpike Training Collar
		226472,  -- Stratholme Shadow Jar
	},
	[15] = {
		4559,    -- CHU's QUEST ITEM
	},
	[20] = {
		1191,    -- Bag of Marbles
		2012,    -- Deprecated Phylactery of Rot
		4388,    -- Discombobulator Ray
		10645,   -- Gnomish Death Ray
		13892,   -- Kodo Kombobulator
		17757,   -- Amulet of Spirits
		18209,   -- Energized Sparkplug
		202251,  -- Bag of Pet Treats
		227936,  -- Diplomat Ring
		232344,  -- Vick's VIP Pass
	},
	[25] = {
		13289,   -- Egan's Blaster
	},
	[30] = {
		835,     -- Large Rope Net
		1404,    -- Tidal Charm
		1434,    -- Glowing Wax Stick
		1444,    -- Deprecated Inferno Stone
		1472,    -- Deprecated Polished Lakestone Charm
		1704,    -- Deprecated Cold Basilisk Eye
		1854,    -- Deprecated Brooch of the Night Watch
		1914,    -- Deprecated Miniature Silver Hammer
		1995,    -- Deprecated Cat's Paw
		2091,    -- Magic Dust
		3434,    -- Slumber Sand
		3441,    -- Deprecated Crippling Agent
		4479,    -- Burning Charm
		4480,    -- Thundering Charm
		4481,    -- Cresting Charm
		4941,    -- Really Sticky Glue
		5079,    -- Cold Basilisk Eye
		5457,    -- Severed Voodoo Claw
		6436,    -- Burning Gem
		7344,    -- Torch of Holy Flame
		7734,    -- Six Demon Bag
		9328,    -- Super Snapper FX
		9394,    -- Horned Viking Helmet
		10588,   -- Goblin Rocket Helmet
		10720,   -- Gnomish Net-o-Matic Projector
		11170,   -- Deprecated Silver Totem of Aquementas
		11522,   -- Silver Totem of Aquementas
		11565,   -- Crystal Yield
		12288,   -- Encased Corrupt Ooze
		12646,   -- Infus Emerald
		12647,   -- Felhas Ruby
		13509,   -- Clutch of Foresight
		13514,   -- Wail of the Banshee
		17202,   -- Snowball
		17310,   -- Aspect of Neptulon
		20084,   -- Hunting Net
		20908,   -- Festival of Nian Firework
		21038,   -- Hardpacked Snowball
		21713,   -- Elune's Candle
		22200,   -- Silver Shafted Arrow
		22206,   -- Bouquet of Red Roses
		22218,   -- Handful of Rose Petals
		220649,  -- Merithra's Inheritence
		233226,  -- Ancient Zandalarian Rope
	},
	[35] = {
		1258,    -- Bind On Use Test Item
		1399,    -- Magic Candle
		1402,    -- Brimstone
		8688,    -- Bind On Acquire Test Item
		18904,   -- Zorbin's Ultra-Shrinker
		220568,  -- Temple Explorer's Gun Axe
		233216,  -- Freez-O-Matic Ray
	},
	[40] = {
		13213,   -- Smolderweb's Eye (its spell is 40 yd, not 30 as LibRangeCheck lists it)
		4945,    -- Faintly Glowing Skull
		8348,    -- Helm of Fire
		191414,  -- Skeletal Artifact
		208773,  -- Fishing Harpoon
		208843,  -- Battle Totem
		209047,  -- Gnarled Harpoon
	},
	[45] = {
		221316,  -- Premo's Poise-Demanding Uniform
	},
}
-- CheckInteractDistance 3 and 4 flip at fixed centre distances for every race and target
-- (Distance to Target's measurement on Forever, E.INTERACT); kept here as listed yards.
local INTERACT = { [3] = E.INTERACT[3] - E.REACH, [4] = E.INTERACT[4] - E.REACH }

-- Spells that only target your pet answer for the pet, not the target (Distance to Target saw
-- Health Funnel say "in range" to a mob 37+ yd away). By name so every rank counts:
-- Health Funnel, Mend Pet, Feed Pet, Revive Pet, Eyes of the Beast.
local PET_SPELLS = { 755, 136, 6991, 982, 1002 }
-- A spell answer this far outside the item and interact steps is wrong, not noise.
local SPELL_TOLERANCE = 1.5

local function Plain(value)
	if issecretvalue(value) then return nil end
	return value
end

-- true, false, or nil; second value true when the answer could not be read at all.
local function Ask(func, ...)
	local ok, result = pcall(func, ...)
	if not ok or issecretvalue(result) then return nil, true end
	if result == nil then return nil, false end
	return result and true or false
end

local function ItemTest(id, unit) return Ask(C_Item.IsItemInRange, id, unit) end
local function InteractTest(index, unit) return Ask(CheckInteractDistance, unit, index) end

local checks   -- sorted by range: { range = yards, test = function, arg = id or index }
local spells   -- spellbook spells with a range: { id, minRange, range }; nil answer = no info

-- True when the spell can only be cast on friendly units.
local function HelpOnly(id)
	local okHelp, help = pcall(C_Spell.IsSpellHelpful, id)
	local okHarm, harm = pcall(C_Spell.IsSpellHarmful, id)
	if not okHelp or not okHarm or issecretvalue(help) or issecretvalue(harm) then return false end
	return help and not harm and true or false
end

local function BuildSpells()
	spells = {}
	local petNames, seen = {}, {}
	for _, id in ipairs(PET_SPELLS) do
		local ok, name = pcall(C_Spell.GetSpellName, id)
		if ok and Plain(name) then petNames[name] = true end
	end
	local bank = Enum.SpellBookSpellBank.Player
	local ok, lines = pcall(C_SpellBook.GetNumSpellBookSkillLines)
	for line = 1, ok and Plain(lines) or 0 do
		local okLine, info = pcall(C_SpellBook.GetSpellBookSkillLineInfo, line)
		if okLine and info then
			for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
				local okItem, item = pcall(C_SpellBook.GetSpellBookItemInfo, slot, bank)
				local id = okItem and item and not item.isPassive and Plain(item.spellID)
				if id and id ~= AUTO_SHOT then
					local okName, name = pcall(C_Spell.GetSpellName, id)
					local okInfo, spell = pcall(C_Spell.GetSpellInfo, id)
					local minRange = okInfo and spell and Plain(spell.minRange)
					local maxRange = okInfo and spell and Plain(spell.maxRange)
					if minRange and maxRange and maxRange > 0 and not (okName and petNames[name])
						and not HelpOnly(id) then
						local key = minRange .. "-" .. maxRange
						if not seen[key] then
							seen[key] = true
							spells[#spells + 1] = { id = id, minRange = minRange > 0 and minRange or nil, range = maxRange }
						end
					end
				end
			end
		end
	end
end

local function Build()
	checks = {}
	for range, ids in pairs(HOSTILE_ITEMS) do
		for _, id in ipairs(ids) do
			local ok, known = pcall(C_Item.GetItemInfoInstant, id)
			if ok and known then
				pcall(C_Item.RequestLoadItemDataByID, id)   -- an item answers only once its data is loaded
				checks[#checks + 1] = { range = range, test = ItemTest, arg = id }
			end
		end
	end
	for index, range in pairs(INTERACT) do
		checks[#checks + 1] = { range = range, test = InteractTest, arg = index }
	end
	table.sort(checks, function(a, b) return a.range < b.range end)
	BuildSpells()
end

local function IsHunter()
	local _, class = UnitClass("player")
	return Plain(class) == "HUNTER"
end

-- low, high in yards (high may be INF) and whether Auto Shot can fire; nil when nothing answered.
-- mem: checks that have answered for this unit, so a later plain nil reads as "out of range".
-- A check that says "in range" while a longer check says "out of range" at the same moment is lying
-- (wrong range in its data); its answer is ignored, and after BAD_STRIKES such moments it is dropped.
local BAD_STRIKES = 3
local strikes = {}

local function Measure(unit, mem)
	if not checks then Build() end
	local low, answered = 0, false
	local hits = {}
	for _, check in ipairs(checks) do
		if (strikes[check] or 0) < BAD_STRIKES then
			local inRange, unread = check.test(check.arg, unit)
			if inRange ~= nil then
				mem[check] = true
			elseif not unread and mem[check] then
				inRange = false
			end
			if inRange then
				hits[#hits + 1] = check
				answered = true
			elseif inRange == false then
				low, answered = math.max(low, check.range), true
			end
		end
	end
	local high = INF
	for _, check in ipairs(hits) do
		if check.range < low then
			strikes[check] = (strikes[check] or 0) + 1
		elseif check.range < high then
			high = check.range
		end
	end
	-- Spells last; one that contradicts the item and interact steps is struck like a lying item.
	for _, spell in ipairs(spells) do
		if (strikes[spell] or 0) < BAD_STRIKES then
			local inRange = Ask(C_Spell.IsSpellInRange, spell.id, unit)
			if inRange ~= nil then
				local wrong
				if inRange then
					wrong = spell.range < low - SPELL_TOLERANCE or (spell.minRange and spell.minRange > high + SPELL_TOLERANCE)
				else
					wrong = not spell.minRange and spell.range > high + SPELL_TOLERANCE
				end
				if wrong then
					strikes[spell] = (strikes[spell] or 0) + 1
				elseif inRange then
					high = math.min(high, spell.range)
					if spell.minRange then low = math.max(low, spell.minRange) end
					answered = true
				elseif not spell.minRange then   -- out of a spell with a minimum: too close or too far
					low, answered = math.max(low, spell.range), true
				end
			end
		end
	end
	local auto = Ask(C_Spell.IsSpellInRange, AUTO_SHOT, unit)
	if auto and low <= AUTO_MAX then
		low, high, answered = math.max(low, AUTO_MIN), math.min(high, AUTO_MAX), true
	elseif auto == false and low >= AUTO_MIN and high == INF then
		low = math.max(low, AUTO_MAX)   -- past 8 yd and Auto Shot says no: past 35
	end
	if not answered then return nil end
	return math.min(low, high), high, auto
end

-- Everything left of the bar (elite mark, raid icon, diminishing returns) hangs on plate.leftEdge,
-- which moves out past the yards box while it shows.
local function SetLeftEdge(plate, shown)
	plate.leftEdge:ClearAllPoints()
	if shown then
		plate.leftEdge:SetPoint("RIGHT", plate.rangeBox, "LEFT", -1, 0)
	else
		plate.leftEdge:SetPoint("RIGHT", plate.health, "LEFT", -(plate.leftInset or 0), 0)
	end
end

-- Room kept free between the bar and what hangs left of it (the Bestial Wrath icon, Plate.lua).
function ns.SetLeftInset(plate, inset)
	if (plate.leftInset or 0) == inset then return end
	plate.leftInset = inset
	SetLeftEdge(plate, plate.rangeBox:IsShown())
end

function ns.BuildRangeBox(plate)
	plate.leftEdge = CreateFrame("Frame", nil, plate)
	plate.leftEdge:SetSize(1, 1)
	local box = CreateFrame("Frame", nil, plate)
	plate.rangeBox = box
	box:SetSize(18, 18)
	box:SetPoint("RIGHT", plate.health, "LEFT", -1, 0)
	box:SetFrameLevel(plate:GetFrameLevel() + 4)
	box.icon = box:CreateTexture(nil, "ARTWORK")
	box.icon:SetPoint("TOPLEFT", 1, -2)
	box.icon:SetPoint("BOTTOMRIGHT", -1, 2)
	box.icon:SetColorTexture(0, 0, 0, 0.6)       -- the level box's own look
	box.text = box:CreateFontString(nil, "OVERLAY", "GameFontWhiteTiny2")
	box.text:SetPoint("CENTER", 0, 0)
	box:Hide()
	SetLeftEdge(plate, false)
	plate.rangeTracker = E.NewTracker()
end

-- The player's own world position in yards, or nil where the game hides it (instances).
local function PlayerPosition()
	local ok, y, x = pcall(UnitPosition, "player")
	if ok and type(x) == "number" and type(y) == "number" and not issecretvalue(x) and not issecretvalue(y) then
		return x, y
	end
end

-- Exact centre distance where the game gives one (group members in the open world, a few NPCs).
local function ExactCentre(unit)
	local ok, squared, checked = pcall(UnitDistanceSquared, unit)
	if ok and not issecretvalue(squared) and not issecretvalue(checked) and checked == true
		and type(squared) == "number" and squared > 0 then
		return math.sqrt(squared)
	end
end

local function HideBox(plate)
	if plate.rangeBox:IsShown() then
		plate.rangeBox:Hide()
		SetLeftEdge(plate, false)
	end
end

-- Whether this plate carries the yards box: the hunter's attackable target, option on.
local function RangeWanted(plate)
	local unit = plate.unit
	if not unit or plate.isFriend or plate.nameOnly or not ns.db.general.showRange or not IsHunter() then return false end
	if not Plain(UnitIsUnit(unit, "target")) then return false end
	return Plain(UnitCanAttack("player", unit)) and not Plain(UnitIsDeadOrGhost(unit))
end

function ns.UpdateRange(plate)
	if not plate.rangeBox then return end
	if not RangeWanted(plate) then
		plate.rangeMem, plate.rangeGUID = nil, nil
		HideBox(plate)
		return
	end
	local guid = Plain(UnitGUID(plate.unit))
	if guid ~= plate.rangeGUID or not plate.rangeMem then
		plate.rangeGUID, plate.rangeMem = guid, {}
	end
	local tracker = plate.rangeTracker
	if guid ~= plate.rangeTrackedGUID then
		tracker:Reset()
		plate.rangeTrackedGUID = guid
	end
	local low, high, auto = Measure(plate.unit, plate.rangeMem)
	local exact = ExactCentre(plate.unit)
	local text, yards
	if exact then
		tracker:Exact(exact)
		yards = math.max(math.floor(exact - E.REACH + 0.5), 0)
		text = yards < 5 and "<5 yd" or ("%d yd"):format(yards)
	elseif not low then
		tracker:Reset()
		HideBox(plate)
		return
	else
		-- Centre distances for the filter: every check flips E.REACH past its listed yards.
		local px, py = PlayerPosition()
		local _, kind = tracker:Update(GetTime(), px, py, low > 0 and low + E.REACH or 0,
			high == INF and math.huge or high + E.REACH)
		if kind == "estimate" or kind == "unsure" then
			yards = tracker.shown
			text = (kind == "unsure" and "~%d yd" or "%d yd"):format(yards)
		elseif high == INF then
			text = ("%d+ yd"):format(low)
		elseif low <= 0 then
			text = ("<%d yd"):format(high)
		else
			text = ("%d yd"):format(high)
		end
	end
	local box, color = plate.rangeBox
	if auto then
		color = GREEN
	elseif (yards or high) < AUTO_MIN then
		color = RED
	else
		color = GREY
	end
	box.text:SetText(text)
	box.text:SetTextColor(color[1], color[2], color[3])
	box:SetWidth(math.max(18, math.ceil(box.text:GetStringWidth()) + 6))
	if not box:IsShown() then
		box:Show()
		SetLeftEdge(plate, true)
	end
end

-- Range changes without an event: the target's plate is measured ten times a second.
local ticker = CreateFrame("Frame")
local since = 0
ticker:SetScript("OnUpdate", function(_, elapsed)
	since = since + elapsed
	if since < TICK then return end
	since = 0
	if not ns.active or not ns.db or not ns.db.general.showRange then return end
	for _, plate in pairs(ns.active) do
		if plate.rangeBox and (plate.rangeBox:IsShown() or RangeWanted(plate)) then ns.UpdateRange(plate) end
	end
end)

-- Item data may arrive later; spells change on level up.
local watch = CreateFrame("Frame")
watch:RegisterEvent("PLAYER_LOGIN")
watch:RegisterEvent("SPELLS_CHANGED")
watch:SetScript("OnEvent", function() checks, strikes = nil, {} end)
