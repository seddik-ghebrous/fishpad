-- Debug script to test fishing skill detection
-- Run this in-game with /run to see what data is available

print("=== FISHING SKILL DEBUG ===")

-- Test 1: GetProfessions API
print("\n--- GetProfessions API ---")
local prof1, prof2 = GetProfessions()
for _, profIndex in ipairs({prof1, prof2}) do
    if profIndex then
        local name, icon, rank, maxRank, numSpells, spelloffset, skillLine = GetProfessionInfo(profIndex)
        if name and name:find("Fishing") then
            print(string.format("Found: %s", name))
            print(string.format("  Rank: %d", rank or 0))
            print(string.format("  MaxRank: %d", maxRank or 0))
            print(string.format("  SkillLine: %d", skillLine or 0))
        end
    end
end

-- Test 2: C_TradeSkillUI API (if available)
print("\n--- C_TradeSkillUI API ---")
if C_TradeSkillUI and C_TradeSkillUI.GetAllProfessionTradeSkillLines then
    local professions = C_TradeSkillUI.GetAllProfessionTradeSkillLines()
    print(string.format("Found %d profession lines", #professions))
    for _, profID in ipairs(professions or {}) do
        local profInfo = C_TradeSkillUI.GetProfessionInfoBySkillLineID(profID)
        if profInfo and profInfo.professionName and profInfo.professionName:find("Fishing") then
            print(string.format("Found: %s", profInfo.professionName))
            print(string.format("  SkillLevel: %d", profInfo.skillLevel or 0))
            print(string.format("  MaxSkillLevel: %d", profInfo.maxSkillLevel or 0))
            print(string.format("  SkillLineID: %d", profID))
        end
    end
else
    print("C_TradeSkillUI not available")
end

-- Test 3: Current Zone
print("\n--- Zone Info ---")
print(string.format("Zone: %s", GetZoneText()))
print(string.format("SubZone: %s", GetSubZoneText()))

-- Test 4: Check if character has fishing
print("\n--- Fishing Spell Check ---")
local hasFishing = IsSpellKnown(131474) or IsSpellKnown(7620) or IsSpellKnown(271990)
print(string.format("Has Fishing Spell: %s", tostring(hasFishing)))

print("\n=== END DEBUG ===")
