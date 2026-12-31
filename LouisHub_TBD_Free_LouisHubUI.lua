-- =======================================================================
-- [[ LOUIS HUB - TIME BOMB DUELS FREE EDITION (LouisHubUI) ]]
-- =======================================================================
--[[
    Converted from the old nazumirui5-oss UI library to LouisHubUI
    (lucaricvoss-cell/UI-LIBRARY), same setup as MM2 and Chop Egg:
    Mac Dark, Glass, 2 columns, Flow, Accent, Auto display,
    Indonesia/English, RightControl toggles the UI (changeable in
    Keybind Settings).

    Feature logic is untouched. Only the UI layer is shimmed:
    paragraphs become sections, external buttons become floating
    buttons (drag to move, padlock badge to lock, positions saved),
    keybind textboxes become press-a-key keybind controls, and the
    premium dummy controls become locked buttons (no overlay hack).

    PC executor support: HttpGet / request / http_request fallbacks,
    clipboard fallbacks (setclipboard / toclipboard / syn), and the
    library itself already falls back gethui -> CoreGui -> PlayerGui
    and guards every filesystem call. No UI Library change needed,
    so MM2 and Chop Egg keep working exactly as they are.

    Config: feature settings stay in LouisHub_TBD_Free_Config.json
    (same file as before, nothing resets). Floating button positions
    and locks save to the LouisHubTBDFree library config folder.
    Discord: https://discord.gg/xhxMeyzana
]]

-- UPVALUE CACHING FOR MAXIMUM PERFORMANCE UNDER OBFUSCATION
local Vector3_new = Vector3.new
local CFrame_new = CFrame.new
local CFrame_Angles = CFrame.Angles
local CFrame_lookAt = CFrame.lookAt or function(p, t) return CFrame.new(p, t) end
local math_rad = math.rad
local math_random = math.random
local math_clamp = math.clamp
local math_huge = math.huge
local tick = tick
local ipairs = ipairs
local pairs = pairs
local tonumber = tonumber
local pcall = pcall
local task_wait = task.wait
local task_spawn = task.spawn
local task_defer = task.defer

-- Macro definition for local compatibility before obfuscation
local LPH_NO_VIRTUALIZE = LPH_NO_VIRTUALIZE or function(f) return f end

-- Safe fallback to prevent runtime crashes on slider updates
local function updateSliderLabelSafe(val) end

-- 1. LOAD LouisHubUI (same library as MM2 / Chop Egg) + adapter
-- ============================================================
-- [[ LouisHubUI ADAPTER + PC EXECUTOR COMPAT ]]
-- ============================================================
-- Everything below only translates the old UI calls
-- (CreateTab / CreateToggle / CreateExternalButton / Notify ...)
-- into LouisHubUI. The feature code further down is unchanged.
local LouisEnv = (type(getgenv) == "function" and getgenv()) or _G
local function LouisGlobal(name)
    local value = LouisEnv[name]
    if value ~= nil then return value end
    return _G[name]
end
local loadstringFn = loadstring or LouisGlobal("loadstring")

local function HttpGetText(url)
    local ok, result = pcall(function() return game:HttpGet(url) end)
    if ok and type(result) == "string" and #result > 0 then return result end
    ok, result = pcall(function()
        return game:GetService("HttpService"):GetAsync(url, true)
    end)
    if ok and type(result) == "string" and #result > 0 then return result end
    local requestFn = LouisGlobal("request") or LouisGlobal("http_request")
    if not requestFn then
        local synLib = LouisGlobal("syn")
        if type(synLib) == "table" then requestFn = synLib.request end
    end
    if not requestFn then
        local fluxusLib = LouisGlobal("fluxus")
        if type(fluxusLib) == "table" then requestFn = fluxusLib.request end
    end
    if requestFn then
        ok, result = pcall(function()
            local response = requestFn({ Url = url, Method = "GET" })
            return response and (response.Body or response.body)
        end)
        if ok and type(result) == "string" and #result > 0 then return result end
    end
    return nil
end

local function LoadRemoteModule(url)
    if not loadstringFn then return false, "loadstring unavailable" end
    local source = HttpGetText(url .. "?cache=" .. tostring(math.floor(os.time() / 300)))
        or HttpGetText(url)
    if not source then return false, "download failed" end
    local chunk, err = loadstringFn(source)
    if not chunk then return false, err end
    return pcall(chunk)
end

local LouisLibrary
do
    local ok, result = LoadRemoteModule(
        "https://raw.githubusercontent.com/lucaricvoss-cell/UI-LIBRARY/refs/heads/main/UI%20Library.lua")
    if ok and type(result) == "table" then LouisLibrary = result end
end
if not LouisLibrary or not LouisLibrary.CreateWindow or not LouisLibrary.CreateFloatingButton then
    warn("[LouisHub] LouisHubUI failed to load or is outdated, update UI Library.lua first")
    return
end

local function CopyToClipboard(text)
    local candidates = {
        LouisGlobal("setclipboard"),
        LouisGlobal("toclipboard"),
        LouisGlobal("set_clipboard"),
    }
    local synLib = LouisGlobal("syn")
    if type(synLib) == "table" then table.insert(candidates, synLib.write_clipboard) end
    local fluxusLib = LouisGlobal("fluxus")
    if type(fluxusLib) == "table" then table.insert(candidates, fluxusLib.write_clipboard) end
    for _, fn in ipairs(candidates) do
        if type(fn) == "function" and pcall(fn, text) then
            return true
        end
    end
    return false
end

-- English -> Indonesia for every label, section and notification.
local TextID = {
    ["Welcome"] = "Selamat Datang",
    ["Welcome!"] = "Selamat Datang!",
    ["UI Instructions"] = "Instruksi UI",
    ["Keybind to open/hide menu: UI Menu Toggle Key\nYou can toggle external buttons from the settings."] = "Keybind buka/tutup menu: UI Menu Toggle Key\nTombol melayang bisa diatur dari pengaturan.",
    ["Official Community"] = "Komunitas Resmi",
    ["Join our Discord server to get the latest update information!"] = "Gabung Discord kami buat info update terbaru!",
    ["Copy Discord Server Link"] = "Salin Link Discord",
    ["Activate Potato Graphics Optimization"] = "Aktifkan Optimasi Grafik Potato",
    ["Combat"] = "Combat",
    ["Auto Chase & Walk Controls"] = "Kontrol Auto Chase & Walk",
    ["Configure automated player tracking, prediction systems, and movement paths."] = "Atur tracking pemain otomatis, sistem prediksi, dan jalur gerakan.",
    ["Enable Follow System"] = "Aktifkan Sistem Follow",
    ["Predict Coordinates"] = "Prediksi Koordinat",
    ["Enable Auto Walk System"] = "Aktifkan Sistem Auto Walk",
    ["Auto Walk Retreat Speed"] = "Kecepatan Mundur Auto Walk",
    ["Follow & Walk Mode"] = "Mode Follow & Walk",
    ["Target Hijack Controls"] = "Kontrol Target Hijack",
    ["Locks onto players automatically. If enabled, it allows you to dynamically shift your active follow target to any nearby opponent who enters your specified radius."] = "Mengunci pemain otomatis. Kalau aktif, target follow bisa pindah ke lawan terdekat yang masuk radius yang kamu atur.",
    ["Enable Target Hijacking"] = "Aktifkan Target Hijacking",
    ["Hijack Override Distance (Studs)"] = "Jarak Override Hijack (Studs)",
    ["Automatic Bomb Passing"] = "Pass Bomb Otomatis",
    ["Instantly transitions to a target player, hands over the bomb, and safely returns back."] = "Langsung pindah ke target, serahkan bomb, lalu balik dengan aman.",
    ["Enable Auto Pass Bomb"] = "Aktifkan Auto Pass Bomb",
    ["Pass Target Mode"] = "Mode Target Pass",
    ["Pass Max Distance (Studs)"] = "Jarak Maks Pass (Studs)",
    ["Show Manual Pass Button [PASS]"] = "Tampilkan Tombol Pass Manual [PASS]",
    ["Manual Trigger Pass Bomb Now"] = "Pass Bomb Manual Sekarang",
    ["Range Area Chase System"] = "Sistem Range Area Chase",
    ["Automatically chases any players who enter your configured visual boundaries."] = "Otomatis mengejar pemain yang masuk batas area yang kamu atur.",
    ["Enable Range Area Chase"] = "Aktifkan Range Area Chase",
    ["Chase Range (Studs)"] = "Jarak Chase (Studs)",
    ["Flick & Hold Controls"] = "Kontrol Flick & Hold",
    ["Manipulate camera behaviors when holding the bomb or approaching opponents."] = "Atur perilaku kamera saat pegang bomb atau mendekati lawan.",
    ["Enable Flick System"] = "Aktifkan Sistem Flick",
    ["Flick Target Mode"] = "Mode Target Flick",
    ["Character Flick Strength (Degrees)"] = "Kekuatan Flick Karakter (Derajat)",
    ["Camera Flick Strength (Degrees)"] = "Kekuatan Flick Kamera (Derajat)",
    ["Enable Auto Hold Bomb"] = "Aktifkan Auto Hold Bomb",
    ["Teleport Walk (TPWalk)"] = "Teleport Walk (TPWalk)",
    ["Execute step-by-step vector teleports to alter walkspeed mechanics."] = "Teleport bertahap untuk mengubah mekanik walkspeed.",
    ["Enable TPWalk Speed"] = "Aktifkan Kecepatan TPWalk",
    ["TPWalk Speed Scale"] = "Skala Kecepatan TPWalk",
    ["Replication Desync Utilities"] = "Utilitas Desync Replikasi",
    ["Network position replication modifications to bypass client touch interactions."] = "Modifikasi replikasi posisi jaringan untuk bypass sentuhan client.",
    ["Aetherial Desync Shield"] = "Perisai Desync Aetherial",
    ["Range Hitbox Expander (Local Area Bounds)"] = "Hitbox Expander Area (Batas Lokal)",
    ["Locally displays physical boundaries representing your custom contact radius."] = "Menampilkan batas fisik lokal sesuai radius kontak yang kamu atur.",
    ["Enable Opponents Hitbox Expander"] = "Aktifkan Hitbox Expander Lawan",
    ["Show Hitbox Outlines (Visual)"] = "Tampilkan Outline Hitbox (Visual)",
    ["Hitbox Range Shape"] = "Bentuk Area Hitbox",
    ["Hitbox Range Size (Studs)"] = "Ukuran Area Hitbox (Studs)",
    ["Teleport Hold Duration (ms)"] = "Durasi Tahan Teleport (ms)",
    ["Trip Fall Physics"] = "Fisika Trip Fall",
    ["Safely trips your character to slide stably across flat surfaces."] = "Menjatuhkan karakter dengan aman supaya meluncur stabil di permukaan datar.",
    ["Enable Trip Fall"] = "Aktifkan Trip Fall",
    ["Freeze System"] = "Sistem Freeze",
    ["Freeze your character locally in place."] = "Membekukan karaktermu di tempat secara lokal.",
    ["Enable Freeze System"] = "Aktifkan Sistem Freeze",
    ["Infinite Jump"] = "Lompat Tak Terbatas",
    ["Jump freely in mid-air with limit constraint."] = "Lompat bebas di udara dengan batas jumlah.",
    ["Infinite Jump Toggle"] = "Toggle Lompat Tak Terbatas",
    ["Maximum Jump Air-Count"] = "Maks Jumlah Lompat di Udara",
    ["Visuals"] = "Visual",
    ["Player ESP Highlights"] = "Highlight ESP Pemain",
    ["Highlights opponents and teammates through solid map geometry."] = "Menandai lawan dan teman menembus dinding map.",
    ["Enable Player ESP"] = "Aktifkan ESP Pemain",
    ["Network Latency Visualizer"] = "Visualizer Latensi Jaringan",
    ["Visualize your server-side position delay replica."] = "Melihat replika delay posisi server kamu.",
    ["Desync Ghost Visualizer"] = "Visualizer Ghost Desync",
    ["Record Protection & Cosmetics (Local)"] = "Proteksi Rekaman & Kosmetik (Lokal)",
    ["Change your character's visuals when recording your screen."] = "Ubah visual karakter saat kamu merekam layar.",
    ["Randomize Avatar (Client)"] = "Acak Avatar (Client)",
    ["Apply FE Korblox & Headless"] = "Pakai FE Korblox & Headless",
    ["Camera & Resolution Scaling"] = "Skala Kamera & Resolusi",
    ["Manipulate field of view and resolution stretch scale."] = "Atur field of view dan skala stretch resolusi.",
    ["FOV Override Toggle"] = "Toggle Override FOV",
    ["Field Of View Value"] = "Nilai Field Of View",
    ["Stretch Resolution Toggle"] = "Toggle Stretch Resolusi",
    ["Stretch Resolution Scale"] = "Skala Stretch Resolusi",
    ["Custom Crosshairs"] = "Crosshair Kustom",
    ["Custom Screen Crosshair"] = "Crosshair Layar Kustom",
    ["Custom screen crosshair overlay supporting rotatable vectors and multiple Image ID presets."] = "Overlay crosshair kustom yang bisa diputar, dengan banyak preset Image ID.",
    ["Enable Custom Crosshair"] = "Aktifkan Crosshair Kustom",
    ["Show Only When Shift Lock is On"] = "Tampil Hanya Saat Shift Lock Aktif",
    ["Hide Roblox Default Cursor"] = "Sembunyikan Kursor Default Roblox",
    ["Crosshair Style"] = "Gaya Crosshair",
    ["Select Preset Image ID"] = "Pilih Preset Image ID",
    ["Custom Image ID"] = "Image ID Kustom",
    ["Enter Image Asset ID manually..."] = "Masukkan ID aset gambar manual...",
    ["Crosshair Color Preset"] = "Preset Warna Crosshair",
    ["Rainbow Crosshair Effect"] = "Efek Crosshair Pelangi",
    ["Crosshair Size / Radius"] = "Ukuran / Radius Crosshair",
    ["Crosshair Gap Size"] = "Ukuran Gap Crosshair",
    ["Crosshair Thickness"] = "Ketebalan Crosshair",
    ["Crosshair Rotation Controls"] = "Kontrol Rotasi Crosshair",
    ["Adjust manual rotation angle or enable Auto-Spin mode for all styles."] = "Atur sudut rotasi manual atau aktifkan Auto-Spin untuk semua gaya.",
    ["Manual Rotation Angle"] = "Sudut Rotasi Manual",
    ["Auto-Spin Crosshair"] = "Auto-Spin Crosshair",
    ["Auto-Spin Speed"] = "Kecepatan Auto-Spin",
    ["Premium"] = "Premium",
    ["Premium Features"] = "Fitur Premium",
    ["Wallhop and Camlock are premium only in the Free Edition."] = "Wallhop dan Camlock khusus premium di Edisi Gratis.",
    ["Enable Wallhop System (PREMIUM)"] = "Aktifkan Sistem Wallhop (PREMIUM)",
    ["Wallhop Mode (PREMIUM)"] = "Mode Wallhop (PREMIUM)",
    ["Wallhop Type (PREMIUM)"] = "Tipe Wallhop (PREMIUM)",
    ["Camlock System (PREMIUM)"] = "Sistem Camlock (PREMIUM)",
    ["Keybind Settings"] = "Pengaturan Keybind",
    ["Custom Keybind System"] = "Sistem Keybind Kustom",
    ["Click a keybind, then press a key. Press Backspace to clear, Escape to cancel."] = "Klik keybind, lalu tekan tombol. Backspace untuk menghapus, Escape untuk batal.",
    ["Controls & Scales"] = "Kontrol & Skala",
    ["External Button Scales (%)"] = "Skala Tombol Melayang (%)",
    ["Adjust the scale of each floating button dynamically."] = "Atur skala tiap tombol melayang secara dinamis.",
    ["External Buttons Size"] = "Ukuran Tombol Melayang",
    ["Window Lock"] = "Kunci Window",
    ["Lock window dragging positions."] = "Kunci posisi drag window.",
    ["Lock Main UI Dragging"] = "Kunci Drag UI Utama",
    ["PREMIUM FEATURE"] = "FITUR PREMIUM",
    ["This feature is locked for premium members only!"] = "Fitur ini terkunci khusus member premium!",
    ["Avatar Changer"] = "Pengubah Avatar",
    ["Random client-side avatar loaded successfully!"] = "Avatar acak client berhasil dimuat!",
    ["Random client-side avatar applied successfully (Fallback Mode)."] = "Avatar acak client berhasil dipakai (Mode Fallback).",
    ["Manual Pass"] = "Pass Manual",
    ["No valid player found to pass the bomb!"] = "Tidak ada pemain valid untuk pass bomb!",
    ["LOUIS HUB FREE EDITION INSTANTIATED"] = "LOUIS HUB EDISI GRATIS AKTIF",
    ["Press UI Menu Key to hide/show Main UI."] = "Tekan tombol menu UI untuk sembunyi/tampil UI utama.",
    ["Discord Link"] = "Link Discord",
    ["Discord link copied successfully to your clipboard!"] = "Link Discord berhasil disalin ke clipboard!",
    ["Error"] = "Error",
    ["Your exploit does not support clipboard copying."] = "Executor kamu tidak mendukung salin clipboard.",
    ["Potato Mode"] = "Mode Potato",
    ["Graphics optimized successfully!"] = "Grafik berhasil dioptimalkan!",
    ["TPWalk Activated!"] = "TPWalk aktif!",
    ["Visuals applied"] = "Visual diterapkan",
    ["FE Headless & Korblox successfully loaded locally!"] = "FE Headless & Korblox berhasil dimuat lokal!",
    ["Crosshair Error"] = "Error Crosshair",
    ["Failed to download crosshair module."] = "Gagal mengunduh modul crosshair.",
    ["Crosshair ID"] = "ID Crosshair",
    ["Keybind"] = "Keybind",
    ["Keybind Error"] = "Error Keybind",
    ["Invalid KeyName!"] = "Nama tombol tidak valid!",
    ["Follow System"] = "Sistem Follow",
    ["Auto Walk"] = "Auto Walk",
    ["Auto Pass"] = "Auto Pass",
    ["Range Chase"] = "Range Chase",
    ["Flick"] = "Flick",
    ["Auto Hold"] = "Auto Hold",
    ["Trip Fall"] = "Trip Fall",
    ["Inf Jump"] = "Inf Jump",
    ["Hitbox Expander"] = "Hitbox Expander",
    ["Crosshair"] = "Crosshair",
    ["Desync Shield"] = "Perisai Desync",
    ["Desync Shield Error"] = "Error Perisai Desync",
    ["Please enable Desync Shield in the UI first!"] = "Aktifkan Perisai Desync di UI dulu!",
    ["UI Menu Toggle Key"] = "Tombol Toggle Menu UI",
    ["Follow Toggle Key"] = "Tombol Toggle Follow",
    ["Auto Walk Toggle Key"] = "Tombol Toggle Auto Walk",
    ["Auto Pass Toggle Key"] = "Tombol Toggle Auto Pass",
    ["Range Chase Toggle Key"] = "Tombol Toggle Range Chase",
    ["Flick Toggle Key"] = "Tombol Toggle Flick",
    ["Auto Hold Toggle Key"] = "Tombol Toggle Auto Hold",
    ["Trip Fall Toggle Key"] = "Tombol Toggle Trip Fall",
    ["Freeze Toggle Key"] = "Tombol Toggle Freeze",
    ["Infinite Jump Toggle Key"] = "Tombol Toggle Lompat Tak Terbatas",
    ["Wallhop Normal Toggle Key"] = "Tombol Toggle Wallhop Normal",
    ["Wallhop Instant Toggle Key"] = "Tombol Toggle Wallhop Instant",
    ["Hitbox Expander Toggle Key"] = "Tombol Toggle Hitbox Expander",
    ["Crosshair Toggle Key"] = "Tombol Toggle Crosshair",
    ["walkspeed Toggle Key"] = "Tombol Toggle Walkspeed",
    ["Desync Shield Toggle Key"] = "Tombol Toggle Perisai Desync",
    ["AUTO FOLLOW"] = "IKUTI OTOMATIS",
    ["FOLLOWING"] = "MENGIKUTI",
    ["FREEZE"] = "BEKU",
    ["FROZEN"] = "MEMBEKU",
    ["FLICK"] = "FLICK",
    ["FLICKING"] = "FLICKING",
    ["HOLD BOMB"] = "TAHAN BOMB",
    ["HOLDING"] = "MENAHAN",
    ["PASS BOMB"] = "PASS BOMB",
    ["AUTO WALK"] = "JALAN OTOMATIS",
    ["WALKING"] = "BERJALAN",
    ["RANGE CHASE"] = "KEJAR AREA",
    ["CHASING"] = "MENGEJAR",
    ["TRIP FALL"] = "JATUH",
    ["TRIPPED"] = "TERJATUH",
    ["DESYNC SHIELD"] = "PERISAI DESYNC",
    ["SHIELD [ON]"] = "PERISAI [ON]",
}

local function TranslateID(text)
    if type(text) ~= "string" then return nil end
    local direct = TextID[text]
    if direct then return direct end
    local status = text:match("^Status: (.+)$")
    if status then return "Status: " .. status end
    local hello = text:match("^Hello (.+)!\nThank you for executing Louis TBD Free Edition%.$")
    if hello then
        return "Halo " .. hello .. "!\nTerima kasih sudah menjalankan Louis TBD Free Edition."
    end
    local manualId = text:match("^ID updated manually to: (.+)$")
    if manualId then return "ID diperbarui manual ke: " .. manualId end
    local label, keyName = text:match("^(.+) set to: (.+)$")
    if label then return (TextID[label] or label) .. " diatur ke: " .. keyName end
    return nil
end

local ToggleControllers = {}
local LouisKeybindControllers = {}

local function SyncToggleFlag(flag, value)
    local controller = ToggleControllers[flag]
    if controller and controller.Set then
        pcall(function() controller:Set(value == true, true, true) end)
    end
end

-- Keybind toggles flip the feature directly, so mirror the state
-- back into the matching UI toggle without re-firing its callback.
local function SyncFeatureToggle(name)
    if name == "Follow" then SyncToggleFlag("FollowEnabled", _G.FollowEnabled)
    elseif name == "AutoWalk" then SyncToggleFlag("AutoWalkEnabled", _G.AutoWalkEnabled)
    elseif name == "AutoPass" then SyncToggleFlag("AutoPassEnabled", _G.AutoPassEnabled)
    elseif name == "RangeChase" then SyncToggleFlag("RangeChaseEnabled", _G.RangeChaseEnabled)
    elseif name == "Flick" then SyncToggleFlag("FlickEnabled", _G.FlickEnabled)
    elseif name == "AutoHold" then SyncToggleFlag("AutoHoldEnabled", _G.AutoHoldEnabled)
    elseif name == "Trip" then SyncToggleFlag("TripEnabled", _G.TripEnabled)
    elseif name == "Freeze" then SyncToggleFlag("FreezeEnabled", _G.FreezeEnabled)
    elseif name == "InfJump" then SyncToggleFlag("InfJumpEnabled", _G.InfJumpEnabled)
    elseif name == "Hitbox" then SyncToggleFlag("LocalHitboxEnabled", _G.LocalHitboxEnabled)
    elseif name == "TPWalk" then SyncToggleFlag("TPWalkEnabled", _G.TPWalkEnabled)
    elseif name == "Crosshair" then
        SyncToggleFlag("CustomCrosshairEnabled",
            _G.CrosshairSettings and _G.CrosshairSettings.Enabled)
    end
end

local function IsKeybindListening()
    for _, controller in ipairs(LouisKeybindControllers) do
        if controller.Bind and controller.Bind.Listening then
            return true
        end
    end
    return false
end

local Library = {}

function Library:Notify(title, content, duration)
    if type(title) == "table" then
        title.TitleID = title.TitleID or TranslateID(title.Title)
        title.ContentID = title.ContentID or TranslateID(title.Content)
        return LouisLibrary:Notify(title)
    end
    return LouisLibrary:Notify({
        Title = title, TitleID = TranslateID(title),
        Content = content, ContentID = TranslateID(content),
        Duration = duration,
    })
end

-- Old external buttons -> LouisHubUI floating buttons. The returned
-- wrapper keeps the old SetVisible / SetText / SetSize / SetDragLock
-- surface, so every SafeSetVisible / SafeSetText call works as-is.
local FloatingIcons = {
    Follow = "target", Freeze = "shield", Flick = "zap", Hold = "game",
    Pass = "bolt", AutoWalk = "run", RangeChase = "target",
    TripFall = "warning", WHNormal = "bolt", WHInstant = "bolt",
    WHUltra = "bolt", DesyncImmunity = "shield",
}
local FloatingActiveText = {
    FOLLOWING = true, FLICKING = true, HOLDING = true, WALKING = true,
    CHASING = true, TRIPPED = true, FROZEN = true, ["SHIELD [ON]"] = true,
}

function Library.CreateExternalButton(self, name, text, position, callback)
    local btn = { _text = text, _isActive = false, _visible = false, _createdAt = os.clock() }
    local controller = LouisLibrary:CreateFloatingButton({
        Name = text, NameID = TranslateID(text),
        Icon = FloatingIcons[name] or "bolt",
        Width = 76, Height = 60,
        Position = position,
        Visible = false,
        Toggle = true,
        Hint = false,
        Flag = "TBD_Float_" .. tostring(name),
        Callback = function()
            -- Config restore (position / lock / active) must never
            -- toggle the feature itself.
            if LouisLibrary._loadingConfig or os.clock() - btn._createdAt < 0.5 then
                task.defer(function()
                    if btn._controller then btn._controller:SetActive(btn._isActive, true) end
                end)
                return
            end
            if type(callback) == "function" then callback() end
            if btn._controller then btn._controller:SetActive(btn._isActive, true) end
            if name == "TripFall" then
                SyncToggleFlag("TripEnabled", _G.TripEnabled)
            elseif name == "RangeChase" then
                SyncToggleFlag("RangeChaseEnabled", _G.RangeChaseEnabled)
            end
        end,
    })
    btn._controller = controller
    function btn:SetVisible(visible)
        self._visible = visible == true
        controller:SetVisible(self._visible)
    end
    function btn:SetText(txt)
        self._text = txt
        self._isActive = FloatingActiveText[txt] == true
        controller:SetText(txt, TranslateID(txt))
        controller:SetActive(self._isActive, true)
    end
    function btn:SetSize(size)
        local scale = (tonumber(size) or 44) / 44
        if controller.Instance then
            local uiScale = controller.Instance:FindFirstChildOfClass("UIScale")
            if not uiScale then
                uiScale = Instance.new("UIScale")
                uiScale.Parent = controller.Instance
            end
            uiScale.Scale = scale
        end
    end
    function btn:SetDragLock(locked)
        controller:SetLocked(locked == true, true)
    end
    return btn
end

local TabIcons = {
    home = "home", swords = "combat", eye = "eye", crosshair = "target",
    crown = "star", keyboard = "tune", sliders = "tune",
}

local function WrapTab(realTab, tabName)
    local wrapper = { _tab = realTab, _name = tabName, _section = nil }
    local function ensureSection(title, description)
        wrapper._section = realTab:CreateSection({
            Name = title, NameID = TranslateID(title),
            Description = description, DescriptionID = TranslateID(description),
        })
        return wrapper._section
    end
    local function section()
        if not wrapper._section then ensureSection(tabName, nil) end
        return wrapper._section
    end
    local function lockedControl(name)
        section():CreateButton({
            Name = name, NameID = TranslateID(name),
            Description = "Premium only. Tap for info.",
            DescriptionID = "Khusus premium. Tap untuk info.",
            Callback = function()
                Library:Notify("PREMIUM FEATURE",
                    "This feature is locked for premium members only!", 3)
            end,
        })
        return {
            Set = function() end,
            GetValue = function() return false end,
            SetVisible = function() end,
        }
    end
    -- Old paragraphs were section headers with a description, so
    -- they become real sections. Welcome paragraphs stay paragraphs.
    function wrapper:CreateParagraph(title, content)
        if tabName == "Welcome" then
            return section():CreateParagraph({
                Title = title, TitleID = TranslateID(title),
                Content = content, ContentID = TranslateID(content),
            })
        end
        return ensureSection(title, content)
    end
    function wrapper:CreateButton(name, callback)
        return section():CreateButton({
            Name = name, NameID = TranslateID(name), Callback = callback,
        })
    end
    function wrapper:CreateToggle(name, default, flag, callback)
        if tostring(name):find("%(PREMIUM%)") then return lockedControl(name) end
        local controller = section():CreateToggle({
            Name = name, NameID = TranslateID(name),
            Default = default == true,
            Flag = "__TBD_" .. tostring(flag),
            Callback = callback,
        })
        if flag then ToggleControllers[flag] = controller end
        return controller
    end
    function wrapper:CreateSlider(name, minValue, maxValue, default, flag, callback)
        local increment = 1
        if flag == "LocalHitboxSize"
            or (type(default) == "number" and default % 1 ~= 0) then
            increment = 0.1
        end
        return section():CreateSlider({
            Name = name, NameID = TranslateID(name),
            Min = minValue, Max = maxValue, Default = default,
            Increment = increment,
            Flag = "__TBD_" .. tostring(flag),
            Callback = callback,
        })
    end
    function wrapper:CreateDropdown(name, options, default, flag, callback)
        if tostring(name):find("%(PREMIUM%)") then return lockedControl(name) end
        return section():CreateDropdown({
            Name = name, NameID = TranslateID(name),
            Options = options, Default = default,
            Flag = "__TBD_" .. tostring(flag),
            Callback = callback,
        })
    end
    function wrapper:CreateTextBox(name, placeholder, flag, callback)
        return section():CreateInput({
            Name = name, NameID = TranslateID(name),
            Placeholder = placeholder,
            Flag = "__TBD_" .. tostring(flag),
            Callback = callback,
        })
    end
    function wrapper:CreateKeybindControl(name, defaultName, configKey, onChange)
        local controller = section():CreateKeybind({
            Name = name, NameID = TranslateID(name),
            Default = defaultName,
            Flag = "__TBDKeybind_" .. tostring(configKey),
            Mode = "Press",
        })
        table.insert(LouisKeybindControllers, controller)
        controller:OnChanged(function(key)
            if onChange then onChange(key) end
        end)
        return controller
    end
    return wrapper
end

function Library:CreateWindow(title, subtitle)
    local welcomeText = "Follow, flick, hold, pass and floating buttons, now in LouisHubUI."
    local welcomeTextID = "Follow, flick, hold, pass, dan tombol melayang, sekarang di LouisHubUI."
    local realWindow = LouisLibrary:CreateWindow({
        Name = "Louis Hub", NameID = "Louis Hub",
        Subtitle = subtitle or "Time Bomb Duels Free Edition",
        SubtitleID = subtitle or "Time Bomb Duels Edisi Gratis",
        Theme = "Mac Dark", Material = "Glass", Display = "Auto",
        Language = "Indonesia", Columns = 2,
        AnimationStyle = "Flow", GradientPalette = "Accent",
        ConfigFolder = "LouisHubTBDFree", ConfigName = "TBD_Free",
        AutoSave = true, AutoLoadConfig = true,
        ToggleKey = Enum.KeyCode.RightControl,
        ExampleTabs = false,
        WelcomeTitle = "Louis Hub - Time Bomb Duels",
        WelcomeTitleID = "Louis Hub - Time Bomb Duels",
        WelcomeText = welcomeText, WelcomeTextID = welcomeTextID,
        WelcomeContent = welcomeText, WelcomeContentID = welcomeTextID,
        LoadingText = "Preparing Time Bomb Duels...",
        LoadingTextID = "Nyiapin Time Bomb Duels...",
    })
    local group = realWindow:TabGroup({
        Name = "Time Bomb Duels", NameID = "Time Bomb Duels",
    })
    local window = { _window = realWindow, _group = group, Instance = realWindow.Instance }
    function window:CreateTab(name, icon)
        local realTab = group:Tab(name, TabIcons[icon] or icon, {
            NameID = TranslateID(name),
        })
        return WrapTab(realTab, name)
    end
    function window:BindToggleKey(key)
        if typeof(key) == "EnumItem" and key ~= Enum.KeyCode.Unknown then
            realWindow.ToggleKey = key
        else
            realWindow.ToggleKey = Enum.KeyCode.RightControl
        end
    end
    function window:SetDragLock(state)
        if realWindow.Instance then
            realWindow.Instance:SetAttribute("DragLocked", state == true)
        end
    end
    return window
end


-- 2. SETUP MAIN ROBLOX SERVICES
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Stats = game:GetService("Stats")
local Camera = workspace.CurrentCamera
local Mouse = LocalPlayer:GetMouse()

-- ========================================================
-- [[ PREMIUM FEATURE NOTIFIER (FREE LICENSE CHECK) ]]
-- ========================================================
local function NotifyPremium()
    Library:Notify({
        Title = "PREMIUM FEATURE", TitleID = "FITUR PREMIUM",
        Content = "This feature is locked for premium members only!",
        ContentID = "Fitur ini terkunci khusus member premium!",
        Type = "Warning", Duration = 3,
    })
end

-- ========================================================
-- [[ DYNAMIC AUTO-SAVE & AUTO-LOAD CONFIGURATION SYSTEM ]]
-- ========================================================
local HttpService = game:GetService("HttpService")
local ConfigFile = "LouisHub_TBD_Free_Config.json"
local Config = {}

-- Config defaults for the Free version
local Defaults = {
    FollowEnabled = false,
    PredictEnabled = false,
    AutoWalkEnabled = false,
    AutoWalkRetreatSpeed = 22,
    FollowTypeMode = "Follow + Retreat",
    AutoPassEnabled = false,
    PassTargetMode = "Without Bomb",
    PassMaxDistance = 100,
    PassExternalVisible = false,
    RangeChaseEnabled = false,
    RangeChaseValue = 30,
    FlickEnabled = false,
    FlickStrength = 45,
    FlickTargetMode = "Camera Only", -- Options: Camera Only, Character Only, Both
    CharFlickStrength = 45,          -- Slider for Character Flick
    AutoHoldEnabled = false,
    LocalHitboxEnabled = true,
    HitboxVisualEnabled = true,
    LocalHitboxSize = 2.0,
    HitboxTeleportDelay = 4,
    HitboxShape = "Cylinder",
    TPWalkEnabled = false,
    TPWalkSpeed = 16,
    DesyncImmunityEnabled = false,
    DesyncImmunityActive = false,
    DesyncVisualEnabled = false,
    TripEnabled = false,
    FreezeEnabled = false,
    InfJumpEnabled = false,
    MaxJumpCount = 5,
    WH_Distance = 2.5,
    WallhopEnabled = false,
    WallhopActive = false,
    WallhopMode = "Manual",
    WallhopType = "Normal",
    FOVEnabled = false,
    FOVValue = 70,
    ResolutionEnabled = false,
    ResolutionValue = 10,
    
    -- Target hijacking configurations
    HijackEnabled = true,
    HijackDistance = 7,
    
    -- Player ESP configurations
    ESPEnabled = false,
    
    -- Custom Keybind Defaults (Stored as Strings)
    Keybind_UIToggle = "RightControl",
    Keybind_FollowToggle = "None",
    Keybind_AutoWalkToggle = "None",
    Keybind_AutoPassToggle = "None",
    Keybind_RangeChaseToggle = "None",
    Keybind_FlickToggle = "None",
    Keybind_AutoHoldToggle = "None",
    Keybind_TripToggle = "None",
    Keybind_FreezeToggle = "None",
    Keybind_InfJumpToggle = "None",
    Keybind_WHNormalToggle = "None",
    Keybind_WHInstantToggle = "None",
    Keybind_HitboxToggle = "None",
    Keybind_CrosshairToggle = "None",
    Keybind_TPWalkToggle = "None",
    Keybind_DesyncImmunityToggle = "None"
}

local function LoadConfig()
    local hasConfig = false
    pcall(function() hasConfig = isfile and isfile(ConfigFile) end)
    if hasConfig then
        local success, decoded = pcall(function()
            return HttpService:JSONDecode(readfile(ConfigFile))
        end)
        if success and type(decoded) == "table" then
            Config = decoded
        else
            Config = {}
        end
    else
        Config = {}
    end
    -- Fill missing settings with default variables
    for k, v in pairs(Defaults) do
        if Config[k] == nil then
            Config[k] = v
        end
    end
end

local function SaveConfig()
    if writefile then
        pcall(function()
            writefile(ConfigFile, HttpService:JSONEncode(Config))
        end)
    end
end

-- Execute load configuration on instantiation
LoadConfig()

-- Synchronize internal global states with config files
_G.FollowEnabled = Config.FollowEnabled
_G.FollowActive = Config.FollowEnabled 
_G.PredictEnabled = Config.PredictEnabled 
_G.HJEnabled = false 
_G.FaceClassic = false 
_G.FacePro = false 
_G.FlickEnabled = Config.FlickEnabled 
_G.FlickActive = Config.FlickEnabled
_G.FlickStrength = Config.FlickStrength
_G.FlickTargetMode = Config.FlickTargetMode
_G.CharFlickStrength = Config.CharFlickStrength
_G.WallHopDist = Config.WH_Distance
_G.WallhopEnabled = Config.WallhopEnabled
_G.WallhopActive = Config.WallhopActive
_G.WallhopMode = Config.WallhopMode
_G.WallhopType = Config.WallhopType
_G.PotatoEnabled = false

_G.FOVEnabled = Config.FOVEnabled
_G.FOVValue = Config.FOVValue
_G.FreezeEnabled = Config.FreezeEnabled

-- Target hijacking configuration
_G.HijackEnabled = Config.HijackEnabled
_G.HijackDistance = Config.HijackDistance

-- Player ESP configuration
_G.ESPEnabled = Config.ESPEnabled

-- INFINITE JUMP STATE
_G.InfJumpEnabled = Config.InfJumpEnabled
_G.MaxJumpCount = Config.MaxJumpCount
_G.CurrentJumpCount = 0

-- AUTO HOLD BOMB STATE
_G.AutoHoldEnabled = Config.AutoHoldEnabled
_G.AutoHoldActive = Config.AutoHoldEnabled

-- SCREEN RESOLUTION (STRETCH RES) STATE
_G.ResolutionEnabled = Config.ResolutionEnabled
_G.ResolutionValue = Config.ResolutionValue / 10

-- GLOBAL SIZE VALUES
_G.UIScaleValue = 100
_G.ExtScaleValue = 100

-- NEW AUTO WALK FEATURE
_G.AutoWalkEnabled = Config.AutoWalkEnabled
_G.AutoWalkActive = Config.AutoWalkEnabled
_G.AutoWalkRetreatSpeed = Config.AutoWalkRetreatSpeed

-- NEW AUTO & MANUAL PASS BOMB FEATURE
_G.AutoPassEnabled = Config.AutoPassEnabled
_G.PassTargetMode = Config.PassTargetMode 
_G.PassMaxDistance = Config.PassMaxDistance 
_G.PassExternalVisible = Config.PassExternalVisible 

-- ========================================================
-- [[ INTEGRATED NEW FEATURES STATE GLOBALS ]]
-- ========================================================
_G.RangeChaseEnabled = Config.RangeChaseEnabled
_G.RangeChaseValue = Config.RangeChaseValue
_G.TripEnabled = Config.TripEnabled

-- FOLLOW & RETREAT MODE SELECTION
_G.FollowTypeMode = Config.FollowTypeMode 

-- LOCAL LIMBS HITBOX EXPANDER STATE (OPPONENTS TARGET)
_G.LocalHitboxEnabled = Config.LocalHitboxEnabled 
_G.HitboxVisualEnabled = Config.HitboxVisualEnabled 
_G.LocalHitboxSize = Config.LocalHitboxSize
_G.HitboxTeleportDelay = Config.HitboxTeleportDelay / 1000 
_G.HitboxShape = Config.HitboxShape

-- TPWALK STATE
_G.TPWalkEnabled = Config.TPWalkEnabled
_G.TPWalkSpeed = Config.TPWalkSpeed

-- DESYNC IMMUNITY & GHOST VISUAL STATE
_G.DesyncImmunityEnabled = Config.DesyncImmunityEnabled
_G.DesyncImmunityActive = Config.DesyncImmunityActive
_G.DesyncVisualEnabled = Config.DesyncVisualEnabled

local CFrameHistory = {}
local GhostModel = nil
local LocalHitboxPart = nil
local isHeadlessActive = false
local isKorbloxActive = false
local RangeVisualPart = nil

-- State Internal TBD
local faceSpeed = 0.18
local lockedTarget = nil 
local lastHadBomb = false
local retreatTimer = 0
local autoWalkRetreatTimer = 0
local targetMemory = 0 
local bombTimer = 0 
local isLocked = false
local canWallJump = true
local jumpDebounce = false
local isTweening = false
local lastWallHopTime = 0
local lastShouldFollow = false

-- Performance Throttling & Caching Variables
local lastRaycastCheck = 0
local lastTargetSearch = 0
local raycastInterval = 0.1
local searchInterval = 0.25
local isVisibleCached = false
local lastAutoWalkRaycast = 0
local currentMoveDir = Vector3_new(0, 0, 0)

-- Camera Rotation Cache
local isSticking = false
local previewContainers = {} 

-- ========================================================
-- [[ CUSTOM GLOBAL KEYBIND CONFIGURATION SYSTEM ]]
-- ========================================================
local Keybinds = {}

local function GetKeyCode(str)
    local success, result = pcall(function()
        return Enum.KeyCode[str]
    end)
    if success and result then
        return result
    end
    return Enum.KeyCode.Unknown
end

Keybinds.UIToggle = GetKeyCode(Config.Keybind_UIToggle)
Keybinds.FollowToggle = GetKeyCode(Config.Keybind_FollowToggle)
Keybinds.AutoWalkToggle = GetKeyCode(Config.Keybind_AutoWalkToggle)
Keybinds.AutoPassToggle = GetKeyCode(Config.Keybind_AutoPassToggle)
Keybinds.RangeChaseToggle = GetKeyCode(Config.Keybind_RangeChaseToggle)
Keybinds.FlickToggle = GetKeyCode(Config.Keybind_FlickToggle)
Keybinds.AutoHoldToggle = GetKeyCode(Config.Keybind_AutoHoldToggle)
Keybinds.TripToggle = GetKeyCode(Config.Keybind_TripToggle)
Keybinds.FreezeToggle = GetKeyCode(Config.Keybind_FreezeToggle)
Keybinds.InfJumpToggle = GetKeyCode(Config.Keybind_InfJumpToggle)
Keybinds.WHNormalToggle = GetKeyCode(Config.Keybind_WHNormalToggle)
Keybinds.WHInstantToggle = GetKeyCode(Config.Keybind_WHInstantToggle)
Keybinds.HitboxToggle = GetKeyCode(Config.Keybind_HitboxToggle)
Keybinds.CrosshairToggle = GetKeyCode(Config.Keybind_CrosshairToggle)
Keybinds.TPWalkToggle = GetKeyCode(Config.Keybind_TPWalkToggle)
Keybinds.DesyncImmunityToggle = GetKeyCode(Config.Keybind_DesyncImmunityToggle)

-- ========================================================
-- [[ DYNAMIC CUSTOM CROSSHAIR STATE & PRESETS ]]
-- ========================================================
_G.CrosshairSettings = {
    Enabled = false,
    Style = "Cross",
    Size = 10,
    Gap = 5,
    Thickness = 1.5,
    Color = Color3.fromRGB(0, 255, 150),
    Rainbow = false,
    ImageId = "6877713475",
    Rotation = 0,
    AutoSpin = false,
    SpinSpeed = 50,
    OnlyShiftLock = false,
    HideDefaultCursor = true
}
_G.CrosshairLoaded = false

local PresetNames = {
    "Preset 1 (ID: 6877713475)", "Preset 2 (ID: 11767039030)", "Preset 3 (ID: 11763581182)",
    "Preset 4 (ID: 11816181606)", "Preset 5 (ID: 11816262829)", "Preset 6 (ID: 11894211724)",
    "Preset 7 (ID: 11903012166)", "Preset 8 (ID: 12308297405)", "Preset 9 (ID: 13515759440)",
    "Preset 10 (ID: 13561401101)", "Preset 11 (ID: 13413721933)", "Preset 12 (ID: 12952422567)",
    "Preset 13 (ID: 12789524132)", "Preset 14 (ID: 12681078223)", "Preset 15 (ID: 12403457353)",
    "Preset 16 (ID: 17665878559)", "Preset 17 (ID: 11863480747)", "Preset 18 (ID: 11958213641)",
    "Preset 19 (ID: 17117394116)", "Preset 20 (ID: 10879103438)", "Preset 21 (ID: 12099552082)",
    "Preset 22 (ID: 12645685438)", "Preset 23 (ID: 13187494895)", "Preset 24 (ID: 14165283181)",
    "Preset 25 (ID: 14196151488)", "Preset 26 (ID: 14175340156)", "Preset 27 (ID: 15064835974)",
    "Preset 28 (ID: 11717828334)", "Preset 29 (ID: 11770890261)", "Preset 30 (ID: 12436450999)",
    "Preset 31 (ID: 14828905230)", "Preset 32 (ID: 5112357171)", "Preset 33 (ID: 8351520948)",
    "Preset 34 (ID: 12294092863)", "Preset 35 (ID: 11746881057)", "Preset 36 (ID: 11756692092)",
    "Preset 37 (ID: 11763243469)", "Preset 38 (ID: 12077205402)", "Preset 39 (ID: 12146988029)",
    "Preset 40 (ID: 2366671460)", "Preset 41 (ID: 11915618919)", "Preset 42 (ID: 10164277641)",
    "Preset 43 (ID: 4818758746)", "Preset 44 (ID: 11720549778)", "Preset 45 (ID: 15963047794)",
    "Preset 46 (ID: 13413667445)", "Preset 47 (ID: 12323570810)", "Preset 48 (6877713475)",
    "Preset 49 (9126971642)", "Preset 50 (6848903054)"
}

local CrosshairColorPresets = {
    ["Green (Neon)"] = Color3.fromRGB(0, 255, 150),
    ["Red"] = Color3.fromRGB(255, 75, 75),
    ["Blue"] = Color3.fromRGB(0, 150, 255),
    ["White"] = Color3.fromRGB(255, 255, 255),
    ["Yellow"] = Color3.fromRGB(255, 220, 0),
    ["Cyan"] = Color3.fromRGB(0, 255, 255),
    ["Pink"] = Color3.fromRGB(255, 100, 200)
}

local function GetCleanImageId(id)
    local str = tostring(id)
    local found = str:match("ID:%s*(%d+)")
    if found then
        return found
    end
    return str:gsub("%D", "")
end

-- [[ FORWARD DECLARATIONS ]]
local triggerManualPass
local applyFreeze
local stopFreeze
local startFreeze
local isFreezing = false
local updatePlayersHitboxes
local cleanHitboxes
local WallhopMainToggle, WallhopModeDropdown, WallhopTypeDropdown, FollowToggle
local updateWallhopButtonsSync
local TabPremium
ToggleFeature = nil

-- ========================================================================
-- [[ REGISTER & SCALE EXTERNAL UTILITY BUTTONS ENGINE ]]
-- ========================================================================
local ExternalButtonsList = {}

local function RegisterExternalButton(btnWrapper)
    table.insert(ExternalButtonsList, btnWrapper)
end

local function SetButtonSize(btnWrapper, scaleValue)
    pcall(function()
        if type(btnWrapper) == "table" then
            if btnWrapper.SetSize then
                btnWrapper:SetSize(44 * scaleValue)
            elseif typeof(btnWrapper.Instance) == "Instance" then
                btnWrapper.Instance.Size = UDim2.new(0, 44 * scaleValue, 0, 44 * scaleValue)
            end
        elseif typeof(btnWrapper) == "Instance" and btnWrapper:IsA("GuiObject") then
            btnWrapper.Size = UDim2.new(0, 44 * scaleValue, 0, 44 * scaleValue)
        end
    end)
end

local function SetButtonDragLock(btnWrapper, locked)
    pcall(function()
        if type(btnWrapper) == "table" and btnWrapper.SetDragLock then
            btnWrapper:SetDragLock(locked)
        end
    end)
end

local function UpdateAllButtonsDragLock(locked)
    for _, btn in ipairs(ExternalButtonsList) do
        SetButtonDragLock(btn, locked)
    end
end

local function UpdateAllButtonsSize(scaleValue)
    for _, btn in ipairs(ExternalButtonsList) do
        SetButtonSize(btn, scaleValue)
    end
end

local function SafeSetVisible(btn, visible)
    if btn and type(btn) == "table" and btn.SetVisible then
        pcall(function() btn:SetVisible(visible) end)
    end
end

local function SafeSetText(btn, text)
    if btn and type(btn) == "table" and btn.SetText then
        pcall(function() btn:SetText(text) end)
    end
end

-- ========================================================
-- [[ RE-EXECUTION CLEANUP SYSTEM ]]
-- ========================================================
if _G.LouisConnections then
    for _, conn in pairs(_G.LouisConnections) do
        if conn then pcall(function() conn:Disconnect() end) end
    end
end
_G.LouisConnections = {}

local function SafeConnect(signal, callback)
    local conn = signal:Connect(callback)
    table.insert(_G.LouisConnections, conn)
    return conn
end

if _G.LouisDrawings then
    for _, drawing in pairs(_G.LouisDrawings) do
        pcall(function() drawing:Remove() end)
    end
end
_G.LouisDrawings = {}

pcall(function()
    local successHui, hui = pcall(function() return gethui and gethui() end)
    local parent = (successHui and hui) or game:GetService("CoreGui")
    
    local oldCross = parent:FindFirstChild("LouisHub_FREE_Crosshair")
    if oldCross then oldCross:Destroy() end
    local oldCrossPrem = parent:FindFirstChild("LouisHub_Premium_Crosshair")
    if oldCrossPrem then oldCrossPrem:Destroy() end
end)

pcall(function()
    local oldVisual = workspace:FindFirstChild("LouisHub_RangeVisual")
    if oldVisual then oldVisual:Destroy() end
end)

pcall(function()
    local successHui, hui = pcall(function() return gethui and gethui() end)
    local parent = (successHui and hui) or game:GetService("CoreGui")
    
    local oldHUD = parent:FindFirstChild("LouisHub_FPS_Ping_HUD")
    if oldHUD then oldHUD:Destroy() end
end)

pcall(function()
    local oldLocalVisual = workspace:FindFirstChild("LocalHitboxVisual")
    if oldLocalVisual then oldLocalVisual:Destroy() end
end)

pcall(function()
    local oldGhost = workspace:FindFirstChild("DesyncGhost")
    if oldGhost then oldGhost:Destroy() end
end)

-- Remove old ESP highlights
for _, p in ipairs(Players:GetPlayers()) do
    if p.Character then
        local esp = p.Character:FindFirstChild("LouisESP")
        if esp then pcall(function() esp:Destroy() end) end
    end
end

-- ========================================================
-- [[ TBD GRAPHICS & CORE HELPER FUNCTIONS ]]
-- ========================================================
local function ApplyPotato()
    pcall(function()
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 250
        Lighting.Brightness = 2
        local s = settings()
        s.Rendering.QualityLevel = 1
        s.Physics.AllowSleep = true
    end)
    task_defer(function()
        local function Clean(v)
            if not v:IsA("BasePart") and not v:IsA("MeshPart") then 
                if v:IsA("Decal") or v:IsA("Texture") or v:IsA("Light") then v:Destroy()
                elseif v:IsA("ParticleEmitter") or v:IsA("Trail") then v.Enabled = false end
                return 
            end
            v.Material = Enum.Material.SmoothPlastic
            v.CastShadow = false
            v.Reflectance = 0
            if v:IsA("MeshPart") then v.TextureID = "" end
        end
        local descendants = workspace:GetDescendants()
        for i, v in ipairs(descendants) do 
            pcall(Clean, v) 
            if i % 200 == 0 then 
                task_wait()
            end
        end
    end)
end

-- ADVANCED BOMB CHECKER (STRICT BOMB TOOL & MODEL DETECTION - NO ACC_COSMETIC CLASH)
local function hasBomb(p) 
    if not p or not p.Character then return false end
    local char = p.Character
    
    local bomb = char:FindFirstChild("Bomb")
    if bomb and (bomb:IsA("Tool") or bomb:IsA("Model")) then
        return true
    end
    
    local backpack = p:FindFirstChildOfClass("Backpack")
    if backpack and backpack:FindFirstChild("Bomb") then
        return true
    end
    
    return false
end

-- HIGH-PERFORMANCE TIMER SCANNER
local cachedBombLabel = nil
local lastBombLabelCheck = 0
local function getBombTime()
    local now = tick()
    if cachedBombLabel and cachedBombLabel.Parent and cachedBombLabel.Visible then
        local cleanTxt = cachedBombLabel.Text:match("[%d%.]+")
        if cleanTxt then
            local num = tonumber(cleanTxt)
            if num and num > 0 and num <= 30 then
                return num
            end
        end
    else
        cachedBombLabel = nil
    end
    
    if now - lastBombLabelCheck >= 0.5 then
        lastBombLabelCheck = now
        
        -- Priority Direct Check: Check character for BillboardGuis on the bomb
        local char = LocalPlayer.Character
        if char then
            local bomb = char:FindFirstChild("Bomb")
            if bomb then
                local billboard = bomb:FindFirstChildOfClass("BillboardGui")
                local label = billboard and billboard:FindFirstChildOfClass("TextLabel")
                if label then
                    cachedBombLabel = label
                    local num = tonumber(label.Text:match("[%d%.]+"))
                    if num then return num end
                end
            end
        end
        
        -- Secondary Direct Check: Shallow-scan active screen elements in PlayerGui
        local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if playerGui then
            for _, gui in ipairs(playerGui:GetChildren()) do
                if gui:IsA("ScreenGui") and gui.Enabled then
                    for _, obj in ipairs(gui:GetChildren()) do
                        if obj:IsA("TextLabel") and obj.Visible then
                            local num = tonumber(obj.Text:match("[%d%.]+"))
                            if num and num > 0 and num <= 30 then
                                cachedBombLabel = obj
                                return num
                            end
                        end
                    end
                end
            end
        end
    end
    return nil
end

local function isAlive(p) 
    return p and p.Character and p.Character:FindFirstChild("Humanoid") and p.Character.Humanoid.Health > 0 and p.Character:FindFirstChild("HumanoidRootPart") 
end

local function isTeammate(p)
    if not p or not p.Character then return false end
    if p.Team ~= nil and p.Team == LocalPlayer.Team then return true end
    local success, isTeam = pcall(function()
        for _, v in pairs(p.Character:GetDescendants()) do 
            if v:IsA("Highlight") and (v.FillColor.G > 0.5 or v.OutlineColor.G > 0.5) then return true end 
        end
        return false
    end)
    if success then return isTeam else return false end
end

-- TARGET VALIDATION FILTER WITH BOMB RULES
local function isValidTarget(p, amIHolder)
    if not p or p == LocalPlayer or not isAlive(p) or isTeammate(p) then 
        return false 
    end
    -- If we carry the bomb, do not lock onto targets that also carry the bomb
    if amIHolder and hasBomb(p) then 
        return false 
    end
    return true
end

-- SAFE CHARACTER TO TOUCH BOUNDARY MODIFIER
local function setCharacterCanTouch(state)
    local char = LocalPlayer.Character
    if char then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then
                part.CanTouch = state
            end
        end
    end
end

local function canSeePlayerSticky(p)
    if not p.Character or not LocalPlayer.Character or not LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then return false end
    local char = p.Character; local origin = LocalPlayer.Character.HumanoidRootPart.Position
    local params = RaycastParams.new(); params.FilterDescendantsInstances = {LocalPlayer.Character, Camera}
    params.FilterType = Enum.RaycastFilterType.Exclude
    local partsToCheck = {"Head", "HumanoidRootPart"}
    for _, partName in ipairs(partsToCheck) do
        local part = char:FindFirstChild(partName)
        if part then
            local direction = part.Position - origin
            local success, r = pcall(function() return Workspace:Raycast(origin, direction, params) end)
            if success and (not r or r.Instance:IsDescendantOf(char)) then return true end
        end
    end
    return false
end

local function CreateRangeVisual()
    if RangeVisualPart then pcall(function() RangeVisualPart:Destroy() end) end
    RangeVisualPart = Instance.new("Part")
    RangeVisualPart.Name = "LouisHub_RangeVisual"
    RangeVisualPart.Anchored = true
    RangeVisualPart.CanCollide = false
    RangeVisualPart.CastShadow = false
    RangeVisualPart.Material = Enum.Material.ForceField
    RangeVisualPart.Color = Color3.fromRGB(0, 255, 255)
    RangeVisualPart.Shape = Enum.PartType.Cylinder
    RangeVisualPart.Orientation = Vector3_new(0, 0, 90)
    RangeVisualPart.Transparency = 0.6
    RangeVisualPart.Parent = workspace
end

local function ApplyTrip(state)
    local char = LocalPlayer.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hum or not hrp then return end
    
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanTouch = not state 
        end
    end
    
    if state then
        hum.PlatformStand = true 
        hum:ChangeState(Enum.HumanoidStateType.Physics)
        pcall(function()
            hrp.CFrame = hrp.CFrame * CFrame_Angles(math_rad(45), 0, 0)
        end)
    else
        hum.PlatformStand = false
        hum:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
        hum:ChangeState(Enum.HumanoidStateType.GettingUp)
    end
end

task_spawn(function()
    while true do
        task_wait(0.08)
        if _G.TripEnabled and LocalPlayer.Character then
            local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            local hrp = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if hum and hrp then
                pcall(function()
                    hum.PlatformStand = true
                    hum:ChangeState(Enum.HumanoidStateType.Physics)
                end)
            end
        end
    end
end)

local function ApplyHeadless()
    local char = LocalPlayer.Character
    if not char then return end
    local head = char:FindFirstChild("Head")
    if head then
        head.Transparency = 1
        local face = head:FindFirstChildOfClass("Decal")
        if face then face.Transparency = 1 end
        
        for _, access in ipairs(char:GetChildren()) do
            if access:IsA("Accessory") then
                local handle = access:FindFirstChild("Handle")
                if handle then
                    if handle:FindFirstChildOfClass("SpecialMesh") then
                        local mesh = handle:FindFirstChildOfClass("SpecialMesh")
                        if mesh.MeshType == Enum.MeshType.Head or handle.Name:lower():find("head") or access.Name:lower():find("headless") then
                            handle.Transparency = 1
                        end
                    end
                end
            end
        end
    end
end

local function ApplyKorblox()
    local char = LocalPlayer.Character
    if not char then return end
    
    local rUpper = char:FindFirstChild("RightUpperLeg")
    local rLower = char:FindFirstChild("RightLowerLeg")
    local rFoot = char:FindFirstChild("RightFoot")
    
    if rUpper and rLower and rFoot then
        rUpper.Transparency = 1
        rLower.Transparency = 1
        rFoot.Transparency = 1
        
        if char:FindFirstChild("LocalKorbloxLeg") then
            char.LocalKorbloxLeg:Destroy()
        end
        
        local visualModel = Instance.new("Model", char)
        visualModel.Name = "LocalKorbloxLeg"
        
        local stick = Instance.new("Part", visualModel)
        stick.Name = "StickLeg"
        stick.Size = Vector3_new(0.3, 2.4, 0.3)
        stick.Color = Color3.fromRGB(25, 25, 25)
        stick.Material = Enum.Material.Metal
        stick.CanCollide = false
        stick.Massless = true
        
        local weld = Instance.new("WeldConstraint", stick)
        weld.Part0 = stick
        weld.Part1 = rUpper
        stick.CFrame = rUpper.CFrame * CFrame_new(0, -0.6, 0)
        
        local ring = Instance.new("Part", visualModel)
        ring.Name = "GlowRing"
        ring.Size = Vector3_new(0.5, 0.1, 0.5)
        ring.Color = Color3.fromRGB(0, 150, 255)
        ring.Material = Enum.Material.Neon
        ring.CanCollide = false
        ring.Massless = true
        
        local weld2 = Instance.new("WeldConstraint", ring)
        weld2.Part0 = ring
        weld2.Part1 = rLower
        ring.CFrame = rLower.CFrame * CFrame_new(0, -0.5, 0)
    else
        local rLeg = char:FindFirstChild("Right Leg")
        if rLeg then
            rLeg.Transparency = 1
            if char:FindFirstChild("LocalKorbloxLeg") then
                char.LocalKorbloxLeg:Destroy()
            end
            
            local visualModel = Instance.new("Model", char)
            visualModel.Name = "LocalKorbloxLeg"
            
            local stick = Instance.new("Part", visualModel)
            stick.Size = Vector3_new(0.4, 2, 0.4)
            stick.Color = Color3.fromRGB(25, 25, 25)
            stick.Material = Enum.Material.Metal
            stick.CanCollide = false
            stick.Massless = true
            
            local weld = Instance.new("WeldConstraint", stick)
            weld.Part0 = stick
            weld.Part1 = rLeg
            stick.CFrame = rLeg.CFrame
        end
    end
end

local function ApplyRandomAvatar()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    
    local presetIds = {1, 150, 261, 187514, 10000, 1610487}
    local selectedId = presetIds[math.random(1, #presetIds)]
    task_spawn(function()
        local success, desc = pcall(function()
            return Players:GetHumanoidDescriptionFromUserId(selectedId)
        end)
        
        if success and desc then
            local applySuccess, err = pcall(function()
                hum:ApplyDescription(desc)
            end)
            if applySuccess then
                Library:Notify("Avatar Changer", "Random client-side avatar loaded successfully!", 2)
                return
            end
        end
        
        pcall(function()
            local shirts = {"rbxassetid://121925345", "rbxassetid://607785314", "rbxassetid://144076387"}
            local pants = {"rbxassetid://122304648", "rbxassetid://607785731", "rbxassetid://144076760"}
            
            local shirt = char:FindFirstChildOfClass("Shirt") or Instance.new("Shirt", char)
            shirt.ShirtTemplate = shirts[math.random(1, #shirts)]
            
            local pant = char:FindFirstChildOfClass("Pants") or Instance.new("Pants", char)
            pant.PantsTemplate = pants[math.random(1, #pants)]
            
            local head = char:FindFirstChild("Head")
            local face = head and head:FindFirstChildOfClass("Decal")
            if face then
                face.Texture = "rbxassetid://143890332"
            end
        end)
        Library:Notify("Avatar Changer", "Random client-side avatar applied successfully (Fallback Mode).", 2)
    end)
end

-- ========================================================================
-- [[ OPTIMIZED HITBOX & OWN CHARACTER RANGE AREA VISUALIZER ENGINE ]]
-- ========================================================================
cleanHitboxes = function()
    if LocalHitboxPart then
        pcall(function() LocalHitboxPart:Destroy() end)
        LocalHitboxPart = nil
    end
end

local lastHitboxUpdate = 0
updatePlayersHitboxes = function()
    local ourChar = LocalPlayer.Character
    local ourHRP = ourChar and ourChar:FindFirstChild("HumanoidRootPart")
    local amIHolder = hasBomb(LocalPlayer)
    
    if not _G.LocalHitboxEnabled or not ourHRP then
        cleanHitboxes()
    else
        -- 1. INSTANT FRAME-BY-FRAME HITBOX TELEPORT PASS ENGINE
        if amIHolder and not isTweening then
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer and isAlive(player) and not isTeammate(player) and not hasBomb(player) then
                    local opponentHRP = player.Character:FindFirstChild("HumanoidRootPart")
                    if opponentHRP then
                        local distance = (ourHRP.Position - opponentHRP.Position).Magnitude
                        if distance <= _G.LocalHitboxSize then
                            isTweening = true
                            local startCFrame = ourHRP.CFrame
                            
                            task_spawn(function()
                                local success, err = pcall(function()
                                    ourHRP.CFrame = opponentHRP.CFrame * CFrame_new(0, 0, 0.8)
                                    task_wait(_G.HitboxTeleportDelay)
                                    ourHRP.CFrame = startCFrame
                                    task_wait(0.12)
                                end)
                                isTweening = false
                            end)
                            break
                        end
                    end
                end
            end
        end

        -- 2. HIGHLY VISIBLE NEON GLOWING LOCAL RANGE BOUNDS
        local now = tick()
        if (now - lastHitboxUpdate >= 0.08) then
            lastHitboxUpdate = now
            if _G.HitboxVisualEnabled then
                local shape = _G.HitboxShape or "Cylinder"
                local neededClassName = (shape == "Wedge") and "WedgePart" or "Part"
                
                if not LocalHitboxPart or LocalHitboxPart.ClassName ~= neededClassName or LocalHitboxPart.Parent == nil then
                    if LocalHitboxPart then pcall(function() LocalHitboxPart:Destroy() end) end
                    
                    LocalHitboxPart = Instance.new(neededClassName)
                    LocalHitboxPart.Name = "LocalHitboxVisual"
                    LocalHitboxPart.Anchored = true
                    LocalHitboxPart.CanCollide = false
                    LocalHitboxPart.CastShadow = false
                    LocalHitboxPart.Material = Enum.Material.Neon 
                    LocalHitboxPart.Color = Color3.fromRGB(255, 0, 100) 
                    LocalHitboxPart.Transparency = 0.3 
                    LocalHitboxPart.Parent = workspace
                end
                
                if shape == "Cylinder" then
                    LocalHitboxPart.Shape = Enum.PartType.Cylinder
                    LocalHitboxPart.Size = Vector3_new(0.2, _G.LocalHitboxSize * 2, _G.LocalHitboxSize * 2)
                    LocalHitboxPart.CFrame = CFrame_new(ourHRP.Position - Vector3_new(0, 2.8, 0)) * CFrame_Angles(0, 0, math_rad(90))
                elseif shape == "Sphere" then
                    LocalHitboxPart.Shape = Enum.PartType.Ball
                    LocalHitboxPart.Size = Vector3_new(_G.LocalHitboxSize * 2, _G.LocalHitboxSize * 2, _G.LocalHitboxSize * 2)
                    LocalHitboxPart.CFrame = CFrame_new(ourHRP.Position)
                elseif shape == "Block" then
                    LocalHitboxPart.Shape = Enum.PartType.Block
                    LocalHitboxPart.Size = Vector3_new(_G.LocalHitboxSize * 2, _G.LocalHitboxSize * 2, _G.LocalHitboxSize * 2)
                    LocalHitboxPart.CFrame = CFrame_new(ourHRP.Position)
                elseif shape == "Wedge" then
                    LocalHitboxPart.Size = Vector3_new(0.2, _G.LocalHitboxSize * 2, _G.LocalHitboxSize * 2)
                    LocalHitboxPart.CFrame = CFrame_new(ourHRP.Position - Vector3_new(0, 1.5, 0))
                end
                
                LocalHitboxPart.Visible = true
            else
                cleanHitboxes()
            end
        end
    end
end

local HitboxRenderConnection = RunService.PreSimulation:Connect(function()
    if _G.LocalHitboxEnabled then
        pcall(updatePlayersHitboxes)
    end
end)
table.insert(_G.LouisConnections, HitboxRenderConnection)

-- ========================================================
-- [[ LIGHTWEIGHT PLAYERS ESP ENGINE ]]
-- ========================================================
local highlights = {}
local function updateESP()
    if not _G.ESPEnabled then
        for player, highlight in pairs(highlights) do
            pcall(function() highlight:Destroy() end)
        end
        table.clear(highlights)
        return
    end
    
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and isAlive(player) then
            local char = player.Character
            if char then
                local highlight = highlights[player] or char:FindFirstChild("LouisESP")
                if not highlight then
                    highlight = Instance.new("Highlight")
                    highlight.Name = "LouisESP"
                    highlight.FillColor = Color3.fromRGB(255, 0, 0)
                    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
                    highlight.FillTransparency = 0.5
                    highlight.OutlineTransparency = 0
                    highlight.Parent = char
                    highlights[player] = highlight
                end
                if hasBomb(player) then
                    highlight.FillColor = Color3.fromRGB(255, 0, 0) 
                elseif isTeammate(player) then
                    highlight.FillColor = Color3.fromRGB(0, 255, 0) 
                else
                    highlight.FillColor = Color3.fromRGB(0, 150, 255) 
                end
            end
        end
    end
    
    for player, highlight in pairs(highlights) do
        if not player.Parent or not isAlive(player) then
            pcall(function() highlight:Destroy() end)
            highlights[player] = nil
        end
    end
end

local ESPConnection = RunService.Heartbeat:Connect(function()
    pcall(updateESP)
end)
table.insert(_G.LouisConnections, ESPConnection)

-- ========================================================
-- [[ GHOST & PHYSICS DESYNC HELPERS ]]
-- ========================================================
local function getPing()
    local success, result = pcall(function()
        return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
    end)
    if success then return result else return 100 end
end

local function updateDesyncGhost(cframe)
    if not _G.DesyncVisualEnabled then
        if GhostModel then GhostModel:Destroy(); GhostModel = nil end
        return
    end
    
    local char = LocalPlayer.Character
    if not char then return end
    
    if not GhostModel or GhostModel.Parent ~= workspace then
        if GhostModel then GhostModel:Destroy() end
        
        local successClone = pcall(function()
            char.Archivable = true
            GhostModel = char:Clone()
            char.Archivable = false
        end)
        
        if successClone and GhostModel then
            GhostModel.Name = "DesyncGhost"
            for _, v in ipairs(GhostModel:GetDescendants()) do
                if v:IsA("LocalScript") or v:IsA("Script") or v:IsA("Animator") or v:IsA("Humanoid") then
                    v:Destroy()
                elseif v:IsA("BasePart") then
                    v.Anchored = true
                    v.CanCollide = false
                    v.CanTouch = false
                    v.CanQuery = false
                    v.Material = Enum.Material.Neon 
                    v.Color = Color3.fromRGB(0, 255, 255) 
                    v.Transparency = 0.3 
                elseif v:IsA("Decal") then
                    v:Destroy()
                end
            end
        else
            GhostModel = Instance.new("Part")
            GhostModel.Name = "DesyncGhost"
            GhostModel.Size = Vector3_new(2, 5, 2)
            GhostModel.Anchored = true
            GhostModel.CanCollide = false
            GhostModel.CanTouch = false
            GhostModel.CanQuery = false
            GhostModel.Color = Color3.fromRGB(0, 255, 255)
            GhostModel.Material = Enum.Material.Neon
            GhostModel.Transparency = 0.6
        end
        GhostModel.Parent = workspace
    end
    
    if GhostModel:IsA("Part") then
        GhostModel.CFrame = cframe
    else
        local ghostRoot = GhostModel:FindFirstChild("HumanoidRootPart")
        if ghostRoot then
            ghostRoot.CFrame = cframe
            for _, limb in ipairs(GhostModel:GetChildren()) do
                if limb:IsA("BasePart") and limb.Name ~= "HumanoidRootPart" then
                    local realLimb = char:FindFirstChild(limb.Name)
                    if realLimb then
                        limb.CFrame = cframe * (char.HumanoidRootPart.CFrame:ToObjectSpace(realLimb.CFrame))
                    end
                end
            end
        end
    end
end

local DesyncPreConnection = RunService.PreSimulation:Connect(function()
    local char = LocalPlayer.Character
    if char then
        if _G.DesyncImmunityEnabled and _G.DesyncImmunityActive then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") and part.CanTouch then
                    part.CanTouch = false
                end
            end
        else
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") and not part.CanTouch then
                    part.CanTouch = true
                end
            end
        end
    end
end)
table.insert(_G.LouisConnections, DesyncPreConnection)


-- ========================================================
-- [[ MOVEMENT UTILITIES & PASS WORKAROUND DEFINITIONS ]]
-- ========================================================

local function teleportTween(targetPart)
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp and targetPart then
        isTweening = true
        local tweenInfo = TweenInfo.new(0.5, Enum.EasingStyle.Linear)
        local tween = TweenService:Create(hrp, tweenInfo, {CFrame = targetPart.CFrame})
        tween:Play()
        tween.Completed:Connect(function()
            isTweening = false
        end)
    end
end

triggerManualPass = function()
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    
    local rootPos = root.Position
    local bestTarget = nil
    local minDist = math_huge
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and isAlive(p) and not isTeammate(p) and not hasBomb(p) then
            local d = (rootPos - p.Character.HumanoidRootPart.Position).Magnitude
            if d < minDist then
                minDist = d
                bestTarget = p
            end
        end
    end
    if bestTarget then
        teleportTween(bestTarget.Character.HumanoidRootPart)
    else
        Library:Notify("Manual Pass", "No valid player found to pass the bomb!", 2)
    end
end


-- ========================================================
-- [[ AUTOMATIC DEFERRED BUTTON INITIALIZATION ENGINE (PROXY) ]]
-- ========================================================
local deferredButtons = {}
local realCreateButton = Library.CreateExternalButton

Library.CreateExternalButton = function(self, name, text, position, callback)
    local proxy = {
        _visible = false,
        _text = text,
        _size = nil,
        _dragLocked = nil,
        Instance = nil
    }
    
    function proxy:SetVisible(visible)
        self._visible = visible
        if self.Instance and self.Instance.SetVisible then
            pcall(function() self.Instance:SetVisible(visible) end)
        end
    end
    
    function proxy:SetText(txt)
        self._text = txt
        if self.Instance and self.Instance.SetText then
            pcall(function() self.Instance:SetText(txt) end)
        end
    end
    
    function proxy:SetSize(size)
        self._size = size
        if self.Instance and self.Instance.SetSize then
            pcall(function() self.Instance:SetSize(size) end)
        end
    end
    
    function proxy:SetDragLock(locked)
        self._dragLocked = locked
        if self.Instance and self.Instance.SetDragLock then
            pcall(function() self.Instance:SetDragLock(locked) end)
        end
    end
    
    table.insert(deferredButtons, {
        proxy = proxy,
        name = name,
        text = text,
        pos = position,
        cb = callback
    })
    
    return proxy
end


-- ========================================================
-- [[ FREE EXTERNAL BUTTONS CONFIGURATION ]]
-- ========================================================

_G.ExtFollowBtn = Library:CreateExternalButton("Follow", "AUTO FOLLOW", UDim2.new(0.5, -235, 0.8, 0), function()
    if not _G.FollowEnabled then return end
    _G.FollowActive = not _G.FollowActive
    if _G.FollowActive then
        SafeSetText(_G.ExtFollowBtn, "FOLLOWING")
    else
        SafeSetText(_G.ExtFollowBtn, "AUTO FOLLOW")
    end
end)
RegisterExternalButton(_G.ExtFollowBtn)

_G.ExtFreezeBtn = Library:CreateExternalButton("Freeze", "FREEZE", UDim2.new(0.5, -155, 0.8, 0), function()
    if isFreezing then
        stopFreeze()
    else
        startFreeze()
    end
end)
RegisterExternalButton(_G.ExtFreezeBtn)

_G.ExtFlickBtn = Library:CreateExternalButton("Flick", "FLICK", UDim2.new(0.5, -75, 0.8, 0), function()
    _G.FlickActive = not _G.FlickActive
    if _G.FlickActive then
        SafeSetText(_G.ExtFlickBtn, "FLICKING")
    else
        SafeSetText(_G.ExtFlickBtn, "FLICK")
    end
end)
RegisterExternalButton(_G.ExtFlickBtn)

_G.ExtHoldBtn = Library:CreateExternalButton("Hold", "HOLD BOMB", UDim2.new(0.5, 5, 0.8, 0), function()
    _G.AutoHoldActive = not _G.AutoHoldActive
    if _G.AutoHoldActive then
        SafeSetText(_G.ExtHoldBtn, "HOLDING")
    else
        SafeSetText(_G.ExtHoldBtn, "HOLD BOMB")
    end
end)
RegisterExternalButton(_G.ExtHoldBtn)

_G.ExtPassBtn = Library:CreateExternalButton("Pass", "PASS BOMB", UDim2.new(0.5, 85, 0.8, 0), function()
    triggerManualPass()
end)
RegisterExternalButton(_G.ExtPassBtn)

_G.ExtAutoWalkBtn = Library:CreateExternalButton("AutoWalk", "AUTO WALK", UDim2.new(0.5, 165, 0.8, 0), function()
    _G.AutoWalkActive = not _G.AutoWalkActive
    if _G.AutoWalkActive then
        SafeSetText(_G.ExtAutoWalkBtn, "WALKING")
    else
        SafeSetText(_G.ExtAutoWalkBtn, "AUTO WALK")
    end
end)
RegisterExternalButton(_G.ExtAutoWalkBtn)

_G.ExtRangeChaseBtn = Library:CreateExternalButton("RangeChase", "RANGE CHASE", UDim2.new(0.5, -235, 0.72, 0), function()
    _G.RangeChaseEnabled = not _G.RangeChaseEnabled
    if _G.RangeChaseEnabled then
        SafeSetText(_G.ExtRangeChaseBtn, "CHASING")
    else
        SafeSetText(_G.ExtRangeChaseBtn, "RANGE CHASE")
    end
end)
RegisterExternalButton(_G.ExtRangeChaseBtn)

_G.ExtTripBtn = Library:CreateExternalButton("TripFall", "TRIP FALL", UDim2.new(0.5, -155, 0.72, 0), function()
    _G.TripEnabled = not _G.TripEnabled
    ApplyTrip(_G.TripEnabled)
    if _G.TripEnabled then
        SafeSetText(_G.ExtTripBtn, "TRIPPED")
    else
        SafeSetText(_G.ExtTripBtn, "TRIP FALL")
    end
end)
RegisterExternalButton(_G.ExtTripBtn)

-- LOCKED WALLHOP FLOATING BUTTONS IN FREE VERSION
_G.ExtWHNormalBtn = Library:CreateExternalButton("WHNormal", "wh_normal", UDim2.new(0.5, -75, 0.72, 0), function()
    NotifyPremium()
end)
RegisterExternalButton(_G.ExtWHNormalBtn)

_G.ExtWHInstantBtn = Library:CreateExternalButton("WHInstant", "wh_instant", UDim2.new(0.5, 5, 0.72, 0), function()
    NotifyPremium()
end)
RegisterExternalButton(_G.ExtWHInstantBtn)

_G.ExtWHUltraBtn = Library:CreateExternalButton("WHUltra", "wh_ultra", UDim2.new(0.5, 85, 0.72, 0), function()
    NotifyPremium()
end)
RegisterExternalButton(_G.ExtWHUltraBtn)

_G.ExtDesyncImmunityBtn = Library:CreateExternalButton("DesyncImmunity", "DESYNC SHIELD", UDim2.new(0.5, 165, 0.72, 0), function()
    if ToggleFeature then ToggleFeature("DesyncImmunity") end
end)
RegisterExternalButton(_G.ExtDesyncImmunityBtn)


applyFreeze = function(state)
    local char = LocalPlayer.Character
    if not char then return end
    
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            part.Anchored = state
        end
    end
    
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.PlatformStand = state
    end
end

stopFreeze = function()
    if not isFreezing then return end
    isFreezing = false
    applyFreeze(false)
    SafeSetText(_G.ExtFreezeBtn, "FREEZE")
end

startFreeze = function()
    if isFreezing then return end
    isFreezing = true
    applyFreeze(true)
    SafeSetText(_G.ExtFreezeBtn, "FROZEN")
end


-- ========================================================
-- [[ PASSIVE CUSTOM CROSSHAIR MOUSE BYPASS ENGINE (SAFE VERSION) ]]
-- ========================================================
local TRANSPARENT_ICON = "rbxassetid://0"

SafeConnect(RunService.PostSimulation, function()
    if _G.CrosshairSettings.Enabled and _G.CrosshairSettings.HideDefaultCursor then
        if Mouse.Icon ~= TRANSPARENT_ICON then
            pcall(function()
                Mouse.Icon = TRANSPARENT_ICON
            end)
        end
    else
        if Mouse.Icon == TRANSPARENT_ICON then
            pcall(function()
                Mouse.Icon = ""
            end)
        end
    end
end)

-- ========================================================
-- [[ MOVEMENT & TBD AUTOMATIONS PHYSICS ENGINE ]]
-- ========================================================
local function performWallhop(visualStyle)
    -- Locked in Free Edition
end

-- WALLHOP EXTERNAL BUTTONS VISIBILITY SYNCHRONIZATION ENGINE
updateWallhopButtonsSync = function()
    SafeSetVisible(_G.ExtWHNormalBtn, true)
    SafeSetVisible(_G.ExtWHInstantBtn, true)
    SafeSetVisible(_G.ExtWHUltraBtn, true)
    
    SafeSetText(_G.ExtWHNormalBtn, "wh_normal")
    SafeSetText(_G.ExtWHInstantBtn, "wh_instant")
    SafeSetText(_G.ExtWHUltraBtn, "wh_ultra")
end

-- PRIMARY GAMEPLAY CORE LOOP
SafeConnect(RunService.Heartbeat, LPH_NO_VIRTUALIZE(function(dt)
    if not LocalPlayer.Character or not LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then return end
    local root = LocalPlayer.Character.HumanoidRootPart
    local hum = LocalPlayer.Character.Humanoid
    
    -- LOCALIZATION FOR COMPILER VM OPTIMIZATIONS
    local amIHolder = hasBomb(LocalPlayer)
    local fovEnabled = _G.FOVEnabled
    local fovValue = _G.FOVValue
    local rangeChaseEnabled = _G.RangeChaseEnabled
    local rangeChaseValue = _G.RangeChaseValue
    local autoWalkActive = _G.AutoWalkActive
    local followTypeMode = _G.FollowTypeMode
    local autoPassEnabled = _G.AutoPassEnabled
    local passTargetMode = _G.PassTargetMode
    local passMaxDistance = _G.PassMaxDistance
    local followEnabled = _G.FollowEnabled
    local followActive = _G.FollowActive 
    local predictEnabled = _G.PredictEnabled
    local autoHoldActive = _G.AutoHoldActive
    local flickActive = _G.FlickActive
    local wallhopEnabled = _G.WallhopEnabled
    local wallhopActive = _G.WallhopActive
    -- Target selection parameters
    local hijackEnabled = _G.HijackEnabled
    local hijackDistance = _G.HijackDistance
    
    if hum and hum.FloorMaterial ~= Enum.Material.Air then
        _G.CurrentJumpCount = 0
    end

    if fovEnabled and Camera.FieldOfView ~= fovValue then
        Camera.FieldOfView = fovValue
    end

    -- TPWALK ENGINE (100% OBFUSCATION-SAFE DECONSTRUCTED MATRIX POSITION DISPLACEMENT)
    if _G.TPWalkEnabled and hum and hum.MoveDirection.Magnitude > 0 then
        local tpSpeed = _G.TPWalkSpeed or 16
        local cf = root.CFrame
        local offset = hum.MoveDirection * (tpSpeed * dt)
        local _, _, _, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf:GetComponents()
        root.CFrame = CFrame_new(cf.X + offset.X, cf.Y + offset.Y, cf.Z + offset.Z, r00, r01, r02, r10, r11, r12, r20, r21, r22)
    end

    -- RECORD CFRAME POSITION FOR GHOST DESYNC TRACKING
    if _G.DesyncVisualEnabled then
        table.insert(CFrameHistory, {Time = tick(), CFrame = root.CFrame})
        while #CFrameHistory > 0 and tick() - CFrameHistory[1].Time > 2 do
            table.remove(CFrameHistory, 1)
        end
        
        local currentPing = getPing()
        local latencyDelay = math_clamp(currentPing / 1000, 0.03, 1.5)
        local ghostCFrame = root.CFrame
        for i = #CFrameHistory, 1, -1 do
            if tick() - CFrameHistory[i].Time >= latencyDelay then
                ghostCFrame = CFrameHistory[i].CFrame
                break
            end
        end
        updateDesyncGhost(ghostCFrame)
    else
        if GhostModel then GhostModel:Destroy(); GhostModel = nil end
    end

    -- ENFORCE CANTOUCH RULES DYNAMICALLY UNDER DESYNC ACTIVE
    if _G.DesyncImmunityEnabled and _G.DesyncImmunityActive then
        setCharacterCanTouch(false)
    end

    -- VISUAL RANGE RING UPDATER
    if rangeChaseEnabled then
        if not RangeVisualPart or RangeVisualPart.Parent == nil then
            CreateRangeVisual()
        end
        if RangeVisualPart then
            RangeVisualPart.Size = Vector3_new(0.2, rangeChaseValue * 2, rangeChaseValue * 2)
            local groundPosition = root.Position - Vector3_new(0, 2.8, 0)
            RangeVisualPart.CFrame = CFrame_new(groundPosition) * CFrame_Angles(0, 0, math_rad(90))
        end
    else
        if RangeVisualPart then
            pcall(function() RangeVisualPart:Destroy() end)
            RangeVisualPart = nil
        end
    end

    if hum.FloorMaterial == Enum.Material.Air and root.Velocity.Magnitude > 100 then 
        root.Velocity = root.Velocity.Unit * 100 
    end
    if amIHolder then bombTimer = bombTimer + dt else bombTimer = 0 end

    isSticking = false

    if tick() - lastRaycastCheck >= raycastInterval then
        if lockedTarget then isVisibleCached = canSeePlayerSticky(lockedTarget) end
        lastRaycastCheck = tick()
    end

    -- DETECT BOMB ACQUISITION CHANGES
    if not lastHadBomb and amIHolder then
        retreatTimer = 0
        local minDist = math_huge
        local bestTarget = nil
        -- Scan the closest valid target that does not hold a bomb
        for _, p in ipairs(Players:GetPlayers()) do
            if isValidTarget(p, true) then
                local d = (root.Position - p.Character.HumanoidRootPart.Position).Magnitude
                if d < minDist then 
                    minDist = d
                    bestTarget = p 
                end
            end
        end
        if bestTarget then 
            lockedTarget = bestTarget
            targetMemory = 2 
        end 
    end

    -- Clear lock if opponent gets a bomb, dies, or disconnects
    if lockedTarget and not isValidTarget(lockedTarget, amIHolder) then 
        lockedTarget = nil 
    end
    
    -- RESTORED STANDARD LINE OF SIGHT TIMEOUT ENGINE
    if isVisibleCached then 
        targetMemory = 1.2 
    elseif targetMemory > 0 then 
        targetMemory = targetMemory - dt 
    end

    if tick() - lastTargetSearch >= searchInterval then
        local pList = Players:GetPlayers()
        local minDist = math_huge; local best = nil; local closestDist = math_huge; local closestPlayer = nil
        
        if rangeChaseEnabled then
            for _, p in pairs(pList) do
                if isValidTarget(p, amIHolder) then
                    local d = (root.Position - p.Character.HumanoidRootPart.Position).Magnitude
                    if d <= rangeChaseValue and d < minDist then
                        minDist = d
                        best = p
                    end
                end
            end
            lockedTarget = best
        else
            for _, p in pairs(pList) do
                if isValidTarget(p, amIHolder) then
                    local d = (root.Position - p.Character.HumanoidRootPart.Position).Magnitude
                    if d < closestDist then 
                        closestDist = d
                        closestPlayer = p 
                    end
                    
                    if d < minDist then
                        if canSeePlayerSticky(p) then 
                            minDist = d
                            best = p 
                        end
                    end
                end
            end
            
            -- STICKY TARGETING WITH HIJACK LOCK CONSTRAINTS
            if lockedTarget and isValidTarget(lockedTarget, amIHolder) and (targetMemory > 0 or isVisibleCached) then
                if isVisibleCached then
                    targetMemory = 1.2
                end
                
                -- Check if Target Hijacking forces an immediate lock transition
                if hijackEnabled and closestPlayer and closestPlayer ~= lockedTarget then
                    if closestDist <= hijackDistance then
                        lockedTarget = closestPlayer
                        targetMemory = 1.2
                    end
                end
            else
                -- Find new target as lock was dropped or target became invalid
                if hijackEnabled and closestPlayer and closestDist <= hijackDistance then
                    lockedTarget = closestPlayer
                    targetMemory = 1.2
                elseif best then
                    lockedTarget = best
                    targetMemory = 1.2
                else
                    lockedTarget = nil
                end
            end
        end
        lastTargetSearch = tick()
    end

    if lastHadBomb and not amIHolder then 
        hum.WalkSpeed = 16
        retreatTimer = _G.HJEnabled and 3.8 or 2.5
        if _G.HJEnabled then task_spawn(function() hum:ChangeState(3); task_wait(0.4); hum:ChangeState(3) end) end
        if autoWalkActive then
            autoWalkRetreatTimer = 2.5
        end
    end

    -- AUTOMATIC BOMB PASSING
    if autoPassEnabled and amIHolder and not isTweening then
        local rootPos = root.Position
        local bestTarget = nil
        local minDist = math_huge
        for _, p in pairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and isAlive(p) and not isTeammate(p) and not hasBomb(p) then
                local d = (rootPos - p.Character.HumanoidRootPart.Position).Magnitude
                if d <= passMaxDistance and d < minDist then
                    minDist = d
                    bestTarget = p
                end
            end
        end
        if bestTarget then
            teleportTween(bestTarget.Character.HumanoidRootPart)
        end
    end

    -- WALK & CHASE AUTOMATIONS (OPTIMIZED WITH RAYCAST THROTTLING)
    if rangeChaseEnabled then
        if lockedTarget and isAlive(lockedTarget) then
            local tRoot = lockedTarget.Character.HumanoidRootPart
            local targetPos = tRoot.Position
            hum:MoveTo(targetPos)
        end
    elseif autoWalkActive then
        local params = RaycastParams.new()
        params.FilterDescendantsInstances = {LocalPlayer.Character, Camera}
        params.FilterType = Enum.RaycastFilterType.Exclude

        if amIHolder then
            if lockedTarget and isAlive(lockedTarget) then
                local tRoot = lockedTarget.Character.HumanoidRootPart; local dist = (root.Position - tRoot.Position).Magnitude
                if dist <= 12 then hum.WalkSpeed = 25 else hum.WalkSpeed = 16 end
                
                local targetPos = tRoot.Position
                local speed = 25
                
                local now = tick()
                if now - lastAutoWalkRaycast >= 0.12 or currentMoveDir == nil then
                    lastAutoWalkRaycast = now
                    local moveDir = (targetPos - root.Position).Unit
                    local rayOrigin = root.Position + Vector3_new(0, -1.2, 0)
                    local raycastResult = Workspace:Raycast(rayOrigin, moveDir * 6, params)
                    if raycastResult and raycastResult.Instance.CanCollide then
                        local angles = {30, -30, 60, -60, 90, -90, 120, -120}
                        for _, angle in ipairs(angles) do
                            local worldAltDir = (CFrame_lookAt(root.Position, targetPos) * CFrame_Angles(0, math_rad(angle), 0)).LookVector
                            local altRay = Workspace:Raycast(rayOrigin, worldAltDir * 6, params)
                            if not altRay or not altRay.Instance.CanCollide then
                                moveDir = worldAltDir
                                break
                            end
                        end
                    end
                    currentMoveDir = moveDir
                end
                
                local nextPos = root.Position + (currentMoveDir * speed * dt)
                local targetY = root.Position.Y
                
                if hum.FloorMaterial ~= Enum.Material.Air then
                    local groundRay = Workspace:Raycast(nextPos + Vector3_new(0, 5, 0), Vector3_new(0, -12, 0), params)
                    if groundRay then
                        targetY = groundRay.Position.Y + 3.0
                    end
                else
                    targetY = root.Position.Y + (root.AssemblyLinearVelocity.Y * dt)
                end
                
                root.CFrame = CFrame_new(Vector3_new(nextPos.X, targetY, nextPos.Z), Vector3_new(targetPos.X, targetY, targetPos.Z))
                hum:Move(Vector3_new(0, 0, 0))
            else
                hum.WalkSpeed = 16
            end
        else
            if followTypeMode == "Follow Only" then
                if lockedTarget and isAlive(lockedTarget) then
                    local tRoot = lockedTarget.Character.HumanoidRootPart
                    hum:MoveTo(tRoot.Position)
                else
                    hum:Move(Vector3_new(0, 0, 0))
                end
            else 
                local bombHolder = nil
                for _, p in pairs(Players:GetPlayers()) do
                    if p ~= LocalPlayer and isAlive(p) and hasBomb(p) then
                        bombHolder = p
                        break
                    end
                end
                
                if bombHolder then
                    local targetPos = bombHolder.Character.HumanoidRootPart.Position
                    local speed = _G.AutoWalkRetreatSpeed or 22
                    
                    local now = tick()
                    if now - lastAutoWalkRaycast >= 0.12 or currentMoveDir == nil then
                        lastAutoWalkRaycast = now
                        local moveDir = (root.Position - targetPos).Unit
                        local rayOrigin = root.Position + Vector3_new(0, -1.2, 0)
                        local raycastResult = Workspace:Raycast(rayOrigin, moveDir * 6, params)
                        if raycastResult and raycastResult.Instance.CanCollide then
                            local angles = {30, -30, 60, -60, 90, -90, 120, -120}
                            for _, angle in ipairs(angles) do
                                local worldAltDir = (CFrame_lookAt(root.Position, root.Position + moveDir) * CFrame_Angles(0, math_rad(angle), 0)).LookVector
                                local altRay = Workspace:Raycast(rayOrigin, worldAltDir * 6, params)
                                if not altRay or not altRay.Instance.CanCollide then
                                    moveDir = worldAltDir
                                    break
                                end
                            end
                        end
                        currentMoveDir = moveDir
                    end
                    
                    local nextPos = root.Position + (currentMoveDir * speed * dt)
                    local targetY = root.Position.Y
                    
                    if hum.FloorMaterial ~= Enum.Material.Air then
                        local groundRay = Workspace:Raycast(nextPos + Vector3_new(0, 5, 0), Vector3_new(0, -12, 0), params)
                        if groundRay then
                            targetY = groundRay.Position.Y + 3.0
                        end
                    else
                        targetY = root.Position.Y + (root.AssemblyLinearVelocity.Y * dt)
                    end
                    
                    root.CFrame = CFrame_new(Vector3_new(nextPos.X, targetY, nextPos.Z), Vector3_new(targetPos.X, targetY, targetPos.Z))
                    hum:Move(Vector3_new(0, 0, 0))
                else
                    if lockedTarget and isAlive(lockedTarget) then
                        local tRoot = lockedTarget.Character.HumanoidRootPart
                        hum:MoveTo(root.Position + (root.Position - tRoot.Position).Unit * 22)
                    end
                end
            end
        end
    else
        if lockedTarget and isAlive(lockedTarget) then
            local tRoot = lockedTarget.Character.HumanoidRootPart; local dist = (root.Position - tRoot.Position).Magnitude
            if amIHolder and dist <= 12 then hum.WalkSpeed = 25 else hum.WalkSpeed = 16 end
            
            local shouldFollow = (followEnabled and followActive) or autoHoldActive
            local targetPos = predictEnabled and (tRoot.Position + (tRoot.Velocity * 0.13)) or tRoot.Position
            
            if shouldFollow then
                if followTypeMode == "Follow Only" then
                    hum:MoveTo(targetPos)
                else 
                    if retreatTimer <= 0 then 
                        hum:MoveTo(targetPos) 
                    else
                        retreatTimer = retreatTimer - dt
                        hum:MoveTo(root.Position + (root.Position - tRoot.Position).Unit * 22)
                    end
                end
            elseif lastShouldFollow then
                hum:Move(Vector3_new(0, 0, 0))
            end
            lastShouldFollow = shouldFollow
        else 
            hum.WalkSpeed = 16 
            if lastShouldFollow then
                hum:Move(Vector3_new(0, 0, 0))
                lastShouldFollow = false
            end
        end
    end

    -- INTEGRATED FLICK SYSTEM (DAPAT DIATUR KAMERA ATAU KARAKTER SAJA)
    if flickActive and amIHolder and isAlive(lockedTarget) and (root.Position - lockedTarget.Character.HumanoidRootPart.Position).Magnitude <= 4 then
        local flickMode = _G.FlickTargetMode or "Camera Only"
        
        -- Flick pada Kamera
        if flickMode == "Camera Only" or flickMode == "Both" then
            local str = _G.FlickStrength or 45
            Camera.CFrame = Camera.CFrame * CFrame_Angles(math_rad(math_random(-str/2, str/2)), math_rad(math_random(-str, str)), 0)
        end
        
        -- Flick pada Karakter
        if flickMode == "Character Only" or flickMode == "Both" then
            local charStr = _G.CharFlickStrength or 45
            root.CFrame = root.CFrame * CFrame_Angles(0, math_rad(math_random(-charStr, charStr)), 0)
        end
    end

    -- COMBINED FACING ENGINE (AUTO HOLD BOMB - STRICT HORIZONTAL LOCK)
    local needsFacing = false
    local lookDir = nil

    if isAlive(lockedTarget) then
        local targetPos = lockedTarget.Character.HumanoidRootPart.Position
        -- Force the Y coordinate to be exactly matching our character root to eliminate vertical tilting
        local flatTargetPos = Vector3_new(targetPos.X, root.Position.Y, targetPos.Z)
        
        if _G.CamlockEnabled and _G.CamlockActive then
            needsFacing = true
            if amIHolder then
                lookDir = flatTargetPos
            else
                lookDir = root.Position + (root.Position - flatTargetPos).Unit
            end
        elseif autoHoldActive and amIHolder then
            needsFacing = true
            local remaining = getBombTime()
            if remaining and remaining <= 1.05 then
                lookDir = flatTargetPos
            else
                lookDir = root.Position + (root.Position - flatTargetPos).Unit
            end
        end
    end

    if needsFacing and lookDir then
        hum.AutoRotate = false
        root.CFrame = root.CFrame:Lerp(CFrame_new(root.Position, lookDir), 0.3)
    else
        hum.AutoRotate = true
    end

    -- WALLHOP EXECUTION BYPASSED FOR PREMIUM USERS ONLY
    lastHadBomb = amIHolder
end))

-- STRETCH RESOLUTION RENDER LOOP
SafeConnect(RunService.RenderStepped, function()
    if _G.ResolutionEnabled and _G.ResolutionValue ~= 1.00 then
        Camera.CFrame = Camera.CFrame * CFrame_new(0, 0, 0, 1, 0, 0, 0, _G.ResolutionValue, 0, 0, 0, 1)
    end
end)

-- WALLHOP & MULTI-JUMP CONNECTOR (FREE IMPLEMENTATION)
local JumpRequestConnection = UserInputService.JumpRequest:Connect(function()
    isSticking = false 

    local char = LocalPlayer.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hum or not hrp then return end

    if _G.InfJumpEnabled and not jumpDebounce then
        jumpDebounce = true
        if hum.FloorMaterial == Enum.Material.Air then
            if _G.CurrentJumpCount < _G.MaxJumpCount - 1 then
                _G.CurrentJumpCount = _G.CurrentJumpCount + 1
                hum:ChangeState(Enum.HumanoidStateType.Jumping)
            end
        else
            _G.CurrentJumpCount = 0
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
        task_spawn(function()
            task_wait(0.2)
            jumpDebounce = false
        end)
    end
end)
table.insert(_G.LouisConnections, JumpRequestConnection)

-- ========================================================
-- [[ DYNAMIC PREMIUM TAB BLOCK OVERLAY SYSTEM ]]
-- ========================================================
local function securePremiumTabOverlay()
    -- LouisHubUI version: premium dummy controls are created as
    -- locked buttons by the adapter, so no DOM overlay is needed.
end

-- ========================================================
-- [[ MAIN MENU STRUCTURE ]]
-- ========================================================
local Window = Library:CreateWindow("LOUIS TBD FREE EDITION", "discord.gg/xhxMeyzana")
Window:BindToggleKey(Keybinds.UIToggle)


-- [[ EXECUTE DEFERRED BUTTONS ]]
Library.CreateExternalButton = realCreateButton 

for _, btn in ipairs(deferredButtons) do
    local realBtn = Library:CreateExternalButton(btn.name, btn.text, btn.pos, btn.cb)
    btn.proxy.Instance = realBtn
    
    if btn.proxy._visible ~= nil then realBtn:SetVisible(btn.proxy._visible) end
    if btn.proxy._text ~= nil then realBtn:SetText(btn.proxy._text) end
    if btn.proxy._size ~= nil then realBtn:SetSize(btn.proxy._size) end
    if btn.proxy._dragLocked ~= nil then realBtn:SetDragLock(btn.proxy._dragLocked) end
end

Library:Notify("LOUIS HUB FREE EDITION INSTANTIATED", "Press UI Menu Key to hide/show Main UI.", 4)

-- --- TAB 1: WELCOME (LUCIDE ICON: "home") ---
local TabMain = Window:CreateTab("Welcome", "home")
TabMain:CreateParagraph("Welcome!", "Hello " .. LocalPlayer.Name .. "!\nThank you for executing Louis TBD Free Edition.")
TabMain:CreateParagraph("UI Instructions", "Keybind to open/hide menu: UI Menu Toggle Key\nYou can toggle external buttons from the settings.")
TabMain:CreateParagraph("Official Community", "Join our Discord server to get the latest update information!")

TabMain:CreateButton("Copy Discord Server Link", function()
    if CopyToClipboard("https://discord.gg/xhxMeyzana") then
        Library:Notify("Discord Link", "Discord link copied successfully to your clipboard!", 2)
    else
        Library:Notify("Error", "Your exploit does not support clipboard copying.", 2.5)
    end
end)

TabMain:CreateButton("Activate Potato Graphics Optimization", function()
    ApplyPotato()
    Library:Notify("Potato Mode", "Graphics optimized successfully!", 3)
end)

-- --- TAB 2: COMBAT (LUCIDE ICON: "swords") ---
local TabCombat = Window:CreateTab("Combat", "swords")

-- AUTO CHASE & WALK CONTROLS
TabCombat:CreateParagraph("Auto Chase & Walk Controls", "Configure automated player tracking, prediction systems, and movement paths.")

FollowToggle = TabCombat:CreateToggle("Enable Follow System", Config.FollowEnabled, "FollowEnabled", function(state)
    _G.FollowEnabled = state
    _G.FollowActive = state 
    Config.FollowEnabled = state
    SaveConfig()
    SafeSetVisible(_G.ExtFollowBtn, state)
    if state then
        SafeSetText(_G.ExtFollowBtn, "FOLLOWING")
    else
        SafeSetText(_G.ExtFollowBtn, "AUTO FOLLOW")
    end
end)

TabCombat:CreateToggle("Predict Coordinates", Config.PredictEnabled, "PredictEnabled", function(state)
    _G.PredictEnabled = state
    Config.PredictEnabled = state
    SaveConfig()
end)

TabCombat:CreateToggle("Enable Auto Walk System", Config.AutoWalkEnabled, "AutoWalkEnabled", function(state)
    _G.AutoWalkEnabled = state
    _G.AutoWalkActive = state 
    Config.AutoWalkEnabled = state
    SaveConfig()
    SafeSetVisible(_G.ExtAutoWalkBtn, state)
    if state then
        SafeSetText(_G.ExtAutoWalkBtn, "WALKING")
    else
        SafeSetText(_G.ExtAutoWalkBtn, "AUTO WALK")
    end
end)

TabCombat:CreateSlider("Auto Walk Retreat Speed", 10, 50, Config.AutoWalkRetreatSpeed, "AutoWalkRetreatSpeed", function(val)
    _G.AutoWalkRetreatSpeed = val
    Config.AutoWalkRetreatSpeed = val
    SaveConfig()
end)

TabCombat:CreateDropdown("Follow & Walk Mode", {"Follow + Retreat", "Follow Only"}, Config.FollowTypeMode, "FollowTypeMode", function(val)
    _G.FollowTypeMode = val
    Config.FollowTypeMode = val
    SaveConfig()
end)

-- CLOSEST TARGET HIJACK OVERLAY PANEL
TabCombat:CreateParagraph("Target Hijack Controls", "Locks onto players automatically. If enabled, it allows you to dynamically shift your active follow target to any nearby opponent who enters your specified radius.")

TabCombat:CreateToggle("Enable Target Hijacking", Config.HijackEnabled, "HijackEnabled", function(state)
    _G.HijackEnabled = state
    Config.HijackEnabled = state
    SaveConfig()
end)

TabCombat:CreateSlider("Hijack Override Distance (Studs)", 1, 100, Config.HijackDistance, "HijackDistance", function(val)
    _G.HijackDistance = val
    Config.HijackDistance = val
    SaveConfig()
end)

-- AUTOMATIC BOMB PASSING
TabCombat:CreateParagraph("Automatic Bomb Passing", "Instantly transitions to a target player, hands over the bomb, and safely returns back.")

TabCombat:CreateToggle("Enable Auto Pass Bomb", Config.AutoPassEnabled, "AutoPassEnabled", function(state)
    _G.AutoPassEnabled = state
    Config.AutoPassEnabled = state
    SaveConfig()
end)

TabCombat:CreateDropdown("Pass Target Mode", {"Without Bomb", "With Bomb"}, Config.PassTargetMode, "PassTargetMode", function(val)
    _G.PassTargetMode = val
    Config.PassTargetMode = val
    SaveConfig()
end)

TabCombat:CreateSlider("Pass Max Distance (Studs)", 1, 200, Config.PassMaxDistance, "PassMaxDistance", function(val)
    _G.PassMaxDistance = val
    Config.PassMaxDistance = val
    SaveConfig()
end)

TabCombat:CreateToggle("Show Manual Pass Button [PASS]", Config.PassExternalVisible, "PassExternalVisible", function(state)
    _G.PassExternalVisible = state
    Config.PassExternalVisible = state
    SaveConfig()
    SafeSetVisible(_G.ExtPassBtn, state)
end)

TabCombat:CreateButton("Manual Trigger Pass Bomb Now", function()
    triggerManualPass()
end)

-- RANGE AREA CHASE
TabCombat:CreateParagraph("Range Area Chase System", "Automatically chases any players who enter your configured visual boundaries.")

TabCombat:CreateToggle("Enable Range Area Chase", Config.RangeChaseEnabled, "RangeChaseEnabled", function(state)
    _G.RangeChaseEnabled = state
    Config.RangeChaseEnabled = state
    SaveConfig()
    SafeSetVisible(_G.ExtRangeChaseBtn, state)
    if state then
        SafeSetText(_G.ExtRangeChaseBtn, "CHASING")
    else
        SafeSetText(_G.ExtRangeChaseBtn, "RANGE CHASE")
    end
end)

TabCombat:CreateSlider("Chase Range (Studs)", 10, 150, Config.RangeChaseValue, "RangeChaseValue", function(val)
    _G.RangeChaseValue = val
    Config.RangeChaseValue = val
    SaveConfig()
end)

-- FLICK & HOLD CONTROLS
TabCombat:CreateParagraph("Flick & Hold Controls", "Manipulate camera behaviors when holding the bomb or approaching opponents.")

TabCombat:CreateToggle("Enable Flick System", Config.FlickEnabled, "FlickEnabled", function(state)
    _G.FlickEnabled = state
    _G.FlickActive = state 
    Config.FlickEnabled = state
    SaveConfig()
    SafeSetVisible(_G.ExtFlickBtn, state)
    if state then
        SafeSetText(_G.ExtFlickBtn, "FLICKING")
    else
        SafeSetText(_G.ExtFlickBtn, "FLICK")
    end
end)

TabCombat:CreateDropdown("Flick Target Mode", {"Camera Only", "Character Only", "Both"}, Config.FlickTargetMode, "FlickTargetMode", function(val)
    _G.FlickTargetMode = val
    Config.FlickTargetMode = val
    SaveConfig()
end)

TabCombat:CreateSlider("Character Flick Strength (Degrees)", 5, 180, Config.CharFlickStrength, "CharFlickStrength", function(val)
    _G.CharFlickStrength = val
    Config.CharFlickStrength = val
    SaveConfig()
end)

TabCombat:CreateSlider("Camera Flick Strength (Degrees)", 5, 90, Config.FlickStrength, "FlickStrength", function(val)
    _G.FlickStrength = val
    Config.FlickStrength = val
    SaveConfig()
end)

TabCombat:CreateToggle("Enable Auto Hold Bomb", Config.AutoHoldEnabled, "AutoHoldEnabled", function(state)
    _G.AutoHoldEnabled = state
    _G.AutoHoldActive = state 
    Config.AutoHoldEnabled = state
    SaveConfig()
    SafeSetVisible(_G.ExtHoldBtn, state)
    if state then
        SafeSetText(_G.ExtHoldBtn, "HOLDING")
    else
        SafeSetText(_G.ExtHoldBtn, "HOLD BOMB")
    end
end)

-- TPWALK CONTROLS
TabCombat:CreateParagraph("Teleport Walk (TPWalk)", "Execute step-by-step vector teleports to alter walkspeed mechanics.")

TabCombat:CreateToggle("Enable TPWalk Speed", Config.TPWalkEnabled, "TPWalkEnabled", function(state)
    _G.TPWalkEnabled = state
    Config.TPWalkEnabled = state
    SaveConfig()
    Library:Notify("TPWalk", "TPWalk Activated!", 1.5)
end)

TabCombat:CreateSlider("TPWalk Speed Scale", 1, 100, Config.TPWalkSpeed, "TPWalkSpeed", function(val)
    _G.TPWalkSpeed = val
    Config.TPWalkSpeed = val
    SaveConfig()
end)

-- REPLICATION DESYNC IMMUNITY SHIELD
TabCombat:CreateParagraph("Replication Desync Utilities", "Network position replication modifications to bypass client touch interactions.")

TabCombat:CreateToggle("Aetherial Desync Shield", Config.DesyncImmunityEnabled, "DesyncImmunityEnabled", function(state)
    _G.DesyncImmunityEnabled = state
    _G.DesyncImmunityActive = state
    Config.DesyncImmunityEnabled = state
    Config.DesyncImmunityActive = state
    SaveConfig()
    SafeSetVisible(_G.ExtDesyncImmunityBtn, state)
    setCharacterCanTouch(not state)
    if state then
        SafeSetText(_G.ExtDesyncImmunityBtn, "SHIELD [ON]")
    else
        SafeSetText(_G.ExtDesyncImmunityBtn, "DESYNC SHIELD")
    end
end)

-- LOCAL AREA HITBOX EXPANDER
TabCombat:CreateParagraph("Range Hitbox Expander (Local Area Bounds)", "Locally displays physical boundaries representing your custom contact radius.")

TabCombat:CreateToggle("Enable Opponents Hitbox Expander", Config.LocalHitboxEnabled, "LocalHitboxEnabled", function(state)
    _G.LocalHitboxEnabled = state
    Config.LocalHitboxEnabled = state
    SaveConfig()
    pcall(updatePlayersHitboxes)
end)

TabCombat:CreateToggle("Show Hitbox Outlines (Visual)", Config.HitboxVisualEnabled, "HitboxVisualEnabled", function(state)
    _G.HitboxVisualEnabled = state
    Config.HitboxVisualEnabled = state
    SaveConfig()
    pcall(updatePlayersHitboxes)
end)

TabCombat:CreateDropdown("Hitbox Range Shape", {"Cylinder", "Sphere", "Block", "Wedge"}, Config.HitboxShape, "HitboxShape", function(val)
    _G.HitboxShape = val
    Config.HitboxShape = val
    SaveConfig()
    pcall(updatePlayersHitboxes)
end)

TabCombat:CreateSlider("Hitbox Range Size (Studs)", 1, 20, Config.LocalHitboxSize, "LocalHitboxSize", function(val)
    _G.LocalHitboxSize = val
    Config.LocalHitboxSize = val
    SaveConfig()
    pcall(updatePlayersHitboxes)
end)

TabCombat:CreateSlider("Teleport Hold Duration (ms)", 1, 100, Config.HitboxTeleportDelay, "HitboxTeleportDelay", function(val)
    _G.HitboxTeleportDelay = val / 1000
    Config.HitboxTeleportDelay = val
    SaveConfig()
    task_defer(function()
        updateSliderLabelSafe(val)
    end)
end)
task_defer(function()
    updateSliderLabelSafe(Config.HitboxTeleportDelay) 
end)

-- TRIP FALL PHYSICS
TabCombat:CreateParagraph("Trip Fall Physics", "Safely trips your character to slide stably across flat surfaces.")

TabCombat:CreateToggle("Enable Trip Fall", Config.TripEnabled, "TripEnabled", function(state)
    _G.TripEnabled = state
    Config.TripEnabled = state
    SaveConfig()
    ApplyTrip(_G.TripEnabled)
    SafeSetVisible(_G.ExtTripBtn, state)
    if state then
        SafeSetText(_G.ExtTripBtn, "TRIPPED")
    else
        SafeSetText(_G.ExtTripBtn, "TRIP FALL")
    end
end)

TabCombat:CreateParagraph("Freeze System", "Freeze your character locally in place.")

TabCombat:CreateToggle("Enable Freeze System", Config.FreezeEnabled, "FreezeEnabled", function(state)
    _G.FreezeEnabled = state
    Config.FreezeEnabled = state
    SaveConfig()
    SafeSetVisible(_G.ExtFreezeBtn, state)
    if not state then
        pcall(function()
            if isFreezing then
                stopFreeze()
            end
        end)
    end
end)

-- INFINITE JUMP CONTROLS
TabCombat:CreateParagraph("Infinite Jump", "Jump freely in mid-air with limit constraint.")

TabCombat:CreateToggle("Infinite Jump Toggle", Config.InfJumpEnabled, "InfJumpEnabled", function(state)
    _G.InfJumpEnabled = state
    Config.InfJumpEnabled = state
    SaveConfig()
end)

TabCombat:CreateSlider("Maximum Jump Air-Count", 2, 10, Config.MaxJumpCount, "MaxJumpCount", function(val)
    _G.MaxJumpCount = val
    Config.MaxJumpCount = val
    SaveConfig()
end)

-- --- TAB 3: VISUALS (LUCIDE ICON: "eye") ---
local TabVisuals = Window:CreateTab("Visuals", "eye")

-- ACTIVE PLAYER ESP OVERLAYS
TabVisuals:CreateParagraph("Player ESP Highlights", "Highlights opponents and teammates through solid map geometry.")

TabVisuals:CreateToggle("Enable Player ESP", Config.ESPEnabled, "ESPEnabled", function(state)
    _G.ESPEnabled = state
    Config.ESPEnabled = state
    SaveConfig()
end)

-- NETWORK LATENCY VISUALIZER
TabVisuals:CreateParagraph("Network Latency Visualizer", "Visualize your server-side position delay replica.")

TabVisuals:CreateToggle("Desync Ghost Visualizer", Config.DesyncVisualEnabled, "DesyncVisualEnabled", function(state)
    _G.DesyncVisualEnabled = state
    Config.DesyncVisualEnabled = state
    SaveConfig()
    if not state then
        if GhostModel then GhostModel:Destroy(); GhostModel = nil end
    end
end)

-- AVATAR CHANGER & FE KORBLOX HEADLESS
TabVisuals:CreateParagraph("Record Protection & Cosmetics (Local)", "Change your character's visuals when recording your screen.")

TabVisuals:CreateButton("Randomize Avatar (Client)", function()
    ApplyRandomAvatar()
end)

TabVisuals:CreateButton("Apply FE Korblox & Headless", function()
    isHeadlessActive = true
    isKorbloxActive = true
    ApplyHeadless()
    ApplyKorblox()
    Library:Notify("Visuals applied", "FE Headless & Korblox successfully loaded locally!", 2)
end)

-- CAMERA & RESOLUTION SCALING
TabVisuals:CreateParagraph("Camera & Resolution Scaling", "Manipulate field of view and resolution stretch scale.")

TabVisuals:CreateToggle("FOV Override Toggle", Config.FOVEnabled, "FOVEnabled", function(state)
    _G.FOVEnabled = state
    Config.FOVEnabled = state
    SaveConfig()
    if not state then
        Camera.FieldOfView = 70
    end
end)

TabVisuals:CreateSlider("Field Of View Value", 1, 200, Config.FOVValue, "FOVValue", function(val)
    _G.FOVValue = val
    Config.FOVValue = val
    SaveConfig()
end)

TabVisuals:CreateToggle("Stretch Resolution Toggle", Config.ResolutionEnabled, "ResolutionEnabled", function(state)
    _G.ResolutionEnabled = state
    Config.ResolutionEnabled = state
    SaveConfig()
end)

TabVisuals:CreateSlider("Stretch Resolution Scale", 1, 20, Config.ResolutionValue, "ResolutionValue", function(val)
    _G.ResolutionValue = val / 10
    Config.ResolutionValue = val
    SaveConfig()
end)

-- --- TAB 4: CUSTOM CROSSHAIRS (LUCIDE ICON: "crosshair") ---
local TabCrosshair = Window:CreateTab("Custom Crosshairs", "crosshair")

TabCrosshair:CreateParagraph("Custom Screen Crosshair", "Custom screen crosshair overlay supporting rotatable vectors and multiple Image ID presets.")

TabCrosshair:CreateToggle("Enable Custom Crosshair", false, "CustomCrosshairEnabled", function(state)
    _G.CrosshairSettings.Enabled = state
    
    if state and not _G.CrosshairLoaded then
        _G.CrosshairLoaded = true
        task_spawn(function()
            local url = "https://raw.githubusercontent.com/nazumirui5-oss/Ui-Library/refs/heads/main/crosshair.lua"
            local success, err = LoadRemoteModule(url)
            if not success then
                _G.CrosshairLoaded = false
                Library:Notify("Crosshair Error", "Failed to download crosshair module.", 3)
            end
        end)
    end
end)

TabCrosshair:CreateToggle("Show Only When Shift Lock is On", false, "CrosshairOnlyShiftLock", function(state)
    _G.CrosshairSettings.OnlyShiftLock = state
end)

TabCrosshair:CreateToggle("Hide Roblox Default Cursor", true, "CrosshairHideDefaultCursor", function(state)
    _G.CrosshairSettings.HideDefaultCursor = state
end)

TabCrosshair:CreateDropdown("Crosshair Style", {"Cross", "T-Shape", "Diamond", "Circle", "Dot", "Image"}, "Cross", "CrosshairStyle", function(selected)
    _G.CrosshairSettings.Style = selected
end)

TabCrosshair:CreateDropdown("Select Preset Image ID", PresetNames, PresetNames[1], "CrosshairPresetImage", function(selectedPreset)
    local cleanId = selectedPreset:match("(%d+)%)") 
    if cleanId then
        _G.CrosshairSettings.ImageId = cleanId
    end
end)

TabCrosshair:CreateTextBox("Custom Image ID", "Enter Image Asset ID manually...", "CrosshairCustomImage", function(text)
    local cleanId = text:gsub("%D", "")
    if cleanId ~= "" then
        _G.CrosshairSettings.ImageId = cleanId
        Library:Notify("Crosshair ID", "ID updated manually to: " .. cleanId, 1.5)
    end
end)

TabCrosshair:CreateDropdown("Crosshair Color Preset", {"Green (Neon)", "Red", "Blue", "White", "Yellow", "Cyan", "Pink"}, "Green (Neon)", "CrosshairColorPreset", function(selectedName)
    local targetColor = CrosshairColorPresets[selectedName]
    if targetColor then
        _G.CrosshairSettings.Color = targetColor
    end
end)

TabCrosshair:CreateToggle("Rainbow Crosshair Effect", false, "CrosshairRainbow", function(state)
    _G.CrosshairSettings.Rainbow = state
end)

TabCrosshair:CreateSlider("Crosshair Size / Radius", 2, 35, 10, "CrosshairSize", function(val)
    _G.CrosshairSettings.Size = val
end)

TabCrosshair:CreateSlider("Crosshair Gap Size", 0, 25, 5, "CrosshairGap", function(val)
    _G.CrosshairSettings.Gap = val
end)

TabCrosshair:CreateSlider("Crosshair Thickness", 1, 6, 2, "CrosshairThickness", function(val)
    _G.CrosshairSettings.Thickness = val / 1.3
end)

TabCrosshair:CreateParagraph("Crosshair Rotation Controls", "Adjust manual rotation angle or enable Auto-Spin mode for all styles.")

TabCrosshair:CreateSlider("Manual Rotation Angle", 0, 360, 0, "CrosshairRotation", function(val)
    _G.CrosshairSettings.Rotation = val
end)

TabCrosshair:CreateToggle("Auto-Spin Crosshair", false, "CrosshairAutoSpin", function(state)
    _G.CrosshairSettings.AutoSpin = state
end)

TabCrosshair:CreateSlider("Auto-Spin Speed", 10, 200, 50, "CrosshairSpinSpeed", function(val)
    _G.CrosshairSettings.SpinSpeed = val
end)

-- --- TAB 5: PREMIUM (LUCIDE ICON: "crown") ---
TabPremium = Window:CreateTab("Premium", "crown")
TabPremium:CreateParagraph("Premium Features", "Wallhop and Camlock are premium only in the Free Edition.")
securePremiumTabOverlay()

-- THE DUMMY PREMIUM INTERFACE MAPPED GLOBALLY
WallhopMainToggle = TabPremium:CreateToggle("Enable Wallhop System (PREMIUM)", false, "WallhopEnabled", function(state) end)
WallhopModeDropdown = TabPremium:CreateDropdown("Wallhop Mode (PREMIUM)", {"Manual", "Automatic"}, "Manual", "WallhopMode", function(val) end)
WallhopTypeDropdown = TabPremium:CreateDropdown("Wallhop Type (PREMIUM)", {"Normal", "Instant", "Ultra"}, "Normal", "WallhopType", function(val) end)
CamlockToggle = TabPremium:CreateToggle("Camlock System (PREMIUM)", false, "CamlockEnabled", function(state) end)

-- --- TAB 6: KEYBIND SETTINGS (LUCIDE ICON: "keyboard") ---
local TabKeybinds = Window:CreateTab("Keybind Settings", "keyboard")
TabKeybinds:CreateParagraph("Custom Keybind System", "Click a keybind, then press a key. Press Backspace to clear, Escape to cancel.")

local function RegisterKeybindUI(label, configKey, defaultVal)
    local savedVal = Config["Keybind_" .. configKey] or defaultVal
    TabKeybinds:CreateKeybindControl(label, savedVal, configKey, function(result)
        Keybinds[configKey] = result
        Config["Keybind_" .. configKey] = result == Enum.KeyCode.Unknown and "None" or result.Name
        SaveConfig()
        if configKey == "UIToggle" then
            pcall(function() Window:BindToggleKey(result) end)
        end
        Library:Notify("Keybind", label .. " set to: "
            .. (result == Enum.KeyCode.Unknown and "None" or result.Name), 2)
    end)
end

RegisterKeybindUI("UI Menu Toggle Key", "UIToggle", "RightControl")
RegisterKeybindUI("Follow Toggle Key", "FollowToggle", "None")
RegisterKeybindUI("Auto Walk Toggle Key", "AutoWalkToggle", "None")
RegisterKeybindUI("Auto Pass Toggle Key", "AutoPassToggle", "None")
RegisterKeybindUI("Range Chase Toggle Key", "RangeChaseToggle", "None")
RegisterKeybindUI("Flick Toggle Key", "FlickToggle", "None")
RegisterKeybindUI("Auto Hold Toggle Key", "AutoHoldToggle", "None")
RegisterKeybindUI("Trip Fall Toggle Key", "TripToggle", "None")
RegisterKeybindUI("Freeze Toggle Key", "FreezeToggle", "None")
RegisterKeybindUI("Infinite Jump Toggle Key", "InfJumpToggle", "None")
RegisterKeybindUI("Wallhop Normal Toggle Key", "WHNormalToggle", "None")
RegisterKeybindUI("Wallhop Instant Toggle Key", "WHInstantToggle", "None")
RegisterKeybindUI("Hitbox Expander Toggle Key", "HitboxToggle", "None")
RegisterKeybindUI("Crosshair Toggle Key", "CrosshairToggle", "None")
RegisterKeybindUI("walkspeed Toggle Key", "TPWalkToggle", "None")
RegisterKeybindUI("Desync Shield Toggle Key", "DesyncImmunityToggle", "None")

-- --- TAB 7: BUTTON CONTROLS (LUCIDE ICON: "sliders") ---
local TabControls = Window:CreateTab("Controls & Scales", "sliders")

TabControls:CreateParagraph("External Button Scales (%)", "Adjust the scale of each floating button dynamically.")

TabControls:CreateSlider("External Buttons Size", 10, 200, 100, "ExtScaleValue", function(val)
    _G.ExtScaleValue = val
    UpdateAllButtonsSize(val / 100)
end)

TabControls:CreateParagraph("Window Lock", "Lock window dragging positions.")
TabControls:CreateToggle("Lock Main UI Dragging", false, "DragLocked", function(state)
    Window:SetDragLock(state)
    UpdateAllButtonsDragLock(state)
end)

-- ========================================================================
-- [[ KEYBOARD QUICK SHORTCUTS CONNECTION ]]
-- ========================================================================
ToggleFeature = function(name)
    if name == "Follow" then
        _G.FollowEnabled = not _G.FollowEnabled
        _G.FollowActive = _G.FollowEnabled 
        Config.FollowEnabled = _G.FollowEnabled
        SaveConfig()
        if FollowToggle and FollowToggle.Set then
            FollowToggle:Set(_G.FollowEnabled)
        end
        SafeSetVisible(_G.ExtFollowBtn, _G.FollowEnabled)
        if _G.FollowEnabled then
            SafeSetText(_G.ExtFollowBtn, "FOLLOWING")
        else
            SafeSetText(_G.ExtFollowBtn, "AUTO FOLLOW")
        end
        Library:Notify("Follow System", "Status: " .. (_G.FollowEnabled and "ON" or "OFF"), 1.5)
    elseif name == "AutoWalk" then
        _G.AutoWalkEnabled = not _G.AutoWalkEnabled
        _G.AutoWalkActive = _G.AutoWalkEnabled 
        Config.AutoWalkEnabled = _G.AutoWalkEnabled
        SaveConfig()
        SafeSetVisible(_G.ExtAutoWalkBtn, _G.AutoWalkEnabled)
        if _G.AutoWalkEnabled then
            SafeSetText(_G.ExtAutoWalkBtn, "WALKING")
        else
            SafeSetText(_G.ExtAutoWalkBtn, "AUTO WALK")
        end
        Library:Notify("Auto Walk", "Status: " .. (_G.AutoWalkEnabled and "ON" or "OFF"), 1.5)
    elseif name == "AutoPass" then
        _G.AutoPassEnabled = not _G.AutoPassEnabled
        Config.AutoPassEnabled = _G.AutoPassEnabled
        SaveConfig()
        Library:Notify("Auto Pass", "Status: " .. (_G.AutoPassEnabled and "ON" or "OFF"), 1.5)
    elseif name == "RangeChase" then
        _G.RangeChaseEnabled = not _G.RangeChaseEnabled
        Config.RangeChaseEnabled = _G.RangeChaseEnabled
        SaveConfig()
        SafeSetVisible(_G.ExtRangeChaseBtn, _G.RangeChaseEnabled)
        if _G.RangeChaseEnabled then
            SafeSetText(_G.ExtRangeChaseBtn, "CHASING")
        else
            SafeSetText(_G.ExtRangeChaseBtn, "RANGE CHASE")
        end
        Library:Notify("Range Chase", "Status: " .. (_G.RangeChaseEnabled and "ON" or "OFF"), 1.5)
    elseif name == "Flick" then
        _G.FlickEnabled = not _G.FlickEnabled
        _G.FlickActive = _G.FlickEnabled 
        Config.FlickEnabled = _G.FlickEnabled
        SaveConfig()
        SafeSetVisible(_G.ExtFlickBtn, _G.FlickEnabled)
        if _G.FlickEnabled then
            SafeSetText(_G.ExtFlickBtn, "FLICKING")
        else
            SafeSetText(_G.ExtFlickBtn, "FLICK")
        end
        Library:Notify("Flick", "Status: " .. (_G.FlickEnabled and "ON" or "OFF"), 1.5)
    elseif name == "AutoHold" then
        _G.AutoHoldEnabled = not _G.AutoHoldEnabled
        _G.AutoHoldActive = _G.AutoHoldEnabled 
        Config.AutoHoldEnabled = _G.AutoHoldEnabled
        SaveConfig()
        SafeSetVisible(_G.ExtHoldBtn, _G.AutoHoldEnabled)
        if _G.AutoHoldEnabled then
            SafeSetText(_G.ExtHoldBtn, "HOLDING")
        else
            SafeSetText(_G.ExtHoldBtn, "HOLD BOMB")
        end
        Library:Notify("Auto Hold", "Status: " .. (_G.AutoHoldEnabled and "ON" or "OFF"), 1.5)
    elseif name == "Trip" then
        _G.TripEnabled = not _G.TripEnabled
        Config.TripEnabled = _G.TripEnabled
        SaveConfig()
        ApplyTrip(_G.TripEnabled)
        SafeSetVisible(_G.ExtTripBtn, _G.TripEnabled)
        if _G.TripEnabled then
            SafeSetText(_G.ExtTripBtn, "TRIPPED")
        else
            SafeSetText(_G.ExtTripBtn, "TRIP FALL")
        end
        Library:Notify("Trip Fall", "Status: " .. (_G.TripEnabled and "ON" or "OFF"), 1.5)
    elseif name == "Freeze" then
        _G.FreezeEnabled = not _G.FreezeEnabled
        Config.FreezeEnabled = _G.FreezeEnabled
        SaveConfig()
        SafeSetVisible(_G.ExtFreezeBtn, _G.FreezeEnabled)
        if _G.FreezeEnabled then
            startFreeze()
        else
            stopFreeze()
        end
        Library:Notify("Freeze System", "Status: " .. (_G.FreezeEnabled and "ON" or "OFF"), 1.5)
    elseif name == "InfJump" then
        _G.InfJumpEnabled = not _G.InfJumpEnabled
        Config.InfJumpEnabled = _G.InfJumpEnabled
        SaveConfig()
        Library:Notify("Inf Jump", "Status: " .. (_G.InfJumpEnabled and "ON" or "OFF"), 1.5)
    elseif name == "WHNormal" then
        NotifyPremium()
    elseif name == "WHInstant" then
        NotifyPremium()
    elseif name == "Hitbox" then
        _G.LocalHitboxEnabled = not _G.LocalHitboxEnabled
        Config.LocalHitboxEnabled = _G.LocalHitboxEnabled
        SaveConfig()
        pcall(updatePlayersHitboxes)
        Library:Notify("Hitbox Expander", "Status: " .. (_G.LocalHitboxEnabled and "ON" or "OFF"), 1.5)
    elseif name == "Crosshair" then
        _G.CrosshairSettings.Enabled = not _G.CrosshairSettings.Enabled
        if _G.CrosshairSettings.Enabled and not _G.CrosshairLoaded then
            _G.CrosshairLoaded = true
            task_spawn(function()
                local url = "https://raw.githubusercontent.com/nazumirui5-oss/Ui-Library/refs/heads/main/crosshair.lua"
                LoadRemoteModule(url)
            end)
        end
        Library:Notify("Crosshair", "Status: " .. (_G.CrosshairSettings.Enabled and "ON" or "OFF"), 1.5)
    elseif name == "TPWalk" then
        _G.TPWalkEnabled = not _G.TPWalkEnabled
        Config.TPWalkEnabled = _G.TPWalkEnabled
        SaveConfig()
        Library:Notify("TPWalk", "Status: " .. (_G.TPWalkEnabled and "ON" or "OFF"), 1.5)
    elseif name == "DesyncImmunity" then
        if _G.DesyncImmunityEnabled then
            _G.DesyncImmunityActive = not _G.DesyncImmunityActive
            Config.DesyncImmunityActive = _G.DesyncImmunityActive
            SaveConfig()
            setCharacterCanTouch(not _G.DesyncImmunityActive)
            if _G.DesyncImmunityActive then
                SafeSetText(_G.ExtDesyncImmunityBtn, "SHIELD [ON]")
            else
                SafeSetText(_G.ExtDesyncImmunityBtn, "DESYNC SHIELD")
            end
            Library:Notify("Desync Shield", "Status: " .. (_G.DesyncImmunityActive and "ACTIVE" or "INACTIVE"), 1.5)
        else
            Library:Notify("Desync Shield Error", "Please enable Desync Shield in the UI first!", 2.5)
        end
    end
    SyncFeatureToggle(name)
end

local function HandleKeybindTrigger(keyCode)
    if keyCode == Enum.KeyCode.Unknown then return end
    
    if keyCode == Keybinds.FollowToggle then ToggleFeature("Follow") end
    if keyCode == Keybinds.AutoWalkToggle then ToggleFeature("AutoWalk") end
    if keyCode == Keybinds.AutoPassToggle then ToggleFeature("AutoPass") end
    if keyCode == Keybinds.RangeChaseToggle then ToggleFeature("RangeChase") end
    if keyCode == Keybinds.FlickToggle then ToggleFeature("Flick") end
    if keyCode == Keybinds.AutoHoldToggle then ToggleFeature("AutoHold") end
    if keyCode == Keybinds.TripToggle then ToggleFeature("Trip") end
    if keyCode == Keybinds.FreezeToggle then ToggleFeature("Freeze") end
    if keyCode == Keybinds.InfJumpToggle then ToggleFeature("InfJump") end
    if keyCode == Keybinds.WHNormalToggle then ToggleFeature("WHNormal") end
    if keyCode == Keybinds.WHInstantToggle then ToggleFeature("WHInstant") end
    if keyCode == Keybinds.HitboxToggle then ToggleFeature("Hitbox") end
    if keyCode == Keybinds.CrosshairToggle then ToggleFeature("Crosshair") end
    if keyCode == Keybinds.TPWalkToggle then ToggleFeature("TPWalk") end
    if keyCode == Keybinds.DesyncImmunityToggle then ToggleFeature("DesyncImmunity") end
end

SafeConnect(UserInputService.InputBegan, function(input, gameProcessed)
    if gameProcessed or IsKeybindListening() then return end
    HandleKeybindTrigger(input.KeyCode)
end)

SafeConnect(LocalPlayer.CharacterAdded, function(char)
    lastHadBomb = false
    retreatTimer = 0
    autoWalkRetreatTimer = 0
    targetMemory = 0
    bombTimer = 0
    isTweening = false
    _G.CurrentJumpCount = 0
    lastShouldFollow = false
    cachedBombLabel = nil
    table.clear(CFrameHistory)
    if _G.DesyncImmunityEnabled and _G.DesyncImmunityActive then
        setCharacterCanTouch(false)
    end
end)

-- ========================================================================
-- [[ DYNAMIC VISIBILITY SYNCHRONIZATION CORE ]]
-- ========================================================================
SafeSetVisible(_G.ExtFollowBtn, _G.FollowEnabled)
SafeSetVisible(_G.ExtFreezeBtn, _G.FreezeEnabled)
SafeSetVisible(_G.ExtFlickBtn, _G.FlickEnabled)
SafeSetVisible(_G.ExtHoldBtn, _G.AutoHoldEnabled)
SafeSetVisible(_G.ExtPassBtn, _G.PassExternalVisible)
SafeSetVisible(_G.ExtAutoWalkBtn, _G.AutoWalkEnabled)
SafeSetVisible(_G.ExtRangeChaseBtn, _G.RangeChaseEnabled)
SafeSetVisible(_G.ExtTripBtn, _G.TripEnabled)
SafeSetVisible(_G.ExtDesyncImmunityBtn, _G.DesyncImmunityEnabled)

SafeSetText(_G.ExtFollowBtn, _G.FollowActive and "FOLLOWING" or "AUTO FOLLOW")
SafeSetText(_G.ExtAutoWalkBtn, _G.AutoWalkActive and "WALKING" or "AUTO WALK")
SafeSetText(_G.ExtFlickBtn, _G.FlickActive and "FLICKING" or "FLICK")
SafeSetText(_G.ExtHoldBtn, _G.AutoHoldActive and "HOLDING" or "HOLD BOMB")
SafeSetText(_G.ExtRangeChaseBtn, _G.RangeChaseEnabled and "CHASING" or "RANGE CHASE")
SafeSetText(_G.ExtTripBtn, _G.TripEnabled and "TRIPPED" or "TRIP FALL")
SafeSetText(_G.ExtDesyncImmunityBtn, _G.DesyncImmunityActive and "SHIELD [ON]" or "DESYNC SHIELD")

-- Synchronize initial states of bypassed Wallhop buttons on startup
updateWallhopButtonsSync()

if _G.LocalHitboxEnabled then
    pcall(updatePlayersHitboxes)
end