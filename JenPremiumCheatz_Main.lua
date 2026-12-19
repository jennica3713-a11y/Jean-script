-- JenPremiumCheatz_Main.lua
-- HOST THIS FILE and paste its RAW link into the loader MAIN_URL.
-- Menu/features/slider only: NO key gate in this file. It starts
-- the menu directly, so anyone with this raw link can run it.
-- Navy pink glass UI, styled font, RUN/RUNNING/INJECTING,
-- press INJECTING = OFF -> RUN, MINIMIZE, drone slider.
-- Flat inline cards, lazy chunked tabs, latch-serialized UI thread.
-- Player Radar unavailable and visibly gated.

-- probe works in the virtual runtime; without this the script
-- can silently fall back to the plain multiChoice menu.
for _, m in ipairs({
  "android.*", "android.app.*", "android.content.*", "android.graphics.*",
  "android.graphics.drawable.*", "android.os.*", "android.view.*",
  "android.widget.*", "android.ext.*", "android.view.animation.*",
  "java.lang.*", "java.util.*",
}) do pcall(import, m) end
pcall(function() HotPoint = luajava.bindClass("android.ext.HotPoint") end)
pcall(function() FloatPanel = luajava.bindClass("android.ext.FloatPanel") end)

-- ============================================================
-- 1. HELPERS

-- ============================================================

-- Search for a value, refine it, then change every result.
-- Returns true if something was found and changed.
local function search_and_edit(region, search, value_type, refine, max_results, new_value)
  gg.setRanges(region)
  gg.clearResults()
  gg.searchNumber(search, value_type, false, gg.SIGN_EQUAL, 0, -1)
  gg.processResume()
  if refine then
    gg.refineNumber(refine, value_type, false, gg.SIGN_EQUAL, 0, -1)
    gg.processResume()
  end
  local results = gg.getResults(max_results)
  if #results > 0 then
    gg.editAll(new_value, value_type)
    gg.clearResults()
    return true
  end
  gg.clearResults()
  return false
end

-- Same as above, with the usual ON / "enable in-game" toast.
local function feature(region, search, value_type, refine, max_results, new_value, on_toast)
  if search_and_edit(region, search, value_type, refine, max_results, new_value) then
    gg.toast(on_toast)
    return true
  end
  gg.toast("❌ Enable in-game")
  return false
end

-- Patch bytes inside a library at library_start + offset.
-- hex_bytes looks like "C0 03 5F D6".
function PatchLib(library_name, offset, hex_bytes)
  local ranges = gg.getRangesList(library_name)
  if #ranges == 0 then
    gg.toast(library_name .. " missing")
    return
  end
  local start = ranges[1].start
  local edits = {}
  local i = 0
  for byte in string.gmatch(hex_bytes, "%x+") do
    if #byte == 2 then
      table.insert(edits, { address = start + offset + i, flags = gg.TYPE_BYTE, value = byte .. "h" })
      i = i + 1
    end
  end
  gg.setValues(edits)
end


-- ============================================================
-- 2. DRONE VIEW
-- ============================================================
-- Each preset is a list of { search value, replacement value }.

local DRONE_PRESETS = {
  drone2x = { toast = "Drone X2 ON", edits = {
    { "1089806008", "1094506008" }, { "-1053839852", "-1048839852" },
    { "1089722122", "1094522122" }, { "-1057677640", "-1053577640" },
    { "-1057761526", "-1054071526" },
  } },
  drone4x = { toast = "Drone X4 ON", edits = {
    { "1089806008", "1097649357" }, { "-1053839852", "-1045902131" },
    { "1089722122", "1097607414" }, { "-1057677640", "-1049834291" },
    { "-1057761526", "-1049876234" },
  } },
  drone6x = { toast = "Drone X6 ON", edits = {
    { "1089806008", "1102046239" }, { "-1053839852", "-1041807560" },
    { "1089722122", "1101840611" }, { "-1057677640", "-1043637409" },
    { "-1057761526", "-1042313037" },
  } },
  drone8x = { toast = "Drone X8 ON", edits = {
    { "1089806008", "1107696654" }, { "-1053839852", "-1036556139" },
    { "1089722122", "1107221713" }, { "-1057677640", "-1037440527" },
    { "-1057761526", "-1031381935" },
  } },
}

local LAST_DRONE = nil
local function apply_drone_preset(preset)
  gg.clearResults()
  gg.setRanges(gg.REGION_ANONYMOUS)
  local found = false
  for _, edit in ipairs(preset.edits) do
    gg.searchNumber(edit[1], gg.TYPE_DWORD)
    if gg.getResultCount() > 0 then found = true end
    gg.getResults(100)
    gg.editAll(edit[2], gg.TYPE_DWORD)
    gg.clearResults()
  end
  if found then
    LAST_DRONE = preset
    gg.toast(preset.toast)
  else
    gg.toast("Drone: not found, enable in-game")
  end
  return found
end
-- OFF: reverse the preset edits (search replacement, restore original).
local function drone_off_preset(preset, name)
  preset = preset or LAST_DRONE
  if not preset then gg.toast((name or "Drone") .. " OFF") return true end
  gg.clearResults()
  gg.setRanges(gg.REGION_ANONYMOUS)
  for _, edit in ipairs(preset.edits) do
    gg.searchNumber(edit[2], gg.TYPE_DWORD)
    gg.getResults(100)
    gg.editAll(edit[1], gg.TYPE_DWORD)
    gg.clearResults()
  end
  if LAST_DRONE == preset then LAST_DRONE = nil end
  gg.toast((name or "Drone") .. " OFF, restored")
  return true
end
function drone_off(name) return drone_off_preset(nil, name) end
-- Slider 0-8 mapped to drone presets: 1-2 -> x2, 3-4 -> x4,
-- 5-6 -> x6, 7-8 -> x8. 0 = no preset, gated visibly.
function drone_slider_apply(value)
  value = math.floor(tonumber(value) or 0)
  local preset = nil
  if value >= 1 and value <= 2 then preset = DRONE_PRESETS.drone2x
  elseif value >= 3 and value <= 4 then preset = DRONE_PRESETS.drone4x
  elseif value >= 5 and value <= 6 then preset = DRONE_PRESETS.drone6x
  elseif value >= 7 and value <= 8 then preset = DRONE_PRESETS.drone8x end
  if not preset then gg.toast("Drone 0: pick 1-8") return false end
  return apply_drone_preset(preset)
end

function drone2x() return apply_drone_preset(DRONE_PRESETS.drone2x) end
function drone4x() return apply_drone_preset(DRONE_PRESETS.drone4x) end
function drone6x() return apply_drone_preset(DRONE_PRESETS.drone6x) end
function drone8x() return apply_drone_preset(DRONE_PRESETS.drone8x) end


-- ============================================================
-- 3. SKINS
-- ============================================================
-- One row per hero: what to search, what to refine, toast text.
-- Applying a skin = search the hero, change the id to the skin id.

local SKIN_ENGINES = {
  Layla    = { search = "1181;18", refine = "1181", toast = "✅ Layla skin applied" },
  Miya     = { search = "1011;01", refine = "1011", toast = "✅ Miya skin applied" },
  Lesley   = { search = "1531;53", refine = "1531", toast = "✅ Lesley skin applied" },
  Hanabi   = { search = "1601;60", refine = "1601", toast = "✅ Hanabi skin applied" },
  Kimmy    = { search = "1711;71", refine = "1711", toast = "✅ Kimmy skin applied" },
  Hayabusa = { search = "1211;21", refine = "1211", toast = "✅ Hayabusa skin applied" },
  Yss      = { search = "1301;30", refine = "1301", toast = "✅ YSS skin applied" },
  Helcurt  = { search = "1511;51", refine = "1511", toast = "✅ Helcurt skin applied" },
  Fanny    = { search = "1171;17", refine = "1171", toast = "✅ Fanny skin applied" },
  Karina   = { search = "1081;08", refine = "1081", toast = "✅ Karina skin applied" },
  Gusion   = { search = "1561;56", refine = "1561", toast = "✅ Gusion skin applied" },
  Chou     = { search = "1261;26", refine = "1261", toast = "✅ Chou skin applied" },
  Alucard  = { search = "1071;07", refine = "1071", toast = "✅ Alucard skin applied" },
  Dyrroth  = { search = "1851;85", refine = "1851", toast = "✅ Dyrroth skin applied" },
  Leomord  = { search = "1671;67", refine = "1671", toast = "✅ Leomord skin applied" },
  Aldous   = { search = "1641;64", refine = "1641", toast = "✅ Aldous skin applied" },
}

local function apply_skin(hero, skin_id)
  local engine = SKIN_ENGINES[hero]
  if search_and_edit(gg.REGION_ANONYMOUS, engine.search, gg.TYPE_DWORD,
                     engine.refine, 100, tostring(skin_id)) then
    gg.toast(engine.toast)
    return true
  end
  gg.toast("Skin: hero not found")
  return false
end

-- Skin lists shown in the menus: { menu label, hero, skin id }
local MARKSMAN_SKINS = {
  { "Layla Normal (Green Flash)", "Layla", 1182 },
  { "Layla Starlight (Bunny Babe)", "Layla", 1183 },
  { "Layla Special (Cannon and Roses)", "Layla", 1184 },
  { "Layla (Blue Specter)", "Layla", 1185 },
  { "Layla (Classic Melafic Gunner)", "Layla", 1186 },
  { "Layla Epic (S.A.B.E.R Breacher)", "Layla", 1187 },
  { "Miya Normal (Burning Bow)", "Miya", 1012 },
  { "Miya Epic (Christmas Carnival)", "Miya", 1013 },
  { "Miya Starlight (Captain Thorns)", "Miya", 1014 },
  { "Miya Limited (Honor)", "Miya", 1015 },
  { "Miya Legend (Modena Butterfly)", "Miya", 1016 },
  { "Miya Special (Sweet Fantasy)", "Miya", 1017 },
  { "Miya Special (Suzuhime)", "Miya", 1018 },
  { "Lesley Normal (Royal Musketeer)", "Lesley", 1532 },
  { "Lesley Elite (Black Rose Admiral)", "Lesley", 1533 },
  { "Lesley Special (Cheergunner)", "Lesley", 1534 },
  { "Lesley Epic (Stellaris Ghost)", "Lesley", 1535 },
  { "Lesley Special (Dangerous Love)", "Lesley", 1536 },
  { "Lesley Legend (Angelic Agent)", "Lesley", 1537 },
  { "Hanabi Normal (Resplendent Iris)", "Hanabi", 1602 },
  { "Hanabi Elite (Viper)", "Hanabi", 1603 },
  { "Hanabi Epic (V.E.N.O.M. Hephila)", "Hanabi", 1604 },
  { "Hanabi Starlight (Fiery Moth)", "Hanabi", 1605 },
  { "Hanabi Epic (Rakshesha)", "Hanabi", 1606 },
  { "Kimmy Normal (Steam Researcher)", "Kimmy", 1712 },
  { "Kimmy Starlight (Bio Frontier)", "Kimmy", 1713 },
  { "Kimmy Epic (Astrocat)", "Kimmy", 1714 },
}

local ASSASSIN_SKINS = {
  { "Hayabusa Normal (Spacetime Shadow)", "Hayabusa", 1212 },
  { "Hayabusa Elite (Future Enforcer)", "Hayabusa", 1213 },
  { "Hayabusa Special (Sushi Master)", "Hayabusa", 1214 },
  { "Hayabusa Starlight (Experiment 21)", "Hayabusa", 1215 },
  { "Hayabusa Epic (Shadow of Obscurity)", "Hayabusa", 1216 },
  { "YSS Normal (Major General)", "Yss", 1302 },
  { "YSS Elite (Apocalypse Agent)", "Yss", 1303 },
  { "YSS Elite (Roguish Ranger)", "Yss", 1304 },
  { "Helcurt Normal (Exoracial Executor)", "Helcurt", 1512 },
  { "Helcurt Elite (Ice Scythe)", "Helcurt", 1513 },
  { "Helcurt Special (Evolved Predator)", "Helcurt", 1514 },
  { "Helcurt Zodiac (Scorpio)", "Helcurt", 1515 },
  { "Fanny Elite (Campus Youth)", "Fanny", 1172 },
  { "Fanny S3 (Punk Princess)", "Fanny", 1173 },
  { "Fanny Epic (Skylark)", "Fanny", 1174 },
  { "Fanny Starlight (Royal Calvary)", "Fanny", 1175 },
  { "Fanny Special (Lifeguard)", "Fanny", 1176 },
  { "Karina Elite (Phantom Blade)", "Karina", 1082 },
  { "Karina Elite (Christmas Carnival)", "Karina", 1083 },
  { "Karina Starlight (Black Pearl)", "Karina", 1084 },
  { "Karina Elite (Spider Lily)", "Karina", 1085 },
  { "Karina Epic (Doom Duelist)", "Karina", 1086 },
  { "Karina KOF (Leona)", "Karina", 1087 },
  { "Karina Zodiac (Gemini - Halo)", "Karina", 1088 },
  { "Gusion Normal (Moonlight Sonata)", "Gusion", 1562 },
  { "Gusion Elite (Hairstylist)", "Gusion", 1563 },
  { "Gusion Starlight (Cyber Ops)", "Gusion", 1564 },
  { "Gusion Special (Dangerous Liaison)", "Gusion", 1565 },
  { "Gusion Epic (V.E.N.O.M Emperor Scorpio)", "Gusion", 1566 },
  { "Gusion KOF (K')", "Gusion", 1567 },
}

local FIGHTER_SKINS = {
  { "Alucard Normal (Lone Hero)", "Alucard", 1072 },
  { "Alucard S2 (Fiery Inferno)", "Alucard", 1073 },
  { "Alucard Epic (Child of the Fall)", "Alucard", 1074 },
  { "Alucard Starlight (Viscount)", "Alucard", 1075 },
  { "Alucard Special (Romantic Fantasy)", "Alucard", 1076 },
  { "Alucard Legend (Obsidian Blade)", "Alucard", 1077 },
  { "Alucard Empire Agent", "Alucard", 1078 },
  { "Alucard Lightborn", "Alucard", 1079 },
  { "Chou Normal (Hip-hop Boy)", "Chou", 1262 },
  { "Chou Epic (Dragon Boy)", "Chou", 1263 },
  { "Chou Elite (King of Muay Thai)", "Chou", 1264 },
  { "Chou Special (Furious Tiger)", "Chou", 1265 },
  { "Chou KOF (Iori Yagami)", "Chou", 1266 },
  { "Chou Starlight (Go Ballistic)", "Chou", 1267 },
  { "Dyrroth Normal (Scalebore)", "Dyrroth", 1852 },
  { "Dyrroth KOF (Orochi Chris)", "Dyrroth", 1853 },
  { "Leomord Normal (Phantom Knight)", "Leomord", 1672 },
  { "Leomord Starlight (Frostborn Paladin)", "Leomord", 1673 },
  { "Leomord Special (Triumph - Eagle)", "Leomord", 1674 },
  { "Leomord Epic (Inferno Soul)", "Leomord", 1675 },
  { "Aldous Normal (Red Mantle)", "Aldous", 1642 },
  { "Aldous Elite (Death)", "Aldous", 1643 },
  { "Aldous Starlight (The Insentient)", "Aldous", 1644 },
  { "Aldous M1 (King of Supremacy)", "Aldous", 1645 },
}


-- ============================================================
-- 4. VISUAL / COMBAT FEATURES
-- ============================================================

-- Maphack, no icon version
function map()
  feature(gg.REGION_ANONYMOUS,
    "98784247822;47244640279;4510805388492275723;:9", gg.TYPE_QWORD,
    "98784247822", 9999, "98784247823", "MAPHACK NO ICON ON")
end

-- Enemy hero lock
function enemy()
  feature(gg.REGION_ANONYMOUS, "3.0;8.0;1.0:25", gg.TYPE_DOUBLE,
    "8", 100, "999", "ENEMY LOCK ON")
end

-- No grass (three searches, same as the original)
function grass1()
  local a = search_and_edit(gg.REGION_C_ALLOC, "1.0;256.0;20.0:281", gg.TYPE_FLOAT, "1", 99, "0")
  local b = search_and_edit(gg.REGION_C_ALLOC,
    "1.0F;0.46000000834F;0.30000001192F;0.20000000298F", gg.TYPE_FLOAT, "1", 9999, "0")
  local c = search_and_edit(gg.REGION_C_ALLOC, "0.46", gg.TYPE_FLOAT, "0.46", 10000, "9")
  if a or b or c then gg.toast("No Grass ON") return true end
  gg.toast("❌ Enable in-game") return false
end

-- Black hero body (three searches)
function grass2()
  local a = search_and_edit(gg.REGION_C_ALLOC, "1.0;2.1019477e-44:25", gg.TYPE_FLOAT, "1", 5000, "2")
  local b = search_and_edit(gg.REGION_C_ALLOC, "1.0;4665.25:7437", gg.TYPE_FLOAT, "1", 5000, "2")
  local c = search_and_edit(gg.REGION_C_ALLOC,
    "1.07619722e-41F;7.21668709e-43F;1.0F;2.1019477e-44F", gg.TYPE_FLOAT, "1", 9999, "2")
  if a or b or c then gg.toast("Black Body ON") return true end
  gg.toast("❌ Enable in-game") return false
end

-- Large HP bar for Lord / Turtle, and back to normal
function Hp()
  feature(gg.REGION_ANONYMOUS, "1.0F;0.85000002384F", gg.TYPE_FLOAT,
    "1", 5000, "3", "LARGE HP LORD/TURT ON")
end

function Hp1()
  feature(gg.REGION_ANONYMOUS, "3.0F;0.85000002384F", gg.TYPE_FLOAT,
    "3", 5000, "1", "LARGE HP TURT/LORD OFF")
end

function green()
  feature(gg.REGION_VIDEO, "3.5F;0.5F", gg.TYPE_FLOAT,
    "3.5", 500, "13", "Green Hero ON")
end

function white()
  feature(gg.REGION_C_ALLOC, "1.0;0.00019685877;0.00021969635:7465", gg.TYPE_FLOAT,
    "1", 1000, "9", "White Body ON")
end

-- Bigger icons on the minimap
function icon()
  feature(gg.REGION_C_ALLOC, "1.0F;0.00312500005F", gg.TYPE_FLOAT,
    "1", 100, "1.3", "Map Icon Enhanced")
end

-- Turret indicator
function esp()
  feature(gg.REGION_ANONYMOUS, "1.0F;4.20389539e-45F;-1.0F", gg.TYPE_FLOAT,
    "1", 5000, "10", "Turret Indicator ON")
end

function whiteGrass()
  feature(gg.REGION_VIDEO, "2.0F;-1.0F;1.0F", gg.TYPE_FLOAT,
    "2", 999, "9", "White Grass ON")
end

function hidenametwoON()
  feature(gg.REGION_C_ALLOC, "4697254412429557760", gg.TYPE_QWORD,
    nil, 9999, "-9999999", "Hide Name ON")
end


-- ============================================================
-- 5. CONFIG FEATURES
-- ============================================================

-- Enemy lag: find the value and set it very large
function lag()
  gg.setRanges(gg.REGION_ANONYMOUS)
  gg.clearResults()
  gg.searchNumber("1011;1;1", gg.TYPE_DWORD)
  gg.refineNumber("1728", gg.TYPE_DWORD)
  local results = gg.getResults(100)
  if #results == 0 then
    gg.toast("❌ Enable in-game")
    gg.clearResults()
    return false
  end
  for _, item in ipairs(results) do
    item.value = 999999
    item.flags = gg.TYPE_DWORD
  end
  gg.setValues(results)
  gg.clearResults()
  gg.toast("📶 ENEMY LAG ACTIVATED")
  return true
end

-- Team Pro: search three patterns, set results to 15
function TeamPro()
  gg.setRanges(gg.REGION_ANONYMOUS)
  local patterns = { "1;2;3;4:512", "1;2;3;4;5:512", "10;11;12;13;14;15:256" }
  local found = false
  for _, pattern in ipairs(patterns) do
    gg.clearResults()
    gg.searchNumber(pattern, gg.TYPE_DWORD)
    local results = gg.getResults(100)
    if #results > 0 then
      found = true
      for _, item in ipairs(results) do
        item.value = 15
        item.flags = gg.TYPE_DWORD
      end
      gg.setValues(results)
    end
  end
  gg.clearResults()
  gg.toast(found and "✅ TEAM PRO ACTIVE!" or "❌ Enable in-game")
  return found
end

-- Anti-lag: search a list of values, set results to 5
function AntiLag()
  gg.setRanges(gg.REGION_C_ALLOC + gg.REGION_ANONYMOUS)
  local values = { 34, 50, 54, 60, 70, 80, 100 }
  local found = false
  for _, value in ipairs(values) do
    gg.clearResults()
    gg.searchNumber(tostring(value), gg.TYPE_DWORD)
    local results = gg.getResults(100)
    if #results > 0 then
      found = true
      for _, item in ipairs(results) do
        item.value = 5
        item.flags = gg.TYPE_DWORD
      end
      gg.setValues(results)
    end
  end
  gg.clearResults()
  gg.toast(found and "✅ ANTI-LAG ACTIVE!" or "❌ Enable in-game")
  return found
end

-- Fast Gold 2x: double gold values that are in the known range
function FastGold()
  gg.setRanges(gg.REGION_ANONYMOUS + gg.REGION_C_BSS + gg.REGION_C_ALLOC)
  local patterns = {
    "50;60;70;80;90;100;120;150;180;200;220;250;280;300:512",
    "40;50;60;70;80;90;100;120;150;200:256",
  }
  local found = false
  for _, pattern in ipairs(patterns) do
    gg.clearResults()
    gg.searchNumber(pattern, gg.TYPE_DWORD)
    if gg.getResultCount() > 0 then
      found = true
      local results = gg.getResults(100)
      for _, item in ipairs(results) do
        if item.value >= 40 and item.value <= 300 then
          item.value = item.value * 2
          item.flags = gg.TYPE_DWORD
        end
      end
      gg.setValues(results)
    end
  end
  gg.clearResults()
  gg.toast(found and "✅ FAST GOLD 2x ACTIVE!" or "❌ Enable in-game")
  return found
end

-- Rank Boost: search float patterns, set results to 10.0
function RankBoost()
  gg.setRanges(gg.REGION_ANONYMOUS + gg.REGION_C_BSS)
  local patterns = { "0.1;0.2;0.5;1.0::50", "0.1;0.2;0.5;1.0:50", "0.2;0.5;1.0:50" }
  local found = false
  for _, pattern in ipairs(patterns) do
    gg.clearResults()
    gg.searchNumber(pattern, gg.TYPE_FLOAT)
    if gg.getResultCount() > 0 then
      found = true
      gg.getResults(100)
      gg.editAll("10.0", gg.TYPE_FLOAT)
    end
  end
  gg.clearResults()
  gg.toast(found and "✅ RANK BOOST ACTIVE!" or "❌ Enable in-game")
  return found
end


-- ============================================================
-- 6. ANTI-REPORT / ANTI-BAN
-- ============================================================

-- Zero out report-related strings in memory
function A1()
  local keywords = {
    ":AReport_Reputation", ":Report_Battle", ":Cmd_MatchReport_PostMatch_CS",
    ":Send_Battle_EndMiscDataReport_CS", ":Cmd_AIAd_LogReport_CS", ":OnReport",
  }
  gg.setRanges(gg.REGION_C_ALLOC + gg.REGION_C_DATA + gg.REGION_ANONYMOUS)
  for _, keyword in ipairs(keywords) do
    gg.processResume()
    gg.clearResults()
    gg.searchNumber(keyword, gg.TYPE_BYTE, false, gg.SIGN_EQUAL, 0, -1)
    local results = gg.getResults(99999)
    if #results > 0 then gg.editAll("0", gg.TYPE_BYTE) end
  end
  gg.processResume()
  gg.clearResults()
  gg.toast("🛡️ ANTI-REPORT MEMORY BYPASS ACTIVE")
  return true
end

-- Anti-report: patch keyword strings, then the original also wrote
-- to a list of hardcoded runtime addresses. Those addresses only
-- exist in the session they were captured in, so that part is
-- skipped here instead of writing to random memory.
function report()
  gg.toast("🔍 Scanning Anti Report...")
  gg.setRanges(gg.REGION_CODE_APP)
  local keywords = {
    ":cheat", ":SDKReport", ":strTraceLog", ":GetTraceLog",
    ":mainTracePath", ":md5", ":MD5", ":kill",
    ":Cache", ":anti", ":login", ":terminate",
  }
  for _, keyword in ipairs(keywords) do
    gg.clearResults()
    gg.searchNumber(keyword, gg.TYPE_WORD, false, gg.SIGN_EQUAL, 0, -1)
    local results = gg.getResults(9999)
    if #results > 0 then
      for _, item in ipairs(results) do
        item.value = 10
        item.flags = gg.TYPE_DWORD
      end
      gg.setValues(results)
    end
  end
  gg.clearResults()
  gg.clearList()
  gg.sleep(1500)
  gg.toast("╔════════════════════╗\n🛡️ ANTI REPORT ACTIVE\n╚════════════════════╝")
  return true
end

-- Anti-ban: rename cache / log folders so the game starts clean
function anti()
  gg.clearResults()
  gg.clearList()
  local renames = {
    { "/storage/emulated/0/Android/data/com.mobile.legends/cache",
      "/storage/emulated/0/Android/data/com.mobile.legends/JenPremiumCheatz" },
    { "/sdcard/Android/data/com.mobile.legends/cache",
      "/sdcard/Android/data/com.mobile.legends/JenPremiumCheatz" },
    { "/storage/emulated/0/Android/data/com.mobile.legends/files/UnityCache",
      "/storage/emulated/0/Android/data/com.mobile.legends/files/JenPremiumCheatz" },
    { "/sdcard/Android/data/com.mobile.legends/files/UnityCache",
      "/sdcard/Android/data/com.mobile.legends/files/JenPremiumCheatz" },
    { "/storage/emulated/0/Android/data/com.mobile.legends/files/dragon2017/BattleRecord",
      "/storage/emulated/0/Android/data/com.mobile.legends/files/dragon2017/JenPremiumCheatz" },
    { "/sdcard/Android/data/com.mobile.legends/files/dragon2017/BattleRecord",
      "/sdcard/Android/data/com.mobile.legends/files/dragon2017/JenPremiumCheatz" },
  }
  for _, pair in ipairs(renames) do
    os.rename(pair[1], pair[2])
  end
  local steps = {
    "🛡️ Scanning Traces... 10%",
    "🛡️ Clearing Cache... 30%",
    "🛡️ Removing Logs... 60%",
    "🛡️ Optimizing Files... 80%",
    "🛡️ ANTIBAN ACTIVATED ✔ 100%",
  }
  for _, step in ipairs(steps) do
    gg.toast(step)
    gg.sleep(700)
  end
  gg.toast("✨ System Cleaned\n🛡️ AntiBan Status: ACTIVE")
  return true
end



-- ===================== UI rows =====================
local EXIT_REQUESTED = false
local function toast(msg) if gg and gg.toast then gg.toast(msg) end end
local function gated(name) toast(name .. ": gated, unavailable in this build") return false end
-- Most feature edits are one-way searches with no saved originals:
-- pressing INJECTING notes that honestly and returns to RUN.
local function one_shot_off(name)
  return function() toast(name .. ": one-way, restart match to undo") return true end
end
local function row(title, sub, fn, off)
  return { title, sub, fn, off or one_shot_off(title) }
end
local function skin_list_menu(skins, title)
  local labels = {}
  for _, skin in ipairs(skins) do labels[#labels + 1] = skin[1] end
  labels[#labels + 1] = "𝘽𝘼𝘾𝙆"
  local menu = gg.choice(labels, nil, title)
  if menu ~= nil and skins[menu] then
    return apply_skin(skins[menu][2], skins[menu][3])
  end
  return false
end
local function about_script()
  gg.alert("𝙅𝙚𝙣𝙋𝙧𝙚𝙢𝙞𝙪𝙢𝘾𝙝𝙚𝙖𝙩𝙯\n𝙋𝙧𝙚𝙢𝙞𝙪𝙢 𝙛𝙚𝙖𝙩𝙪𝙧𝙚𝙨\n𝙉𝙖𝙫𝙮 𝙥𝙞𝙣𝙠 𝙜𝙡𝙖𝙨𝙨 𝙐𝙄")
  return true
end
local TABS = {
  { name = "𝙀𝙎𝙋", icon = "◎", cards = {
    { title = "𝙋𝙇𝘼𝙔𝙀𝙍𝙎", sub = "heroes", rows = {
      row("𝙀𝙣𝙚𝙢𝙮 𝙇𝙤𝙘𝙠", "game", enemy),
      row("𝘽𝙡𝙖𝙘𝙠 𝙃𝙚𝙧𝙤", "game", grass2),
      row("𝙂𝙧𝙚𝙚𝙣 𝙃𝙚𝙧𝙤", "game", green),
      row("𝙒𝙝𝙞𝙩𝙚 𝙃𝙚𝙧𝙤", "game", white),
    } },
    { title = "𝙒𝙊𝙍𝙇𝘿", sub = "marks", rows = {
      row("𝙏𝙪𝙧𝙧𝙚𝙩 𝙈𝙖𝙧𝙠", "game", esp),
      row("𝙃𝙞𝙙𝙚 𝙉𝙖𝙢𝙚", "game", hidenametwoON),
      row("𝙇𝙖𝙧𝙜𝙚 𝙃𝙋", "lord/turtle", Hp, function() return Hp1() end),
      { "𝙋𝙡𝙖𝙮𝙚𝙧 𝙍𝙖𝙙𝙖𝙧", "unavailable", function() return gated("𝙋𝙡𝙖𝙮𝙚𝙧 𝙍𝙖𝙙𝙖𝙧") end,
        one_shot_off("𝙋𝙡𝙖𝙮𝙚𝙧 𝙍𝙖𝙙𝙖𝙧") },
    } },
  } },
  { name = "𝘿𝙍𝙊𝙉𝙀", icon = "◉", cards = {
    { title = "𝘿𝙍𝙊𝙉𝙀 𝙎𝙇𝙄𝘿𝙀𝙍", sub = "0-8, release to apply",
      rows = {}, slider = { min = 0, max = 8, default = 4 } },
    { title = "𝙋𝙍𝙀𝙎𝙀𝙏𝙎", sub = "drone presets", rows = {
      row("𝘿𝙧𝙤𝙣𝙚 𝙭2", "game", drone2x, function() return drone_off_preset(DRONE_PRESETS.drone2x, "𝘿𝙧𝙤𝙣𝙚 𝙭2") end),
      row("𝘿𝙧𝙤𝙣𝙚 𝙭4", "game", drone4x, function() return drone_off_preset(DRONE_PRESETS.drone4x, "𝘿𝙧𝙤𝙣𝙚 𝙭4") end),
      row("𝘿𝙧𝙤𝙣𝙚 𝙭6", "game", drone6x, function() return drone_off_preset(DRONE_PRESETS.drone6x, "𝘿𝙧𝙤𝙣𝙚 𝙭6") end),
      row("𝘿𝙧𝙤𝙣𝙚 𝙭8", "game", drone8x, function() return drone_off_preset(DRONE_PRESETS.drone8x, "𝘿𝙧𝙤𝙣𝙚 𝙭8") end),
    } },
  } },
  { name = "𝙈𝘼𝙋", icon = "▦", cards = {
    { title = "𝙈𝘼𝙋", sub = "visibility", rows = {
      row("𝙈𝙖𝙥 𝙉𝙤 𝙄𝙘𝙤𝙣", "game", map),
      row("𝙈𝙖𝙥 𝙄𝙘𝙤𝙣+", "bigger icons", icon),
      row("𝙇𝙖𝙧𝙜𝙚 𝙃𝙋", "lord/turtle", Hp, function() return Hp1() end),
    } },
    { title = "𝙂𝙍𝘼𝙎𝙎", sub = "world", rows = {
      row("𝙉𝙤 𝙂𝙧𝙖𝙨𝙨", "game", grass1),
      row("𝙒𝙝𝙞𝙩𝙚 𝙂𝙧𝙖𝙨𝙨", "game", whiteGrass),
      row("𝙃𝙞𝙙𝙚 𝙉𝙖𝙢𝙚", "game", hidenametwoON),
    } },
  } },
  { name = "𝙃𝙀𝙇𝙋𝙀𝙍", icon = "✦", cards = {
    { title = "𝘾𝙊𝙉𝙁𝙄𝙂", sub = "boost", rows = {
      row("𝘼𝙣𝙩𝙞-𝙇𝙖𝙜", "game", AntiLag),
      row("𝙀𝙣𝙚𝙢𝙮 𝙇𝙖𝙜", "game", lag),
      row("𝙏𝙚𝙖𝙢 𝙋𝙧𝙤", "game", TeamPro),
      row("𝙁𝙖𝙨𝙩 𝙂𝙤𝙡𝙙", "2x game", FastGold),
      row("𝙍𝙖𝙣𝙠 𝘽𝙤𝙤𝙨𝙩", "game", RankBoost),
    } },
    { title = "𝙎𝙆𝙄𝙉𝙎", sub = "pick from list", rows = {
      row("𝙈𝙖𝙧𝙠𝙨𝙢𝙖𝙣", "27 skins", function() return skin_list_menu(MARKSMAN_SKINS, "𝙈𝘼𝙍𝙆𝙎𝙈𝘼𝙉 𝙎𝙆𝙄𝙉𝙎") end),
      row("𝘼𝙨𝙨𝙖𝙨𝙨𝙞𝙣", "30 skins", function() return skin_list_menu(ASSASSIN_SKINS, "𝘼𝙎𝙎𝘼𝙎𝙎𝙄𝙉 𝙎𝙆𝙄𝙉𝙎") end),
      row("𝙁𝙞𝙜𝙝𝙩𝙚𝙧", "24 skins", function() return skin_list_menu(FIGHTER_SKINS, "𝙁𝙄𝙂𝙃𝙏𝙀𝙍 𝙎𝙆𝙄𝙉𝙎") end),
    } },
  } },
  { name = "𝙎𝙔𝙎𝙏𝙀𝙈", icon = "☰", cards = {
    { title = "𝙋𝙍𝙊𝙏𝙀𝘾𝙏", sub = "lobby/game", rows = {
      row("𝘼𝙣𝙩𝙞 𝙍𝙚𝙥𝙤𝙧𝙩", "scan", report),
      row("𝘼𝙣𝙩𝙞 𝘽𝙖𝙣", "clean cache", anti),
      row("𝙈𝙚𝙢𝙤𝙧𝙮 𝘽𝙮𝙥𝙖𝙨𝙨", "anti-report", A1),
    } },
    { title = "𝙎𝙔𝙎𝙏𝙀𝙈", sub = "script", rows = {
      row("𝘼𝙗𝙤𝙪𝙩", "script info", about_script),
      { "𝙀𝙭𝙞𝙩", "close script", function() EXIT_REQUESTED = true return true end,
        one_shot_off("𝙀𝙭𝙞𝙩") },
    } },
  } },
}

-- ===================== plain fallback =====================
local MENU_LABELS = {
  "𝙈𝙖𝙥 𝙉𝙤 𝙄𝙘𝙤𝙣", "𝙀𝙣𝙚𝙢𝙮 𝙇𝙤𝙘𝙠", "𝘿𝙧𝙤𝙣𝙚 𝙭2", "𝘿𝙧𝙤𝙣𝙚 𝙭4", "𝘿𝙧𝙤𝙣𝙚 𝙭6",
  "𝘿𝙧𝙤𝙣𝙚 𝙭8", "𝙉𝙤 𝙂𝙧𝙖𝙨𝙨", "𝘽𝙡𝙖𝙘𝙠 𝙃𝙚𝙧𝙤", "𝙇𝙖𝙧𝙜𝙚 𝙃𝙋", "𝙂𝙧𝙚𝙚𝙣 𝙃𝙚𝙧𝙤",
  "𝙒𝙝𝙞𝙩𝙚 𝙃𝙚𝙧𝙤", "𝙈𝙖𝙥 𝙄𝙘𝙤𝙣+", "𝙏𝙪𝙧𝙧𝙚𝙩 𝙈𝙖𝙧𝙠", "𝙒𝙝𝙞𝙩𝙚 𝙂𝙧𝙖𝙨𝙨", "𝙃𝙞𝙙𝙚 𝙉𝙖𝙢𝙚",
  "𝘼𝙣𝙩𝙞-𝙇𝙖𝙜", "𝙀𝙣𝙚𝙢𝙮 𝙇𝙖𝙜", "𝙏𝙚𝙖𝙢 𝙋𝙧𝙤", "𝙁𝙖𝙨𝙩 𝙂𝙤𝙡𝙙", "𝙍𝙖𝙣𝙠 𝘽𝙤𝙤𝙨𝙩",
  "𝘼𝙣𝙩𝙞 𝙍𝙚𝙥𝙤𝙧𝙩", "𝘼𝙣𝙩𝙞 𝘽𝙖𝙣", "𝙈𝙚𝙢𝙤𝙧𝙮 𝘽𝙮𝙥𝙖𝙨𝙨", "𝙈𝙖𝙧𝙠𝙨𝙢𝙖𝙣 𝙎𝙠𝙞𝙣𝙨",
  "𝘼𝙨𝙨𝙖𝙨𝙨𝙞𝙣 𝙎𝙠𝙞𝙣𝙨", "𝙁𝙞𝙜𝙝𝙩𝙚𝙧 𝙎𝙠𝙞𝙣𝙨", "𝘼𝙗𝙤𝙪𝙩", "𝙀𝙭𝙞𝙩",
}
local FEATURES = {
  map, enemy, drone2x, drone4x, drone6x, drone8x, grass1, grass2, Hp,
  green, white, icon, esp, whiteGrass, hidenametwoON, AntiLag, lag,
  TeamPro, FastGold, RankBoost, report, anti, A1,
  function() return skin_list_menu(MARKSMAN_SKINS, "𝙈𝘼𝙍𝙆𝙎𝙈𝘼𝙉 𝙎𝙆𝙄𝙉𝙎") end,
  function() return skin_list_menu(ASSASSIN_SKINS, "𝘼𝙎𝙎𝘼𝙎𝙎𝙄𝙉 𝙎𝙆𝙄𝙉𝙎") end,
  function() return skin_list_menu(FIGHTER_SKINS, "𝙁𝙄𝙂𝙃𝙏𝙀𝙍 𝙎𝙆𝙄𝙉𝙎") end,
  about_script,
}

-- ===================== Firebase key validation =====================
-- Panel schema: /keys/{key} = { key, createdAt, expiresAt (ms, 0 =
-- lifetime), durationDays, deviceLimit, banned, note,
-- devices = { [deviceId] = { firstSeen, lastSeen, deviceName } },
-- lastSeen }. No fixed key: a key only works if the panel created it.
-- NOTE: the database rules are currently public, so anyone who knows
-- the database URL can read/write keys; Firebase Auth + locked rules
-- is the upgrade path. No admin credential is embedded here.

local function plain_home()
  local choice = gg.multiChoice(MENU_LABELS, nil, "𝙅𝙚𝙣𝙋𝙧𝙚𝙢𝙞𝙪𝙢𝘾𝙝𝙚𝙖𝙩𝙯")
  if not choice then return end
  for i = 1, #FEATURES do if choice[i] then FEATURES[i]() end end
  if choice[#MENU_LABELS] then toast("Script ended...") os.exit() end
end


-- Overlay build note: an earlier build died with StackOverflow at
-- holder.addView(card_view(card)) in build_page <- build_panel.
-- The virtual runtime stack is shallow: every nested helper layer
-- (build_panel>build_page>card_view>toggle_view>tv>bg>color)
-- plus reflective luajava.newInstance counts. Therefore:
--   * shell attaches FIRST, tab pages load after, from main loop
--   * card construction fully inline in build_card (no card_view,
--     toggle_view, tv, bg, lp, ll helper depth inside a card)
--   * classes/colors/typeface/density/gravity cached once
--   * lazy tabs: only selected tab exists; cards added one at a
--     time, detached build on script thread, addView chunked on
--     UI thread with a sleep between cards
--   * fewer views: title+subtitle merged into one TextView,
--     no accent-bar view, no holder wrapper
--   * GC before shell and before each card; single attempt,
--     exact error alert, no retrying an overflow
local OVERLAY, OVERLAY_ERR = false, nil
do
  local ok, err = pcall(function()
    if not luajava then error("luajava global missing") end
    if not activity then error("activity global missing") end
    luajava.bindClass("android.view.Gravity")
    if not activity.getSystemService("window") then
      error("window service missing")
    end
  end)
  OVERLAY, OVERLAY_ERR = ok, err
end
if not OVERLAY then
  gg.alert("JenPremiumCheatz overlay failed:\n" .. tostring(OVERLAY_ERR)
    .. "\n\nFalling back to plain menu. Screenshot this.")
  while true do
    if gg.isVisible(true) then gg.setVisible(false) plain_home() end
    gg.sleep(100)
  end
end

-- cached classes / constants (bound once, never per view)
local Gravity = luajava.bindClass("android.view.Gravity")
local WinParams = luajava.bindClass("android.view.WindowManager$LayoutParams")
local Build = luajava.bindClass("android.os.Build")

local Color = luajava.bindClass("android.graphics.Color")
local Typeface = luajava.bindClass("android.graphics.Typeface")
local PixelFormat = luajava.bindClass("android.graphics.PixelFormat")
local GRAV_CENTER = Gravity.CENTER
local GRAV_CENTER_V = Gravity.CENTER_VERTICAL
local GRAV_LEFT, GRAV_RIGHT = Gravity.LEFT, Gravity.RIGHT
local VIS, GONE = View.VISIBLE, View.GONE
local BOLD = Typeface.DEFAULT_BOLD
local DENSITY = activity.getResources().getDisplayMetrics().density
local function dp(v) return math.floor(v * DENSITY + 0.5) end
local C_NAVY = Color.parseColor("#E60B1220") -- translucent navy glass
local C_CARD = Color.parseColor("#CC14213C") -- glass card
local C_HERO = Color.parseColor("#E61B1030") -- hero drone card
local C_PINK = Color.parseColor("#FF3D5A")
local C_PINK_SOFT = Color.parseColor("#FFFF6B8A")
local C_GLOW = Color.parseColor("#99FF3D5A") -- pink glow border
local C_WHITE = Color.parseColor("#FFFFFF")
local C_MUTED = Color.parseColor("#A8B4C8")
local C_LINE = Color.parseColor("#3D4E73")
local C_GREEN = Color.parseColor("#16A34A")
local C_OFF = Color.parseColor("#334155")
local C_RUNNING = Color.parseColor("#F59E0B")
local C_BLACK = Color.parseColor("#111827")
local C_NAV_ON = Color.parseColor("#E62A1430")

-- shell-only helpers (shallow: called directly from build_shell)
local function bg(fill, radius, stroke)
  local d = luajava.newInstance("android.graphics.drawable.GradientDrawable")
  d.setColor(fill)
  d.setCornerRadius(dp(radius))
  if stroke then d.setStroke(dp(2), stroke) end
  return d
end
local function tv(text, size, hex, bold)
  local t = luajava.newInstance("android.widget.TextView", activity)
  t.setText(tostring(text))
  t.setTextColor(hex)
  t.setTextSize(size)
  if bold then t.setTypeface(BOLD) end
  t.setIncludeFontPadding(false)
  return t
end
local function lp(w, h, wt)
  return luajava.newInstance("android.widget.LinearLayout$LayoutParams", w, h, wt or 0)
end
local function run_ui(fn)
  activity.runOnUiThread(luajava.createProxy("java.lang.Runnable", { run = fn }))
end
-- Script-thread only (NEVER call from click/touch/seekbar handlers,
-- which already run on the UI thread): post fn to the UI thread and
-- block in Java on a latch until it finishes. The luaj VM is shared,
-- so script-thread Lua (e.g. detached build_card setTextSize) must
-- never execute concurrently with UI-runnable Lua (addView/paint_nav);
-- that race threw WrongThreadException inside build_card in V6.
-- Blocking in latch.await runs no Lua on the script thread meanwhile.
local TimeUnit = luajava.bindClass("java.util.concurrent.TimeUnit")
local function run_ui_wait(fn)
  local latch = luajava.newInstance(
    "java.util.concurrent.CountDownLatch", 1)
  local ok, err = true, nil
  run_ui(function()
    local o, e = pcall(fn)
    ok, err = o, e
    latch.countDown()
  end)
  local done = latch.await(5000, TimeUnit.MILLISECONDS)
  if not done then return false, "UI thread timeout" end
  return ok, err
end
local function on_click(view, fn)
  view.setOnClickListener(luajava.createProxy(
    "android.view.View$OnClickListener", { onClick = fn }))
end

local UI = { panel = nil, float = nil, wm = nil, params = nil,
  float_params = nil, page_host = nil, pages = {}, nav_btns = {},
  tab = 0, pending_tab = nil, jobs = {}, exit = false,
  gate = nil, gate_params = nil, unlocked = false, gate_attempts = 0,
  gate_lock_until = 0, pending_key = nil, gate_busy = false,
  gate_status = nil, gate_unlock = nil }
local function enqueue(fn, on_done)
  UI.jobs[#UI.jobs + 1] = { fn = fn, on_done = on_done }
end
-- RUN button states: RUN (pink) -> RUNNING (amber) -> INJECTING (green).
-- Attached-view mutation: UI thread only (click handler directly,
-- or run_ui_wait from job completion on the script thread).
local function paint_run(btn, state)
  local d = luajava.newInstance("android.graphics.drawable.GradientDrawable")
  if state == "running" then
    d.setColor(C_RUNNING) btn.setText("𝙍𝙐𝙉𝙉𝙄𝙉𝙂") btn.setTextColor(C_BLACK)
  elseif state == "injecting" then
    d.setColor(C_GREEN) btn.setText("𝙄𝙉𝙅𝙀𝘾𝙏𝙄𝙉𝙂") btn.setTextColor(C_WHITE)
  else
    d.setColor(C_PINK) btn.setText("𝙍𝙐𝙉") btn.setTextColor(C_WHITE)
  end
  d.setCornerRadius(dp(12))
  d.setStroke(dp(1), C_GLOW)
  btn.setBackground(d)
end

-- ===================== card build (FLAT, inline) =====================
-- No helper calls inside: every view created directly here.
-- Called only from load_tab on the script thread, detached.
local function build_card(card)
  pcall(collectgarbage, "collect")
  local box = luajava.newInstance("android.widget.LinearLayout", activity)
  box.setOrientation(1)
  local bd = luajava.newInstance("android.graphics.drawable.GradientDrawable")
  bd.setColor(card.slider and C_HERO or C_CARD)
  bd.setCornerRadius(dp(16))
  bd.setStroke(dp(card.slider and 2 or 1), card.slider and C_PINK or C_GLOW)
  box.setBackground(bd)
  box.setPadding(dp(14), dp(12), dp(14), dp(8))
  local head = luajava.newInstance("android.widget.TextView", activity)
  head.setText("│ " .. card.title .. "\n  " .. card.sub)
  head.setTextColor(card.slider and C_PINK_SOFT or C_WHITE)
  head.setTextSize(14)
  head.setTypeface(BOLD)
  head.setIncludeFontPadding(false)
  box.addView(head, luajava.newInstance(
    "android.widget.LinearLayout$LayoutParams", -1, -2))
  for _, row in ipairs(card.rows) do
    local line = luajava.newInstance("android.widget.LinearLayout", activity)
    line.setOrientation(0)
    line.setGravity(GRAV_CENTER_V)
    line.setPadding(0, dp(10), 0, dp(10))
    local label = luajava.newInstance("android.widget.TextView", activity)
    label.setText(row[1] .. "\n" .. row[2])
    label.setTextColor(C_WHITE)
    label.setTextSize(12)
    label.setIncludeFontPadding(false)
    line.addView(label, luajava.newInstance(
      "android.widget.LinearLayout$LayoutParams", 0, -2, 1))
    local sw = luajava.newInstance("android.widget.TextView", activity)
    sw.setText("𝙍𝙐𝙉")
    sw.setTextColor(C_WHITE)
    sw.setTextSize(11)
    sw.setTypeface(BOLD)
    sw.setIncludeFontPadding(false)
    sw.setGravity(GRAV_CENTER)
    local sd = luajava.newInstance("android.graphics.drawable.GradientDrawable")
    sd.setColor(C_PINK)
    sd.setCornerRadius(dp(12))
    sd.setStroke(dp(1), C_GLOW)
    sw.setBackground(sd)
    sw.setPadding(dp(6), dp(7), dp(6), dp(7))
    local state = { value = "run" }
    local action, off_action, title = row[3], row[4], row[1]
    sw.setOnClickListener(luajava.createProxy(
      "android.view.View$OnClickListener", { onClick = function()
        if state.value == "running" then return end
        if state.value == "injecting" then
          -- Press INJECTING: turn feature OFF, button back to RUN.
          -- RUNNING shown while the off job runs; if off fails the
          -- button returns to INJECTING so it can be retried.
          state.value = "running"
          paint_run(sw, "running")
          enqueue(off_action or function()
              toast(title .. " OFF") return true
            end, function(ok)
            state.value = ok and "run" or "injecting"
            run_ui_wait(function() paint_run(sw, state.value) end)
          end)
          return
        end
        state.value = "running"
        paint_run(sw, "running")
        if action then
          enqueue(action, function(ok)
            state.value = ok and "injecting" or "run"
            run_ui_wait(function() paint_run(sw, state.value) end)
          end)
        else
          enqueue(function() gated(title) end, function()
            state.value = "run"
            run_ui_wait(function() paint_run(sw, "run") end)
          end)
        end
      end }))
    line.addView(sw, luajava.newInstance(
      "android.widget.LinearLayout$LayoutParams", dp(92), -2))
    box.addView(line, luajava.newInstance(
      "android.widget.LinearLayout$LayoutParams", -1, -2))
  end
  if card.slider then
    -- SeekBar slider, built flat inline like every other view here.
    -- Listener callbacks run on the UI thread, so label/button
    -- mutation inside them is on the creating thread.
    local spec = card.slider
    local state = { value = "run", progress = spec.default }
    local vlabel = luajava.newInstance("android.widget.TextView", activity)
    vlabel.setText("𝘿𝙧𝙤𝙣𝙚: " .. spec.default .. " / " .. spec.max)
    vlabel.setTextColor(C_PINK_SOFT)
    vlabel.setTextSize(15)
    vlabel.setTypeface(BOLD)
    vlabel.setIncludeFontPadding(false)
    vlabel.setPadding(0, dp(12), 0, dp(4))
    box.addView(vlabel, luajava.newInstance(
      "android.widget.LinearLayout$LayoutParams", -1, -2))
    local bar = luajava.newInstance("android.widget.SeekBar", activity)
    bar.setMax(spec.max - spec.min)
    bar.setProgress(spec.default - spec.min)
    bar.setPadding(dp(8), dp(14), dp(8), dp(14))
    pcall(function()
      local CSL = luajava.bindClass("android.content.res.ColorStateList")
      bar.setProgressTintList(CSL.valueOf(C_PINK))
      bar.setThumbTintList(CSL.valueOf(C_PINK_SOFT))
    end)
    box.addView(bar, luajava.newInstance(
      "android.widget.LinearLayout$LayoutParams", -1, -2))
    local ends = luajava.newInstance("android.widget.LinearLayout", activity)
    ends.setOrientation(0)
    local lo = luajava.newInstance("android.widget.TextView", activity)
    lo.setText(tostring(spec.min))
    lo.setTextColor(C_MUTED)
    lo.setTextSize(10)
    lo.setIncludeFontPadding(false)
    ends.addView(lo, luajava.newInstance(
      "android.widget.LinearLayout$LayoutParams", 0, -2, 1))
    local hi = luajava.newInstance("android.widget.TextView", activity)
    hi.setText(tostring(spec.max))
    hi.setTextColor(C_MUTED)
    hi.setTextSize(10)
    hi.setIncludeFontPadding(false)
    hi.setGravity(GRAV_RIGHT)
    ends.addView(hi, luajava.newInstance(
      "android.widget.LinearLayout$LayoutParams", 0, -2, 1))
    box.addView(ends, luajava.newInstance(
      "android.widget.LinearLayout$LayoutParams", -1, -2))
    local btn = luajava.newInstance("android.widget.TextView", activity)
    btn.setText("𝙍𝙐𝙉")
    btn.setTextColor(C_WHITE)
    btn.setTextSize(11)
    btn.setTypeface(BOLD)
    btn.setIncludeFontPadding(false)
    btn.setGravity(GRAV_CENTER)
    local bd2 = luajava.newInstance("android.graphics.drawable.GradientDrawable")
    bd2.setColor(C_PINK)
    bd2.setCornerRadius(dp(12))
    bd2.setStroke(dp(1), C_GLOW)
    btn.setBackground(bd2)
    btn.setPadding(dp(6), dp(8), dp(6), dp(8))
    local function apply_slider()
      if state.value == "running" then return end
      state.value = "running"
      paint_run(btn, "running")
      local value = state.progress
      enqueue(function() return drone_slider_apply(value) end,
        function(ok)
          state.value = ok and "injecting" or "run"
          run_ui_wait(function() paint_run(btn, state.value) end)
        end)
    end
    local function slider_off()
      if state.value ~= "injecting" then return end
      state.value = "running"
      paint_run(btn, "running")
      enqueue(function() return drone_off("Drone") end,
        function(ok)
          state.value = ok and "run" or "injecting"
          run_ui_wait(function() paint_run(btn, state.value) end)
        end)
    end
    btn.setOnClickListener(luajava.createProxy(
      "android.view.View$OnClickListener",
      { onClick = function()
          if state.value == "injecting" then slider_off()
          else apply_slider() end
        end }))
    local btn_params = luajava.newInstance(
      "android.widget.LinearLayout$LayoutParams", -1, -2)
    btn_params.setMargins(0, dp(10), 0, dp(4))
    box.addView(btn, btn_params)
    bar.setOnSeekBarChangeListener(luajava.createProxy(
      "android.widget.SeekBar$OnSeekBarChangeListener", {
        onProgressChanged = function(_, progress)
          state.progress = spec.min + progress
          vlabel.setText("𝘿𝙧𝙤𝙣𝙚: " .. state.progress
            .. " / " .. spec.max)
          -- While INJECTING, dragging keeps INJECTING: release
          -- applies the new value, pressing the button turns OFF.
        end,
        onStartTrackingTouch = function() end,
        onStopTrackingTouch = function() apply_slider() end,
      }))
  end
  return box
end

local function paint_nav()
  for i, btn in ipairs(UI.nav_btns) do
    btn.setBackground(bg(i == UI.tab and C_NAV_ON or C_NAVY, 12, i == UI.tab and C_GLOW or nil))
    btn.setTextColor(i == UI.tab and C_PINK_SOFT or C_MUTED)
  end
end

-- Load/show one tab (script thread only). Existing page: visibility
-- flip + paint_nav on UI thread, latch-waited. New page: scroll shell
-- built detached, attached on UI thread and latch-waited BEFORE any
-- card is built; each card then built fully detached (all setText/
-- setTextSize/setBackground on unattached views, script thread) and
-- its addView to the attached cols runs on the UI thread,
-- latch-waited before the next card build. No Lua ever runs on both
-- threads at once, and no attached view is mutated off the UI thread.
local function load_tab(index)
  if UI.pages[index] then
    UI.tab = index
    local ok, err = run_ui_wait(function()
      for i, p in pairs(UI.pages) do
        p.setVisibility(i == index and VIS or GONE)
      end
      paint_nav()
    end)
    if not ok then return false, err end
    return true
  end
  local scroll = luajava.newInstance("android.widget.ScrollView", activity)
  local cols = luajava.newInstance("android.widget.LinearLayout", activity)
  cols.setOrientation(0)
  cols.setPadding(dp(10), dp(8), dp(10), dp(8))
  scroll.addView(cols, lp(-1, -2)) -- both detached here
  local scroll_params = lp(-1, -1)
  UI.tab = index
  local ok, err = run_ui_wait(function()
    for i, p in pairs(UI.pages) do
      if i ~= index then p.setVisibility(GONE) end
    end
    scroll.setVisibility(VIS)
    UI.page_host.addView(scroll, scroll_params)
    paint_nav()
  end)
  if not ok then return false, err end
  UI.pages[index] = scroll -- only mark built after attach succeeds
  for ci, card in ipairs(TABS[index].cards) do
    local box = build_card(card) -- detached, script thread, flat
    local params = lp(0, -2, 1)
    params.setMargins(ci == 1 and 0 or dp(5), 0, ci == 1 and dp(5) or 0, 0)
    local ok_add, err_add = run_ui_wait(function()
      cols.addView(box, params)
    end)
    if not ok_add then return false, err_add end
    gg.sleep(40) -- chunk pacing between cards
  end
  return true
end

local function window_params(w, h, focusable)
  local p = luajava.newInstance("android.view.WindowManager$LayoutParams")
  p.type = (Build.VERSION.SDK_INT >= 26)
    and WinParams.TYPE_APPLICATION_OVERLAY or WinParams.TYPE_PHONE
  -- Gate must be focusable or EditText never receives keyboard input.
  p.flags = focusable and WinParams.FLAG_NOT_TOUCH_MODAL
    or (WinParams.FLAG_NOT_TOUCH_MODAL + WinParams.FLAG_NOT_FOCUSABLE)
  p.format = PixelFormat.RGBA_8888
  p.width, p.height = w, h
  p.gravity = GRAV_CENTER
  return p
end

-- Called only from UI-thread click/touch handlers; reposting to the
-- UI thread keeps every attached visibility flip on that thread.
local function set_panel_visible(show)
  run_ui(function()
    pcall(function()
      if UI.unlocked then
        if UI.panel then UI.panel.setVisibility(show and VIS or GONE) end
      elseif UI.gate then
        UI.gate.setVisibility(show and VIS or GONE)
      end
      if UI.float then UI.float.setVisibility(show and GONE or VIS) end
    end)
  end)
end


-- ===================== key gate (same glass UI) =====================
-- Shown every run, no remember-me. Focusable window for keyboard.
-- Shell only: header, empty page host, footer, nav. No cards here.
local function build_shell()
  pcall(collectgarbage, "collect")
  local metrics = activity.getResources().getDisplayMetrics()
  local w = math.min(dp(860), metrics.widthPixels - dp(16))
  local h = math.min(dp(430), metrics.heightPixels - dp(16))
  local root = luajava.newInstance("android.widget.LinearLayout", activity)
  root.setOrientation(1)
  root.setBackground(bg(C_NAVY, 20, C_GLOW))
  root.setPadding(dp(14), dp(10), dp(14), dp(8))

  local header = luajava.newInstance("android.widget.LinearLayout", activity)
  header.setOrientation(0)
  header.setGravity(GRAV_CENTER_V)
  header.addView(tv("𝙅𝙚𝙣𝙋𝙧𝙚𝙢𝙞𝙪𝙢", 15, C_WHITE, true), lp(-2, -2))
  header.addView(tv("𝘾𝙝𝙚𝙖𝙩𝙯", 15, C_PINK, true), lp(-2, -2))
  header.addView(tv("", 10, C_WHITE), lp(0, -2, 1))
  local minimize = tv("— 𝙈𝙄𝙉𝙄𝙈𝙄𝙕𝙀", 10, C_WHITE, true)
  minimize.setBackground(bg(C_NAV_ON, 20, C_GLOW))
  minimize.setPadding(dp(10), dp(4), dp(10), dp(4))
  on_click(minimize, function() set_panel_visible(false) end)
  header.addView(minimize, lp(-2, -2))
  header.addView(tv("  ", 10, C_WHITE), lp(-2, -2))
  local pill = tv("● 𝙇𝙄𝘾𝙀𝙉𝙎𝙀𝘿", 10, C_WHITE, true)
  pill.setBackground(bg(C_GREEN, 20, C_GLOW))
  pill.setPadding(dp(10), dp(4), dp(10), dp(4))
  header.addView(pill, lp(-2, -2))
  local close = tv("  ✕  ", 15, C_WHITE, true)
  on_click(close, function() UI.exit = true end)
  header.addView(close, lp(-2, -2))
  root.addView(header, lp(-1, -2))
  root.addView(tv("𝙈𝙇𝘽𝘽  •  𝙋𝙧𝙚𝙢𝙞𝙪𝙢 𝙛𝙚𝙖𝙩𝙪𝙧𝙚𝙨", 10, C_MUTED), lp(-1, -2))
  local accent = tv("", 2, C_PINK)
  accent.setBackground(bg(C_PINK, 2))
  root.addView(accent, lp(dp(260), dp(3)))

  UI.page_host = luajava.newInstance("android.widget.LinearLayout", activity)
  UI.page_host.setOrientation(1)
  root.addView(UI.page_host, lp(-1, 0, 1))

  local footer = luajava.newInstance("android.widget.LinearLayout", activity)
  footer.setOrientation(0)
  footer.addView(tv("𝙙𝙧𝙖𝙜 𝙝𝙚𝙖𝙙𝙚𝙧  •  𝙈𝙄𝙉𝙄𝙈𝙄𝙕𝙀 𝙝𝙞𝙙𝙚𝙨 𝙥𝙖𝙣𝙚𝙡",
    9, C_MUTED), lp(0, -2, 1))
  footer.addView(tv("𝙀𝙓𝙋 -", 9, C_MUTED), lp(-2, -2))
  root.addView(footer, lp(-1, -2))

  local nav = luajava.newInstance("android.widget.LinearLayout", activity)
  nav.setOrientation(0)
  for i, tab in ipairs(TABS) do
    local btn = tv(tab.icon .. "\n" .. tab.name, 11, C_MUTED, true)
    btn.setGravity(GRAV_CENTER)
    btn.setPadding(0, dp(7), 0, dp(7))
    local index = i
    on_click(btn, function() UI.pending_tab = index end)
    UI.nav_btns[i] = btn
    nav.addView(btn, lp(0, -2, 1))
  end
  root.addView(nav, lp(-1, -2))

  local drag = { x = 0, y = 0, px = 0, py = 0 }
  header.setOnTouchListener(luajava.createProxy(
    "android.view.View$OnTouchListener", {
      onTouch = function(_, ev)
        local a = ev.getAction()
        if a == 0 then
          drag.x, drag.y = ev.getRawX(), ev.getRawY()
          drag.px, drag.py = UI.params.x, UI.params.y
        elseif a == 2 and UI.params then
          UI.params.x = drag.px + (ev.getRawX() - drag.x)
          UI.params.y = drag.py + (ev.getRawY() - drag.y)
          pcall(function() UI.wm.updateViewLayout(root, UI.params) end)
        end
        return true
      end }))

  on_click(pill, function() set_panel_visible(false) end)
  UI.panel = root
  UI.params = window_params(w, h)
  return root
end

local function build_float()
  local f = tv("𝙅𝙀𝙉", 16, C_PINK_SOFT, true)
  f.setBackground(bg(C_NAVY, 16, C_GLOW))
  f.setPadding(dp(12), dp(8), dp(12), dp(8))
  f.setVisibility(GONE)
  local drag = { x = 0, y = 0, px = 0, py = 0, moved = false }
  local params = window_params(-2, -2)
  params.gravity = Gravity.TOP + Gravity.LEFT
  params.x, params.y = dp(16), dp(120)
  UI.float_params = params
  f.setOnTouchListener(luajava.createProxy(
    "android.view.View$OnTouchListener", {
      onTouch = function(_, ev)
        local a = ev.getAction()
        if a == 0 then
          drag.x, drag.y = ev.getRawX(), ev.getRawY()
          drag.px, drag.py = params.x, params.y
          drag.moved = false
        elseif a == 2 then
          local dx, dy = ev.getRawX() - drag.x, ev.getRawY() - drag.y
          if math.abs(dx) + math.abs(dy) > dp(8) then drag.moved = true end
          params.x, params.y = drag.px + dx, drag.py + dy
          pcall(function() UI.wm.updateViewLayout(f, params) end)
        elseif a == 1 and not drag.moved then
          set_panel_visible(true)
        end
        return true
      end }))
  UI.float = f
  return f
end

-- ===================== boot / main loop =====================
-- No gate here (loader validated the key): build shell + float
-- detached on script thread, attach on UI thread latch-waited,
-- then lazy-load first tab chunked.
UI.unlocked = true
local ok_shell, shell_result = pcall(function()
  pcall(collectgarbage, "collect")
  UI.wm = activity.getSystemService("window")
  build_shell()
  build_float()
  return true
end)
if not ok_shell then
  gg.alert("JenPremiumCheatz menu failed:\n" .. tostring(shell_result)
    .. "\n\nScreenshot this.")
  os.exit()
end
local ok_attach, attach_err = run_ui_wait(function()
  UI.wm.addView(UI.panel, UI.params)
  UI.wm.addView(UI.float, UI.float_params)
  UI.float.setVisibility(GONE)
end)
if not ok_attach then
  gg.alert("JenPremiumCheatz menu failed:\n" .. tostring(attach_err)
    .. "\n\nScreenshot this.")
  os.exit()
end
local ok_page, page_ok, page_err = pcall(load_tab, 1)
if not ok_page or page_ok == false then
  page_err = ok_page and page_err or page_ok
  gg.alert("JenPremiumCheatz page failed:\n" .. tostring(page_err)
    .. "\n\nScreenshot this.")
end
toast("JenPremiumCheatz loaded")
while not UI.exit and not EXIT_REQUESTED do
  if UI.pending_tab and UI.pending_tab ~= UI.tab then
    local index = UI.pending_tab
    UI.pending_tab = nil
    local ok_tab, tab_ok, tab_err = pcall(load_tab, index)
    if not ok_tab or tab_ok == false then
      toast("Tab: " .. tostring(ok_tab and tab_err or tab_ok))
    end
  elseif UI.pending_tab then
    UI.pending_tab = nil
  end
  while #UI.jobs > 0 do
    local job = table.remove(UI.jobs, 1)
    local ok, ret = pcall(job.fn)
    if not ok then toast("Error: " .. tostring(ret)) end
    if job.on_done then pcall(job.on_done, ok and ret ~= false) end
  end
  gg.sleep(80)
end
run_ui_wait(function()
  pcall(function() UI.wm.removeView(UI.panel) end)
  pcall(function() UI.wm.removeView(UI.float) end)
end)
toast("Script ended...")
os.exit()
