------------------------------------------------------
-- HuntersHelper.lua
-- @project-revision@ @project-date-iso@
------------------------------------------------------
local addonName = ...
---@type HuntersHelper
local addon = _G.LibStub("AceAddon-3.0"):GetAddon(addonName)
---@type HuntersHelperConfig
local config = addon:GetModule("HuntersHelperConfig")
---@type HuntersHelperLDB
local ldb = addon:GetModule("HuntersHelperLDB")
---@type HHUtils
local utils = addon:GetModule("Utils")
---@type BMUtils
local bm_utils = _G.LibStub("BMUtils")
---@type BMUtilsText
local text_utils = _G.LibStub("BMUtilsText")
---@type LibHunterPetInfo
local LibPet = _G.LibStub('LibHunterPetInfo')
---@type LibHunterPetSpells
local PetSpells = _G.LibStub('LibHunterPetSpells')
---@type LibHunterPetTraining
local training = _G.LibStub("LibHunterPetTraining")
---@type HHSpells
local HHSpells = addon:GetModule("HHSpells")
---@type ZoneInfo
local ZoneInfo = _G.LibStub('ZoneInfo')
---@type HHZoneLocale
local HHZoneLocale = addon:GetModule('HHZoneLocale')
_G['HHVersion'] = 'HuntersHelper @project-version@ @game-type@ LibHunterPetInfo '..LibPet.version
local L = _G.LibStub("AceLocale-3.0"):GetLocale("GFW_HuntersHelper")

-- Saved configuration & info
local spellNamesToIcons = PetSpells.generateNamesToIcons()
FHH_KnownSpells = {};

-- Runtime state
FHH_State = { };
FHH_State.TamingCritter = nil;
FHH_State.TamingType = nil;
FHH_UISpellCraftIndices = {};

-- Constants
MAX_REPORTED_ZONES = 4;
FHH_NonSpellKeys = {
	t=1,
	f=1,
	z=1,
	min=1,
	max=1,
};
local InCombatLockdown = _G.InCombatLockdown

function CraftIsPetTraining()
	if GetCraftButtonToken() == 'TRAIN' then
		return true
	else
		return false
	end
end

function FHH_OnLoad(self)
    self:RegisterEvent("PLAYER_ENTERING_WORLD");
    self:RegisterEvent("ADDON_LOADED");
    self:RegisterEvent("UPDATE_MOUSEOVER_UNIT");

	-- Register Slash Commands
	SLASH_FHH1 = "/huntershelper";
	SLASH_FHH2 = "/hh";
	SlashCmdList["FHH"] = function(msg)
		FHH_ChatCommandHandler(msg);
	end
	
end

function FHH_OnEvent(self, event, ...)
	local arg1 = ...
	--DevTools_Dump({event=event, arg1=arg1, arg2=arg2, arg3=arg3, arg4=arg4, arg5=arg5, arg6=arg6, arg7=arg7, arg8=arg8, arg9=arg9});

	if ( event == "PLAYER_ENTERING_WORLD" or (event == "ADDON_LOADED" and arg1 == addonName)) then
		_G['HH_SpellNamesToId'] = PetSpells.idToName(true)

		_, realClass = UnitClass("player");
		if (realClass == "HUNTER") then
			-- only do stuff related to taming and checking hunter spells if you're a hunter.
			self:RegisterEvent("UNIT_NAME_UPDATE");
			self:RegisterEvent("CHAT_MSG_SYSTEM");
		end
		self:UnregisterEvent("ADDON_LOADED");

	elseif ( event == "UPDATE_MOUSEOVER_UNIT" ) then
		if InCombatLockdown() then
			return
		end
		if ( UnitExists("mouseover") and not UnitPlayerControlled("mouseover") and config:get("beastTooltip") ) then

			local _, myClass = UnitClass("player");
			if (config:get("onlyHunter") and myClass ~= "HUNTER") then return end

			FHH_ModifyTooltip("mouseover");
		end

	elseif ( event == "UNIT_NAME_UPDATE" ) then

		if ( arg1 == "pet" and FHH_State.TamingCritter ) then
			local loyaltyDescription = GetPetLoyalty();
			if (loyaltyDescription) then
				local _, _, loyaltyLevel = string.find(loyaltyDescription, "(%d+)");
				if (tonumber(loyaltyLevel) and tonumber(loyaltyLevel) > 1) then
					GFWUtils.Print("Got "..event.." but pet's loyalty > 1; ignoring.");
					FHH_State.TamingCritter = nil;
					FHH_State.TamingType = nil;
					return;
				end
			end
			if (UnitName("pet") ~= UnitCreatureFamily("pet")) then
				GFWUtils.Print("Got "..event.." but pet's UnitName() ~= UnitCreatureFamily(); ignoring.");
				FHH_State.TamingCritter = nil;
				FHH_State.TamingType = nil;
				return;
			end
			--GFWUtils.Print(event..": checking newly tamed pet");
			FHH_State.TamingCritter = nil;
			FHH_State.TamingType = nil;
		end

	elseif ( event == "CHAT_MSG_SYSTEM" ) then

		local pattern = GFWUtils.FormatToPattern(ERR_LEARN_SPELL_S); -- "You have learned a new spell: %s."
		local _, _, compositeSpellName = string.find(arg1, pattern);
		if (compositeSpellName == nil) then return; end

		local _, _, spellName, rankNum = string.find(compositeSpellName, "(.+) %(.+ (%d+)%)");
		if (spellName and rankNum and spellName ~= "" and rankNum ~= "" ) then
			HHSpells:saveCurrentPetSpells()
		end
	end

end

function FHH_ChatCommandHandler(msg)
	--TODO: Replace with AceConfigCmd

	if (msg == "") then
		if (not FHH_ShowUI()) then
			FHH_ChatCommandHandler("help");
		end
		return;
	end
	
	if ( msg == "help" ) then
		GFWUtils.Print(addon.name.." "..addon.version..":");
		
		GFWUtils.Print(GFWUtils.Hilite(GFWUtils.Hilite(SLASH_FHH1).." | "..GFWUtils.Hilite(SLASH_FHH2)).." - "..FHH_HELP_SHOWUI);
		GFWUtils.Print(GFWUtils.Hilite(GFWUtils.Hilite(SLASH_FHH1).." | "..GFWUtils.Hilite(SLASH_FHH2)).." <command> ");
		GFWUtils.Print("/huntershelper /hh <command>");
		GFWUtils.Print("- "..GFWUtils.Hilite("help").." - "..FHH_HELP_HELP);
		GFWUtils.Print("- "..GFWUtils.Hilite("on").." | "..GFWUtils.Hilite("off").." | "..GFWUtils.Hilite("onlyhunter").." - "..FHH_HELP_TOOLTIP);
		GFWUtils.Print("- "..GFWUtils.Hilite("button").." | "..GFWUtils.Hilite("minimap").." - "..FHH_HELP_MINIMAP);
		GFWUtils.Print("- "..GFWUtils.Hilite("reset").." - "..FHH_HELP_RESET);
		GFWUtils.Print("- "..GFWUtils.Hilite("status").." - "..FHH_HELP_STATUS);
		GFWUtils.Print("- "..GFWUtils.Hilite("find <ability> <rank>").." - "..FHH_HELP_FIND);
		return;
	end

	if (msg == "version") then
		GFWUtils.Print(addon.version);
		return;
	end
		
	if (msg == "onlyhunter") then
		_G['HuntersHelperDB'].beastTooltip = true
		_G['HuntersHelperDB'].onlyHunter = true
		GFWUtils.Print(L["Hunter's Helper additions to beast tooltips are enabled, but only when playing a hunter character."]);
		return;
	end
	if (msg == "on") then
		_G['HuntersHelperDB'].beastTooltip = true
		_G['HuntersHelperDB'].onlyHunter = false
		GFWUtils.Print(L["Hunter's Helper additions to beast tooltips are enabled."]);
		return;
	end
	if (msg == "off") then
		_G['HuntersHelperDB'].beastTooltip = false
		GFWUtils.Print(L["Hunter's Helper additions to beast tooltips are disabled."]);
		return;
	end

	if (msg == "button" or msg == "minimap") then
		_G['HuntersHelperDB'].showMinimapButton = not _G['HuntersHelperDB'].showMinimapButton
		ldb:updateCount()
		return;
	end

	if ( msg == "status" ) then
		if _G['HuntersHelperDB'].beastTooltip and _G['HuntersHelperDB'].onlyHunter then
			GFWUtils.Print(L["Hunter's Helper additions to beast tooltips are enabled, but only when playing a hunter character."]);
		elseif not _G['HuntersHelperDB'].beastTooltip then
			GFWUtils.Print(L["Hunter's Helper additions to beast tooltips are disabled."]);
		else
			GFWUtils.Print(L["Hunter's Helper additions to beast tooltips are enabled."]);
		end
		return;
	end
	
	if (msg == "reset") then
		_G.HunterPetHelper.db:ResetProfile();
		GFWUtils.Print(L["Hunter's Helper has been reset to default options and all stored data cleared."]);

		if (training:isPetTraining()) then
			HHSpells:scanCraftFrame()
		else
			GFWUtils.Print(L["Hunter's Helper needs to collect info about what pet abilities you already know. Please type /hh or open your Beast Training window. (Info on future abilities will be collected as they are learned.)"]);
		end
		
		return;
	end
		
	local _, _, cmd, spellQuery, rankNum = string.find(msg, "(find%w*) ([^%d]+) *(%d*)");
	if (cmd == "find" or cmd == "findall") then
		if (spellQuery == nil or spellQuery == "") then
			GFWUtils.Print("Usage: "..GFWUtils.Hilite("/hh find <ability> <rank>"));
			return;
		end
		
		spellQuery = string.gsub(spellQuery, "^%s+", ""); -- strip leading spaces
		spellQuery = string.gsub(spellQuery, "%s+$", ""); -- and trailing spaces
		spellQuery = string.lower(spellQuery);

		-- try looking it up as a proper name, case insensitively

		for properName, spellIcon in pairs(spellNamesToIcons) do
			if (string.lower(properName) == spellQuery) then
				FHH_Find(spellIcon, rankNum)
				return
			end
		end
		GFWUtils.Print(L["%s is not a known beast ability."]:format(GFWUtils.Hilite(spellQuery)))
	end
	
	-- if we got all the way to here, we got invalid input.
	FHH_ChatCommandHandler("help");
	
end

function FHH_ShowUI()
	local _, _, _, _, loadable, _, _ = C_AddOns.GetAddOnInfo("GFW_HuntersHelperUI");

	if (not BT_Version ) then
		-- don't replace the training window if Awbee's BeastTraining mod already is
		
		_, realClass = UnitClass("player");
		if (loadable and realClass == "HUNTER" and UnitLevel("player") >= 10) then
			-- find Beast Training and cast it if we can
			-- this shows our UI and lets it get info from Craft APIs / substitute for the Training window
			bm_utils.CastSpellById(5149)
			return true
		end
	end

	-- if we can't do that, just show the UI and it'll be in "dumb" (not hooked up to Craft API) mode
	if (loadable and not C_AddOns.IsAddOnLoaded("GFW_HuntersHelperUI")) then
		LoadAddOnWithErrorHandling("GFW_HuntersHelperUI");
	end
	if (C_AddOns.IsAddOnLoaded("GFW_HuntersHelperUI")) then
		-- without the CraftFrame around, we should set things up so our layout gets handled right
		FHH_UI:SetAttribute("UIPanelLayout-defined", true)
		FHH_UI:SetAttribute("UIPanelLayout-enabled", true)
		FHH_UI:SetAttribute("UIPanelLayout-area", "left")
		FHH_UI:SetAttribute("UIPanelLayout-pushable", 7)
		FHH_UI:SetAttribute("UIPanelLayout-whileDead", true)
		
		ShowUIPanel(FHH_UI);
		FHH_ReplacingCraftFrame = nil;
		return true;
	end
	
end

function FHH_MinimapButtonTooltip()
	GameTooltip:SetText(addon.name .. " " .. addon.version);
	utils:beastsTooltip(GameTooltip)
	GameTooltip:Show();
end

local function tooltipIsBeastLore()
	local pattern = _G.GFWUtils.FormatToPattern(_G.PET_SPELLS_TEMPLATE)
	for lineNum = 1, _G['GameTooltip']:NumLines() do
		local line = _G["GameTooltipTextLeft" .. lineNum]
		local _, _, match = string.find(line:GetText(), pattern)
		if match then
			return line
		end
	end
	return false
end


function FHH_ModifyTooltip(unit)
	local creepName = UnitName(unit);
	local creepLevel = UnitLevel(unit);
	local creepFamily = UnitCreatureFamily(unit);
	local creepType = UnitClassification(unit);
	local guid = UnitGUID(unit) or ""
	local creepId = tonumber(guid:match("-(%d+)-%x+$"), 10)

	local unlocalizedCreepName = GFWTable.KeyOf(FHH_Localized, creepName);
	if (unlocalizedCreepName) then
		creepName = unlocalizedCreepName;
	end

	-- look up the list of abilities we think this critter has
	local abilitiesList = LibPet.petSpells(creepId)

	if (abilitiesList and _G.GFWTable.Count(abilitiesList) > 0) then
		-- build textual description from that list (with color coding if you're a hunter)
		local coloredList = {};
		local _, myClass = UnitClass("player");
		for _, spellId in ipairs(abilitiesList) do
			--local spellId, spellName = PetSpells.getSpellFromIcon(spellIcon, rankNum)
			local spell = PetSpells.getSpellInfo(spellId)

			if (myClass == "HUNTER") then
				if (HHSpells:isSpellKnown(spell['icon'], spell['rank']) ~= nil) then
					table.insert(coloredList,GRAY_FONT_COLOR:WrapTextInColorCode(utils:spellDescription(spellId)))
				else
					table.insert(coloredList,GREEN_FONT_COLOR:WrapTextInColorCode(utils:spellDescription(spellId)))
				end
			else
				table.insert(coloredList, utils:spellDescription(spellId))
			end
		end
		local abilitiesText = table.concat(coloredList, ", ");
		abilitiesText = string.gsub(abilitiesText, "( %d+)", " ("..RANK.."%1)");

		-- add it to the tooltip (or, if Beast Lore, replace its line with our color-coded one)
		local lineText = tooltipIsBeastLore()
		if (lineText) then
			lineText:SetText(GFWUtils.LtY(string.format(PET_SPELLS_TEMPLATE, abilitiesText)));
		else
			GameTooltip:AddLine(GFWUtils.LtY(string.format(PET_SPELLS_TEMPLATE, abilitiesText)), 1.0, 1.0, 1.0);
			GameTooltip:SetHeight(GameTooltip:GetHeight() + 14);
			local width = 20 + getglobal(GameTooltip:GetName().."TextLeft"..GameTooltip:NumLines()):GetWidth();
			if ( GameTooltip:GetWidth() < width ) then
				GameTooltip:SetWidth(width);
			end
		end
	end

end

------------------------------------------------------
-- CraftFrame replacement

-- If we try to hide the CraftFrame, its OnHide handler will call CloseCraft(),
-- which causes the Craft APIs to stop providing the hooks we need into Beast Training.
-- Since our frame is the same size and shape as the CraftFrame, we just
-- make the CraftFrame transparent, bury it at a strata below our frame, and
-- attach our frame to it.

FHH_CraftFrameSettings = {};

function FHH_HideCraftFrame(self)
	if not FHH_UI then
		return
	end
	if (not FHH_CraftFrameSettings.hidden) then
		FHH_CraftFrameSettings.hidden = true;
	    FHH_CraftFrameSettings.strata = CraftFrame:GetFrameStrata();
	    FHH_CraftFrameSettings.alpha  = CraftFrame:GetAlpha();
	
	    CraftFrame:SetAlpha(0);
	    CraftFrame:SetFrameStrata("BACKGROUND");
		FHH_UI:SetPoint("TOPLEFT", CraftFrame, "TOPLEFT", 0, 0);
		if (not GFWTable.KeyOf(UISpecialFrames, "FHH_UI")) then
			-- with our position tied to the CraftFrame's, we just need to make sure we're closable with esc
			table.insert(UISpecialFrames, self:GetName());
		end
	end
end

function FHH_RestoreCraftFrame()
	FHH_CraftFrameSettings.hidden = false;
    if FHH_CraftFrameSettings.alpha then
        CraftFrame:SetAlpha(FHH_CraftFrameSettings.alpha)
    end
    if FHH_CraftFrameSettings.strata then
        CraftFrame:SetFrameStrata(FHH_CraftFrameSettings.strata)
    end
	if (FHH_UI) then
		FHH_UI:Hide();
	end
end

------------------------------------------------------

function FHH_Find(spellIcon, rankNum) --TODO: Rewrite this
	rankNum = tonumber(rankNum);
	local spellId = PetSpells.getSpellFromIcon(spellIcon, rankNum or 1)
	local spellInfo = PetSpells.getSpellInfo(spellId)
	local niceSpellName = _G.GetSpellInfo(spellInfo['id'])
	local isTrainer = PetSpells.getSpellSource(spellIcon) == 'trainer'

	if (rankNum) then
		if (not spellInfo) then
			GFWUtils.Print(L["%s is not known to have a rank %s."]:format(
					GFWUtils.Hilite(niceSpellName), GFWUtils.Hilite(rankNum)));
			return;
		end

		-- report minimum pet level for ability
		local minLevel = spellInfo['level'];
		local petLevel = MAX_PLAYER_LEVEL;
		if (UnitExists("pet")) then
			petLevel = tonumber(UnitLevel("pet"));
		end

		if (minLevel == nil) then
			local msg = RED_FONT_COLOR:WrapTextInColorCode(L["Hunter's Helper %s error:"])
			msg = msg .. L[" missing level info for %s. Please open an issue on GitHub"]
			local spell = GFWUtils.Hilite(niceSpellName.." "..rankNum)
			GFWUtils.Print(msg:format(addon.version, spell));
		else
			if (type(minLevel) == "string") then
				GFWUtils.Print(
						L["%s requires at least pet level %s. (Assumed because it was found on a beast of this level that you tamed. Open your Beast Training window and Hunter's Helper can collect more accurate information.)"]
								:format(
								GFWUtils.Hilite(niceSpellName .. " " .. rankNum),
								GFWUtils.Hilite(minLevel)))
			elseif (petLevel >= minLevel) then
				GFWUtils.Print(L["%s requires pet level %s."]:format(
						GFWUtils.Hilite(niceSpellName.." "..rankNum), GFWUtils.Hilite(minLevel)))
			else
				GFWUtils.Print(L["%s requires pet level %s."]:format(
						GFWUtils.Hilite(niceSpellName.." "..rankNum), GFWUtils.Red(minLevel)))
			end
		end
	else
		local knownRanks = {};
		for rankTableNum in GFWTable.PairsByKeys(PetSpells.getSpellRanks(spellIcon)) do
			table.insert(knownRanks, rankTableNum);
		end

		GFWUtils.Print(L["Hunter's Helper has info on the following ranks of %s:"]:format(
				GFWUtils.Hilite(niceSpellName)) .. table.concat(knownRanks, " "))

		if isTrainer then
			local cmd = HIGHLIGHT_FONT_COLOR:WrapTextInColorCode("/hh find %s"):format(spellToken or "") --TODO: Find value for spellToken
			local msg = L["Type %s and a number to get info about that rank."]
			GFWUtils.Print(msg:format(cmd));
		end
	end

	-- report available creature families
	local families = PetSpells.learnableByFamilies(spellInfo['icon'])
	for key, familyId in pairs(families) do
		families[key] = LibPet.familyName(familyId)
	end
	local familyCount = _G.GFWTable.Count(families)

	if familyCount == _G.GFWTable.Count(LibPet.petFamilies()) then
		families = L["all beast families"]
	elseif familyCount == 1 then
		families = families[1]
	else
		families = table.concat(families, ", ");
	end
	GFWUtils.Print(L["%s is learnable by %s."]:format(GFWUtils.Hilite(niceSpellName), GFWUtils.Hilite(families)))

	-- case 1: first levels of Growl are innate
	if (spellIcon == "ability_physical_taunt" and rankNum and rankNum <= 2) then
		GFWUtils.Print(L["You should already know %s if you've learned Beast Training."]:format(
				GFWUtils.Hilite(niceSpellName .. " " .. rankNum)));
		return ;
	end

	-- case 2: spells taught by trainers, for which rank doesn't matter
	if (isTrainer) then
		local spellSummary = niceSpellName;
		if (rankNum) then
			spellSummary = spellSummary.." "..rankNum;
		end
		GFWUtils.Print(L["%s is learned from Pet Trainers (found in most major cities and some towns)"]:format(
				GFWUtils.Hilite(spellSummary)));
		return;
	end

	if (rankNum == nil and type(rankTable) == "table") then return; end --TODO: rankTable is not defined

	--case 3: lookup by spell and rank, report by zone (sanity check first)
	local maxZones = MAX_REPORTED_ZONES;
	if (cmd == "findall") then
		maxZones = 1000; -- arbitrarily high so we find everything.
	end
	if (rankNum) then
		GFWUtils.Print(format(L["%s can be learned from:"], GFWUtils.Hilite(niceSpellName.." "..rankNum)));
	else
		GFWUtils.Print(format(L["%s can be learned from:"], GFWUtils.Hilite(niceSpellName)));
	end

	local reportLines = FHH_GenerateFindReport(spellInfo['id'], maxZones);

	if (#reportLines > 0) then
		for _, reportLine in pairs(reportLines) do
			GFWUtils.Print(reportLine.zone.." "..GFWUtils.Hilite(FHH_CreatureListString(reportLine.critters)));
		end
	else
		GFWUtils.Print(L["Hunter's Helper %s: can't find any creatures with %s."]:format(
				addon.version, GFWUtils.Hilite(niceSpellName .. " " .. rankNum)));
	end
end

function FHH_CurrentZoneLearnableBeasts()
	if _G.C_Map.GetBestMapForUnit("player") == 1415 then
		return {}
	end
	local zoneId = ZoneInfo.getCurrentZoneId()
	if zoneId == nil then
		return {}
	end

	local pets = LibPet.zonePets(zoneId)
	if not pets then
		--@debug@
		print('No pets in current zone', zoneId)
		--@end-debug@
		return {}
	end
	local zoneCritters = {};
	for petId, petInfo in pairs(pets) do
		local spells = PetSpells.getFamilySpells(petInfo['family'])
		if spells then
			for _, spell in ipairs(spells) do
				if not HHSpells:isSpellKnown(spell['icon'], spell['rank']) then
					table.insert(zoneCritters, petId, petInfo);
				end
			end
		end
	end
	return zoneCritters
end

--/dump FHH_GenerateFindReport(1754, 1000)
function FHH_GenerateFindReport(spellId, maxZones)
	assert(maxZones, 'maxZones not set')
	local reportLines = {};
	local zoneId = ZoneInfo.getCurrentZoneId()

	--@debug@
	print('Current zone', zoneId)
	print('FHH_GenerateFindReport', spellId, maxZones)
	--@end-debug@
	local petList = PetSpells.getPetsWithSpell(spellId, zoneId)

	if (GFWTable.Count(petList) > 0) then
		table.insert(reportLines, {zone=_G.GetZoneText(), critters=petList});
	end

	if (maxZones > 1) then
		local zoneName = HHZoneLocale.unlocalize(_G.GetRealZoneText())
		local zoneConnections = GFWZones.ConnectionsForZone(zoneName)
		--DevTools_Dump(zoneConnections)
		--/dump _G.LibStub('LibTouristClassic-1.0'):IterateBorderZones(_G.C_Map.GetBestMapForUnit("player"))
		--local borders = Tourist:IterateBorderZones(_G.C_Map.GetBestMapForUnit("player"))
		if (zoneConnections == nil) then
			-- player is in an unknown zone; instead of doing nothing, let's pick a known zone to start searching from.
			local _, race = UnitRace("player");
			if (race == "Night Elf") then
				zoneName = "Teldrassil";
			elseif (race == "Dwarf") then
				zoneName = "Dun Morogh";
			elseif (race == "Gnome") then
				zoneName = "Dun Morogh";
			elseif (race == "Human") then
				zoneName = "Elwynn Forest";
			elseif (race == "Draenei") then
				zoneName = "Azuremyst Isle";
			elseif (race == "Tauren") then
				zoneName = "Mulgore";
			elseif (race == "Orc") then
				zoneName = "Durotar";
			elseif (race == "Troll") then
				zoneName = "Durotar";
			elseif (race == "Scourge") then
				zoneName = "Tirisfal Glades";
			elseif (race == "Blood Elf") then
				zoneName = "Eversong Woods";
			else
				-- unlikely, but in case we can't parse the race name...
				local faction = UnitFactionGroup("player");
				if (faction == "Alliance") then
					zoneName = "Ironforge";
				elseif (faction == "Horde") then
					zoneName = "Orgrimmar";
				else
					-- on the off chance we can't even parse a major-faction name...
					zoneName = "Stranglethorn Vale";
				end
			end
			zoneConnections = GFWZones.ConnectionsForZone(zoneName);
		end
	
		local shouldBreak;
		for _, zones in pairs(zoneConnections) do
			for _, zoneName in pairs(zones) do
				zoneId = HHZoneLocale.zoneIdFromName(zoneName)
				if zoneId then
					petList = PetSpells.getPetsWithSpell(spellId, zoneId)
					if (_G.GFWTable.Count(petList) > 0) then
						table.insert(reportLines, {zone=HHZoneLocale.localize(zoneName), critters=petList});
						if (#reportLines >= maxZones) then
							shouldBreak = true;
							break;
						end
					end
				end
			end
			if (shouldBreak) then break; end
		end
	end

	if _G.GFWTable.Count(petList) == 0 then
		--@debug@
		print('No pets found for spell', spellId)
		--@end-debug@
	end
	return reportLines;
end

function FHH_CreatureListString(critterList) --TODO: Rewrite this together with find
	_G['CritterList'] = critterList

	local listString = ""
	for _, petInfo in pairs(critterList) do
		listString = listString .. " " LibPet.petLevelString(petInfo)
	end
	listString = string.gsub(listString, ", $", "");
	return listString;
end

function FHH_SpellDescription(niceSpellName, rankNum, pretty)
	assert(niceSpellName, 'Spell name missing')
	if (rankNum and rankNum ~= 0) then
		if (pretty) then
			return string.format("%s ("..RANK.." %d)", niceSpellName, rankNum);
		else
			return niceSpellName.." "..rankNum;
		end
	else
		return niceSpellName;
	end
end

function FHH_SpellDescriptions(spellList)
	local descriptions = {};
	for spellToken, rankNum in pairs(spellList) do
		if (not FHH_NonSpellKeys[spellToken]) then
			table.insert(descriptions, FHH_SpellDescription(spellToken, rankNum));
		end
	end
	return descriptions;
end

function FHH_SpellHasLearnableBeasts(spellIcon, spellRank)
	local source = PetSpells.getSpellSources(spellIcon, spellRank)
	if (source == 'trainer') then
		return false
	elseif type(source) == 'table' then
		return true
	elseif source == nil or source == 'unknown' then
		return false
	else
		GFWUtils.Print('Unknown source '..source .. ', Icon: ' .. spellIcon .. ', Rank: ' .. spellRank)
		return false
		-- error('Unknown source '..source)
	end
end

function FHH_GetSpellBeastCount(spellIcon, spellRank)
	local sources = PetSpells.getSpellSources(spellIcon, spellRank)
	if type(sources) == 'table' then
		return #sources
	else
		return 0
	end
end

function FHH_ShowOptions()
	LibStub("AceConfigDialog-3.0"):Open(addon.name)
end
