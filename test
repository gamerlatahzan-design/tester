--[[
    LouisHub UI v3.8.1
    Single-file Roblox UI library.

    Quick start:
        local Library = loadstring(game:HttpGet("YOUR_RAW_URL"))()
        local Window = Library:CreateWindow({
            Name = "Louis Hub",
            Subtitle = "Universal UI", SubtitleID = "UI Universal",
            Theme = "Mac Dark",
            Material = "Glass",
            Display = "Auto",
            Language = "Indonesia", -- "English" / "Indonesia"
            Columns = 2,
            AnimationStyle = "Flow",
            GradientPalette = "Accent",
            ConfigFolder = "LouisHubUI",
            AutoSave = true,
            ToggleKey = Enum.KeyCode.RightShift,

            -- Built-in tabs are created automatically in the UI Library
            -- group at the bottom: Dashboard, Playground, Community,
            -- Server, Universal, Language, and Settings.
            -- Dashboard, Playground, Community, Server, and Universal are
            -- example tabs; hide them from the Language tab or with:
            -- ExampleTabs = false,
            -- BuiltInTabs = false, -- disable all built-in tabs
            -- BuiltInTabs = { Playground = false, Community = false },
            -- BuiltInGroupName = "UI Library",
        })

        local ScriptGroup = Window:TabGroup({ Name = "Main", NameID = "Utama" })
        local Tab = ScriptGroup:Tab({ Name = "Home", NameID = "Beranda", Icon = "home" })
        local Section = Tab:CreateSection({
            Name = "Controls", NameID = "Kontrol",
            Description = "Feature controls", DescriptionID = "Kontrol fitur",
        })
        Section:CreateToggle({
            Name = "Example Toggle", NameID = "Contoh Toggle",
            Description = "Bilingual label example", DescriptionID = "Contoh label dua bahasa",
            Tooltip = "Switch this feature", TooltipID = "Aktifkan atau matikan fitur ini",
            Default = false,
            Flag = "ExampleToggle",
            Callback = function(value) print(value) end,
        })

        -- Core text options accept an Indonesian counterpart with an ID
        -- suffix: NameID, TitleID, TextID, ContentID, DescriptionID,
        -- PlaceholderID, CaptionID, and TooltipID. Search matches both.

        -- Optional direct access; manual Create...Tab calls are idempotent.
        local SettingsTab = Window.BuiltInTabs.Settings

    Demo:
        Library:Demo()
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local MarketplaceService = game:GetService("MarketplaceService")
local TextService = game:GetService("TextService")
local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()

local Library = {
    Name = "LouisHub UI",
    Version = "3.8.1",
    Flags = {},
    Windows = {},
    CurrentThemeName = "Mac Dark",
    AccentName = "Theme Default",
    AccentOverride = nil,
    Debug = false,
    Settings = {
        SettingsVersion = 33,
        Material = "Glass",
        DisplayMode = "Auto",
        Language = "Indonesia",
        ShowExampleTabs = true,
        ExampleTabVisibility = {},
        Columns = 2,
        AnimationStyle = "Flow",
        GradientPalette = "Accent",
        GradientEnabled = true,
        AnimationSpeed = 100,
        AutoLoadConfig = false,
        WindowWidth = 880,
        WindowHeight = 620,
        Opacity = 100,
        Scale = 100,
        Animations = true,
        Compact = false,
        CornerScale = 100,
        GlassStrength = 90,
        Font = "SourceSans",
        NotificationPosition = "BottomRight",
        Watermark = false,
        KeybindList = false,
        BackgroundImage = "",
        BackgroundTransparency = 82,
    },
    _connections = {},
    _themeables = {},
    _rgb = {},
    _corners = {},
    _glass = {},
    _fonts = {},
    _keybinds = {},
    _localized = {},
    _localizedRefreshers = {},
    _gradientTargets = {},
    _visualRefreshers = {},
    _configFolder = "LouisHubUI",
    _configName = "default",
    _autoSave = false,
    _saveQueued = false,
}

local function clamp(value, minValue, maxValue)
    return math.max(minValue, math.min(maxValue, value))
end

local function Connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(Library._connections, connection)
    return connection
end

local function SafeCallback(callback, ...)
    if not callback then
        return true
    end
    local args = { ... }
    local ok, err = pcall(function()
        callback(unpack(args))
    end)
    if not ok and Library.Debug then
        warn("[LouisHub UI] Callback error:", err)
    end
    return ok, err
end

local function New(className, parent, props)
    local object = Instance.new(className)
    for key, value in pairs(props or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local ActiveTweens = setmetatable({}, { __mode = "k" })
local function Tween(object, duration, props, style, direction)
    if not object then
        return nil
    end
    if style == Enum.EasingStyle.Back then
        style = Enum.EasingStyle.Quint
    end
    local running = ActiveTweens[object]
    if running then
        for index = #running, 1, -1 do
            local entry = running[index]
            local overlaps = false
            for prop in pairs(props) do
                if entry.Props[prop] ~= nil then
                    overlaps = true
                    break
                end
            end
            if overlaps then
                pcall(function() entry.Tween:Cancel() end)
                table.remove(running, index)
            end
        end
    else
        running = {}
        ActiveTweens[object] = running
    end
    local info = TweenInfo.new(
        Library.Settings.Animations and (duration or 0.2) or 0.01,
        style or Enum.EasingStyle.Quint,
        direction or Enum.EasingDirection.Out
    )
    local tween = TweenService:Create(object, info, props)
    local entry = { Tween = tween, Props = props }
    table.insert(running, entry)
    if tween.Completed then
        tween.Completed:Connect(function()
            for index = #running, 1, -1 do
                if running[index] == entry then
                    table.remove(running, index)
                end
            end
        end)
    end
    tween:Play()
    return tween
end

local function CancelTweens(object, props)
    local running = object and ActiveTweens[object]
    if not running then return end
    for index = #running, 1, -1 do
        local entry = running[index]
        local overlaps = props == nil
        if props then
            for prop in pairs(props) do
                if entry.Props[prop] ~= nil then overlaps = true break end
            end
        end
        if overlaps then
            pcall(function() entry.Tween:Cancel() end)
            table.remove(running, index)
        end
    end
end

local function SetInstant(object, props)
    if not object then return end
    CancelTweens(object, props)
    for prop, value in pairs(props) do
        pcall(function() object[prop] = value end)
    end
end

-- ============================================================
-- Luna-style image icons (Material Symbols assets, not keyboard emoji)
-- ============================================================
local IconAssets = {
    home = 6026568195, main = 6026568195, dashboard = 6022668883, misc = 6022668883,
    settings = 6031280882, config = 6031734877, tune = 6031734877,
    eye = 6031075931, visual = 6031075931, visuals = 6031075931, visibility = 6031075931,
    combat = 6034989550, aim = 6034989550, target = 6034989550,
    player = 6034287594, players = 6034287594, user = 6034287594, person = 6034287594,
    universal = 6034287522, globe = 6034287522, world = 6034287522, public = 6034287522, server = 6034287522, servers = 6034287522,
    movement = 6034754445, run = 6034754445, speed = 6034754445,
    bolt = 6035047381, zap = 6035047381, shield = 6035078889,
    star = 6031068423, heart = 6023426974, favorite = 6023426974,
    folder = 6031302932, script = 6022668955, scripts = 6022668955, code = 6022668955,
    search = 6031154871, info = 6026568227, warning = 6022668916, dangerous = 6022668916,
    game = 6034227061, esports = 6034227061,
    playground = 6022668955, components = 6022668955, community = 6034287594, people = 6034287594,
    sparkles = 6031068423, book = 6031302932, heartcommunity = 6023426974,
    library = 6031302932, ["ui library"] = 6031302932, changelog = 6031302932,
    history = 6031302932, ["library changelog"] = 6031302932,
    ["script changelog"] = 6022668955, ["community library"] = 6034287594,
    ["community script"] = 6022668955, language = 6034287522,
    appearance = 6031734877, overlay = 6031075931, general = 6031280882,
    about = 6026568227, news = 6026568227, contributors = 6034287594,
    guidelines = 6031302932, faq = 6026568227, links = 6034287522,
    chevron = 6031091002, expand = 6031091002, check = 6031094667,
    ["chevron-down"] = 6031091002, ["chevron-right"] = 6031094668,
    languages = 6034287522, translate = 6034287522,
}
local function ResolveIcon(icon, fallbackName)
    if icon ~= nil and tostring(icon) ~= "" then
        local text = tostring(icon)
        if text:find("^rbx") then return text end
        local numeric = tonumber(text)
        if numeric then return "rbxassetid://" .. tostring(math.floor(numeric)) end
        local id = IconAssets[string.lower(text)]
        if id then return "rbxassetid://" .. tostring(id) end
    end
    local name = string.lower(tostring(fallbackName or ""))
    local exact = IconAssets[name]
    if exact then return "rbxassetid://" .. tostring(exact) end
    -- Longest key wins, so "Community Script" resolves to the script icon
    -- and "Library Changelog" to the library icon, never at random.
    local bestKey, bestId = nil, nil
    for key, id in pairs(IconAssets) do
        if name:find(key, 1, true) and (not bestKey or #key > #bestKey) then
            bestKey, bestId = key, id
        end
    end
    if bestId then return "rbxassetid://" .. tostring(bestId) end
    return "rbxassetid://" .. tostring(IconAssets.dashboard)
end
Library.Icons = IconAssets
function Library:GetIcon(name) return ResolveIcon(name) end

-- ============================================================
-- Localization (Indonesia / English)
-- ============================================================
local Translations = {
    ["Settings"] = "Pengaturan", ["Appearance"] = "Tampilan",
    ["Overlay"] = "Overlay", ["Config Manager"] = "Manajer Config",
    ["About"] = "Tentang", ["Home"] = "Beranda",
    ["Main"] = "Utama", ["Player"] = "Pemain",
    ["Combat"] = "Tempur", ["Visuals"] = "Visual",
    ["Movement"] = "Gerakan", ["Character"] = "Karakter",
    ["Universal"] = "Universal", ["Theme"] = "Tema",
    ["Material"] = "Material", ["Accent Color"] = "Warna Aksen",
    ["Custom Accent"] = "Aksen Kustom", ["Use Custom Accent"] = "Pakai Aksen Kustom",
    ["Window Opacity"] = "Opasitas Window", ["UI Scale"] = "Skala UI",
    ["Corner Radius"] = "Radius Sudut", ["Glass Strength"] = "Kekuatan Glass",
    ["Font"] = "Font", ["Compact Mode"] = "Mode Ringkas",
    ["Animations"] = "Animasi", ["Background Image ID"] = "ID Gambar Latar",
    ["Background Transparency"] = "Transparansi Latar", ["Display Mode"] = "Mode Tampilan",
    ["Language"] = "Bahasa", ["Columns"] = "Kolom",
    ["Animation Style"] = "Gaya Animasi", ["Gradient Palette"] = "Palet Gradient",
    ["Animated Gradient"] = "Gradient Animasi", ["Animation Speed"] = "Kecepatan Animasi",
    ["Watermark"] = "Watermark", ["Keybind List"] = "Daftar Keybind",
    ["Notification Position"] = "Posisi Notifikasi", ["Config Profile"] = "Profil Config",
    ["Profile Name"] = "Nama Profil", ["Config Actions"] = "Aksi Config",
    ["Config Transfer"] = "Transfer Config", ["Auto Save Config"] = "Simpan Config Otomatis",
    ["Auto Load Config"] = "Muat Config Otomatis", ["Save"] = "Simpan",
    ["Load"] = "Muat", ["Delete"] = "Hapus",
    ["Export"] = "Ekspor", ["Import"] = "Impor",
    ["Refresh"] = "Segarkan", ["Reset UI Settings"] = "Reset Pengaturan UI",
    ["Destroy UI"] = "Hancurkan UI", ["Search features..."] = "Cari fitur...",
    ["Search options..."] = "Cari opsi...", ["Active Only"] = "Aktif Saja",
    ["MENU"] = "MENU", ["Welcome"] = "Selamat Datang",
    ["Quick Actions"] = "Aksi Cepat", ["Session"] = "Sesi",
    ["Aimbot"] = "Aimbot", ["Weapon"] = "Senjata",
    ["ESP"] = "ESP", ["World"] = "Dunia",
    ["Enabled"] = "Aktif", ["Send Notification"] = "Kirim Notifikasi",
    ["Open Dialog"] = "Buka Dialog", ["Menu Key"] = "Tombol Menu",
    ["Server"] = "Server", ["Camera"] = "Kamera",
    ["Graphics"] = "Grafis", ["Utility"] = "Utilitas",
    ["Dashboard"] = "Dashboard", ["Playground"] = "Playground",
    ["Community"] = "Community", ["MAIN PAGES"] = "HALAMAN UTAMA",
    ["SHOWCASE"] = "SHOWCASE", ["All"] = "Semua",
    ["Clear"] = "Bersihkan", ["Cancel"] = "Batal",
    ["Confirm"] = "Konfirmasi", ["Close"] = "Tutup",
    ["None selected"] = "Tidak ada dipilih", ["Select..."] = "Pilih...",
    ["No options found"] = "Opsi tidak ditemukan", ["MAIN"] = "UTAMA",
    ["PLAYER"] = "PEMAIN", ["UI LIBRARY"] = "UI LIBRARY",
    ["Controls"] = "Kontrol", ["Overview"] = "Ringkasan",
    ["Latest Update"] = "Update Terbaru", ["Quick Navigation"] = "Navigasi Cepat",
    ["Featured Features"] = "Fitur Unggulan", ["Changelog"] = "Catatan Perubahan",
    ["Library Information"] = "Informasi Library", ["Current Session"] = "Sesi Saat Ini",
    ["Component Lab"] = "Lab Komponen", ["Component Explorer"] = "Penjelajah Komponen",
    ["Live Preview"] = "Pratinjau Langsung", ["Inspector"] = "Inspektor",
    ["Example Code"] = "Contoh Kode", ["Community Hub"] = "Hub Komunitas",
    ["News and Updates"] = "Berita dan Update", ["Contributors"] = "Kontributor",
    ["Community Guidelines"] = "Panduan Komunitas", ["Frequently Asked Questions"] = "Pertanyaan Umum",
    ["Social Links"] = "Tautan Sosial", ["Project and Developer"] = "Proyek dan Developer",
    ["Current Server"] = "Server Saat Ini", ["Browser Controls"] = "Kontrol Browser",
    ["Quick Join"] = "Gabung Cepat", ["Public Servers"] = "Server Publik",
    ["Interface"] = "Antarmuka", ["English"] = "Inggris",
    ["Indonesia"] = "Indonesia", ["Auto"] = "Otomatis",
    ["Monitor"] = "Monitor", ["Laptop"] = "Laptop",
    ["Tablet"] = "Tablet", ["Phone"] = "HP",
    ["Phone Landscape"] = "HP Landscape", ["Custom"] = "Kustom",
    ["Window Width"] = "Lebar Window", ["Window Height"] = "Tinggi Window",
    ["Apply Window Size"] = "Terapkan Ukuran Window", ["Showcase"] = "Showcase",
    ["Example Toggle"] = "Contoh Toggle", ["Bilingual label example"] = "Contoh label dua bahasa",
    ["Accent"] = "Aksen", ["Rainbow"] = "Pelangi",
    ["Ocean"] = "Samudra", ["Sunset"] = "Senja",
    ["Candy"] = "Permen", ["Mint"] = "Mint",
    ["Fire"] = "Api", ["Mono"] = "Mono",
    ["Flow"] = "Mengalir", ["Pulse"] = "Denyut",
    ["Wave"] = "Gelombang", ["Shimmer"] = "Kilau",
    ["Spin"] = "Berputar", ["Breathe"] = "Bernapas",
    ["Off"] = "Mati", ["Press key..."] = "Tekan tombol...",
    ["None"] = "Tidak ada", ["Keybinds"] = "Keybind",
    ["No keybinds assigned"] = "Belum ada keybind", ["Type here..."] = "Ketik di sini...",
    ["Submit"] = "Kirim", ["Input"] = "Input",
    ["Button"] = "Tombol", ["Toggle"] = "Toggle",
    ["Slider"] = "Slider", ["Dropdown"] = "Dropdown",
    ["Multi Dropdown"] = "Multi Dropdown", ["Select Player"] = "Pilih Pemain",
    ["Select Team"] = "Pilih Tim", ["Keybind"] = "Keybind",
    ["Color Picker"] = "Pemilih Warna", ["Progress"] = "Progres",
    ["Stats"] = "Statistik", ["Graph"] = "Grafik",
    ["Ring"] = "Ring", ["Range"] = "Rentang",
    ["Paragraph"] = "Paragraf", ["Label"] = "Label",
    ["Divider"] = "Pembatas", ["Image"] = "Gambar",
    ["Buttons"] = "Tombol", ["Section"] = "Section",
    ["Tab"] = "Tab", ["Group"] = "Grup",
    ["Universal UI"] = "UI Universal", ["LouisHub UI"] = "LouisHub UI",
    ["Louis Hub"] = "Louis Hub", ["features"] = "fitur",
    ["search"] = "pencarian", ["active only"] = "aktif saja",
    ["selected"] = "dipilih", ["Rainbow: ON"] = "Pelangi: ON",
    ["Rainbow: OFF"] = "Pelangi: OFF", ["Config"] = "Config",
    ["Overlay Tests"] = "Tes Overlay", ["Notify"] = "Notifikasi",
    ["Dialog"] = "Dialog", ["Prompt"] = "Prompt",
    ["Config List"] = "Daftar Config", ["Autoload Config"] = "Autoload Config",
    ["Reset to Defaults"] = "Reset ke Default", ["Solid / Matte / Glass / Ghost"] = "Solid / Matte / Glass / Ghost",
    ["Asset ID or rbxassetid://..."] = "Asset ID atau rbxassetid://...", ["Load the selected profile when the script starts"] = "Load profile terpilih saat script jalan",
    ["Reset all features to their initial values"] = "Semua fitur kembali ke nilai awal", ["Theme and appearance return to defaults"] = "Tema dan tampilan kembali ke default",
    ["Close and remove the entire LouisHub UI"] = "Tutup dan hapus seluruh LouisHub UI", ["UI Library"] = "UI Library",
    ["Feature controls"] = "Kontrol fitur", ["Switch this feature"] = "Aktifkan atau matikan fitur ini",
    ["Element"] = "Elemen", ["Name"] = "Nama",
    ["Title"] = "Judul", ["Text"] = "Teks",
    ["Content"] = "Konten", ["Description"] = "Deskripsi",
    ["Caption"] = "Keterangan", ["Placeholder"] = "Placeholder",
    ["Tooltip"] = "Tooltip", ["Key System"] = "Sistem Key",
    ["Enter your key to continue."] = "Masukkan key untuk melanjutkan.", ["Enter key..."] = "Masukkan key...",
    ["Get Key"] = "Ambil Key", ["Submit Key"] = "Kirim Key",
    ["Key link copied to clipboard."] = "Link key disalin ke clipboard.", ["Invalid key. Try again."] = "Key tidak valid. Coba lagi.",
    ["Join Discord"] = "Gabung Discord", ["Copy the Discord invite link to your clipboard?"] = "Salin link undangan Discord ke clipboard?",
    ["Copy Invite"] = "Salin Undangan", ["Later"] = "Nanti",
    ["Invite copied to clipboard."] = "Undangan disalin ke clipboard.", ["Discord"] = "Discord",
    ["Welcome back"] = "Selamat datang kembali", ["Great to see you again. Give us a moment to get everything ready."] = "Senang melihatmu lagi. Sebentar ya, kami siapkan semuanya untukmu.",
    ["Preparing theme..."] = "Menyiapkan tema...", ["Building components..."] = "Membangun komponen...",
    ["Loading your config..."] = "Memuat config kamu...", ["Ready. Have fun!"] = "Siap. Selamat bermain!",
    ["Loading..."] = "Memuat...", ["Please wait..."] = "Mohon tunggu...",
    ["Search..."] = "Cari...", ["No results found"] = "Tidak ada hasil",
    ["Copy"] = "Salin", ["Paste"] = "Tempel",
    ["Yes"] = "Ya", ["No"] = "Tidak",
    ["Apply"] = "Terapkan", ["Reset"] = "Reset",
    ["Back"] = "Kembali", ["Next"] = "Berikutnya",
    ["Previous"] = "Sebelumnya", ["Finish"] = "Selesai",
    ["Start"] = "Mulai", ["Stop"] = "Berhenti",
    ["Pause"] = "Jeda", ["Resume"] = "Lanjut",
    ["Disabled"] = "Nonaktif", ["Visible"] = "Terlihat",
    ["Hidden"] = "Tersembunyi", ["Locked"] = "Terkunci",
    ["Unlocked"] = "Terbuka", ["Top Right"] = "Kanan Atas",
    ["Top Left"] = "Kiri Atas", ["Bottom Right"] = "Kanan Bawah",
    ["Bottom Left"] = "Kiri Bawah",
    ["BottomRight"] = "Kanan Bawah", ["TopRight"] = "Kanan Atas",
    ["BottomLeft"] = "Kiri Bawah", ["TopLeft"] = "Kiri Atas",
    ["Hold"] = "Tahan", ["Press"] = "Tekan", ["Always"] = "Selalu",
    ["Current Profile"] = "Profil Saat Ini", ["Config Name"] = "Nama Config",
    ["Overwrite Config"] = "Timpa Config", ["Overwrite"] = "Timpa",
    ["Delete Config"] = "Hapus Config", ["Reset Config"] = "Reset Config",
    ["Reset Settings"] = "Reset Pengaturan", ["Destroy"] = "Hancurkan",
    ["Copied"] = "Disalin", ["Clipboard"] = "Clipboard",
    ["Dialog Test"] = "Tes Dialog", ["Prompt Test"] = "Tes Prompt",
    ["Notification test succeeded."] = "Notification test berhasil.",
    ["This is a LouisHub UI modal dialog example."] = "Ini contoh dialog modal LouisHub UI.",
    ["Type something, then submit."] = "Ketik sesuatu lalu submit.",
    ["Config list refreshed."] = "Daftar config disegarkan.",
    ["Config JSON copied to clipboard."] = "JSON config disalin ke clipboard.",
    ["Clipboard is not available."] = "Clipboard tidak tersedia.",
    ["Import Config"] = "Impor Config",
    ["Paste the config JSON below."] = "Paste config JSON di bawah ini.",
    ["Config imported."] = "Config berhasil diimpor.",
    ["Invalid config JSON."] = "JSON config tidak valid.",
    ["Autoload disabled."] = "Autoload dimatikan.",
    ["UI settings reset. Reopen the Settings tab to sync the controls."] = "UI settings reset. Reopen Settings tab untuk sinkronisasi kontrol.",
    ["Clipboard is not available in this executor."] = "Clipboard tidak tersedia di executor ini.",
    ["Close and remove the entire Nova UI"] = "Tutup dan hapus seluruh Nova UI",
    ["Loading player info..."] = "Memuat info pemain...",
    ["Player Copy"] = "Salin Pemain", ["Username"] = "Username",
    ["User ID"] = "User ID", ["Sit"] = "Duduk",
    ["Prevent the 20-minute idle kick"] = "Cegah kick idle 20 menit",
    ["Server Info"] = "Info Server", ["Loading server info..."] = "Memuat info server...",
    ["Server Copy"] = "Salin Server", ["Rejoin"] = "Rejoin",
    ["Join Job ID"] = "Gabung Job ID", ["Target Player"] = "Pemain Target",
    ["Target Actions"] = "Aksi Target", ["Spectate"] = "Spectate",
    ["Copy Name"] = "Salin Nama", ["Target not found."] = "Target tidak ditemukan.",
    ["Teleport to a specific server instance"] = "Teleport ke server instance tertentu",
    ["Enter the destination server Job ID."] = "Masukkan Job ID server tujuan.",
    ["Field of View"] = "Field of View", ["Camera Mode"] = "Mode Kamera",
    ["Classic"] = "Klasik", ["LockFirstPerson"] = "Kunci Orang Pertama",
    ["Mouse Sensitivity"] = "Sensitivitas Mouse", ["Graphics Quality"] = "Kualitas Grafis",
    ["Automatic"] = "Otomatis", ["Brightness"] = "Kecerahan",
    ["Clock Time"] = "Waktu Jam", ["Global Shadows"] = "Bayangan Global",
    ["Fullbright"] = "Fullbright", ["Remove Fog"] = "Hapus Kabut",
    ["Potato Mode"] = "Mode Potato", ["Utility Copy"] = "Salin Utilitas",
    ["Executor"] = "Executor", ["Device"] = "Perangkat", ["Game Link"] = "Link Game",
    ["Lowest quality + shadows off"] = "Quality terendah + shadows mati",
    ["FPS Cap: this executor does not support setfpscap"] = "FPS Cap: executor tidak mendukung setfpscap",
    ["The server you are playing on"] = "Server yang Lagi Kamu Mainkan",
    ["Loading current server..."] = "Memuat server saat ini...",
    ["Current Server Actions"] = "Aksi Server Saat Ini", ["Copy Job ID"] = "Salin Job ID",
    ["Sort By"] = "Urutkan",
    ["Hide Full Servers"] = "Sembunyikan Server Full",
    ["Hide Current Server"] = "Sembunyikan Server Saat Ini",
    ["Search Job ID"] = "Cari Job ID", ["Part of a Job ID..."] = "Potongan Job ID...",
    ["Server Sort Shortcuts"] = "Shortcut Urutan Server",
    ["Fewest"] = "Paling Sepi", ["Most"] = "Paling Ramai",
    ["Fewest Players"] = "Pemain Paling Sedikit", ["Most Players"] = "Pemain Paling Banyak",
    ["Lowest Ping"] = "Ping Terendah", ["Highest FPS"] = "FPS Tertinggi",
    ["Join Fewest Server"] = "Gabung Server Paling Sepi",
    ["Join the emptiest public server"] = "Masuk server public paling sepi",
    ["Join Lowest Ping"] = "Gabung Ping Terendah",
    ["Lowest ping from the emptiest servers"] = "Ping terendah dari server tersepi",
    ["Join Random Server"] = "Gabung Server Acak",
    ["Pick randomly from the server list"] = "Pilih acak dari list server",
    ["Confirm Before Join"] = "Konfirmasi Sebelum Gabung",
    ["Auto Refresh"] = "Refresh Otomatis", ["Server List"] = "Daftar Server",
    ["Not loaded yet. Click Refresh to fetch this game's public servers."] = "Belum dimuat. Klik Refresh untuk ambil public server game ini.",
    ["Join Server"] = "Gabung Server", ["Join"] = "Gabung",
    ["Interface Language"] = "Bahasa Antarmuka",
    ["Choose the interface language"] = "Pilih bahasa antarmuka",
    ["Example Tabs"] = "Tab Contoh",
    ["Show Example Tabs"] = "Tampilkan Tab Contoh",
    ["Dashboard, Playground, Community, Server, and Universal"] = "Dashboard, Playground, Community, Server, dan Universal",
    ["Show Dashboard"] = "Tampilkan Dashboard",
    ["Show Playground"] = "Tampilkan Playground",
    ["Show Community"] = "Tampilkan Community",
    ["Show Server"] = "Tampilkan Server",
    ["Show Universal"] = "Tampilkan Universal",
    ["Language and Settings stay visible so you can turn examples back on."] = "Language dan Settings tetap tampil supaya contoh bisa dinyalakan lagi.",
    ["Open Language Tab"] = "Buka Tab Language",
    ["Indonesia / English and example tabs"] = "Indonesia / English dan tab contoh",
    ["Servers Loaded"] = "Server Dimuat",
    ["Game Logo"] = "Logo Game",
    ["Loading game..."] = "Memuat game...",
    ["Current Game"] = "Game Saat Ini",
    ["Invalid server Job ID."] = "Job ID server tidak valid.",
    ["You are already in this server."] = "Kamu sudah ada di server ini.",
    ["This server is already full."] = "Server ini sudah full.",
    ["No public server can be joined right now."] = "Tidak ada public server yang bisa di-join saat ini.",
    ["No matching servers. Try Refresh or loosen the filter."] = "Tidak ada server yang cocok. Coba Refresh atau longgarkan filter.",
    ["Loading public servers..."] = "Memuat public server...",
    ["Failed to load servers. Click Refresh to try again."] = "Gagal load server. Klik Refresh untuk coba lagi.",
}
local function NormalizeLanguage(name)
    local text = string.lower(tostring(name or "Indonesia"))
    if text == "english" or text == "en" or text == "inggris" then return "English" end
    if text == "indonesia" or text == "indonesian" or text == "bahasa indonesia" or text == "id" then
        return "Indonesia"
    end
    return "Indonesia"
end
local ReverseTranslations = {}
do
    local sources = {}
    for source in pairs(Translations) do table.insert(sources, source) end
    table.sort(sources, function(a, b)
        if #a == #b then return a < b end
        return #a < #b
    end)
    for _, source in ipairs(sources) do
        local translated = Translations[source]
        if translated ~= source and not ReverseTranslations[translated] then
            ReverseTranslations[translated] = source
        end
    end
end
local function LocalizedPair(text, textID)
    local english, indonesian
    if text ~= nil then
        english = tostring(text)
        indonesian = textID ~= nil and tostring(textID) or Translations[english]
        if not indonesian and ReverseTranslations[english] then
            indonesian = english
            english = ReverseTranslations[english]
        end
        indonesian = indonesian or english
    elseif textID ~= nil then
        indonesian = tostring(textID)
        english = ReverseTranslations[indonesian] or indonesian
    else
        english, indonesian = "", ""
    end
    return english, indonesian
end
local function LocalizeString(text, textID)
    local english, indonesian = LocalizedPair(text, textID)
    if NormalizeLanguage(Library.Settings.Language) == "Indonesia" then
        return indonesian
    end
    return english
end
local LocalizedIDAliases = {
    Name = { "NameID", "NameId", "TitleID", "TitleId", "TextID", "TextId" },
    Title = { "TitleID", "TitleId", "NameID", "NameId", "TextID", "TextId" },
    Text = { "TextID", "TextId", "NameID", "NameId" },
    Content = { "ContentID", "ContentId", "DescriptionID", "DescriptionId", "DescID", "DescId" },
    Description = { "DescriptionID", "DescriptionId", "DescID", "DescId", "ContentID", "ContentId" },
    Desc = { "DescID", "DescId", "DescriptionID", "DescriptionId" },
    Caption = { "CaptionID", "CaptionId" },
    Placeholder = { "PlaceholderID", "PlaceholderId" },
    Tooltip = { "TooltipID", "TooltipId" },
    Subtitle = { "SubtitleID", "SubtitleId" },
    ActionText = { "ActionTextID", "ActionTextId" },
    ConfirmText = { "ConfirmTextID", "ConfirmTextId" },
    CancelText = { "CancelTextID", "CancelTextId" },
    GetKeyText = { "GetKeyTextID", "GetKeyTextId" },
    SubmitText = { "SubmitTextID", "SubmitTextId" },
    CloseText = { "CloseTextID", "CloseTextId" },
    WelcomeTitle = { "WelcomeTitleID", "WelcomeTitleId" },
    WelcomeText = { "WelcomeTextID", "WelcomeTextId" },
    LoadingText = { "LoadingTextID", "LoadingTextId" },
    LoadingTip = { "LoadingTipID", "LoadingTipId" },
}
local function LocalizedPairFromOptions(options, bases)
    if type(options) ~= "table" then return nil, nil end
    for _, base in ipairs(bases or {}) do
        local english = options[base]
        local indonesian = nil
        for _, idKey in ipairs(LocalizedIDAliases[base] or { base .. "ID", base .. "Id" }) do
            if options[idKey] ~= nil then
                indonesian = options[idKey]
                break
            end
        end
        if english ~= nil or indonesian ~= nil then
            return LocalizedPair(english, indonesian)
        end
    end
    return nil, nil
end
local function LocalizedOption(options, bases, defaultText, defaultTextID)
    local english, indonesian = LocalizedPairFromOptions(options, bases)
    if english ~= nil then return english, indonesian end
    return LocalizedPair(defaultText, defaultTextID)
end
local function FormatLocalized(englishFormat, indonesianFormat, ...)
    local format = NormalizeLanguage(Library.Settings.Language) == "Indonesia"
        and (indonesianFormat or englishFormat) or englishFormat
    local ok, result = pcall(string.format, tostring(format or ""), ...)
    if ok then return result end
    return tostring(format or "")
end
local function SearchAliases(text, textID)
    local english, indonesian = LocalizedPair(text, textID)
    if english == indonesian then return string.lower(english) end
    return string.lower(english .. " " .. indonesian)
end
local function SearchAliasesFromOptions(options, bases)
    local english, indonesian = LocalizedPairFromOptions(options, bases)
    if english == nil then return "" end
    return SearchAliases(english, indonesian)
end
local function ApplyLocalizedEntry(entry)
    if not entry or not entry.Object or not entry.Object.Parent then return false end
    local value = LocalizeString(entry.Source, entry.SourceID)
    if entry.Transform then
        local ok, transformed = pcall(entry.Transform, value, entry)
        if ok and transformed ~= nil then value = transformed end
    end
    return pcall(function() entry.Object[entry.Prop] = value end)
end
local function RegisterLocalized(object, prop, source, sourceID, transform)
    if not object or not prop then return nil end
    local english, indonesian = LocalizedPair(source, sourceID)
    if english == "" and indonesian == "" then return nil end
    local entry = {
        Object = object, Prop = prop, Source = english,
        SourceID = indonesian, Transform = transform,
    }
    table.insert(Library._localized, entry)
    ApplyLocalizedEntry(entry)
    return entry
end
local function SetLocalizedEntry(entry, object, prop, source, sourceID, transform)
    if entry and source == nil and sourceID == nil then
        entry.Object = object or entry.Object
        entry.Prop = prop or entry.Prop
        if transform ~= nil then entry.Transform = transform end
        ApplyLocalizedEntry(entry)
        return entry
    end
    local english, indonesian = LocalizedPair(source, sourceID)
    if entry then
        entry.Object = object or entry.Object
        entry.Prop = prop or entry.Prop
        entry.Source, entry.SourceID = english, indonesian
        if transform ~= nil then entry.Transform = transform end
        ApplyLocalizedEntry(entry)
        return entry
    end
    return RegisterLocalized(object, prop, english, indonesian, transform)
end
local function RegisterLocalizedRefresher(callback)
    if type(callback) == "function" then
        table.insert(Library._localizedRefreshers, callback)
    end
    return callback
end
local function ApplyLocalization()
    for index = #Library._localized, 1, -1 do
        local entry = Library._localized[index]
        if not entry.Object or not entry.Object.Parent then
            table.remove(Library._localized, index)
        else
            ApplyLocalizedEntry(entry)
        end
    end
    for index = #Library._localizedRefreshers, 1, -1 do
        local ok, keep = pcall(Library._localizedRefreshers[index])
        if not ok or keep == false then
            table.remove(Library._localizedRefreshers, index)
        end
    end
    for _, window in ipairs(Library.Windows) do
        if window.RefreshLocalized then pcall(window.RefreshLocalized) end
        if window.ApplyElementFilter then pcall(function() window:ApplyElementFilter() end) end
    end
end
function Library:SetLanguage(name, silent)
    Library.Settings.Language = NormalizeLanguage(name)
    ApplyLocalization()
    if not silent then Library:SaveSettings() end
    return Library.Settings.Language
end
function Library:GetLanguage() return NormalizeLanguage(Library.Settings.Language) end
function Library:Translate(text, textID) return LocalizeString(text, textID) end
Library.Localize = LocalizeString
Library._SearchAliases = SearchAliases
Library._LocalizedPair = LocalizedPair
Library._LocalizedPairFromOptions = LocalizedPairFromOptions
Library._LocalizedOption = LocalizedOption
Library._FormatLocalized = FormatLocalized
Library._SearchAliasesFromOptions = SearchAliasesFromOptions
Library._RegisterLocalized = RegisterLocalized
Library._SetLocalizedEntry = SetLocalizedEntry
Library._RegisterLocalizedRefresher = RegisterLocalizedRefresher


local Fonts = {
    SourceSans = {
        Regular = Enum.Font.SourceSans,
        Medium = Enum.Font.SourceSans,
        Bold = Enum.Font.SourceSansBold,
    },
    Montserrat = {
        Regular = Enum.Font.Montserrat,
        Medium = Enum.Font.MontserratMedium,
        Bold = Enum.Font.MontserratBold,
    },
    Gotham = {
        Regular = Enum.Font.Gotham,
        Medium = Enum.Font.GothamMedium,
        Bold = Enum.Font.GothamBold,
    },
    Code = {
        Regular = Enum.Font.Code,
        Medium = Enum.Font.Code,
        Bold = Enum.Font.Code,
    },
    Arial = {
        Regular = Enum.Font.Arial,
        Medium = Enum.Font.ArialBold,
        Bold = Enum.Font.ArialBold,
    },
    SciFi = {
        Regular = Enum.Font.SciFi,
        Medium = Enum.Font.SciFi,
        Bold = Enum.Font.SciFi,
    },
}

local function Font(weight)
    local family = Fonts[Library.Settings.Font] or Fonts.SourceSans
    return family[weight or "Regular"] or family.Regular
end

local function RegisterFont(object, weight)
    table.insert(Library._fonts, { Object = object, Weight = weight or "Regular" })
    object.Font = Font(weight)
end

-- Design tokens: every frame/component uses these exact values.
local UI = {
    Radius = 10,          -- elements, tabs, search, inputs
    RadiusLarge = 14,     -- window, section cards, modal
    RadiusSmall = 8,      -- inner controls, options, pills
    RowHeight = 40,       -- button/toggle/dropdown/input/keybind/color
    Padding = 12,         -- label/control inset inside every element
    SectionHeader = 38,
    Gap = 6,
}
local function AddCorner(object, radius, fixed)
    -- Pill shapes (slider track/fill/knob, toggle switch, progress,
    -- traffic dots) are FIXED round: Corner Radius 0% must never
    -- flatten them into invisibility.
    local isFixed = fixed == true or radius >= 90
    local corner = New("UICorner", object, {
        CornerRadius = UDim.new(0, isFixed and radius
            or radius * (Library.Settings.CornerScale / 100)),
    })
    table.insert(Library._corners, { Object = corner, Radius = radius, Fixed = isFixed })
    pcall(function()
        object:SetAttribute("NovaCornerRadius", radius)
        object:SetAttribute("NovaCornerFixed", isFixed)
    end)
    return corner
end

local function AddStroke(object, thickness, transparency)
    return New("UIStroke", object, {
        Thickness = thickness or 1,
        Transparency = transparency or 0.45,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
end

local function AddScale(object)
    return New("UIScale", object, { Scale = 1 })
end

-- Glass sheen: gradient is only a near-white shade multiplier.
-- Transparency is ALWAYS 0 here, so text/images on the object can never
-- be faded out by the glass layer. Real translucency comes from the
-- theme material transparencies in EffectiveTheme().
local function GlassShadeSequence(strength)
    local material = Library.Settings.Material or "Glass"
    local factor = clamp((Library.Settings.GlassStrength or 90) / 100, 0, 1.6)
    if material == "Solid" or material == "Matte" then factor = 0 end
    if material == "Ghost" then factor = math.min(1.6, factor + 0.25) end
    local amount = clamp((1 - (strength or 0.9)) * factor, 0, 0.55)
    local top = math.floor(255 - amount * 70)
    local mid = math.floor(255 - amount * 150)
    local bottom = math.floor(255 - amount * 230)
    return ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.45, Color3.fromRGB(top, top, math.min(255, top + 8))),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(mid, mid, math.min(255, mid + 14))),
    }), bottom
end
local function AddGlass(object, rotation, strength, animated)
    local gradient = New("UIGradient", object, {
        Name = "NovaGlass",
        Rotation = rotation or 115,
        Color = GlassShadeSequence(strength),
        Transparency = NumberSequence.new(0),
    })
    table.insert(Library._glass, {
        Object = gradient, Parent = object, Strength = strength or 0.9,
        BaseRotation = rotation or 115, Animated = animated ~= false,
        Phase = (#Library._glass % 16) * 0.37,
    })
    return gradient
end

local HoverOverlays = setmetatable({}, { __mode = "k" })
local function GetHoverOverlay(object)
    local overlay = HoverOverlays[object]
    if overlay and overlay.Parent then
        return overlay
    end
    overlay = New("Frame", object, {
        Name = "HoverOverlay", Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 1, BorderSizePixel = 0,
        Active = false, Selectable = false, ZIndex = 2,
    })
    local parentRadius = object:GetAttribute("NovaCornerRadius")
    AddCorner(overlay, type(parentRadius) == "number" and parentRadius or 8,
        object:GetAttribute("NovaCornerFixed") == true)
    HoverOverlays[object] = overlay
    return overlay
end

local function AddHover(object, scale, amount)
    object.MouseEnter:Connect(function()
        if object:GetAttribute("NovaDisabled") then
            return
        end
        Tween(GetHoverOverlay(object), 0.18, { BackgroundTransparency = 0.93 })
    end)
    object.MouseLeave:Connect(function()
        Tween(GetHoverOverlay(object), 0.22, { BackgroundTransparency = 1 })
    end)
end

local function AddPress(object, scale)
    object.InputBegan:Connect(function(input)
        if object:GetAttribute("NovaDisabled") then
            return
        end
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            Tween(GetHoverOverlay(object), 0.1, { BackgroundTransparency = 0.88 })
        end
    end)
    object.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            Tween(GetHoverOverlay(object), 0.2, { BackgroundTransparency = 1 })
        end
    end)
end

local function EnableDrag(dragFrame, parentFrame, onDragEnd)
    local dragging = false
    local dragInput = nil
    local dragStart = Vector3.new()
    local startPos = UDim2.new()
    dragFrame.InputBegan:Connect(function(input)
        if parentFrame:GetAttribute("DragLocked") then
            return
        end
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragInput = input
            dragStart = input.Position
            startPos = parentFrame.Position
            parentFrame:SetAttribute("DragMoved", false)
            local endConnection
            endConnection = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    dragInput = nil
                    if endConnection then
                        endConnection:Disconnect()
                    end
                    if onDragEnd then
                        onDragEnd()
                    end
                end
            end)
        end
    end)
    Connect(UserInputService.InputChanged, function(input)
        if dragging and input == dragInput then
            local delta = input.Position - dragStart
            if math.abs(delta.X) + math.abs(delta.Y) > 7 then
                parentFrame:SetAttribute("DragMoved", true)
            end
            local nextPos = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
            local camera = workspace.CurrentCamera
            if camera and parentFrame.AbsoluteSize.X > 0 then
                local vp = camera.ViewportSize
                local size = parentFrame.AbsoluteSize
                local x = nextPos.X.Scale * vp.X + nextPos.X.Offset
                local y = nextPos.Y.Scale * vp.Y + nextPos.Y.Offset
                x = clamp(x, -size.X + 56, vp.X - 56)
                y = clamp(y, 0, vp.Y - 40)
                nextPos = UDim2.new(0, x, 0, y)
            end
            parentFrame.Position = nextPos
        end
    end)
end

-- ============================================================
-- Themes
-- ============================================================
local C = Color3.fromRGB
local function MakeTheme(window, header, sidebar, content, element, hover, stroke, text, sub, muted, accent, transparency, isRGB)
    transparency = transparency or {}
    return {
        WindowBg = window,
        WindowTransparency = transparency.Window or 0.10,
        HeaderBg = header,
        HeaderTransparency = transparency.Header or 0.05,
        SidebarBg = sidebar,
        SidebarTransparency = transparency.Sidebar or 0.05,
        ContentBg = content,
        ContentTransparency = transparency.Content or 0.08,
        ElementBg = element,
        ElementTransparency = transparency.Element or 0.04,
        ElementHoverBg = hover,
        ElementHoverTransparency = transparency.Hover or 0.02,
        ElementStroke = stroke,
        TextPrimary = text,
        TextSecondary = sub,
        TextDark = muted,
        Accent = accent,
        IsRGB = isRGB == true,
    }
end

local Themes = {
    ["Mac Dark"] = MakeTheme(C(15,15,15), C(18,18,18), C(17,17,17), C(21,21,21), C(28,28,28), C(38,38,38), C(52,52,52), C(245,245,247), C(174,174,178), C(116,116,122), C(10,132,255), {Window=0.05,Header=0.05,Sidebar=0.05,Content=0.05,Element=0.05,Hover=0.02}),
    ["Luna"] = MakeTheme(C(32,30,38), C(38,36,48), C(35,33,44), C(42,40,54), C(52,50,66), C(64,61,76), C(87,84,104), C(240,240,240), C(195,195,205), C(145,142,160), C(147,119,255), {Window=0.08,Header=0.05,Sidebar=0.05,Content=0.08,Element=0.05,Hover=0.02}),
    ["Sirius"] = MakeTheme(C(18,20,24), C(24,27,34), C(21,24,30), C(28,32,40), C(36,41,52), C(46,52,66), C(70,78,96), C(235,235,235), C(170,178,190), C(120,128,142), C(0,170,127), {Window=0.06,Header=0.04,Sidebar=0.04,Content=0.06,Element=0.04,Hover=0.02}),
    ["uwuware"] = MakeTheme(C(20,20,20), C(30,30,30), C(24,24,24), C(26,26,26), C(38,38,38), C(50,50,50), C(60,60,60), C(255,255,255), C(210,210,210), C(160,160,160), C(255,65,65), {Window=0,Header=0,Sidebar=0,Content=0,Element=0,Hover=0}),
    ["Drawing"] = MakeTheme(C(25,25,25), C(30,30,30), C(28,28,28), C(32,32,32), C(40,40,40), C(48,48,48), C(58,58,58), C(255,255,255), C(200,200,200), C(140,140,140), C(113,93,133), {Window=0,Header=0,Sidebar=0,Content=0,Element=0,Hover=0}),
    ["Nova Hybrid"] = MakeTheme(C(11,14,23), C(18,24,39), C(15,20,34), C(21,27,45), C(27,35,56), C(36,46,74), C(58,70,102), C(248,250,255), C(178,188,214), C(126,138,168), C(56,225,255), {Window=0.14,Header=0.06,Sidebar=0.06,Content=0.10,Element=0.05,Hover=0.02}),
    ["Midnight Solid"] = MakeTheme(C(9,10,16), C(16,17,27), C(13,14,23), C(18,19,30), C(25,27,41), C(34,37,56), C(52,56,80), C(255,255,255), C(184,188,210), C(132,137,164), C(167,139,250), {Window=0.02,Header=0,Sidebar=0,Content=0.02,Element=0,Hover=0}),
    ["Frost Glass"] = MakeTheme(C(16,24,38), C(24,36,56), C(20,31,50), C(24,36,58), C(34,50,76), C(46,66,98), C(110,150,190), C(255,255,255), C(196,220,240), C(150,178,205), C(94,234,212), {Window=0.36,Header=0.26,Sidebar=0.30,Content=0.40,Element=0.32,Hover=0.20}),
    ["RGB"] = MakeTheme(C(12,13,22), C(20,22,36), C(16,18,30), C(22,24,40), C(30,33,52), C(40,44,68), C(70,76,110), C(255,255,255), C(190,196,220), C(135,142,170), C(255,255,255), {Window=0.14,Header=0.08,Sidebar=0.08,Content=0.10,Element=0.06,Hover=0.03}, true),
    ["Cute Pastel"] = MakeTheme(C(255,240,246), C(255,248,251), C(255,244,248), C(255,250,252), C(255,255,255), C(255,231,240), C(244,194,214), C(92,62,82), C(150,105,132), C(190,145,168), C(244,114,182), {Window=0.12,Header=0.06,Sidebar=0.05,Content=0.09,Element=0.05,Hover=0.02}),
    ["Ocean"] = MakeTheme(C(6,24,38), C(9,38,58), C(8,32,50), C(11,44,66), C(15,56,82), C(20,72,104), C(38,110,150), C(240,250,255), C(170,215,240), C(115,165,200), C(34,211,238), {}),
    ["Sunset"] = MakeTheme(C(32,16,28), C(48,22,38), C(42,19,34), C(56,26,42), C(70,34,52), C(88,44,64), C(130,70,92), C(255,246,240), C(240,200,190), C(195,145,150), C(251,146,60), {}),
    ["Forest"] = MakeTheme(C(10,24,18), C(15,36,26), C(13,31,23), C(18,42,30), C(23,54,38), C(30,70,48), C(52,105,72), C(242,255,246), C(180,225,195), C(125,175,145), C(74,222,128), {}),
    ["Crimson"] = MakeTheme(C(28,10,14), C(42,14,20), C(36,12,18), C(50,17,24), C(64,22,30), C(82,30,40), C(125,48,60), C(255,244,244), C(240,190,195), C(195,135,145), C(248,113,113), {}),
    ["Royal Purple"] = MakeTheme(C(22,14,42), C(34,21,62), C(29,18,54), C(40,25,72), C(50,32,90), C(64,42,112), C(96,68,155), C(250,246,255), C(205,190,245), C(155,135,205), C(167,139,250), {}),
    ["Gold"] = MakeTheme(C(28,24,14), C(42,36,20), C(36,31,18), C(50,43,24), C(64,55,30), C(82,70,38), C(130,110,58), C(255,251,235), C(240,225,180), C(200,180,125), C(250,204,21), {}),
    ["Mono"] = MakeTheme(C(18,18,18), C(28,28,28), C(24,24,24), C(32,32,32), C(42,42,42), C(56,56,56), C(90,90,90), C(255,255,255), C(200,200,200), C(145,145,145), C(255,255,255), {Window=0.08,Header=0.02,Sidebar=0.02,Content=0.06,Element=0.03,Hover=0.01}),
    ["Light"] = MakeTheme(C(238,242,248), C(255,255,255), C(248,250,253), C(255,255,255), C(255,255,255), C(232,238,248), C(200,210,226), C(24,32,48), C(92,108,134), C(140,155,180), C(37,99,235), {Window=0.10,Header=0.02,Sidebar=0.02,Content=0.05,Element=0.02,Hover=0.01}),
    ["Sakura"] = MakeTheme(C(42,24,36), C(60,34,50), C(52,30,44), C(68,39,56), C(84,49,68), C(104,62,84), C(150,92,122), C(255,244,248), C(245,200,218), C(205,150,175), C(249,168,212), {}),
    ["Cyberpunk"] = MakeTheme(C(10,8,24), C(18,14,42), C(15,12,36), C(22,17,50), C(29,23,64), C(38,30,82), C(72,58,140), C(245,255,255), C(180,240,255), C(130,170,220), C(0,255,204), {}),
    ["Dracula"] = MakeTheme(C(40,42,54), C(52,55,70), C(47,49,63), C(56,59,75), C(68,71,90), C(82,86,108), C(98,114,164), C(248,248,242), C(205,210,235), C(150,158,190), C(255,121,198), {Window=0.06,Header=0.02,Sidebar=0.02,Content=0.04,Element=0.02,Hover=0.01}),
    ["Nord"] = MakeTheme(C(46,52,64), C(59,66,82), C(54,60,75), C(64,71,88), C(76,86,106), C(94,105,128), C(115,130,155), C(236,239,244), C(200,210,225), C(150,165,190), C(136,192,208), {Window=0.08,Header=0.03,Sidebar=0.03,Content=0.06,Element=0.03,Hover=0.01}),
    ["Catppuccin"] = MakeTheme(C(30,30,46), C(40,40,60), C(36,36,54), C(45,45,66), C(56,56,80), C(70,70,98), C(108,112,134), C(205,214,244), C(186,194,222), C(147,153,178), C(203,166,247), {Window=0.08,Header=0.03,Sidebar=0.03,Content=0.06,Element=0.03,Hover=0.01}),
    ["Tokyo Night"] = MakeTheme(C(26,27,38), C(36,40,59), C(32,35,52), C(41,46,66), C(52,58,82), C(65,72,104), C(86,95,137), C(192,202,245), C(169,177,214), C(122,130,170), C(122,162,247), {Window=0.08,Header=0.03,Sidebar=0.03,Content=0.06,Element=0.03,Hover=0.01}),
    ["Gruvbox"] = MakeTheme(C(40,40,40), C(54,54,54), C(48,48,48), C(60,56,54), C(72,68,64), C(88,82,76), C(124,111,100), C(235,219,178), C(213,196,161), C(168,153,132), C(250,189,47), {Window=0.06,Header=0.02,Sidebar=0.02,Content=0.04,Element=0.02,Hover=0.01}),
    ["Amoled"] = MakeTheme(C(0,0,0), C(10,10,12), C(7,7,9), C(13,13,16), C(20,20,24), C(30,30,36), C(52,52,62), C(255,255,255), C(190,190,200), C(135,135,150), C(56,225,255), {Window=0,Header=0,Sidebar=0,Content=0,Element=0,Hover=0}),
}

local AccentPresets = {
    Cyan = C(56,225,255), Violet = C(167,139,250), Lime = C(163,230,53),
    Amber = C(251,191,36), Pink = C(244,114,182), Blue = C(96,165,250),
    Red = C(248,113,113), Green = C(74,222,128), Orange = C(251,146,60),
    Teal = C(45,212,191), White = C(255,255,255), Gold = C(250,204,21),
}
local AccentNames = { "Theme Default", "Cyan", "Violet", "Lime", "Amber", "Pink", "Blue", "Red", "Green", "Orange", "Teal", "White", "Gold", "Custom", "Rainbow" }

local function EffectiveTheme()
    local base = Themes[Library.CurrentThemeName] or Themes["Mac Dark"]
    local theme = {}
    for key, value in pairs(base) do
        theme[key] = value
    end
    if Library.AccentName == "Rainbow" then
        theme.IsRGB = true
    elseif not theme.IsRGB then
        if Library.AccentName == "Custom" and Library.AccentOverride then
            theme.Accent = Library.AccentOverride
        elseif AccentPresets[Library.AccentName] then
            theme.Accent = AccentPresets[Library.AccentName]
        end
    end
    local material = Library.Settings.Material or "Solid"
    if material == "Solid" then
        theme.WindowTransparency = 0
        theme.HeaderTransparency = 0
        theme.SidebarTransparency = 0
        theme.ContentTransparency = 0
        theme.ElementTransparency = 0
        theme.ElementHoverTransparency = 0
    elseif material == "Matte" then
        theme.WindowTransparency = 0.04
        theme.HeaderTransparency = 0.02
        theme.SidebarTransparency = 0.02
        theme.ContentTransparency = 0.03
        theme.ElementTransparency = 0
        theme.ElementHoverTransparency = 0
    elseif material == "Acrylic" then
        theme.WindowTransparency = clamp(math.max(theme.WindowTransparency, 0.10), 0, 0.30)
        theme.HeaderTransparency = clamp(math.max(theme.HeaderTransparency, 0.07), 0, 0.26)
        theme.SidebarTransparency = clamp(math.max(theme.SidebarTransparency, 0.08), 0, 0.28)
        theme.ContentTransparency = clamp(math.max(theme.ContentTransparency, 0.10), 0, 0.32)
        theme.ElementTransparency = clamp(math.max(theme.ElementTransparency, 0.05), 0, 0.24)
        theme.ElementHoverTransparency = clamp(math.max(theme.ElementHoverTransparency, 0.03), 0, 0.20)
    elseif material == "Ghost" then
        theme.WindowTransparency = clamp(theme.WindowTransparency + 0.20, 0, 0.48)
        theme.HeaderTransparency = clamp(theme.HeaderTransparency + 0.14, 0, 0.42)
        theme.SidebarTransparency = clamp(theme.SidebarTransparency + 0.14, 0, 0.42)
        theme.ContentTransparency = clamp(theme.ContentTransparency + 0.18, 0, 0.50)
        theme.ElementTransparency = clamp(theme.ElementTransparency + 0.10, 0, 0.36)
        theme.ElementHoverTransparency = clamp(theme.ElementHoverTransparency + 0.08, 0, 0.32)
    else -- Glass (default)
        theme.WindowTransparency = clamp(math.max(theme.WindowTransparency, 0.16), 0, 0.34)
        theme.HeaderTransparency = clamp(math.max(theme.HeaderTransparency, 0.10), 0, 0.28)
        theme.SidebarTransparency = clamp(math.max(theme.SidebarTransparency, 0.12), 0, 0.30)
        theme.ContentTransparency = clamp(math.max(theme.ContentTransparency, 0.18), 0, 0.38)
        theme.ElementTransparency = clamp(math.max(theme.ElementTransparency, 0.08), 0, 0.26)
        theme.ElementHoverTransparency = clamp(math.max(theme.ElementHoverTransparency, 0.05), 0, 0.22)
    end
    local extra = (100 - clamp(Library.Settings.Opacity, 55, 100)) / 100 * 0.35
    if extra > 0 then
        for _, key in ipairs({ "WindowTransparency", "HeaderTransparency", "SidebarTransparency", "ContentTransparency", "ElementTransparency", "ElementHoverTransparency" }) do
            theme[key] = clamp((theme[key] or 0) + extra, 0, 0.62)
        end
    end
    return theme
end

-- ============================================================
-- Animated gradient targets (accent bars, toggles, sliders, ...)
-- ============================================================
local GradientPalettes = {
    Accent = nil, -- derived from current accent
    Ocean = { C(34,211,238), C(59,130,246), C(168,85,247) },
    Sunset = { C(251,146,60), C(244,114,182), C(167,139,250) },
    Aurora = { C(74,222,128), C(45,212,191), C(96,165,250), C(167,139,250) },
    Candy = { C(249,168,212), C(244,114,182), C(167,139,250), C(96,165,250) },
    Gold = { C(250,204,21), C(251,146,60), C(248,113,113) },
    Mono = { C(255,255,255), C(200,205,220), C(140,148,170) },
    Rainbow = { C(248,113,113), C(251,191,36), C(74,222,128), C(34,211,238), C(167,139,250) },
}
local GradientPaletteNames = { "Accent", "Ocean", "Sunset", "Aurora", "Candy", "Gold", "Mono", "Rainbow" }
local AnimationStyleNames = { "Flow", "Shine", "Wave", "Pulse", "Aurora", "Rainbow", "Off" }
local function ShiftHue(color, amount)
    local h, s, v = color:ToHSV()
    return Color3.fromHSV((h + amount) % 1, s, v)
end
local function GradientColors()
    local palette = GradientPalettes[Library.Settings.GradientPalette or "Accent"]
    if palette then return palette end
    local accent = EffectiveTheme().Accent
    return { ShiftHue(accent, -0.06), accent, ShiftHue(accent, 0.08) }
end
local function GradientSequence(colors, phase)
    local keypoints = {}
    local count = #colors
    for index = 1, count + 1 do
        local color = colors[((index - 1 + (phase or 0)) % count) + 1]
        table.insert(keypoints, ColorSequenceKeypoint.new((index - 1) / count, color))
    end
    return ColorSequence.new(keypoints)
end
local function SetGradientSequence(entry, key, colors, phase)
    if entry._seqKey == key and entry._seq then return end
    entry._seqKey = key
    entry._seq = GradientSequence(colors, phase)
    entry.Object.Color = entry._seq
end
local function RefreshGradientTarget(entry, timeValue)
    local gradient = entry.Object
    if not gradient or not gradient.Parent then return end
    local style = Library.Settings.AnimationStyle or "Flow"
    local enabled = Library.Settings.GradientEnabled ~= false and style ~= "Off"
        and Library.Settings.Animations ~= false
    local speed = clamp((Library.Settings.AnimationSpeed or 100) / 100, 0.1, 3)
    local t = (timeValue or os.clock()) * speed + (entry.Phase or 0)
    if not entry.Active then
        local theme = EffectiveTheme()
        local key = "inactive:" .. tostring(theme.ElementHoverBg)
        if entry._seqKey ~= key then
            entry._seqKey = key
            entry._seq = ColorSequence.new(theme.ElementHoverBg)
            gradient.Color = entry._seq
        end
        gradient.Offset = Vector2.new(0, 0)
        gradient.Rotation = entry.BaseRotation or 0
        return
    end
    local paletteName = tostring(Library.Settings.GradientPalette or "Accent")
    local accentKey = tostring(EffectiveTheme().Accent)
    if style == "Rainbow" or EffectiveTheme().IsRGB then
        local hue = (t * 0.08) % 1
        local step = math.floor(hue * 100)
        SetGradientSequence(entry, "rainbow:" .. step, {
            Color3.fromHSV(step / 100, 0.75, 1),
            Color3.fromHSV((step / 100 + 0.18) % 1, 0.75, 1),
            Color3.fromHSV((step / 100 + 0.36) % 1, 0.75, 1),
        })
    elseif style == "Aurora" then
        local phase = math.floor(t * 0.7) % 4
        SetGradientSequence(entry, "aurora:" .. phase, GradientPalettes.Aurora, phase)
    elseif style == "Pulse" then
        local colors = GradientColors()
        local pulse = 0.82 + 0.18 * math.sin(t * 2.4)
        local step = math.floor(pulse * 50)
        local scaled = {}
        for _, color in ipairs(colors) do
            table.insert(scaled, Color3.new(
                clamp(color.R * pulse, 0, 1), clamp(color.G * pulse, 0, 1), clamp(color.B * pulse, 0, 1)))
        end
        SetGradientSequence(entry, "pulse:" .. paletteName .. ":" .. accentKey .. ":" .. step, scaled)
    else
        SetGradientSequence(entry, "static:" .. paletteName .. ":" .. accentKey, GradientColors())
    end
    if not enabled then
        gradient.Offset = Vector2.new(0, 0)
        gradient.Rotation = entry.BaseRotation or 0
    elseif style == "Flow" or style == "Shine" or style == "Rainbow" then
        local cycle = (t * 0.22) % 2
        gradient.Offset = Vector2.new(cycle - 1, 0)
        gradient.Rotation = entry.BaseRotation or 0
    elseif style == "Wave" then
        gradient.Offset = Vector2.new(math.sin(t * 1.4) * 0.45, 0)
        gradient.Rotation = (entry.BaseRotation or 0) + math.sin(t * 0.9) * 28
    elseif style == "Aurora" then
        gradient.Offset = Vector2.new(math.sin(t * 0.6) * 0.55, math.cos(t * 0.45) * 0.2)
        gradient.Rotation = (entry.BaseRotation or 0) + math.sin(t * 0.35) * 40
    else
        gradient.Offset = Vector2.new(0, 0)
        gradient.Rotation = entry.BaseRotation or 0
    end
end
local function RefreshAllGradients(timeValue)
    for index = #Library._gradientTargets, 1, -1 do
        local entry = Library._gradientTargets[index]
        if entry.Object and entry.Object.Parent then
            RefreshGradientTarget(entry, timeValue)
        else
            table.remove(Library._gradientTargets, index)
        end
    end
end
local function AddAnimatedGradient(object, rotation, active)
    -- Remove any glass gradient so two gradients never fight.
    for _, child in ipairs(object:GetChildren()) do
        if child:IsA("UIGradient") then child:Destroy() end
    end
    for index = #Library._glass, 1, -1 do
        if Library._glass[index].Parent == object then table.remove(Library._glass, index) end
    end
    pcall(function() object.BackgroundColor3 = C(255, 255, 255) end)
    pcall(function() object.Color = C(255, 255, 255) end)
    local gradient = New("UIGradient", object, {
        Name = "NovaAnimatedGradient",
        Rotation = rotation or 0,
        Transparency = NumberSequence.new(0),
    })
    local entry = {
        Object = gradient, Parent = object,
        BaseRotation = rotation or 0, Active = active ~= false,
        Phase = (#Library._gradientTargets % 16) * 0.29,
    }
    table.insert(Library._gradientTargets, entry)
    RefreshGradientTarget(entry)
    return gradient, entry
end
local function SetGradientActive(object, active)
    for _, entry in ipairs(Library._gradientTargets) do
        if entry.Parent == object then
            entry.Active = active == true
            RefreshGradientTarget(entry)
        end
    end
end
local function RegisterVisualRefresher(callback)
    table.insert(Library._visualRefreshers, callback)
    return callback
end
local function RefreshVisuals()
    for index = #Library._visualRefreshers, 1, -1 do
        local ok = pcall(Library._visualRefreshers[index])
        if not ok then table.remove(Library._visualRefreshers, index) end
    end
end
function Library:GetGradientPalettes()
    local out = {}
    for _, name in ipairs(GradientPaletteNames) do table.insert(out, name) end
    return out
end
function Library:GetAnimationStyles()
    local out = {}
    for _, name in ipairs(AnimationStyleNames) do table.insert(out, name) end
    return out
end
function Library:SetAnimationStyle(name, silent)
    for _, style in ipairs(AnimationStyleNames) do
        if style == name then Library.Settings.AnimationStyle = name end
    end
    RefreshAllGradients()
    if not silent then Library:SaveSettings() end
    return Library.Settings.AnimationStyle
end
function Library:SetGradientPalette(name, silent)
    for _, palette in ipairs(GradientPaletteNames) do
        if palette == name then Library.Settings.GradientPalette = name end
    end
    RefreshAllGradients()
    if not silent then Library:SaveSettings() end
    return Library.Settings.GradientPalette
end
function Library:SetGradientEnabled(state, silent)
    Library.Settings.GradientEnabled = state == true
    RefreshAllGradients()
    if not silent then Library:SaveSettings() end
    return Library.Settings.GradientEnabled
end
function Library:SetAnimationSpeed(percent, silent)
    Library.Settings.AnimationSpeed = clamp(tonumber(percent) or 100, 10, 300)
    RefreshAllGradients()
    if not silent then Library:SaveSettings() end
    return Library.Settings.AnimationSpeed
end
local gradientClock = 0
Connect(RunService.RenderStepped, function(delta)
    gradientClock = gradientClock + (delta or 0.016)
    if gradientClock < 1 / 30 then return end
    gradientClock = 0
    local style = Library.Settings.AnimationStyle or "Flow"
    if Library.Settings.GradientEnabled == false or style == "Off"
        or Library.Settings.Animations == false then
        if not Library._glassReset then
            Library._glassReset = true
            for _, entry in ipairs(Library._glass) do
                if entry.Object and entry.Object.Parent then
                    entry.Object.Offset = Vector2.new(0, 0)
                    entry.Object.Rotation = entry.BaseRotation
                end
            end
            RefreshAllGradients()
        end
        return
    end
    Library._glassReset = false
    RefreshAllGradients()
    local speed = clamp((Library.Settings.AnimationSpeed or 100) / 100, 0.1, 3)
    local now = os.clock() * speed
    for index = #Library._glass, 1, -1 do
        local entry = Library._glass[index]
        if entry.Object and entry.Object.Parent then
            if entry.Animated then
                local t = now + (entry.Phase or 0)
                entry.Object.Offset = Vector2.new(math.sin(t * 0.55) * 0.38, math.cos(t * 0.4) * 0.12)
                entry.Object.Rotation = entry.BaseRotation + math.sin(t * 0.32) * 20
            end
        else
            table.remove(Library._glass, index)
        end
    end
end)


local function RegisterThemeable(object, props)
    table.insert(Library._themeables, { Object = object, Props = props })
    local theme = EffectiveTheme()
    for prop, key in pairs(props) do
        local value = type(key) == "function" and key(theme) or theme[key]
        if value ~= nil then
            pcall(function()
                object[prop] = value
            end)
        end
    end
end

local function MakeLucideIcon(parent, iconName, size, position, colorKey, zIndex)
    local icon = New("ImageLabel", parent, {
        Name = "LucideIcon_" .. tostring(iconName),
        Size = UDim2.new(0, size, 0, size), Position = position,
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1, BorderSizePixel = 0,
        Image = ResolveIcon(iconName), ZIndex = zIndex or 106,
    })
    if colorKey ~= false then
        RegisterThemeable(icon, { ImageColor3 = colorKey or "TextSecondary" })
    end
    return icon
end

local function RegisterRGB(object, prop)
    for _, entry in ipairs(Library._rgb) do
        if entry.Object == object and entry.Prop == prop then
            return
        end
    end
    table.insert(Library._rgb, { Object = object, Prop = prop })
end

local function UnregisterRGB(object, prop)
    for index = #Library._rgb, 1, -1 do
        local entry = Library._rgb[index]
        if entry.Object == object and entry.Prop == prop then
            table.remove(Library._rgb, index)
        end
    end
end

function Library:GetThemes()
    local names = {}
    for name in pairs(Themes) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

function Library:RegisterTheme(name, theme)
    if type(name) ~= "string" or type(theme) ~= "table" then
        return false
    end
    local base = Themes["Nova Hybrid"]
    local merged = {}
    for key, value in pairs(base) do
        merged[key] = theme[key] ~= nil and theme[key] or value
    end
    Themes[name] = merged
    return true
end

local ApplyGlassSettings
function Library:SetTheme(name, silent)
    if not Themes[name] then
        name = "Nova Hybrid"
    end
    Library.CurrentThemeName = name
    local theme = EffectiveTheme()
    for index = #Library._themeables, 1, -1 do
        local entry = Library._themeables[index]
        if entry.Object and entry.Object.Parent then
            local props = {}
            for prop, key in pairs(entry.Props) do
                local value = type(key) == "function" and key(theme) or theme[key]
                if value ~= nil then
                    props[prop] = value
                end
            end
            SetInstant(entry.Object, props)
        else
            table.remove(Library._themeables, index)
        end
    end
    ApplyGlassSettings()
    RefreshAllGradients()
    RefreshVisuals()
    for _, window in ipairs(Library.Windows) do
        if window.UpdateAllTabsVisual then
            window:UpdateAllTabsVisual(true)
        end
        if window.RefreshActiveChip then
            window.RefreshActiveChip(true)
        end
        if window.RefreshBackground then
            window.RefreshBackground()
        end
    end
    if not silent then
        Library:SaveSettings()
    end
end

function Library:SetAccent(name, color)
    Library.AccentName = name or "Theme Default"
    if color then
        Library.AccentOverride = color
    end
    Library:SetTheme(Library.CurrentThemeName)
end

local function ApplyFontSettings()
    for index = #Library._fonts, 1, -1 do
        local entry = Library._fonts[index]
        if entry.Object and entry.Object.Parent then
            entry.Object.Font = Font(entry.Weight)
        else
            table.remove(Library._fonts, index)
        end
    end
end

local function ApplyCornerSettings()
    for index = #Library._corners, 1, -1 do
        local entry = Library._corners[index]
        if entry.Object and entry.Object.Parent then
            entry.Object.CornerRadius = UDim.new(0, entry.Fixed and entry.Radius
                or entry.Radius * (Library.Settings.CornerScale / 100))
        else
            table.remove(Library._corners, index)
        end
    end
end

ApplyGlassSettings = function()
    for index = #Library._glass, 1, -1 do
        local entry = Library._glass[index]
        if entry.Object and entry.Object.Parent then
            entry.Object.Color = GlassShadeSequence(entry.Strength)
            entry.Object.Transparency = NumberSequence.new(0)
        else
            table.remove(Library._glass, index)
        end
    end
end

local MaterialNames = { "Solid", "Matte", "Acrylic", "Glass", "Ghost" }
function Library:GetMaterials()
    local out = {}
    for _, name in ipairs(MaterialNames) do
        table.insert(out, name)
    end
    return out
end

function Library:SetMaterial(name, silent)
    local valid = false
    for _, material in ipairs(MaterialNames) do
        if material == name then
            valid = true
        end
    end
    Library.Settings.Material = valid and name or "Glass"
    ApplyGlassSettings()
    Library:SetTheme(Library.CurrentThemeName, true)
    if not silent then
        Library:SaveSettings()
    end
end

-- ============================================================
-- Filesystem + config serialization
-- ============================================================
local function HasFS()
    return type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
end

local function EnsureFolder(path)
    if type(makefolder) == "function" and type(isfolder) == "function" then
        pcall(function()
            if not isfolder(path) then
                makefolder(path)
            end
        end)
    end
end

local function SanitizeName(name)
    name = tostring(name or "default"):gsub("[^%w%-%_ ]", ""):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then
        name = "default"
    end
    return name:sub(1, 48)
end

local function SerializeValue(value)
    local valueType = typeof(value)
    if valueType == "Color3" then
        return { __type = "Color3", R = value.R, G = value.G, B = value.B }
    elseif valueType == "EnumItem" then
        return { __type = "Enum", EnumType = tostring(value.EnumType), Name = value.Name }
    elseif type(value) == "table" then
        local copy = {}
        for key, item in pairs(value) do
            copy[key] = SerializeValue(item)
        end
        return copy
    elseif type(value) == "boolean" or type(value) == "number" or type(value) == "string" then
        return value
    end
    return nil
end

local function DeserializeValue(value)
    if type(value) == "table" then
        if value.__type == "Color3" then
            return Color3.new(value.R or 1, value.G or 1, value.B or 1)
        elseif value.__type == "Enum" then
            local ok, result = pcall(function()
                return Enum[value.EnumType][value.Name]
            end)
            return ok and result or nil
        end
        local copy = {}
        for key, item in pairs(value) do
            copy[key] = DeserializeValue(item)
        end
        return copy
    end
    return value
end

local function ConfigPath(name)
    return Library._configFolder .. "/configs/" .. SanitizeName(name) .. ".json"
end

local function SettingsPath()
    return Library._configFolder .. "/settings.json"
end

-- Config system (pattern shared by Luna / MacLib / Sirius / uwuware /
-- Drawing menu): one JSON file per profile, a flags registry, an
-- autoload.txt pointer, and pending values for flags that do not
-- exist yet when a profile is loaded. Nothing here depends on the
-- Settings tab UI, so it stays stable even if the UI changes.
Library._pendingConfig = {}
Library._configIgnore = {}
Library._loadingConfig = false

local function EnsureConfigFolders()
    EnsureFolder(Library._configFolder)
    EnsureFolder(Library._configFolder .. "/configs")
end

local function AutoloadPath()
    return Library._configFolder .. "/autoload.txt"
end

local function IsIgnoredFlag(flag)
    return type(flag) ~= "string" or flag:find("^__") ~= nil
        or Library._configIgnore[flag] == true
end

function Library:IgnoreConfigFlag(flag)
    Library._configIgnore[flag] = true
end

function Library:GetConfigTable(name)
    local flags = {}
    for flag, controller in pairs(Library.Flags) do
        if not IsIgnoredFlag(flag) and controller.GetValue then
            local ok, value = pcall(controller.GetValue)
            if ok then flags[flag] = SerializeValue(value) end
        end
    end
    return {
        __meta = {
            Library = "LouisHubUI",
            Version = Library.Version,
            Name = SanitizeName(name or Library._configName),
            SavedAt = os.time(),
        },
        Flags = flags,
    }
end

function Library:ExportConfig(name)
    local ok, encoded = pcall(function()
        return HttpService:JSONEncode(Library:GetConfigTable(name))
    end)
    return ok and encoded or "{}"
end

function Library:ApplyConfigTable(data)
    if type(data) ~= "table" then return false, 0, 0 end
    -- New format wraps flags; old flat format still loads.
    local flags = type(data.Flags) == "table" and data.Flags or data
    local keys = {}
    for flag in pairs(flags) do
        if not IsIgnoredFlag(flag) then table.insert(keys, flag) end
    end
    table.sort(keys)
    local applied, pending = 0, 0
    Library._loadingConfig = true
    for _, flag in ipairs(keys) do
        local controller = Library.Flags[flag]
        if controller and controller.Set then
            local ok = pcall(function()
                controller:Set(DeserializeValue(flags[flag]), true, false)
            end)
            if ok then applied = applied + 1 end
        else
            -- Component not created yet: apply when it registers.
            Library._pendingConfig[flag] = flags[flag]
            pending = pending + 1
        end
    end
    Library._loadingConfig = false
    return true, applied, pending
end

function Library:ImportConfig(json)
    if type(json) ~= "string" or json == "" then return false end
    local ok, decoded = pcall(function()
        return HttpService:JSONDecode(json)
    end)
    if not ok or type(decoded) ~= "table" then return false end
    local appliedOk = Library:ApplyConfigTable(decoded)
    return appliedOk
end

function Library:SaveConfig(name, silent)
    name = SanitizeName(name or Library._configName)
    if not HasFS() then
        if not silent then
            Library:Notify({ Title = "Config", Content = "Executor tidak mendukung filesystem.", Type = "Error" })
        end
        return false
    end
    EnsureConfigFolders()
    local encoded = Library:ExportConfig(name)
    local ok = pcall(function() writefile(ConfigPath(name), encoded) end)
    if ok then
        Library._configName = name
        Library:SaveSettings()
    end
    if not silent then
        Library:Notify({
            Title = "Config",
            Content = ok and ("Saved profile: " .. name) or ("Failed to save profile: " .. name),
            Type = ok and "Success" or "Error",
        })
    end
    return ok
end

function Library:LoadConfig(name, silent)
    name = SanitizeName(name or Library._configName)
    if not HasFS() or not isfile(ConfigPath(name)) then
        if not silent then
            Library:Notify({ Title = "Config", Content = "Profile not found: " .. name, Type = "Warning" })
        end
        return false
    end
    local ok, content = pcall(function() return readfile(ConfigPath(name)) end)
    if not ok or not Library:ImportConfig(content) then
        if not silent then
            Library:Notify({ Title = "Config", Content = "Failed to load profile: " .. name, Type = "Error" })
        end
        return false
    end
    Library._configName = name
    Library:SaveSettings()
    if not silent then
        Library:Notify({ Title = "Config", Content = "Loaded profile: " .. name, Type = "Success" })
    end
    return true
end

function Library:ListConfigs()
    local names, seen = {}, {}
    if type(listfiles) == "function" and HasFS() then
        EnsureConfigFolders()
        local ok, files = pcall(function()
            return listfiles(Library._configFolder .. "/configs")
        end)
        if ok and type(files) == "table" then
            for _, path in ipairs(files) do
                local name = tostring(path):match("([^/\\]+)%.json$")
                if name and not seen[name] then
                    seen[name] = true
                    table.insert(names, name)
                end
            end
        end
    end
    table.sort(names)
    return names
end

function Library:DeleteConfig(name, silent)
    name = SanitizeName(name or Library._configName)
    if not HasFS() or not isfile(ConfigPath(name)) then
        if not silent then
            Library:Notify({ Title = "Config", Content = "Profile not found: " .. name, Type = "Warning" })
        end
        return false
    end
    local ok = pcall(function()
        if delfile then delfile(ConfigPath(name))
        elseif deletefile then deletefile(ConfigPath(name))
        else error("No delete function") end
    end)
    if ok then
        if Library:GetAutoload() == name then Library:SetAutoload(nil) end
        if Library._configName == name then
            Library._configName = "default"
            Library:SaveSettings()
        end
    end
    if not silent then
        Library:Notify({
            Title = "Config",
            Content = ok and ("Deleted profile: " .. name) or "Failed to delete profile.",
            Type = ok and "Success" or "Error",
        })
    end
    return ok
end

function Library:ConfigExists(name)
    name = SanitizeName(name or Library._configName)
    return HasFS() and isfile(ConfigPath(name)) == true
end

function Library:GetAutoload()
    if Library._autoloadName ~= nil then
        return Library._autoloadName ~= "" and Library._autoloadName or nil
    end
    if HasFS() and isfile(AutoloadPath()) then
        local ok, content = pcall(function() return readfile(AutoloadPath()) end)
        if ok and type(content) == "string" then
            content = content:gsub("^%s+", ""):gsub("%s+$", "")
            Library._autoloadName = content
            return content ~= "" and SanitizeName(content) or nil
        end
    end
    Library._autoloadName = ""
    return nil
end

function Library:SetAutoload(name)
    if not HasFS() then return false end
    EnsureConfigFolders()
    if name == nil or name == "" then
        Library._autoloadName = ""
        pcall(function()
            if isfile(AutoloadPath()) then
                if delfile then delfile(AutoloadPath())
                elseif deletefile then deletefile(AutoloadPath()) end
            end
        end)
        return true
    end
    name = SanitizeName(name)
    local ok = pcall(function() writefile(AutoloadPath(), name) end)
    if ok then Library._autoloadName = name end
    return ok
end

function Library:_LoadAutoload(options)
    if Library._autoloadLoaded then return false end
    Library._autoloadLoaded = true
    options = options or {}
    local autoload = Library:GetAutoload()
    if autoload and Library:ConfigExists(autoload) then
        return Library:LoadConfig(autoload, true)
    end
    if options.AutoLoadConfig and Library:ConfigExists(Library._configName) then
        return Library:LoadConfig(Library._configName, true)
    end
    return false
end

function Library:ResetConfig()
    local count = 0
    Library._loadingConfig = true
    for flag, controller in pairs(Library.Flags) do
        if not IsIgnoredFlag(flag) and controller._defaultValue ~= nil and controller.Set then
            local ok = pcall(function()
                controller:Set(controller._defaultValue, true, false)
            end)
            if ok then count = count + 1 end
        end
    end
    Library._loadingConfig = false
    return count
end

function Library:SaveSettings()
    if not HasFS() then
        return false
    end
    EnsureFolder(Library._configFolder)
    local data = {
        Theme = Library.CurrentThemeName,
        AccentName = Library.AccentName,
        AccentOverride = SerializeValue(Library.AccentOverride),
        ConfigName = Library._configName,
        Settings = Library.Settings,
    }
    return pcall(function()
        writefile(SettingsPath(), HttpService:JSONEncode(data))
    end)
end

function Library:LoadSettings()
    if not HasFS() or not isfile(SettingsPath()) then
        return false
    end
    local ok, decoded = pcall(function()
        return HttpService:JSONDecode(readfile(SettingsPath()))
    end)
    if not ok or type(decoded) ~= "table" then
        return false
    end
    if type(decoded.Theme) == "string" and Themes[decoded.Theme] then
        Library.CurrentThemeName = decoded.Theme
    end
    if type(decoded.AccentName) == "string" then
        Library.AccentName = decoded.AccentName
    end
    Library.AccentOverride = DeserializeValue(decoded.AccentOverride)
    if type(decoded.ConfigName) == "string" then
        Library._configName = SanitizeName(decoded.ConfigName)
    end
    if type(decoded.Settings) == "table" then
        for key, value in pairs(decoded.Settings) do
            if Library.Settings[key] ~= nil and type(value) == type(Library.Settings[key]) then
                Library.Settings[key] = value
            end
        end
        if decoded.Settings.SettingsVersion ~= 32 then
            -- V3.2 migration: old Solid/fixed-size defaults become Glass + Auto.
            Library.Settings.Material = "Glass"
            Library.Settings.DisplayMode = "Auto"
            Library.Settings.Language = NormalizeLanguage(Library.Settings.Language)
            Library.Settings.Columns = clamp(tonumber(Library.Settings.Columns) or 2, 1, 4)
            Library.Settings.Opacity = math.max(85, tonumber(Library.Settings.Opacity) or 100)
            Library.Settings.SettingsVersion = 32
        end
    end
    Library.Settings.Language = NormalizeLanguage(Library.Settings.Language)
    Library.Settings.Columns = clamp(math.floor(tonumber(Library.Settings.Columns) or 2), 1, 4)
    Library.Settings.Opacity = clamp(tonumber(Library.Settings.Opacity) or 100, 55, 100)
    Library.Settings.Scale = clamp(tonumber(Library.Settings.Scale) or 100, 70, 125)
    return true
end

function Library:_QueueSave()
    if not Library._autoSave or Library._saveQueued or Library._loadingConfig then
        return
    end
    Library._saveQueued = true
    task.delay(0.6, function()
        Library._saveQueued = false
        Library:SaveConfig(Library._configName, true)
    end)
end

function Library:GetFlagValue(flag)
    local controller = Library.Flags[flag]
    if controller and controller.GetValue then
        return controller:GetValue()
    end
    return nil
end

-- ============================================================
-- GUI root + overlays
-- ============================================================
local MainGui = nil
local function GetGuiParent()
    local ok, hui = pcall(function()
        return gethui and gethui()
    end)
    if ok and hui then
        return hui
    end
    local coreOk, coreGui = pcall(function()
        return game:GetService("CoreGui")
    end)
    if coreOk and coreGui then
        return coreGui
    end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local function GetMainGui()
    if MainGui and MainGui.Parent then
        return MainGui
    end
    local parent = GetGuiParent()
    local old = parent:FindFirstChild("NovaUI")
    if old then
        old:Destroy()
    end
    MainGui = New("ScreenGui", parent, {
        Name = "NovaUI",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 100,
    })
    return MainGui
end

local NotifyHolder = nil
local function RefreshNotifyHolder()
    if not NotifyHolder then
        return
    end
    local position = Library.Settings.NotificationPosition
    local layout = NotifyHolder:FindFirstChildOfClass("UIListLayout")
    if position == "TopRight" then
        NotifyHolder.AnchorPoint = Vector2.new(1, 0)
        NotifyHolder.Position = UDim2.new(1, -16, 0, 16)
        layout.VerticalAlignment = Enum.VerticalAlignment.Top
    elseif position == "TopLeft" then
        NotifyHolder.AnchorPoint = Vector2.new(0, 0)
        NotifyHolder.Position = UDim2.new(0, 16, 0, 16)
        layout.VerticalAlignment = Enum.VerticalAlignment.Top
    elseif position == "BottomLeft" then
        NotifyHolder.AnchorPoint = Vector2.new(0, 1)
        NotifyHolder.Position = UDim2.new(0, 16, 1, -16)
        layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
    else
        NotifyHolder.AnchorPoint = Vector2.new(1, 1)
        NotifyHolder.Position = UDim2.new(1, -16, 1, -16)
        layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
    end
end

local function GetNotifyHolder()
    if NotifyHolder and NotifyHolder.Parent then
        return NotifyHolder
    end
    NotifyHolder = New("Frame", GetMainGui(), {
        Name = "Notifications",
        Size = UDim2.new(0, 310, 1, -32),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 900,
    })
    New("UIListLayout", NotifyHolder, {
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
    })
    RefreshNotifyHolder()
    return NotifyHolder
end

local NotifyColors = {
    Success = C(74, 222, 128),
    Error = C(248, 113, 113),
    Warning = C(251, 191, 36),
    Info = nil,
}

function Library:Notify(options, content, duration)
    if type(options) == "string" then
        options = { Title = options, Content = content, Duration = duration }
    end
    options = options or {}
    local titleEnglish, titleIndonesian = LocalizedOption(options, { "Title", "Name" }, "LouisHub UI")
    local contentEnglish, contentIndonesian = LocalizedOption(options, { "Content", "Description" }, "")
    local actionEnglish, actionIndonesian = LocalizedPairFromOptions(options, { "ActionText" })
    local holder = GetNotifyHolder()
    local theme = EffectiveTheme()
    local accent = NotifyColors[options.Type] or theme.Accent
    local height = actionEnglish ~= nil and 86 or 68
    local frame = New("Frame", holder, {
        Size = UDim2.new(1, 0, 0, height),
        BackgroundColor3 = theme.HeaderBg,
        BackgroundTransparency = math.min(theme.HeaderTransparency + 0.04, 0.38),
        BorderSizePixel = 0,
        ClipsDescendants = true,
        LayoutOrder = math.floor(os.clock() * 1000) % 100000000,
        ZIndex = 901,
    })
    AddCorner(frame, 14)
    AddGlass(frame, 120, 0.92)
    RegisterThemeable(frame, {
        BackgroundColor3 = "HeaderBg",
        BackgroundTransparency = function(current)
            return math.min(current.HeaderTransparency + 0.04, 0.38)
        end,
    })
    local stroke = AddStroke(frame, 1, 0.35)
    AddAnimatedGradient(stroke, 0, true)
    local bar = New("Frame", frame, {
        Size = UDim2.new(0, 5, 1, -16),
        Position = UDim2.new(0, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundColor3 = accent,
        BorderSizePixel = 0,
        ZIndex = 902,
    })
    AddCorner(bar, 99)
    if not NotifyColors[options.Type] then
        AddAnimatedGradient(bar, 90, true)
        RegisterThemeable(bar, {
            BackgroundColor3 = function(current)
                return current.IsRGB and bar.BackgroundColor3 or current.Accent
            end,
        })
    end
    local title = New("TextLabel", frame, {
        Size = UDim2.new(1, -52, 0, 20),
        Position = UDim2.new(0, 16, 0, 9),
        BackgroundTransparency = 1,
        Text = LocalizeString(titleEnglish, titleIndonesian),
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 902,
    })
    RegisterFont(title, "Bold")
    RegisterThemeable(title, { TextColor3 = "TextPrimary" })
    local titleEntry = RegisterLocalized(title, "Text", titleEnglish, titleIndonesian)
    local body = New("TextLabel", frame, {
        Size = UDim2.new(1, -52, 0, 28),
        Position = UDim2.new(0, 16, 0, 30),
        BackgroundTransparency = 1,
        Text = LocalizeString(contentEnglish, contentIndonesian),
        TextSize = 10,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        ZIndex = 902,
    })
    RegisterFont(body, "Regular")
    RegisterThemeable(body, { TextColor3 = "TextSecondary" })
    local bodyEntry = RegisterLocalized(body, "Text", contentEnglish, contentIndonesian)
    local close = New("TextButton", frame, {
        Size = UDim2.new(0, 24, 0, 24),
        Position = UDim2.new(1, -32, 0, 8),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 903,
    })
    for _, rotation in ipairs({ 45, -45 }) do
        local bar = New("Frame", close, {
            Size = UDim2.new(0, 12, 0, 2),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Rotation = rotation,
            BorderSizePixel = 0, ZIndex = 904,
        })
        AddCorner(bar, 99)
        RegisterThemeable(bar, { BackgroundColor3 = "TextSecondary" })
    end
    local progressTrack = New("Frame", frame, {
        Name = "ProgressTrack",
        Size = UDim2.new(1, -28, 0, 3),
        Position = UDim2.new(0, 14, 1, -7),
        BorderSizePixel = 0, ClipsDescendants = true,
        ZIndex = 902,
    })
    AddCorner(progressTrack, 99)
    RegisterThemeable(progressTrack, {
        BackgroundColor3 = "ElementStroke",
        BackgroundTransparency = function() return 0.62 end,
    })
    local progress = New("Frame", progressTrack, {
        Size = UDim2.new(1, 0, 1, 0),
        Position = UDim2.new(0, 0, 0, 0),
        BackgroundColor3 = accent,
        BorderSizePixel = 0,
        ZIndex = 903,
    })
    AddCorner(progress, 99)
    if not NotifyColors[options.Type] then
        AddAnimatedGradient(progress, 0, true)
    end
    local closed = false
    local controller = { Instance = frame, Title = title, Body = body }
    function controller:SetTitle(text, textID)
        titleEntry = SetLocalizedEntry(titleEntry, title, "Text", text, textID)
        return controller
    end
    function controller:SetContent(text, textID)
        bodyEntry = SetLocalizedEntry(bodyEntry, body, "Text", text, textID)
        return controller
    end
    function controller:Close()
        if closed then
            return
        end
        closed = true
        Tween(frame, 0.3, { Size = UDim2.new(1, 40, 0, height), BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        task.delay(0.32, function()
            if frame.Parent then
                frame:Destroy()
            end
        end)
    end
    close.MouseButton1Click:Connect(function()
        controller:Close()
    end)
    if actionEnglish ~= nil then
        local action = New("TextButton", frame, {
            Size = UDim2.new(0, 110, 0, 24),
            Position = UDim2.new(0, 16, 1, -32),
            Text = LocalizeString(actionEnglish, actionIndonesian),
            TextSize = 10,
            AutoButtonColor = false,
            BorderSizePixel = 0,
            ZIndex = 903,
        })
        AddCorner(action, 9)
        RegisterFont(action, "Bold")
        local actionEntry = RegisterLocalized(action, "Text", actionEnglish, actionIndonesian)
        controller.ActionButton = action
        function controller:SetActionText(text, textID)
            actionEntry = SetLocalizedEntry(actionEntry, action, "Text", text, textID)
            return controller
        end
        RegisterThemeable(action, {
            BackgroundColor3 = "ElementBg",
            BackgroundTransparency = "ElementTransparency",
            TextColor3 = "TextPrimary",
        })
        action.MouseButton1Click:Connect(function()
            SafeCallback(options.ActionCallback)
            controller:Close()
        end)
    end
    local scale = AddScale(frame)
    scale.Scale = 0.92
    Tween(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Quint)
    local life = tonumber(options.Duration) or 3.5
    if life > 0 then
        Tween(progress, life, { Size = UDim2.new(0, 0, 1, 0) }, Enum.EasingStyle.Linear)
        task.delay(life, function()
            controller:Close()
        end)
    end
    return controller
end
Library.Notification = Library.Notify

local function CreateModal(titleText, bodyText, width, height, titleID, bodyID)
    local gui = GetMainGui()
    local theme = EffectiveTheme()
    local overlay = New("Frame", gui, {
        Name = "LouisHubModal",
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = C(5, 6, 10),
        BackgroundTransparency = 0.42,
        BorderSizePixel = 0,
        ZIndex = 950,
    })
    local card = New("Frame", overlay, {
        Size = UDim2.new(0, width or 380, 0, height or 210),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = theme.HeaderBg,
        BackgroundTransparency = math.min(theme.HeaderTransparency + 0.03, 0.36),
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 951,
    })
    AddCorner(card, 20)
    AddGlass(card, 120, 0.92)
    RegisterThemeable(card, {
        BackgroundColor3 = "HeaderBg",
        BackgroundTransparency = function(current)
            return math.min(current.HeaderTransparency + 0.03, 0.36)
        end,
    })
    local stroke = AddStroke(card, 1.2, 0.3)
    AddAnimatedGradient(stroke, 0, true)
    local title = New("TextLabel", card, {
        Size = UDim2.new(1, -36, 0, 28),
        Position = UDim2.new(0, 18, 0, 16),
        BackgroundTransparency = 1,
        Text = tostring(titleText or "LouisHub UI"),
        TextSize = 16,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 952,
    })
    RegisterFont(title, "Bold")
    RegisterThemeable(title, { TextColor3 = "TextPrimary" })
    local body = New("TextLabel", card, {
        Size = UDim2.new(1, -36, 0, 64),
        Position = UDim2.new(0, 18, 0, 48),
        BackgroundTransparency = 1,
        Text = tostring(bodyText or ""),
        TextSize = 11,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        ZIndex = 952,
    })
    RegisterFont(body, "Regular")
    RegisterThemeable(body, { TextColor3 = "TextSecondary" })
    local scale = AddScale(card)
    scale.Scale = 0.92
    Tween(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Quint)
    EnableDrag(card, card)
    local titleEntry = RegisterLocalized(title, "Text", titleText or "LouisHub UI", titleID)
    local bodyEntry = RegisterLocalized(body, "Text", bodyText or "", bodyID)
    local modal = { Overlay = overlay, Card = card, Title = title, Body = body }
    function modal:SetTitle(text, textID)
        titleEntry = SetLocalizedEntry(titleEntry, title, "Text", text, textID)
        return modal
    end
    function modal:SetBody(text, textID)
        bodyEntry = SetLocalizedEntry(bodyEntry, body, "Text", text, textID)
        return modal
    end
    modal.SetContent = modal.SetBody
    function modal:Close()
        Tween(overlay, 0.22, { BackgroundTransparency = 1 })
        Tween(scale, 0.22, { Scale = 0.94 })
        task.delay(0.24, function()
            if overlay.Parent then
                overlay:Destroy()
            end
        end)
    end
    return modal
end

local function ModalButton(card, text, position, size, primary, callback, textID)
    local button = New("TextButton", card, {
        Size = size,
        Position = position,
        Text = text,
        TextSize = 11,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        ZIndex = 953,
    })
    AddCorner(button, 12)
    AddGlass(button, 115, 0.92)
    RegisterFont(button, "Bold")
    if primary then
        RegisterRGB(button, "BackgroundColor3")
        RegisterThemeable(button, {
            BackgroundColor3 = function(theme)
                return theme.IsRGB and button.BackgroundColor3 or theme.Accent
            end,
            BackgroundTransparency = function()
                return 0.06
            end,
            TextColor3 = function()
                return C(255, 255, 255)
            end,
        })
    else
        RegisterThemeable(button, {
            BackgroundColor3 = "ElementBg",
            BackgroundTransparency = "ElementTransparency",
            TextColor3 = "TextPrimary",
        })
    end
    RegisterLocalized(button, "Text", text, textID)
    local scale = AddScale(button)
    AddHover(button, scale, 1.04)
    AddPress(button, scale)
    button.MouseButton1Click:Connect(callback)
    return button
end

function Library:Dialog(options)
    options = options or {}
    local title, titleID = LocalizedOption(options, { "Title", "Name" }, "Confirm")
    local content, contentID = LocalizedOption(options, { "Content", "Description" }, "")
    local cancel, cancelID = LocalizedOption(options, { "CancelText" }, "Cancel")
    local confirm, confirmID = LocalizedOption(options, { "ConfirmText" }, "Confirm")
    local modal = CreateModal(title, content, 380, 205, titleID, contentID)
    ModalButton(modal.Card, cancel, UDim2.new(0, 18, 1, -58), UDim2.new(0.5, -27, 0, 40), false, function()
        modal:Close()
        SafeCallback(options.Callback, false)
    end, cancelID)
    ModalButton(modal.Card, confirm, UDim2.new(0.5, 9, 1, -58), UDim2.new(0.5, -27, 0, 40), true, function()
        modal:Close()
        SafeCallback(options.Callback, true)
    end, confirmID)
    return modal
end
Library.MessageBox = Library.Dialog

function Library:Prompt(options)
    options = options or {}
    local title, titleID = LocalizedOption(options, { "Title", "Name" }, "Input")
    local content, contentID = LocalizedOption(options, { "Content", "Description" }, "")
    local placeholder, placeholderID = LocalizedOption(options, { "Placeholder" }, "Type here...")
    local cancel, cancelID = LocalizedOption(options, { "CancelText" }, "Cancel")
    local confirm, confirmID = LocalizedOption(options, { "ConfirmText" }, "Submit")
    local modal = CreateModal(title, content, 400, 245, titleID, contentID)
    local input = New("TextBox", modal.Card, {
        Size = UDim2.new(1, -36, 0, 40),
        Position = UDim2.new(0, 18, 0, 118),
        Text = tostring(options.Default or ""),
        PlaceholderText = LocalizeString(placeholder, placeholderID),
        TextSize = 11,
        ClearTextOnFocus = false,
        BorderSizePixel = 0,
        ZIndex = 953,
    })
    AddCorner(input, 12)
    RegisterFont(input, "Medium")
    RegisterThemeable(input, {
        BackgroundColor3 = "ElementBg",
        BackgroundTransparency = "ElementTransparency",
        TextColor3 = "TextPrimary",
        PlaceholderColor3 = "TextDark",
    })
    New("UIPadding", input, { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) })
    RegisterLocalized(input, "PlaceholderText", placeholder, placeholderID)
    modal.Input = input
    ModalButton(modal.Card, cancel, UDim2.new(0, 18, 1, -58), UDim2.new(0.5, -27, 0, 40), false, function()
        modal:Close()
        SafeCallback(options.Callback, nil)
    end, cancelID)
    ModalButton(modal.Card, confirm, UDim2.new(0.5, 9, 1, -58), UDim2.new(0.5, -27, 0, 40), true, function()
        local value = input.Text
        modal:Close()
        SafeCallback(options.Callback, value)
    end, confirmID)
    task.defer(function()
        input:CaptureFocus()
    end)
    return modal
end

function Library:KeySystem(options)
    options = options or {}
    local title, titleID = LocalizedOption(options, { "Title", "Name" }, "Key System")
    local content, contentID = LocalizedOption(options, { "Content", "Description" }, "Enter your key to continue.")
    local placeholder, placeholderID = LocalizedOption(options, { "Placeholder" }, "Enter key...")
    local getKey, getKeyID = LocalizedOption(options, { "GetKeyText" }, "Get Key")
    local submit, submitID = LocalizedOption(options, { "SubmitText" }, "Submit Key")
    local copied, copiedID = LocalizedOption(options, { "CopiedText" }, "Key link copied to clipboard.")
    local invalid, invalidID = LocalizedOption(options, { "InvalidText" }, "Invalid key. Try again.")
    local modal = CreateModal(title, content, 420, 275, titleID, contentID)
    local input = New("TextBox", modal.Card, {
        Size = UDim2.new(1, -36, 0, 42),
        Position = UDim2.new(0, 18, 0, 118),
        Text = "",
        PlaceholderText = LocalizeString(placeholder, placeholderID),
        TextSize = 11,
        ClearTextOnFocus = false,
        BorderSizePixel = 0,
        ZIndex = 953,
    })
    AddCorner(input, 12)
    RegisterFont(input, "Medium")
    RegisterThemeable(input, {
        BackgroundColor3 = "ElementBg",
        BackgroundTransparency = "ElementTransparency",
        TextColor3 = "TextPrimary",
        PlaceholderColor3 = "TextDark",
    })
    New("UIPadding", input, { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) })
    local status = New("TextLabel", modal.Card, {
        Size = UDim2.new(1, -36, 0, 18),
        Position = UDim2.new(0, 18, 0, 166),
        BackgroundTransparency = 1,
        Text = "",
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 953,
    })
    RegisterFont(status, "Medium")
    status.TextColor3 = C(248, 113, 113)
    RegisterLocalized(input, "PlaceholderText", placeholder, placeholderID)
    modal.Input, modal.Status = input, status
    local statusEntry = nil
    local function SetStatus(text, textID, color)
        statusEntry = SetLocalizedEntry(statusEntry, status, "Text", text, textID)
        if color then status.TextColor3 = color end
    end
    modal.SetStatus = SetStatus
    local function Validate(key)
        if options.Validate then
            local ok, result = pcall(options.Validate, key)
            return ok and result == true
        end
        for _, valid in ipairs(options.Keys or {}) do
            if key == valid then
                return true
            end
        end
        return false
    end
    if options.SaveKey ~= false and HasFS() then
        EnsureFolder(Library._configFolder)
        local keyPath = Library._configFolder .. "/key.txt"
        if isfile(keyPath) then
            local ok, saved = pcall(function()
                return readfile(keyPath)
            end)
            if ok and Validate(saved) then
                modal:Close()
                SafeCallback(options.Callback, true, saved)
                return modal
            end
        end
    end
    ModalButton(modal.Card, getKey, UDim2.new(0, 18, 1, -58), UDim2.new(0.5, -27, 0, 40), false, function()
        if options.GetKeyLink and setclipboard then
            pcall(setclipboard, options.GetKeyLink)
            SetStatus(copied, copiedID, C(74, 222, 128))
        end
        SafeCallback(options.OnGetKey)
    end, getKeyID)
    ModalButton(modal.Card, submit, UDim2.new(0.5, 9, 1, -58), UDim2.new(0.5, -27, 0, 40), true, function()
        local key = input.Text
        if Validate(key) then
            if options.SaveKey ~= false and HasFS() then
                pcall(function()
                    EnsureFolder(Library._configFolder)
                    writefile(Library._configFolder .. "/key.txt", key)
                end)
            end
            modal:Close()
            SafeCallback(options.Callback, true, key)
        else
            SetStatus(invalid, invalidID, C(248, 113, 113))
            SafeCallback(options.Callback, false, key)
        end
    end, submitID)
    return modal
end

function Library:DiscordPrompt(options)
    options = options or {}
    local title, titleID = LocalizedOption(options, { "Title", "Name" }, "Join Discord")
    local content, contentID = LocalizedOption(options, { "Content", "Description" },
        "Copy the Discord invite link to your clipboard?")
    local confirm, confirmID = LocalizedOption(options, { "ConfirmText" }, "Copy Invite")
    local cancel, cancelID = LocalizedOption(options, { "CancelText" }, "Later")
    local copied, copiedID = LocalizedOption(options, { "CopiedText" }, "Invite copied to clipboard.")
    return Library:Dialog({
        Title = title, TitleID = titleID,
        Content = content, ContentID = contentID,
        ConfirmText = confirm, ConfirmTextID = confirmID,
        CancelText = cancel, CancelTextID = cancelID,
        Callback = function(confirmed)
            if confirmed and options.Invite and setclipboard then
                pcall(setclipboard, options.Invite)
                Library:Notify({
                    Title = "Discord", Content = copied, ContentID = copiedID, Type = "Success",
                })
            end
            SafeCallback(options.Callback, confirmed)
        end,
    })
end

function Library:Changelog(options)
    options = options or {}
    local title, titleID = LocalizedOption(options, { "Title", "Name" }, "Changelog")
    local close, closeID = LocalizedOption(options, { "CloseText" }, "Close")
    local englishLines, indonesianLines = {}, {}
    for index, item in ipairs(options.Items or {}) do
        local itemID = type(options.ItemsID) == "table" and options.ItemsID[index] or nil
        local english, indonesian = LocalizedPair(item, itemID)
        table.insert(englishLines, "•  " .. english)
        table.insert(indonesianLines, "•  " .. indonesian)
    end
    local modal = CreateModal(title, table.concat(englishLines, "\n"), 430, 320,
        titleID, table.concat(indonesianLines, "\n"))
    modal.Body.Size = UDim2.new(1, -36, 1, -130)
    ModalButton(modal.Card, close, UDim2.new(0, 18, 1, -58), UDim2.new(1, -36, 0, 40), true, function()
        modal:Close()
        SafeCallback(options.Callback)
    end, closeID)
    return modal
end

local WatermarkController = nil
function Library:Watermark(text, textID)
    if WatermarkController and WatermarkController.Frame.Parent then
        WatermarkController:SetText(text, textID)
        WatermarkController:SetVisible(true)
        return WatermarkController
    end
    local theme = EffectiveTheme()
    local frame = New("Frame", GetMainGui(), {
        Name = "LouisHubWatermark",
        Size = UDim2.new(0, 250, 0, 38),
        Position = UDim2.new(0, 16, 0, 16),
        BackgroundColor3 = theme.HeaderBg,
        BackgroundTransparency = math.min(theme.HeaderTransparency + 0.05, 0.4),
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 800,
    })
    AddCorner(frame, 13)
    AddGlass(frame, 118, 0.92)
    RegisterThemeable(frame, {
        BackgroundColor3 = "HeaderBg",
        BackgroundTransparency = function(current)
            return math.min(current.HeaderTransparency + 0.05, 0.4)
        end,
    })
    local stroke = AddStroke(frame, 1, 0.35)
    AddAnimatedGradient(stroke, 0, true)
    local avatar = New("ImageLabel", frame, {
        Size = UDim2.new(0, 26, 0, 26),
        Position = UDim2.new(0, 6, 0.5, -13),
        BorderSizePixel = 0,
        Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=150&h=150",
        ZIndex = 801,
    })
    AddCorner(avatar, 9)
    local label = New("TextLabel", frame, {
        Size = UDim2.new(1, -44, 1, 0),
        Position = UDim2.new(0, 38, 0, 0),
        BackgroundTransparency = 1,
        Text = LocalizeString(text or "LouisHub UI", textID),
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 801,
    })
    RegisterFont(label, "Bold")
    RegisterThemeable(label, { TextColor3 = "TextPrimary" })
    EnableDrag(frame, frame)
    local baseEnglish, baseIndonesian = LocalizedPair(text or "LouisHub UI", textID)
    local controller = {
        Frame = frame, _baseText = baseEnglish, _baseTextID = baseIndonesian,
        _showStats = true, _statsSuffix = "",
    }
    function controller:_RefreshText()
        local base = LocalizeString(controller._baseText, controller._baseTextID)
        label.Text = controller._showStats and (base .. (controller._statsSuffix or "")) or base
    end
    function controller:SetText(value, valueID)
        controller._baseText, controller._baseTextID = LocalizedPair(value or "LouisHub UI", valueID)
        controller:_RefreshText()
        return controller
    end
    function controller:SetVisible(state)
        frame.Visible = state == true
        Library.Settings.Watermark = frame.Visible
    end
    function controller:SetStats(state)
        controller._showStats = state == true
        controller:_RefreshText()
    end
    controller._label = label
    RegisterLocalizedRefresher(function()
        if not frame.Parent then return false end
        controller:_RefreshText()
        return true
    end)
    WatermarkController = controller
    Library._watermark = controller
    return controller
end

local KeybindListController = nil
function Library:KeybindList()
    if KeybindListController and KeybindListController.Frame.Parent then
        KeybindListController:SetVisible(true)
        return KeybindListController
    end
    local theme = EffectiveTheme()
    local frame = New("Frame", GetMainGui(), {
        Name = "LouisHubKeybindList",
        Size = UDim2.new(0, 190, 0, 44),
        Position = UDim2.new(0, 16, 0, 64),
        BackgroundColor3 = theme.HeaderBg,
        BackgroundTransparency = math.min(theme.HeaderTransparency + 0.05, 0.4),
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 800,
    })
    AddCorner(frame, 13)
    AddGlass(frame, 118, 0.92)
    RegisterThemeable(frame, {
        BackgroundColor3 = "HeaderBg",
        BackgroundTransparency = function(current)
            return math.min(current.HeaderTransparency + 0.05, 0.4)
        end,
    })
    local stroke = AddStroke(frame, 1, 0.35)
    AddAnimatedGradient(stroke, 0, true)
    local title = New("TextLabel", frame, {
        Size = UDim2.new(1, -24, 0, 22),
        Position = UDim2.new(0, 12, 0, 6),
        BackgroundTransparency = 1,
        Text = "Keybinds",
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 801,
    })
    RegisterFont(title, "Bold")
    RegisterThemeable(title, { TextColor3 = "TextPrimary" })
    RegisterLocalized(title, "Text", "Keybinds")
    local list = New("Frame", frame, {
        Size = UDim2.new(1, -16, 1, -36),
        Position = UDim2.new(0, 8, 0, 30),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 801,
    })
    New("UIListLayout", list, { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder })
    EnableDrag(frame, frame)
    local controller = { Frame = frame, _list = list, _rows = {} }
    function controller:SetVisible(state)
        frame.Visible = state == true
        Library.Settings.KeybindList = frame.Visible
    end
    function controller:Refresh()
        for _, row in ipairs(controller._rows) do
            row:Destroy()
        end
        controller._rows = {}
        local count = 0
        for _, bind in ipairs(Library._keybinds) do
            if bind.Key and bind.Key ~= Enum.KeyCode.Unknown then
                count = count + 1
                local row = New("TextLabel", list, {
                    Size = UDim2.new(1, 0, 0, 18),
                    BackgroundTransparency = 1,
                    Text = LocalizeString(bind.Name, bind.NameID)
                        .. "  [" .. bind.Key.Name .. "]" .. (bind.Active and "  •  ON" or ""),
                    TextSize = 9,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    LayoutOrder = count,
                    ZIndex = 802,
                })
                RegisterFont(row, bind.Active and "Bold" or "Medium")
                RegisterThemeable(row, { TextColor3 = bind.Active and "Accent" or "TextSecondary" })
                table.insert(controller._rows, row)
            end
        end
        frame.Size = UDim2.new(0, 190, 0, 38 + math.max(1, count) * 22)
        if count == 0 then
            local row = New("TextLabel", list, {
                Size = UDim2.new(1, 0, 0, 18),
                BackgroundTransparency = 1,
                Text = LocalizeString("No keybinds assigned"),
                TextSize = 9,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 802,
            })
            RegisterFont(row, "Medium")
            RegisterThemeable(row, { TextColor3 = "TextDark" })
            table.insert(controller._rows, row)
        end
    end
    KeybindListController = controller
    Library._keybindList = controller
    RegisterLocalizedRefresher(function()
        if not frame.Parent then return false end
        controller:Refresh()
        return true
    end)
    controller:Refresh()
    return controller
end

local function RefreshKeybindList()
    if KeybindListController and KeybindListController.Frame.Parent then
        KeybindListController:Refresh()
    end
end

-- Tooltip overlay
local TooltipLabel = nil
local TooltipEntry = nil
local function ShowTooltip(text, textID)
    if text == nil and textID == nil then
        return
    end
    local english, indonesian = LocalizedPair(text, textID)
    if english == "" and indonesian == "" then
        return
    end
    if not TooltipLabel or not TooltipLabel.Parent then
        TooltipEntry = nil
        TooltipLabel = New("TextLabel", GetMainGui(), {
            Name = "LouisHubTooltip",
            Size = UDim2.new(0, 220, 0, 34),
            BackgroundTransparency = 0,
            BorderSizePixel = 0,
            TextSize = 10,
            TextWrapped = true,
            ZIndex = 980,
            Visible = false,
        })
        AddCorner(TooltipLabel, 10)
        RegisterFont(TooltipLabel, "Medium")
        RegisterThemeable(TooltipLabel, {
            BackgroundColor3 = "HeaderBg",
            TextColor3 = "TextPrimary",
        })
        local stroke = AddStroke(TooltipLabel, 1, 0.35)
        AddAnimatedGradient(stroke, 0, true)
        New("UIPadding", TooltipLabel, {
            PaddingLeft = UDim.new(0, 10),
            PaddingRight = UDim.new(0, 10),
            PaddingTop = UDim.new(0, 6),
            PaddingBottom = UDim.new(0, 6),
        })
    end
    TooltipEntry = SetLocalizedEntry(TooltipEntry, TooltipLabel, "Text", english, indonesian)
    TooltipLabel.Position = UDim2.new(0, Mouse.X + 16, 0, Mouse.Y + 18)
    TooltipLabel.Visible = true
end

local function HideTooltip()
    if TooltipLabel then
        TooltipLabel.Visible = false
    end
end

Connect(UserInputService.InputChanged, function(input)
    if TooltipLabel and TooltipLabel.Visible and input.UserInputType == Enum.UserInputType.MouseMovement then
        TooltipLabel.Position = UDim2.new(0, Mouse.X + 16, 0, Mouse.Y + 18)
    end
end)

-- Global keybind dispatcher + RGB + watermark stats
local fpsFrames = 0
local fpsTimer = 0
local currentFPS = 60
Connect(RunService.RenderStepped, function(dt)
    local theme = EffectiveTheme()
    if theme.IsRGB then
        local color = Color3.fromHSV((os.clock() * 0.12) % 1, 0.72, 1)
        for index = #Library._rgb, 1, -1 do
            local entry = Library._rgb[index]
            if entry.Object and entry.Object.Parent then
                pcall(function()
                    entry.Object[entry.Prop] = color
                end)
            else
                table.remove(Library._rgb, index)
            end
        end
    end
    fpsFrames = fpsFrames + 1
    fpsTimer = fpsTimer + dt
    if fpsTimer >= 0.5 then
        currentFPS = math.floor(fpsFrames / fpsTimer + 0.5)
        fpsFrames = 0
        fpsTimer = 0
        if WatermarkController and WatermarkController.Frame.Visible and WatermarkController._showStats then
            local ping = 0
            pcall(function()
                ping = math.floor(LocalPlayer:GetNetworkPing() * 1000 + 0.5)
            end)
            WatermarkController._statsSuffix = "  •  " .. tostring(currentFPS)
                .. " FPS  •  " .. tostring(ping) .. " ms"
            if WatermarkController._RefreshText then
                WatermarkController:_RefreshText()
            else
                WatermarkController._label.Text = LocalizeString(
                    WatermarkController._baseText, WatermarkController._baseTextID)
                    .. WatermarkController._statsSuffix
            end
        end
    end
end)

Connect(UserInputService.InputBegan, function(input, gameProcessed)
    if gameProcessed or UserInputService:GetFocusedTextBox() then
        return
    end
    if input.UserInputType ~= Enum.UserInputType.Keyboard then
        return
    end
    for _, bind in ipairs(Library._keybinds) do
        if bind.Key == input.KeyCode and not bind.Listening then
            if bind.Mode == "Hold" then
                bind.Active = true
                SafeCallback(bind.Callback, true)
            elseif bind.Mode == "Press" then
                bind.Active = true
                SafeCallback(bind.Callback, true)
                task.delay(0.15, function()
                    bind.Active = false
                    RefreshKeybindList()
                end)
            else
                bind.Active = not bind.Active
                SafeCallback(bind.Callback, bind.Active)
            end
            if bind.RefreshVisual then
                bind.RefreshVisual()
            end
            RefreshKeybindList()
        end
    end
end)

Connect(UserInputService.InputEnded, function(input)
    if input.UserInputType ~= Enum.UserInputType.Keyboard then
        return
    end
    for _, bind in ipairs(Library._keybinds) do
        if bind.Key == input.KeyCode and bind.Mode == "Hold" and bind.Active then
            bind.Active = false
            SafeCallback(bind.Callback, false)
            if bind.RefreshVisual then
                bind.RefreshVisual()
            end
            RefreshKeybindList()
        end
    end
end)

function Library:Destroy()
    for _, connection in ipairs(Library._connections) do
        pcall(function()
            connection:Disconnect()
        end)
    end
    Library._connections = {}
    if MainGui then
        MainGui:Destroy()
        MainGui = nil
    end
    Library.Windows = {}
    Library.Flags = {}
    Library._keybinds = {}
end

-- ============================================================
-- Controller helpers
-- ============================================================
local function GetOpt(options, names, default)
    for _, name in ipairs(names) do
        if options[name] ~= nil then return options[name] end
    end
    return default
end

local function MakeController(tab, item, options, getValue, setValue)
    options = options or {}
    local nameEnglish, nameIndonesian = LocalizedPairFromOptions(options, { "Name", "Title", "Text" })
    if nameEnglish == nil then
        nameEnglish, nameIndonesian = LocalizedPair("Element")
    end
    local descriptionEnglish, descriptionIndonesian = LocalizedPairFromOptions(options, { "Description", "Desc" })
    local contentEnglish, contentIndonesian = LocalizedPairFromOptions(options, { "Content" })
    local captionEnglish, captionIndonesian = LocalizedPairFromOptions(options, { "Caption" })
    local tooltipEnglish, tooltipIndonesian = LocalizedPairFromOptions(options, { "Tooltip" })
    local controller = {
        Instance = item.Instance,
        Name = nameEnglish,
        NameID = nameIndonesian,
        Description = descriptionEnglish,
        DescriptionID = descriptionIndonesian,
        Content = contentEnglish,
        ContentID = contentIndonesian,
        Caption = captionEnglish,
        CaptionID = captionIndonesian,
        Tooltip = tooltipEnglish,
        TooltipID = tooltipIndonesian,
        Flag = options.Flag,
        _tab = tab, _item = item, _changed = {},
        _tooltipEnglish = tooltipEnglish,
        _tooltipIndonesian = tooltipIndonesian,
    }
    local function AppendSearchAliases()
        local aliases = {
            SearchAliases(controller.Name, controller.NameID),
            SearchAliases(controller.Description, controller.DescriptionID),
            SearchAliases(controller.Content, controller.ContentID),
            SearchAliases(controller.Caption, controller.CaptionID),
            SearchAliases(controller.Tooltip, controller.TooltipID),
            SearchAliasesFromOptions(options, { "Placeholder" }),
        }
        item.SearchText = string.lower(tostring(item.SearchText or "") .. " " .. table.concat(aliases, " "))
    end
    AppendSearchAliases()
    if item.NameLabel and not item._nameLocalizedEntry then
        local labelText = tostring(item.NameLabel.Text or "")
        local isUpper = item.Kind == "Divider"
            or (labelText == string.upper(nameEnglish) and labelText ~= nameEnglish)
            or (labelText == string.upper(nameIndonesian) and labelText ~= nameIndonesian)
        if labelText == nameEnglish or labelText == nameIndonesian or isUpper then
            item._nameLocalizedEntry = RegisterLocalized(item.NameLabel, "Text", nameEnglish, nameIndonesian,
                isUpper and function(value) return string.upper(value) end or nil)
        end
    end
    if item.DescriptionLabel and descriptionEnglish ~= nil and not item._descriptionLocalizedEntry then
        item._descriptionLocalizedEntry = RegisterLocalized(
            item.DescriptionLabel, "Text", descriptionEnglish, descriptionIndonesian)
    end
    if item.ContentLabel and not item._contentLocalizedEntry then
        local english = contentEnglish
        local indonesian = contentIndonesian
        if english == nil then
            english, indonesian = descriptionEnglish, descriptionIndonesian
        end
        if english ~= nil then
            controller.Content, controller.ContentID = english, indonesian
            item._contentLocalizedEntry = RegisterLocalized(item.ContentLabel, "Text", english, indonesian)
        end
    end
    if item.CaptionLabel and captionEnglish ~= nil and not item._captionLocalizedEntry then
        item._captionLocalizedEntry = RegisterLocalized(item.CaptionLabel, "Text", captionEnglish, captionIndonesian)
    end
    function controller:GetValue() return getValue() end
    controller.Get = controller.GetValue
    function controller:Set(value, ignoreSave, ignoreCallback)
        return setValue(value, ignoreSave, ignoreCallback)
    end
    function controller:OnChanged(callback)
        table.insert(controller._changed, callback)
        return controller
    end
    function controller:_FireChanged(value)
        controller.CurrentValue = value
        controller.Value = value
        SafeCallback(options.Callback, value)
        for _, callback in ipairs(controller._changed) do
            SafeCallback(callback, value)
        end
    end
    function controller:SetVisible(state)
        item.UserVisible = state == true
        tab.Window:ApplyElementFilter()
    end
    function controller:SetDisabled(state)
        item.Disabled = state == true
        item.Instance:SetAttribute("NovaDisabled", item.Disabled)
        Tween(item.Instance, 0.2, { BackgroundTransparency = item.Disabled and 0.55 or EffectiveTheme().ElementTransparency })
    end
    function controller:GetLocalizedName()
        return LocalizeString(controller.Name, controller.NameID)
    end
    function controller:SetName(name, nameID)
        local english, indonesian = LocalizedPair(name, nameID)
        controller.Name, controller.NameID = english, indonesian
        options.Name, options.NameID = english, indonesian
        if item.NameLabel then
            item._nameLocalizedEntry = SetLocalizedEntry(
                item._nameLocalizedEntry, item.NameLabel, "Text", english, indonesian)
        end
        item.SearchText = string.lower(table.concat({
            SearchAliases(controller.Name, controller.NameID),
            SearchAliases(controller.Description, controller.DescriptionID),
            SearchAliases(controller.Content, controller.ContentID),
            SearchAliases(controller.Caption, controller.CaptionID),
            SearchAliases(controller.Tooltip, controller.TooltipID),
            tostring(item.SearchExtra or ""),
        }, " "))
        if controller._onNameChanged then
            SafeCallback(controller._onNameChanged, english, indonesian)
        end
        tab.Window:ApplyElementFilter()
        return controller
    end
    controller.SetTitle = controller.SetName
    controller.SetText = controller.SetName
    function controller:SetDescription(text, textID)
        local english, indonesian = LocalizedPair(text, textID)
        controller.Description, controller.DescriptionID = english, indonesian
        options.Description, options.DescriptionID = english, indonesian
        if item.DescriptionLabel then
            item._descriptionLocalizedEntry = SetLocalizedEntry(
                item._descriptionLocalizedEntry, item.DescriptionLabel, "Text", english, indonesian)
        end
        AppendSearchAliases()
        if controller._onDescriptionChanged then
            SafeCallback(controller._onDescriptionChanged, english, indonesian)
        end
        tab.Window:ApplyElementFilter()
        return controller
    end
    function controller:SetContent(text, textID)
        local english, indonesian = LocalizedPair(text, textID)
        controller.Content, controller.ContentID = english, indonesian
        options.Content, options.ContentID = english, indonesian
        if item.ContentLabel then
            item._contentLocalizedEntry = SetLocalizedEntry(
                item._contentLocalizedEntry, item.ContentLabel, "Text", english, indonesian)
        end
        AppendSearchAliases()
        if controller._onContentChanged then
            SafeCallback(controller._onContentChanged, english, indonesian)
        end
        tab.Window:ApplyElementFilter()
        return controller
    end
    function controller:SetCaption(text, textID)
        local english, indonesian = LocalizedPair(text, textID)
        controller.Caption, controller.CaptionID = english, indonesian
        options.Caption, options.CaptionID = english, indonesian
        if item.CaptionLabel then
            item._captionLocalizedEntry = SetLocalizedEntry(
                item._captionLocalizedEntry, item.CaptionLabel, "Text", english, indonesian)
        end
        AppendSearchAliases()
        if controller._onCaptionChanged then
            SafeCallback(controller._onCaptionChanged, english, indonesian)
        end
        tab.Window:ApplyElementFilter()
        return controller
    end
    function controller:SetTooltip(text, textID)
        local english, indonesian = LocalizedPair(text, textID)
        controller.Tooltip, controller.TooltipID = english, indonesian
        controller._tooltipEnglish, controller._tooltipIndonesian = english, indonesian
        options.Tooltip, options.TooltipID = english, indonesian
        AppendSearchAliases()
        if controller._onTooltipChanged then
            SafeCallback(controller._onTooltipChanged, english, indonesian)
        end
        return controller
    end
    function controller:Destroy()
        item.Destroyed = true
        if controller.Flag and Library.Flags[controller.Flag] == controller then
            Library.Flags[controller.Flag] = nil
        end
        item.Instance:Destroy()
        tab.Window:ApplyElementFilter()
    end
    local function AddSubOption(method, subOptions, suffix)
        subOptions = subOptions or {}
        if type(subOptions) == "string" then subOptions = { Name = subOptions } end
        if not subOptions.Name then
            local suffixID = ({
                [" Color"] = " Warna",
                [" Key"] = " Key",
                [" Value"] = " Nilai",
                [" Mode"] = " Mode",
            })[suffix] or suffix
            subOptions.Name = controller.Name .. suffix
            subOptions.NameID = (controller.NameID or controller.Name) .. suffixID
        end
        tab._pendingSection = item.Section
        local result = tab[method](tab, subOptions)
        tab._pendingSection = nil
        return result
    end
    function controller:AddColorPicker(subOptions) return AddSubOption("CreateColorPicker", subOptions, " Color") end
    function controller:AddColourPicker(subOptions) return AddSubOption("CreateColorPicker", subOptions, " Color") end
    function controller:AddKeybind(subOptions) return AddSubOption("CreateKeybind", subOptions, " Key") end
    function controller:AddBind(subOptions) return AddSubOption("CreateKeybind", subOptions, " Key") end
    function controller:AddSlider(subOptions) return AddSubOption("CreateSlider", subOptions, " Value") end
    function controller:AddDropdown(subOptions) return AddSubOption("CreateDropdown", subOptions, " Mode") end
    controller.ColorPicker = controller.AddColorPicker
    controller.Keybind = controller.AddKeybind
    if options.Flag then
        Library.Flags[options.Flag] = controller
        local okDefault, defaultValue = pcall(getValue)
        if okDefault then controller._defaultValue = defaultValue end
        local pending = Library._pendingConfig and Library._pendingConfig[options.Flag]
        if pending ~= nil and not tostring(options.Flag):find("^__") then
            Library._pendingConfig[options.Flag] = nil
            task.delay(0.15, function()
                if Library.Flags[options.Flag] == controller then
                    pcall(function()
                        controller:Set(DeserializeValue(pending), true, false)
                    end)
                end
            end)
        end
    end
    if controller._tooltipEnglish ~= nil or controller._tooltipIndonesian ~= nil then
        item.Instance.MouseEnter:Connect(function()
            ShowTooltip(controller._tooltipEnglish, controller._tooltipIndonesian)
        end)
        item.Instance.MouseLeave:Connect(HideTooltip)
    end
    if options.Disabled then controller:SetDisabled(true) end
    if options.Visible == false then item.UserVisible = false end
    return controller
end

local function ElementLabel(parent, text, size, position, weight, textSize, colorKey)
    local label = New("TextLabel", parent, {
        Size = size, Position = position, BackgroundTransparency = 1,
        Text = tostring(text or ""), TextSize = textSize or 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6,
    })
    RegisterFont(label, weight or "Medium")
    RegisterThemeable(label, { TextColor3 = colorKey or "TextPrimary" })
    return label
end

local function Normalize(keys, first, ...)
    if type(first) == "table" then return first end
    local values = { first, ... }
    local options = {}
    for index, key in ipairs(keys) do
        if values[index] ~= nil then options[key] = values[index] end
    end
    return options
end

-- ============================================================
-- Window
-- ============================================================
-- ============================================================
-- Display presets: Auto adapts to the actual screen by default
-- ============================================================
local DisplayNames = { "Auto", "Monitor", "Laptop", "Tablet", "Phone", "Phone Landscape", "Custom" }
local function NormalizeDisplay(name)
    local text = string.lower(tostring(name or "Auto"))
    if text == "monitor" or text == "desktop" or text == "pc" then return "Monitor" end
    if text == "laptop" then return "Laptop" end
    if text == "tablet" or text == "ipad" then return "Tablet" end
    if text == "phone" or text == "hp" or text == "mobile" then return "Phone" end
    if text == "phone landscape" or text == "hp landscape" or text == "landscape" then return "Phone Landscape" end
    if text == "custom" or text == "kustom" then return "Custom" end
    return "Auto"
end
local function ViewportSize()
    local camera = workspace.CurrentCamera
    return camera and camera.ViewportSize or Vector2.new(1280, 720)
end
local function DisplaySize(mode, viewport)
    mode = NormalizeDisplay(mode)
    viewport = viewport or ViewportSize()
    local w, h
    if mode == "Monitor" then
        w, h = 1020, 700
    elseif mode == "Laptop" then
        w, h = 880, 620
    elseif mode == "Tablet" then
        w, h = 760, 560
    elseif mode == "Phone" then
        w, h = 390, 640
    elseif mode == "Phone Landscape" then
        w, h = 760, 390
    elseif mode == "Custom" then
        w = tonumber(Library.Settings.WindowWidth) or 880
        h = tonumber(Library.Settings.WindowHeight) or 620
    else -- Auto
        if viewport.X >= 1600 then
            w, h = 1020, 700
        elseif viewport.X >= 1280 then
            w, h = 940, 660
        elseif viewport.X >= 1024 then
            w, h = 880, 620
        elseif viewport.X >= 768 then
            w, h = math.min(viewport.X - 24, 820), math.min(viewport.Y - 24, 600)
        elseif viewport.X > viewport.Y then
            w, h = math.min(viewport.X - 16, 760), math.min(viewport.Y - 16, 430)
        else
            w, h = math.min(viewport.X - 16, 560), math.min(viewport.Y - 16, 720)
        end
    end
    w = clamp(w, 320, math.max(320, viewport.X - 12))
    h = clamp(h, 300, math.max(300, viewport.Y - 12))
    return math.floor(w), math.floor(h)
end
function Library:GetDisplayModes()
    local out = {}
    for _, name in ipairs(DisplayNames) do table.insert(out, name) end
    return out
end


function Library:CreateWindow(options)
    options = options or {}
    Library._configFolder = SanitizeName(options.ConfigFolder or Library._configFolder)
    Library._configName = SanitizeName(options.ConfigName or Library._configName)
    Library._autoloadLoaded = false
    Library._autoloadName = nil
    Library._autoSave = options.AutoSave == true
    Library:LoadSettings()
    if options.Theme and Themes[options.Theme] then Library.CurrentThemeName = options.Theme end
    if options.Accent then Library.AccentName = options.Accent end
    if options.Material then Library.Settings.Material = options.Material end
    if options.Language then Library.Settings.Language = NormalizeLanguage(options.Language) end
    if options.AnimationStyle then Library.Settings.AnimationStyle = options.AnimationStyle end
    if options.GradientPalette then Library.Settings.GradientPalette = options.GradientPalette end
    if options.Columns then Library.Settings.Columns = clamp(math.floor(tonumber(options.Columns) or 2), 1, 4) end
    if options.Display or options.DisplayMode then
        Library.Settings.DisplayMode = NormalizeDisplay(options.Display or options.DisplayMode)
    elseif options.Size then
        Library.Settings.DisplayMode = "Custom"
        Library.Settings.WindowWidth = options.Size.X
        Library.Settings.WindowHeight = options.Size.Y
    end
    Library.Settings.DisplayMode = NormalizeDisplay(Library.Settings.DisplayMode)

    local gui = GetMainGui()
    local theme = EffectiveTheme()
    local viewport = ViewportSize()
    local windowWidth, windowHeight = DisplaySize(Library.Settings.DisplayMode, viewport)
    local layout = options.Layout or "Side"
    local function SidebarForWidth(width)
        if layout == "Top" then return 0 end
        if width < 560 then return 64 end
        if width < 760 then return 176 end
        return Library.Settings.Compact and 196 or 232
    end
    local sidebarWidth = SidebarForWidth(windowWidth)
    local searchWidth = 190
    local titleWidth = 200

    local windowName, windowNameID = LocalizedOption(options, { "Name", "Title" }, "Louis Hub")
    local windowSubtitle, windowSubtitleID = LocalizedOption(options, { "Subtitle" }, "LouisHub UI")
    local Window = {
        Name = windowName, NameID = windowNameID,
        Subtitle = windowSubtitle, SubtitleID = windowSubtitleID,
        Tabs = {}, CurrentTab = nil,
        SearchQuery = "", ActiveOnly = false, Minimized = false, IsOpen = false,
        Width = windowWidth, Height = windowHeight, Layout = layout,
        DisplayMode = Library.Settings.DisplayMode,
        ToggleKey = options.ToggleKey == nil and Enum.KeyCode.RightShift or options.ToggleKey,
        Columns = Library.Settings.Columns,
        _tabOrder = 0, _firstTab = false, SidebarWidth = sidebarWidth,
        _groups = {}, _traffic = {},
        BuiltInTabs = {}, BuiltInGroup = nil,
        _builtInGroup = nil, _builtInGroupName = nil,
        _builtInConfig = nil, _creatingBuiltInTabs = false,
        _builtInAutoSelected = false, _hasUserTab = false,
        _builtInCustomOrder = 1000100,
    }
    table.insert(Library.Windows, Window)
    local function EffectiveCompact()
        return Library.Settings.Compact or Window.Width < 620
    end
    Window._effectiveCompact = EffectiveCompact

    local mainFrame = New("Frame", gui, {
        Name = "LouisHubWindow",
        Size = UDim2.new(0, windowWidth, 0, windowHeight),
        Position = UDim2.new(0.5, -windowWidth / 2, 0.5, -windowHeight / 2),
        BackgroundColor3 = theme.WindowBg,
        BackgroundTransparency = theme.WindowTransparency,
        BorderSizePixel = 0, ClipsDescendants = true, Visible = false, ZIndex = 100,
    })
    AddCorner(mainFrame, UI.RadiusLarge)
    AddGlass(mainFrame, 122, 0.92, true)
    RegisterThemeable(mainFrame, { BackgroundColor3 = "WindowBg", BackgroundTransparency = "WindowTransparency" })
    local mainStroke = AddStroke(mainFrame, 1, 0.35)
    AddAnimatedGradient(mainStroke, 0, true)
    local mainScale = AddScale(mainFrame)
    mainScale.Scale = Library.Settings.Scale / 100
    Window.Instance = mainFrame
    Window._scale = mainScale

    local backgroundImage = New("ImageLabel", mainFrame, {
        Name = "BackgroundImage", Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1, BorderSizePixel = 0, Image = "",
        ImageTransparency = Library.Settings.BackgroundTransparency / 100,
        ScaleType = Enum.ScaleType.Crop, ZIndex = 101,
    })
    AddCorner(backgroundImage, UI.RadiusLarge)
    function Window.RefreshBackground()
        local image = Library.Settings.BackgroundImage or ""
        if image ~= "" and not image:find("^rbx") then
            image = "rbxassetid://" .. image:gsub("%D", "")
        end
        backgroundImage.Image = image
        backgroundImage.ImageTransparency = Library.Settings.BackgroundTransparency / 100
        backgroundImage.Visible = image ~= ""
    end
    Window.RefreshBackground()

    local header = New("Frame", mainFrame, {
        Name = "Header",
        Size = layout == "Top" and UDim2.new(1, -20, 0, 58) or UDim2.new(1, -sidebarWidth, 0, 52),
        Position = layout == "Top" and UDim2.new(0, 10, 0, 10) or UDim2.new(0, sidebarWidth, 0, 0),
        BackgroundColor3 = theme.HeaderBg,
        BackgroundTransparency = layout == "Top" and theme.HeaderTransparency or 1,
        BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 102,
    })
    AddCorner(header, layout == "Top" and 14 or 0)
    AddGlass(header, 112, 0.92)
    if layout == "Top" then RegisterThemeable(header, { BackgroundColor3 = "HeaderBg", BackgroundTransparency = "HeaderTransparency" }) end
    local headerStroke = AddStroke(header, 1, layout == "Top" and 0.42 or 1)
    AddAnimatedGradient(headerStroke, 0, true)

    local logo = New("ImageLabel", header, {
        Size = UDim2.new(0, 28, 0, 28), Position = UDim2.new(0, 16, 0.5, -14),
        BackgroundColor3 = theme.ElementBg,
        BackgroundTransparency = theme.ElementTransparency,
        BorderSizePixel = 0,
        Image = options.Icon or "rbxthumb://type=Asset&id=10734887784&w=150&h=150",
        ZIndex = 103,
    })
    AddCorner(logo, 7)
    AddGlass(logo, 120, 0.6)
    RegisterThemeable(logo, { BackgroundColor3 = "ElementBg", BackgroundTransparency = "ElementTransparency" })

    local titleLabel = ElementLabel(header, LocalizeString(Window.Name, Window.NameID), UDim2.new(0, titleWidth, 0, 22), UDim2.new(0, 54, 0, 7), "Bold", windowWidth < 500 and 13 or 15, "TextPrimary")
    titleLabel.ZIndex = 103
    local subtitleLabel = ElementLabel(header, LocalizeString(Window.Subtitle, Window.SubtitleID), UDim2.new(0, titleWidth, 0, 14), UDim2.new(0, 54, 0, 28), "Medium", 10, "TextSecondary")
    subtitleLabel.ZIndex = 103
    Window._titleEntry = RegisterLocalized(titleLabel, "Text", Window.Name, Window.NameID)
    Window._subtitleEntry = RegisterLocalized(subtitleLabel, "Text", Window.Subtitle, Window.SubtitleID)

    -- Search is a container: icon zone | textbox | clear zone.
    -- The icon is NOT a child of the TextBox and the textbox starts
    -- after the icon zone, so text can never overlap the symbol.
    local searchFrame = New("Frame", header, {
        Name = "Search", Size = UDim2.new(0, searchWidth, 0, 32),
        Position = UDim2.new(1, -(searchWidth + 16), 0.5, -16),
        BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 104,
    })
    AddCorner(searchFrame, UI.Radius)
    AddGlass(searchFrame, 116, 0.92)
    RegisterThemeable(searchFrame, {
        BackgroundColor3 = "ElementBg", BackgroundTransparency = "ElementTransparency",
    })
    local searchStroke = AddStroke(searchFrame, 1, 0.42)
    AddAnimatedGradient(searchStroke, 0, true)
    local searchIcon = New("ImageLabel", searchFrame, {
        Name = "SearchIcon", Size = UDim2.new(0, 16, 0, 16),
        Position = UDim2.new(0, 10, 0.5, -8),
        BackgroundTransparency = 1, BorderSizePixel = 0,
        Image = ResolveIcon("search"), ZIndex = 106,
    })
    RegisterThemeable(searchIcon, { ImageColor3 = "TextSecondary" })
    local searchBox = New("TextBox", searchFrame, {
        Name = "SearchInput", Size = UDim2.new(1, -62, 1, 0),
        Position = UDim2.new(0, 34, 0, 0),
        Text = "", PlaceholderText = LocalizeString("Search features..."), TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
        BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 105,
    })
    RegisterFont(searchBox, "Medium")
    RegisterThemeable(searchBox, {
        TextColor3 = "TextPrimary", PlaceholderColor3 = "TextDark",
    })
    RegisterLocalized(searchBox, "PlaceholderText", "Search features...")
    local searchClear = New("ImageButton", searchFrame, {
        Name = "SearchClear", Size = UDim2.new(0, 16, 0, 16),
        Position = UDim2.new(1, -24, 0.5, -8),
        BackgroundTransparency = 1, BorderSizePixel = 0,
        Image = "rbxthumb://type=Asset&id=10734898355&w=150&h=150",
        AutoButtonColor = false, Visible = false, ZIndex = 106,
    })
    RegisterThemeable(searchClear, { ImageColor3 = "TextSecondary" })
    searchClear.MouseButton1Click:Connect(function()
        searchBox.Text = ""
        searchBox:ReleaseFocus()
    end)
    searchBox.Focused:Connect(function()
        Tween(searchStroke, 0.18, { Transparency = 0.12 })
    end)
    searchBox.FocusLost:Connect(function()
        Tween(searchStroke, 0.18, { Transparency = 0.42 })
    end)
    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        Window.SearchQuery = string.lower(searchBox.Text or "")
        searchClear.Visible = (searchBox.Text or "") ~= ""
        Window:ApplyElementFilter()
    end)
    RegisterLocalized(searchBox, "PlaceholderText", "Search features...")
    Window._searchFrame = searchFrame
    Window._searchIcon = searchIcon
    Window._searchClear = searchClear
    Window.SearchBox = searchBox

    local accentLine = New("Frame", mainFrame, {
        Size = UDim2.new(1, -(sidebarWidth + 32), 0, 1), Position = UDim2.new(0, sidebarWidth + 16, 0, 51),
        BorderSizePixel = 0, ZIndex = 102,
    })
    AddCorner(accentLine, 99)
    AddAnimatedGradient(accentLine, 0, true)
    Window._accentLine = accentLine

    local sidebar = New("Frame", mainFrame, {
        Name = "Sidebar",
        Size = layout == "Top" and UDim2.new(1, -20, 0, 46) or UDim2.new(0, sidebarWidth, 1, 0),
        Position = layout == "Top" and UDim2.new(0, 10, 0, 78) or UDim2.new(0, 0, 0, 0),
        BackgroundColor3 = theme.SidebarBg,
        BackgroundTransparency = theme.SidebarTransparency,
        BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 102,
    })
    AddCorner(sidebar, layout == "Top" and 14 or 0)
    AddGlass(sidebar, 125, 0.94)
    RegisterThemeable(sidebar, { BackgroundColor3 = "SidebarBg", BackgroundTransparency = "SidebarTransparency" })
    local sidebarStroke = AddStroke(sidebar, 1, layout == "Top" and 0.45 or 1)
    AddAnimatedGradient(sidebarStroke, 0, true)
    Window._sidebar = sidebar
    Window._header = header
    if layout ~= "Top" then
        local sidebarDivider = New("Frame", sidebar, {
            Size = UDim2.new(0, 1, 1, -28), Position = UDim2.new(1, -1, 0, 14),
            BorderSizePixel = 0, ZIndex = 103,
        })
        RegisterThemeable(sidebarDivider, {
            BackgroundColor3 = "ElementStroke",
            BackgroundTransparency = function() return 0.55 end,
        })
    end

    local profileLabel = nil
    if layout ~= "Top" then
        local userCard = New("Frame", sidebar, {
            Size = UDim2.new(1, -16, 0, 46), Position = UDim2.new(0, 8, 1, -54),
            BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 103,
        })
        AddCorner(userCard, UI.Radius)
        AddGlass(userCard, 118, 0.94)
        RegisterThemeable(userCard, { BackgroundColor3 = "ElementBg", BackgroundTransparency = "ElementTransparency" })
        local userStroke = AddStroke(userCard, 1, 0.5)
        AddAnimatedGradient(userStroke, 0, true)
        local avatar = New("ImageLabel", userCard, {
            Size = UDim2.new(0, 32, 0, 32), Position = UDim2.new(0, 7, 0.5, -16),
            BorderSizePixel = 0,
            Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=150&h=150",
            ZIndex = 104,
        })
        AddCorner(avatar, 10)
        RegisterThemeable(avatar, { BackgroundColor3 = "ElementHoverBg" })
        local userNameLabel = ElementLabel(userCard, LocalPlayer.DisplayName, UDim2.new(1, -52, 0, 16), UDim2.new(0, 46, 0, 7), "Bold", 11, "TextPrimary")
        userNameLabel.ZIndex = 104
        Window._userCard = userCard
        Window._userAvatar = avatar
        Window._userNameLabel = userNameLabel
        profileLabel = ElementLabel(userCard, "@" .. LocalPlayer.Name .. "  •  " .. Library._configName, UDim2.new(1, -52, 0, 13), UDim2.new(0, 46, 0, 24), "Medium", 9, "TextSecondary")
        profileLabel.ZIndex = 104
    end
    Window._profileLabel = profileLabel

    local tabContainer = New("ScrollingFrame", sidebar, {
        Name = "Tabs",
        Size = layout == "Top" and UDim2.new(1, -16, 1, -16) or UDim2.new(1, -16, 1, -126),
        Position = layout == "Top" and UDim2.new(0, 8, 0, 8) or UDim2.new(0, 8, 0, 64),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
        ScrollingDirection = layout == "Top" and Enum.ScrollingDirection.X or Enum.ScrollingDirection.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0), ZIndex = 103,
    })
    Window._tabContainer = tabContainer
    local tabLayout = New("UIListLayout", tabContainer, {
        Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder,
        FillDirection = layout == "Top" and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
    })
    tabLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        if layout == "Top" then
            tabContainer.CanvasSize = UDim2.new(0, tabLayout.AbsoluteContentSize.X + 8, 0, 0)
        else
            tabContainer.CanvasSize = UDim2.new(0, 0, 0, tabLayout.AbsoluteContentSize.Y + 8)
        end
    end)

    local contentArea = New("Frame", mainFrame, {
        Name = "Content",
        Size = layout == "Top" and UDim2.new(1, -20, 1, -142) or UDim2.new(1, -sidebarWidth, 1, -52),
        Position = layout == "Top" and UDim2.new(0, 10, 0, 132) or UDim2.new(0, sidebarWidth, 0, 52),
        BackgroundColor3 = theme.ContentBg,
        BackgroundTransparency = theme.ContentTransparency,
        BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 102,
    })
    AddCorner(contentArea, layout == "Top" and 14 or 0)
    AddGlass(contentArea, 130, 0.95)
    RegisterThemeable(contentArea, { BackgroundColor3 = "ContentBg", BackgroundTransparency = "ContentTransparency" })
    local contentStroke = AddStroke(contentArea, 1, layout == "Top" and 0.45 or 1)
    AddAnimatedGradient(contentStroke, 0, true)
    Window._contentArea = contentArea

    local contentTitle = ElementLabel(contentArea, LocalizeString(Window.Name, Window.NameID), UDim2.new(1, -150, 0, 20), UDim2.new(0, 16, 0, 9), "Bold", 15, "TextPrimary")
    contentTitle.ZIndex = 104
    local contentMeta = ElementLabel(contentArea, FormatLocalized("0 features", "0 fitur"), UDim2.new(1, -150, 0, 13), UDim2.new(0, 16, 0, 30), "Medium", 10, "TextSecondary")
    contentMeta.ZIndex = 104

    local activeChip = New("TextButton", contentArea, {
        Size = UDim2.new(0, 92, 0, 26), Position = UDim2.new(1, -108, 0, 11),
        Text = "", AutoButtonColor = false, ClipsDescendants = true,
        BorderSizePixel = 0, ZIndex = 104,
    })
    AddCorner(activeChip, UI.RadiusSmall)
    AddAnimatedGradient(activeChip, 0, false)
    local activeChipLabel = ElementLabel(activeChip, LocalizeString("Active Only"),
        UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), "Bold", 10, "TextSecondary")
    activeChipLabel.TextXAlignment = Enum.TextXAlignment.Center
    activeChipLabel.ZIndex = 120
    RegisterLocalized(activeChipLabel, "Text", "Active Only")
    Window._activeChip = activeChip
    Window._activeChipLabel = activeChipLabel
    Window._contentTitle = contentTitle
    Window._contentMeta = contentMeta
    Window._titleLabel = titleLabel
    Window._subtitleLabel = subtitleLabel
    Window._logo = logo
    local chipStroke = AddStroke(activeChip, 1, 0.4)
    AddAnimatedGradient(chipStroke, 0, true)
    local chipScale = AddScale(activeChip)
    AddHover(activeChip, chipScale, 1.05)
    AddPress(activeChip, chipScale)
    local function RefreshActiveChip(instant)
        local current = EffectiveTheme()
        local apply = instant and SetInstant or function(object, props) Tween(object, 0.18, props) end
        SetGradientActive(activeChip, Window.ActiveOnly)
        if Window.ActiveOnly then
            apply(activeChip, { BackgroundTransparency = 0 })
            apply(activeChipLabel, { TextColor3 = C(255, 255, 255) })
        else
            apply(activeChip, { BackgroundTransparency = current.ElementTransparency })
            apply(activeChipLabel, { TextColor3 = current.TextSecondary })
        end
    end
    Window.RefreshActiveChip = RefreshActiveChip
    RefreshActiveChip()
    activeChip.MouseButton1Click:Connect(function()
        Window.ActiveOnly = not Window.ActiveOnly
        RefreshActiveChip()
        Window:ApplyElementFilter()
    end)

    local divider = New("Frame", contentArea, {
        Size = UDim2.new(1, -32, 0, 1), Position = UDim2.new(0, 16, 0, 48),
        BorderSizePixel = 0, ZIndex = 104,
    })
    AddCorner(divider, 99)
    AddAnimatedGradient(divider, 0, true)
    divider.BackgroundTransparency = 0.55

    function Window:ApplyElementFilter()
        local tabData = Window.CurrentTab
        if not tabData or not tabData.Tab then return end
        local tab = tabData.Tab
        local query = Window.SearchQuery or ""
        local filtering = query ~= "" or Window.ActiveOnly
        local visible, total = 0, 0
        for _, section in ipairs(tab._sections or {}) do
            section._visibleChildren = 0
            local sectionAliases = SearchAliases(section.Name, section.NameID)
                .. " " .. SearchAliases(section.Description, section.DescriptionID)
            section._nameMatches = query ~= "" and sectionAliases:find(query, 1, true) ~= nil
        end
        for _, item in ipairs(tab._elements) do
            if not item.Destroyed and not item.IsSectionHeader then
                total = total + 1
                local matches = query == "" or item.SearchText:find(query, 1, true) ~= nil
                    or (item.Section and item.Section._nameMatches)
                local activeOk = not Window.ActiveOnly or item.Instance:GetAttribute("NovaActive") == true
                local show = matches and activeOk and item.UserVisible ~= false
                item._filterShow = show
                item.Instance.Visible = show
                if show then
                    visible = visible + 1
                    if item.Section then
                        item.Section._visibleChildren = item.Section._visibleChildren + 1
                    end
                end
            end
        end
        for _, section in ipairs(tab._sections or {}) do
            if section.Card then
                section.Card.Visible = not filtering or section._visibleChildren > 0
                if section.CountLabel then
                    section.CountLabel.Text = tostring(section._visibleChildren)
                end
                if section.Body and not section._animating then
                    section.Body.AutomaticSize = Enum.AutomaticSize.None
                    if filtering then
                        section.Body.Visible = section._visibleChildren > 0
                    elseif section.Collapsed then
                        section.Body.Visible = false
                        section.Body.Size = UDim2.new(1, 0, 0, 0)
                    else
                        section.Body.Visible = true
                    end
                end
            end
        end
        contentTitle.Text = LocalizeString(tabData.Name, tabData.NameID)
        local meta = FormatLocalized("%d / %d features", "%d / %d fitur", visible, total)
        if query ~= "" then meta = meta .. FormatLocalized("  •  search", "  •  pencarian") end
        if Window.ActiveOnly then meta = meta .. FormatLocalized("  •  active only", "  •  aktif saja") end
        contentMeta.Text = meta
        if profileLabel then
            profileLabel.Text = "@" .. LocalPlayer.Name .. "  •  " .. Library._configName
        end
        if tab._QueueLayout then tab:_QueueLayout() end
    end
    function Window.RefreshLocalized()
        searchBox.PlaceholderText = LocalizeString("Search features...")
        activeChipLabel.Text = LocalizeString("Active Only")
        if Window.CurrentTab then
            Window:ApplyElementFilter()
        else
            contentTitle.Text = LocalizeString(Window.Name, Window.NameID)
            contentMeta.Text = FormatLocalized("0 features", "0 fitur")
        end
    end
    function Window:GetLocalizedName()
        return LocalizeString(Window.Name, Window.NameID)
    end
    function Window:SetName(name, nameID)
        Window.Name, Window.NameID = LocalizedPair(name, nameID)
        Window._titleEntry = SetLocalizedEntry(Window._titleEntry, titleLabel, "Text", Window.Name, Window.NameID)
        if not Window.CurrentTab then
            contentTitle.Text = LocalizeString(Window.Name, Window.NameID)
        end
        return Window
    end
    function Window:SetSubtitle(text, textID)
        Window.Subtitle, Window.SubtitleID = LocalizedPair(text, textID)
        Window._subtitleEntry = SetLocalizedEntry(
            Window._subtitleEntry, subtitleLabel, "Text", Window.Subtitle, Window.SubtitleID)
        return Window
    end

    local minimizeBtn, closeBtn
    function Window:ApplyResponsive()
        local width, height = Window.Width, Window.Height
        local sidebarWidthNow = SidebarForWidth(width)
        Window.SidebarWidth = sidebarWidthNow
        local rail = layout ~= "Top" and sidebarWidthNow <= 64
        Window._rail = rail
        local effective = EffectiveCompact()
        if layout == "Top" then
            header.Size = UDim2.new(1, -20, 0, 58)
            header.Position = UDim2.new(0, 10, 0, 10)
            sidebar.Size = UDim2.new(1, -20, 0, 46)
            sidebar.Position = UDim2.new(0, 10, 0, 78)
            contentArea.Size = UDim2.new(1, -20, 1, -142)
            contentArea.Position = UDim2.new(0, 10, 0, 132)
            tabContainer.Size = UDim2.new(1, -16, 1, -16)
            tabContainer.Position = UDim2.new(0, 8, 0, 8)
            accentLine.Visible = false
            sidebar.Visible = not Window.Minimized
            contentArea.Visible = not Window.Minimized
        else
            sidebar.Visible = true
            header.Size = UDim2.new(1, -sidebarWidthNow, 0, 52)
            header.Position = UDim2.new(0, sidebarWidthNow, 0, 0)
            sidebar.Size = UDim2.new(0, sidebarWidthNow, 1, 0)
            sidebar.Position = UDim2.new(0, 0, 0, 0)
            contentArea.Size = UDim2.new(1, -sidebarWidthNow, 1, -52)
            contentArea.Position = UDim2.new(0, sidebarWidthNow, 0, 52)
            accentLine.Visible = true
            accentLine.Size = UDim2.new(1, -(sidebarWidthNow + 32), 0, 1)
            accentLine.Position = UDim2.new(0, sidebarWidthNow + 16, 0, 51)
            if Window._userCard then Window._userCard.Visible = not rail and not Window.Minimized end
            if rail then
                tabContainer.Position = UDim2.new(0, 8, 0, 76)
                tabContainer.Size = UDim2.new(1, -16, 1, -88)
            else
                tabContainer.Position = UDim2.new(0, 8, 0, 44)
                tabContainer.Size = UDim2.new(1, -16, 1, -108)
            end
            tabContainer.Visible = not Window.Minimized
            contentArea.Visible = not Window.Minimized
            accentLine.Visible = not Window.Minimized
            for index, btn in ipairs(Window._traffic) do
                if rail then
                    btn.Position = UDim2.new(0.5, -6, 0, 12 + (index - 1) * 22)
                else
                    btn.Position = UDim2.new(0, 16 + (index - 1) * 20, 0, 16)
                end
            end
        end
        local headerWidth = layout == "Top" and (width - 20) or (width - sidebarWidthNow)
        local searchW = clamp(math.floor(headerWidth * 0.32), 104, 210)
        if headerWidth < 420 then searchW = 104 end
        local titleW = math.max(48, headerWidth - searchW - 156)
        logo.Position = UDim2.new(0, 14, 0.5, -14)
        titleLabel.Size = UDim2.new(0, titleW, 0, 22)
        titleLabel.Position = UDim2.new(0, 52, 0, 7)
        titleLabel.TextSize = width < 560 and 13 or 15
        subtitleLabel.Size = UDim2.new(0, titleW, 0, 14)
        subtitleLabel.Position = UDim2.new(0, 52, 0, 28)
        subtitleLabel.Visible = headerWidth > 430
        searchFrame.Size = UDim2.new(0, searchW, 0, 32)
        searchFrame.Position = UDim2.new(1, -(searchW + 92), 0.5, -16)
        if minimizeBtn then
            minimizeBtn.Visible = true
            minimizeBtn.Position = UDim2.new(1, -80, 0.5, -16)
        end
        if closeBtn then
            closeBtn.Visible = true
            closeBtn.Position = UDim2.new(1, -44, 0.5, -16)
        end
        contentTitle.Size = UDim2.new(1, -124, 0, 20)
        contentMeta.Size = UDim2.new(1, -124, 0, 13)
        activeChip.Position = UDim2.new(1, -108, 0, 11)
        for _, group in ipairs(Window._groups) do
            if group.Frame then
                group.Frame.Visible = not rail and not group._hiddenByBuiltInVisibility
                group.Frame.Size = UDim2.new(1, 0, 0, 22)
            end
        end
        for _, tabData in ipairs(Window.Tabs) do
            if layout == "Top" then
                tabData.Button.Size = UDim2.new(0, effective and 104 or 122, 1, 0)
            else
                tabData.Button.Size = UDim2.new(1, 0, 0, effective and 32 or 38)
            end
            if tabData.Label then tabData.Label.Visible = not rail end
            if tabData.Divider then tabData.Divider.Visible = not rail end
            if tabData.IconBg then
                tabData.IconBg.Position = rail and UDim2.new(0.5, -12, 0.5, -12)
                    or UDim2.new(0, 7, 0.5, -12)
            end
            if tabData.Tab and tabData.Tab._QueueLayout then
                tabData.Tab:_QueueLayout()
            end
        end
        return rail
    end
    function Window:SetDisplayPreset(mode, silent)
        mode = NormalizeDisplay(mode)
        Library.Settings.DisplayMode = mode
        Window.DisplayMode = mode
        local w, h = DisplaySize(mode, ViewportSize())
        Window.Width, Window.Height = w, h
        Window.Minimized = false
        if Window.SetMinimized then Window:SetMinimized(false) end
        Tween(mainFrame, 0.34, {
            Size = UDim2.new(0, w, 0, h),
            Position = UDim2.new(0.5, -w / 2, 0.5, -h / 2),
        })
        Window:ApplyResponsive()
        task.delay(0.36, function() Window:ApplyResponsive() end)
        if not silent then Library:SaveSettings() end
        return mode
    end
    Window.SetDisplayMode = Window.SetDisplayPreset
    function Window:SetColumns(count, silent)
        count = clamp(math.floor(tonumber(count) or 2), 1, 4)
        Library.Settings.Columns = count
        Window.Columns = count
        for _, tabData in ipairs(Window.Tabs) do
            if tabData.Tab then tabData.Tab:SetColumns(count, true) end
        end
        if not silent then Library:SaveSettings() end
        return count
    end
    function Window:SetLanguage(name)
        return Library:SetLanguage(name)
    end
    local camera = workspace.CurrentCamera
    if camera and camera.GetPropertyChangedSignal then
        Connect(camera:GetPropertyChangedSignal("ViewportSize"), function()
            local vp = ViewportSize()
            if NormalizeDisplay(Library.Settings.DisplayMode) == "Auto" then
                local w, h = DisplaySize("Auto", vp)
                Window.Width, Window.Height = w, h
                if not Window.Minimized then
                    mainFrame.Size = UDim2.new(0, w, 0, h)
                end
                local pos = mainFrame.Position
                local x = clamp(pos.X.Scale * vp.X + pos.X.Offset, 0, math.max(0, vp.X - w))
                local y = clamp(pos.Y.Scale * vp.Y + pos.Y.Offset, 0, math.max(0, vp.Y - h))
                mainFrame.Position = UDim2.new(0, x, 0, y)
            else
                Window.Width = math.min(Window.Width, math.max(320, vp.X - 12))
                Window.Height = math.min(Window.Height, math.max(300, vp.Y - 12))
                if not Window.Minimized then
                    mainFrame.Size = UDim2.new(0, Window.Width, 0, Window.Height)
                end
            end
            Window:ApplyResponsive()
        end)
    end


    function Window:SetUIScale(percent)
        Library.Settings.Scale = clamp(tonumber(percent) or 100, 70, 125)
        Tween(mainScale, 0.25, { Scale = Library.Settings.Scale / 100 })
        Library:SaveSettings()
    end

    function Window:SetCompactMode(state)
        Library.Settings.Compact = state == true
        local effective = EffectiveCompact()
        Window:ApplyResponsive()
        for _, tabData in ipairs(Window.Tabs) do
            if tabData.Tab then
                for _, item in ipairs(tabData.Tab._elements) do
                    if item.Kind == "Button" or item.Kind == "Toggle" or item.Kind == "Input"
                        or item.Kind == "Dropdown" or item.Kind == "Keybind" or item.Kind == "ColorPicker" then
                        if not item.Open then
                            local normal = item.Instance:GetAttribute("NovaNormalHeight") or 38
                            item.Instance.Size = UDim2.new(1, item.Instance:GetAttribute("NovaWidthOffset") or -6, 0, normal - (effective and 4 or 0))
                        end
                    end
                end
                if tabData.Tab._QueueLayout then tabData.Tab:_QueueLayout() end
            end
        end
        Library:SaveSettings()
    end

    minimizeBtn = New("ImageButton", header, {
        Size = UDim2.new(0, 32, 0, 32), Position = UDim2.new(1, -80, 0.5, -16),
        Image = "rbxthumb://type=Asset&id=6031094670&w=150&h=150",
        AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 104,
    })
    AddCorner(minimizeBtn, 99)
    RegisterThemeable(minimizeBtn, { ImageColor3 = "TextSecondary", BackgroundColor3 = "ElementBg", BackgroundTransparency = "ElementTransparency" })
    closeBtn = New("ImageButton", header, {
        Size = UDim2.new(0, 32, 0, 32), Position = UDim2.new(1, -44, 0.5, -16),
        Image = "rbxthumb://type=Asset&id=10734898355&w=150&h=150",
        AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 104,
    })
    AddCorner(closeBtn, 99)
    RegisterThemeable(closeBtn, { ImageColor3 = "TextSecondary", BackgroundColor3 = "ElementBg", BackgroundTransparency = "ElementTransparency" })
    minimizeBtn.Visible = true
    closeBtn.Visible = true
    Window._minimizeBtn = minimizeBtn
    Window._closeBtn = closeBtn
    local minimizeScale, closeScale = AddScale(minimizeBtn), AddScale(closeBtn)
    AddHover(minimizeBtn, minimizeScale, 1.1)
    AddHover(closeBtn, closeScale, 1.1)
    AddPress(minimizeBtn, minimizeScale)
    AddPress(closeBtn, closeScale)

    local floating = New("ImageButton", gui, {
        Name = "NovaFloating", Size = UDim2.new(0, 56, 0, 56),
        Position = UDim2.new(0, 22, 0.5, -28),
        BackgroundColor3 = theme.HeaderBg,
        BackgroundTransparency = theme.HeaderTransparency,
        BorderSizePixel = 0,
        Image = options.Icon or "rbxthumb://type=Asset&id=10734887784&w=150&h=150",
        AutoButtonColor = false, Visible = false, ClipsDescendants = true, ZIndex = 120,
    })
    AddCorner(floating, 14)
    AddGlass(floating, 120, 0.9)
    RegisterThemeable(floating, { BackgroundColor3 = "HeaderBg", BackgroundTransparency = "HeaderTransparency" })
    local floatingStroke = AddStroke(floating, 1.4, 0.2)
    AddAnimatedGradient(floatingStroke, 0, true)
    local floatingScale = AddScale(floating)
    AddHover(floating, floatingScale, 1.08)
    AddPress(floating, floatingScale)
    EnableDrag(floating, floating)
    Window.FloatingButton = floating

    local resizeHandle = New("Frame", mainFrame, {
        Name = "ResizeHandle", Size = UDim2.new(0, 22, 0, 22),
        Position = UDim2.new(1, -22, 1, -22), BackgroundTransparency = 1,
        BorderSizePixel = 0, Active = true, ZIndex = 110,
    })
    for gripIndex = 1, 3 do
        local grip = New("Frame", resizeHandle, {
            Size = UDim2.new(0, 3 + gripIndex * 4, 0, 2),
            Position = UDim2.new(1, -(5 + gripIndex * 4), 1, -(4 + gripIndex * 4)),
            Rotation = -45, BorderSizePixel = 0, ZIndex = 111,
        })
        AddCorner(grip, 99)
        RegisterThemeable(grip, {
            BackgroundColor3 = "Accent",
            BackgroundTransparency = function() return 0.3 end,
        })
    end
    local resizing, resizeStart = false, Vector3.new()
    local resizeSize = Vector2.new(windowWidth, windowHeight)
    resizeHandle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            resizing = true
            resizeStart = input.Position
            resizeSize = Vector2.new(Window.Width, Window.Height)
        end
    end)
    Connect(UserInputService.InputChanged, function(input)
        if resizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - resizeStart
            local vp = ViewportSize()
            Window.Width = clamp(resizeSize.X + delta.X, 320, math.max(320, vp.X - 12))
            Window.Height = clamp(resizeSize.Y + delta.Y, 300, math.max(300, vp.Y - 12))
            Library.Settings.DisplayMode = "Custom"
            Window.DisplayMode = "Custom"
            Library.Settings.WindowWidth = Window.Width
            Library.Settings.WindowHeight = Window.Height
            if not Window.Minimized then
                mainFrame.Size = UDim2.new(0, Window.Width, 0, Window.Height)
            end
            Window:ApplyResponsive()
        end
    end)
    Connect(UserInputService.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if resizing then Library:SaveSettings() end
            resizing = false
        end
    end)

    Window._openToken = 0
    function Window:Open()
        Window.IsOpen = true
        Window._openToken = Window._openToken + 1
        local token = Window._openToken
        floating.Visible = false
        local home = mainFrame:GetAttribute("NovaHomePosition") or mainFrame.Position
        mainFrame.Size = UDim2.new(0, Window.Width, 0, Window.Minimized and 52 or Window.Height)
        mainFrame.Position = UDim2.new(home.X.Scale, home.X.Offset, home.Y.Scale, home.Y.Offset + 16)
        mainFrame.Visible = true
        mainScale.Scale = 0.97 * (Library.Settings.Scale / 100)
        Tween(mainFrame, 0.34, { Position = home })
        Tween(mainScale, 0.34, { Scale = Library.Settings.Scale / 100 })
        Window:ApplyResponsive()
        if not Window.Minimized and Window.CurrentTab and Window.CurrentTab.Tab
            and Window.CurrentTab.Tab._EnsureServerLoaded then
            Window.CurrentTab.Tab:_EnsureServerLoaded()
        end
        task.delay(0.35, function()
            if Window._openToken == token and Window.IsOpen then
                mainFrame.Position = home
                mainFrame:SetAttribute("NovaHomePosition", home)
            end
        end)
    end
    function Window:Close()
        if not Window.IsOpen and not mainFrame.Visible then
            floating.Visible = true
            return
        end
        Window.IsOpen = false
        Window._openToken = Window._openToken + 1
        local token = Window._openToken
        local home = mainFrame.Position
        mainFrame:SetAttribute("NovaHomePosition", home)
        floating.Visible = true
        Tween(mainFrame, 0.24, {
            Position = UDim2.new(home.X.Scale, home.X.Offset, home.Y.Scale, home.Y.Offset + 12),
        }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        Tween(mainScale, 0.24, { Scale = 0.97 * (Library.Settings.Scale / 100) },
            Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        task.delay(0.25, function()
            if Window._openToken ~= token or Window.IsOpen then return end
            mainFrame.Visible = false
            mainFrame.Position = home
            mainScale.Scale = Library.Settings.Scale / 100
            floating.Visible = true
            floatingScale.Scale = 0.8
            Tween(floatingScale, 0.3, { Scale = 1 })
        end)
    end
    function Window:Toggle()
        if Window.IsOpen then Window:Close() else Window:Open() end
    end
    function Window:SetVisible(state)
        if state then Window:Open() else Window:Close() end
    end
    Window.Show = Window.Open
    Window.Hide = Window.Close
    function Window:SetMinimized(state)
        Window.Minimized = state == true
        -- Hide everything below the top bar FIRST so the profile card,
        -- tabs and content can never overlap the traffic lights.
        Window:ApplyResponsive()
        Tween(minimizeBtn, 0.3, { Rotation = Window.Minimized and 180 or 0 })
        Tween(mainFrame, 0.34, {
            Size = UDim2.new(0, Window.Width, 0, Window.Minimized and 52 or Window.Height),
        })
        if not Window.Minimized then
            task.delay(0.36, function()
                if not Window.Minimized then Window:ApplyResponsive() end
            end)
        end
    end
    minimizeBtn.MouseButton1Click:Connect(function()
        Window:SetMinimized(not Window.Minimized)
    end)
    closeBtn.MouseButton1Click:Connect(function() Window:Close() end)
    floating.MouseButton1Click:Connect(function()
        if floating:GetAttribute("DragMoved") then
            floating:SetAttribute("DragMoved", false)
            return
        end
        Window:Open()
    end)
    EnableDrag(header, mainFrame)
    if layout ~= "Top" then
        local dragStrip = New("Frame", sidebar, {
            Name = "DragStrip", Size = UDim2.new(1, 0, 0, 40),
            Position = UDim2.new(0, 0, 0, 0),
            BackgroundTransparency = 1, BorderSizePixel = 0, Active = true, ZIndex = 101,
        })
        EnableDrag(dragStrip, mainFrame)
        local maximized = false
        local restoreSize = Vector2.new(Window.Width, Window.Height)
        local restorePos = mainFrame.Position
        local function TrafficLight(x, color, action)
            local btn = New("TextButton", sidebar, {
                Size = UDim2.new(0, 12, 0, 12), Position = UDim2.new(0, x, 0, 16),
                BackgroundColor3 = color, BorderSizePixel = 0,
                Text = "", AutoButtonColor = false, ZIndex = 106,
            })
            AddCorner(btn, 99)
            AddHover(btn)
            btn.MouseButton1Click:Connect(action)
            table.insert(Window._traffic, btn)
            return btn
        end
        TrafficLight(16, C(250, 93, 86), function() Window:Close() end)
        TrafficLight(36, C(252, 190, 57), function()
            Window:SetMinimized(not Window.Minimized)
        end)
        TrafficLight(56, C(88, 204, 108), function()
            maximized = not maximized
            if maximized then
                restoreSize = Vector2.new(Window.Width, Window.Height)
                restorePos = mainFrame.Position
                local vp = ViewportSize()
                Window.Width = math.min(vp.X - 24, 1180)
                Window.Height = math.min(vp.Y - 24, 820)
                Tween(mainFrame, 0.34, {
                    Size = UDim2.new(0, Window.Width, 0, Window.Height),
                    Position = UDim2.new(0.5, -Window.Width / 2, 0.5, -Window.Height / 2),
                })
            else
                Window.Width, Window.Height = restoreSize.X, restoreSize.Y
                Tween(mainFrame, 0.34, {
                    Size = UDim2.new(0, Window.Width, 0, Window.Height),
                    Position = restorePos,
                })
            end
            Window:ApplyResponsive()
            task.delay(0.36, function() Window:ApplyResponsive() end)
        end)
    end
    Connect(UserInputService.InputBegan, function(input, gameProcessed)
        if gameProcessed or UserInputService:GetFocusedTextBox() then return end
        if Window.ToggleKey and Window.ToggleKey ~= Enum.KeyCode.Unknown
            and input.KeyCode == Window.ToggleKey then
            Window:Toggle()
        end
    end)

    function Window:UpdateAllTabsVisual(instant, focusA, focusB)
        local current = EffectiveTheme()
        local apply = instant and SetInstant or function(object, props) Tween(object, 0.18, props) end
        for _, tabData in ipairs(Window.Tabs) do
          if not focusA or tabData == focusA or tabData == focusB then
            local selected = Window.CurrentTab == tabData
            if selected then
                apply(tabData.Button, {
                    BackgroundColor3 = current.ElementHoverBg,
                    BackgroundTransparency = current.ElementHoverTransparency,
                })
                apply(tabData.Label, { TextColor3 = current.TextPrimary })
                apply(tabData.Indicator, { BackgroundTransparency = 0 })
                SetGradientActive(tabData.Indicator, true)
                if tabData.IconBg then
                    apply(tabData.IconBg, {
                        BackgroundColor3 = current.Accent,
                        BackgroundTransparency = 0.82,
                    })
                end
                if tabData.IconImage then apply(tabData.IconImage, { ImageColor3 = current.Accent }) end
                if tabData.Stroke then apply(tabData.Stroke, { Transparency = 0.35 }) end
            else
                apply(tabData.Button, {
                    BackgroundColor3 = current.ElementBg,
                    BackgroundTransparency = 1,
                })
                apply(tabData.Label, { TextColor3 = current.TextSecondary })
                apply(tabData.Indicator, { BackgroundTransparency = 1 })
                if tabData.IconBg then
                    apply(tabData.IconBg, {
                        BackgroundColor3 = current.ElementBg,
                        BackgroundTransparency = current.ElementTransparency,
                    })
                end
                if tabData.IconImage then apply(tabData.IconImage, { ImageColor3 = current.TextSecondary }) end
                if tabData.Stroke then apply(tabData.Stroke, { Transparency = 0.72 }) end
            end
          end
        end
    end

    function Window:SelectTab(tabData)
        if not tabData then return end
        Window._builtInAutoSelected = false
        if Window.CurrentTab == tabData then
            if tabData.Tab and tabData.Tab._EnsureServerLoaded then
                tabData.Tab:_EnsureServerLoaded()
            end
            return
        end
        local oldTab = Window.CurrentTab
        local direction = 1
        if oldTab then
            local oldIndex, newIndex = 0, 0
            for index, data in ipairs(Window.Tabs) do
                if data == oldTab then oldIndex = index end
                if data == tabData then newIndex = index end
            end
            direction = newIndex >= oldIndex and 1 or -1
        end

        -- A token per switch: stale delays from an earlier switch can
        -- never hide or reset the frame of a newer switch.
        Window._tabTransitionToken = (Window._tabTransitionToken or 0) + 1
        local token = Window._tabTransitionToken
        local animate = Library.Settings.Animations ~= false
        local home = UDim2.new(0, 8, 0, 54)

        -- Rapid switching used to stack several old frames on screen.
        -- Anything that is neither the outgoing nor the incoming tab
        -- is hidden immediately.
        for _, data in ipairs(Window.Tabs) do
            if data ~= oldTab and data ~= tabData and data.Frame then
                CancelTweens(data.Frame)
                data.Frame.Visible = false
                data.Frame.Position = home
                data.Frame.GroupTransparency = 0
            end
        end

        if oldTab and oldTab.Frame then
            CancelTweens(oldTab.Frame)
            oldTab.Frame.ZIndex = 103
            if animate and oldTab.Frame.Visible then
                Tween(oldTab.Frame, 0.16, {
                    Position = UDim2.new(0, 8 - direction * 10, 0, 54),
                    GroupTransparency = 1,
                }, Enum.EasingStyle.Cubic, Enum.EasingDirection.In)
                task.delay(0.17, function()
                    if Window._tabTransitionToken == token
                        and Window.CurrentTab ~= oldTab then
                        oldTab.Frame.Visible = false
                        oldTab.Frame.Position = home
                        oldTab.Frame.GroupTransparency = 0
                    end
                end)
            else
                oldTab.Frame.Visible = false
                oldTab.Frame.Position = home
                oldTab.Frame.GroupTransparency = 0
            end
        end

        CancelTweens(tabData.Frame)
        tabData.Frame.Size = UDim2.new(1, -16, 1, -62)
        tabData.Frame.Position = animate
            and UDim2.new(0, 8 + direction * 14, 0, 54) or home
        tabData.Frame.GroupTransparency = animate and 1 or 0
        tabData.Frame.ZIndex = 104
        tabData.Frame.Visible = true
        Window.CurrentTab = tabData
        if animate then
            Tween(tabData.Frame, 0.24, {
                Position = home,
                GroupTransparency = 0,
            }, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
            task.delay(0.26, function()
                if Window._tabTransitionToken == token
                    and Window.CurrentTab == tabData then
                    tabData.Frame.Position = home
                    tabData.Frame.GroupTransparency = 0
                end
            end)
        end
        Window:UpdateAllTabsVisual(false, oldTab, tabData)

        -- Filtering/layout can be heavy on big tabs (Playground, Server).
        -- Defer it one frame so it never blocks the transition tween
        -- and leaves the old frame frozen on screen.
        task.defer(function()
            if Window._tabTransitionToken ~= token
                or Window.CurrentTab ~= tabData then
                return
            end
            Window:ApplyElementFilter()
            if tabData.Tab and tabData.Tab._QueueLayout then
                tabData.Tab:_QueueLayout()
            end
            if tabData.Tab and tabData.Tab._EnsureServerLoaded then
                tabData.Tab:_EnsureServerLoaded()
            end
        end)
    end

    function Window:GetTab(nameOrTab)
        if type(nameOrTab) == "table" then
            if nameOrTab._data then return nameOrTab end
            if nameOrTab.Tab then return nameOrTab.Tab end
        end
        local wanted = string.lower(tostring(nameOrTab or ""))
        for pass = 1, 2 do
            for _, tabData in ipairs(Window.Tabs) do
                local isBuiltIn = tabData.IsBuiltIn == true
                if (pass == 1 and not isBuiltIn) or (pass == 2 and isBuiltIn) then
                    if string.lower(tabData.Name) == wanted
                        or string.lower(tabData.NameID or tabData.Name) == wanted
                        or string.lower(LocalizeString(tabData.Name, tabData.NameID)) == wanted
                        or (tabData.BuiltInKey and string.lower(tabData.BuiltInKey) == wanted) then
                        return tabData.Tab
                    end
                end
            end
        end
        return nil
    end

    function Window:SelectTabByName(nameOrTab)
        local tab = Window:GetTab(nameOrTab)
        if tab and tab._data then
            Window:SelectTab(tab._data)
            return tab
        end
        return nil
    end

    function Window:TabGroup(name, groupOptions)
        if type(name) == "table" then
            groupOptions = groupOptions or name
            name = name.Name or name.Title or "Group"
        end
        groupOptions = type(groupOptions) == "table" and groupOptions or {}
        local layoutOrder = tonumber(groupOptions.LayoutOrder)
        if not layoutOrder then
            Window._tabOrder = Window._tabOrder + 1
            layoutOrder = Window._tabOrder
        end
        local groupName, groupNameID = LocalizedPair(name or "Group",
            groupOptions.NameID or groupOptions.TitleID or groupOptions.NameId or groupOptions.TitleId)
        local groupText = string.upper(LocalizeString(groupName, groupNameID))
        local labelWidth = clamp(math.max(#groupName, #groupNameID) * 6 + 10, 72, 154)
        local groupFrame = New("Frame", tabContainer, {
            Name = "TabGroup", Size = UDim2.new(1, 0, 0, 22),
            BackgroundTransparency = 1, BorderSizePixel = 0,
            LayoutOrder = layoutOrder, ZIndex = 103,
        })
        local groupLabel = ElementLabel(groupFrame, groupText,
            UDim2.new(0, labelWidth, 1, 0), UDim2.new(0, 4, 0, 2), "Bold", 9, "TextDark")
        groupLabel.ZIndex = 104
        local groupLocalizedEntry = RegisterLocalized(groupLabel, "Text", groupName, groupNameID,
            function(value) return string.upper(value) end)
        local groupLine = New("Frame", groupFrame, {
            Name = "GroupDivider", Size = UDim2.new(1, -(labelWidth + 16), 0, 1),
            Position = UDim2.new(0, labelWidth + 8, 0.5, 1),
            BorderSizePixel = 0, ZIndex = 103,
        })
        RegisterThemeable(groupLine, {
            BackgroundColor3 = "ElementStroke",
            BackgroundTransparency = function() return 0.6 end,
        })
        local group = {
            Name = groupName, NameID = groupNameID, Window = Window,
            Frame = groupFrame, Label = groupLabel, Divider = groupLine,
            LayoutOrder = layoutOrder,
            IsBuiltIn = groupOptions.BuiltIn == true,
            BuiltInKey = groupOptions.BuiltInKey,
            _localizedEntry = groupLocalizedEntry,
        }
        local groupInsertAt = #Window._groups + 1
        for index, existingGroup in ipairs(Window._groups) do
            if (existingGroup.LayoutOrder or index) > layoutOrder then
                groupInsertAt = index
                break
            end
        end
        table.insert(Window._groups, groupInsertAt, group)
        function group:Tab(tabName, icon, tabOptions)
            tabOptions = type(tabOptions) == "table" and tabOptions or {}
            if group.IsBuiltIn and not tabOptions.LayoutOrder and not tabOptions.BuiltInKey then
                Window._builtInCustomOrder = Window._builtInCustomOrder + 1
                tabOptions.LayoutOrder = Window._builtInCustomOrder
                tabOptions.InBuiltInGroup = true
            end
            return Window:CreateTab(tabName, icon, tabOptions)
        end
        group.CreateTab = group.Tab
        group.AddTab = group.Tab
        function group:GetLocalizedName()
            return LocalizeString(group.Name, group.NameID)
        end
        function group:SetName(newName, newNameID)
            group.Name, group.NameID = LocalizedPair(newName, newNameID)
            local width = clamp(math.max(#group.Name, #group.NameID) * 6 + 10, 72, 154)
            group.Label.Size = UDim2.new(0, width, 1, 0)
            group._localizedEntry = SetLocalizedEntry(group._localizedEntry, group.Label, "Text",
                group.Name, group.NameID, function(value) return string.upper(value) end)
            if group.Divider then
                group.Divider.Size = UDim2.new(1, -(width + 16), 0, 1)
                group.Divider.Position = UDim2.new(0, width + 8, 0.5, 1)
            end
            return group
        end
        Window:ApplyResponsive()
        return group
    end
    Window.CreateTabGroup = Window.TabGroup
    Window.AddTabGroup = Window.TabGroup

    function Window:CreateTab(name, icon, tabOptions)
        if type(icon) == "table" and tabOptions == nil then
            tabOptions = icon
            icon = tabOptions.Icon
        end
        tabOptions = type(tabOptions) == "table" and tabOptions or {}
        if type(name) == "table" then
            for key, value in pairs(name) do
                if tabOptions[key] == nil then tabOptions[key] = value end
            end
            icon = icon or name.Icon
            name = name.Name or "Tab"
        end
        local builtInKey = tabOptions.BuiltInKey
        local layoutOrder = tonumber(tabOptions.LayoutOrder)
        if not layoutOrder then
            Window._tabOrder = Window._tabOrder + 1
            layoutOrder = Window._tabOrder
        end
        local tabName, tabNameID = LocalizedPair(name or "Tab",
            tabOptions.NameID or tabOptions.TitleID or tabOptions.NameId or tabOptions.TitleId)
        local Tab = {
            Name = tabName, NameID = tabNameID, Window = Window,
            IsBuiltIn = builtInKey ~= nil, BuiltInKey = builtInKey,
            InBuiltInGroup = builtInKey ~= nil or tabOptions.InBuiltInGroup == true,
            LayoutOrder = layoutOrder,
            Columns = clamp(math.floor(tonumber(Window.Columns) or 2), 1, 4),
            _elements = {}, _sections = {}, _flow = {}, _order = 0,
            _pendingSection = nil, _autoCount = 0,
            _layoutQueued = false, _layoutUntil = 0,
        }
        local tabContent, holder
        local function EffectiveColumns(requested, contentWidth)
            requested = clamp(math.floor(tonumber(requested) or 2), 1, 4)
            if contentWidth < 480 then return 1 end
            if contentWidth < 680 then return math.min(requested, 2) end
            if contentWidth < 880 then return math.min(requested, 3) end
            return requested
        end
        local function ItemHeight(item)
            local instance = item.Instance
            if not instance or not instance.Visible then return 0 end
            local offset = instance.Size.Y.Offset
            if offset and offset > 0 then return offset end
            return instance.AbsoluteSize.Y
        end
        function Tab:_BodyHeight(section)
            local total, count = 0, 0
            for _, item in ipairs(section._items or {}) do
                if item.Instance and item.Instance.Visible and not item.Destroyed then
                    total = total + ItemHeight(item)
                    count = count + 1
                end
            end
            if count > 1 then total = total + (count - 1) * 6 end
            return total + 10 -- body padding top 2 + bottom 8
        end
        function Tab:_SectionHeight(section)
            if not section.Card or not section.Card.Visible then return 0 end
            if section.Collapsed and not section._animating then return 36 end
            if section._animating and section.Body then
                return 36 + section.Body.AbsoluteSize.Y
            end
            local bodyHeight = Tab:_BodyHeight(section)
            if section.BodyLayout then
                bodyHeight = math.max(bodyHeight, section.BodyLayout.AbsoluteContentSize.Y)
            end
            return 36 + bodyHeight
        end
        -- Masonry layout: every column stacks independently, so a short
        -- section never leaves a big empty gap under it, and a tall/open
        -- section pushes only its own column down (no overlap, ever).
        function Tab:_LayoutSections()
            if not tabContent or not holder then return end
            local contentWidth = holder.AbsoluteSize.X
            if contentWidth <= 0 then
                contentWidth = math.max(280, Window.Width - Window.SidebarWidth - 30)
            end
            local requested = Tab.Columns
            for _, section in ipairs(Tab._sections) do
                if section.Card and section.Card.Visible and not section.Full then
                    requested = math.max(requested, section.RequestedColumns or Tab.Columns)
                end
            end
            local effective = EffectiveColumns(requested, contentWidth)
            local gap = EffectiveCompact() and 8 or 12
            local heights = {}
            for index = 1, effective do heights[index] = 0 end
            local function ColumnTop(first, last)
                local top = 0
                for index = first, last do top = math.max(top, heights[index] or 0) end
                return top
            end
            for _, flow in ipairs(Tab._flow) do
                if flow.IsSection then
                    local section = flow.Section
                    if section.Card and section.Card.Visible then
                        local col, span
                        if section.Full then
                            col, span = 1, effective
                        else
                            col = ((math.max(1, section.ColumnIndex or 1) - 1) % effective) + 1
                            span = clamp(section.Span or 1, 1, effective - col + 1)
                        end
                        local height = Tab:_SectionHeight(section)
                        local y = ColumnTop(col, col + span - 1)
                        section.Card.Position = UDim2.new(
                            (col - 1) / effective, (col - 1) * gap / effective, 0, y)
                        section.Card.Size = UDim2.new(
                            span / effective, gap * (span - effective) / effective, 0, height)
                        if section.Body and not section._animating then
                            section.Body.Size = UDim2.new(1, 0, 0, math.max(0, height - 36))
                        end
                        for index = col, col + span - 1 do
                            heights[index] = y + height + gap
                        end
                    end
                else
                    local item = flow.Item
                    if item.Instance and item.Instance.Visible and not item.Destroyed then
                        local height = ItemHeight(item)
                        local y = ColumnTop(1, effective)
                        item.Instance.Position = UDim2.new(0, 0, 0, y)
                        item.Instance.Size = UDim2.new(1, 0, 0, height)
                        for index = 1, effective do
                            heights[index] = y + height + gap
                        end
                    end
                end
            end
            local total = math.max(0, ColumnTop(1, effective) - gap)
            holder.Size = UDim2.new(1, -6, 0, total)
            -- Canvas ends right at the last component (+8 bottom padding),
            -- so scrolling stops exactly there.
            tabContent.CanvasSize = UDim2.new(0, 0, 0, total + 8)
            Tab._contentHeight = total
        end
        function Tab:_QueueLayout(duration)
            if duration then
                Tab._layoutUntil = math.max(Tab._layoutUntil or 0, os.clock() + duration)
            end
            if Tab._layoutQueued then return end
            Tab._layoutQueued = true
            task.spawn(function()
                repeat
                    Tab:_LayoutSections()
                    if os.clock() >= (Tab._layoutUntil or 0) then break end
                    task.wait()
                until false
                Tab._layoutQueued = false
                Tab:_LayoutSections()
            end)
        end
        function Tab:SetColumns(count, silent)
            count = clamp(math.floor(tonumber(count) or 2), 1, 4)
            Tab.Columns = count
            local autoIndex = 0
            for _, section in ipairs(Tab._sections) do
                if not section.Full then
                    if not section._explicitColumns then
                        section.RequestedColumns = count
                    end
                    if section._autoColumn then
                        autoIndex = autoIndex + 1
                        section.ColumnIndex = ((autoIndex - 1) % count) + 1
                        section.Column = section.ColumnIndex
                    end
                end
            end
            Tab._autoCount = autoIndex
            Tab:_QueueLayout(0.2)
            if not silent then
                Library.Settings.Columns = count
                Library:SaveSettings()
            end
            return count
        end
        local tabGroup = New("CanvasGroup", contentArea, {
            Name = Tab.Name .. "Frame", Size = UDim2.new(1, -16, 1, -62),
            Position = UDim2.new(0, 8, 0, 54), BackgroundTransparency = 1,
            BorderSizePixel = 0, GroupTransparency = 0,
            Visible = false, ZIndex = 103,
        })
        tabContent = New("ScrollingFrame", tabGroup, {
            Name = Tab.Name, Size = UDim2.new(1, 0, 1, 0),
            Position = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 1,
            BorderSizePixel = 0, ScrollBarThickness = 4,
            ScrollBarImageTransparency = 0.4,
            CanvasSize = UDim2.new(0, 0, 0, 0), Visible = true, ZIndex = 103,
        })
        RegisterThemeable(tabContent, { ScrollBarImageColor3 = "ElementStroke" })
        holder = New("Frame", tabContent, {
            Name = "ContentHolder", Size = UDim2.new(1, -6, 0, 0),
            Position = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 1,
            BorderSizePixel = 0, ClipsDescendants = false, ZIndex = 103,
        })
        Tab.Frame = tabGroup
        Tab.ScrollFrame = tabContent
        Tab.Holder = holder
        tabContent:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            Tab:_QueueLayout()
        end)

        local tabButton = New("TextButton", tabContainer, {
            Size = layout == "Top" and UDim2.new(0, EffectiveCompact() and 104 or 122, 1, 0)
                or UDim2.new(1, 0, 0, EffectiveCompact() and 32 or 38),
            Text = "", AutoButtonColor = false, BorderSizePixel = 0,
            LayoutOrder = layoutOrder, ClipsDescendants = true, ZIndex = 104,
        })
        AddCorner(tabButton, UI.Radius)
        AddGlass(tabButton, 118, 0.94)
        local tabStroke = AddStroke(tabButton, 1, 0.72)
        AddAnimatedGradient(tabStroke, 0, true)
        local indicator = New("Frame", tabButton, {
            Size = UDim2.new(0, 3, 0, 18), Position = UDim2.new(0, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5), BackgroundTransparency = 1,
            BorderSizePixel = 0, ZIndex = 105,
        })
        AddCorner(indicator, 99)
        AddAnimatedGradient(indicator, 90, true)
        local iconBg = New("Frame", tabButton, {
            Name = "TabIconBg", Size = UDim2.new(0, 24, 0, 24),
            Position = UDim2.new(0, 7, 0.5, -12),
            BorderSizePixel = 0, ZIndex = 105,
        })
        AddCorner(iconBg, 7)
        AddGlass(iconBg, 118, 0.94)
        RegisterThemeable(iconBg, { BackgroundColor3 = "ElementBg", BackgroundTransparency = "ElementTransparency" })
        local iconImage = New("ImageLabel", iconBg, {
            Name = "TabIcon", Size = UDim2.new(0, 16, 0, 16),
            Position = UDim2.new(0.5, -8, 0.5, -8),
            BackgroundTransparency = 1, BorderSizePixel = 0,
            Image = ResolveIcon(icon, Tab.Name), ZIndex = 120,
        })
        RegisterThemeable(iconImage, { ImageColor3 = "TextSecondary" })
        local tabLabel = ElementLabel(tabButton, LocalizeString(Tab.Name, Tab.NameID),
            UDim2.new(1, -46, 1, 0), UDim2.new(0, 38, 0, 0), "Bold", 12, "TextSecondary")
        tabLabel.ZIndex = 120
        local tabLocalizedEntry = RegisterLocalized(tabLabel, "Text", Tab.Name, Tab.NameID)
        local tabDivider = New("Frame", tabButton, {
            Name = "TabDivider", Size = UDim2.new(1, -24, 0, 1),
            Position = UDim2.new(0, 12, 1, -2),
            BorderSizePixel = 0, ZIndex = 105,
        })
        AddCorner(tabDivider, 99)
        RegisterThemeable(tabDivider, {
            BackgroundColor3 = "ElementStroke",
            BackgroundTransparency = function() return 0.68 end,
        })
        local tabScale = AddScale(tabButton)
        AddHover(tabButton, tabScale, 1.025)
        AddPress(tabButton, tabScale)

        local tabData = {
            Name = Tab.Name, NameID = Tab.NameID, Button = tabButton, Label = tabLabel,
            _localizedEntry = tabLocalizedEntry,
            IconImage = iconImage, IconBg = iconBg, Divider = tabDivider,
            Stroke = tabStroke, Indicator = indicator, Frame = tabGroup, Tab = Tab,
            LayoutOrder = layoutOrder, IsBuiltIn = Tab.IsBuiltIn,
            BuiltInKey = builtInKey, InBuiltInGroup = Tab.InBuiltInGroup,
        }
        Tab._data = tabData
        function Tab:GetLocalizedName()
            return LocalizeString(Tab.Name, Tab.NameID)
        end
        function Tab:SetName(newName, newNameID)
            Tab.Name, Tab.NameID = LocalizedPair(newName, newNameID)
            tabData.Name, tabData.NameID = Tab.Name, Tab.NameID
            tabData._localizedEntry = SetLocalizedEntry(
                tabData._localizedEntry, tabLabel, "Text", Tab.Name, Tab.NameID)
            if Window.CurrentTab == tabData then Window:ApplyElementFilter() end
            return Tab
        end
        local tabInsertAt = #Window.Tabs + 1
        for index, existingTab in ipairs(Window.Tabs) do
            if (existingTab.LayoutOrder or index) > layoutOrder then
                tabInsertAt = index
                break
            end
        end
        table.insert(Window.Tabs, tabInsertAt, tabData)
        tabButton.MouseButton1Click:Connect(function()
            Window:SelectTab(tabData)
        end)
        Window:ApplyResponsive()
        Window:UpdateAllTabsVisual(true)

        function Tab:_NextOrder()
            Tab._order = Tab._order + 1
            return Tab._order
        end

        function Tab:_MakeElement(className, height, searchText, kind, elementOptions)
            elementOptions = elementOptions or {}
            local normalHeight = height
            if EffectiveCompact() and (kind == "Button" or kind == "Toggle" or kind == "Input"
                or kind == "Dropdown" or kind == "Keybind" or kind == "ColorPicker") then
                height = height - 4
            end
            local section = Tab._pendingSection
            local parent = section and section.Body or holder
            local widthOffset = 0
            local order
            if section then
                section._order = (section._order or 0) + 1
                order = section._order
            else
                order = Tab:_NextOrder()
            end
            local element = New(className, parent, {
                Size = UDim2.new(1, widthOffset, 0, height), BorderSizePixel = 0,
                LayoutOrder = order, ClipsDescendants = true,
                Active = true, ZIndex = 104,
            })
            element:SetAttribute("NovaActive", false)
            element:SetAttribute("NovaNormalHeight", normalHeight)
            element:SetAttribute("NovaWidthOffset", widthOffset)
            AddCorner(element, UI.Radius)
            AddGlass(element, 118, 0.94)
            RegisterThemeable(element, { BackgroundColor3 = "ElementBg", BackgroundTransparency = "ElementTransparency" })
            local stroke = AddStroke(element, 1, 0.72)
            AddAnimatedGradient(stroke, 0, true)
            local item = {
                Instance = element,
                SearchText = string.lower(tostring(searchText or "")),
                SearchExtra = tostring(searchText or ""),
                Kind = kind or "Element", Section = section,
                UserVisible = elementOptions.Visible ~= false,
                Disabled = false, Destroyed = false, Open = false,
            }
            table.insert(Tab._elements, item)
            if section then
                table.insert(section._items, item)
            else
                item.IsDirect = true
                table.insert(Tab._flow, { Item = item })
            end
            local lastHeight = height
            element:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                if math.abs(element.AbsoluteSize.Y - lastHeight) > 1 then
                    lastHeight = element.AbsoluteSize.Y
                    Tab:_QueueLayout()
                end
            end)
            local scale = AddScale(element)
            if Window.CurrentTab and Window.CurrentTab.Tab == Tab then
                Window:ApplyElementFilter()
            end
            Tab:_QueueLayout()
            return element, stroke, scale, item
        end

        function Tab:_Hover(element, stroke, scale)
            element.MouseEnter:Connect(function()
                if element:GetAttribute("NovaDisabled") then return end
                local current = EffectiveTheme()
                Tween(element, 0.18, {
                    BackgroundColor3 = current.ElementHoverBg,
                    BackgroundTransparency = current.ElementHoverTransparency,
                })
                Tween(stroke, 0.18, { Transparency = 0.45 })
            end)
            element.MouseLeave:Connect(function()
                local current = EffectiveTheme()
                Tween(element, 0.22, {
                    BackgroundColor3 = current.ElementBg,
                    BackgroundTransparency = element:GetAttribute("NovaDisabled") and 0.55 or current.ElementTransparency,
                })
                Tween(stroke, 0.22, { Transparency = 0.72 })
                HideTooltip()
            end)
        end

        function Tab:CreateSection(name, sectionOptions)
            if type(name) == "table" then
                sectionOptions = name
                name = sectionOptions.Name or sectionOptions.Title or "Section"
            end
            sectionOptions = sectionOptions or {}
            local sectionName, sectionNameID = LocalizedPair(name or "Section",
                sectionOptions.NameID or sectionOptions.TitleID or sectionOptions.NameId or sectionOptions.TitleId)
            local sectionDescription, sectionDescriptionID = LocalizedPairFromOptions(
                sectionOptions, { "Description", "Desc" })
            local section = {
                Name = sectionName, NameID = sectionNameID,
                Description = sectionDescription, DescriptionID = sectionDescriptionID,
                Collapsed = sectionOptions.Collapsed == true,
                Tab = Tab, _items = {}, _order = 0,
                _visibleChildren = 0, _animating = false,
            }
            table.insert(Tab._sections, section)

            -- Custom columns: Column = 1|2|3|4|"Left"|"Right"|"Full"|"Auto",
            -- Columns = 1..4 (per row), Span = 1..4.
            local columnRaw = sectionOptions.Column or sectionOptions.Side or "Auto"
            local explicitColumns = sectionOptions.Columns ~= nil
            local requestedColumns = clamp(math.floor(tonumber(sectionOptions.Columns) or Tab.Columns or 2), 1, 4)
            local columnIndex, isFull = nil, false
            if type(columnRaw) == "number" then
                columnIndex = clamp(math.floor(columnRaw), 1, 4)
                requestedColumns = math.max(requestedColumns, columnIndex)
            elseif columnRaw == "Full" then
                isFull = true
                requestedColumns = 1
                columnIndex = 1
            elseif columnRaw == "Left" then
                columnIndex = 1
                requestedColumns = math.max(requestedColumns, 2)
            elseif columnRaw == "Right" then
                columnIndex = 2
                requestedColumns = math.max(requestedColumns, 2)
            end
            local isAuto = columnIndex == nil and not isFull
            if isAuto then
                Tab._autoCount = Tab._autoCount + 1
                columnIndex = ((Tab._autoCount - 1) % requestedColumns) + 1
            end
            section.ColumnIndex = columnIndex
            section.Column = columnIndex
            section.Full = isFull
            section.RequestedColumns = requestedColumns
            section._explicitColumns = explicitColumns
            section._autoColumn = isAuto
            section.Span = clamp(math.floor(tonumber(sectionOptions.Span) or 1), 1, 4)
            table.insert(Tab._flow, { IsSection = true, Section = section })

            local card = New("Frame", holder, {
                Name = "Section_" .. section.Name,
                Size = UDim2.new(1, 0, 0, 36),
                Position = UDim2.new(0, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                ClipsDescendants = true,
                BorderSizePixel = 0, ZIndex = 103,
            })
            AddCorner(card, UI.RadiusLarge)
            AddGlass(card, 124, 0.95)
            RegisterThemeable(card, { BackgroundColor3 = "HeaderBg", BackgroundTransparency = "HeaderTransparency" })
            local cardStroke = AddStroke(card, 1, 0.62)
            AddAnimatedGradient(cardStroke, 0, true)
            section.Card = card
            section.Instance = card

            local header = New("TextButton", card, {
                Name = "SectionHeader", Size = UDim2.new(1, 0, 0, 36),
                Text = "", AutoButtonColor = false, BorderSizePixel = 0,
                BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 104,
            })
            section.Header = header
            local accentBar = New("Frame", header, {
                Size = UDim2.new(0, 3, 0, 14), Position = UDim2.new(0, 12, 0.5, -7),
                BorderSizePixel = 0, ZIndex = 105,
            })
            AddCorner(accentBar, 99)
            AddAnimatedGradient(accentBar, 90, true)
            local label = ElementLabel(header, LocalizeString(section.Name, section.NameID),
                UDim2.new(1, -110, 0, 18), UDim2.new(0, 22, 0, 3), "Bold", 12, "TextPrimary")
            label.ZIndex = 105
            local desc = ElementLabel(header,
                sectionDescription ~= nil and LocalizeString(sectionDescription, sectionDescriptionID) or "",
                UDim2.new(1, -110, 0, 13), UDim2.new(0, 22, 0, 20), "Medium", 10, "TextSecondary")
            desc.ZIndex = 105
            if sectionDescription == nil or (sectionDescription == "" and sectionDescriptionID == "") then
                label.Position = UDim2.new(0, 22, 0.5, -9)
            end
            local countPill = New("Frame", header, {
                Size = UDim2.new(0, 26, 0, 18), Position = UDim2.new(1, -66, 0.5, -9),
                BorderSizePixel = 0, ZIndex = 105,
            })
            AddCorner(countPill, UI.RadiusSmall)
            AddGlass(countPill, 112, 0.92)
            RegisterThemeable(countPill, { BackgroundColor3 = "ElementBg", BackgroundTransparency = "ElementTransparency" })
            local countLabel = ElementLabel(countPill, "0",
                UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), "Bold", 9, "TextSecondary")
            countLabel.TextXAlignment = Enum.TextXAlignment.Center
            countLabel.ZIndex = 106
            section.CountLabel = countLabel
            local chevron = MakeLucideIcon(header, "chevron-down", 18,
                UDim2.new(1, -26, 0.5, 0), "TextSecondary", 105)
            chevron.Rotation = section.Collapsed and -90 or 0
            section.Chevron = chevron
            AddHover(header)

            local body = New("Frame", card, {
                Name = "SectionBody", Size = UDim2.new(1, 0, 0, 0),
                Position = UDim2.new(0, 0, 0, 36),
                AutomaticSize = Enum.AutomaticSize.None,
                BackgroundTransparency = 1, BorderSizePixel = 0,
                ClipsDescendants = true, Visible = not section.Collapsed, ZIndex = 104,
            })
            local bodyLayout = New("UIListLayout", body, {
                Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
            })
            New("UIPadding", body, {
                PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
                PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8),
            })
            section.Body = body
            section.BodyLayout = bodyLayout
            bodyLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                Tab:_QueueLayout()
            end)
            local lastCardHeight = 0
            card:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                if math.abs(card.AbsoluteSize.Y - lastCardHeight) > 1 then
                    lastCardHeight = card.AbsoluteSize.Y
                    Tab:_QueueLayout()
                end
            end)

            local sectionAliases = SearchAliases(section.Name, section.NameID)
                .. " " .. SearchAliases(section.Description, section.DescriptionID)
            local item = {
                Instance = card, IsSectionHeader = true, Section = section,
                SearchText = sectionAliases, SearchExtra = sectionAliases,
                Kind = "Section", UserVisible = true,
                Disabled = false, Destroyed = false, Open = false,
                NameLabel = label, DescriptionLabel = desc,
            }
            section._headerItem = item
            table.insert(Tab._elements, item)

            local function AnimateCollapse()
                section._animating = true
                Tab:_QueueLayout(0.45)
                Tween(chevron, 0.28, { Rotation = section.Collapsed and -90 or 0 })
                if section.Collapsed then
                    local startHeight = body.AbsoluteSize.Y
                    body.AutomaticSize = Enum.AutomaticSize.None
                    body.Size = UDim2.new(1, 0, 0, startHeight)
                    Tween(body, 0.3, { Size = UDim2.new(1, 0, 0, 0) })
                    task.delay(0.31, function()
                        section._animating = false
                        if section.Collapsed then
                            body.Visible = false
                        end
                        Window:ApplyElementFilter()
                    end)
                else
                    body.Visible = true
                    local target = math.max(Tab:_BodyHeight(section), bodyLayout.AbsoluteContentSize.Y)
                    body.AutomaticSize = Enum.AutomaticSize.None
                    body.Size = UDim2.new(1, 0, 0, 0)
                    Tween(body, 0.32, { Size = UDim2.new(1, 0, 0, target) })
                    task.delay(0.33, function()
                        section._animating = false
                        body.AutomaticSize = Enum.AutomaticSize.None
                        Window:ApplyElementFilter()
                    end)
                end
            end
            section._AnimateCollapse = AnimateCollapse

            local controller = MakeController(Tab, item, {
                Name = section.Name, NameID = section.NameID,
                Description = section.Description, DescriptionID = section.DescriptionID,
                Tooltip = sectionOptions.Tooltip, TooltipID = sectionOptions.TooltipID,
            }, function()
                return not section.Collapsed
            end, function(value)
                local newCollapsed = value ~= true
                if newCollapsed ~= section.Collapsed then
                    section.Collapsed = newCollapsed
                    AnimateCollapse()
                end
            end)
            section.Controller = controller
            controller._onNameChanged = function(english, indonesian)
                section.Name, section.NameID = english, indonesian
                card.Name = "Section_" .. english
                item.SearchExtra = SearchAliases(section.Name, section.NameID)
                    .. " " .. SearchAliases(section.Description, section.DescriptionID)
                item.SearchText = item.SearchExtra
            end
            function section:GetLocalizedName()
                return LocalizeString(section.Name, section.NameID)
            end
            function section:SetName(newName, newNameID)
                controller:SetName(newName, newNameID)
                return section
            end
            function section:SetDescription(text, textID)
                controller:SetDescription(text, textID)
                section.Description, section.DescriptionID = controller.Description, controller.DescriptionID
                item.SearchExtra = SearchAliases(section.Name, section.NameID)
                    .. " " .. SearchAliases(section.Description, section.DescriptionID)
                item.SearchText = item.SearchExtra
                if section.Description == "" and section.DescriptionID == "" then
                    label.Position = UDim2.new(0, 22, 0.5, -9)
                else
                    label.Position = UDim2.new(0, 22, 0, 3)
                end
                Window:ApplyElementFilter()
                return section
            end
            function section:SetCollapsed(state)
                controller:Set(not state, true, true)
            end
            header.MouseButton1Click:Connect(function()
                section:SetCollapsed(not section.Collapsed)
            end)
            local methods = {
                "CreateParagraph", "CreateLabel", "CreateDivider", "CreateImage", "CreateButton",
                "CreateButtonRow", "CreateToggle", "CreateSlider", "CreateRangeSlider",
                "CreateDropdown", "CreateMultiDropdown", "CreatePlayerDropdown", "CreateTeamDropdown",
                "CreateInput", "CreateTextBox", "CreateKeybind", "CreateColorPicker",
                "CreateProgressBar", "CreateStatTiles", "CreateGraph", "CreateRing",
            }
            for _, method in ipairs(methods) do
                section[method] = function(_, ...)
                    Tab._pendingSection = section
                    local result = Tab[method](Tab, ...)
                    Tab._pendingSection = nil
                    return result
                end
            end
            for _, method in ipairs(methods) do
                section[string.sub(method, 7)] = section[method]
            end
            section.AddParagraph = section.CreateParagraph
            section.AddLabel = section.CreateLabel
            section.AddButton = section.CreateButton
            section.AddToggle = section.CreateToggle
            section.AddSlider = section.CreateSlider
            section.AddDropdown = section.CreateDropdown
            section.AddTextbox = section.CreateInput
            section.AddKeybind = section.CreateKeybind
            section.AddColorPicker = section.CreateColorPicker
            if Window.CurrentTab and Window.CurrentTab.Tab == Tab then
                Window:ApplyElementFilter()
            end
            Tab:_QueueLayout()
            return section
        end
        Tab.AddSection = Tab.CreateSection
        Tab.Section = Tab.CreateSection
        Tab.Groupbox = Tab.CreateSection
        Tab.CreateGroupbox = Tab.CreateSection

        if Library._AttachTabComponents then Library._AttachTabComponents(Tab) end

        local shouldFocusFirstUserTab = not Tab.IsBuiltIn
            and not Window._hasUserTab
            and Window._builtInAutoSelected
            and Window.CurrentTab ~= nil
            and Window.CurrentTab ~= tabData
        if not Tab.IsBuiltIn then Window._hasUserTab = true end
        if not Window._firstTab then
            Window._firstTab = true
            Window.CurrentTab = tabData
            tabData.Frame.Visible = true
            if Tab.IsBuiltIn and Window._creatingBuiltInTabs then
                Window._builtInAutoSelected = true
            end
            Window:UpdateAllTabsVisual()
            Window:ApplyElementFilter()
        elseif shouldFocusFirstUserTab then
            Window._builtInAutoSelected = false
            if Window.IsOpen and not Window.Minimized then
                Window:SelectTab(tabData)
            else
                local oldTab = Window.CurrentTab
                if oldTab and oldTab.Frame then
                    oldTab.Frame.Visible = false
                    oldTab.Frame.Position = UDim2.new(0, 8, 0, 54)
                end
                tabData.Frame.Position = UDim2.new(0, 8, 0, 54)
                tabData.Frame.GroupTransparency = 0
                tabData.Frame.Visible = true
                Window.CurrentTab = tabData
                Window:UpdateAllTabsVisual()
                Window:ApplyElementFilter()
                Tab:_QueueLayout()
            end
        end
        return Tab
    end
    Window.AddTab = Window.CreateTab
    Window.MakeTab = Window.CreateTab

    Window:SetCompactMode(Library.Settings.Compact)
    mainScale.Scale = Library.Settings.Scale / 100
    ApplyFontSettings()
    ApplyCornerSettings()
    ApplyGlassSettings()
    RefreshNotifyHolder()
    if Library.Settings.Watermark then
        Library:Watermark(Window.Name, Window.NameID or options.NameID)
    end
    if Library.Settings.KeybindList then Library:KeybindList() end

    -- Attach built-in constructors and create the UI Library group before
    -- loading finishes, so OnLoaded and the first user tab see final state.
    if Library._AttachWindowMethods then Library._AttachWindowMethods(Window) end
    if Library._CreateBuiltInTabs then Library._CreateBuiltInTabs(Window, options) end

    if options.Loading ~= false then
        -- Welcome loading screen: greeting first, progress second.
        local overlay = New("Frame", gui, {
            Name = "LouisHubLoading", Size = UDim2.new(1, 0, 1, 0),
            BackgroundColor3 = C(5, 6, 11), BackgroundTransparency = 1,
            BorderSizePixel = 0, ZIndex = 940,
        })
        Tween(overlay, 0.35, { BackgroundTransparency = 0.38 })
        local card = New("Frame", overlay, {
            Size = UDim2.new(0, 460, 0, 308), Position = UDim2.new(0.5, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = theme.HeaderBg,
            BackgroundTransparency = math.min(theme.HeaderTransparency + 0.02, 0.3),
            BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 941,
        })
        AddCorner(card, 20)
        AddGlass(card, 122, 0.92)
        RegisterThemeable(card, {
            BackgroundColor3 = "HeaderBg",
            BackgroundTransparency = function(current)
                return math.min(current.HeaderTransparency + 0.02, 0.3)
            end,
        })
        local cardStroke = AddStroke(card, 1.4, 0.2)
        AddAnimatedGradient(cardStroke, 0, true)
        -- Ambient gradient orbs inside the card
        local orbA = New("Frame", card, {
            Size = UDim2.new(0, 210, 0, 210), Position = UDim2.new(0, -80, 0, -110),
            BackgroundTransparency = 0.62, BorderSizePixel = 0, ZIndex = 941,
        })
        AddCorner(orbA, 99)
        AddAnimatedGradient(orbA, 35, true)
        local orbB = New("Frame", card, {
            Size = UDim2.new(0, 170, 0, 170), Position = UDim2.new(1, -70, 1, -60),
            BackgroundTransparency = 0.7, BorderSizePixel = 0, ZIndex = 941,
        })
        AddCorner(orbB, 99)
        AddAnimatedGradient(orbB, 215, true)
        local brandEnglish, brandIndonesian = LocalizedPair(Window.Name, Window.NameID or options.NameID)
        local welcomeEnglish, welcomeIndonesian = LocalizedOption(options, { "WelcomeTitle" },
            "Welcome back, " .. LocalPlayer.DisplayName,
            "Selamat datang kembali, " .. LocalPlayer.DisplayName)
        local welcomeTextEnglish, welcomeTextIndonesian = LocalizedOption(options, { "WelcomeText" },
            "Great to see you again. Give us a moment to get everything ready.",
            "Senang melihatmu lagi. Sebentar ya, kami siapkan semuanya untukmu.")
        local loadingEnglish, loadingIndonesian = LocalizedOption(options, { "LoadingText" },
            "Preparing theme...", "Menyiapkan tema...")
        local defaultTipEnglish, defaultTipIndonesian
        if Window.ToggleKey and Window.ToggleKey ~= Enum.KeyCode.Unknown then
            defaultTipEnglish = "Tip: press " .. Window.ToggleKey.Name .. " to open / close the menu"
            defaultTipIndonesian = "Tip: tekan " .. Window.ToggleKey.Name .. " untuk membuka / menutup menu"
        else
            defaultTipEnglish = "Tip: use the floating button to open / close the menu"
            defaultTipIndonesian = "Tip: gunakan tombol melayang untuk membuka / menutup menu"
        end
        local tipEnglish, tipIndonesian = LocalizedOption(options, { "LoadingTip" },
            defaultTipEnglish, defaultTipIndonesian)
        -- Brand row
        local loadLogo = New("ImageLabel", card, {
            Size = UDim2.new(0, 52, 0, 52), Position = UDim2.new(0, 28, 0, 26),
            BackgroundTransparency = 1, BorderSizePixel = 0,
            Image = options.Icon or "rbxthumb://type=Asset&id=10734887784&w=150&h=150",
            ZIndex = 943,
        })
        AddCorner(loadLogo, UI.RadiusLarge)
        local brand = ElementLabel(card, LocalizeString(brandEnglish, brandIndonesian),
            UDim2.new(1, -120, 0, 22), UDim2.new(0, 92, 0, 30), "Bold", 16, "TextPrimary")
        brand.ZIndex = 943
        RegisterLocalized(brand, "Text", brandEnglish, brandIndonesian)
        local brandSub = ElementLabel(card, "LouisHub UI  •  v" .. Library.Version,
            UDim2.new(1, -120, 0, 16), UDim2.new(0, 92, 0, 54), "Medium", 10, "TextSecondary")
        brandSub.ZIndex = 943
        -- Welcome greeting
        local welcome = ElementLabel(card,
            LocalizeString(welcomeEnglish, welcomeIndonesian),
            UDim2.new(1, -56, 0, 32), UDim2.new(0, 28, 0, 96), "Bold", 24, "TextPrimary")
        welcome.ZIndex = 943
        RegisterLocalized(welcome, "Text", welcomeEnglish, welcomeIndonesian)
        local welcomeSub = ElementLabel(card,
            LocalizeString(welcomeTextEnglish, welcomeTextIndonesian),
            UDim2.new(1, -56, 0, 34), UDim2.new(0, 28, 0, 130), "Regular", 11, "TextSecondary")
        welcomeSub.TextWrapped = true
        welcomeSub.TextYAlignment = Enum.TextYAlignment.Top
        welcomeSub.ZIndex = 943
        RegisterLocalized(welcomeSub, "Text", welcomeTextEnglish, welcomeTextIndonesian)
        -- Status row with spinner
        local spinner = New("Frame", card, {
            Name = "LoadingSpinner",
            Size = UDim2.new(0, 20, 0, 20), Position = UDim2.new(0, 28, 0, 176),
            BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 943,
        })
        local spinnerRing = New("Frame", spinner, {
            Size = UDim2.new(1, -4, 1, -4), Position = UDim2.new(0, 2, 0, 2),
            BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 943,
        })
        AddCorner(spinnerRing, 99)
        local spinnerStroke = AddStroke(spinnerRing, 2, 0.45)
        RegisterThemeable(spinnerStroke, { Color = "TextSecondary" })
        local spinnerDot = New("Frame", spinner, {
            Size = UDim2.new(0, 5, 0, 5), Position = UDim2.new(0.5, -2, 0, 0),
            BorderSizePixel = 0, ZIndex = 944,
        })
        AddCorner(spinnerDot, 99)
        AddAnimatedGradient(spinnerDot, 0, true)
        local loadStatus = ElementLabel(card, LocalizeString(loadingEnglish, loadingIndonesian),
            UDim2.new(1, -140, 0, 20), UDim2.new(0, 54, 0, 176), "Medium", 11, "TextSecondary")
        loadStatus.ZIndex = 943
        local loadStatusEntry = RegisterLocalized(loadStatus, "Text", loadingEnglish, loadingIndonesian)
        local percent = ElementLabel(card, "0%",
            UDim2.new(0, 52, 0, 20), UDim2.new(1, -80, 0, 176), "Bold", 11, "TextPrimary")
        percent.TextXAlignment = Enum.TextXAlignment.Right
        percent.ZIndex = 943
        -- Progress
        local track = New("Frame", card, {
            Size = UDim2.new(1, -56, 0, 8), Position = UDim2.new(0, 28, 0, 206),
            BorderSizePixel = 0, ZIndex = 942,
        })
        AddCorner(track, 99)
        RegisterThemeable(track, {
            BackgroundColor3 = "ElementStroke",
            BackgroundTransparency = function() return 0.55 end,
        })
        local fill = New("Frame", track, {
            Size = UDim2.new(0, 0, 1, 0), BorderSizePixel = 0, ZIndex = 943,
        })
        AddCorner(fill, 99)
        AddAnimatedGradient(fill, 0, true)
        -- Step dots
        local dots = {}
        for index = 1, 4 do
            local dot = New("Frame", card, {
                Size = UDim2.new(0, 8, 0, 8),
                Position = UDim2.new(0.5, -34 + (index - 1) * 20, 0, 232),
                BackgroundTransparency = 0.65, BorderSizePixel = 0, ZIndex = 943,
            })
            AddCorner(dot, 99)
            AddAnimatedGradient(dot, 0, false)
            dots[index] = dot
        end
        local tip = ElementLabel(card,
            LocalizeString(tipEnglish, tipIndonesian),
            UDim2.new(1, -56, 0, 16), UDim2.new(0, 28, 0, 262), "Medium", 9, "TextDark")
        tip.TextXAlignment = Enum.TextXAlignment.Center
        tip.ZIndex = 943
        RegisterLocalized(tip, "Text", tipEnglish, tipIndonesian)
        local cardScale = AddScale(card)
        cardScale.Scale = 0.94
        Tween(cardScale, 0.45, { Scale = 1 }, Enum.EasingStyle.Quint)
        task.spawn(function()
            while overlay.Parent do
                spinner.Rotation = (spinner.Rotation + 6) % 360
                orbA.Position = UDim2.new(0, -80 + math.sin(os.clock() * 0.7) * 10, 0, -110)
                orbB.Position = UDim2.new(1, -70, 1, -60 + math.cos(os.clock() * 0.6) * 8)
                task.wait()
            end
        end)
        task.spawn(function()
            local steps = {
                { loadingEnglish, loadingIndonesian },
                { "Building components...", "Membangun komponen..." },
                { "Loading your config...", "Memuat config kamu..." },
                { "Ready. Have fun!", "Siap. Selamat bermain!" },
            }
            local shown = 0
            for index, step in ipairs(steps) do
                loadStatusEntry = SetLocalizedEntry(loadStatusEntry, loadStatus, "Text", step[1], step[2])
                for dotIndex, dot in ipairs(dots) do
                    SetGradientActive(dot, dotIndex <= index)
                    dot.BackgroundTransparency = dotIndex <= index and 0 or 0.65
                end
                local target = index / #steps
                Tween(fill, 0.34, { Size = UDim2.new(target, 6, 1, 0) })
                local from = shown
                local started = os.clock()
                while os.clock() - started < 0.34 do
                    local alpha = clamp((os.clock() - started) / 0.34, 0, 1)
                    shown = from + (target - from) * alpha
                    percent.Text = tostring(math.floor(shown * 100 + 0.5)) .. "%"
                    task.wait()
                end
                shown = target
                percent.Text = tostring(math.floor(shown * 100 + 0.5)) .. "%"
                task.wait(Library.Settings.Animations and 0.16 or 0.03)
            end
            Tween(overlay, 0.32, { BackgroundTransparency = 1 })
            Tween(cardScale, 0.32, { Scale = 0.95 })
            task.delay(0.34, function()
                overlay:Destroy()
                if options.AutoOpen ~= false then Window:Open() else floating.Visible = true end
                Library:_LoadAutoload(options)
                SafeCallback(options.OnLoaded, Window)
            end)
        end)
    else
        if options.AutoOpen ~= false then Window:Open() else floating.Visible = true end
        task.defer(function() Library:_LoadAutoload(options) end)
        SafeCallback(options.OnLoaded, Window)
    end

    Library:SetTheme(Library.CurrentThemeName, true)
    return Window
end
Library.MakeWindow = Library.CreateWindow
Library.Window = Library.CreateWindow

-- ============================================================
-- Components: display + button + toggle + slider
-- ============================================================
local function CreateParagraph(Tab, ...)
    local options = Normalize({ "Title", "Content" }, ...)
    if options.Name == nil and (options.Title ~= nil or options.TitleID ~= nil) then
        options.Name = options.Title
        options.NameID = options.NameID or options.TitleID
    end
    options.Name = options.Name or "Paragraph"
    local content, contentID = LocalizedOption(options, { "Content", "Description" }, "")
    options.Content, options.ContentID = content, contentID
    local height = options.Height or ((content == "" and contentID == "") and 44 or 64)
    local frame, stroke, scale, item = Tab:_MakeElement("Frame", height,
        SearchAliases(options.Name, options.NameID) .. " " .. SearchAliases(content, contentID), "Paragraph", options)
    Tab:_Hover(frame, stroke, scale)
    local title = ElementLabel(frame, options.Name, UDim2.new(1, -24, 0, 20), UDim2.new(0, 12, 0, 8), "Bold", 12, "TextPrimary")
    item.NameLabel = title
    local body = ElementLabel(frame, LocalizeString(content, contentID), UDim2.new(1, -24, 1, -36), UDim2.new(0, 12, 0, 30), "Regular", 10, "TextSecondary")
    item.ContentLabel = body
    body.TextWrapped = true
    body.TextYAlignment = Enum.TextYAlignment.Top
    body.TextTruncate = Enum.TextTruncate.None
    local value = content
    local controller
    controller = MakeController(Tab, item, options, function() return value end, function(newValue)
        local english, indonesian = LocalizedPair(newValue or "")
        value = english
        options.Content, options.ContentID = english, indonesian
        item._contentLocalizedEntry = SetLocalizedEntry(
            item._contentLocalizedEntry, body, "Text", english, indonesian)
        if controller then controller.Content, controller.ContentID = english, indonesian end
    end)
    controller.CurrentValue = value
    local genericSetContent = controller.SetContent
    function controller:SetTitle(text, textID) return controller:SetName(text, textID) end
    function controller:SetContent(text, textID)
        genericSetContent(controller, text, textID)
        value = controller.Content
        controller.CurrentValue = value
        return controller
    end
    return controller
end

local function CreateLabel(Tab, ...)
    local options = Normalize({ "Text" }, ...)
    if options.Name == nil and (options.Text ~= nil or options.TextID ~= nil) then
        options.Name = options.Text
        options.NameID = options.NameID or options.TextID
    end
    options.Name = options.Name or "Label"
    local textEnglish, textIndonesian = LocalizedPairFromOptions(options, { "Text", "Name" })
    if textEnglish == nil then textEnglish, textIndonesian = LocalizedPair(options.Name, options.NameID) end
    local frame, stroke, scale, item = Tab:_MakeElement("Frame", options.Height or UI.RowHeight,
        SearchAliases(textEnglish, textIndonesian), "Label", options)
    Tab:_Hover(frame, stroke, scale)
    local label = ElementLabel(frame, LocalizeString(textEnglish, textIndonesian), UDim2.new(1, -24, 1, 0), UDim2.new(0, 12, 0, 0), options.Bold and "Bold" or "Medium", options.TextSize or 11, options.ColorKey or "TextPrimary")
    item.NameLabel = label
    local value = textEnglish
    local controller
    controller = MakeController(Tab, item, options, function() return value end, function(newValue)
        local english, indonesian = LocalizedPair(newValue or "")
        value = english
        options.Text, options.TextID = english, indonesian
        item._nameLocalizedEntry = SetLocalizedEntry(
            item._nameLocalizedEntry, label, "Text", english, indonesian)
        item.SearchText = SearchAliases(english, indonesian)
        if controller then
            controller.Name, controller.NameID = english, indonesian
            controller.CurrentValue = value
        end
    end)
    controller.CurrentValue = value
    function controller:SetText(text, textID)
        local english, indonesian = LocalizedPair(text, textID)
        value = english
        options.Text, options.TextID = english, indonesian
        options.Name, options.NameID = english, indonesian
        controller.Name, controller.NameID = english, indonesian
        controller.CurrentValue = value
        item._nameLocalizedEntry = SetLocalizedEntry(
            item._nameLocalizedEntry, label, "Text", english, indonesian)
        item.SearchText = SearchAliases(english, indonesian)
        Tab.Window:ApplyElementFilter()
        return controller
    end
    return controller
end

local function CreateDivider(Tab, ...)
    local options = Normalize({ "Text" }, ...)
    if options.Name == nil and (options.Text ~= nil or options.TextID ~= nil) then
        options.Name = options.Text
        options.NameID = options.NameID or options.TextID
    end
    options.Name = options.Name or "Divider"
    local hasText = options.Text ~= nil or options.TextID ~= nil
    local frame, _, _, item = Tab:_MakeElement("Frame", hasText and 30 or 18,
        SearchAliases(options.Name, options.NameID), "Divider", options)
    local line = New("Frame", frame, {
        Size = UDim2.new(1, -24, 0, 1), Position = UDim2.new(0, 12, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5), BorderSizePixel = 0, ZIndex = 105,
    })
    RegisterThemeable(line, {
        BackgroundColor3 = "ElementStroke",
        BackgroundTransparency = function() return 0.45 end,
    })
    if hasText then
        local dividerEnglish, dividerIndonesian = LocalizedPairFromOptions(options, { "Text", "Name" })
        local label = ElementLabel(frame, string.upper(LocalizeString(dividerEnglish, dividerIndonesian)), UDim2.new(0, 180, 1, 0), UDim2.new(0.5, -90, 0, 0), "Bold", 9, "TextDark")
        label.TextXAlignment = Enum.TextXAlignment.Center
        label.BackgroundTransparency = 0
        RegisterThemeable(label, { BackgroundColor3 = "ElementBg" })
        item.NameLabel = label
    end
    return MakeController(Tab, item, options, function() return nil end, function() end)
end

local function CreateImage(Tab, ...)
    local options = Normalize({ "Name", "Image", "Height" }, ...)
    options.Name = options.Name or "Image"
    local height = options.Height or 150
    local captionEnglish, captionIndonesian = LocalizedPairFromOptions(options, { "Caption" })
    local frame, stroke, scale, item = Tab:_MakeElement("Frame", height,
        SearchAliases(options.Name, options.NameID) .. " " .. SearchAliases(captionEnglish, captionIndonesian),
        "Image", options)
    Tab:_Hover(frame, stroke, scale)
    local image = New("ImageLabel", frame, {
        Size = UDim2.new(1, -24, 1, captionEnglish ~= nil and -48 or -24),
        Position = UDim2.new(0, 12, 0, 12), BackgroundTransparency = 1,
        BorderSizePixel = 0, Image = tostring(options.Image or ""),
        ScaleType = options.ScaleType or Enum.ScaleType.Crop, ZIndex = 105,
    })
    AddCorner(image, UI.RadiusSmall)
    RegisterThemeable(image, { BackgroundColor3 = "ElementHoverBg" })
    if captionEnglish ~= nil then
        item.CaptionLabel = ElementLabel(frame, LocalizeString(captionEnglish, captionIndonesian),
            UDim2.new(1, -24, 0, 20), UDim2.new(0, 12, 1, -30), "Medium", 10, "TextSecondary")
    end
    local value = options.Image or ""
    local controller
    controller = MakeController(Tab, item, options, function() return value end, function(newValue)
        value = tostring(newValue or "")
        image.Image = value
    end)
    controller.CurrentValue = value
    function controller:SetImage(imageId) controller:Set(imageId, true, true) end
    return controller
end

local function CreateButton(Tab, ...)
    local options = Normalize({ "Name", "Callback" }, ...)
    options.Name = options.Name or "Button"
    local descriptionEnglish, descriptionIndonesian = LocalizedPairFromOptions(options, { "Description", "Desc" })
    local hasDescription = descriptionEnglish ~= nil
    local frame, stroke, scale, item = Tab:_MakeElement("TextButton", UI.RowHeight,
        SearchAliases(options.Name, options.NameID) .. " " .. SearchAliases(descriptionEnglish, descriptionIndonesian),
        "Button", options)
    frame.Text = ""
    frame.AutoButtonColor = false
    Tab:_Hover(frame, stroke, scale)
    AddPress(frame, scale)
    local textX = 12
    local textTrim = hasDescription and 150 or 70
    local iconImage = nil
    if options.Icon or options.Image then
        textX = 48
        textTrim = textTrim + 36
        iconImage = New("ImageLabel", frame, {
            Name = "ButtonIcon", Size = UDim2.new(0, 28, 0, 28),
            Position = UDim2.new(0, 10, 0.5, -14),
            BackgroundTransparency = 1, BorderSizePixel = 0,
            Image = ResolveIcon(options.Icon or options.Image),
            ScaleType = Enum.ScaleType.Crop, ZIndex = 106,
        })
        AddCorner(iconImage, 8)
    end
    local label = ElementLabel(frame, options.Name, UDim2.new(1, -textTrim, 0, hasDescription and 18 or UI.RowHeight), UDim2.new(0, textX, 0, hasDescription and 4 or 0), "Bold", 12, "TextPrimary")
    item.NameLabel = label
    if hasDescription then
        item.DescriptionLabel = ElementLabel(frame, LocalizeString(descriptionEnglish, descriptionIndonesian),
            UDim2.new(1, -textTrim, 0, 14), UDim2.new(0, textX, 0, 21), "Regular", 10, "TextSecondary")
    end
    local arrow = MakeLucideIcon(frame, "chevron-right", 18,
        UDim2.new(1, -26, 0.5, 0), "TextDark", 106)
    local controller
    controller = MakeController(Tab, item, options, function() return nil end, function() end)
    controller.IconImage = iconImage
    function controller:SetIcon(icon)
        if iconImage then iconImage.Image = ResolveIcon(icon) end
    end
    function controller:Click()
        if item.Disabled then return end
        SafeCallback(options.Callback)
    end
    frame.MouseButton1Click:Connect(function()
        controller:Click()
    end)
    return controller
end

local function CreateButtonRow(Tab, ...)
    local options = Normalize({ "Buttons" }, ...)
    options.Name = options.Name or "Buttons"
    local buttons = options.Buttons or {}
    local search = SearchAliases(options.Name)
    for _, button in ipairs(buttons) do
        search = search .. " " .. SearchAliases(button.Name or button[1] or "")
    end
    local frame, stroke, scale, item = Tab:_MakeElement("Frame", 46, search, "ButtonRow", options)
    Tab:_Hover(frame, stroke, scale)
    local count = math.max(1, #buttons)
    for index, buttonData in ipairs(buttons) do
        if type(buttonData) == "string" then buttonData = { Name = buttonData } end
        local name, nameID = LocalizedPairFromOptions(buttonData, { "Name", "Title", "Text" })
        if name == nil then
            name, nameID = LocalizedPair(buttonData[1] or ("Button " .. index))
        end
        item.SearchText = item.SearchText .. " " .. SearchAliases(name, nameID)
        local callback = buttonData.Callback or buttonData[2]
        local button = New("TextButton", frame, {
            Size = UDim2.new(1 / count, -18, 0, 32),
            Position = UDim2.new((index - 1) / count, 12, 0.5, -16),
            Text = LocalizeString(name, nameID), TextSize = 10, AutoButtonColor = false,
            BorderSizePixel = 0, ZIndex = 106,
        })
        AddCorner(button, UI.RadiusSmall)
        AddGlass(button, 112, 0.92)
        RegisterFont(button, "Bold")
        if buttonData.Primary then
            RegisterRGB(button, "BackgroundColor3")
            RegisterThemeable(button, {
                BackgroundColor3 = function(theme)
                    return theme.IsRGB and button.BackgroundColor3 or theme.Accent
                end,
                BackgroundTransparency = function() return 0.08 end,
                TextColor3 = function() return C(255, 255, 255) end,
            })
        else
            RegisterThemeable(button, {
                BackgroundColor3 = "ElementHoverBg",
                BackgroundTransparency = "ElementHoverTransparency",
                TextColor3 = "TextPrimary",
            })
        end
        RegisterLocalized(button, "Text", name, nameID)
        local buttonScale = AddScale(button)
        AddHover(button, buttonScale, 1.04)
        AddPress(button, buttonScale)
        button.MouseButton1Click:Connect(function()
            if not item.Disabled then SafeCallback(callback) end
        end)
    end
    return MakeController(Tab, item, options, function() return nil end, function() end)
end

local function CreateToggle(Tab, ...)
    local options = Normalize({ "Name", "Default", "Flag", "Callback" }, ...)
    options.Name = options.Name or "Toggle"
    local value = GetOpt(options, { "Default", "CurrentValue", "Value" }, false) == true
    local descriptionEnglish, descriptionIndonesian = LocalizedPairFromOptions(options, { "Description", "Desc" })
    local hasDescription = descriptionEnglish ~= nil
    local frame, stroke, scale, item = Tab:_MakeElement("TextButton", UI.RowHeight,
        SearchAliases(options.Name, options.NameID) .. " " .. SearchAliases(descriptionEnglish, descriptionIndonesian),
        "Toggle", options)
    frame.Text = ""
    frame.AutoButtonColor = false
    Tab:_Hover(frame, stroke, scale)
    AddPress(frame, scale)
    local label = ElementLabel(frame, options.Name, UDim2.new(1, -84, 0, hasDescription and 18 or UI.RowHeight), UDim2.new(0, 12, 0, hasDescription and 4 or 0), "Bold", 12, "TextPrimary")
    item.NameLabel = label
    if hasDescription then
        item.DescriptionLabel = ElementLabel(frame, LocalizeString(descriptionEnglish, descriptionIndonesian),
            UDim2.new(1, -84, 0, 14), UDim2.new(0, 12, 0, 21), "Regular", 10, "TextSecondary")
    end
    local switch = New("Frame", frame, {
        Size = UDim2.new(0, 44, 0, 24), Position = UDim2.new(1, -56, 0.5, -12),
        BorderSizePixel = 0, ZIndex = 106,
    })
    AddCorner(switch, 99)
    AddAnimatedGradient(switch, 0, value)
    local switchStroke = AddStroke(switch, 1, 0.4)
    AddAnimatedGradient(switchStroke, 0, true)
    local knob = New("Frame", switch, {
        Size = UDim2.new(0, 18, 0, 18), Position = UDim2.new(0, 3, 0.5, -9),
        BackgroundColor3 = C(255, 255, 255), BorderSizePixel = 0, ZIndex = 107,
    })
    AddCorner(knob, 99)
    AddGlass(knob, 110, 0.35)
    local controller
    local function UpdateVisual(animate)
        frame:SetAttribute("NovaActive", value)
        local current = EffectiveTheme()
        SetGradientActive(switch, value)
        Tween(switch, animate == false and 0 or 0.25, {
            BackgroundTransparency = value and 0 or current.ElementHoverTransparency,
        })
        Tween(knob, animate == false and 0 or 0.28, {
            Position = value and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9),
        }, Enum.EasingStyle.Quint)
        if Tab.Window.CurrentTab and Tab.Window.CurrentTab.Tab == Tab then
            Tab.Window:ApplyElementFilter()
        end
    end
    controller = MakeController(Tab, item, options, function() return value end, function(newValue, ignoreSave, ignoreCallback)
        value = newValue == true
        UpdateVisual(true)
        controller.CurrentValue = value
        controller.Value = value
        if not ignoreSave and options.Flag and not tostring(options.Flag):find("^__") then
            Library:_QueueSave()
        end
        if not ignoreCallback then controller:_FireChanged(value) end
        return value
    end)
    controller.CurrentValue = value
    controller.Value = value
    UpdateVisual(false)
    frame.MouseButton1Click:Connect(function()
        if not item.Disabled then controller:Set(not value) end
    end)
    return controller
end

local function FormatNumber(value, increment, suffix)
    local text
    if increment and increment < 1 then
        local decimals = math.max(0, math.ceil(-math.log(increment) / math.log(10)))
        text = string.format("%." .. tostring(decimals) .. "f", value)
    else
        text = tostring(math.floor(value + 0.5))
    end
    return text .. (suffix or "")
end

local function CreateSlider(Tab, ...)
    local options = Normalize({ "Name", "Min", "Max", "Default", "Flag", "Callback" }, ...)
    options.Name = options.Name or "Slider"
    local range = options.Range or {}
    local minValue = tonumber(GetOpt(options, { "Min", "Minimum" }, range[1])) or 0
    local maxValue = tonumber(GetOpt(options, { "Max", "Maximum" }, range[2])) or 100
    local increment = tonumber(GetOpt(options, { "Increment", "Step" }, 1)) or 1
    local suffix, suffixID = LocalizedOption(options, { "Suffix" }, "")
    local function NormalizeValue(raw)
        local number = clamp(tonumber(raw) or minValue, minValue, maxValue)
        if increment > 0 then
            number = math.floor((number - minValue) / increment + 0.5) * increment + minValue
        end
        return clamp(number, minValue, maxValue)
    end
    local value = NormalizeValue(GetOpt(options, { "Default", "CurrentValue", "Value" }, minValue))
    local frame, stroke, scale, item = Tab:_MakeElement("Frame", 52, options.Name, "Slider", options)
    Tab:_Hover(frame, stroke, scale)
    local label = ElementLabel(frame, options.Name, UDim2.new(1, -98, 0, 20), UDim2.new(0, 12, 0, 6), "Bold", 12, "TextPrimary")
    item.NameLabel = label
    local valuePill = New("Frame", frame, {
        Size = UDim2.new(0, 62, 0, 20), Position = UDim2.new(1, -74, 0, 6),
        BorderSizePixel = 0, ZIndex = 106,
    })
    AddCorner(valuePill, 10)
    AddGlass(valuePill, 112, 0.92)
    RegisterThemeable(valuePill, { BackgroundColor3 = "SidebarBg", BackgroundTransparency = "SidebarTransparency" })
    local valueLabel = ElementLabel(valuePill,
        FormatNumber(value, increment, LocalizeString(suffix, suffixID)),
        UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), "Bold", 10, "TextPrimary")
    valueLabel.TextXAlignment = Enum.TextXAlignment.Center
    local track = New("TextButton", frame, {
        Size = UDim2.new(1, -24, 0, 6), Position = UDim2.new(0, 12, 1, -16),
        Text = "", AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 106,
    })
    AddCorner(track, 99)
    RegisterThemeable(track, {
        BackgroundColor3 = function(theme)
            return theme.IsRGB and C(48, 50, 68) or theme.ElementStroke
        end,
        BackgroundTransparency = function() return 0.55 end,
    })
    local trackStroke = AddStroke(track, 1, 0.65)
    AddAnimatedGradient(trackStroke, 0, true)
    local fill = New("Frame", track, {
        Size = UDim2.new(0, 0, 1, 0), BorderSizePixel = 0, ZIndex = 107,
    })
    AddCorner(fill, 99)
    AddAnimatedGradient(fill, 0, true)
    local knob = New("Frame", track, {
        Size = UDim2.new(0, 12, 0, 16), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0), BackgroundColor3 = C(255, 255, 255),
        BorderSizePixel = 0, ZIndex = 108,
    })
    AddCorner(knob, 99)
    AddGlass(knob, 110, 0.35)
    local knobStroke = AddStroke(knob, 1.2, 0.25)
    AddAnimatedGradient(knobStroke, 0, true)
    local controller
    local function UpdateVisual(animate)
        local percent = maxValue == minValue and 0 or (value - minValue) / (maxValue - minValue)
        Tween(fill, animate == false and 0 or 0.12, {
            Size = UDim2.new(percent, percent > 0 and 6 or 0, 1, 0),
        })
        Tween(knob, animate == false and 0 or 0.12, {
            Position = UDim2.new(percent, (0.5 - percent) * 12, 0.5, 0),
        })
        valueLabel.Text = FormatNumber(value, increment, LocalizeString(suffix, suffixID))
        frame:SetAttribute("NovaActive", value ~= minValue)
    end
    controller = MakeController(Tab, item, options, function() return value end, function(newValue, ignoreSave, ignoreCallback)
        value = NormalizeValue(newValue)
        UpdateVisual(true)
        controller.CurrentValue = value
        controller.Value = value
        if not ignoreSave and options.Flag and not tostring(options.Flag):find("^__") then
            Library:_QueueSave()
        end
        if not ignoreCallback then controller:_FireChanged(value) end
        return value
    end)
    controller.CurrentValue = value
    controller.Value = value
    UpdateVisual(false)
    RegisterLocalizedRefresher(function()
        if not frame.Parent then return false end
        UpdateVisual(false)
        return true
    end)
    local sliding = false
    local function UpdateFromInput(input)
        if item.Disabled then return end
        local absolute = track.AbsolutePosition
        local width = math.max(1, track.AbsoluteSize.X)
        local percent = clamp((input.Position.X - absolute.X) / width, 0, 1)
        controller:Set(minValue + percent * (maxValue - minValue))
    end
    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliding = true
            UpdateFromInput(input)
        end
    end)
    Connect(UserInputService.InputChanged, function(input)
        if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            UpdateFromInput(input)
        end
    end)
    Connect(UserInputService.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliding = false
        end
    end)
    frame.MouseWheelForward:Connect(function()
        if not item.Disabled then controller:Set(value + increment) end
    end)
    frame.MouseWheelBackward:Connect(function()
        if not item.Disabled then controller:Set(value - increment) end
    end)
    return controller
end

local function CreateRangeSlider(Tab, ...)
    local options = Normalize({ "Name", "Min", "Max", "Default", "Flag", "Callback" }, ...)
    options.Name = options.Name or "Range"
    local range = options.Range or {}
    local minLimit = tonumber(GetOpt(options, { "Min", "Minimum" }, range[1])) or 0
    local maxLimit = tonumber(GetOpt(options, { "Max", "Maximum" }, range[2])) or 100
    local increment = tonumber(GetOpt(options, { "Increment", "Step" }, 1)) or 1
    local default = GetOpt(options, { "Default", "CurrentValue", "Value" }, { Min = minLimit, Max = maxLimit })
    local value = {
        Min = clamp(tonumber(default.Min or default[1]) or minLimit, minLimit, maxLimit),
        Max = clamp(tonumber(default.Max or default[2]) or maxLimit, minLimit, maxLimit),
    }
    if value.Min > value.Max then value.Min, value.Max = value.Max, value.Min end
    local frame, stroke, scale, item = Tab:_MakeElement("Frame", 92, options.Name, "RangeSlider", options)
    Tab:_Hover(frame, stroke, scale)
    local label = ElementLabel(frame, options.Name, UDim2.new(1, -112, 0, 20), UDim2.new(0, 12, 0, 7), "Bold", 12, "TextPrimary")
    item.NameLabel = label
    local valueLabel = ElementLabel(frame, "", UDim2.new(0, 96, 0, 20), UDim2.new(1, -110, 0, 7), "Bold", 10, "TextSecondary")
    valueLabel.TextXAlignment = Enum.TextXAlignment.Right
    local tracks = {}
    local controller
    local function MakeTrack(y, key)
        local keyLabel = ElementLabel(frame, LocalizeString(key), UDim2.new(0, 34, 0, 16), UDim2.new(0, 12, 0, y - 5), "Bold", 9, "TextDark")
        RegisterLocalized(keyLabel, "Text", key)
        local track = New("TextButton", frame, {
            Size = UDim2.new(1, -74, 0, 7), Position = UDim2.new(0, 54, 0, y),
            Text = "", AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 106,
        })
        AddCorner(track, 99)
        RegisterThemeable(track, {
            BackgroundColor3 = "ElementStroke",
            BackgroundTransparency = function() return 0.55 end,
        })
        local fill = New("Frame", track, { Size = UDim2.new(0, 0, 1, 0), BorderSizePixel = 0, ZIndex = 107 })
        AddCorner(fill, 99)
        AddAnimatedGradient(fill, 0, true)
        local knob = New("Frame", track, {
            Size = UDim2.new(0, 15, 0, 15), AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = C(255, 255, 255), BorderSizePixel = 0, ZIndex = 108,
        })
        AddCorner(knob, 99)
        tracks[key] = { Track = track, Fill = fill, Knob = knob }
        local sliding = false
        local function UpdateFromInput(input)
            if item.Disabled then return end
            local percent = clamp((input.Position.X - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
            local raw = minLimit + percent * (maxLimit - minLimit)
            raw = math.floor((raw - minLimit) / increment + 0.5) * increment + minLimit
            local copy = { Min = value.Min, Max = value.Max }
            copy[key] = clamp(raw, minLimit, maxLimit)
            controller:Set(copy)
        end
        track.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                sliding = true
                UpdateFromInput(input)
            end
        end)
        Connect(UserInputService.InputChanged, function(input)
            if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                UpdateFromInput(input)
            end
        end)
        Connect(UserInputService.InputEnded, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                sliding = false
            end
        end)
    end
    MakeTrack(40, "Min")
    MakeTrack(68, "Max")
    local suffix, suffixID = LocalizedOption(options, { "Suffix" }, "")
    local function UpdateVisual()
        local localizedSuffix = LocalizeString(suffix, suffixID)
        valueLabel.Text = FormatNumber(value.Min, increment, localizedSuffix)
            .. " - " .. FormatNumber(value.Max, increment, localizedSuffix)
        for key, parts in pairs(tracks) do
            local percent = maxLimit == minLimit and 0 or (value[key] - minLimit) / (maxLimit - minLimit)
            Tween(parts.Fill, 0.12, { Size = UDim2.new(percent, 0, 1, 0) })
            Tween(parts.Knob, 0.12, { Position = UDim2.new(percent, 0, 0.5, 0) })
        end
        frame:SetAttribute("NovaActive", value.Min ~= minLimit or value.Max ~= maxLimit)
    end
    controller = MakeController(Tab, item, options, function()
        return { Min = value.Min, Max = value.Max }
    end, function(newValue, ignoreSave, ignoreCallback)
        if type(newValue) == "table" then
            value.Min = clamp(tonumber(newValue.Min or newValue[1]) or value.Min, minLimit, maxLimit)
            value.Max = clamp(tonumber(newValue.Max or newValue[2]) or value.Max, minLimit, maxLimit)
            if value.Min > value.Max then value.Min, value.Max = value.Max, value.Min end
        end
        UpdateVisual()
        controller.CurrentValue = { Min = value.Min, Max = value.Max }
        controller.Value = controller.CurrentValue
        if not ignoreSave and options.Flag and not tostring(options.Flag):find("^__") then Library:_QueueSave() end
        if not ignoreCallback then controller:_FireChanged(controller.CurrentValue) end
        return controller.CurrentValue
    end)
    controller.CurrentValue = { Min = value.Min, Max = value.Max }
    UpdateVisual()
    RegisterLocalizedRefresher(function()
        if not frame.Parent then return false end
        UpdateVisual()
        return true
    end)
    return controller
end

local function CreateProgressBar(Tab, ...)
    local options = Normalize({ "Name", "Default", "Max" }, ...)
    local nameEnglish, nameIndonesian = LocalizedPairFromOptions(options, { "Title", "Text", "Name" })
    if nameEnglish == nil then nameEnglish, nameIndonesian = LocalizedPair("Progress") end
    options.Name, options.NameID = nameEnglish, nameIndonesian
    local descriptionEnglish, descriptionIndonesian = LocalizedPairFromOptions(options, { "Description", "Desc" })
    local function HasDescription()
        return descriptionEnglish ~= nil and (descriptionEnglish ~= "" or descriptionIndonesian ~= "")
    end
    local function SearchText()
        return SearchAliases(nameEnglish, nameIndonesian) .. " "
            .. SearchAliases(descriptionEnglish, descriptionIndonesian)
    end
    local maxValue = tonumber(options.Max) or 100
    local value = clamp(tonumber(GetOpt(options, { "Default", "CurrentValue", "Value" }, 0)) or 0, 0, maxValue)
    local frame, stroke, scale, item = Tab:_MakeElement("Frame", 54, SearchText(), "ProgressBar", options)
    Tab:_Hover(frame, stroke, scale)
    local label = ElementLabel(frame, LocalizeString(nameEnglish, nameIndonesian),
        UDim2.new(1, -92, 0, HasDescription() and 18 or 20),
        UDim2.new(0, 12, 0, HasDescription() and 4 or 7), "Bold", 12, "TextPrimary")
    item.NameLabel = label
    local descriptionLabel = ElementLabel(frame,
        HasDescription() and LocalizeString(descriptionEnglish, descriptionIndonesian) or "",
        UDim2.new(1, -92, 0, 12), UDim2.new(0, 12, 0, 22), "Regular", 10, "TextSecondary")
    descriptionLabel.Visible = HasDescription()
    item.DescriptionLabel = descriptionLabel
    local percentLabel = ElementLabel(frame, "0%", UDim2.new(0, 62, 0, 20),
        UDim2.new(1, -78, 0, HasDescription() and 4 or 7), "Bold", 10, "TextSecondary")
    percentLabel.TextXAlignment = Enum.TextXAlignment.Right
    local track = New("Frame", frame, {
        Size = UDim2.new(1, -24, 0, 8),
        Position = UDim2.new(0, 12, 1, HasDescription() and -14 or -18),
        BorderSizePixel = 0, ZIndex = 106,
    })
    AddCorner(track, 99)
    RegisterThemeable(track, {
        BackgroundColor3 = "ElementStroke",
        BackgroundTransparency = function() return 0.55 end,
    })
    local fill = New("Frame", track, { Size = UDim2.new(0, 0, 1, 0), BorderSizePixel = 0, ZIndex = 107 })
    AddCorner(fill, 99)
    AddAnimatedGradient(fill, 0, true)
    local function LayoutText()
        local hasDescription = HasDescription()
        label.Size = UDim2.new(1, -92, 0, hasDescription and 18 or 20)
        label.Position = UDim2.new(0, 12, 0, hasDescription and 4 or 7)
        percentLabel.Position = UDim2.new(1, -78, 0, hasDescription and 4 or 7)
        descriptionLabel.Visible = hasDescription
        track.Position = UDim2.new(0, 12, 1, hasDescription and -14 or -18)
        item.SearchText = SearchText()
        item.SearchExtra = item.SearchText
    end
    local controller
    controller = MakeController(Tab, item, options, function() return value end, function(newValue, ignoreSave, ignoreCallback)
        value = clamp(tonumber(newValue) or 0, 0, maxValue)
        local percent = maxValue == 0 and 0 or value / maxValue
        Tween(fill, 0.3, { Size = UDim2.new(percent, percent > 0 and 6 or 0, 1, 0) })
        percentLabel.Text = tostring(math.floor(percent * 100 + 0.5)) .. "%"
        frame:SetAttribute("NovaActive", value > 0)
        controller.CurrentValue = value
        if not ignoreSave and options.Flag and not tostring(options.Flag):find("^__") then Library:_QueueSave() end
        if not ignoreCallback then controller:_FireChanged(value) end
        return value
    end)
    controller._onNameChanged = function(english, indonesian)
        nameEnglish, nameIndonesian = english, indonesian
        LayoutText()
    end
    controller._onDescriptionChanged = function(english, indonesian)
        descriptionEnglish, descriptionIndonesian = english, indonesian
        LayoutText()
    end
    LayoutText()
    controller:Set(value, true, true)
    return controller
end

local function CreateStatTiles(Tab, ...)
    local options = Normalize({ "Tiles" }, ...)
    options.Name = options.Name or "Stats"
    local tiles = options.Tiles or {}
    local search = SearchAliases(options.Name, options.NameID)
    for _, tile in ipairs(tiles) do
        if type(tile) == "table" then
            search = search .. " " .. SearchAliasesFromOptions(tile, { "Title", "Name" })
                .. " " .. SearchAliasesFromOptions(tile, { "Sub", "Subtitle", "Description" })
        end
    end
    local frame, stroke, scale, item = Tab:_MakeElement("Frame", options.Height or 76, search, "StatTiles", options)
    Tab:_Hover(frame, stroke, scale)
    local count = math.max(1, #tiles)
    local labels = {}
    local labelEntries = {}
    for index, tile in ipairs(tiles) do
        if type(tile) ~= "table" then tile = { Title = tostring(tile) } end
        local card = New("Frame", frame, {
            Size = UDim2.new(1 / count, -16, 1, -20),
            Position = UDim2.new((index - 1) / count, 10, 0, 10),
            BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 106,
        })
        AddCorner(card, 12)
        AddGlass(card, 118, 0.94)
        RegisterThemeable(card, { BackgroundColor3 = "ElementHoverBg", BackgroundTransparency = "ElementHoverTransparency" })
        local cardStroke = AddStroke(card, 1, 0.5)
        AddAnimatedGradient(cardStroke, 0, true)
        local tileTitle, tileTitleID = LocalizedPairFromOptions(tile, { "Title", "Name" })
        if tileTitle == nil then tileTitle, tileTitleID = LocalizedPair(tile[1] or "Stat") end
        local titleLabel = ElementLabel(card, LocalizeString(tileTitle, tileTitleID),
            UDim2.new(1, -20, 0, 14), UDim2.new(0, 10, 0, 7), "Bold", 9, "TextDark")
        RegisterLocalized(titleLabel, "Text", tileTitle, tileTitleID)
        local tileValue, tileValueID = LocalizedPairFromOptions(tile, { "Value", "Text" })
        if tileValue == nil then tileValue, tileValueID = LocalizedPair(tile[2] or "-") end
        local valueLabel = ElementLabel(card, LocalizeString(tileValue, tileValueID),
            UDim2.new(1, -20, 0, 22), UDim2.new(0, 10, 0, 21), "Bold", 16, "TextPrimary")
        labelEntries[index] = RegisterLocalized(valueLabel, "Text", tileValue, tileValueID)
        local tileSub, tileSubID = LocalizedPairFromOptions(tile, { "Sub", "Subtitle", "Description" })
        if tileSub == nil and tile[3] ~= nil then tileSub, tileSubID = LocalizedPair(tile[3]) end
        if tileSub ~= nil then
            local subLabel = ElementLabel(card, LocalizeString(tileSub, tileSubID),
                UDim2.new(1, -20, 0, 12), UDim2.new(0, 10, 0, 43), "Medium", 8, "TextSecondary")
            RegisterLocalized(subLabel, "Text", tileSub, tileSubID)
        end
        labels[index] = valueLabel
    end
    local controller = MakeController(Tab, item, options, function() return tiles end, function() end)
    function controller:SetTile(index, value, valueID)
        if labels[index] then
            labelEntries[index] = SetLocalizedEntry(
                labelEntries[index], labels[index], "Text", value, valueID)
        end
    end
    return controller
end

local function CreateGraph(Tab, ...)
    local options = Normalize({ "Name", "Values" }, ...)
    local nameEnglish, nameIndonesian = LocalizedPairFromOptions(options, { "Title", "Text", "Name" })
    if nameEnglish == nil then nameEnglish, nameIndonesian = LocalizedPair("Graph") end
    options.Name, options.NameID = nameEnglish, nameIndonesian
    local descriptionEnglish, descriptionIndonesian = LocalizedPairFromOptions(options, { "Description", "Desc" })
    local function HasDescription()
        return descriptionEnglish ~= nil and (descriptionEnglish ~= "" or descriptionIndonesian ~= "")
    end
    local function SearchText()
        return SearchAliases(nameEnglish, nameIndonesian) .. " "
            .. SearchAliases(descriptionEnglish, descriptionIndonesian)
    end
    local values = options.Values or {}
    local frame, stroke, scale, item = Tab:_MakeElement("Frame", options.Height or 130, SearchText(), "Graph", options)
    Tab:_Hover(frame, stroke, scale)
    local label = ElementLabel(frame, LocalizeString(nameEnglish, nameIndonesian),
        UDim2.new(1, -32, 0, 20), UDim2.new(0, 12, 0, 8), "Bold", 12, "TextPrimary")
    item.NameLabel = label
    local descriptionLabel = ElementLabel(frame,
        HasDescription() and LocalizeString(descriptionEnglish, descriptionIndonesian) or "",
        UDim2.new(1, -32, 0, 14), UDim2.new(0, 12, 0, 28), "Regular", 10, "TextSecondary")
    descriptionLabel.Visible = HasDescription()
    item.DescriptionLabel = descriptionLabel
    local chart = New("Frame", frame, {
        Size = UDim2.new(1, -32, 1, HasDescription() and -58 or -48),
        Position = UDim2.new(0, 12, 0, HasDescription() and 46 or 36),
        BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 106,
    })
    local bars = {}
    local controller
    local function Render()
        for _, bar in ipairs(bars) do bar:Destroy() end
        bars = {}
        local maxValue = tonumber(options.Max) or 0
        if maxValue <= 0 then
            for _, value in ipairs(values) do maxValue = math.max(maxValue, tonumber(value) or 0) end
            if maxValue <= 0 then maxValue = 1 end
        end
        local count = math.max(1, #values)
        for index, raw in ipairs(values) do
            local percent = clamp((tonumber(raw) or 0) / maxValue, 0, 1)
            local bar = New("Frame", chart, {
                Size = UDim2.new(1 / count, -6, math.max(percent, 0.03), 0),
                Position = UDim2.new((index - 1) / count, 3, 1, 0),
                AnchorPoint = Vector2.new(0, 1), BorderSizePixel = 0, ZIndex = 107,
            })
            AddCorner(bar, 6)
            AddAnimatedGradient(bar, 0, true)
            table.insert(bars, bar)
        end
    end
    local function LayoutText()
        local hasDescription = HasDescription()
        descriptionLabel.Visible = hasDescription
        chart.Size = UDim2.new(1, -32, 1, hasDescription and -58 or -48)
        chart.Position = UDim2.new(0, 12, 0, hasDescription and 46 or 36)
        item.SearchText = SearchText()
        item.SearchExtra = item.SearchText
    end
    controller = MakeController(Tab, item, options, function() return values end, function(newValues)
        values = type(newValues) == "table" and newValues or {}
        Render()
    end)
    controller._onNameChanged = function(english, indonesian)
        nameEnglish, nameIndonesian = english, indonesian
        LayoutText()
    end
    controller._onDescriptionChanged = function(english, indonesian)
        descriptionEnglish, descriptionIndonesian = english, indonesian
        LayoutText()
    end
    LayoutText()
    function controller:SetValues(newValues) controller:Set(newValues, true, true) end
    Render()
    return controller
end

local function CreateRing(Tab, ...)
    local options = Normalize({ "Name", "Default" }, ...)
    local nameEnglish, nameIndonesian = LocalizedPairFromOptions(options, { "Title", "Text", "Name" })
    if nameEnglish == nil then nameEnglish, nameIndonesian = LocalizedPair("Ring") end
    options.Name, options.NameID = nameEnglish, nameIndonesian
    local descriptionEnglish, descriptionIndonesian = LocalizedPairFromOptions(options, { "Description", "Desc" })
    local function HasDescription()
        return descriptionEnglish ~= nil and (descriptionEnglish ~= "" or descriptionIndonesian ~= "")
    end
    local function SearchText()
        return SearchAliases(nameEnglish, nameIndonesian) .. " "
            .. SearchAliases(descriptionEnglish, descriptionIndonesian)
    end
    local value = clamp(tonumber(GetOpt(options, { "Default", "CurrentValue", "Value" }, 0)) or 0, 0, 100)
    local frame, stroke, scale, item = Tab:_MakeElement("Frame", options.Height or 104, SearchText(), "Ring", options)
    Tab:_Hover(frame, stroke, scale)
    local label = ElementLabel(frame, LocalizeString(nameEnglish, nameIndonesian),
        UDim2.new(1, -120, 0, 22), UDim2.new(0, 12, 0, 14), "Bold", 12, "TextPrimary")
    item.NameLabel = label
    local descriptionLabel = ElementLabel(frame,
        HasDescription() and LocalizeString(descriptionEnglish, descriptionIndonesian) or "",
        UDim2.new(1, -120, 0, 36), UDim2.new(0, 12, 0, 38), "Regular", 10, "TextSecondary")
    descriptionLabel.TextWrapped = true
    descriptionLabel.TextYAlignment = Enum.TextYAlignment.Top
    descriptionLabel.Visible = HasDescription()
    item.DescriptionLabel = descriptionLabel
    local ring = New("Frame", frame, {
        Size = UDim2.new(0, 76, 0, 76), Position = UDim2.new(1, -92, 0.5, -38),
        BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 106,
    })
    local segments = {}
    for index = 1, 36 do
        local angle = (index - 1) / 36 * math.pi * 2 - math.pi / 2
        local segment = New("Frame", ring, {
            Size = UDim2.new(0, 5, 0, 5),
            Position = UDim2.new(0.5, math.cos(angle) * 31 - 2, 0.5, math.sin(angle) * 31 - 2),
            BorderSizePixel = 0, ZIndex = 107,
        })
        AddCorner(segment, 99)
        AddAnimatedGradient(segment, 0, false)
        segments[index] = segment
    end
    local center = ElementLabel(ring, "0%", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), "Bold", 14, "TextPrimary")
    center.TextXAlignment = Enum.TextXAlignment.Center
    center.ZIndex = 108
    local controller
    controller = MakeController(Tab, item, options, function() return value end, function(newValue, ignoreSave, ignoreCallback)
        value = clamp(tonumber(newValue) or 0, 0, 100)
        local active = math.floor(value / 100 * 36 + 0.5)
        local theme = EffectiveTheme()
        for index, segment in ipairs(segments) do
            SetGradientActive(segment, index <= active)
            segment.BackgroundTransparency = index <= active and 0.05 or 0.55
        end
        center.Text = tostring(math.floor(value + 0.5)) .. "%"
        frame:SetAttribute("NovaActive", value > 0)
        controller.CurrentValue = value
        if not ignoreSave and options.Flag and not tostring(options.Flag):find("^__") then Library:_QueueSave() end
        if not ignoreCallback then controller:_FireChanged(value) end
        return value
    end)
    local function LayoutText()
        descriptionLabel.Visible = HasDescription()
        item.SearchText = SearchText()
        item.SearchExtra = item.SearchText
    end
    controller._onNameChanged = function(english, indonesian)
        nameEnglish, nameIndonesian = english, indonesian
        LayoutText()
    end
    controller._onDescriptionChanged = function(english, indonesian)
        descriptionEnglish, descriptionIndonesian = english, indonesian
        LayoutText()
    end
    LayoutText()
    controller:Set(value, true, true)
    return controller
end

-- ============================================================
-- Components: dropdowns + input
-- ============================================================
local function CopyArray(values)
    local copy = {}
    for _, value in ipairs(values or {}) do table.insert(copy, value) end
    return copy
end

local function CreateDropdownInternal(Tab, options, multi)
    options.Name = options.Name or (multi and "Multi Dropdown" or "Dropdown")
    local optionList = CopyArray(options.Options or options.Values or {})
    local value
    if multi then
        value = {}
        local defaults = GetOpt(options, { "Default", "CurrentOption", "CurrentValue", "Value" }, {})
        if type(defaults) == "table" then
            for _, item in ipairs(defaults) do table.insert(value, item) end
        elseif defaults ~= nil then
            table.insert(value, defaults)
        end
    else
        value = GetOpt(options, { "Default", "CurrentOption", "CurrentValue", "Value" }, optionList[1])
        if type(value) == "table" then value = value[1] end
    end
    local searchText = options.Name .. " " .. table.concat(optionList, " ")
    local frame, stroke, scale, item = Tab:_MakeElement("TextButton", UI.RowHeight, searchText, "Dropdown", options)
    frame.Text = ""
    frame.AutoButtonColor = false
    Tab:_Hover(frame, stroke, scale)
    local label = ElementLabel(frame, options.Name, UDim2.new(0.45, -12, 0, UI.RowHeight), UDim2.new(0, 12, 0, 0), "Bold", 12, "TextPrimary")
    item.NameLabel = label
    local valueLabel = ElementLabel(frame, "", UDim2.new(0.55, -48, 0, UI.RowHeight), UDim2.new(0.45, 0, 0, 0), "Medium", 10, "TextSecondary")
    valueLabel.TextXAlignment = Enum.TextXAlignment.Right
    local chevron = MakeLucideIcon(frame, "chevron-down", 18,
        UDim2.new(1, -24, 0, UI.RowHeight / 2), "TextSecondary", 106)

    local panel = New("Frame", frame, {
        Size = UDim2.new(1, -24, 0, 0), Position = UDim2.new(0, 12, 0, 48),
        BackgroundTransparency = 1, BorderSizePixel = 0,
        ClipsDescendants = true, Visible = false, ZIndex = 106,
    })
    local searchBox = nil
    local listTop = 0
    if options.Searchable ~= false then
        searchBox = New("TextBox", panel, {
            Size = UDim2.new(1, multi and -116 or 0, 0, 30),
            Position = UDim2.new(0, 0, 0, 0), Text = "",
            PlaceholderText = "Search options...", TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
            BorderSizePixel = 0, ZIndex = 107,
        })
        AddCorner(searchBox, 10)
        RegisterFont(searchBox, "Medium")
        RegisterThemeable(searchBox, {
            BackgroundColor3 = "SidebarBg", BackgroundTransparency = "SidebarTransparency",
            TextColor3 = "TextPrimary", PlaceholderColor3 = "TextDark",
        })
        New("UIPadding", searchBox, { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) })
        listTop = 36
    end
    local list = New("ScrollingFrame", panel, {
        Size = UDim2.new(1, 0, 1, -listTop), Position = UDim2.new(0, 0, 0, listTop),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
        ScrollBarImageTransparency = 0.5, CanvasSize = UDim2.new(0, 0, 0, 0), ZIndex = 107,
    })
    RegisterThemeable(list, { ScrollBarImageColor3 = "ElementStroke" })
    local listLayout = New("UIListLayout", list, { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder })
    listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        list.CanvasSize = UDim2.new(0, 0, 0, listLayout.AbsoluteContentSize.Y + 4)
    end)

    local controller
    local function IsSelected(option)
        if multi then
            for _, selected in ipairs(value) do
                if selected == option then return true end
            end
            return false
        end
        return value == option
    end
    local function DisplayValue()
        if multi then
            if #value == 0 then return options.Placeholder or "None selected" end
            if #value <= 2 then return table.concat(value, ", ") end
            return tostring(#value) .. " selected"
        end
        return value ~= nil and tostring(value) or (options.Placeholder or "Select...")
    end
    local function UpdateVisual()
        valueLabel.Text = DisplayValue()
        frame:SetAttribute("NovaActive", multi and #value > 0 or value ~= nil)
        item.SearchText = string.lower(options.Name .. " " .. table.concat(optionList, " ") .. " " .. DisplayValue())
    end
    local function SetOpen(state)
        if item.Disabled then state = false end
        item.Open = state == true
        Tab:_QueueLayout(0.45)
        local panelHeight = clamp(listTop + math.min(#optionList, 6) * 34 + 8, 74, 250)
        if item.Open then
            panel.Visible = true
            Tween(frame, 0.3, { Size = UDim2.new(1, frame:GetAttribute("NovaWidthOffset") or 0, 0, 54 + panelHeight) })
            Tween(panel, 0.3, { Size = UDim2.new(1, -24, 0, panelHeight) })
            Tween(chevron, 0.25, { Rotation = 180 })
        else
            Tween(frame, 0.26, { Size = UDim2.new(1, frame:GetAttribute("NovaWidthOffset") or 0, 0,
                (frame:GetAttribute("NovaNormalHeight") or 38) - (Tab.Window._effectiveCompact() and 4 or 0)) })
            Tween(panel, 0.26, { Size = UDim2.new(1, -24, 0, 0) })
            Tween(chevron, 0.26, { Rotation = 0 })
            task.delay(0.27, function()
                if not item.Open then panel.Visible = false end
            end)
        end
    end
    local function RefreshOptions()
        for _, child in ipairs(list:GetChildren()) do
            if child:IsA("TextButton") then child:Destroy() end
        end
        local query = searchBox and string.lower(searchBox.Text or "") or ""
        local order = 0
        for _, option in ipairs(optionList) do
            if query == "" or string.lower(tostring(option)):find(query, 1, true) then
                order = order + 1
                local selected = IsSelected(option)
                local button = New("TextButton", list, {
                    Size = UDim2.new(1, -6, 0, 30), Text = "", AutoButtonColor = false,
                    BorderSizePixel = 0, LayoutOrder = order, ClipsDescendants = true, ZIndex = 108,
                })
                AddCorner(button, UI.RadiusSmall)
                AddGlass(button, 112, 0.94)
                local buttonStroke = AddStroke(button, 1, 0.55)
                AddAnimatedGradient(buttonStroke, 0, true)
                if selected then
                    AddAnimatedGradient(button, 0, true)
                    button.BackgroundTransparency = 0.12
                else
                    RegisterThemeable(button, {
                        BackgroundColor3 = "ElementHoverBg",
                        BackgroundTransparency = "ElementHoverTransparency",
                    })
                end
                local optionLabel = ElementLabel(button, tostring(option), UDim2.new(1, -52, 1, 0), UDim2.new(0, 12, 0, 0), selected and "Bold" or "Medium", 10, selected and "TextPrimary" or "TextSecondary")
                if selected then
                    optionLabel.TextColor3 = C(255, 255, 255)
                    local check = MakeLucideIcon(button, "check", 16,
                        UDim2.new(1, -22, 0.5, 0), false, 108)
                    check.ImageColor3 = C(255, 255, 255)
                end
                local buttonScale = AddScale(button)
                AddHover(button, buttonScale, 1.015)
                AddPress(button, buttonScale)
                button.MouseButton1Click:Connect(function()
                    if item.Disabled then return end
                    if multi then
                        local found = nil
                        for index, selectedValue in ipairs(value) do
                            if selectedValue == option then found = index break end
                        end
                        if found then table.remove(value, found) else table.insert(value, option) end
                        controller:Set(CopyArray(value))
                        RefreshOptions()
                    else
                        controller:Set(option)
                        RefreshOptions()
                        SetOpen(false)
                    end
                end)
            end
        end
        if order == 0 then
            local empty = New("TextButton", list, {
                Size = UDim2.new(1, -6, 0, 30), Text = "No options found",
                TextSize = 10, AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 108,
            })
            AddCorner(empty, 10)
            RegisterFont(empty, "Medium")
            RegisterThemeable(empty, {
                BackgroundColor3 = "ElementHoverBg",
                BackgroundTransparency = "ElementHoverTransparency",
                TextColor3 = "TextDark",
            })
        end
    end
    if multi then
        local function SmallButton(text, xOffset, callback)
            local button = New("TextButton", panel, {
                Size = UDim2.new(0, 52, 0, 30), Position = UDim2.new(1, xOffset, 0, 0),
                Text = text, TextSize = 9, AutoButtonColor = false,
                BorderSizePixel = 0, ZIndex = 107,
            })
            AddCorner(button, UI.RadiusSmall)
            RegisterFont(button, "Bold")
            RegisterThemeable(button, {
                BackgroundColor3 = "ElementHoverBg",
                BackgroundTransparency = "ElementHoverTransparency",
                TextColor3 = "TextPrimary",
            })
            button.MouseButton1Click:Connect(callback)
            return button
        end
        SmallButton("All", -108, function()
            controller:Set(CopyArray(optionList))
            RefreshOptions()
        end)
        SmallButton("Clear", -52, function()
            controller:Set({})
            RefreshOptions()
        end)
    end
    if searchBox then
        searchBox:GetPropertyChangedSignal("Text"):Connect(RefreshOptions)
    end
    controller = MakeController(Tab, item, options, function()
        return multi and CopyArray(value) or value
    end, function(newValue, ignoreSave, ignoreCallback)
        if multi then
            value = {}
            if type(newValue) == "table" then
                for _, selected in ipairs(newValue) do table.insert(value, selected) end
            elseif newValue ~= nil then
                table.insert(value, newValue)
            end
        else
            value = type(newValue) == "table" and newValue[1] or newValue
        end
        UpdateVisual()
        RefreshOptions()
        controller.CurrentValue = multi and CopyArray(value) or value
        controller.CurrentOption = controller.CurrentValue
        controller.Value = controller.CurrentValue
        if not ignoreSave and options.Flag and not tostring(options.Flag):find("^__") then Library:_QueueSave() end
        if not ignoreCallback then controller:_FireChanged(controller.CurrentValue) end
        return controller.CurrentValue
    end)
    controller.CurrentValue = multi and CopyArray(value) or value
    controller.CurrentOption = controller.CurrentValue
    function controller:Refresh(newOptions, keepValue)
        optionList = CopyArray(newOptions or {})
        if not keepValue then
            if multi then
                local filtered = {}
                for _, selected in ipairs(value) do
                    for _, option in ipairs(optionList) do
                        if option == selected then table.insert(filtered, selected) break end
                    end
                end
                value = filtered
            else
                local exists = false
                for _, option in ipairs(optionList) do
                    if option == value then exists = true break end
                end
                if not exists then value = optionList[1] end
            end
        end
        UpdateVisual()
        RefreshOptions()
    end
    controller.SetOptions = controller.Refresh
    function controller:SetOpen(state) SetOpen(state) end
    UpdateVisual()
    RefreshOptions()
    frame.MouseButton1Click:Connect(function()
        SetOpen(not item.Open)
    end)
    return controller
end

local function CreateDropdown(Tab, ...)
    local options = Normalize({ "Name", "Options", "Default", "Flag", "Callback" }, ...)
    if options.MultipleOptions or options.Multi then
        return CreateDropdownInternal(Tab, options, true)
    end
    return CreateDropdownInternal(Tab, options, false)
end

local function CreateMultiDropdown(Tab, ...)
    local options = Normalize({ "Name", "Options", "Default", "Flag", "Callback" }, ...)
    return CreateDropdownInternal(Tab, options, true)
end

local function CreatePlayerDropdown(Tab, ...)
    local options = Normalize({ "Name", "Default", "Flag", "Callback" }, ...)
    options.Name = options.Name or "Select Player"
    local originalCallback = options.Callback
    options.Callback = function(name)
        SafeCallback(originalCallback, name, name and Players:FindFirstChild(name) or nil)
    end
    local function PlayerNames()
        local names = {}
        for _, player in ipairs(Players:GetPlayers()) do
            if options.IncludeSelf or player ~= LocalPlayer then
                table.insert(names, player.Name)
            end
        end
        table.sort(names)
        return names
    end
    options.Options = PlayerNames()
    local controller = CreateDropdownInternal(Tab, options, false)
    function controller:GetPlayer()
        local name = controller:GetValue()
        return name and Players:FindFirstChild(name) or nil
    end
    Connect(Players.PlayerAdded, function()
        controller:Refresh(PlayerNames(), true)
    end)
    Connect(Players.PlayerRemoving, function()
        task.defer(function()
            controller:Refresh(PlayerNames(), false)
        end)
    end)
    return controller
end

local function CreateTeamDropdown(Tab, ...)
    local options = Normalize({ "Name", "Default", "Flag", "Callback" }, ...)
    options.Name = options.Name or "Select Team"
    local Teams = game:GetService("Teams")
    local function TeamNames()
        local names = {}
        for _, team in ipairs(Teams:GetTeams()) do
            table.insert(names, team.Name)
        end
        table.sort(names)
        return names
    end
    options.Options = TeamNames()
    local controller = CreateDropdownInternal(Tab, options, false)
    function controller:GetTeam()
        local name = controller:GetValue()
        return name and Teams:FindFirstChild(name) or nil
    end
    Connect(Teams.ChildAdded, function() controller:Refresh(TeamNames(), true) end)
    Connect(Teams.ChildRemoved, function() controller:Refresh(TeamNames(), false) end)
    return controller
end

local function CreateInput(Tab, ...)
    local options = Normalize({ "Name", "Default", "Flag", "Callback" }, ...)
    options.Name = options.Name or "Input"
    local value = tostring(GetOpt(options, { "Default", "CurrentValue", "Value", "Text" }, "") or "")
    local frame, stroke, scale, item = Tab:_MakeElement("Frame", UI.RowHeight, options.Name .. " " .. tostring(options.Placeholder or ""), "Input", options)
    Tab:_Hover(frame, stroke, scale)
    local label = ElementLabel(frame, options.Name, UDim2.new(0.45, -12, 0, options.Description and 18 or UI.RowHeight), UDim2.new(0, 12, 0, options.Description and 4 or 0), "Bold", 12, "TextPrimary")
    item.NameLabel = label
    if options.Description then
        ElementLabel(frame, options.Description, UDim2.new(0.45, -12, 0, 14), UDim2.new(0, 12, 0, 21), "Regular", 10, "TextSecondary")
    end
    local input = New("TextBox", frame, {
        Size = UDim2.new(0.58, -28, 0, 30), Position = UDim2.new(0.42, 12, 0.5, -15),
        Text = options.Password and string.rep("•", #value) or value,
        PlaceholderText = tostring(options.Placeholder or "Type here..."),
        TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false, BorderSizePixel = 0, ZIndex = 106,
    })
    AddCorner(input, UI.RadiusSmall)
    AddGlass(input, 112, 0.92)
    RegisterFont(input, "Medium")
    RegisterThemeable(input, {
        BackgroundColor3 = "SidebarBg", BackgroundTransparency = "SidebarTransparency",
        TextColor3 = "TextPrimary", PlaceholderColor3 = "TextDark",
    })
    local inputStroke = AddStroke(input, 1, 0.45)
    AddAnimatedGradient(inputStroke, 0, true)
    New("UIPadding", input, { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) })
    local controller
    local function Sanitize(text)
        text = tostring(text or "")
        if options.Numeric then
            text = text:gsub("[^%d%.%-]", "")
            local number = tonumber(text)
            if number and options.Min then number = math.max(options.Min, number) end
            if number and options.Max then number = math.min(options.Max, number) end
            return number and tostring(number) or ""
        end
        if options.MaxLength then
            text = text:sub(1, options.MaxLength)
        end
        return text
    end
    controller = MakeController(Tab, item, options, function()
        return options.Numeric and (tonumber(value) or 0) or value
    end, function(newValue, ignoreSave, ignoreCallback)
        value = Sanitize(newValue)
        input.Text = options.Password and string.rep("•", #value) or value
        frame:SetAttribute("NovaActive", value ~= "")
        controller.CurrentValue = options.Numeric and (tonumber(value) or 0) or value
        controller.Value = controller.CurrentValue
        if not ignoreSave and options.Flag and not tostring(options.Flag):find("^__") then Library:_QueueSave() end
        if not ignoreCallback then controller:_FireChanged(controller.CurrentValue) end
        return controller.CurrentValue
    end)
    controller.CurrentValue = options.Numeric and (tonumber(value) or 0) or value
    frame:SetAttribute("NovaActive", value ~= "")
    input.Focused:Connect(function()
        if options.Password then input.Text = value end
        Tween(inputStroke, 0.2, { Transparency = 0.1 })
    end)
    input.FocusLost:Connect(function(enterPressed)
        Tween(inputStroke, 0.2, { Transparency = 0.45 })
        if item.Disabled then
            input.Text = options.Password and string.rep("•", #value) or value
            return
        end
        if options.EnterOnly and not enterPressed then
            input.Text = options.Password and string.rep("•", #value) or value
            return
        end
        controller:Set(input.Text)
    end)
    if options.Live then
        input:GetPropertyChangedSignal("Text"):Connect(function()
            if input:IsFocused() and not item.Disabled then
                value = Sanitize(input.Text)
                controller.CurrentValue = options.Numeric and (tonumber(value) or 0) or value
                controller:_FireChanged(controller.CurrentValue)
            end
        end)
    end
    function controller:Focus() input:CaptureFocus() end
    return controller
end

-- ============================================================
-- Components: keybind + color picker
-- ============================================================
local function ParseKeyCode(value)
    if typeof(value) == "EnumItem" and value.EnumType == Enum.KeyCode then
        return value
    end
    if type(value) == "string" and value ~= "" and value ~= "None" then
        local ok, result = pcall(function() return Enum.KeyCode[value] end)
        if ok then return result end
    end
    return Enum.KeyCode.Unknown
end

local function CreateKeybind(Tab, ...)
    local options = Normalize({ "Name", "Default", "Flag", "Callback" }, ...)
    options.Name = options.Name or "Keybind"
    local mode = options.Mode or "Toggle"
    local key = ParseKeyCode(GetOpt(options, { "Default", "CurrentKeybind", "CurrentValue", "Value", "Key" }, Enum.KeyCode.Unknown))
    local frame, stroke, scale, item = Tab:_MakeElement("TextButton", UI.RowHeight, options.Name .. " " .. key.Name, "Keybind", options)
    frame.Text = ""
    frame.AutoButtonColor = false
    Tab:_Hover(frame, stroke, scale)
    AddPress(frame, scale)
    local label = ElementLabel(frame, options.Name, UDim2.new(1, -124, 0, options.Description and 18 or UI.RowHeight), UDim2.new(0, 12, 0, options.Description and 4 or 0), "Bold", 12, "TextPrimary")
    item.NameLabel = label
    if options.Description then
        ElementLabel(frame, options.Description, UDim2.new(1, -124, 0, 14), UDim2.new(0, 12, 0, 21), "Regular", 10, "TextSecondary")
    end
    local pill = New("Frame", frame, {
        Size = UDim2.new(0, 96, 0, 26), Position = UDim2.new(1, -108, 0.5, -13),
        BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 106,
    })
    AddCorner(pill, UI.RadiusSmall)
    AddAnimatedGradient(pill, 0, false)
    local pillStroke = AddStroke(pill, 1, 0.4)
    AddAnimatedGradient(pillStroke, 0, true)
    local pillLabel = ElementLabel(pill, key.Name, UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), "Bold", 10, "TextPrimary")
    pillLabel.TextXAlignment = Enum.TextXAlignment.Center
    local bind = {
        Name = options.Name, Key = key, Mode = mode, Active = false,
        Listening = false, Callback = nil,
    }
    local controller
    local function UpdateVisual()
        pillLabel.Text = bind.Listening and "Press key..." or (key == Enum.KeyCode.Unknown and "None" or key.Name)
        frame:SetAttribute("NovaActive", bind.Active)
        local theme = EffectiveTheme()
        SetGradientActive(pill, bind.Active or bind.Listening)
        if bind.Active or bind.Listening then
            Tween(pill, 0.2, { BackgroundTransparency = 0 })
            Tween(pillLabel, 0.2, { TextColor3 = C(255, 255, 255) })
        else
            Tween(pill, 0.2, { BackgroundTransparency = theme.SidebarTransparency })
            Tween(pillLabel, 0.2, { TextColor3 = theme.TextPrimary })
        end
        item.SearchText = string.lower(options.Name .. " " .. key.Name .. " " .. mode)
    end
    bind.RefreshVisual = UpdateVisual
    bind.Callback = function(state)
        if options.LinkedToggle and options.LinkedToggle.Set then
            options.LinkedToggle:Set(state == true)
        end
        SafeCallback(options.Callback, state)
        UpdateVisual()
    end
    table.insert(Library._keybinds, bind)
    controller = MakeController(Tab, item, options, function() return key end, function(newValue, ignoreSave, ignoreCallback)
        key = ParseKeyCode(newValue)
        bind.Key = key
        bind.Active = false
        UpdateVisual()
        RefreshKeybindList()
        controller.CurrentValue = key
        controller.CurrentKeybind = key
        controller.Value = key
        if not ignoreSave and options.Flag and not tostring(options.Flag):find("^__") then Library:_QueueSave() end
        if not ignoreCallback then controller:_FireChanged(key) end
        return key
    end)
    controller.CurrentValue = key
    controller.CurrentKeybind = key
    controller.Bind = bind
    function controller:SetActive(state)
        bind.Active = state == true
        UpdateVisual()
        RefreshKeybindList()
    end
    UpdateVisual()
    RefreshKeybindList()
    frame.MouseButton1Click:Connect(function()
        if item.Disabled or bind.Listening then return end
        bind.Listening = true
        UpdateVisual()
        local connection
        connection = UserInputService.InputBegan:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
            bind.Listening = false
            if connection then connection:Disconnect() end
            if input.KeyCode == Enum.KeyCode.Escape then
                UpdateVisual()
            elseif input.KeyCode == Enum.KeyCode.Backspace or input.KeyCode == Enum.KeyCode.Delete then
                controller:Set(Enum.KeyCode.Unknown)
            else
                controller:Set(input.KeyCode)
            end
        end)
        task.delay(8, function()
            if bind.Listening then
                bind.Listening = false
                if connection then connection:Disconnect() end
                UpdateVisual()
            end
        end)
    end)
    return controller
end

local function ColorToHex(color)
    return string.format("#%02X%02X%02X",
        math.floor(color.R * 255 + 0.5),
        math.floor(color.G * 255 + 0.5),
        math.floor(color.B * 255 + 0.5))
end

local function HexToColor(text)
    text = tostring(text or ""):gsub("#", ""):gsub("%s", "")
    if #text == 3 then
        text = text:sub(1, 1):rep(2) .. text:sub(2, 2):rep(2) .. text:sub(3, 3):rep(2)
    end
    if #text ~= 6 or text:find("[^%x]") then return nil end
    return Color3.fromRGB(
        tonumber(text:sub(1, 2), 16),
        tonumber(text:sub(3, 4), 16),
        tonumber(text:sub(5, 6), 16)
    )
end

local function CreateColorPicker(Tab, ...)
    local options = Normalize({ "Name", "Default", "Flag", "Callback" }, ...)
    options.Name = options.Name or "Color Picker"
    local value = GetOpt(options, { "Default", "Color", "CurrentValue", "Value" }, C(56, 225, 255))
    if type(value) == "table" then value = DeserializeValue(value) end
    if typeof(value) ~= "Color3" then value = C(56, 225, 255) end
    local hue, saturation, brightness = value:ToHSV()
    local rainbow = options.Rainbow == true
    local frame, stroke, scale, item = Tab:_MakeElement("TextButton", UI.RowHeight, options.Name .. " " .. ColorToHex(value), "ColorPicker", options)
    frame.Text = ""
    frame.AutoButtonColor = false
    Tab:_Hover(frame, stroke, scale)
    local label = ElementLabel(frame, options.Name, UDim2.new(1, -124, 0, UI.RowHeight), UDim2.new(0, 12, 0, 0), "Bold", 12, "TextPrimary")
    item.NameLabel = label
    local preview = New("Frame", frame, {
        Size = UDim2.new(0, 54, 0, 26), Position = UDim2.new(1, -112, 0.5, -13),
        BackgroundColor3 = value, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 106,
    })
    AddCorner(preview, UI.RadiusSmall)
    AddGlass(preview, 112, 0.55)
    local previewStroke = AddStroke(preview, 1, 0.35)
    AddAnimatedGradient(previewStroke, 0, true)
    local chevron = MakeLucideIcon(frame, "chevron-down", 18,
        UDim2.new(1, -26, 0, UI.RowHeight / 2), "TextSecondary", 106)

    local panel = New("Frame", frame, {
        Size = UDim2.new(1, -24, 0, 0), Position = UDim2.new(0, 12, 0, 48),
        BackgroundTransparency = 1, BorderSizePixel = 0,
        ClipsDescendants = true, Visible = false, ZIndex = 106,
    })
    local square = New("TextButton", panel, {
        Size = UDim2.new(0, 170, 0, 112), Position = UDim2.new(0, 0, 0, 0),
        Text = "", AutoButtonColor = false, BorderSizePixel = 0,
        ClipsDescendants = true, ZIndex = 107,
    })
    AddCorner(square, 12)
    local squareGradient = New("UIGradient", square, {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, C(255, 255, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromHSV(hue, 1, 1)),
        }),
    })
    local shade = New("Frame", square, {
        Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = C(0, 0, 0),
        BorderSizePixel = 0, ZIndex = 108,
    })
    New("UIGradient", shade, {
        Rotation = 90,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(1, 0),
        }),
    })
    local squareKnob = New("Frame", square, {
        Size = UDim2.new(0, 14, 0, 14), AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = value, BorderSizePixel = 0, ZIndex = 109,
    })
    AddCorner(squareKnob, 99)
    local squareKnobStroke = AddStroke(squareKnob, 2, 0)
    squareKnobStroke.Color = C(255, 255, 255)

    local hueBar = New("TextButton", panel, {
        Size = UDim2.new(0, 170, 0, 16), Position = UDim2.new(0, 0, 0, 122),
        Text = "", AutoButtonColor = false, BorderSizePixel = 0,
        ClipsDescendants = true, ZIndex = 107,
    })
    AddCorner(hueBar, 99)
    New("UIGradient", hueBar, {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, C(255, 0, 0)),
            ColorSequenceKeypoint.new(0.17, C(255, 255, 0)),
            ColorSequenceKeypoint.new(0.33, C(0, 255, 0)),
            ColorSequenceKeypoint.new(0.5, C(0, 255, 255)),
            ColorSequenceKeypoint.new(0.67, C(0, 0, 255)),
            ColorSequenceKeypoint.new(0.83, C(255, 0, 255)),
            ColorSequenceKeypoint.new(1, C(255, 0, 0)),
        }),
    })
    local hueKnob = New("Frame", hueBar, {
        Size = UDim2.new(0, 14, 0, 14), AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = C(255, 255, 255), BorderSizePixel = 0, ZIndex = 108,
    })
    AddCorner(hueKnob, 99)

    local hexInput = New("TextBox", panel, {
        Size = UDim2.new(1, -190, 0, 34), Position = UDim2.new(0, 184, 0, 0),
        Text = ColorToHex(value), PlaceholderText = "#RRGGBB", TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Center, ClearTextOnFocus = false,
        BorderSizePixel = 0, ZIndex = 107,
    })
    AddCorner(hexInput, 10)
    RegisterFont(hexInput, "Bold")
    RegisterThemeable(hexInput, {
        BackgroundColor3 = "SidebarBg", BackgroundTransparency = "SidebarTransparency",
        TextColor3 = "TextPrimary", PlaceholderColor3 = "TextDark",
    })
    local rgbLabel = ElementLabel(panel, "", UDim2.new(1, -190, 0, 20), UDim2.new(0, 184, 0, 40), "Medium", 9, "TextSecondary")
    rgbLabel.TextXAlignment = Enum.TextXAlignment.Center

    local rainbowButton = New("TextButton", panel, {
        Size = UDim2.new(1, -190, 0, 32), Position = UDim2.new(0, 184, 0, 66),
        Text = rainbow and "Rainbow: ON" or "Rainbow: OFF", TextSize = 10,
        AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 107,
    })
    AddCorner(rainbowButton, 10)
    RegisterFont(rainbowButton, "Bold")
    RegisterThemeable(rainbowButton, {
        BackgroundColor3 = "ElementHoverBg",
        BackgroundTransparency = "ElementHoverTransparency",
        TextColor3 = "TextPrimary",
    })

    local presets = {
        C(56,225,255), C(167,139,250), C(244,114,182), C(248,113,113),
        C(251,146,60), C(250,204,21), C(74,222,128), C(255,255,255),
    }
    local controller
    for index, preset in ipairs(presets) do
        local swatch = New("TextButton", panel, {
            Size = UDim2.new(0, 24, 0, 24),
            Position = UDim2.new(0, (index - 1) * 30, 0, 148),
            BackgroundColor3 = preset, Text = "", AutoButtonColor = false,
            BorderSizePixel = 0, ZIndex = 107,
        })
        AddCorner(swatch, 8)
        AddGlass(swatch, 112, 0.55)
        local swatchScale = AddScale(swatch)
        AddHover(swatch, swatchScale, 1.12)
        AddPress(swatch, swatchScale)
        swatch.MouseButton1Click:Connect(function()
            if not item.Disabled then controller:Set(preset) end
        end)
    end

    local function UpdateVisual()
        preview.BackgroundColor3 = value
        squareKnob.BackgroundColor3 = value
        squareKnob.Position = UDim2.new(saturation, 0, 1 - brightness, 0)
        hueKnob.Position = UDim2.new(hue, 0, 0.5, 0)
        squareGradient.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, C(255, 255, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromHSV(hue, 1, 1)),
        })
        if not hexInput:IsFocused() then hexInput.Text = ColorToHex(value) end
        rgbLabel.Text = string.format("RGB %d, %d, %d",
            math.floor(value.R * 255 + 0.5),
            math.floor(value.G * 255 + 0.5),
            math.floor(value.B * 255 + 0.5))
        rainbowButton.Text = rainbow and "Rainbow: ON" or "Rainbow: OFF"
        frame:SetAttribute("NovaActive", true)
        item.SearchText = string.lower(options.Name .. " " .. ColorToHex(value))
        if rainbow then RegisterRGB(preview, "BackgroundColor3") else UnregisterRGB(preview, "BackgroundColor3") end
    end
    local function SetOpen(state)
        if item.Disabled then state = false end
        item.Open = state == true
        Tab:_QueueLayout(0.45)
        if item.Open then
            panel.Visible = true
            Tween(frame, 0.3, { Size = UDim2.new(1, frame:GetAttribute("NovaWidthOffset") or 0, 0, 234) })
            Tween(panel, 0.3, { Size = UDim2.new(1, -24, 0, 180) })
            Tween(chevron, 0.25, { Rotation = 180 })
        else
            Tween(frame, 0.26, { Size = UDim2.new(1, frame:GetAttribute("NovaWidthOffset") or 0, 0,
                (frame:GetAttribute("NovaNormalHeight") or 38) - (Tab.Window._effectiveCompact() and 4 or 0)) })
            Tween(panel, 0.26, { Size = UDim2.new(1, -24, 0, 0) })
            Tween(chevron, 0.25, { Rotation = 0 })
            task.delay(0.26, function()
                if not item.Open then panel.Visible = false end
            end)
        end
    end
    controller = MakeController(Tab, item, options, function() return value end, function(newValue, ignoreSave, ignoreCallback)
        if type(newValue) == "table" then newValue = DeserializeValue(newValue) end
        if type(newValue) == "string" then newValue = HexToColor(newValue) end
        if typeof(newValue) ~= "Color3" then return value end
        value = newValue
        hue, saturation, brightness = value:ToHSV()
        UpdateVisual()
        controller.CurrentValue = value
        controller.Color = value
        controller.Value = value
        controller.Rainbow = rainbow
        if not ignoreSave and options.Flag and not tostring(options.Flag):find("^__") then Library:_QueueSave() end
        if not ignoreCallback then controller:_FireChanged(value) end
        return value
    end)
    controller.CurrentValue = value
    controller.Color = value
    controller.Rainbow = rainbow
    function controller:SetRainbow(state)
        rainbow = state == true
        controller.Rainbow = rainbow
        UpdateVisual()
    end
    function controller:SetOpen(state) SetOpen(state) end
    UpdateVisual()
    frame.MouseButton1Click:Connect(function()
        SetOpen(not item.Open)
    end)
    local draggingSquare, draggingHue = false, false
    local function UpdateSquare(input)
        if item.Disabled then return end
        saturation = clamp((input.Position.X - square.AbsolutePosition.X) / math.max(1, square.AbsoluteSize.X), 0, 1)
        brightness = 1 - clamp((input.Position.Y - square.AbsolutePosition.Y) / math.max(1, square.AbsoluteSize.Y), 0, 1)
        controller:Set(Color3.fromHSV(hue, saturation, brightness))
    end
    local function UpdateHue(input)
        if item.Disabled then return end
        hue = clamp((input.Position.X - hueBar.AbsolutePosition.X) / math.max(1, hueBar.AbsoluteSize.X), 0, 1)
        controller:Set(Color3.fromHSV(hue, saturation, brightness))
    end
    square.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingSquare = true
            UpdateSquare(input)
        end
    end)
    hueBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingHue = true
            UpdateHue(input)
        end
    end)
    Connect(UserInputService.InputChanged, function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            if draggingSquare then UpdateSquare(input) end
            if draggingHue then UpdateHue(input) end
        end
    end)
    Connect(UserInputService.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingSquare = false
            draggingHue = false
        end
    end)
    hexInput.FocusLost:Connect(function()
        local parsed = HexToColor(hexInput.Text)
        if parsed and not item.Disabled then
            controller:Set(parsed)
        else
            hexInput.Text = ColorToHex(value)
        end
    end)
    rainbowButton.MouseButton1Click:Connect(function()
        if item.Disabled then return end
        controller:SetRainbow(not rainbow)
        SafeCallback(options.OnRainbow, rainbow)
    end)
    return controller
end

-- Attach components to every tab created by CreateWindow.
function Library._AttachTabComponents(Tab)
    Tab.CreateParagraph = CreateParagraph
    Tab.CreateLabel = CreateLabel
    Tab.CreateDivider = CreateDivider
    Tab.CreateImage = CreateImage
    Tab.CreateButton = CreateButton
    Tab.CreateButtonRow = CreateButtonRow
    Tab.CreateToggle = CreateToggle
    Tab.CreateSlider = CreateSlider
    Tab.CreateRangeSlider = CreateRangeSlider
    Tab.CreateDropdown = CreateDropdown
    Tab.CreateMultiDropdown = CreateMultiDropdown
    Tab.CreatePlayerDropdown = CreatePlayerDropdown
    Tab.CreateTeamDropdown = CreateTeamDropdown
    Tab.CreateInput = CreateInput
    Tab.CreateTextBox = CreateInput
    Tab.CreateKeybind = CreateKeybind
    Tab.CreateColorPicker = CreateColorPicker
    Tab.CreateProgressBar = CreateProgressBar
    Tab.CreateStatTiles = CreateStatTiles
    Tab.CreateGraph = CreateGraph
    Tab.CreateRing = CreateRing
    Tab.AddParagraph = CreateParagraph
    Tab.AddLabel = CreateLabel
    Tab.AddDivider = CreateDivider
    Tab.AddImage = CreateImage
    Tab.AddButton = CreateButton
    Tab.AddToggle = CreateToggle
    Tab.AddSlider = CreateSlider
    Tab.AddDropdown = CreateDropdown
    Tab.AddMultiDropdown = CreateMultiDropdown
    Tab.AddTextbox = CreateInput
    Tab.AddTextBox = CreateInput
    Tab.AddKeybind = CreateKeybind
    Tab.AddColorPicker = CreateColorPicker
    Tab.AddColourPicker = CreateColorPicker
    Tab.CreateColourPicker = CreateColorPicker
    Tab.Paragraph = CreateParagraph
    Tab.Label = CreateLabel
    Tab.Divider = CreateDivider
    Tab.Button = CreateButton
    Tab.Toggle = CreateToggle
    Tab.Slider = CreateSlider
    Tab.Dropdown = CreateDropdown
    Tab.Input = CreateInput
    Tab.TextBox = CreateInput
    Tab.Keybind = CreateKeybind
    Tab.ColorPicker = CreateColorPicker
    Tab.ColourPicker = CreateColorPicker
end


-- ============================================================
-- Built-in UI Library group infrastructure
-- ============================================================
local CreateSettingsTab, CreateUniversalTab, CreateLanguageTab, CreateServerTab
local CreateDashboardTab, CreatePlaygroundTab, CreateCommunityTab
local CreateMainPages, CreateLibraryTabs

local BuiltInTabKeys = {
    "Dashboard", "Playground", "Community", "Server", "Universal", "Language", "Settings",
}
local ExampleTabKeys = {
    "Dashboard", "Playground", "Community", "Server", "Universal",
}
local BuiltInTabOrder = {
    Dashboard = 1000001,
    Playground = 1000002,
    Community = 1000003,
    Server = 1000004,
    Universal = 1000005,
    Language = 1000006,
    Settings = 1000007,
}
local BuiltInTabFields = {
    Dashboard = "_dashboardTab",
    Playground = "_playgroundTab",
    Community = "_communityTab",
    Server = "_serverTab",
    Universal = "_universalTab",
    Language = "_languageTab",
    Settings = "_settingsTab",
}

local function RenameBuiltInGroup(Window, group, groupName)
    groupName = tostring(groupName or "")
    if groupName == "" or group.Name == groupName then return group end
    group.Name = groupName
    Window._builtInGroupName = groupName
    local groupText = string.upper(groupName)
    local labelWidth = clamp(#groupText * 6 + 10, 72, 154)
    if group.Label then
        group.Label.Size = UDim2.new(0, labelWidth, 1, 0)
        if group._localizedEntry then
            group._localizedEntry.Source = groupText
            group.Label.Text = LocalizeString(groupText)
        elseif Translations[groupText] then
            group._localizedEntry = RegisterLocalized(group.Label, "Text", groupText)
        else
            group.Label.Text = groupText
        end
    end
    if group.Divider then
        group.Divider.Size = UDim2.new(1, -(labelWidth + 16), 0, 1)
        group.Divider.Position = UDim2.new(0, labelWidth + 8, 0.5, 1)
    end
    return group
end

local function EnsureBuiltInGroup(Window, groupName)
    if Window._builtInGroup then
        if groupName then RenameBuiltInGroup(Window, Window._builtInGroup, groupName) end
        Window.BuiltInGroup = Window._builtInGroup
        return Window._builtInGroup
    end
    local group = Window:TabGroup({
        Name = groupName or Window._builtInGroupName or "UI Library",
        LayoutOrder = 1000000,
        BuiltIn = true,
        BuiltInKey = "Group",
    })
    Window._builtInGroup = group
    Window.BuiltInGroup = group
    Window._builtInGroupName = group.Name
    return group
end

local function RegisterBuiltInTab(Window, key, Tab)
    Window.BuiltInTabs = Window.BuiltInTabs or {}
    Window.BuiltInTabs[key] = Tab
    local field = BuiltInTabFields[key]
    if field then Window[field] = Tab end
    return Tab
end

local function ExistingBuiltInTab(Window, key, options)
    options = type(options) == "table" and options or {}
    local field = BuiltInTabFields[key]
    local Tab = (Window.BuiltInTabs and Window.BuiltInTabs[key]) or (field and Window[field])
    if not Tab then return nil end
    local group = EnsureBuiltInGroup(Window, options.GroupName or options.BuiltInGroupName)
    if group then
        group._hiddenByBuiltInVisibility = false
        if group.Frame then group.Frame.Visible = true end
    end
    return RegisterBuiltInTab(Window, key, Tab)
end

local function IsBuiltInDisabled(Window, key)
    local config = Window._builtInConfig
    return config ~= nil and config.Enabled ~= nil and config.Enabled[key] == false
end

local function CreateBuiltInTabShell(Window, key, options, defaultName, defaultIcon)
    options = type(options) == "table" and options or {}
    local group = EnsureBuiltInGroup(Window, options.GroupName or options.BuiltInGroupName)
    if group then
        group._hiddenByBuiltInVisibility = false
        if group.Frame then group.Frame.Visible = true end
    end
    local Tab = Window:CreateTab(options.Name or defaultName, options.Icon or defaultIcon, {
        BuiltInKey = key,
        LayoutOrder = BuiltInTabOrder[key],
        InBuiltInGroup = true,
    })
    return RegisterBuiltInTab(Window, key, Tab)
end

local function BuiltInConstructor(key)
    return ({
        Dashboard = CreateDashboardTab,
        Playground = CreatePlaygroundTab,
        Community = CreateCommunityTab,
        Server = CreateServerTab,
        Universal = CreateUniversalTab,
        Language = CreateLanguageTab,
        Settings = CreateSettingsTab,
    })[key]
end

local function UpdateBuiltInGroupVisibility(Window)
    local group = Window._builtInGroup
    if group and group.Frame then
        local anyVisible = false
        for _, tabData in ipairs(Window.Tabs or {}) do
            if tabData.InBuiltInGroup and tabData.Button and tabData.Button.Visible then
                anyVisible = true
                break
            end
        end
        group._hiddenByBuiltInVisibility = not anyVisible
        group.Frame.Visible = anyVisible
    end
    if Window.ApplyResponsive then Window:ApplyResponsive() end
end

local function SelectFirstVisibleTab(Window)
    local languageTab = nil
    local fallback = nil
    for _, tabData in ipairs(Window.Tabs or {}) do
        if tabData.Button and tabData.Button.Visible then
            if not tabData.InBuiltInGroup then
                Window:SelectTab(tabData)
                return tabData
            end
            if tabData.BuiltInKey == "Language" then
                languageTab = tabData
            end
            fallback = fallback or tabData
        end
    end
    local target = languageTab or fallback
    if target then Window:SelectTab(target) end
    return target
end

local function IsBuiltInTabVisible(Window, key)
    local Tab = Window.BuiltInTabs and Window.BuiltInTabs[key]
    return Tab ~= nil and Tab._data ~= nil and Tab._data.Button ~= nil
        and Tab._data.Button.Visible == true
end

local function SyncLanguageExampleToggles(Window)
    local languageTab = Window._languageTab
    if languageTab and languageTab._syncExampleToggles
        and not Window._syncingExampleToggles then
        Window._syncingExampleToggles = true
        pcall(languageTab._syncExampleToggles)
        Window._syncingExampleToggles = false
    end
end

local function SetBuiltInTabVisible(Window, key, visible, tabOptions)
    visible = visible == true
    Window._builtInConfig = Window._builtInConfig or { Enabled = {}, Options = {}, Explicit = {} }
    Window._builtInConfig.Enabled = Window._builtInConfig.Enabled or {}
    Window._builtInConfig.Options = Window._builtInConfig.Options or {}
    Window._builtInConfig.Explicit = Window._builtInConfig.Explicit or {}

    local Tab = Window.BuiltInTabs and Window.BuiltInTabs[key]
    if visible then
        Window._builtInConfig.Enabled[key] = true
        Window._builtInConfig.Explicit[key] = true
        if not Tab then
            local constructor = BuiltInConstructor(key)
            if not constructor then return nil end
            local opts = {}
            for optionKey, optionValue in pairs(Window._builtInConfig.Options[key] or {}) do
                opts[optionKey] = optionValue
            end
            for optionKey, optionValue in pairs(tabOptions or {}) do
                opts[optionKey] = optionValue
            end
            opts._BuiltInBatch = true
            if key == "Server" and opts.AutoLoad == nil then
                opts.AutoLoad = false
            end
            local wasCreating = Window._creatingBuiltInTabs
            Window._creatingBuiltInTabs = true
            Tab = constructor(Window, opts)
            Window._creatingBuiltInTabs = wasCreating
        end
        if Tab and Tab._data and Tab._data.Button then
            Tab._data.Button.Visible = true
            Tab._data.Hidden = false
        end
    else
        Window._builtInConfig.Enabled[key] = false
        Window._builtInConfig.Explicit[key] = true
        if Tab and Tab._data and Tab._data.Button then
            local wasCurrent = Window.CurrentTab == Tab._data
            Tab._data.Button.Visible = false
            Tab._data.Hidden = true
            if wasCurrent then
                if Tab._data.Frame then Tab._data.Frame.Visible = false end
                SelectFirstVisibleTab(Window)
            end
        end
    end

    for _, exampleKey in ipairs(ExampleTabKeys) do
        if exampleKey == key then
            if type(Library.Settings.ExampleTabVisibility) ~= "table" then
                Library.Settings.ExampleTabVisibility = {}
            end
            Library.Settings.ExampleTabVisibility[key] = visible
            break
        end
    end

    UpdateBuiltInGroupVisibility(Window)
    if Window.UpdateAllTabsVisual then Window:UpdateAllTabsVisual(true) end
    SyncLanguageExampleToggles(Window)
    return Tab
end

local function SetExampleTabsVisible(Window, visible)
    visible = visible == true
    for _, key in ipairs(ExampleTabKeys) do
        SetBuiltInTabVisible(Window, key, visible)
    end
    Library.Settings.ShowExampleTabs = visible
    Library:SaveSettings()
    SyncLanguageExampleToggles(Window)
    return visible
end

-- ============================================================
-- Built-in Settings tab
-- ============================================================
CreateSettingsTab = function(Window, options)
    options = options or {}
    local existingTab = ExistingBuiltInTab(Window, "Settings", options)
    if existingTab then return existingTab end
    local Tab = CreateBuiltInTabShell(Window, "Settings", options, "Settings", "settings")

    local appearance = Tab:CreateSection("Appearance")
    appearance:CreateDropdown({
        Name = "Theme", Options = Library:GetThemes(),
        Default = Library.CurrentThemeName, Flag = "__theme",
        Callback = function(value) Library:SetTheme(value) end,
    })
    appearance:CreateDropdown({
        Name = "Material", Options = Library:GetMaterials(),
        Default = Library.Settings.Material, Flag = "__material",
        Description = "Solid / Matte / Glass / Ghost",
        Callback = function(value) Library:SetMaterial(value) end,
    })
    appearance:CreateDropdown({
        Name = "Accent Color", Options = AccentNames,
        Default = Library.AccentName, Flag = "__accent",
        Callback = function(value) Library:SetAccent(value) end,
    })
    appearance:CreateColorPicker({
        Name = "Custom Accent",
        Default = Library.AccentOverride or EffectiveTheme().Accent,
        Flag = "__customAccent",
        Callback = function(color)
            Library.AccentOverride = color
            if Library.AccentName == "Custom" then
                Library:SetTheme(Library.CurrentThemeName)
            else
                Library:SaveSettings()
            end
        end,
    })
    appearance:CreateButton({
        Name = "Use Custom Accent",
        Callback = function() Library:SetAccent("Custom", Library.AccentOverride) end,
    })
    appearance:CreateSlider({
        Name = "Window Opacity", Min = 45, Max = 100, Increment = 1, Suffix = "%",
        Default = Library.Settings.Opacity, Flag = "__opacity",
        Callback = function(value)
            Library.Settings.Opacity = value
            Library:SetTheme(Library.CurrentThemeName, true)
            Library:SaveSettings()
        end,
    })
    appearance:CreateSlider({
        Name = "UI Scale", Min = 70, Max = 125, Increment = 1, Suffix = "%",
        Default = Library.Settings.Scale, Flag = "__scale",
        Callback = function(value) Window:SetUIScale(value) end,
    })
    appearance:CreateSlider({
        Name = "Corner Radius", Min = 0, Max = 160, Increment = 5, Suffix = "%",
        Default = Library.Settings.CornerScale, Flag = "__corner",
        Callback = function(value)
            Library.Settings.CornerScale = value
            ApplyCornerSettings()
            Library:SaveSettings()
        end,
    })
    appearance:CreateSlider({
        Name = "Glass Strength", Min = 0, Max = 160, Increment = 5, Suffix = "%",
        Default = Library.Settings.GlassStrength, Flag = "__glass",
        Callback = function(value)
            Library.Settings.GlassStrength = value
            ApplyGlassSettings()
            Library:SaveSettings()
        end,
    })
    local fontNames = {}
    for name in pairs(Fonts) do table.insert(fontNames, name) end
    table.sort(fontNames)
    appearance:CreateDropdown({
        Name = "Font", Options = fontNames,
        Default = Library.Settings.Font, Flag = "__font",
        Callback = function(value)
            Library.Settings.Font = value
            ApplyFontSettings()
            Library:SaveSettings()
        end,
    })
    appearance:CreateToggle({
        Name = "Compact Mode", Default = Library.Settings.Compact, Flag = "__compact",
        Callback = function(value) Window:SetCompactMode(value) end,
    })
    appearance:CreateToggle({
        Name = "Animations", Default = Library.Settings.Animations, Flag = "__animations",
        Callback = function(value)
            Library.Settings.Animations = value
            Library:SaveSettings()
        end,
    })
    appearance:CreateInput({
        Name = "Background Image ID",
        Default = Library.Settings.BackgroundImage,
        Placeholder = "Asset ID or rbxassetid://...",
        Flag = "__background",
        Callback = function(value)
            Library.Settings.BackgroundImage = value
            Window.RefreshBackground()
            Library:SaveSettings()
        end,
    })
    appearance:CreateSlider({
        Name = "Background Transparency", Min = 0, Max = 100, Increment = 1, Suffix = "%",
        Default = Library.Settings.BackgroundTransparency, Flag = "__backgroundTransparency",
        Callback = function(value)
            Library.Settings.BackgroundTransparency = value
            Window.RefreshBackground()
            Library:SaveSettings()
        end,
    })

    local overlay = Tab:CreateSection("Overlay")
    overlay:CreateToggle({
        Name = "Watermark", Default = Library.Settings.Watermark, Flag = "__watermark",
        Callback = function(value)
            if value then
                Library:Watermark(Window.Name):SetVisible(true)
            elseif Library._watermark then
                Library._watermark:SetVisible(false)
            end
            Library.Settings.Watermark = value
            Library:SaveSettings()
        end,
    })
    overlay:CreateToggle({
        Name = "Keybind List", Default = Library.Settings.KeybindList, Flag = "__keybindList",
        Callback = function(value)
            if value then
                Library:KeybindList():SetVisible(true)
            elseif Library._keybindList then
                Library._keybindList:SetVisible(false)
            end
            Library.Settings.KeybindList = value
            Library:SaveSettings()
        end,
    })
    overlay:CreateDropdown({
        Name = "Notification Position",
        Options = { "BottomRight", "TopRight", "BottomLeft", "TopLeft" },
        Default = Library.Settings.NotificationPosition, Flag = "__notifyPosition",
        Callback = function(value)
            Library.Settings.NotificationPosition = value
            RefreshNotifyHolder()
            Library:SaveSettings()
        end,
    })
    overlay:CreateButtonRow({
        Name = "Overlay Tests",
        Buttons = {
            { Name = "Notify", Callback = function()
                Library:Notify({ Title = "LouisHub UI", Content = "Notification test berhasil.", Type = "Success" })
            end },
            { Name = "Dialog", Callback = function()
                Library:Dialog({ Title = "Dialog Test", Content = "Ini contoh dialog modal LouisHub UI." })
            end },
            { Name = "Prompt", Callback = function()
                Library:Prompt({
                    Title = "Prompt Test", Content = "Ketik sesuatu lalu submit.",
                    Callback = function(value)
                        if value then
                            Library:Notify({ Title = "Prompt", Content = "Input: " .. value, Type = "Info" })
                        end
                    end,
                })
            end },
        },
    })

    -- Config Manager UI: list + name + actions + autoload, the same
    -- layout Luna / MacLib / Sirius / uwuware / Drawing menu use.
    local config = Tab:CreateSection("Config Manager")
    local function ProfileOptions()
        local names = Library:ListConfigs()
        if #names == 0 then names = { "default" } end
        return names
    end
    local statusLabel = config:CreateParagraph({
        Title = "Current Profile",
        Content = Library._configName,
        Height = 52,
    })
    local profileDropdown, profileInput, autoloadToggle
    local function RefreshProfiles(selected)
        local names = ProfileOptions()
        selected = SanitizeName(selected or Library._configName)
        local exists = false
        for _, name in ipairs(names) do
            if name == selected then exists = true end
        end
        if not exists then selected = names[1] end
        profileDropdown:Refresh(names, true)
        profileDropdown:Set(selected, true, true)
        profileInput:Set(selected, true, true)
        local autoload = Library:GetAutoload()
        if autoloadToggle then
            autoloadToggle:Set(autoload ~= nil and autoload == selected, true, true)
        end
        statusLabel:SetContent(
            "Current: " .. Library._configName
            .. "  •  Autoload: " .. (autoload or "off")
            .. "  •  " .. tostring(#Library:ListConfigs()) .. " saved")
        Window:ApplyElementFilter()
    end
    profileDropdown = config:CreateDropdown({
        Name = "Config List", Options = ProfileOptions(),
        Default = Library._configName, Flag = "__profile",
        Callback = function(value)
            -- Selecting only syncs the name box; it never loads by itself.
            profileInput:Set(SanitizeName(value), true, true)
            local autoload = Library:GetAutoload()
            if autoloadToggle then
                autoloadToggle:Set(autoload ~= nil and autoload == SanitizeName(value), true, true)
            end
        end,
    })
    profileInput = config:CreateInput({
        Name = "Config Name", Default = Library._configName,
        Placeholder = "default", Flag = "__profileName",
    })
    config:CreateButtonRow({
        Name = "Config Actions",
        Buttons = {
            { Name = "Save", Primary = true, Callback = function()
                local name = SanitizeName(profileInput:GetValue())
                local function DoSave()
                    if Library:SaveConfig(name) then RefreshProfiles(name) end
                end
                if Library:ConfigExists(name) and name ~= Library._configName then
                    Library:Dialog({
                        Title = "Overwrite Config",
                        Content = "Profile '" .. name .. "' already exists. Overwrite it?",
                        ConfirmText = "Overwrite",
                        Callback = function(confirmed)
                            if confirmed then DoSave() end
                        end,
                    })
                else
                    DoSave()
                end
            end },
            { Name = "Load", Callback = function()
                local name = SanitizeName(profileDropdown:GetValue())
                if Library:LoadConfig(name) then RefreshProfiles(name) end
            end },
            { Name = "Delete", Callback = function()
                local name = SanitizeName(profileDropdown:GetValue())
                Library:Dialog({
                    Title = "Delete Config",
                    Content = "Delete profile '" .. name .. "'?",
                    ConfirmText = "Delete",
                    Callback = function(confirmed)
                        if confirmed and Library:DeleteConfig(name) then
                            RefreshProfiles(Library._configName)
                        end
                    end,
                })
            end },
        },
    })
    config:CreateButtonRow({
        Name = "Config Transfer",
        Buttons = {
            { Name = "Refresh", Callback = function()
                RefreshProfiles(profileDropdown:GetValue())
                Library:Notify({ Title = "Config", Content = "Config list refreshed.", Type = "Info" })
            end },
            { Name = "Export", Callback = function()
                if setclipboard then
                    pcall(setclipboard, Library:ExportConfig(profileDropdown:GetValue()))
                    Library:Notify({ Title = "Config", Content = "Config JSON copied to clipboard.", Type = "Success" })
                else
                    Library:Notify({ Title = "Config", Content = "Clipboard tidak tersedia.", Type = "Error" })
                end
            end },
            { Name = "Import", Callback = function()
                Library:Prompt({
                    Title = "Import Config",
                    Content = "Paste config JSON di bawah ini.",
                    Placeholder = "{...}",
                    Callback = function(value)
                        if value and Library:ImportConfig(value) then
                            Library:Notify({ Title = "Config", Content = "Config imported.", Type = "Success" })
                        elseif value then
                            Library:Notify({ Title = "Config", Content = "Invalid config JSON.", Type = "Error" })
                        end
                    end,
                })
            end },
        },
    })
    autoloadToggle = config:CreateToggle({
        Name = "Autoload Config",
        Description = "Load profile terpilih saat script jalan",
        Default = Library:GetAutoload() ~= nil
            and Library:GetAutoload() == Library._configName,
        Flag = "__autoload",
        Callback = function(value)
            local name = SanitizeName(profileDropdown:GetValue())
            if value then
                if not Library:ConfigExists(name) then
                    Library:SaveConfig(name, true)
                end
                Library:SetAutoload(name)
                Library:Notify({ Title = "Config", Content = "Autoload: " .. name, Type = "Success" })
            else
                Library:SetAutoload(nil)
                Library:Notify({ Title = "Config", Content = "Autoload dimatikan.", Type = "Info" })
            end
            RefreshProfiles(name)
        end,
    })
    config:CreateToggle({
        Name = "Auto Save Config", Default = Library._autoSave, Flag = "__autosave",
        Callback = function(value)
            Library._autoSave = value
            if value then Library:_QueueSave() end
        end,
    })
    config:CreateButton({
        Name = "Reset to Defaults",
        Description = "Semua fitur kembali ke nilai awal",
        Callback = function()
            Library:Dialog({
                Title = "Reset Config",
                Content = "Reset semua fitur ke nilai default?",
                ConfirmText = "Reset",
                Callback = function(confirmed)
                    if confirmed then
                        local count = Library:ResetConfig()
                        Library:Notify({
                            Title = "Config",
                            Content = "Reset " .. tostring(count) .. " features to defaults.",
                            Type = "Success",
                        })
                    end
                end,
            })
        end,
    })
    RefreshProfiles(Library._configName)

    local about = Tab:CreateSection("About")
    about:CreateParagraph({
        Title = "LouisHub UI v" .. Library.Version,
        Content = tostring(#Library:GetThemes()) .. " themes • UI Library group • dashboard • component playground • community • language • config profiles • lazy server browser • searchable dropdowns • keybinds • color picker • watermark • notifications • universal utilities.",
    })
    about:CreateButton({
        Name = "Open Language Tab",
        Description = "Indonesia / English and example tabs",
        Callback = function()
            local tab = SetBuiltInTabVisible(Window, "Language", true)
            if tab then Window:SelectTabByName(tab) end
        end,
    })
    about:CreateButton({
        Name = "Reset UI Settings",
        Description = "Tema dan tampilan kembali ke default",
        Callback = function()
            Library:Dialog({
                Title = "Reset Settings",
                Content = "Reset theme, accent, scale, opacity, font, dan overlay settings?",
                ConfirmText = "Reset",
                Callback = function(confirmed)
                    if not confirmed then return end
                    local keepLanguage = Library.Settings.Language
                    local keepShowExampleTabs = Library.Settings.ShowExampleTabs
                    local keepExampleTabVisibility = Library.Settings.ExampleTabVisibility
                    Library.Settings = {
                        SettingsVersion = 33,
                        Material = "Solid", DisplayMode = "Auto",
                        Language = keepLanguage, ShowExampleTabs = keepShowExampleTabs,
                        ExampleTabVisibility = keepExampleTabVisibility,
                        Columns = 2, AnimationStyle = "Flow",
                        GradientPalette = "Accent", GradientEnabled = true,
                        AnimationSpeed = 100, AutoLoadConfig = false,
                        WindowWidth = 880, WindowHeight = 620,
                        Opacity = 100, Scale = 100, Animations = true, Compact = false,
                        CornerScale = 100, GlassStrength = 90, Font = "SourceSans",
                        NotificationPosition = "BottomRight", Watermark = false,
                        KeybindList = false, BackgroundImage = "", BackgroundTransparency = 82,
                    }
                    Library.AccentName = "Theme Default"
                    Library.AccentOverride = nil
                    ApplyFontSettings()
                    ApplyCornerSettings()
                    ApplyGlassSettings()
                    RefreshNotifyHolder()
                    Window:SetUIScale(100)
                    Window:SetCompactMode(false)
                    Window.RefreshBackground()
                    Library:SetTheme("Nova Hybrid")
                    Library:Notify({ Title = "Settings", Content = "UI settings reset. Reopen Settings tab untuk sinkronisasi kontrol.", Type = "Success" })
                end,
            })
        end,
    })
    about:CreateButton({
        Name = "Destroy UI",
        Description = "Tutup dan hapus seluruh Nova UI",
        Callback = function()
            Library:Dialog({
                Title = "Destroy UI",
                Content = "Yakin mau menghapus LouisHub UI dari layar?",
                ConfirmText = "Destroy",
                Callback = function(confirmed)
                    if confirmed then Library:Destroy() end
                end,
            })
        end,
    })
    return Tab
end

-- ============================================================
-- Built-in Universal tab
-- ============================================================
CreateUniversalTab = function(Window, options)
    options = options or {}
    local existingTab = ExistingBuiltInTab(Window, "Universal", options)
    if existingTab then return existingTab end
    local Tab = CreateBuiltInTabShell(Window, "Universal", options, "Universal", "globe")

    local function Character()
        return LocalPlayer.Character
    end
    local function Humanoid()
        local character = Character()
        return character and character:FindFirstChildOfClass("Humanoid")
    end
    local function CopyText(text, label)
        if setclipboard then
            pcall(setclipboard, tostring(text))
            Library:Notify({
                Title = "Copied", TitleID = "Disalin",
                Content = label .. " copied to clipboard.",
                ContentID = label .. " disalin ke clipboard.",
                Type = "Success",
            })
        else
            Library:Notify({
                Title = "Clipboard",
                Content = "Clipboard is not available in this executor.",
                ContentID = "Clipboard tidak tersedia di executor ini.",
                Type = "Error",
            })
        end
    end

    local playerSection = Tab:CreateSection("Player")
    local playerInfo = playerSection:CreateParagraph({
        Title = LocalPlayer.DisplayName .. " (@" .. LocalPlayer.Name .. ")",
        Content = "Loading player info...",
    })
    playerSection:CreateButtonRow({
        Name = "Player Copy",
        Buttons = {
            { Name = "Username", Callback = function() CopyText(LocalPlayer.Name, "Username") end },
            { Name = "User ID", Callback = function() CopyText(LocalPlayer.UserId, "User ID") end },
            { Name = "Reset", Callback = function()
                local humanoid = Humanoid()
                if humanoid then humanoid.Health = 0 end
            end },
        },
    })
    playerSection:CreateToggle({
        Name = "Sit", Default = false, Flag = "__universalSit",
        Callback = function(value)
            local humanoid = Humanoid()
            if humanoid then humanoid.Sit = value end
        end,
    })
    local antiAfk = false
    playerSection:CreateToggle({
        Name = "Anti AFK", Default = false, Flag = "__universalAntiAfk",
        Description = "Cegah kick idle 20 menit",
        Callback = function(value) antiAfk = value end,
    })
    Connect(LocalPlayer.Idled, function()
        if not antiAfk then return end
        pcall(function()
            local virtualUser = game:GetService("VirtualUser")
            virtualUser:CaptureController()
            virtualUser:ClickButton2(Vector2.new())
        end)
    end)

    local serverSection = Tab:CreateSection("Server")
    local serverInfo = serverSection:CreateParagraph({
        Title = "Server Info",
        Content = "Loading server info...",
    })
    serverSection:CreateButtonRow({
        Name = "Server Copy",
        Buttons = {
            { Name = "Job ID", Callback = function() CopyText(game.JobId, "Job ID") end },
            { Name = "Place ID", Callback = function() CopyText(game.PlaceId, "Place ID") end },
            { Name = "Rejoin", Primary = true, Callback = function()
                if #Players:GetPlayers() <= 1 then
                    LocalPlayer:Kick("\nRejoining...")
                    task.wait(0.4)
                    TeleportService:Teleport(game.PlaceId, LocalPlayer)
                else
                    TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
                end
            end },
        },
    })
    serverSection:CreateButton({
        Name = "Join Job ID",
        Description = "Teleport ke server instance tertentu",
        Callback = function()
            Library:Prompt({
                Title = "Join Job ID",
                Content = "Masukkan Job ID server tujuan.",
                Placeholder = "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx",
                Callback = function(value)
                    if value and value ~= "" then
                        TeleportService:TeleportToPlaceInstance(game.PlaceId, value, LocalPlayer)
                    end
                end,
            })
        end,
    })
    local targetDropdown = serverSection:CreatePlayerDropdown({
        Name = "Target Player", Flag = "__universalTarget",
    })
    serverSection:CreateButtonRow({
        Name = "Target Actions",
        Buttons = {
            { Name = "Spectate", Callback = function()
                local target = targetDropdown:GetPlayer()
                local character = target and target.Character
                local humanoid = character and character:FindFirstChildOfClass("Humanoid")
                if humanoid and workspace.CurrentCamera then
                    workspace.CurrentCamera.CameraSubject = humanoid
                    Library:Notify({ Title = "Spectate", Content = "Spectating " .. target.Name, Type = "Info" })
                else
                    Library:Notify({ Title = "Spectate", Content = "Target tidak ditemukan.", Type = "Warning" })
                end
            end },
            { Name = "Stop", Callback = function()
                local humanoid = Humanoid()
                if humanoid and workspace.CurrentCamera then
                    workspace.CurrentCamera.CameraSubject = humanoid
                end
            end },
            { Name = "Copy Name", Callback = function()
                local target = targetDropdown:GetPlayer()
                if target then CopyText(target.Name, "Target username") end
            end },
        },
    })

    local cameraSection = Tab:CreateSection("Camera")
    local camera = workspace.CurrentCamera
    cameraSection:CreateSlider({
        Name = "Field of View", Min = 30, Max = 120, Increment = 1,
        Default = camera and math.floor(camera.FieldOfView) or 70,
        Flag = "__universalFov",
        Callback = function(value)
            if workspace.CurrentCamera then
                workspace.CurrentCamera.FieldOfView = value
            end
        end,
    })
    cameraSection:CreateDropdown({
        Name = "Camera Mode", Options = { "Classic", "LockFirstPerson" },
        Default = LocalPlayer.CameraMode.Name, Flag = "__universalCameraMode",
        Callback = function(value)
            local ok, mode = pcall(function() return Enum.CameraMode[value] end)
            if ok then LocalPlayer.CameraMode = mode end
        end,
    })
    cameraSection:CreateSlider({
        Name = "Mouse Sensitivity", Min = 10, Max = 300, Increment = 5, Suffix = "%",
        Default = math.floor(UserInputService.MouseDeltaSensitivity * 100),
        Flag = "__universalSensitivity",
        Callback = function(value)
            UserInputService.MouseDeltaSensitivity = value / 100
        end,
    })

    local graphicsSection = Tab:CreateSection("Graphics")
    local gameSettings = nil
    pcall(function()
        gameSettings = UserSettings():GetService("UserGameSettings")
    end)
    local qualityOptions = { "Automatic" }
    for index = 1, 21 do
        table.insert(qualityOptions, string.format("Level%02d", index))
    end
    graphicsSection:CreateDropdown({
        Name = "Graphics Quality", Options = qualityOptions,
        Default = gameSettings and gameSettings.SavedQualityLevel.Name or "Automatic",
        Flag = "__universalQuality",
        Callback = function(value)
            if not gameSettings then return end
            local ok, level = pcall(function() return Enum.SavedQualitySetting[value] end)
            if ok then gameSettings.SavedQualityLevel = level end
        end,
    })
    if type(setfpscap) == "function" then
        graphicsSection:CreateSlider({
            Name = "FPS Cap", Min = 30, Max = 360, Increment = 5,
            Default = 60, Flag = "__universalFpsCap",
            Callback = function(value) pcall(setfpscap, value) end,
        })
    else
        graphicsSection:CreateLabel({ Text = "FPS Cap: executor tidak mendukung setfpscap" })
    end
    local originalLighting = {
        Brightness = Lighting.Brightness,
        Ambient = Lighting.Ambient,
        OutdoorAmbient = Lighting.OutdoorAmbient,
        GlobalShadows = Lighting.GlobalShadows,
        FogStart = Lighting.FogStart,
        FogEnd = Lighting.FogEnd,
        ClockTime = Lighting.ClockTime,
    }
    graphicsSection:CreateSlider({
        Name = "Brightness", Min = 0, Max = 5, Increment = 0.1,
        Default = Lighting.Brightness, Flag = "__universalBrightness",
        Callback = function(value) Lighting.Brightness = value end,
    })
    graphicsSection:CreateSlider({
        Name = "Clock Time", Min = 0, Max = 24, Increment = 0.1,
        Default = Lighting.ClockTime, Flag = "__universalClock",
        Callback = function(value) Lighting.ClockTime = value end,
    })
    graphicsSection:CreateToggle({
        Name = "Global Shadows", Default = Lighting.GlobalShadows, Flag = "__universalShadows",
        Callback = function(value) Lighting.GlobalShadows = value end,
    })
    graphicsSection:CreateToggle({
        Name = "Fullbright", Default = false, Flag = "__universalFullbright",
        Callback = function(value)
            if value then
                Lighting.Brightness = 2
                Lighting.Ambient = C(255, 255, 255)
                Lighting.OutdoorAmbient = C(255, 255, 255)
                Lighting.GlobalShadows = false
            else
                Lighting.Brightness = originalLighting.Brightness
                Lighting.Ambient = originalLighting.Ambient
                Lighting.OutdoorAmbient = originalLighting.OutdoorAmbient
                Lighting.GlobalShadows = originalLighting.GlobalShadows
            end
        end,
    })
    graphicsSection:CreateToggle({
        Name = "Remove Fog", Default = false, Flag = "__universalFog",
        Callback = function(value)
            if value then
                Lighting.FogStart = 100000
                Lighting.FogEnd = 100000
            else
                Lighting.FogStart = originalLighting.FogStart
                Lighting.FogEnd = originalLighting.FogEnd
            end
        end,
    })
    local previousQuality = gameSettings and gameSettings.SavedQualityLevel or nil
    graphicsSection:CreateToggle({
        Name = "Potato Mode", Default = false, Flag = "__universalPotato",
        Description = "Quality terendah + shadows mati",
        Callback = function(value)
            if value then
                if gameSettings then
                    previousQuality = gameSettings.SavedQualityLevel
                    gameSettings.SavedQualityLevel = Enum.SavedQualitySetting.Level01
                end
                Lighting.GlobalShadows = false
            else
                if gameSettings and previousQuality then
                    gameSettings.SavedQualityLevel = previousQuality
                end
                Lighting.GlobalShadows = originalLighting.GlobalShadows
            end
        end,
    })

    local utilitySection = Tab:CreateSection("Utility")
    local statsLabel = utilitySection:CreateLabel({ Text = "FPS: -  •  Ping: -" })
    utilitySection:CreateButtonRow({
        Name = "Utility Copy",
        Buttons = {
            { Name = "Executor", Callback = function()
                local name = "Unknown"
                if type(identifyexecutor) == "function" then
                    local ok, result = pcall(identifyexecutor)
                    if ok and result then name = tostring(result) end
                elseif type(getexecutorname) == "function" then
                    local ok, result = pcall(getexecutorname)
                    if ok and result then name = tostring(result) end
                end
                CopyText(name, "Executor name")
            end },
            { Name = "Device", Callback = function()
                local platform = "Unknown"
                pcall(function() platform = UserInputService:GetPlatform().Name end)
                CopyText(platform .. " • Touch: " .. tostring(UserInputService.TouchEnabled)
                    .. " • Keyboard: " .. tostring(UserInputService.KeyboardEnabled), "Device info")
            end },
            { Name = "Game Link", Callback = function()
                CopyText("https://www.roblox.com/games/" .. tostring(game.PlaceId), "Game link")
            end },
        },
    })

    task.spawn(function()
        while Tab.Frame and Tab.Frame.Parent do
            local humanoid = Humanoid()
            local character = Character()
            local root = character and character:FindFirstChild("HumanoidRootPart")
            local position = root and string.format("%.0f, %.0f, %.0f", root.Position.X, root.Position.Y, root.Position.Z) or "-"
            playerInfo:SetContent(
                "Health: " .. (humanoid and tostring(math.floor(humanoid.Health)) .. "/" .. tostring(math.floor(humanoid.MaxHealth)) or "-")
                .. "  •  WalkSpeed: " .. (humanoid and tostring(math.floor(humanoid.WalkSpeed)) or "-")
                .. "  •  JumpPower: " .. (humanoid and tostring(math.floor(humanoid.JumpPower)) or "-")
                .. "\nPosition: " .. position
                .. "  •  Team: " .. (LocalPlayer.Team and LocalPlayer.Team.Name or "None")
            )
            local age = math.floor(workspace.DistributedGameTime)
            serverInfo:SetContent(
                "Players: " .. tostring(#Players:GetPlayers()) .. "/" .. tostring(Players.MaxPlayers)
                .. "  •  Server age: " .. tostring(math.floor(age / 60)) .. "m " .. tostring(age % 60) .. "s"
                .. "\nPlace ID: " .. tostring(game.PlaceId)
                .. "\nJob ID: " .. tostring(game.JobId ~= "" and game.JobId or "Studio / private")
            )
            local ping = 0
            pcall(function() ping = math.floor(LocalPlayer:GetNetworkPing() * 1000 + 0.5) end)
            statsLabel:SetText("FPS: " .. tostring(currentFPS) .. "  •  Ping: " .. tostring(ping) .. " ms")
            task.wait(2)
        end
    end)
    return Tab
end


-- ============================================================
-- Built-in Language tab (UI Library group, not an example tab)
-- ============================================================
CreateLanguageTab = function(Window, options)
    options = options or {}
    local existingTab = ExistingBuiltInTab(Window, "Language", options)
    if existingTab then return existingTab end
    local Tab = CreateBuiltInTabShell(Window, "Language", options, "Language", "language")

    local languageSection = Tab:CreateSection({ Name = "Language", Column = "Left" })
    local languageDropdown = languageSection:CreateDropdown({
        Name = "Interface Language",
        Description = "Choose the interface language",
        Options = { "Indonesia", "English" },
        Default = Library:GetLanguage(),
        Flag = "__language",
        Callback = function(value)
            Library:SetLanguage(value)
        end,
    })
    languageSection:CreateButtonRow({
        Name = "Language",
        Buttons = {
            { Name = "Indonesia", Callback = function()
                languageDropdown:Set("Indonesia", true, true)
                Library:SetLanguage("Indonesia")
            end },
            { Name = "English", Primary = true, Callback = function()
                languageDropdown:Set("English", true, true)
                Library:SetLanguage("English")
            end },
        },
    })
    languageSection:CreateParagraph({
        Title = "Language",
        Content = "Choose the interface language. UI Library text and script text with a language pair update immediately.",
        ContentID = "Pilih bahasa antarmuka. Teks UI Library dan teks script yang punya pasangan bahasa langsung berubah.",
    })

    table.insert(Library._localizedRefreshers, function()
        if languageDropdown:GetValue() ~= Library:GetLanguage() then
            languageDropdown:Set(Library:GetLanguage(), true, true)
        end
        return Tab.Frame ~= nil and Tab.Frame.Parent ~= nil
    end)

    local exampleSection = Tab:CreateSection({ Name = "Example Tabs", Column = "Full" })
    local masterToggle = nil
    local perTabToggles = {}

    local function AnyExampleVisible()
        for _, key in ipairs(ExampleTabKeys) do
            if IsBuiltInTabVisible(Window, key) then return true end
        end
        return false
    end

    function Tab._syncExampleToggles()
        if masterToggle then
            masterToggle:Set(AnyExampleVisible(), true, true)
        end
        for key, toggle in pairs(perTabToggles) do
            toggle:Set(IsBuiltInTabVisible(Window, key), true, true)
        end
    end

    masterToggle = exampleSection:CreateToggle({
        Name = "Show Example Tabs",
        Description = "Dashboard, Playground, Community, Server, and Universal",
        Default = AnyExampleVisible(),
        Flag = "__showExampleTabs",
        Callback = function(value)
            SetExampleTabsVisible(Window, value)
        end,
    })

    for _, key in ipairs(ExampleTabKeys) do
        local tabKey = key
        perTabToggles[tabKey] = exampleSection:CreateToggle({
            Name = "Show " .. tabKey,
            Default = IsBuiltInTabVisible(Window, tabKey),
            Flag = "__showExample" .. tabKey,
            Callback = function(value)
                SetBuiltInTabVisible(Window, tabKey, value)
                local anyVisible = AnyExampleVisible()
                Library.Settings.ShowExampleTabs = anyVisible
                Library:SaveSettings()
            end,
        })
    end

    exampleSection:CreateParagraph({
        Title = "Example Tabs",
        Content = "Language and Settings stay visible so you can turn examples back on.",
    })

    Tab._syncExampleToggles()
    return Tab
end


-- ============================================================
-- Built-in Server tab (public server browser for current game)
-- ============================================================
CreateServerTab = function(Window, options)
    options = options or {}
    local existingTab = ExistingBuiltInTab(Window, "Server", options)
    if existingTab then
        local shouldLoad = options.AutoLoad == true
            or (options.AutoLoad == nil and not options._BuiltInBatch)
        if shouldLoad and existingTab._EnsureServerLoaded then
            existingTab:_EnsureServerLoaded()
        end
        return existingTab
    end

    local Tab = CreateBuiltInTabShell(Window, "Server", options, "Server", "server")
    local serverGui = GetMainGui()

    local sortOptions = { "Fewest Players", "Most Players", "Lowest Ping", "Highest FPS" }
    local function ValidSort(value)
        for _, name in ipairs(sortOptions) do
            if name == value then return name end
        end
        return "Fewest Players"
    end

    local state = {
        PlaceId = tonumber(options.PlaceId) or game.PlaceId,
        Sort = ValidSort(options.Sort or options.DefaultSort),
        MaxServers = clamp(math.floor(tonumber(options.MaxServers or options.ServersLoaded or options.DisplayLimit) or 100), 25, 300),
        HideFull = options.HideFull ~= false,
        HideCurrent = options.HideCurrent ~= false,
        ConfirmJoin = options.ConfirmJoin == true,
        AutoRefresh = options.AutoRefresh == true,
        RefreshInterval = clamp(math.floor(tonumber(options.RefreshInterval) or 30), 15, 300),
        Search = "",
        Servers = {},
        Rows = {},
        HasMore = false,
        PagesLoaded = 0,
        GameName = nil,
        GameIcon = nil,
        UniverseId = nil,
        Loading = false,
        Loaded = false,
        LoadRequested = false,
        FetchEnabled = options.AutoLoad ~= false,
        Joining = false,
        RequestId = 0,
        AutoToken = 0,
        LastUpdated = nil,
    }
    Window._serverState = state

    local RenderServers, RefreshServers, JoinServer
    local sortDropdown

    local function ShortId(id)
        id = tostring(id or "")
        if #id > 8 then return string.sub(id, 1, 8) end
        return id ~= "" and id or "-"
    end

    local function ServerId(server)
        if type(server) ~= "table" then return "" end
        return tostring(server.id or server.Id or server.jobId or server.JobId or "")
    end

    local function ServerPlaying(server)
        return math.floor(tonumber(server.playing or server.Playing) or 0)
    end

    local function ServerMax(server)
        return math.floor(tonumber(server.maxPlayers or server.MaxPlayers) or Players.MaxPlayers or 0)
    end

    local function ServerPing(server)
        return tonumber(server.ping or server.Ping)
    end

    local function ServerFps(server)
        return tonumber(server.fps or server.FPS or server.Fps)
    end

    local function IsFull(server)
        local maxPlayers = ServerMax(server)
        return maxPlayers > 0 and ServerPlaying(server) >= maxPlayers
    end

    local function IsCurrent(server)
        local id = ServerId(server)
        return id ~= "" and id == game.JobId
    end

    local function FormatPing(server)
        local ping = ServerPing(server)
        if ping then return tostring(math.floor(ping + 0.5)) .. " ms" end
        return "- ms"
    end

    local function FormatFps(server)
        local fps = ServerFps(server)
        if fps then return string.format("%.1f", fps) end
        return "-"
    end

    local function CopyText(text, label)
        if setclipboard then
            pcall(setclipboard, tostring(text))
            Library:Notify({
                Title = "Copied", TitleID = "Disalin",
                Content = label .. " copied to clipboard.",
                ContentID = label .. " disalin ke clipboard.",
                Type = "Success",
            })
        else
            Library:Notify({
                Title = "Clipboard",
                Content = "Clipboard is not available in this executor.",
                ContentID = "Clipboard tidak tersedia di executor ini.",
                Type = "Error",
            })
        end
    end

    local function DecodeJson(raw)
        if type(raw) ~= "string" or raw == "" then return nil end
        local ok, decoded = pcall(function()
            return HttpService:JSONDecode(raw)
        end)
        if ok and type(decoded) == "table" then
            return decoded
        end
        return nil
    end

    local function FetchJsonRaw(url)
        local attempts = {
            function() return game:HttpGet(url) end,
            function() return HttpService:GetAsync(url) end,
        }
        local requestFn = request or http_request or (syn and syn.request)
        if type(requestFn) == "function" then
            table.insert(attempts, function()
                local response = requestFn({ Url = url, Method = "GET" })
                if type(response) == "table" then
                    return response.Body or response.body
                end
                return response
            end)
        end

        local lastError = nil
        for _, attempt in ipairs(attempts) do
            local ok, raw = pcall(attempt)
            if ok then
                local decoded = DecodeJson(raw)
                if decoded then return decoded end
                lastError = raw
            else
                lastError = raw
            end
        end
        return nil, lastError
    end

    local function FetchServersRaw(sortOrder, cursor, excludeFull)
        local url = "https://games.roblox.com/v1/games/" .. tostring(state.PlaceId)
            .. "/servers/Public?sortOrder=" .. tostring(sortOrder or "Asc")
            .. "&limit=100&excludeFullGames=" .. tostring(excludeFull == true)
        if cursor and cursor ~= "" then
            local encoded = cursor
            pcall(function() encoded = HttpService:UrlEncode(cursor) end)
            url = url .. "&cursor=" .. tostring(encoded)
        end
        local decoded, err = FetchJsonRaw(url)
        if decoded and type(decoded.data) == "table" then
            return decoded
        end
        return nil, err
    end

    local function FetchServersBatch(sortOrder, excludeFull, maxServers)
        local servers = {}
        local seen = {}
        local cursor = nil
        local pagesLoaded = 0
        local hasMore = false
        local lastError = nil
        local maxPages = math.ceil(maxServers / 100) + 2
        local seenCursors = {}

        while #servers < maxServers and pagesLoaded < maxPages do
            local data, err = FetchServersRaw(sortOrder, cursor, excludeFull)
            if not data then
                lastError = err
                break
            end
            pagesLoaded = pagesLoaded + 1
            for _, server in ipairs(data.data or {}) do
                local id = ServerId(server)
                if id ~= "" and not seen[id] and #servers < maxServers then
                    seen[id] = true
                    table.insert(servers, server)
                end
            end
            cursor = data.nextPageCursor
            hasMore = cursor ~= nil and cursor ~= ""
            if hasMore then
                if seenCursors[cursor] then
                    hasMore = false
                    break
                end
                seenCursors[cursor] = true
            end
            if not hasMore then break end
        end

        if pagesLoaded == 0 then
            return nil, lastError
        end
        return {
            data = servers,
            hasMore = hasMore,
            pagesLoaded = pagesLoaded,
        }
    end

    local function ErrorText(err)
        local text = tostring(err or "")
        if text:find("429", 1, true) then
            return "Roblox rate limit (429). Wait a moment, then Refresh again.",
                "Kena rate limit Roblox (429). Tunggu sebentar, lalu Refresh lagi."
        end
        if text:find("403", 1, true) then
            return "Roblox rejected the server request (403). Try Refresh again in a moment.",
                "Request server ditolak Roblox (403). Coba Refresh lagi sebentar lagi."
        end
        return "Failed to fetch the server list. The executor/game may block HttpGet to games.roblox.com.",
            "Gagal ambil list server. Executor/game mungkin memblokir HttpGet ke games.roblox.com."
    end

    local currentSection = Tab:CreateSection({ Name = "Current Server", Column = "Full" })
    local function PlaceIconUrl(placeId)
        return "rbxthumb://type=PlaceIcon&id=" .. tostring(placeId) .. "&w=512&h=512"
    end
    local function GameIconUrl(universeId)
        return "rbxthumb://type=GameIcon&id=" .. tostring(universeId) .. "&w=512&h=512"
    end
    state.GameIcon = PlaceIconUrl(state.PlaceId)
    local gameLogo = currentSection:CreateImage({
        Name = "Game Logo",
        Image = state.GameIcon,
        Height = 112,
        ScaleType = Enum.ScaleType.Fit,
        Caption = "Loading game...",
    })
    local currentPara = currentSection:CreateParagraph({
        Title = "Current Server",
        TitleID = "Server yang Lagi Kamu Mainkan",
        Content = "Loading current server...",
        ContentID = "Memuat server saat ini...",
        Height = 72,
    })

    local function UpdateCurrentInfo()
        local pingText = "-"
        pcall(function()
            pingText = tostring(math.floor(LocalPlayer:GetNetworkPing() * 1000 + 0.5))
        end)
        local gameName = state.GameName or LocalizeString("Loading game...")
        currentPara:SetContent(
            gameName
            .. "\nPlayers: " .. tostring(#Players:GetPlayers()) .. "/" .. tostring(Players.MaxPlayers)
            .. "  •  Ping: " .. pingText .. " ms"
            .. "\nPlace ID: " .. tostring(state.PlaceId)
            .. "\nJob ID: " .. tostring(game.JobId ~= "" and game.JobId or "Studio / private"),
            gameName
            .. "\nPemain: " .. tostring(#Players:GetPlayers()) .. "/" .. tostring(Players.MaxPlayers)
            .. "  •  Ping: " .. pingText .. " ms"
            .. "\nPlace ID: " .. tostring(state.PlaceId)
            .. "\nJob ID: " .. tostring(game.JobId ~= "" and game.JobId or "Studio / private")
        )
    end

    local function LoadGameInfo()
        task.spawn(function()
            local universeId = nil
            local gameName = nil

            local okInfo, info = pcall(function()
                return MarketplaceService:GetProductInfo(state.PlaceId, Enum.InfoType.Asset)
            end)
            if okInfo and type(info) == "table" and info.Name and info.Name ~= "" then
                gameName = tostring(info.Name)
            end

            local universeData = FetchJsonRaw(
                "https://apis.roblox.com/universes/v1/places/"
                .. tostring(state.PlaceId) .. "/universe"
            )
            if universeData and universeData.universeId then
                universeId = tonumber(universeData.universeId)
            end

            if universeId then
                local gamesData = FetchJsonRaw(
                    "https://games.roblox.com/v1/games?universeIds="
                    .. tostring(universeId)
                )
                local gameInfo = gamesData and type(gamesData.data) == "table"
                    and gamesData.data[1] or nil
                if gameInfo and gameInfo.name and gameInfo.name ~= "" then
                    gameName = tostring(gameInfo.name)
                end
            end

            state.UniverseId = universeId
            state.GameName = gameName or ("Place " .. tostring(state.PlaceId))
            state.GameIcon = universeId and GameIconUrl(universeId)
                or PlaceIconUrl(state.PlaceId)
            gameLogo:Set(state.GameIcon, true, true)
            gameLogo:SetCaption(state.GameName, state.GameName)
            UpdateCurrentInfo()
            if state.Loaded and RenderServers then RenderServers() end
        end)
    end

    currentSection:CreateButtonRow({
        Name = "Current Server Actions",
        Buttons = {
            { Name = "Rejoin", Primary = true, Callback = function()
                task.spawn(function()
                    if #Players:GetPlayers() <= 1 then
                        LocalPlayer:Kick("\nRejoining...")
                        task.wait(0.4)
                        TeleportService:Teleport(state.PlaceId, LocalPlayer)
                    elseif game.JobId ~= "" then
                        TeleportService:TeleportToPlaceInstance(state.PlaceId, game.JobId, LocalPlayer)
                    else
                        TeleportService:Teleport(state.PlaceId, LocalPlayer)
                    end
                end)
            end },
            { Name = "Copy Job ID", Callback = function() CopyText(game.JobId, "Job ID") end },
            { Name = "Join Job ID", Callback = function()
                Library:Prompt({
                    Title = "Join Job ID",
                    Content = "Enter the Job ID of a server in this game.",
                    ContentID = "Masukkan Job ID server tujuan di game ini.",
                    Placeholder = "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx",
                    Callback = function(value)
                        if value and value ~= "" then
                            JoinServer({ id = value, playing = 0, maxPlayers = Players.MaxPlayers })
                        end
                    end,
                })
            end },
        },
    })

    local controlsSection = Tab:CreateSection({ Name = "Browser Controls", Column = "Left" })
    sortDropdown = controlsSection:CreateDropdown({
        Name = "Sort By",
        Options = sortOptions,
        Default = state.Sort,
        Flag = "__serverSort",
        Callback = function(value)
            state.Sort = ValidSort(value)
            if RefreshServers then RefreshServers(true) end
        end,
    })
    local maxServersToken = 0
    controlsSection:CreateSlider({
        Name = "Servers Loaded",
        Min = 25, Max = 300, Increment = 25,
        Default = state.MaxServers,
        Flag = "__serverMaxServers",
        Callback = function(value)
            state.MaxServers = math.floor(value)
            maxServersToken = maxServersToken + 1
            local token = maxServersToken
            task.delay(0.45, function()
                if token ~= maxServersToken then return end
                if state.MaxServers > #state.Servers and state.HasMore
                    and (state.Loaded or state.LoadRequested) and RefreshServers then
                    RefreshServers(true)
                elseif RenderServers then
                    RenderServers()
                end
            end)
        end,
    })
    controlsSection:CreateToggle({
        Name = "Hide Full Servers",
        Default = state.HideFull,
        Flag = "__serverHideFull",
        Callback = function(value)
            state.HideFull = value == true
            if RefreshServers then RefreshServers(true) end
        end,
    })
    controlsSection:CreateToggle({
        Name = "Hide Current Server",
        Default = state.HideCurrent,
        Flag = "__serverHideCurrent",
        Callback = function(value)
            state.HideCurrent = value == true
            if RenderServers then RenderServers() end
        end,
    })
    controlsSection:CreateInput({
        Name = "Search Job ID",
        Placeholder = "Potongan Job ID...",
        Live = true,
        Flag = "__serverSearch",
        Callback = function(value)
            state.Search = string.lower(tostring(value or ""))
            if RenderServers then RenderServers() end
        end,
    })

    local quickSection = Tab:CreateSection({ Name = "Quick Join", Column = "Right" })

    local function SetSortAndRefresh(sortName)
        if state.Sort == sortName then
            RefreshServers(true)
        elseif sortDropdown then
            sortDropdown:Set(sortName)
        end
    end

    local function FilteredServers()
        local list = {}
        for _, server in ipairs(state.Servers) do
            local id = ServerId(server)
            local matchesSearch = state.Search == ""
                or string.lower(id):find(state.Search, 1, true) ~= nil
            if id ~= "" and matchesSearch
                and (not state.HideCurrent or not IsCurrent(server))
                and (not state.HideFull or not IsFull(server)) then
                table.insert(list, server)
            end
        end
        table.sort(list, function(a, b)
            local playingA, playingB = ServerPlaying(a), ServerPlaying(b)
            local pingA, pingB = ServerPing(a) or 999999, ServerPing(b) or 999999
            local fpsA, fpsB = ServerFps(a) or 0, ServerFps(b) or 0
            if state.Sort == "Most Players" then
                if playingA ~= playingB then return playingA > playingB end
            elseif state.Sort == "Lowest Ping" then
                if pingA ~= pingB then return pingA < pingB end
            elseif state.Sort == "Highest FPS" then
                if fpsA ~= fpsB then return fpsA > fpsB end
            else
                if playingA ~= playingB then return playingA < playingB end
            end
            if pingA ~= pingB then return pingA < pingB end
            return playingA < playingB
        end)
        return list
    end

    local function PickCandidate(list, mode)
        local candidates = {}
        for _, server in ipairs(list or {}) do
            if ServerId(server) ~= "" and not IsCurrent(server) and not IsFull(server) then
                table.insert(candidates, server)
            end
        end
        if #candidates == 0 then return nil end
        if mode == "Random" then
            return candidates[math.random(1, #candidates)]
        end
        table.sort(candidates, function(a, b)
            if mode == "Lowest Ping" then
                return (ServerPing(a) or 999999) < (ServerPing(b) or 999999)
            elseif mode == "Most Players" then
                return ServerPlaying(a) > ServerPlaying(b)
            end
            return ServerPlaying(a) < ServerPlaying(b)
        end)
        return candidates[1]
    end

    local function FetchAndJoin(mode)
        if state.Joining then return end
        if mode == "Random" and #state.Servers > 0 then
            local picked = PickCandidate(FilteredServers(), mode)
            if picked then
                JoinServer(picked)
                return
            end
        end
        state.Joining = true
        Library:Notify({
            Title = "Server",
            Content = "Finding a " .. string.lower(mode) .. " server...",
            ContentID = "Mencari server " .. string.lower(mode) .. "...",
            Type = "Info",
        })
        task.spawn(function()
            local sortOrder = mode == "Most Players" and "Desc" or "Asc"
            local data, err = FetchServersRaw(sortOrder, nil, true)
            state.Joining = false
            if not data then
                local errorEnglish, errorIndonesian = ErrorText(err)
                Library:Notify({
                    Title = "Server",
                    Content = errorEnglish, ContentID = errorIndonesian,
                    Type = "Error",
                })
                return
            end
            local picked = PickCandidate(data.data, mode)
            if not picked then
                Library:Notify({
                    Title = "Server",
                    Content = "No public server can be joined right now.",
                    ContentID = "Tidak ada public server yang bisa di-join saat ini.",
                    Type = "Warning",
                })
                return
            end
            JoinServer(picked)
        end)
    end

    quickSection:CreateButtonRow({
        Name = "Server Sort Shortcuts",
        Buttons = {
            { Name = "Refresh", Primary = true, Callback = function() RefreshServers(true) end },
            { Name = "Fewest", Callback = function() SetSortAndRefresh("Fewest Players") end },
            { Name = "Most", Callback = function() SetSortAndRefresh("Most Players") end },
        },
    })
    quickSection:CreateButton({
        Name = "Join Fewest Server",
        Description = "Join the emptiest public server",
        DescriptionID = "Masuk server public paling sepi",
        Callback = function() FetchAndJoin("Fewest Players") end,
    })
    quickSection:CreateButton({
        Name = "Join Lowest Ping",
        Description = "Lowest ping from the emptiest servers",
        DescriptionID = "Ping terendah dari server tersepi",
        Callback = function() FetchAndJoin("Lowest Ping") end,
    })
    quickSection:CreateButton({
        Name = "Join Random Server",
        Description = "Pick randomly from the server list",
        DescriptionID = "Pilih acak dari list server",
        Callback = function() FetchAndJoin("Random") end,
    })
    quickSection:CreateToggle({
        Name = "Confirm Before Join",
        Default = state.ConfirmJoin,
        Flag = "__serverConfirmJoin",
        Callback = function(value) state.ConfirmJoin = value == true end,
    })

    local function StartAutoRefresh()
        state.AutoToken = state.AutoToken + 1
        if not state.AutoRefresh then return end
        local token = state.AutoToken
        task.spawn(function()
            while state.AutoRefresh and token == state.AutoToken
                and serverGui and serverGui.Parent and Window._serverTab == Tab do
                task.wait(state.RefreshInterval)
                if state.AutoRefresh and token == state.AutoToken
                    and (state.Loaded or state.LoadRequested)
                    and serverGui and serverGui.Parent and Window._serverTab == Tab then
                    RefreshServers(false, true)
                end
            end
        end)
    end

    quickSection:CreateToggle({
        Name = "Auto Refresh",
        Description = "Refresh the list every " .. tostring(state.RefreshInterval) .. " seconds",
        DescriptionID = "Refresh list tiap " .. tostring(state.RefreshInterval) .. " detik",
        Default = state.AutoRefresh,
        Flag = "__serverAutoRefresh",
        Callback = function(value)
            state.AutoRefresh = value == true
            StartAutoRefresh()
        end,
    })

    local listSection = Tab:CreateSection({ Name = "Public Servers", Column = "Full" })
    local statusPara = listSection:CreateParagraph({
        Title = "Server List",
        Content = "Not loaded yet. Click Refresh to fetch this game's public servers.",
        ContentID = "Belum dimuat. Klik Refresh untuk ambil public server game ini.",
        Height = 52,
    })

    local function ClearRows()
        for _, row in ipairs(state.Rows) do
            pcall(function() row:Destroy() end)
        end
        state.Rows = {}
    end

    local function AddRowLabel(text, textID)
        local row = listSection:CreateLabel({ Text = text, TextID = textID })
        table.insert(state.Rows, row)
        return row
    end

    JoinServer = function(server)
        local id = ServerId(server)
        if id == "" then
            Library:Notify({
                Title = "Server",
                Content = "Invalid server Job ID.",
                ContentID = "Job ID server tidak valid.",
                Type = "Error",
            })
            return false
        end
        if id == game.JobId then
            Library:Notify({
                Title = "Server",
                Content = "You are already in this server.",
                ContentID = "Kamu sudah ada di server ini.",
                Type = "Info",
            })
            return false
        end
        if IsFull(server) then
            Library:Notify({
                Title = "Server",
                Content = "This server is already full.",
                ContentID = "Server ini sudah full.",
                Type = "Warning",
            })
            return false
        end
        local function DoJoin()
            Library:Notify({
                Title = "Server",
                Content = "Joining server " .. ShortId(id) .. " (" .. tostring(ServerPlaying(server))
                    .. "/" .. tostring(ServerMax(server)) .. " players)...",
                ContentID = "Gabung server " .. ShortId(id) .. " (" .. tostring(ServerPlaying(server))
                    .. "/" .. tostring(ServerMax(server)) .. " pemain)...",
                Type = "Info",
            })
            local ok, err = pcall(function()
                TeleportService:TeleportToPlaceInstance(state.PlaceId, id, LocalPlayer)
            end)
            if not ok then
                Library:Notify({
                    Title = "Server",
                    Content = "Failed to join server: " .. tostring(err),
                    ContentID = "Gagal join server: " .. tostring(err),
                    Type = "Error",
                })
            end
            return ok
        end
        if state.ConfirmJoin then
            Library:Dialog({
                Title = "Join Server",
                Content = "Join server " .. ShortId(id) .. "?\n"
                    .. tostring(ServerPlaying(server)) .. "/" .. tostring(ServerMax(server))
                    .. " players  •  " .. FormatPing(server) .. "  •  FPS " .. FormatFps(server),
                ContentID = "Gabung server " .. ShortId(id) .. "?\n"
                    .. tostring(ServerPlaying(server)) .. "/" .. tostring(ServerMax(server))
                    .. " pemain  •  " .. FormatPing(server) .. "  •  FPS " .. FormatFps(server),
                ConfirmText = "Join",
                Callback = function(confirmed)
                    if confirmed then DoJoin() end
                end,
            })
            return true
        end
        return DoJoin()
    end

    RenderServers = function()
        if state.Loading then return end
        ClearRows()
        local filtered = FilteredServers()
        local updated = state.LastUpdated and os.date("%H:%M:%S", state.LastUpdated) or "-"
        local gameName = state.GameName or LocalizeString("Loading game...")
        statusPara:SetContent(
            gameName
            .. "  •  Showing " .. tostring(#filtered) .. " of "
            .. tostring(#state.Servers) .. " loaded server(s)"
            .. "  •  " .. state.Sort
            .. "  •  Updated " .. updated
            .. (state.HasMore and "  •  More available, raise Servers Loaded" or ""),
            gameName
            .. "  •  Menampilkan " .. tostring(#filtered) .. " dari "
            .. tostring(#state.Servers) .. " server yang dimuat"
            .. "  •  " .. LocalizeString(state.Sort)
            .. "  •  Diperbarui " .. updated
            .. (state.HasMore and "  •  Masih ada lagi, naikkan Servers Loaded" or "")
        )
        if #filtered == 0 then
            AddRowLabel(
                "No matching servers. Try Refresh or loosen the filter.",
                "Tidak ada server yang cocok. Coba Refresh atau longgarkan filter."
            )
            Tab:_QueueLayout(0.2)
            return
        end
        for index, server in ipairs(filtered) do
            local id = ServerId(server)
            local tagEnglish = IsCurrent(server) and "CURRENT SERVER"
                or IsFull(server) and "FULL"
                or "Click to join"
            local tagIndonesian = IsCurrent(server) and "SERVER SAAT INI"
                or IsFull(server) and "FULL"
                or "Klik untuk join"
            local row = listSection:CreateButton({
                Name = "#" .. tostring(index)
                    .. "  •  " .. tostring(ServerPlaying(server)) .. "/" .. tostring(ServerMax(server))
                    .. " Players  •  " .. FormatPing(server),
                NameID = "#" .. tostring(index)
                    .. "  •  " .. tostring(ServerPlaying(server)) .. "/" .. tostring(ServerMax(server))
                    .. " Pemain  •  " .. FormatPing(server),
                Description = "FPS " .. FormatFps(server)
                    .. "  •  Job " .. ShortId(id)
                    .. "  •  " .. tagEnglish,
                DescriptionID = "FPS " .. FormatFps(server)
                    .. "  •  Job " .. ShortId(id)
                    .. "  •  " .. tagIndonesian,
                Icon = state.GameIcon,
                Callback = function() JoinServer(server) end,
            })
            table.insert(state.Rows, row)
        end
        Tab:_QueueLayout(0.2)
    end

    RefreshServers = function(resetPage, silentError)
        if not state.FetchEnabled then return false end
        state.LoadRequested = true
        state.Loading = true
        state.RequestId = state.RequestId + 1
        local requestId = state.RequestId
        ClearRows()
        AddRowLabel("Loading public servers...", "Memuat public server...")
        statusPara:SetContent(
            "Loading public servers for Place ID " .. tostring(state.PlaceId) .. "...",
            "Memuat public server untuk Place ID " .. tostring(state.PlaceId) .. "..."
        )
        UpdateCurrentInfo()
        Tab:_QueueLayout(0.2)

        task.spawn(function()
            local sortOrder = state.Sort == "Most Players" and "Desc" or "Asc"
            local data, err = FetchServersBatch(sortOrder, state.HideFull, state.MaxServers)
            if requestId ~= state.RequestId then return end
            state.Loading = false
            if not data then
                state.Loaded = false
                state.LoadRequested = false
                ClearRows()
                AddRowLabel(
                    "Failed to load servers. Click Refresh to try again.",
                    "Gagal load server. Klik Refresh untuk coba lagi."
                )
                local errorEnglish, errorIndonesian = ErrorText(err)
                statusPara:SetContent(errorEnglish, errorIndonesian)
                if not silentError then
                    Library:Notify({
                        Title = "Server",
                        Content = errorEnglish, ContentID = errorIndonesian,
                        Type = "Error",
                    })
                end
                Tab:_QueueLayout(0.2)
                return
            end
            state.Servers = data.data or {}
            state.Loaded = true
            state.LoadRequested = true
            state.HasMore = data.hasMore == true
            state.PagesLoaded = data.pagesLoaded or 0
            state.LastUpdated = os.time()
            UpdateCurrentInfo()
            RenderServers()
        end)
        return true
    end

    function Tab:_EnsureServerLoaded()
        if state.Loaded or state.Loading or state.LoadRequested then return false end
        state.FetchEnabled = true
        state.LoadRequested = true
        RefreshServers(true)
        return true
    end
    function Tab:RefreshServers()
        state.FetchEnabled = true
        RefreshServers(true)
    end
    function Tab:JoinServer(server)
        return JoinServer(server)
    end
    function Tab:GetServers()
        return state.Servers
    end
    function Tab:GetGameInfo()
        return {
            Name = state.GameName,
            Icon = state.GameIcon,
            PlaceId = state.PlaceId,
            UniverseId = state.UniverseId,
        }
    end
    function Tab:JoinFewestServer()
        FetchAndJoin("Fewest Players")
    end
    function Tab:JoinLowestPingServer()
        FetchAndJoin("Lowest Ping")
    end
    function Tab:JoinRandomServer()
        FetchAndJoin("Random")
    end
    Tab.ServerState = state

    UpdateCurrentInfo()
    LoadGameInfo()
    task.spawn(function()
        while serverGui and serverGui.Parent and Window._serverTab == Tab do
            task.wait(5)
            if serverGui and serverGui.Parent and Window._serverTab == Tab then
                UpdateCurrentInfo()
            end
        end
    end)
    if state.AutoRefresh then StartAutoRefresh() end
    if options.AutoLoad ~= false then
        state.LoadRequested = true
        task.defer(function() RefreshServers(true) end)
    end
    return Tab
end


-- ============================================================
-- Built-in main pages: Dashboard, Playground, Community
-- ============================================================

local function PageOptions(options)
    return type(options) == "table" and options or {}
end

local function PageText(value, fallback)
    if value == nil or value == "" then return fallback end
    return tostring(value)
end

local function PageArray(value, fallback)
    if type(value) == "table" and #value > 0 then return value end
    return fallback
end

local function CopyPageText(text, label)
    if setclipboard then
        pcall(setclipboard, tostring(text))
        Library:Notify({
            Title = "Copied",
            Content = tostring(label or "Text") .. " copied to clipboard.",
            Type = "Success",
        })
        return true
    end
    Library:Notify({
        Title = "Clipboard",
        Content = "Clipboard tidak tersedia di executor ini.",
        Type = "Error",
    })
    return false
end

local function NavigateToPage(Window, name)
    local tab = Window:GetTab(name)
    if not tab and IsBuiltInDisabled(Window, name) then
        Library:Notify({
            Title = "Navigation",
            Content = "Halaman " .. tostring(name) .. " dinonaktifkan lewat BuiltInTabs.",
            Type = "Warning",
        })
        return nil
    end
    if not tab then
        if name == "Dashboard" then
            tab = CreateDashboardTab(Window)
        elseif name == "Playground" then
            tab = CreatePlaygroundTab(Window)
        elseif name == "Community" then
            tab = CreateCommunityTab(Window)
        elseif name == "Server" then
            tab = CreateServerTab(Window)
        elseif name == "Universal" then
            tab = CreateUniversalTab(Window)
        elseif name == "Language" then
            tab = CreateLanguageTab(Window)
        elseif name == "Settings" then
            tab = CreateSettingsTab(Window)
        end
    end
    if tab then
        Window:SelectTabByName(tab)
        return tab
    end
    Library:Notify({
        Title = "Navigation",
        Content = "Halaman " .. tostring(name) .. " belum dibuat.",
        Type = "Warning",
    })
    return nil
end

CreateDashboardTab = function(Window, options)
    options = PageOptions(options)
    local existingTab = ExistingBuiltInTab(Window, "Dashboard", options)
    if existingTab then return existingTab end

    local Tab = CreateBuiltInTabShell(Window, "Dashboard", options, "Dashboard", "dashboard")

    local displayName = PageText(options.DisplayName, LocalPlayer.DisplayName or LocalPlayer.Name)
    local welcomeTitle = PageText(options.WelcomeTitle, "Selamat datang, " .. displayName)
    local welcomeContent = PageText(options.WelcomeContent,
        "LouisHub UI adalah library antarmuka premium untuk Roblox dengan glass material, "
        .. "gradient animation, config profiles, server browser, dan component playground. "
        .. "Mulai dari shortcut di bawah atau jelajahi fitur unggulan versi ini.")
    local updateTitle = PageText(options.UpdateTitle, "Update Terbaru v" .. Library.Version)
    local updateContent = PageText(options.UpdateContent,
        "Dashboard, Playground, Community, Server, Universal, Language, dan Settings sekarang otomatis dibuat "
        .. "di grup UI Library paling bawah. Tab script kamu tetap di atas dan tab pertamamu langsung jadi fokus.")
    local changelog = PageArray(options.Changelog, {
        {
            Version = "v3.7.0",
            Title = "Auto UI Library",
            Summary = "Enam tab bawaan otomatis di grup paling bawah",
            Content = "CreateWindow sekarang otomatis membuat Dashboard, Playground, Community, Server, Universal, "
                .. "dan Settings di grup UI Library. Gunakan BuiltInTabs = false untuk mematikan semuanya, "
                .. "atau tabel seperti { Playground = false } untuk mematikan sebagian. Server baru fetch saat pertama dibuka.",
        },
        {
            Version = "v3.6.0",
            Title = "Polish dan Stabilitas",
            Summary = "Perbaikan layout, config, dan komponen",
            Content = "Penyempurnaan tampilan, layout responsif, config profile, pencarian, dan stabilitas komponen interaktif.",
        },
        {
            Version = "v3.5.0",
            Title = "Main Pages",
            Summary = "Dashboard, Playground, dan Community",
            Content = "Dashboard informatif, Playground interaktif dengan katalog dan copy code, "
                .. "serta Community untuk pengumuman, kontributor, panduan, FAQ, dan tautan sosial.",
        },
        {
            Version = "v3.4.0",
            Title = "Server Browser",
            Summary = "Public server list dan quick join",
            Content = "Tab Server untuk melihat public server game saat ini, sort fewest/most/ping/FPS, "
                .. "pagination, filter, quick join, dan klik row untuk join.",
        },
        {
            Version = "v3.3.0",
            Title = "Polish dan Stabilitas",
            Summary = "Layout, config, search, dan gradient",
            Content = "Perbaikan dropdown, config, search, layout responsif, gradient, dan komponen interaktif.",
        },
    })
    local features = PageArray(options.Features, {
        { Name = "Component Playground", Description = "Coba komponen, ubah properti, lalu salin kodenya", Target = "Playground" },
        { Name = "Server Browser", Description = "Cari server sepi, ramai, atau ping rendah", Target = "Server" },
        { Name = "Config Profiles", Description = "Save, load, export, import, dan autoload config", Target = "Settings" },
        { Name = "Community Hub", Description = "Pengumuman, kontributor, panduan, dan FAQ", Target = "Community" },
        { Name = "Universal Utilities", Description = "Movement, camera, graphics, dan utility tools", Target = "Universal" },
    })
    local shortcuts = PageArray(options.Shortcuts, {
        "Playground", "Community", "Server", "Universal", "Settings",
    })
    local stats = PageArray(options.Stats, {
        { Title = "VERSION", Value = Library.Version, Sub = "LouisHub UI" },
        { Title = "THEMES", Value = tostring(#Library:GetThemes()), Sub = "built-in themes" },
        { Title = "PAGES", Value = "6", Sub = "UI Library tabs" },
        { Title = "STATUS", Value = "Stable", Sub = Library.Settings.Material .. " material" },
    })

    local hero = Tab:CreateSection({ Name = "Overview", Column = "Full" })
    hero:CreateParagraph({
        Title = welcomeTitle,
        Content = welcomeContent,
        Height = 76,
    })
    hero:CreateStatTiles({ Name = "Library Statistics", Tiles = stats, Height = 82 })

    local updateSection = Tab:CreateSection({ Name = "Latest Update", Column = "Left" })
    updateSection:CreateParagraph({
        Title = updateTitle,
        Content = updateContent,
        Height = 88,
    })
    updateSection:CreateProgressBar({
        Name = "Release Readiness",
        Default = tonumber(options.ReleaseProgress) or 96,
        Max = 100,
    })
    updateSection:CreateButtonRow({
        Name = "Update Actions",
        Buttons = {
            { Name = "Open Playground", Primary = true, Callback = function() NavigateToPage(Window, "Playground") end },
            { Name = "Community", Callback = function() NavigateToPage(Window, "Community") end },
        },
    })

    local navigation = Tab:CreateSection({ Name = "Quick Navigation", Column = "Right" })
    for _, shortcut in ipairs(shortcuts) do
        local target = type(shortcut) == "table" and (shortcut.Target or shortcut.Name) or shortcut
        local label = type(shortcut) == "table" and (shortcut.Name or target) or shortcut
        local description = type(shortcut) == "table" and shortcut.Description or ("Buka halaman " .. tostring(target))
        navigation:CreateButton({
            Name = tostring(label),
            Description = tostring(description),
            Callback = function() NavigateToPage(Window, tostring(target)) end,
        })
    end

    local featureSection = Tab:CreateSection({ Name = "Featured Features", Column = "Left" })
    for _, feature in ipairs(features) do
        local item = type(feature) == "table" and feature or { Name = tostring(feature) }
        featureSection:CreateButton({
            Name = PageText(item.Name, "Feature"),
            Description = PageText(item.Description, "Fitur unggulan LouisHub UI"),
            Callback = function()
                if item.Target then
                    NavigateToPage(Window, tostring(item.Target))
                else
                    Library:Dialog({
                        Title = PageText(item.Name, "Feature"),
                        Content = PageText(item.Description, "Fitur unggulan LouisHub UI."),
                    })
                end
            end,
        })
    end

    local changelogSection = Tab:CreateSection({ Name = "Changelog", Column = "Right" })
    for _, entry in ipairs(changelog) do
        local item = type(entry) == "table" and entry or { Version = tostring(entry) }
        local version = PageText(item.Version, "Update")
        local title = PageText(item.Title, "Pembaruan")
        local content = PageText(item.Content or item.Description, "Tidak ada detail changelog.")
        changelogSection:CreateButton({
            Name = version .. "  •  " .. title,
            Description = PageText(item.Summary, content),
            Callback = function()
                Library:Dialog({
                    Title = version .. " - " .. title,
                    Content = content,
                })
            end,
        })
    end

    local infoSection = Tab:CreateSection({ Name = "Library Information", Column = "Left" })
    local infoPara = infoSection:CreateParagraph({
        Title = "LouisHub UI v" .. Library.Version,
        Content = "Loading library information...",
        Height = 88,
    })
    local sessionSection = Tab:CreateSection({ Name = "Current Session", Column = "Right" })
    local sessionPara = sessionSection:CreateParagraph({
        Title = "Session",
        Content = "Loading session information...",
        Height = 88,
    })

    local function RefreshDashboard()
        infoPara:SetContent(
            "Version: " .. Library.Version
            .. "\nTheme: " .. Library.CurrentThemeName
            .. "  •  Material: " .. tostring(Library.Settings.Material)
            .. "\nAnimation: " .. tostring(Library.Settings.AnimationStyle)
            .. "  •  Gradient: " .. tostring(Library.Settings.GradientPalette)
            .. "\nLanguage: " .. tostring(Library.Settings.Language)
            .. "  •  Columns: " .. tostring(Window.Columns or Library.Settings.Columns)
        )
        local pingText = "-"
        pcall(function()
            pingText = tostring(math.floor(LocalPlayer:GetNetworkPing() * 1000 + 0.5))
        end)
        sessionPara:SetContent(
            "Player: " .. tostring(LocalPlayer.DisplayName or LocalPlayer.Name)
            .. " (@" .. tostring(LocalPlayer.Name) .. ")"
            .. "\nPlayers: " .. tostring(#Players:GetPlayers()) .. "/" .. tostring(Players.MaxPlayers)
            .. "  •  Ping: " .. pingText .. " ms"
            .. "\nPlace ID: " .. tostring(game.PlaceId)
            .. "\nJob ID: " .. tostring(game.JobId ~= "" and game.JobId or "Studio / private")
        )
    end

    infoSection:CreateButtonRow({
        Name = "Library Actions",
        Buttons = {
            { Name = "Copy Version", Callback = function() CopyPageText(Library.Version, "Version") end },
            { Name = "Copy Example", Primary = true, Callback = function()
                CopyPageText("-- Built-in tabs otomatis ada di grup UI Library\nlocal Main = Window:TabGroup(\"Main\")\nlocal Home = Main:Tab(\"Home\", \"home\")", "Example code")
            end },
            { Name = "Settings", Callback = function() NavigateToPage(Window, "Settings") end },
        },
    })
    sessionSection:CreateButtonRow({
        Name = "Session Actions",
        Buttons = {
            { Name = "Refresh", Primary = true, Callback = RefreshDashboard },
            { Name = "Server", Callback = function() NavigateToPage(Window, "Server") end },
            { Name = "Universal", Callback = function() NavigateToPage(Window, "Universal") end },
        },
    })

    function Tab:RefreshDashboard()
        RefreshDashboard()
    end
    RefreshDashboard()
    return Tab
end

CreatePlaygroundTab = function(Window, options)
    options = PageOptions(options)
    local existingTab = ExistingBuiltInTab(Window, "Playground", options)
    if existingTab then return existingTab end

    local Tab = CreateBuiltInTabShell(Window, "Playground", options, "Playground", "playground")

    local definitions = {
        { Id = "Button", Name = "Button", Category = "Actions", PreviewName = "Launch Action", Description = "Trigger callback dari satu klik" },
        { Id = "Toggle", Name = "Toggle", Category = "Controls", PreviewName = "Enable Feature", Description = "Switch boolean dengan animasi" },
        { Id = "Slider", Name = "Slider", Category = "Controls", PreviewName = "Intensity", Description = "Nilai numerik dengan drag dan pill" },
        { Id = "Dropdown", Name = "Dropdown", Category = "Controls", PreviewName = "Target Mode", Description = "Pilihan searchable dengan animasi" },
        { Id = "Input", Name = "Input", Category = "Controls", PreviewName = "Profile Name", Description = "Text input dengan live callback" },
        { Id = "Tabs", Name = "Tabs", Category = "Navigation", PreviewName = "Preview Tabs", Description = "Navigasi tab dan panel konten" },
        { Id = "Notification", Name = "Notification", Category = "Feedback", PreviewName = "Send Notification", Description = "Toast success, info, warning, error" },
        { Id = "ColorPicker", Name = "Color Picker", Category = "Design", PreviewName = "Accent Preview", Description = "Pilih warna aksen secara langsung" },
        { Id = "Keybind", Name = "Keybind", Category = "Controls", PreviewName = "Preview Key", Description = "Bind keyboard toggle atau hold" },
        { Id = "ProgressBar", Name = "Progress Bar", Category = "Feedback", PreviewName = "Render Progress", Description = "Progress animasi dengan persen" },
        { Id = "StatTiles", Name = "Stat Tiles", Category = "Display", PreviewName = "Preview Stats", Description = "Kartu statistik ringkas" },
    }
    local definitionById = {}
    local categories = { "All" }
    local seenCategory = { All = true }
    for _, definition in ipairs(definitions) do
        definitionById[definition.Id] = definition
        if not seenCategory[definition.Category] then
            seenCategory[definition.Category] = true
            table.insert(categories, definition.Category)
        end
    end

    local state = {
        Selected = definitionById[options.DefaultComponent] and options.DefaultComponent or "Toggle",
        Category = "All",
        Search = "",
        PreviewName = "Enable Feature",
        Disabled = false,
        CatalogRows = {},
        CatalogButtons = {},
        PreviewGroups = {},
        PreviewMain = {},
        Definitions = definitions,
    }
    Window._playgroundState = state
    Tab.PlaygroundState = state

    local SelectComponent, RebuildCatalog, RefreshCode
    local selectedInfo, codePara, eventPara, catalogStatus, heroStats
    local nameInput, disabledToggle

    local function EscapeCodeText(text)
        return tostring(text or ""):gsub("\\", "\\\\"):gsub('"', '\\"')
    end

    local function LogEvent(text)
        if eventPara then
            eventPara:SetContent(os.date("%H:%M:%S") .. "  •  " .. tostring(text))
        end
    end

    local function CodeFor(definition)
        local name = EscapeCodeText(state.PreviewName ~= "" and state.PreviewName or definition.PreviewName)
        if definition.Id == "Button" then
            return 'Section:CreateButton({\n    Name = "' .. name .. '",\n    Description = "Klik untuk menjalankan aksi",\n    Callback = function()\n        print("Button clicked")\n    end,\n})'
        elseif definition.Id == "Toggle" then
            return 'Section:CreateToggle({\n    Name = "' .. name .. '",\n    Default = true,\n    Flag = "FeatureEnabled",\n    Callback = function(value)\n        print("Enabled:", value)\n    end,\n})'
        elseif definition.Id == "Slider" then
            return 'Section:CreateSlider({\n    Name = "' .. name .. '",\n    Min = 0, Max = 100,\n    Default = 65, Increment = 1,\n    Suffix = "%", Flag = "Intensity",\n    Callback = function(value)\n        print("Intensity:", value)\n    end,\n})'
        elseif definition.Id == "Dropdown" then
            return 'Section:CreateDropdown({\n    Name = "' .. name .. '",\n    Options = { "Balanced", "Performance", "Quality" },\n    Default = "Balanced",\n    Flag = "TargetMode",\n    Callback = function(value)\n        print("Mode:", value)\n    end,\n})'
        elseif definition.Id == "Input" then
            return 'Section:CreateInput({\n    Name = "' .. name .. '",\n    Placeholder = "Type here...",\n    Live = true,\n    Flag = "ProfileName",\n    Callback = function(value)\n        print("Input:", value)\n    end,\n})'
        elseif definition.Id == "Tabs" then
            return 'local MainGroup = Window:TabGroup("Main")\nlocal Home = MainGroup:Tab("Home", "home")\nlocal Settings = MainGroup:Tab("Settings", "settings")\n\nWindow:SelectTabByName("Home")'
        elseif definition.Id == "Notification" then
            return 'Library:Notify({\n    Title = "LouisHub UI",\n    Content = "Notification berhasil dikirim.",\n    Type = "Success",\n    Duration = 4,\n})'
        elseif definition.Id == "ColorPicker" then
            return 'Section:CreateColorPicker({\n    Name = "' .. name .. '",\n    Default = Color3.fromRGB(10, 132, 255),\n    Flag = "AccentColor",\n    Callback = function(color)\n        print("Color:", color)\n    end,\n})'
        elseif definition.Id == "Keybind" then
            return 'Section:CreateKeybind({\n    Name = "' .. name .. '",\n    Default = Enum.KeyCode.E,\n    Mode = "Toggle",\n    Flag = "PreviewKey",\n    Callback = function(active)\n        print("Key active:", active)\n    end,\n})'
        elseif definition.Id == "ProgressBar" then
            return 'local Progress = Section:CreateProgressBar({\n    Name = "' .. name .. '",\n    Default = 42,\n    Max = 100,\n})\n\nProgress:Set(85)'
        end
        return 'Section:CreateStatTiles({\n    Tiles = {\n        { Title = "VERSION", Value = Library.Version, Sub = "LouisHub UI" },\n        { Title = "THEMES", Value = tostring(#Library:GetThemes()), Sub = "built-in" },\n        { Title = "STATUS", Value = "Stable", Sub = "ready" },\n    },\n})'
    end

    RefreshCode = function()
        local definition = definitionById[state.Selected]
        if definition and codePara then
            codePara:SetTitle(definition.Name .. " Example")
            codePara:SetContent(CodeFor(definition))
        end
    end

    local hero = Tab:CreateSection({ Name = "Component Lab", Column = "Full" })
    hero:CreateParagraph({
        Title = "Component Playground",
        Content = "Pilih komponen dari katalog, coba live preview-nya, ubah properti lewat inspector, "
            .. "lihat event log, lalu salin contoh kode yang siap dipakai.",
        Height = 68,
    })
    heroStats = hero:CreateStatTiles({
        Name = "Playground Statistics",
        Tiles = {
            { Title = "COMPONENTS", Value = tostring(#definitions), Sub = "interactive demos" },
            { Title = "CATEGORIES", Value = tostring(#categories - 1), Sub = "component groups" },
            { Title = "SELECTED", Value = "Toggle", Sub = "live preview" },
            { Title = "THEME", Value = Library.CurrentThemeName, Sub = "current style" },
        },
        Height = 82,
    })

    local explorer = Tab:CreateSection({ Name = "Component Explorer", Column = "Left" })
    explorer:CreateInput({
        Name = "Search Components",
        Placeholder = "Button, slider, tab...",
        Live = true,
        Flag = "__playgroundSearch",
        Callback = function(value)
            state.Search = string.lower(tostring(value or ""))
            if RebuildCatalog then RebuildCatalog() end
        end,
    })
    explorer:CreateDropdown({
        Name = "Category",
        Options = categories,
        Default = "All",
        Flag = "__playgroundCategory",
        Callback = function(value)
            state.Category = value
            if RebuildCatalog then RebuildCatalog() end
        end,
    })
    catalogStatus = explorer:CreateLabel({ Text = "Loading component catalog..." })

    local preview = Tab:CreateSection({ Name = "Live Preview", Column = "Right" })
    selectedInfo = preview:CreateParagraph({
        Title = "Toggle",
        Content = "Switch boolean dengan animasi.",
        Height = 62,
    })

    local function RegisterPreview(id, controllers, mainController)
        state.PreviewGroups[id] = controllers
        state.PreviewMain[id] = mainController or controllers[1]
    end

    local previewButton = preview:CreateButton({
        Name = "Launch Action",
        Description = "Klik untuk trigger callback",
        Callback = function()
            LogEvent("Button clicked")
            Library:Notify({ Title = "Playground", Content = "Button callback berjalan.", Type = "Success" })
        end,
    })
    RegisterPreview("Button", { previewButton }, previewButton)

    local previewToggle = preview:CreateToggle({
        Name = "Enable Feature",
        Description = "Toggle live preview",
        Default = true,
        Flag = "__playgroundToggle",
        Callback = function(value) LogEvent("Toggle changed: " .. tostring(value)) end,
    })
    RegisterPreview("Toggle", { previewToggle }, previewToggle)

    local previewSlider = preview:CreateSlider({
        Name = "Intensity",
        Min = 0, Max = 100, Default = 65, Increment = 1, Suffix = "%",
        Flag = "__playgroundSlider",
        Callback = function(value) LogEvent("Slider changed: " .. tostring(value) .. "%") end,
    })
    RegisterPreview("Slider", { previewSlider }, previewSlider)

    local previewDropdown = preview:CreateDropdown({
        Name = "Target Mode",
        Options = { "Balanced", "Performance", "Quality", "Custom" },
        Default = "Balanced",
        Flag = "__playgroundDropdown",
        Callback = function(value) LogEvent("Dropdown selected: " .. tostring(value)) end,
    })
    RegisterPreview("Dropdown", { previewDropdown }, previewDropdown)

    local previewInput = preview:CreateInput({
        Name = "Profile Name",
        Placeholder = "Ketik nama profil...",
        Live = true,
        Flag = "__playgroundInput",
        Callback = function(value) LogEvent("Input: " .. tostring(value)) end,
    })
    RegisterPreview("Input", { previewInput }, previewInput)

    local tabPara = preview:CreateParagraph({
        Title = "Overview",
        Content = "Panel Overview aktif. Klik tab lain untuk mengganti konten preview.",
        Height = 68,
    })
    local tabRow = preview:CreateButtonRow({
        Name = "Preview Tabs",
        Buttons = {
            { Name = "Overview", Primary = true, Callback = function()
                tabPara:SetTitle("Overview")
                tabPara:SetContent("Panel Overview aktif. Ini contoh navigasi tab di dalam halaman.")
                LogEvent("Preview tab: Overview")
            end },
            { Name = "Controls", Callback = function()
                tabPara:SetTitle("Controls")
                tabPara:SetContent("Panel Controls aktif. Di aplikasi nyata, panel ini berisi toggle, slider, dan dropdown.")
                LogEvent("Preview tab: Controls")
            end },
            { Name = "Settings", Callback = function()
                tabPara:SetTitle("Settings")
                tabPara:SetContent("Panel Settings aktif. Gunakan Window:SelectTabByName untuk pindah tab utama.")
                LogEvent("Preview tab: Settings")
            end },
        },
    })
    RegisterPreview("Tabs", { tabPara, tabRow }, tabPara)

    local notificationType = preview:CreateDropdown({
        Name = "Notification Type",
        Options = { "Success", "Info", "Warning", "Error" },
        Default = "Success",
        Flag = "__playgroundNotificationType",
        Callback = function(value) LogEvent("Notification type: " .. tostring(value)) end,
    })
    local notificationButton = preview:CreateButton({
        Name = "Send Notification",
        Description = "Kirim toast sesuai tipe terpilih",
        Callback = function()
            local kind = notificationType:GetValue() or "Success"
            Library:Notify({
                Title = "Playground",
                Content = "Contoh notification " .. tostring(kind) .. ".",
                Type = kind,
                Duration = 4,
            })
            LogEvent("Notification sent: " .. tostring(kind))
        end,
    })
    RegisterPreview("Notification", { notificationType, notificationButton }, notificationButton)

    local previewColor = preview:CreateColorPicker({
        Name = "Accent Preview",
        Default = EffectiveTheme().Accent,
        Flag = "__playgroundColor",
        Callback = function(color)
            LogEvent(string.format("Color: RGB %d, %d, %d",
                math.floor(color.R * 255 + 0.5),
                math.floor(color.G * 255 + 0.5),
                math.floor(color.B * 255 + 0.5)))
        end,
    })
    RegisterPreview("ColorPicker", { previewColor }, previewColor)

    local previewKeybind = preview:CreateKeybind({
        Name = "Preview Key",
        Default = Enum.KeyCode.E,
        Mode = "Toggle",
        Flag = "__playgroundKeybind",
        Callback = function(active) LogEvent("Keybind active: " .. tostring(active)) end,
    })
    RegisterPreview("Keybind", { previewKeybind }, previewKeybind)

    local previewProgress = preview:CreateProgressBar({
        Name = "Render Progress",
        Default = 42,
        Max = 100,
    })
    local progressSlider = preview:CreateSlider({
        Name = "Progress Value",
        Min = 0, Max = 100, Default = 42, Increment = 1, Suffix = "%",
        Flag = "__playgroundProgress",
        Callback = function(value)
            previewProgress:Set(value, true, true)
            LogEvent("Progress: " .. tostring(value) .. "%")
        end,
    })
    RegisterPreview("ProgressBar", { previewProgress, progressSlider }, previewProgress)

    local previewStats = preview:CreateStatTiles({
        Name = "Preview Stats",
        Tiles = {
            { Title = "VERSION", Value = Library.Version, Sub = "LouisHub UI" },
            { Title = "THEMES", Value = tostring(#Library:GetThemes()), Sub = "built-in" },
            { Title = "STATUS", Value = "Stable", Sub = "ready" },
        },
        Height = 82,
    })
    RegisterPreview("StatTiles", { previewStats }, previewStats)

    eventPara = preview:CreateParagraph({
        Title = "Event Log",
        Content = "Interaksi preview akan muncul di sini.",
        Height = 58,
    })

    local inspector = Tab:CreateSection({ Name = "Inspector", Column = "Left" })
    nameInput = inspector:CreateInput({
        Name = "Component Name",
        Default = state.PreviewName,
        Placeholder = "Nama komponen...",
        Live = true,
        Flag = "__playgroundName",
        Callback = function(value)
            state.PreviewName = tostring(value or "")
            local main = state.PreviewMain[state.Selected]
            if main and state.PreviewName ~= "" then
                main:SetName(state.PreviewName)
            end
            RefreshCode()
        end,
    })
    disabledToggle = inspector:CreateToggle({
        Name = "Disabled State",
        Description = "Nonaktifkan preview terpilih",
        Default = false,
        Flag = "__playgroundDisabled",
        Callback = function(value)
            state.Disabled = value == true
            for _, controller in ipairs(state.PreviewGroups[state.Selected] or {}) do
                controller:SetDisabled(state.Disabled)
            end
            LogEvent("Disabled state: " .. tostring(state.Disabled))
        end,
    })
    inspector:CreateToggle({
        Name = "Compact Mode",
        Description = "Ubah kepadatan seluruh UI",
        Default = Library.Settings.Compact,
        Flag = "__playgroundCompact",
        Callback = function(value)
            Window:SetCompactMode(value)
            LogEvent("Compact mode: " .. tostring(value))
        end,
    })
    inspector:CreateDropdown({
        Name = "Preview Theme",
        Options = Library:GetThemes(),
        Default = Library.CurrentThemeName,
        Flag = "__playgroundTheme",
        Callback = function(value)
            Library:SetTheme(value)
            heroStats:SetTile(4, value)
            LogEvent("Theme: " .. tostring(value))
        end,
    })
    inspector:CreateDropdown({
        Name = "Animation Style",
        Options = Library:GetAnimationStyles(),
        Default = Library.Settings.AnimationStyle,
        Flag = "__playgroundAnimation",
        Callback = function(value)
            Library:SetAnimationStyle(value)
            LogEvent("Animation style: " .. tostring(value))
        end,
    })
    inspector:CreateDropdown({
        Name = "Gradient Palette",
        Options = Library:GetGradientPalettes(),
        Default = Library.Settings.GradientPalette,
        Flag = "__playgroundGradient",
        Callback = function(value)
            Library:SetGradientPalette(value)
            LogEvent("Gradient palette: " .. tostring(value))
        end,
    })
    inspector:CreateColorPicker({
        Name = "Custom Accent",
        Default = Library.AccentOverride or EffectiveTheme().Accent,
        Flag = "__playgroundAccent",
        Callback = function(color)
            Library:SetAccent("Custom", color)
            LogEvent("Custom accent applied")
        end,
    })

    local codeSection = Tab:CreateSection({ Name = "Example Code", Column = "Right" })
    codePara = codeSection:CreateParagraph({
        Title = "Toggle Example",
        Content = "Loading code...",
        Height = 176,
    })

    local function ResetPreview()
        previewToggle:Set(true, true, true)
        previewSlider:Set(65, true, true)
        previewDropdown:Set("Balanced", true, true)
        previewInput:Set("", true, true)
        notificationType:Set("Success", true, true)
        progressSlider:Set(42, true, true)
        previewProgress:Set(42, true, true)
        state.Disabled = false
        if disabledToggle then disabledToggle:Set(false, true, true) end
        for _, controllers in pairs(state.PreviewGroups) do
            for _, controller in ipairs(controllers) do
                controller:SetDisabled(false)
            end
        end
        SelectComponent(state.Selected)
        LogEvent("Preview reset")
    end

    codeSection:CreateButtonRow({
        Name = "Code Actions",
        Buttons = {
            { Name = "Copy Code", Primary = true, Callback = function()
                local definition = definitionById[state.Selected]
                CopyPageText(CodeFor(definition), definition.Name .. " code")
            end },
            { Name = "Copy Setup", Callback = function()
                local definition = definitionById[state.Selected]
                CopyPageText(
                    'local Library = loadstring(game:HttpGet("YOUR_RAW_URL"))()\n'
                    .. 'local Window = Library:CreateWindow({ Name = "Louis Hub", Theme = "Mac Dark" })\n'
                    .. '-- Dashboard, Playground, Community, Server, Universal, Language, Settings otomatis ada di grup UI Library\n'
                    .. 'local Tab = Window:CreateTab("Main", "home")\n'
                    .. 'local Section = Tab:CreateSection("Controls")\n\n'
                    .. CodeFor(definition),
                    "Full setup code")
            end },
            { Name = "Reset", Callback = ResetPreview },
        },
    })
    codeSection:CreateButtonRow({
        Name = "Playground Navigation",
        Buttons = {
            { Name = "Dashboard", Callback = function() NavigateToPage(Window, "Dashboard") end },
            { Name = "Community", Callback = function() NavigateToPage(Window, "Community") end },
            { Name = "Settings", Callback = function() NavigateToPage(Window, "Settings") end },
        },
    })

    SelectComponent = function(id)
        local definition = definitionById[id]
        if not definition then return nil end
        state.Selected = id
        state.PreviewName = definition.PreviewName
        state.Disabled = false
        if nameInput then nameInput:Set(definition.PreviewName, true, true) end
        if disabledToggle then disabledToggle:Set(false, true, true) end
        for groupId, controllers in pairs(state.PreviewGroups) do
            for _, controller in ipairs(controllers) do
                controller:SetDisabled(false)
                controller:SetVisible(groupId == id)
            end
        end
        local main = state.PreviewMain[id]
        if main then main:SetName(definition.PreviewName) end
        selectedInfo:SetTitle(definition.Name .. "  •  " .. definition.Category)
        selectedInfo:SetContent(definition.Description .. ". Ubah nama, state, tema, animasi, gradient, atau aksen lewat Inspector.")
        heroStats:SetTile(3, definition.Name)
        for catalogId, button in pairs(state.CatalogButtons) do
            local catalogDefinition = definitionById[catalogId]
            button:SetName((catalogId == id and "● " or "") .. catalogDefinition.Name)
        end
        RefreshCode()
        LogEvent("Selected component: " .. definition.Name)
        Tab:_QueueLayout(0.2)
        return definition
    end

    RebuildCatalog = function()
        for _, row in ipairs(state.CatalogRows) do
            pcall(function() row:Destroy() end)
        end
        state.CatalogRows = {}
        state.CatalogButtons = {}
        local shown = 0
        for _, definition in ipairs(definitions) do
            local matchesCategory = state.Category == "All" or definition.Category == state.Category
            local haystack = string.lower(definition.Name .. " " .. definition.Category .. " " .. definition.Description)
            local matchesSearch = state.Search == "" or haystack:find(state.Search, 1, true) ~= nil
            if matchesCategory and matchesSearch then
                shown = shown + 1
                local id = definition.Id
                local row = explorer:CreateButton({
                    Name = (id == state.Selected and "● " or "") .. definition.Name,
                    Description = definition.Category .. "  •  " .. definition.Description,
                    Callback = function() SelectComponent(id) end,
                })
                table.insert(state.CatalogRows, row)
                state.CatalogButtons[id] = row
            end
        end
        if shown == 0 then
            local empty = explorer:CreateLabel({ Text = "Tidak ada komponen yang cocok." })
            table.insert(state.CatalogRows, empty)
        end
        catalogStatus:SetText(tostring(shown) .. " of " .. tostring(#definitions) .. " components")
        Tab:_QueueLayout(0.2)
    end

    function Tab:SelectComponent(id)
        return SelectComponent(id)
    end
    function Tab:GetSelectedComponent()
        return definitionById[state.Selected]
    end
    function Tab:CopyComponentCode()
        local definition = definitionById[state.Selected]
        return CopyPageText(CodeFor(definition), definition.Name .. " code")
    end

    RebuildCatalog()
    SelectComponent(state.Selected)
    return Tab
end

CreateCommunityTab = function(Window, options)
    options = PageOptions(options)
    local existingTab = ExistingBuiltInTab(Window, "Community", options)
    if existingTab then return existingTab end

    local Tab = CreateBuiltInTabShell(Window, "Community", options, "Community", "community")

    local announcement = PageText(options.Announcement,
        "Selamat datang di Community Hub. Di sini kamu bisa melihat pengumuman, berita terbaru, "
        .. "kontributor, panduan penggunaan, FAQ, dan tautan resmi proyek.")
    local news = PageArray(options.News, {
        {
            Title = "UI Library Otomatis",
            Description = "Enam tab bawaan langsung dibuat di grup paling bawah",
            Content = "LouisHub UI v" .. Library.Version .. " otomatis membuat Dashboard, Playground, Community, "
                .. "Server, Universal, Language, dan Settings di grup UI Library. Tab script kamu tetap berada di atasnya.",
        },
        {
            Title = "Server Browser",
            Description = "Cari public server tanpa keluar dari UI",
            Content = "Tab Server bisa sort server berdasarkan jumlah player, ping, dan FPS, lalu join langsung dari list.",
        },
        {
            Title = "Config Lebih Rapi",
            Description = "Profile, export, import, dan autoload",
            Content = "Config profile bisa disimpan, dimuat, diekspor, diimpor, dan dijadikan autoload dari Settings.",
        },
    })
    local contributors = PageArray(options.Contributors, {
        { Name = "Louis", Role = "Creator / Lead Developer", Content = "Desain sistem, arsitektur library, dan pengembangan fitur utama." },
        { Name = "Community Testers", Role = "Quality Assurance", Content = "Menguji tema, layout responsif, config, dan kompatibilitas executor." },
        { Name = "Design References", Role = "Inspiration", Content = "Terinspirasi dari pola UI modern seperti Luna, MacLib, Sirius, dan drawing menu." },
    })
    local guidelines = PageText(options.Guidelines,
        "1. Gunakan library dengan bertanggung jawab.\n"
        .. "2. Laporkan bug dengan versi library dan langkah reproduksi.\n"
        .. "3. Jangan spam request fitur yang sama.\n"
        .. "4. Hormati kontributor dan pengguna lain.\n"
        .. "5. Bagikan contoh kode yang aman dan mudah dibaca.")
    local faq = PageArray(options.FAQ, {
        {
            Question = "Bagaimana cara membuka Dashboard?",
            Answer = "Dashboard otomatis dibuat di grup UI Library setelah CreateWindow. Kalau BuiltInTabs dimatikan, panggil Window:CreateDashboardTab() atau Window:CreateLibraryTabs().",
        },
        {
            Question = "Bagaimana cara mencoba komponen?",
            Answer = "Buka Playground, cari komponen dari katalog, ubah properti lewat Inspector, lalu klik Copy Code.",
        },
        {
            Question = "Kenapa list Server kosong?",
            Answer = "Executor atau game mungkin memblokir HttpGet, server sedang rate limit, atau memang tidak ada public server yang cocok dengan filter.",
        },
        {
            Question = "Bagaimana cara mengganti tema?",
            Answer = "Buka Settings lalu pilih Theme, Material, Accent Color, Animation Style, dan Gradient Palette.",
        },
        {
            Question = "Config saya tersimpan di mana?",
            Answer = "Config disimpan di folder yang ditentukan lewat ConfigFolder saat CreateWindow, selama executor mendukung file system.",
        },
    })
    local links = PageArray(options.Links, {
        { Name = "Discord", Url = "https://discord.gg/your-community", Description = "Diskusi dan pengumuman" },
        { Name = "YouTube", Url = "https://youtube.com/@your-channel", Description = "Video showcase dan tutorial" },
        { Name = "GitHub", Url = "https://github.com/your-name/LouisHubUI", Description = "Source dan dokumentasi" },
        { Name = "Website", Url = "https://your-website.example", Description = "Halaman proyek resmi" },
    })
    local projectName = PageText(options.ProjectName, "LouisHub UI")
    local developerName = PageText(options.Developer, "Louis")
    local projectInfo = PageText(options.ProjectInfo,
        projectName .. " adalah single-file Roblox UI library dengan fokus pada tampilan premium, "
        .. "komponen lengkap, config profile, server browser, dan pengalaman developer yang cepat.")

    local hero = Tab:CreateSection({ Name = "Community Hub", Column = "Full" })
    hero:CreateParagraph({
        Title = PageText(options.AnnouncementTitle, "Pengumuman Komunitas"),
        Content = announcement,
        Height = 72,
    })
    hero:CreateStatTiles({
        Name = "Community Statistics",
        Tiles = {
            { Title = "CONTRIBUTORS", Value = tostring(#contributors), Sub = "project team" },
            { Title = "NEWS", Value = tostring(#news), Sub = "latest updates" },
            { Title = "FAQ", Value = tostring(#faq), Sub = "common questions" },
            { Title = "VERSION", Value = Library.Version, Sub = projectName },
        },
        Height = 82,
    })

    local newsSection = Tab:CreateSection({ Name = "News and Updates", Column = "Left" })
    for _, entry in ipairs(news) do
        local item = type(entry) == "table" and entry or { Title = tostring(entry) }
        local title = PageText(item.Title or item.Name, "News")
        local description = PageText(item.Description, "Informasi terbaru komunitas")
        local content = PageText(item.Content, description)
        newsSection:CreateButton({
            Name = title,
            Description = description,
            Callback = function()
                Library:Dialog({ Title = title, Content = content })
            end,
        })
    end

    local contributorSection = Tab:CreateSection({ Name = "Contributors", Column = "Right" })
    for _, entry in ipairs(contributors) do
        local item = type(entry) == "table" and entry or { Name = tostring(entry) }
        local name = PageText(item.Name, "Contributor")
        local role = PageText(item.Role, "Contributor")
        local content = PageText(item.Content or item.Description, role)
        contributorSection:CreateButton({
            Name = name,
            Description = role,
            Callback = function()
                Library:Dialog({ Title = name, Content = role .. "\n\n" .. content })
            end,
        })
    end

    local guideSection = Tab:CreateSection({ Name = "Community Guidelines", Column = "Left" })
    guideSection:CreateParagraph({
        Title = "Panduan Komunitas",
        Content = guidelines,
        Height = 116,
    })
    guideSection:CreateButtonRow({
        Name = "Guideline Actions",
        Buttons = {
            { Name = "Copy Guidelines", Primary = true, Callback = function() CopyPageText(guidelines, "Guidelines") end },
            { Name = "Open FAQ", Callback = function()
                local first = faq[1]
                if type(first) == "table" then
                    Library:Dialog({
                        Title = PageText(first.Question, "FAQ"),
                        Content = PageText(first.Answer, "Tidak ada jawaban."),
                    })
                end
            end },
        },
    })

    local faqSection = Tab:CreateSection({ Name = "Frequently Asked Questions", Column = "Right" })
    for _, entry in ipairs(faq) do
        local item = type(entry) == "table" and entry or { Question = tostring(entry) }
        local question = PageText(item.Question or item.Name, "Question")
        local answer = PageText(item.Answer or item.Content, "Tidak ada jawaban.")
        faqSection:CreateButton({
            Name = question,
            Callback = function()
                Library:Dialog({ Title = question, Content = answer })
            end,
        })
    end

    local socialSection = Tab:CreateSection({ Name = "Social Links", Column = "Left" })
    for _, entry in ipairs(links) do
        local item = type(entry) == "table" and entry or { Name = tostring(entry) }
        local name = PageText(item.Name, "Link")
        local url = PageText(item.Url or item.URL or item.Link, "")
        local description = PageText(item.Description, url)
        socialSection:CreateButton({
            Name = name,
            Description = description,
            Callback = function()
                if url ~= "" then
                    CopyPageText(url, name .. " link")
                else
                    Library:Notify({ Title = name, Content = "Link belum diatur.", Type = "Warning" })
                end
            end,
        })
    end

    local projectSection = Tab:CreateSection({ Name = "Project and Developer", Column = "Right" })
    projectSection:CreateParagraph({
        Title = projectName .. " v" .. Library.Version,
        Content = projectInfo .. "\n\nDeveloper: " .. developerName,
        Height = 104,
    })
    projectSection:CreateButtonRow({
        Name = "Project Actions",
        Buttons = {
            { Name = "Copy Info", Callback = function()
                CopyPageText(projectName .. " v" .. Library.Version .. "\nDeveloper: " .. developerName .. "\n" .. projectInfo, "Project info")
            end },
            { Name = "Dashboard", Primary = true, Callback = function() NavigateToPage(Window, "Dashboard") end },
            { Name = "Playground", Callback = function() NavigateToPage(Window, "Playground") end },
        },
    })

    Tab.CommunityData = {
        News = news,
        Contributors = contributors,
        FAQ = faq,
        Links = links,
        Guidelines = guidelines,
    }
    return Tab
end

CreateMainPages = function(Window, options)
    options = PageOptions(options)
    EnsureBuiltInGroup(Window, options.GroupName or options.BuiltInGroupName)
    local function PageTabOptions(value)
        local tabOptions = type(value) == "table" and value or {}
        local copy = {}
        for key, item in pairs(tabOptions) do copy[key] = item end
        copy._BuiltInBatch = true
        return copy
    end
    local wasCreatingBuiltInTabs = Window._creatingBuiltInTabs
    Window._creatingBuiltInTabs = true
    local pages = {
        Dashboard = options.Dashboard ~= false
            and CreateDashboardTab(Window, PageTabOptions(options.Dashboard)) or nil,
        Playground = options.Playground ~= false
            and CreatePlaygroundTab(Window, PageTabOptions(options.Playground)) or nil,
        Community = options.Community ~= false
            and CreateCommunityTab(Window, PageTabOptions(options.Community)) or nil,
    }
    Window._creatingBuiltInTabs = wasCreatingBuiltInTabs
    return pages
end

local function NormalizeBuiltInConfig(raw, fallbackGroupName)
    local config = {
        Enabled = {},
        Options = {},
        Explicit = {},
        GroupName = fallbackGroupName,
    }
    if raw == false then
        for _, key in ipairs(BuiltInTabKeys) do
            config.Enabled[key] = false
            config.Explicit[key] = true
        end
        return config
    end
    if type(raw) ~= "table" then
        for _, key in ipairs(BuiltInTabKeys) do
            config.Enabled[key] = true
        end
        return config
    end

    config.GroupName = raw.GroupName or raw.BuiltInGroupName or config.GroupName
    local isList = false
    for _, value in ipairs(raw) do
        if type(value) == "string" then
            isList = true
            break
        end
    end
    for _, key in ipairs(BuiltInTabKeys) do
        local value = raw[key]
        if value == nil then value = raw[string.lower(key)] end
        if value ~= nil then config.Explicit[key] = true end
        if isList then
            config.Enabled[key] = false
            config.Explicit[key] = true
        else
            config.Enabled[key] = value ~= false
        end
        if type(value) == "table" then
            config.Options[key] = value
        end
    end
    if isList then
        for _, value in ipairs(raw) do
            if type(value) == "string" then
                for _, key in ipairs(BuiltInTabKeys) do
                    if string.lower(value) == string.lower(key) then
                        config.Enabled[key] = true
                    end
                end
            end
        end
    end
    return config
end

local function ApplyExampleTabOption(config, options, raw, applySaved)
    options = type(options) == "table" and options or {}
    local exampleOption = options.ExampleTabs
    if exampleOption == nil then exampleOption = options.Examples end
    if exampleOption == nil then exampleOption = options.ShowExampleTabs end
    if exampleOption == nil then exampleOption = options.BuiltInExampleTabs end
    if options.DisableExampleTabs == true or options.HideExampleTabs == true then
        exampleOption = false
    end

    if exampleOption ~= nil then
        Library.Settings.ShowExampleTabs = exampleOption == true
        if exampleOption == false then
            for _, key in ipairs(ExampleTabKeys) do
                config.Enabled[key] = false
            end
        elseif raw ~= false then
            for _, key in ipairs(ExampleTabKeys) do
                if not (config.Explicit and config.Explicit[key]) then
                    config.Enabled[key] = true
                end
            end
        end
    elseif applySaved and Library.Settings.ShowExampleTabs == false then
        for _, key in ipairs(ExampleTabKeys) do
            if not (config.Explicit and config.Explicit[key]) then
                config.Enabled[key] = false
            end
        end
    elseif applySaved and type(Library.Settings.ExampleTabVisibility) == "table" then
        for _, key in ipairs(ExampleTabKeys) do
            local savedVisible = Library.Settings.ExampleTabVisibility[key]
            if savedVisible ~= nil and not (config.Explicit and config.Explicit[key]) then
                config.Enabled[key] = savedVisible == true
            end
        end
    end
    return config
end

local function CreateBuiltInTabsFromConfig(Window, config)
    Window._builtInConfig = config
    if config.GroupName then Window._builtInGroupName = config.GroupName end

    local anyEnabled = false
    for _, key in ipairs(BuiltInTabKeys) do
        if config.Enabled[key] then
            anyEnabled = true
            break
        end
    end
    if not anyEnabled then return Window.BuiltInTabs end

    EnsureBuiltInGroup(Window, config.GroupName)
    local constructors = {
        Dashboard = CreateDashboardTab,
        Playground = CreatePlaygroundTab,
        Community = CreateCommunityTab,
        Server = CreateServerTab,
        Universal = CreateUniversalTab,
        Language = CreateLanguageTab,
        Settings = CreateSettingsTab,
    }
    local wasCreatingBuiltInTabs = Window._creatingBuiltInTabs
    Window._creatingBuiltInTabs = true
    for _, key in ipairs(BuiltInTabKeys) do
        if config.Enabled[key] then
            local tabOptions = {}
            for optionKey, optionValue in pairs(config.Options[key] or {}) do
                tabOptions[optionKey] = optionValue
            end
            tabOptions._BuiltInBatch = true
            if key == "Server" and tabOptions.AutoLoad == nil then
                tabOptions.AutoLoad = false
            end
            constructors[key](Window, tabOptions)
        end
    end
    Window._creatingBuiltInTabs = wasCreatingBuiltInTabs
    UpdateBuiltInGroupVisibility(Window)
    return Window.BuiltInTabs
end

CreateLibraryTabs = function(Window, options)
    if options == false then return Window.BuiltInTabs end
    local config = NormalizeBuiltInConfig(options, Window._builtInGroupName)
    ApplyExampleTabOption(config, options, options, false)
    return CreateBuiltInTabsFromConfig(Window, config)
end

function Library._CreateBuiltInTabs(Window, options)
    options = type(options) == "table" and options or {}
    local raw = options.BuiltInTabs
    if raw == nil then raw = options.BuiltIn end
    if raw == nil then raw = options.UILibrary end
    if raw == nil then raw = options.AutoBuiltInTabs end
    local config = NormalizeBuiltInConfig(
        raw,
        options.BuiltInGroupName or options.UILibraryGroupName
    )
    ApplyExampleTabOption(config, options, raw, true)
    return CreateBuiltInTabsFromConfig(Window, config)
end

function Library._AttachWindowMethods(Window)
    Window.CreateSettingsTab = CreateSettingsTab
    Window.AddSettingsTab = CreateSettingsTab
    Window.CreateUniversalTab = CreateUniversalTab
    Window.AddUniversalTab = CreateUniversalTab
    Window.CreateLanguageTab = CreateLanguageTab
    Window.AddLanguageTab = CreateLanguageTab
    Window.SetBuiltInTabVisible = function(self, key, visible, tabOptions)
        local tab = SetBuiltInTabVisible(self, key, visible, tabOptions)
        Library:SaveSettings()
        return tab
    end
    Window.IsBuiltInTabVisible = function(self, key)
        return IsBuiltInTabVisible(self, key)
    end
    Window.SetExampleTabsVisible = function(self, visible)
        return SetExampleTabsVisible(self, visible)
    end
    Window.ShowExampleTabs = Window.SetExampleTabsVisible
    Window.HideExampleTabs = function(self)
        return SetExampleTabsVisible(self, false)
    end
    Window.CreateServerTab = CreateServerTab
    Window.AddServerTab = CreateServerTab
    Window.CreateDashboardTab = CreateDashboardTab
    Window.AddDashboardTab = CreateDashboardTab
    Window.CreatePlaygroundTab = CreatePlaygroundTab
    Window.AddPlaygroundTab = CreatePlaygroundTab
    Window.CreateCommunityTab = CreateCommunityTab
    Window.AddCommunityTab = CreateCommunityTab
    Window.CreateMainPages = CreateMainPages
    Window.AddMainPages = CreateMainPages
    Window.CreateLibraryTabs = CreateLibraryTabs
    Window.AddLibraryTabs = CreateLibraryTabs
    Window.CreateBuiltInTabs = CreateLibraryTabs
    Window.AddBuiltInTabs = CreateLibraryTabs
end

function Library:Window(options)
    return Library:CreateWindow(options)
end

-- ============================================================
-- Demo showcase
-- ============================================================
function Library:Demo()
    local Window = Library:CreateWindow({
        Name = "Louis Hub",
        Subtitle = "LouisHub UI",
        Theme = "Mac Dark",
        Material = "Glass",
        Display = "Auto",
        Language = "Indonesia",
        Columns = 2,
        AnimationStyle = "Flow",
        GradientPalette = "Accent",
        ConfigFolder = "LouisHubUI",
        AutoSave = true,
        ToggleKey = Enum.KeyCode.RightShift,
    })

    local mainGroup = Window:TabGroup("Showcase")
    local home = mainGroup:Tab("Home", "home")
    local welcome = home:CreateSection({ Name = "Welcome", Column = "Full" })
    welcome:CreateParagraph({
        Title = "LouisHub UI v" .. Library.Version,
        Content = "LouisHub UI: tab Showcase ini berada di atas grup UI Library otomatis yang berisi Dashboard, Playground, Community, Server, Universal, Language, dan Settings.",
    })
    welcome:CreateStatTiles({
        Tiles = {
            { Title = "THEMES", Value = tostring(#Library:GetThemes()), Sub = "built-in" },
            { Title = "MATERIAL", Value = Library.Settings.Material, Sub = "current" },
            { Title = "VERSION", Value = Library.Version, Sub = "LouisHub UI" },
        },
    })
    local quick = home:CreateSection("Quick Actions")
    quick:CreateButton({ Name = "Send Notification", Callback = function()
        Library:Notify({ Title = "Louis Hub", Content = "Toast ala Sirius / MacLib.", Type = "Success" })
    end })
    quick:CreateButton({ Name = "Open Dialog", Callback = function()
        Library:Dialog({ Title = "Demo Dialog", Content = "Dialog modal dengan animasi Quint." })
    end })
    local session = home:CreateSection("Session")
    session:CreateLabel({ Text = "Toggle window: RightShift" })
    session:CreateKeybind({ Name = "Menu Key", Default = Enum.KeyCode.RightShift, Mode = "Toggle", Flag = "DemoMenuKey" })

    local combat = mainGroup:Tab("Combat", "combat")
    local aimbot = combat:CreateSection({ Name = "Aimbot", Column = "Left" })
    local aimToggle = aimbot:CreateToggle({
        Name = "Enabled", Description = "Aim assist utama",
        Default = false, Flag = "DemoAimbot",
    })
    aimToggle:AddColorPicker({ Name = "FOV Color", Default = C(10, 132, 255), Flag = "DemoFovColor" })
    aimToggle:AddKeybind({ Name = "Aim Key", Default = Enum.KeyCode.E, Mode = "Hold", Flag = "DemoAimKey" })
    aimbot:CreateSlider({ Name = "FOV", Min = 10, Max = 300, Default = 120, Increment = 1, Flag = "DemoFov" })
    aimbot:CreateSlider({ Name = "Smoothness", Min = 0, Max = 100, Default = 35, Increment = 1, Suffix = "%", Flag = "DemoSmooth" })
    aimbot:CreateDropdown({ Name = "Target Part", Options = { "Head", "Torso", "HumanoidRootPart", "Closest" }, Default = "Head", Flag = "DemoTargetPart" })
    local weapon = combat:CreateSection({ Name = "Weapon", Column = "Right" })
    weapon:CreateToggle({ Name = "Trigger Bot", Default = false, Flag = "DemoTrigger" })
    weapon:CreateToggle({ Name = "Silent Aim", Default = false, Flag = "DemoSilent" })
    weapon:CreateSlider({ Name = "Hit Chance", Min = 0, Max = 100, Default = 80, Increment = 1, Suffix = "%", Flag = "DemoHitChance" })
    weapon:CreateMultiDropdown({ Name = "Checks", Options = { "Visible", "Team", "Alive", "Distance" }, Default = { "Visible", "Team" }, Flag = "DemoChecks" })
    weapon:CreateInput({ Name = "Whitelist", Placeholder = "Username...", Flag = "DemoWhitelist" })

    local visuals = mainGroup:Tab("Visuals", "eye")
    local esp = visuals:CreateSection({ Name = "ESP", Column = "Left" })
    local espToggle = esp:CreateToggle({ Name = "Enabled", Default = false, Flag = "DemoEsp" })
    espToggle:AddColorPicker({ Name = "Box Color", Default = C(255, 65, 65), Flag = "DemoEspColor" })
    esp:CreateToggle({ Name = "Name", Default = true, Flag = "DemoEspName" })
    esp:CreateToggle({ Name = "Health Bar", Default = true, Flag = "DemoEspHealth" })
    esp:CreateSlider({ Name = "Max Distance", Min = 50, Max = 2000, Default = 800, Increment = 10, Suffix = " studs", Flag = "DemoEspDist" })
    local world = visuals:CreateSection({ Name = "World", Column = "Right" })
    world:CreateToggle({ Name = "Fullbright", Default = false, Flag = "DemoFullbright" })
    world:CreateSlider({ Name = "Field Of View", Min = 60, Max = 120, Default = 80, Increment = 1, Flag = "DemoFovCam" })
    world:CreateColorPicker({ Name = "Ambient", Default = C(120, 120, 140), Flag = "DemoAmbient" })
    world:CreateProgressBar({ Name = "Render Load", Default = 42, Max = 100 })

    local playerGroup = Window:TabGroup("Player")
    local player = playerGroup:Tab("Movement", "player")
    local movement = player:CreateSection({ Name = "Movement", Column = "Left" })
    movement:CreateToggle({ Name = "Speed", Default = false, Flag = "DemoSpeed" })
    movement:CreateSlider({ Name = "WalkSpeed", Min = 16, Max = 200, Default = 32, Increment = 1, Flag = "DemoWalkSpeed" })
    movement:CreateToggle({ Name = "Fly", Default = false, Flag = "DemoFly" })
    movement:CreateSlider({ Name = "Fly Speed", Min = 10, Max = 300, Default = 60, Increment = 1, Flag = "DemoFlySpeed" })
    local character = player:CreateSection({ Name = "Character", Column = "Right" })
    character:CreateToggle({ Name = "Noclip", Default = false, Flag = "DemoNoclip" })
    character:CreateToggle({ Name = "Infinite Jump", Default = false, Flag = "DemoInfJump" })
    character:CreatePlayerDropdown({ Name = "Spectate Player" })
    character:CreateTeamDropdown({ Name = "Team" })

    Library:Notify({
        Title = "LouisHub UI Loaded",
        Content = "Tekan RightShift untuk toggle window. Tab Showcase langsung jadi fokus; grup UI Library ada di bagian bawah sidebar.",
        Type = "Success",
        Duration = 4,
    })
    return Window
end

return Library
