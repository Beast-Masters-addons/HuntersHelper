local addonName = ...
---@type HuntersHelper
local addon = _G.LibStub("AceAddon-3.0"):GetAddon(addonName)
---@class HHUtils
local lib = addon:NewModule("Utils", "AceConsole-3.0")

---@type LibHunterPetSpells
local PetSpells = _G.LibStub('LibHunterPetSpells')
local C_Spell = _G.C_Spell
local RANK = _G.RANK --Localized global string

function lib:spellDescription(spellId, pretty)
    local spellInfo = PetSpells.getSpellInfo(spellId)
    local spellName = C_Spell.GetSpellName(spellId)
    if not spellName then
        self:Print(("Localized name not found for spell %d"):format(spellId))
        spellName = spellInfo["name"]
    end
    --DevTools_Dump(spellInfo)
    if (spellInfo["rank"]) then
        if (pretty) then
            --return string.format("%s ("..RANK.." %d)", spellName, spellInfo["rank"]);
            return ("%s (%s %d)"):format(spellName, RANK, spellInfo["rank"])
        else
            return spellName .. " " .. spellInfo["rank"];
        end
    else
        return spellName;
    end
end