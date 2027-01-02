--[[
    Sphinx - Chop Egg (deobfuscated, readable)
    Game: Chop a Tree and Grow an Egg

    Veilcastor v1.0 layer removed:
      - encrypted string table decrypted and inlined
      - arithmetic number obfuscation folded
      - fingerprint / junk functions / SHA-256 verifier dropped
      - return (function(...) ... end)(...) wrapper unwrapped

    The original core's own register/pc VM (P[0..153]) has also been
    decompiled: sphinxCore below is that core with structured control
    flow and semantic names. Everything above it is the plain feature
    and UI-shim code that was already readable.

    Readable pass on the core:
      - remaining vNN registers renamed per scope (144 locals)
      - manual iterator loops restored to for loops
      - UI register temps (options tables, method refs, loop counters)
        split into named locals
      - register-reuse bugs fixed: state.status receivers, anyMutated
        overwritten with an XP number in plantTask, fallenFruit taking
        the preferAbove fruit, chop timeout floor, Player label format
]]
local _uiOk, Sphinx = pcall(function()
    return loadstring(game:HttpGet("https://raw.githubusercontent.com/dam45383-netizen/Loader/refs/heads/main/UI%20LITE"))()
end)
if not _uiOk or type(Sphinx) ~= "table" then
    warn("[Sphinx] UI LITE gagal load")
    return
end
local _iconOk, Icons = pcall(function()
    return loadstring(game:HttpGet("https://raw.githubusercontent.com/dam45383-netizen/Loader/refs/heads/main/Icons.lua"))()
end)
if not _iconOk then
    Icons = nil
end
local IconIndex = {}
if type(Icons) == "table" then
    local function indexIcons(t, depth)
        if type(t) ~= "table" or depth > 2 then
            return
        end
        for key, value in pairs(t) do
            if type(key) == "string" and string.find(key, "/", 1, true) and not string.find(key, "rbx", 1, true) and not string.find(key, "http", 1, true) then
                local base = string.match(key, "([^/]+)$")
                if base and not IconIndex[base] then
                    IconIndex[base] = key
                end
            end
            if type(value) == "string" and string.find(value, "/", 1, true) and not string.find(value, "rbx", 1, true) and not string.find(value, "http", 1, true) then
                local base = string.match(value, "([^/]+)$")
                if base and not IconIndex[base] then
                    IconIndex[base] = value
                end
            elseif type(value) == "table" then
                indexIcons(value, depth + 1)
            end
        end
    end
    indexIcons(Icons, 0)
end
local IconCache = {}
local IconAlias = {
    strawberry = { "strawberry", "berry", "cherry" },
    pear = { "pear", "apple" },
    mango = { "mango", "apple", "citrus" },
    blackberry = { "grape", "berry", "cherry" },
    blueberry = { "berry", "grape", "cherry" },
    raspberry = { "berry", "cherry" },
    pineapple = { "pineapple", "citrus", "apple" },
    watermelon = { "melon", "citrus", "apple" },
    coconut = { "coconut", "apple" },
    kiwi = { "kiwi", "citrus", "apple" },
    plum = { "plum", "grape", "cherry" },
    cherry = {
        "cherry",
        "apple",
        "fruit",
        "strawberry",
        "berry",
        "pear",
        "peach",
        "grape",
        "melon",
        "citrus",
        "banana"
    },
    candy = { "candy", "lollipop", "sweet", "chocolate", "cake", "cookie" },
    gift = { "gift", "present", "package", "box" },
    snowflake = { "snowflake", "snow", "ice", "winter" }
}
local function Icon(name)
    if type(name) ~= "string" or name == "" then
        return nil
    end
    if IconCache[name] then
        return IconCache[name]
    end
    local found = nil
    if type(Icons) == "table" and type(Icons[name]) == "string" and string.find(Icons[name], "rbx", 1, true) then
        found = Icons[name]
    end
    if not found and IconAlias[name] then
        for _, alias in ipairs(IconAlias[name]) do
            if IconIndex[alias] then
                found = IconIndex[alias]
                break
            end
        end
    end
    found = found or name
    IconCache[name] = found
    return found
end
local HoverSpeed = { Value = 150 }
local ResetTeleport = { Active = false, Until = 0 }
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local LocalPlayer = Players.LocalPlayer
local MiscState = { HideDecoration = true, WalkSpeed = nil, JumpPower = nil }
local ServerState = { RejoinAfter = false, TimeRejoin = "30", Deadline = nil, Teleporting = false }
local AutoSellState = { Enabled = false, List = {}, Pending = {}, Started = false }
local TrainUpgradeState = { Enabled = false, Started = false, Remote = nil }
local function startTrainUpgradeLoop()
    if TrainUpgradeState.Started then
        return
    end
    TrainUpgradeState.Started = true
    task.spawn(function()
        while true do
            if TrainUpgradeState.Enabled then
                if not (TrainUpgradeState.Remote and TrainUpgradeState.Remote.Parent) then
                    local eggGame = game:GetService("ReplicatedStorage"):FindFirstChild("EggGame")
                    local remotes = eggGame and eggGame:FindFirstChild("Remotes")
                    TrainUpgradeState.Remote = remotes and remotes:FindFirstChild("TrainUpgrade")
                end
                if TrainUpgradeState.Remote then
                    pcall(function()
                        TrainUpgradeState.Remote:FireServer()
                    end)
                end
            end
            task.wait(1)
        end
    end)
end
local SwingState = { Apply = false, Cooldown = 0.35, Rapid = 1 }
local function swingDelay(normal)
    if SwingState.Apply then
        local cooldown = math.clamp(tonumber(SwingState.Cooldown) or 0.35, 0.01, 0.35)
        local rapid = math.clamp(math.floor(tonumber(SwingState.Rapid) or 1), 1, 5)
        return cooldown / rapid
    end
    return normal
end
local function autoSellMatches(tool)
    local list = AutoSellState.List
    if not next(list) then
        return false
    end
    if tool:GetAttribute("Fruit") == nil then
        return false
    end
    local mut = tostring(tool:GetAttribute("Mutation") or "Normal")
    local parts = {}
    for part in string.gmatch(mut, "[^%+]+") do
        if part ~= "Normal" and part ~= "" then
            parts[#parts + 1] = part
        end
    end
    if #parts == 0 and list["Normal"] then
        return true
    end
    if #parts > 0 and list["Any mutation"] then
        return true
    end
    for _, part in ipairs(parts) do
        if list[part] then
            return true
        end
    end
    local giant = tonumber(tool:GetAttribute("Giant")) or 0
    if giant > 0 and list["Giant"] then
        return true
    end
    return false
end
local function startAutoSellLoop()
    if AutoSellState.Started then
        return
    end
    AutoSellState.Started = true
    task.spawn(function()
        while true do
            if AutoSellState.Enabled and next(AutoSellState.List) then
                local rs = game:GetService("ReplicatedStorage")
                local eggGame = rs:FindFirstChild("EggGame")
                local remotes = eggGame and eggGame:FindFirstChild("Remotes")
                local remote = remotes and remotes:FindFirstChild("Inventory")
                local backpack = LocalPlayer and LocalPlayer:FindFirstChildOfClass("Backpack")
                if remote and backpack then
                    for _, tool in ipairs(backpack:GetChildren()) do
                        if not AutoSellState.Enabled then
                            break
                        end
                        if tool:IsA("Tool") and autoSellMatches(tool) then
                            local last = AutoSellState.Pending[tool]
                            if not last or os.clock() - last >= 5 then
                                AutoSellState.Pending[tool] = os.clock()
                                pcall(function()
                                    remote:FireServer("delete", 1, { fruits = { tool }, pets = {}, eggs = {} }, true)
                                end)
                                task.wait(0.15)
                            end
                        end
                    end
                end
                for tool, last in pairs(AutoSellState.Pending) do
                    if not tool.Parent or os.clock() - last >= 10 then
                        AutoSellState.Pending[tool] = nil
                    end
                end
            end
            task.wait(1)
        end
    end)
end
local function parseRejoinTime(value)
    local text = string.lower(tostring(value or ""))
    local n = tonumber(string.match(text, "[%d%.]+"))
    if not n or n <= 0 then
        return nil
    end
    if string.find(text, "h", 1, true) then
        return n * 3600
    end
    if string.find(text, "s", 1, true) then
        return n
    end
    return n * 60
end
local MiscLoopStarted = false
local function deleteDecoration()
    local scenery = workspace:FindFirstChild("Scenery")
    local mountains = scenery and scenery:FindFirstChild("Mountains")
    if mountains then
        mountains:Destroy()
    end
    local decorNames = { "Decoration", "Decorations", "Decor", "Dressing", "Scenery", "Props", "Environment", "Foliage" }
    local function cleanZone(zone)
        if not zone then
            return
        end
        for _, name in ipairs(decorNames) do
            local obj = zone:FindFirstChild(name)
            if obj then
                obj:Destroy()
            end
        end
    end
    local lobby = workspace:FindFirstChild("Lobby")
    local treeZones = lobby and lobby:FindFirstChild("TreeZones")
    if treeZones then
        for _, zone in ipairs(treeZones:GetChildren()) do
            cleanZone(zone)
        end
    end
    local gameWorld = workspace:FindFirstChild("GameWorld")
    local zones = gameWorld and gameWorld:FindFirstChild("Zones")
    if zones then
        for _, zone in ipairs(zones:GetChildren()) do
            cleanZone(zone)
        end
    end
end
local WebhookState = {
    Enabled = false,
    Url = "",
    Username = "Sphinx User",
    Mutation = {},
    PingMode = "None",
    PingId = "",
    Color = "Purple",
    MinGiant = 0,
    Cooldown = 2,
    SessionEvery = 30,
    NotifyFruit = true,
    NotifyNormalFruit = false,
    NotifyTree = true,
    NotifyHatch = true,
    NotifyFeed = false,
    NotifySell = false,
    NotifySession = false,
    IncludeStats = true,
    IncludePlayer = true,
    LastSent = 0,
    Sending = false,
    Watcher = false
}
local function webhookColor()
    local colors = {
        Purple = 0xA78BFA,
        Black = 0x0B0B0F,
        White = 0xFFFFFF,
        Green = 0x57F287,
        Gold = 0xFEE75C,
        Red = 0xED4245
    }
    return colors[WebhookState.Color] or colors.Purple
end
local function webhookStatsFields(state)
    return {
        { name = "Fruits", value = tostring(state.fruits or 0), inline = true },
        { name = "Fed", value = tostring(state.fed or 0), inline = true },
        { name = "Hatched", value = tostring(state.hatched or 0), inline = true },
        { name = "Taken", value = tostring(state.taken or 0), inline = true },
        { name = "Sold", value = tostring(state.sold or 0), inline = true }
    }
end
local function webhookFields(state, extra)
    local fields = {}
    if WebhookState.IncludePlayer then
        local playerText = LocalPlayer and (tostring(LocalPlayer.DisplayName) .. " (@" .. tostring(LocalPlayer.Name) .. ")") or "-"
        fields[#fields + 1] = { name = "Player", value = playerText, inline = true }
    end
    if extra then
        for _, field in ipairs(extra) do
            fields[#fields + 1] = field
        end
    end
    if WebhookState.IncludeStats then
        for _, field in ipairs(webhookStatsFields(state)) do
            fields[#fields + 1] = field
        end
    end
    return fields
end
local function sendWebhook(title, description, fields, force)
    local url = string.gsub(tostring(WebhookState.Url or ""), "%s", "")
    if url == "" or not (string.find(url, "discord.com/api/webhooks", 1, true) or string.find(url, "discordapp.com/api/webhooks", 1, true)) then
        if force then
            warn("[Sphinx] Webhook URL tidak valid")
        end
        return false
    end
    if not force and not WebhookState.Enabled then
        return false
    end
    task.spawn(function()
        while WebhookState.Sending do
            task.wait(0.2)
        end
        WebhookState.Sending = true
        local waitFor = (tonumber(WebhookState.Cooldown) or 0) - (os.clock() - WebhookState.LastSent)
        if waitFor > 0 then
            task.wait(waitFor)
        end
        local pingId = string.gsub(tostring(WebhookState.PingId or ""), "%D", "")
        local content = nil
        if WebhookState.PingMode == "Everyone" then
            content = "@everyone"
        elseif WebhookState.PingMode == "User" and pingId ~= "" then
            content = "<@" .. pingId .. ">"
        elseif WebhookState.PingMode == "Role" and pingId ~= "" then
            content = "<@&" .. pingId .. ">"
        end
        local payload = {
            username = (WebhookState.Username ~= "" and WebhookState.Username or "Sphinx User"),
            content = content,
            allowed_mentions = { parse = { "users", "roles", "everyone" } },
            embeds = {
                {
                    title = title,
                    description = description,
                    color = webhookColor(),
                    fields = fields,
                    timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
                    footer = { text = "Sphinx - BornToLead" }
                }
            }
        }
        local req = (syn and syn.request) or request or http_request or (http and http.request)
        if type(req) == "function" then
            local ok, res = pcall(function()
                return req({
                    Url = url,
                    Method = "POST",
                    Headers = { ["Content-Type"] = "application/json" },
                    Body = game:GetService("HttpService"):JSONEncode(payload)
                })
            end)
            if not ok then
                warn("[Sphinx] Webhook gagal: " .. tostring(res))
            elseif type(res) == "table" and tonumber(res.StatusCode) and tonumber(res.StatusCode) >= 400 then
                warn("[Sphinx] Webhook HTTP " .. tostring(res.StatusCode))
            end
        else
            warn("[Sphinx] Executor tidak punya request")
        end
        WebhookState.LastSent = os.clock()
        WebhookState.Sending = false
    end)
    return true
end
local function webhookMutationMatch(status, mutationNames)
    local giant = tonumber(string.match(status, "Giant (%d+)%%")) or 0
    if WebhookState.MinGiant > 0 and giant < WebhookState.MinGiant then
        return false, nil, giant
    end
    local found = nil
    for _, name in ipairs(mutationNames) do
        if string.find(status, name, 1, true) then
            found = name
            break
        end
    end
    local selected = WebhookState.Mutation or {}
    if #selected == 0 then
        return found ~= nil or giant > 0, found, giant
    end
    for _, sel in ipairs(selected) do
        if sel == "Any mutation" and found then
            return true, found, giant
        end
        if sel == "Giant" and giant > 0 then
            return true, found, giant
        end
        if sel == found then
            return true, found, giant
        end
    end
    return false, found, giant
end
local function startWebhookWatcher(state, mutationNames)
    if WebhookState.Watcher then
        return
    end
    WebhookState.Watcher = true
    local names = {}
    for _, name in ipairs(mutationNames or {}) do
        names[#names + 1] = tostring(name)
    end
    table.sort(names, function(a, b)
        return #a > #b
    end)
    task.spawn(function()
        local lastStatus = ""
        local lastTarget = ""
        local lastTreeSent, lastTreeAt = "", 0
        local lastFruits, lastFed, lastHatched, lastSold = state.fruits or 0, state.fed or 0, state.hatched or 0, state.sold or 0
        local lastSession = os.clock()
        while true do
            local status = tostring(state.status or "")
            if status ~= lastStatus then
                if string.sub(status, 1, 8) == "Grabbing" or string.sub(status, 1, 8) == "Chopping" then
                    lastTarget = status
                end
                if WebhookState.NotifyTree and string.sub(status, 1, 8) == "Chopping" then
                    local match, mutation, giant = webhookMutationMatch(status, names)
                    if match and not (status == lastTreeSent and os.clock() - lastTreeAt < 60) then
                        lastTreeSent, lastTreeAt = status, os.clock()
                        sendWebhook("Mutated Tree", status, webhookFields(state, {
                            { name = "Mutation", value = tostring(mutation or "-"), inline = true },
                            { name = "Giant", value = tostring(giant) .. "%", inline = true }
                        }))
                    end
                end
                lastStatus = status
            end
            local fruits, fed, hatched, sold = state.fruits or 0, state.fed or 0, state.hatched or 0, state.sold or 0
            if fruits > lastFruits then
                local match, mutation, giant = webhookMutationMatch(lastTarget, names)
                if WebhookState.NotifyFruit and (match or WebhookState.NotifyNormalFruit) then
                    sendWebhook("Fruit Obtained", lastTarget ~= "" and lastTarget or "Fruit obtained", webhookFields(state, {
                        { name = "Mutation", value = tostring(mutation or "Normal"), inline = true },
                        { name = "Giant", value = tostring(giant) .. "%", inline = true },
                        { name = "Amount", value = tostring(fruits - lastFruits), inline = true }
                    }))
                end
            end
            if hatched > lastHatched and WebhookState.NotifyHatch then
                sendWebhook("Egg Hatched", "Hatched " .. tostring(hatched - lastHatched) .. " egg(s)", webhookFields(state))
            end
            if fed > lastFed and WebhookState.NotifyFeed then
                sendWebhook("Fruit Fed", "Fed " .. tostring(fed - lastFed) .. " fruit(s)", webhookFields(state))
            end
            if sold > lastSold and WebhookState.NotifySell then
                sendWebhook("Pet Sold", "Sold " .. tostring(sold - lastSold) .. " pet(s)", webhookFields(state))
            end
            lastFruits, lastFed, lastHatched, lastSold = fruits, fed, hatched, sold
            if WebhookState.NotifySession and WebhookState.SessionEvery > 0 then
                if os.clock() - lastSession >= WebhookState.SessionEvery * 60 then
                    lastSession = os.clock()
                    sendWebhook("Sphinx Session", "Session update", webhookFields(state))
                end
            else
                lastSession = os.clock()
            end
            task.wait(0.5)
        end
    end)
end
local function buildWebhookTab(tab, mutationNames, state)
    tab:CreateSection("Webhook")
    tab:CreateToggle({
        Name = "Enabled",
        Desc = "Send Discord webhook notifications",
        Default = false,
        Flag = "CT2WebhookEnabled",
        Callback = function(v)
            WebhookState.Enabled = v == true
        end
    })
    tab:CreateInput({
        Name = "Webhook URL",
        Desc = "Discord webhook URL, saved in your Sphinx config",
        Default = "",
        Flag = "CT2WebhookUrl",
        Callback = function(v)
            WebhookState.Url = tostring(v or "")
        end
    })
    tab:CreateInput({
        Name = "Webhook Username",
        Desc = "Name shown on Discord messages. Empty = Sphinx User",
        Default = "Sphinx User",
        Flag = "CT2WebhookUsername",
        Callback = function(v)
            local _n = string.gsub(tostring(v or ""), "^%s*(.-)%s*$", "%1")
            WebhookState.Username = string.sub(_n, 1, 80)
        end
    })
    tab:CreateButton({
        Name = "Test Webhook",
        Desc = "Send a test embed now, even if Enabled is off",
        Icon = "send",
        Callback = function()
            local sel = WebhookState.Mutation or {}
            sendWebhook("Sphinx Webhook Test", "Webhook connected.", webhookFields(state, {
                {
                    name = "Mutation",
                    value = #sel > 0 and table.concat(sel, ", ") or "Any mutation / Giant",
                    inline = false
                }
            }), true)
        end
    })
    local mutationOptions = { "Any mutation", "Giant" }
    for _, name in ipairs(mutationNames or {}) do
        mutationOptions[#mutationOptions + 1] = tostring(name)
    end
    tab:CreateDropdown({
        Name = "Mutation",
        Desc = "Only notify for these mutations. Empty = any mutation or Giant",
        Options = mutationOptions,
        Default = {},
        Multi = true,
        Flag = "CT2WebhookMutation",
        Callback = function(v)
            WebhookState.Mutation = type(v) == "table" and v or {}
        end
    })
    tab:CreateInput({
        Name = "Min Giant",
        Desc = "Minimum Giant % to notify, 0 = no minimum",
        Default = "0",
        Numeric = true,
        Flag = "CT2WebhookMinGiant",
        Callback = function(v)
            WebhookState.MinGiant = math.clamp(tonumber(v) or 0, 0, 100000)
        end
    })
    tab:CreateToggle({
        Name = "Notify Fruit",
        Desc = "Fruit obtained matching the Mutation filter",
        Default = true,
        Flag = "CT2WebhookFruit",
        Callback = function(v)
            WebhookState.NotifyFruit = v == true
        end
    })
    tab:CreateToggle({
        Name = "Notify Normal Fruit",
        Desc = "Also notify normal fruits with no mutation",
        Default = false,
        Flag = "CT2WebhookNormalFruit",
        Callback = function(v)
            WebhookState.NotifyNormalFruit = v == true
        end
    })
    tab:CreateToggle({
        Name = "Notify Tree",
        Desc = "Mutated tree started chopping, matching the Mutation filter",
        Default = true,
        Flag = "CT2WebhookTree",
        Callback = function(v)
            WebhookState.NotifyTree = v == true
        end
    })
    tab:CreateToggle({
        Name = "Notify Hatch",
        Desc = "Egg hatched",
        Default = true,
        Flag = "CT2WebhookHatch",
        Callback = function(v)
            WebhookState.NotifyHatch = v == true
        end
    })
    tab:CreateToggle({
        Name = "Notify Feed",
        Desc = "Fruit fed to an egg",
        Default = false,
        Flag = "CT2WebhookFeed",
        Callback = function(v)
            WebhookState.NotifyFeed = v == true
        end
    })
    tab:CreateToggle({
        Name = "Notify Sell",
        Desc = "Pet sold",
        Default = false,
        Flag = "CT2WebhookSell",
        Callback = function(v)
            WebhookState.NotifySell = v == true
        end
    })
    tab:CreateToggle({
        Name = "Notify Session",
        Desc = "Periodic session stats",
        Default = false,
        Flag = "CT2WebhookSession",
        Callback = function(v)
            WebhookState.NotifySession = v == true
        end
    })
    tab:CreateInput({
        Name = "Session Every",
        Desc = "Minutes between session notifications",
        Default = "30",
        Numeric = true,
        Flag = "CT2WebhookSessionEvery",
        Callback = function(v)
            WebhookState.SessionEvery = math.clamp(tonumber(v) or 30, 1, 1440)
        end
    })
    tab:CreateButton({
        Name = "Send Session Now",
        Desc = "Send current session stats now",
        Icon = "activity",
        Callback = function()
            sendWebhook("Sphinx Session", "Current session stats.", webhookFields(state, webhookStatsFields(state)), true)
        end
    })
    tab:CreateDropdown({
        Name = "Ping Mode",
        Desc = "Who gets pinged on every notification",
        Options = { "None", "User", "Role", "Everyone" },
        Default = "None",
        Flag = "CT2WebhookPingMode",
        Callback = function(v)
            WebhookState.PingMode = tostring(v or "None")
        end
    })
    tab:CreateInput({
        Name = "Ping ID",
        Desc = "Discord user ID or role ID for Ping Mode",
        Default = "",
        Numeric = true,
        Flag = "CT2WebhookPingId",
        Callback = function(v)
            WebhookState.PingId = string.gsub(tostring(v or ""), "%D", "")
        end
    })
    tab:CreateDropdown({
        Name = "Embed Color",
        Desc = "Color bar on the Discord embed",
        Options = { "Purple", "Black", "White", "Green", "Gold", "Red" },
        Default = "Purple",
        Flag = "CT2WebhookColor",
        Callback = function(v)
            WebhookState.Color = tostring(v or "Purple")
        end
    })
    tab:CreateToggle({
        Name = "Include Player",
        Desc = "Add your Roblox name to every embed",
        Default = true,
        Flag = "CT2WebhookPlayer",
        Callback = function(v)
            WebhookState.IncludePlayer = v == true
        end
    })
    tab:CreateToggle({
        Name = "Include Stats",
        Desc = "Add session counters to every embed",
        Default = true,
        Flag = "CT2WebhookStats",
        Callback = function(v)
            WebhookState.IncludeStats = v == true
        end
    })
    tab:CreateInput({
        Name = "Cooldown",
        Desc = "Minimum seconds between webhook sends",
        Default = "2",
        Numeric = true,
        Flag = "CT2WebhookCooldown",
        Callback = function(v)
            WebhookState.Cooldown = math.clamp(tonumber(v) or 2, 0, 60)
        end
    })
    startWebhookWatcher(state, mutationNames)
end
local function startMiscLoop()
    if MiscLoopStarted then
        return
    end
    MiscLoopStarted = true
    task.spawn(function()
        local lastDecor = 0
        while true do
            if MiscState.HideDecoration and os.clock() - lastDecor >= 2 then
                lastDecor = os.clock()
                pcall(deleteDecoration)
            end
            if MiscState.WalkSpeed or MiscState.JumpPower then
                local character = LocalPlayer and LocalPlayer.Character
                local humanoid = character and character:FindFirstChildOfClass("Humanoid")
                if humanoid then
                    if MiscState.WalkSpeed then
                        pcall(function()
                            humanoid.WalkSpeed = MiscState.WalkSpeed
                        end)
                    end
                    if MiscState.JumpPower then
                        pcall(function()
                            humanoid.UseJumpPower = true
                            humanoid.JumpPower = MiscState.JumpPower
                        end)
                    end
                end
            end
            task.wait(0.1)
        end
    end)
end
MiscState.HideDecoration = true
startMiscLoop()
pcall(deleteDecoration)
local function ForceHideDecoration()
    MiscState.HideDecoration = true
    startMiscLoop()
    pcall(deleteDecoration)
    task.spawn(function()
        task.wait(2)
        MiscState.HideDecoration = true
        pcall(deleteDecoration)
    end)
end
local function distXZ(a, b)
    local dx = a.X - b.X
    local dz = a.Z - b.Z
    return math.sqrt(dx * dx + dz * dz)
end
local function characterParts()
    local character = LocalPlayer and LocalPlayer.Character
    if not character then
        return nil, nil, nil
    end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    return character, humanoid, root
end
local function hideHealth(character)
    pcall(function()
        StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
    end)
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        pcall(function()
            humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
        end)
    end
end
pcall(function()
    local env = getgenv and getgenv() or _G
    if env and not env.SphinxHideHealth then
        LocalPlayer.CharacterAdded:Connect(function(character)
            task.wait(0.1)
            hideHealth(character)
        end)
        env.SphinxHideHealth = true
    end
end)
hideHealth(LocalPlayer and LocalPlayer.Character)
local SupportPlatformEnv = (getgenv and getgenv()) or _G
local SupportPlatformState = SupportPlatformEnv.SphinxSupportPlatformState
if type(SupportPlatformState) ~= "table" then
    SupportPlatformState = {}
    SupportPlatformEnv.SphinxSupportPlatformState = SupportPlatformState
end
local _, _, supportInitialRoot = characterParts()
local supportInitialRootY = supportInitialRoot and supportInitialRoot.Position.Y or nil
if SupportPlatformState.Connection then
    pcall(function()
        SupportPlatformState.Connection:Disconnect()
    end)
    SupportPlatformState.Connection = nil
end
if SupportPlatformState.Part then
    pcall(function()
        SupportPlatformState.Part:Destroy()
    end)
    SupportPlatformState.Part = nil
end
local function startSupportPlatform(capturedRootY)
    local root = nil
    if not capturedRootY then
        local character = LocalPlayer and (LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait())
        root = character and character:WaitForChild("HumanoidRootPart", 10)
        if not root then
            return
        end
        capturedRootY = root.Position.Y
    end
    local platformY = capturedRootY - 3.5
    SupportPlatformState.Y = platformY
    SupportPlatformState.CapturedRootY = capturedRootY
    local part = Instance.new("Part")
    part.Name = "SphinxSupportPlatform"
    part.Size = Vector3.new(12, 1, 12)
    part.Anchored = true
    part.CanCollide = true
    part.CanTouch = false
    part.CanQuery = false
    part.CastShadow = false
    part.Transparency = 0.65
    part.Material = Enum.Material.SmoothPlastic
    part.Color = Color3.fromRGB(11, 11, 15)
    local _, _, currentRoot = characterParts()
    local startRoot = currentRoot or root
    part.CFrame = CFrame.new(startRoot and startRoot.Position.X or 0, platformY, startRoot and startRoot.Position.Z or 0)
    part.Parent = workspace
    SupportPlatformState.Part = part
    SupportPlatformState.Connection = game:GetService("RunService").Stepped:Connect(function()
        if not part.Parent then
            part.Parent = workspace
        end
        local _, _, followRoot = characterParts()
        if followRoot then
            part.CFrame = CFrame.new(followRoot.Position.X, platformY, followRoot.Position.Z)
        end
    end)
end
if supportInitialRootY then
    startSupportPlatform(supportInitialRootY)
else
    task.spawn(startSupportPlatform, nil)
end
local SphinxStateRef = nil
local function ResetTeleportTo(target)
    local function closeEnough(limit)
        local _, _, root = characterParts()
        return root ~= nil and distXZ(root.Position, target) <= (limit or 8)
    end
    if closeEnough(8) then
        return true
    end
    if ResetTeleport.Active then
        local waitUntil = os.clock() + 10
        while ResetTeleport.Active and os.clock() < waitUntil do
            task.wait(0.05)
        end
        if closeEnough(12) then
            return true
        end
    end
    ResetTeleport.Active = true
    local function finish(ok)
        ResetTeleport.Until = os.clock() + 2
        ResetTeleport.Active = false
        return ok
    end
    task.wait(1.5)
    if closeEnough(8) then
        return finish(true)
    end
    for attempt = 1, 3 do
        if SphinxStateRef and attempt > 1 then
            SphinxStateRef.status = "Teleport retry " .. attempt .. "/3"
        end
        local character, humanoid, root = characterParts()
        if root and distXZ(root.Position, target) <= 8 then
            return finish(true)
        end
        if character and humanoid then
            local oldCharacter = character
            local wasAlive = humanoid.Health > 0
            pcall(function()
                humanoid.Health = 0
            end)
            task.wait(0.1)
            if humanoid.Parent and humanoid.Health > 0 then
                pcall(function()
                    character:BreakJoints()
                end)
            end
            task.wait(0.2)
            local _, h2 = characterParts()
            if h2 and h2.Health > 0 and LocalPlayer.Character == oldCharacter then
                pcall(function()
                    h2:ChangeState(Enum.HumanoidStateType.Dead)
                end)
            end
            local killAt = os.clock()
            local deadline = killAt + 8
            local sawDead = not wasAlive
            local newCharacter, newRoot = nil, nil
            while os.clock() < deadline do
                task.wait(0.03)
                local current = LocalPlayer.Character
                if current then
                    local cr = current:FindFirstChild("HumanoidRootPart")
                    local ch = current:FindFirstChildOfClass("Humanoid")
                    if ch and ch.Health <= 0 then
                        sawDead = true
                    end
                    if cr and ch and ch.Health > 0 and (current ~= oldCharacter or sawDead) then
                        newCharacter, newRoot = current, cr
                        break
                    end
                    if os.clock() - killAt > 2 and not sawDead and current == oldCharacter and ch and ch.Health > 0 then
                        break
                    end
                end
            end
            if newRoot then
                hideHealth(newCharacter)
                for _ = 1, 2 do
                    local pinUntil = os.clock() + 1.2
                    while os.clock() < pinUntil do
                        if newRoot.Parent then
                            newRoot.CFrame = CFrame.new(target)
                            newRoot.AssemblyLinearVelocity = Vector3.zero
                            newRoot.AssemblyAngularVelocity = Vector3.zero
                        end
                        task.wait(0.03)
                    end
                    task.wait(0.25)
                    if closeEnough(12) then
                        return finish(true)
                    end
                    local _, _, r3 = characterParts()
                    if r3 then
                        newRoot = r3
                    end
                end
            end
        else
            task.wait(1)
        end
    end
    local _, humanoid, root = characterParts()
    if humanoid and root and humanoid.Health > 0 then
        if SphinxStateRef then
            SphinxStateRef.status = "Teleport failed, walking"
        end
        local speed = math.max(humanoid.WalkSpeed, 16)
        local deadline = os.clock() + math.min(30, distXZ(root.Position, target) / speed + 8)
        local lastPos, lastMove = root.Position, os.clock()
        while os.clock() < deadline do
            local _, h, r = characterParts()
            if not h or not r or h.Health <= 0 then
                break
            end
            if distXZ(r.Position, target) <= 8 then
                return finish(true)
            end
            h:MoveTo(Vector3.new(target.X, r.Position.Y, target.Z))
            task.wait(1)
            local _, _, r2 = characterParts()
            if r2 then
                if distXZ(r2.Position, lastPos) > 2 then
                    lastPos, lastMove = r2.Position, os.clock()
                elseif os.clock() - lastMove > 4 then
                    break
                end
            end
        end
    end
    return finish(closeEnough(12))
end
local TravelEnv = (getgenv and getgenv()) or _G
local TravelState = TravelEnv.SphinxTravelFarState
if type(TravelState) ~= "table" then
    TravelState = { Busy = false }
    TravelEnv.SphinxTravelFarState = TravelState
end
TravelState.Method = "Reset"
TravelState.Busy = false
do
    local playerGui = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local oldGui = playerGui and playerGui:FindFirstChild("SphinxTravelFarGui")
    if oldGui then
        oldGui:Destroy()
    end
end
local function targetClose(target, limit)
    local _, _, root = characterParts()
    return root ~= nil and distXZ(root.Position, target) <= (limit or 8)
end
local function SetTravelMethod(value)
    local method = value == "Walk" and "Walk" or "Reset"
    TravelState.Method = method
    return method
end
local function WalkPlanRoute(viaPoints, agentRadius)
    local character, _, root = characterParts()
    if not root then
        return nil, 0, false
    end
    local PathfindingService = game:GetService("PathfindingService")
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.FilterDescendantsInstances = character and { character } or {}
    rayParams.RespectCanCollide = true
    rayParams.IgnoreWater = true
    local function segmentClear(a, b)
        local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
        local dist = flat.Magnitude
        if dist < 2 then
            return true
        end
        local dir = flat.Unit
        local perp = Vector3.new(-dir.Z, 0, dir.X)
        for _, off in ipairs({ 0, 1.2, -1.2 }) do
            local origin = Vector3.new(a.X + perp.X * off, a.Y + 2, a.Z + perp.Z * off)
            local hit = workspace:Raycast(origin, Vector3.new(dir.X * (dist - 1), b.Y - a.Y, dir.Z * (dist - 1)), rayParams)
            if hit then
                return false
            end
        end
        local steps = math.clamp(math.floor(dist / 14), 1, 8)
        for i = 1, steps do
            local t = i / (steps + 1)
            local px, pz = a.X + (b.X - a.X) * t, a.Z + (b.Z - a.Z) * t
            local py = a.Y + (b.Y - a.Y) * t
            if not workspace:Raycast(Vector3.new(px, py + 4, pz), Vector3.new(0, -9, 0), rayParams) then
                return false
            end
        end
        return true
    end
    local function smoothPoints(raw)
        if #raw <= 2 then
            return raw
        end
        local out = { raw[1] }
        local anchor = 1
        while anchor < #raw do
            local limit = math.min(#raw, anchor + 12)
            for k = anchor + 1, limit do
                if raw[k].Jump or math.abs(raw[k].Pos.Y - raw[k - 1].Pos.Y) > 3 then
                    limit = k
                    break
                end
            end
            local chosen = anchor + 1
            for j = limit, anchor + 2, -1 do
                if segmentClear(raw[anchor].Pos, raw[j].Pos) then
                    chosen = j
                    break
                end
            end
            out[#out + 1] = raw[chosen]
            anchor = chosen
        end
        return out
    end
    local function planLeg(fromPos, toPoint)
        local radii = agentRadius < 2.5 and { agentRadius, 2.5 } or { agentRadius }
        for _, radius in ipairs(radii) do
            local path
            local ok = pcall(function()
                path = PathfindingService:CreatePath({ AgentRadius = radius, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 16 })
                path:ComputeAsync(fromPos + Vector3.new(0, 2, 0), toPoint)
            end)
            if ok and path and path.Status == Enum.PathStatus.Success then
                local pts = path:GetWaypoints()
                local raw = { { Pos = fromPos, Jump = false } }
                for i = 2, #pts do
                    raw[#raw + 1] = { Pos = pts[i].Position, Jump = pts[i].Action == Enum.PathWaypointAction.Jump }
                end
                if #raw == 1 then
                    raw[#raw + 1] = { Pos = toPoint, Jump = false }
                end
                raw[#raw].Pos = Vector3.new(toPoint.X, raw[#raw].Pos.Y, toPoint.Z)
                return smoothPoints(raw), true
            end
        end
        return { { Pos = fromPos, Jump = false }, { Pos = toPoint, Jump = false } }, false
    end
    local startPos = Vector3.new(root.Position.X, root.Position.Y - 3, root.Position.Z)
    local route = { { Pos = startPos, Jump = false } }
    local cursor, allPathOk = startPos, true
    for _, via in ipairs(viaPoints) do
        local leg, pathOk = planLeg(cursor, via)
        if not pathOk then
            allPathOk = false
        end
        for i = 2, #leg do
            route[#route + 1] = leg[i]
        end
        cursor = route[#route].Pos
    end
    local length = 0
    for i = 2, #route do
        length = length + distXZ(route[i - 1].Pos, route[i].Pos)
    end
    return route, length, allPathOk
end
local function WalkRoute(viaPoints, token, tokenValid, speedOverride, arriveRadius, useLaneCandidate)
    local target = viaPoints[#viaPoints]
    arriveRadius = arriveRadius or 4
    if targetClose(target, arriveRadius) then
        return true
    end
    if TravelState.Busy then
        local waitUntil = os.clock() + 10
        while TravelState.Busy and os.clock() < waitUntil do
            task.wait(0.05)
        end
        if targetClose(target, arriveRadius + 2) then
            return true
        end
        if TravelState.Busy then
            return false
        end
    end
    local _, humanoid0, root0 = characterParts()
    if not root0 or not humanoid0 or humanoid0.Health <= 0 then
        return false
    end
    local originalSpeed = humanoid0.WalkSpeed
    local speed = speedOverride or math.max(tonumber(originalSpeed) or 16, 8)
    TravelState.Busy = true
    if useLaneCandidate and SphinxStateRef then
        SphinxStateRef.status = "Walk: planning fastest route"
    end
    local route, routeLength, pathOk
    if useLaneCandidate and #viaPoints > 1 then
        local directRoute, directLength, directOk = WalkPlanRoute({ target }, 1.5)
        if tokenValid and not tokenValid(token) then
            TravelState.Busy = false
            return false
        end
        local laneRoute, laneLength, laneOk = WalkPlanRoute(viaPoints, 1.5)
        if directOk and (not laneOk or directLength <= laneLength) then
            route, routeLength, pathOk = directRoute, directLength, directOk
        else
            route, routeLength, pathOk = laneRoute, laneLength, laneOk
        end
    else
        route, routeLength, pathOk = WalkPlanRoute(viaPoints, 1.5)
    end
    if not route or #route < 2 then
        TravelState.Busy = false
        return false
    end
    if tokenValid and not tokenValid(token) then
        TravelState.Busy = false
        return false
    end
    if useLaneCandidate and SphinxStateRef then
        SphinxStateRef.status = "Walk: route " .. math.floor(routeLength) .. " studs"
    end
    if speedOverride then
        humanoid0.WalkSpeed = speed
    end
    local cum = { 0 }
    local function buildCum()
        cum = { 0 }
        for i = 2, #route do
            cum[i] = cum[i - 1] + distXZ(route[i - 1].Pos, route[i].Pos)
        end
        routeLength = cum[#route]
    end
    buildCum()
    local function pointAt(d)
        if d >= routeLength then
            return route[#route].Pos
        end
        for i = 2, #route do
            if d <= cum[i] then
                local segLen = math.max(cum[i] - cum[i - 1], 0.001)
                local t = (d - cum[i - 1]) / segLen
                return route[i - 1].Pos:Lerp(route[i].Pos, t)
            end
        end
        return route[#route].Pos
    end
    local lookahead = math.clamp(speed * 0.3, 9, 22)
    local cornerReach = math.clamp(speed * 0.08, 3, 6)
    local segIndex, progress, bestProgress, lastProgressAt = 1, 0, 0, os.clock()
    local replans, offRouteSince, jumpCooldownUntil = 0, nil, 0
    local lastCarrot, lastIssue, lastRayAt = nil, 0, 0
    local walkRayParams = RaycastParams.new()
    walkRayParams.FilterType = Enum.RaycastFilterType.Exclude
    walkRayParams.RespectCanCollide = true
    walkRayParams.IgnoreWater = true
    local function jumpReach(humanoid)
        local gravity = math.max(workspace.Gravity, 1)
        local apexTime, jumpHeight
        if humanoid.UseJumpPower then
            apexTime = humanoid.JumpPower / gravity
            jumpHeight = humanoid.JumpPower * humanoid.JumpPower / (2 * gravity)
        else
            jumpHeight = humanoid.JumpHeight
            apexTime = math.sqrt(2 * math.max(jumpHeight, 0) / gravity)
        end
        return math.clamp(speed * apexTime, 4, 22), jumpHeight
    end
    local function tryJump(humanoid)
        if os.clock() < jumpCooldownUntil then
            return false
        end
        if humanoid.FloorMaterial == Enum.Material.Air then
            return false
        end
        local state = humanoid:GetState()
        if state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall then
            return false
        end
        humanoid.Jump = true
        jumpCooldownUntil = os.clock() + 0.35
        return true
    end
    local deadline = os.clock() + math.clamp(routeLength / speed + 20, 25, 300)
    local arrived = false
    while os.clock() < deadline do
        if tokenValid and not tokenValid(token) then
            break
        end
        local character, humanoid, root = characterParts()
        if not root or not humanoid or humanoid.Health <= 0 then
            break
        end
        if speedOverride and humanoid.WalkSpeed ~= speed then
            humanoid.WalkSpeed = speed
        end
        if distXZ(root.Position, target) <= arriveRadius then
            arrived = true
            break
        end
        while segIndex < #route - 1 do
            local a, b = route[segIndex].Pos, route[segIndex + 1].Pos
            local abx, abz = b.X - a.X, b.Z - a.Z
            local lenSq = abx * abx + abz * abz
            local t = lenSq > 0 and ((root.Position.X - a.X) * abx + (root.Position.Z - a.Z) * abz) / lenSq or 1
            if t >= 0.98 or distXZ(root.Position, b) <= cornerReach then
                segIndex = segIndex + 1
            else
                break
            end
        end
        local a, b = route[segIndex].Pos, route[segIndex + 1].Pos
        local abx, abz = b.X - a.X, b.Z - a.Z
        local lenSq = math.max(abx * abx + abz * abz, 0.001)
        local t = math.clamp(((root.Position.X - a.X) * abx + (root.Position.Z - a.Z) * abz) / lenSq, 0, 1)
        progress = cum[segIndex] + t * (cum[segIndex + 1] - cum[segIndex])
        local offRoute = distXZ(root.Position, Vector3.new(a.X + abx * t, root.Position.Y, a.Z + abz * t))
        if progress > bestProgress + 3 then
            bestProgress, lastProgressAt = progress, os.clock()
        end
        if offRoute > 20 then
            offRouteSince = offRouteSince or os.clock()
        else
            offRouteSince = nil
        end
        local stuck = os.clock() - lastProgressAt > 2.2 and routeLength - progress > arriveRadius + 4
        local lost = offRouteSince and os.clock() - offRouteSince > 0.8
        if (stuck or lost) and replans < 2 then
            replans = replans + 1
            local wider = replans == 1 and 2.5 or 3.5
            local newRoute, newLength, newOk = WalkPlanRoute({ target }, wider)
            if not newOk and useLaneCandidate and #viaPoints > 1 then
                local laneRoute, laneLength, laneOk = WalkPlanRoute(viaPoints, wider)
                if laneOk then
                    newRoute, newLength, newOk = laneRoute, laneLength, laneOk
                end
            end
            if newRoute and #newRoute >= 2 then
                route, routeLength, pathOk = newRoute, newLength, newOk
                buildCum()
                segIndex, progress, bestProgress, lastProgressAt = 1, 0, 0, os.clock()
                offRouteSince, lastCarrot = nil, nil
                deadline = os.clock() + math.clamp(routeLength / speed + 20, 25, 300)
                tryJump(humanoid)
            else
                lastProgressAt = os.clock()
            end
        else
            local carrot = pointAt(math.min(progress + lookahead, routeLength))
            local reachDist, jumpHeight = jumpReach(humanoid)
            local nextPoint = route[segIndex + 1]
            if nextPoint.Jump and distXZ(root.Position, nextPoint.Pos) <= reachDist then
                tryJump(humanoid)
            end
            local flat = Vector3.new(carrot.X - root.Position.X, 0, carrot.Z - root.Position.Z)
            if flat.Magnitude > 1 and os.clock() - lastRayAt >= 0.05 then
                lastRayAt = os.clock()
                walkRayParams.FilterDescendantsInstances = character and { character } or {}
                local feetY = root.Position.Y - (humanoid.HipHeight + root.Size.Y / 2)
                local origin = Vector3.new(root.Position.X, feetY + 1.2, root.Position.Z)
                local hit = workspace:Raycast(origin, flat.Unit * reachDist, walkRayParams)
                if hit and hit.Instance:IsA("BasePart") then
                    local top = -math.huge
                    local cf, sz = hit.Instance.CFrame, hit.Instance.Size
                    for _, x in ipairs({ -0.5, 0.5 }) do
                        for _, y in ipairs({ -0.5, 0.5 }) do
                            for _, z in ipairs({ -0.5, 0.5 }) do
                                top = math.max(top, (cf * Vector3.new(sz.X * x, sz.Y * y, sz.Z * z)).Y)
                            end
                        end
                    end
                    local obstacleHeight = top - feetY
                    if obstacleHeight > 1.1 and obstacleHeight < jumpHeight * 0.85 then
                        tryJump(humanoid)
                    end
                end
            end
            if not lastCarrot or distXZ(lastCarrot, carrot) > 0.5 or os.clock() - lastIssue >= 0.1 then
                lastCarrot, lastIssue = carrot, os.clock()
                humanoid:MoveTo(carrot)
            end
        end
        task.wait()
    end
    local _, humanoid, root = characterParts()
    if humanoid and root then
        humanoid:MoveTo(root.Position)
    end
    if speedOverride and humanoid == humanoid0 then
        humanoid.WalkSpeed = originalSpeed
    end
    TravelState.Busy = false
    return arrived or targetClose(target, arriveRadius + 2)
end
local function WalkToTarget(target, token, tokenValid, speedOverride, arriveRadius)
    return WalkRoute({ target }, token, tokenValid, speedOverride, arriveRadius, false)
end
local function HoverGlideTo(target, heightY, validFn, speedValue, arriveRadius)
    arriveRadius = arriveRadius or 4
    local character, humanoid, root = characterParts()
    if not character or not humanoid or not root or humanoid.Health <= 0 then
        return false
    end
    if distXZ(root.Position, target) <= arriveRadius then
        return true
    end
    if TravelState.Busy then
        local waitUntil = os.clock() + 10
        while TravelState.Busy and os.clock() < waitUntil do
            task.wait(0.05)
        end
        if distXZ(root.Position, target) <= arriveRadius + 2 then
            return true
        end
        if TravelState.Busy then
            return false
        end
    end
    TravelState.Busy = true
    local saved, glideCharacter = {}, nil
    local oldSpeed = humanoid.WalkSpeed
    local speed = math.clamp(tonumber(speedValue) or math.max(oldSpeed, 75), 25, 200)
    local deadline = os.clock() + math.clamp(distXZ(root.Position, target) / speed + 15, 20, 180)
    local lastMoveTo, arrived = 0, false
    while os.clock() < deadline do
        if validFn and not validFn() then
            break
        end
        character, humanoid, root = characterParts()
        if not character or not humanoid or not root or humanoid.Health <= 0 then
            break
        end
        local offset = Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z)
        if offset.Magnitude <= arriveRadius then
            arrived = true
            break
        end
        if character ~= glideCharacter then
            glideCharacter = character
            for _, obj in ipairs(character:GetDescendants()) do
                if obj:IsA("BasePart") then
                    if saved[obj] == nil then
                        saved[obj] = obj.CanCollide
                    end
                    obj.CanCollide = false
                end
            end
        end
        humanoid.WalkSpeed = speed
        if os.clock() - lastMoveTo >= 0.1 then
            lastMoveTo = os.clock()
            humanoid:MoveTo(Vector3.new(target.X, heightY, target.Z))
        end
        local direction = offset.Unit
        local moveSpeed = math.clamp(offset.Magnitude * 2.5, 25, speed)
        local vel = root.AssemblyLinearVelocity
        local targetVy = math.clamp((heightY - root.Position.Y) * 4, -25, 25)
        root.AssemblyLinearVelocity = Vector3.new(direction.X * moveSpeed, vel.Y + (targetVy - vel.Y) * 0.35, direction.Z * moveSpeed)
        task.wait()
    end
    character, humanoid, root = characterParts()
    if humanoid then
        humanoid.WalkSpeed = oldSpeed
        if root then
            root.AssemblyLinearVelocity = Vector3.new(0, math.clamp((target.Y - root.Position.Y) * 3, -15, 15), 0)
            root.AssemblyAngularVelocity = Vector3.zero
            humanoid:MoveTo(Vector3.new(target.X, target.Y, target.Z))
        end
    end
    for obj, canCollide in pairs(saved) do
        if obj.Parent then
            obj.CanCollide = canCollide
        end
    end
    TravelState.Busy = false
    return arrived or (root ~= nil and distXZ(root.Position, target) <= arriveRadius + 2)
end
local function WalkTravelTo(target)
    if targetClose(target, 4) then
        return true
    end
    local startState = SphinxStateRef
    local startToken = startState and startState.token
    local function valid()
        local state = SphinxStateRef
        if not state then
            return true
        end
        if state.stop then
            return false
        end
        if startToken ~= nil and state.token ~= startToken then
            return false
        end
        return state.chop or state.choc or state.gift or state.snowball or state.stealFruit
    end
    local _, humanoid, root = characterParts()
    if not root or not humanoid then
        return false
    end
    local speed = math.clamp(math.max(humanoid.WalkSpeed, 75), 75, 150)
    local viaPoints = {}
    if math.abs(root.Position.Z) > 8 and math.abs(target.X - root.Position.X) > 30 then
        viaPoints[#viaPoints + 1] = Vector3.new(root.Position.X, 3, 0)
    end
    if math.abs(target.Z) > 8 and math.abs(target.X - root.Position.X) > 30 then
        viaPoints[#viaPoints + 1] = Vector3.new(target.X, 3, 0)
    end
    viaPoints[#viaPoints + 1] = target
    for i, point in ipairs(viaPoints) do
        if startState then
            startState.status = i < #viaPoints and "Walk: lane Z0" or "Walk: hover Y5"
        end
        if not HoverGlideTo(point, 5, valid, speed, i < #viaPoints and 6 or 4) then
            return false
        end
    end
    return true
end
local function ChopTravelTo(target)
    if TravelState.Method == "Walk" then
        return WalkTravelTo(target)
    end
    return ResetTeleportTo(target)
end
local function SphinxMoveOrReset(moveFn, token, target, reach, interruptFn)
    local _, _, root = characterParts()
    if root and distXZ(root.Position, target) > 200 then
        return ChopTravelTo(Vector3.new(target.X - 3, 3, target.Z))
    end
    return moveFn(token, target, reach, interruptFn)
end
local function CarryLaneZ()
    return 0
end
local ExtraState = {
    Core = nil,
    Started = false,
    Cooldown = {},
    Claimed = 0,
    Offline = false,
    Json = {},
    Config = nil,
    Trees = nil,
    Shared = nil,
    Mounts = nil,
    Snowman = nil,
    Codes = {},
    CodesLoaded = false
}
local PetSellState = {
    MaxRarity = "Common",
    KeepMutated = true,
    KeepGiant = true,
    KeepBest = 5,
    SellAt = 10,
    Sold = 0,
    Once = false,
    Started = false,
    NextAt = 0
}
local EspState = {
    Trees = false,
    Fruits = false,
    Players = false,
    Hatch = false,
    TargetLine = false,
    Show = { Name = true, XP = true, Distance = true },
    MinMutation = "Normal",
    Limit = 15,
    Alert = false,
    AlertMutation = "Rainbow",
    Pool = {},
    Folder = nil,
    Line = nil,
    Alerted = {}
}
local WorldState = { Saved = nil, Effects = {}, Conn = nil, Capped = false }
local ClaimState = { Enabled = false, Kinds = {}, Codes = false }
local EquipState = { Axe = false, Trail = false, Mount = false, BuyAxe = false, BuyGarden = false }
local GoState = { Place = "Base", Token = 0 }
local HopState = { Pick = "Random", Busy = false }
local function extraReady(key)
    return os.clock() >= (ExtraState.Cooldown[key] or 0)
end
local function extraMark(key, seconds)
    ExtraState.Cooldown[key] = os.clock() + seconds
end
local function extraNotify(title, text)
    pcall(function()
        StarterGui:SetCore("SendNotification", { Title = title, Text = text, Duration = 4 })
    end)
end
local function eggGame()
    local rs = game:GetService("ReplicatedStorage")
    return rs:FindFirstChild("EggGame")
end
local function eggRemotes()
    local eg = eggGame()
    return eg and eg:FindFirstChild("Remotes")
end
local function eggConfig()
    if ExtraState.Config then
        return ExtraState.Config
    end
    local eg = eggGame()
    local mod = eg and eg:FindFirstChild("Config")
    if mod then
        local ok, res = pcall(require, mod)
        if ok and type(res) == "table" then
            ExtraState.Config = res
        end
    end
    return ExtraState.Config
end
local function treesConfig()
    if ExtraState.Trees then
        return ExtraState.Trees
    end
    local eg = eggGame()
    local mod = eg and eg:FindFirstChild("Trees")
    if mod then
        local ok, res = pcall(require, mod)
        if ok and type(res) == "table" then
            ExtraState.Trees = res
        end
    end
    return ExtraState.Trees
end
local function sharedConfig()
    if ExtraState.Shared then
        return ExtraState.Shared
    end
    local rs = game:GetService("ReplicatedStorage")
    local shared = rs:FindFirstChild("Shared")
    local mod = shared and shared:FindFirstChild("Config")
    if mod then
        local ok, res = pcall(require, mod)
        if ok and type(res) == "table" then
            ExtraState.Shared = res
        end
    end
    return ExtraState.Shared
end
local function formatNum(n)
    n = tonumber(n) or 0
    local suffix = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }
    if math.abs(n) < 1000 then
        return tostring(math.floor(n + 0.5))
    end
    local idx = math.min(math.floor(math.log10(math.abs(n)) / 3), #suffix - 1)
    local v = n / (1000 ^ idx)
    local text = string.format(math.abs(v) >= 100 and "%.0f" or math.abs(v) >= 10 and "%.1f" or "%.2f", v)
    text = string.gsub(text, "%.?0+$", "")
    return text .. suffix[idx + 1]
end
local function attrJson(name)
    local text = LocalPlayer and LocalPlayer:GetAttribute(name)
    if type(text) ~= "string" or text == "" then
        return {}
    end
    local cached = ExtraState.Json[name]
    if cached and cached.text == text then
        return cached.value
    end
    local ok, res = pcall(function()
        return game:GetService("HttpService"):JSONDecode(text)
    end)
    local value = ok and type(res) == "table" and res or {}
    ExtraState.Json[name] = { text = text, value = value }
    return value
end
local function ownedHas(attr, key)
    for _, v in pairs(attrJson(attr)) do
        if v == key then
            return true
        end
    end
    local text = LocalPlayer and LocalPlayer:GetAttribute(attr)
    if type(text) == "string" then
        for part in string.gmatch(text, "[^,]+") do
            if part == key then
                return true
            end
        end
    end
    return false
end
local function mutationData()
    if ExtraState.MutRank then
        return ExtraState.MutRank, ExtraState.MutColor
    end
    local rank, color, list = { Normal = 1 }, {}, {}
    local cfg = eggConfig()
    if cfg and type(cfg.Mutations) == "table" then
        for _, m in pairs(cfg.Mutations) do
            if type(m) == "table" and m.Name then
                list[#list + 1] = m
                color[m.Name] = m.Color
            end
        end
    end
    table.sort(list, function(a, b)
        if (a.Name == "Normal") ~= (b.Name == "Normal") then
            return a.Name == "Normal"
        end
        return (a.IncomeMultiplier or 1) < (b.IncomeMultiplier or 1)
    end)
    for i, m in ipairs(list) do
        rank[m.Name] = i
    end
    ExtraState.MutRank, ExtraState.MutColor = rank, color
    return rank, color
end
local function mutationParts(mut)
    local rank = mutationData()
    local out = {}
    for part in string.gmatch(tostring(mut or "Normal"), "[^+]+") do
        if part ~= "Normal" and part ~= "" and (rank[part] or not next(rank)) then
            out[#out + 1] = part
        end
    end
    return out
end
local function mutationScore(mut)
    local rank = mutationData()
    local best = 1
    for _, part in ipairs(mutationParts(mut)) do
        best = math.max(best, rank[part] or 2)
    end
    return best
end
local function minMutationOk(mut, minName)
    local rank = mutationData()
    return mutationScore(mut) >= (rank[minName] or 1)
end
local function tierOptions()
    local cfg = eggConfig()
    if cfg and type(cfg.Tiers) == "table" and #cfg.Tiers > 0 then
        local out = {}
        for _, v in ipairs(cfg.Tiers) do
            out[#out + 1] = tostring(v)
        end
        return out
    end
    return {
        "Common",
        "Uncommon",
        "Rare",
        "Epic",
        "Legendary",
        "Mythic",
        "Secret",
        "Supreme",
        "Celestial",
        "Cosmic"
    }
end
local function tierRank(name)
    for i, v in ipairs(tierOptions()) do
        if v == name then
            return i
        end
    end
    return 99
end
local function petIncomeOf(tier, mut, giant, species)
    local cfg = eggConfig()
    if cfg and type(cfg.petIncome) == "function" then
        local ok, res = pcall(cfg.petIncome, tier, mut or "Normal", giant or 0, species)
        if ok and tonumber(res) then
            return tonumber(res)
        end
    end
    return tierRank(tier) * 1000
end
local function petTools()
    local out = {}
    for _, holder in ipairs({
    LocalPlayer and LocalPlayer.Character,
    LocalPlayer and LocalPlayer:FindFirstChildOfClass("Backpack")
}) do
        if holder then
            for _, obj in ipairs(holder:GetChildren()) do
                if obj:IsA("Tool") and obj:GetAttribute("PetId") ~= nil then
                    out[#out + 1] = obj
                end
            end
        end
    end
    return out
end
local function petSellList()
    local pets, seen = {}, {}
    for _, tool in ipairs(petTools()) do
        local id, species, tier = tool:GetAttribute("PetId"), tool:GetAttribute("PetSpecies"), tool:GetAttribute("PetTier")
        if type(id) == "string" and type(species) == "string" and type(tier) == "string" and not seen[id] then
            seen[id] = true
            local mut, giant = tool:GetAttribute("PetMutation"), tonumber(tool:GetAttribute("PetGiant")) or 0
            pets[#pets + 1] = {
                id = id,
                tier = tier,
                mutation = mut,
                giant = giant,
                locked = tool:GetAttribute("Locked") == true,
                income = petIncomeOf(tier, mut, giant, species)
            }
        end
    end
    table.sort(pets, function(a, b)
        return a.income > b.income
    end)
    local ids, total = {}, 0
    local cfg = eggConfig()
    local seconds = cfg and tonumber(cfg.SellSeconds) or 0
    for i, pet in ipairs(pets) do
        if i > PetSellState.KeepBest and not pet.locked and pet.income > 0 and tierRank(pet.tier) <= tierRank(PetSellState.MaxRarity) and not (PetSellState.KeepMutated and #mutationParts(pet.mutation) > 0) and not (PetSellState.KeepGiant and pet.giant > 0) then
            ids[#ids + 1] = pet.id
            total = total + pet.income * seconds
        end
    end
    return ids, total
end
local function petSellSpot()
    local lobby = workspace:FindFirstChild("Lobby")
    local shop = lobby and lobby:FindFirstChild("SellShop")
    local pad = shop and shop:GetAttribute("Pad")
    return typeof(pad) == "Vector3" and pad or nil
end
local function doPetSell(once)
    if LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit") ~= nil then
        return
    end
    if not once and os.clock() < PetSellState.NextAt then
        return
    end
    local ids, total = petSellList()
    if #ids < (once and 1 or math.max(PetSellState.SellAt, 1)) then
        if once then
            extraNotify("Sell", "Nothing to sell")
        end
        PetSellState.NextAt = os.clock() + 5
        return
    end
    local pad = petSellSpot()
    local _, _, root = characterParts()
    if pad and root and distXZ(root.Position, pad) > 6 then
        if not once and ExtraState.Core and ExtraState.Core.chop and distXZ(root.Position, pad) > 250 then
            PetSellState.NextAt = os.clock() + 10
            return
        end
        if not WalkToTarget(pad) then
            PetSellState.NextAt = os.clock() + 30
            return
        end
    end
    local remotes = eggRemotes()
    local remote = remotes and remotes:FindFirstChild("SellPets")
    if not remote then
        PetSellState.NextAt = os.clock() + 30
        return
    end
    local before = #petTools()
    pcall(function()
        remote:FireServer(ids)
    end)
    local deadline = os.clock() + 4
    while os.clock() < deadline and #petTools() > before - #ids do
        task.wait(0.1)
    end
    local sold = math.max(before - #petTools(), 0)
    PetSellState.Sold = PetSellState.Sold + sold
    if ExtraState.Core then
        ExtraState.Core.sold = (tonumber(ExtraState.Core.sold) or 0) + sold
    end
    if sold > 0 then
        extraNotify("Sell", sold .. " sold for $" .. formatNum(total * sold / math.max(#ids, 1)))
    end
    PetSellState.NextAt = os.clock() + (sold > 0 and 10 or 60)
end
local function startPetSellLoop(core)
    ExtraState.Core = core or ExtraState.Core
    if PetSellState.Started then
        return
    end
    PetSellState.Started = true
    task.spawn(function()
        while true do
            if ExtraState.Core then
                ExtraState.Core.sellTiers = {}
            end
            if PetSellState.Once then
                PetSellState.Once = false
                pcall(doPetSell, true)
            elseif ExtraState.Core and ExtraState.Core.sell then
                pcall(doPetSell, false)
            end
            task.wait(1)
        end
    end)
end
local function plotInst()
    local plots = workspace:FindFirstChild("Plots")
    local id = LocalPlayer and LocalPlayer:GetAttribute("PlotId")
    return plots and id and plots:FindFirstChild("Plot" .. tostring(id)) or nil
end
local function fruitXp(name)
    local cfg = eggConfig()
    if cfg and type(cfg.Fruits) == "table" then
        for _, f in pairs(cfg.Fruits) do
            if type(f) == "table" and f.Name == name then
                return tonumber(f.XP) or 0
            end
        end
    end
    return 0
end
local function espFolder()
    if EspState.Folder and EspState.Folder.Parent then
        return EspState.Folder
    end
    local parent = nil
    pcall(function()
        parent = gethui and gethui() or game:GetService("CoreGui")
    end)
    if not parent then
        parent = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
    end
    if not parent then
        return nil
    end
    local folder = Instance.new("Folder")
    folder.Name = "SphinxESP"
    folder.Parent = parent
    EspState.Folder = folder
    return folder
end
local function espLabel(index)
    if EspState.Pool[index] then
        return EspState.Pool[index]
    end
    local folder = espFolder()
    if not folder then
        return nil
    end
    local gui = Instance.new("BillboardGui")
    gui.Name = "ESP" .. index
    gui.AlwaysOnTop = true
    gui.Size = UDim2.new(0, 200, 0, 40)
    gui.StudsOffset = Vector3.new(0, 3, 0)
    gui.Enabled = false
    gui.Parent = folder
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextStrokeTransparency = 0.4
    label.Text = ""
    label.Parent = gui
    EspState.Pool[index] = gui
    return gui
end
local function espCandidates()
    local out = {}
    local _, _, root = characterParts()
    if not root then
        return out
    end
    local treesCfg = treesConfig()
    local function add(inst, pos, name, xp, mut)
        if not inst or not pos then
            return
        end
        local parts = {}
        if EspState.Show.Name then
            parts[#parts + 1] = name
        end
        if EspState.Show.XP and xp and xp ~= "" then
            parts[#parts + 1] = xp
        end
        local dist = math.floor(distXZ(root.Position, pos))
        if EspState.Show.Distance then
            parts[#parts + 1] = dist .. "m"
        end
        local _, colors = mutationData()
        local color = mut and colors[mutationParts(mut)[1] or ""] or nil
        out[#out + 1] = {
            inst = inst,
            pos = pos,
            text = table.concat(parts, " | "),
            dist = dist,
            color = typeof(color) == "Color3" and color or Color3.new(1, 1, 1)
        }
    end
    if EspState.Trees then
        local lobby = workspace:FindFirstChild("Lobby")
        local zones = lobby and lobby:FindFirstChild("TreeZones")
        if zones then
            for _, zoneInst in ipairs(zones:GetChildren()) do
                local zi = tonumber(string.match(zoneInst.Name, "%d+"))
                local trees = zoneInst:FindFirstChild("Trees")
                if trees then
                    for _, tree in ipairs(trees:GetChildren()) do
                        local mut = tree:GetAttribute("Mutation")
                        if tree:GetAttribute("State") == "Standing" and (tonumber(tree:GetAttribute("Health")) or 0) > 0 and minMutationOk(mut, EspState.MinMutation) then
                            local fruitName = treesCfg and treesCfg.Zones and zi and treesCfg.Zones[zi] and treesCfg.Zones[zi].Fruit or tree.Name
                            local label = tostring(fruitName)
                            if mut and mut ~= "Normal" then
                                label = label .. " " .. tostring(mut)
                            end
                            local giant = tonumber(tree:GetAttribute("Giant")) or 0
                            if giant > 0 then
                                label = label .. " " .. giant .. "%"
                            end
                            local ok, pos = pcall(function()
                                return tree:GetPivot().Position
                            end)
                            if ok then
                                add(tree, pos, label, fruitXp(fruitName) > 0 and formatNum(fruitXp(fruitName)) .. " XP" or "", mut)
                            end
                        end
                    end
                end
            end
        end
    end
    if EspState.Fruits then
        local ground = workspace:FindFirstChild("GroundFruits")
        if ground then
            for _, fruit in ipairs(ground:GetChildren()) do
                local mut = fruit:GetAttribute("Mutation")
                local name = fruit:GetAttribute("Fruit")
                if name and minMutationOk(mut, EspState.MinMutation) then
                    local label = tostring(name)
                    if mut and mut ~= "Normal" then
                        label = label .. " " .. tostring(mut)
                    end
                    local giant = tonumber(fruit:GetAttribute("Giant")) or 0
                    if giant > 0 then
                        label = label .. " " .. giant .. "%"
                    end
                    local ok, pos = pcall(function()
                        return fruit:GetPivot().Position
                    end)
                    if ok then
                        add(fruit, pos, label, fruitXp(name) > 0 and formatNum(fruitXp(name)) .. " XP" or "", mut)
                    end
                end
            end
        end
    end
    if EspState.Players then
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and player.Character then
                local hrp = player.Character:FindFirstChild("HumanoidRootPart")
                local hum = player.Character:FindFirstChildOfClass("Humanoid")
                if hrp then
                    add(hrp, hrp.Position, player.DisplayName or player.Name, hum and math.floor(hum.Health) .. " HP" or "", nil)
                end
            end
        end
    end
    if EspState.Hatch then
        local plot = plotInst()
        local incubators = plot and plot:FindFirstChild("Incubators")
        local cfg = eggConfig()
        if incubators then
            for _, model in ipairs(incubators:GetChildren()) do
                local tier = model:GetAttribute("EggTier")
                if type(tier) == "string" then
                    local need = cfg and cfg.TierXP and tonumber(cfg.TierXP[tier])
                    local xp = tonumber(model:GetAttribute("EggXP")) or 0
                    local mut = model:GetAttribute("EggMutation")
                    local label = tostring(tier) .. " Egg"
                    if mut and mut ~= "Normal" then
                        label = label .. " " .. tostring(mut)
                    end
                    local ok, pos = pcall(function()
                        return model:GetPivot().Position
                    end)
                    if ok then
                        add(model, pos, label, need and need > 0 and math.floor(math.clamp(xp / need * 100, 0, 100)) .. "%" or "", mut)
                    end
                end
            end
        end
    end
    table.sort(out, function(a, b)
        return a.dist < b.dist
    end)
    return out
end
local function updateEsp()
    local anyEsp = EspState.Trees or EspState.Fruits or EspState.Players or EspState.Hatch
    local candidates = anyEsp and espCandidates() or {}
    for i = 1, math.max(EspState.Limit, #EspState.Pool) do
        local gui = espLabel(i)
        if gui then
            local cand = candidates[i]
            if cand and i <= EspState.Limit then
                gui.Adornee = cand.inst
                gui.Enabled = true
                local label = gui:FindFirstChildOfClass("TextLabel")
                if label then
                    label.Text = cand.text
                    label.TextColor3 = cand.color
                end
            else
                gui.Enabled = false
                gui.Adornee = nil
            end
        end
    end
    if EspState.TargetLine then
        local _, _, root = characterParts()
        local targetPos = nil
        local coreTarget = ExtraState.Core and ExtraState.Core.target
        if typeof(coreTarget) == "Instance" then
            local ok, pos = pcall(function()
                return coreTarget:GetPivot().Position
            end)
            if ok then
                targetPos = pos
            end
        end
        if not targetPos and candidates[1] then
            targetPos = candidates[1].pos
        end
        if root and targetPos then
            if not EspState.Line or not EspState.Line.Parent then
                local part = Instance.new("Part")
                part.Name = "SphinxTargetLine"
                part.Anchored = true
                part.CanCollide = false
                part.CanQuery = false
                part.CanTouch = false
                part.Material = Enum.Material.Neon
                part.Color = Color3.fromRGB(167, 139, 250)
                part.Transparency = 0.35
                part.Parent = workspace
                EspState.Line = part
            end
            local from, to = root.Position, targetPos
            local mid = (from + to) / 2
            EspState.Line.Size = Vector3.new(0.15, 0.15, (to - from).Magnitude)
            EspState.Line.CFrame = CFrame.lookAt(mid, to)
            EspState.Line.Transparency = 0.35
        elseif EspState.Line then
            EspState.Line.Transparency = 1
        end
    elseif EspState.Line then
        EspState.Line.Transparency = 1
    end
    if EspState.Alert then
        local ground = workspace:FindFirstChild("GroundFruits")
        if ground then
            for _, fruit in ipairs(ground:GetChildren()) do
                local mut = fruit:GetAttribute("Mutation")
                if minMutationOk(mut, EspState.AlertMutation) and mutationScore(mut) > 1 and os.clock() >= (EspState.Alerted[fruit] or 0) then
                    EspState.Alerted[fruit] = os.clock() + 120
                    extraNotify("Rare Fruit", tostring(fruit:GetAttribute("Fruit") or "Fruit") .. " " .. tostring(mut))
                end
            end
        end
    end
end
local function setFullBright(on)
    local lighting = game:GetService("Lighting")
    if on and not WorldState.Saved then
        WorldState.Saved = {}
        for key, value in pairs({ Brightness = 2, ClockTime = 14, FogEnd = 1000000, GlobalShadows = false }) do
            WorldState.Saved[key] = lighting[key]
            lighting[key] = value
        end
    elseif not on and WorldState.Saved then
        for key, value in pairs(WorldState.Saved) do
            lighting[key] = value
        end
        WorldState.Saved = nil
    end
end
local function setNoEffects(on)
    local classes = { ParticleEmitter = true, Trail = true, Beam = true, Smoke = true, Fire = true, Sparkles = true }
    local function kill(obj)
        if classes[obj.ClassName] and obj.Enabled then
            WorldState.Effects[obj] = true
            obj.Enabled = false
        end
    end
    if WorldState.Conn then
        WorldState.Conn:Disconnect()
        WorldState.Conn = nil
    end
    if on then
        WorldState.Conn = workspace.DescendantAdded:Connect(function(obj)
            pcall(kill, obj)
        end)
        task.spawn(function()
            for i, obj in ipairs(workspace:GetDescendants()) do
                pcall(kill, obj)
                if i % 4000 == 0 then
                    task.wait()
                end
            end
        end)
    else
        for obj in pairs(WorldState.Effects) do
            if obj.Parent then
                pcall(function()
                    obj.Enabled = true
                end)
            end
        end
        table.clear(WorldState.Effects)
    end
end
local function settingValue(key, inverted)
    return (LocalPlayer and LocalPlayer:GetAttribute("Setting" .. key) == true) ~= (inverted == true)
end
local function setGameSetting(key, inverted, value)
    if value == settingValue(key, inverted) then
        return
    end
    local remotes = eggRemotes()
    local remote = remotes and remotes:FindFirstChild("Settings")
    if remote then
        pcall(function()
            remote:FireServer(key, value ~= (inverted == true))
        end)
    end
end
local function claimKindOn(name)
    return ClaimState.Enabled and ClaimState.Kinds[name] == true and LocalPlayer and LocalPlayer:GetAttribute("TutorialStep") == nil
end
local function claimDone(name, count)
    if count and count > 0 then
        ExtraState.Claimed = ExtraState.Claimed + count
        extraNotify(name, count == 1 and "Claimed" or count .. " claimed")
    end
end
local function runClaims()
    local remotes = eggRemotes()
    if not remotes then
        return
    end
    local cfg = eggConfig()
    if claimKindOn("Quests") then
        local count = 0
        for _, quest in pairs(attrJson("Quests")) do
            if type(quest) == "table" and quest.done == true and type(quest.id) == "string" and extraReady("quest " .. quest.id) then
                extraMark("quest " .. quest.id, 60)
                local remote = remotes:FindFirstChild("ClaimQuest")
                if remote then
                    pcall(function()
                        remote:FireServer(quest.id)
                    end)
                    count = count + 1
                    task.wait(0.6)
                end
            end
        end
        claimDone("Quests", count)
    end
    if claimKindOn("Index") and cfg and type(cfg.PetPools) == "table" then
        local found, claimed, count = attrJson("IndexFound"), attrJson("IndexClaimed"), 0
        for pool, species in pairs(cfg.PetPools) do
            local ready = type(species) == "table" and #species > 0 and extraReady("index " .. tostring(pool))
            for _, v in pairs(claimed) do
                if v == pool then
                    ready = false
                end
            end
            if ready then
                for _, name in ipairs(species) do
                    local has = false
                    for _, v in pairs(found) do
                        if v == name then
                            has = true
                        end
                    end
                    if not has then
                        ready = false
                    end
                end
            end
            if ready then
                extraMark("index " .. tostring(pool), 600)
                local remote = remotes:FindFirstChild("ClaimIndex")
                if remote then
                    pcall(function()
                        remote:FireServer(pool)
                    end)
                    count = count + 1
                    task.wait(1.1)
                end
            end
        end
        claimDone("Index", count)
    end
    if claimKindOn("Daily Gift") then
        local nextAt = LocalPlayer:GetAttribute("DailyNext")
        if type(nextAt) == "number" and nextAt <= workspace:GetServerTimeNow() and extraReady("daily") then
            extraMark("daily", 300)
            local remote = remotes:FindFirstChild("Daily")
            local ok, res = false, nil
            if remote then
                ok, res = pcall(function()
                    return remote:InvokeServer("claim")
                end)
            end
            claimDone("Daily Gift", ok and res == "Done" and 1 or 0)
        end
    end
    if claimKindOn("Free Gift") and LocalPlayer:GetAttribute("FreeGiftClaimed") == false and extraReady("free gift") then
        extraMark("free gift", 3600)
        local remote = remotes:FindFirstChild("FreeGift")
        if remote then
            pcall(function()
                remote:FireServer("claim")
            end)
            task.wait(2)
            claimDone("Free Gift", LocalPlayer:GetAttribute("FreeGiftClaimed") == true and 1 or 0)
        end
    end
    if claimKindOn("Offline Cash") and not ExtraState.Offline then
        ExtraState.Offline = true
        local remote = remotes:FindFirstChild("OfflineEarnings")
        if remote then
            pcall(function()
                remote:FireServer("claim")
            end)
        end
    end
    if claimKindOn("Holiday Gifts") then
        local plot, count = plotInst(), 0
        local _, _, root = characterParts()
        if plot and root then
            for _, gift in ipairs(game:GetService("CollectionService"):GetTagged("PenGift")) do
                local id, readyAt = gift:GetAttribute("GiftId"), tonumber(gift:GetAttribute("ReadyAt")) or 0
                local ok, pos = pcall(function()
                    return gift:GetPivot().Position
                end)
                if gift:IsDescendantOf(plot) and type(id) == "string" and readyAt <= workspace:GetServerTimeNow() and gift:GetAttribute("OpenedAt") == nil and ok and distXZ(root.Position, pos) < 55 and extraReady("gift " .. id) then
                    extraMark("gift " .. id, 60)
                    local remote = remotes:FindFirstChild("HolidayGifts")
                    if remote then
                        pcall(function()
                            remote:FireServer("Open", id)
                        end)
                        count = count + 1
                        task.wait(1.5)
                    end
                end
            end
        end
        claimDone("Holiday Gifts", count)
    end
    if claimKindOn("Holiday Wheel") then
        local spins = tonumber(LocalPlayer:GetAttribute("HolidaySpins")) or 0
        if spins > 0 and extraReady("wheel") then
            extraMark("wheel", 15)
            local remote = remotes:FindFirstChild("HolidaySpin")
            if remote then
                pcall(function()
                    remote:InvokeServer("spin", 1)
                end)
                task.wait(1)
                claimDone("Holiday Wheel", (tonumber(LocalPlayer:GetAttribute("HolidaySpins")) or 0) < spins and 1 or 0)
            end
        end
    end
    local chopOn = ExtraState.Core and ExtraState.Core.chop
    local carried = LocalPlayer:GetAttribute("CarriedFruit") ~= nil
    if claimKindOn("Garden Fruit") and not chopOn and not carried and extraReady("garden") then
        local plot = plotInst()
        local base = plot and plot:FindFirstChild("Base")
        local garden = base and base:FindFirstChild("Garden")
        local prompt = garden and garden:FindFirstChild("GardenPrompt", true)
        if prompt and prompt:IsA("ProximityPrompt") and prompt:GetAttribute("Usable") == true and (LocalPlayer:GetAttribute("GardenFruit") or "") ~= "" then
            extraMark("garden", 30)
            local ok, pos = pcall(function()
                return prompt.Parent:GetPivot().Position
            end)
            if ok and WalkToTarget(pos) then
                if fireproximityprompt then
                    pcall(fireproximityprompt, prompt)
                else
                    pcall(function()
                        prompt:InputHoldBegin()
                        task.wait((prompt.HoldDuration or 0) + 0.3)
                        prompt:InputHoldEnd()
                    end)
                end
                claimDone("Garden Fruit", 1)
            end
        end
    end
    if claimKindOn("Moon Egg") and not chopOn and not carried and extraReady("moon") then
        local plot = plotInst()
        if plot then
            for _, egg in ipairs(game:GetService("CollectionService"):GetTagged("MoonEgg")) do
                local ends = egg:GetAttribute("Ends")
                if egg:IsDescendantOf(plot) and type(ends) == "number" and ends <= workspace:GetServerTimeNow() and egg:GetAttribute("Opening") ~= true then
                    extraMark("moon", 60)
                    local ok, pos = pcall(function()
                        return egg:GetPivot().Position
                    end)
                    if ok and WalkToTarget(pos) then
                        local remote = remotes:FindFirstChild("MoonEgg")
                        if remote then
                            pcall(function()
                                remote:FireServer("open")
                            end)
                            task.wait(2)
                            claimDone("Moon Egg", 1)
                        end
                    end
                    break
                end
            end
        end
    end
    if claimKindOn("Snowman") and not chopOn and not carried and extraReady("snowman") then
        if not ExtraState.Snowman then
            local rs = game:GetService("ReplicatedStorage")
            local shared = rs:FindFirstChild("Shared")
            local mod = shared and shared:FindFirstChild("Snowman")
            if mod then
                local ok, res = pcall(require, mod)
                if ok and type(res) == "table" then
                    ExtraState.Snowman = res
                end
            end
        end
        local snow = ExtraState.Snowman
        local part = snow and snow.Parts and snow.Parts[(tonumber(LocalPlayer:GetAttribute("SnowParts")) or 0) + 1]
        if snow and part and workspace:GetServerTimeNow() < (snow.Ends or 0) and (tonumber(LocalPlayer:GetAttribute("Snow")) or 0) >= (part.Snow or math.huge) then
            extraMark("snowman", 60)
            local before = tonumber(LocalPlayer:GetAttribute("SnowParts")) or 0
            if snow.At and WalkToTarget(snow.At.Position) then
                local remote = remotes:FindFirstChild("Snowman")
                if remote then
                    if LocalPlayer:GetAttribute("SnowMet") ~= true then
                        pcall(function()
                            remote:FireServer("Met")
                        end)
                        task.wait(1)
                    end
                    pcall(function()
                        remote:FireServer("Rebuild")
                    end)
                    task.wait(3)
                    claimDone("Snowman", (tonumber(LocalPlayer:GetAttribute("SnowParts")) or 0) > before and 1 or 0)
                end
            end
        end
    end
end
local function runCodes()
    if not ClaimState.Codes or not LocalPlayer or LocalPlayer:GetAttribute("TutorialStep") ~= nil then
        return
    end
    if not ExtraState.CodesLoaded then
        ExtraState.CodesLoaded = true
        pcall(function()
            local file = "SphinxChopEgg_Codes_" .. LocalPlayer.UserId .. ".json"
            if isfile and isfile(file) then
                ExtraState.Codes = game:GetService("HttpService"):JSONDecode(readfile(file)) or {}
            end
        end)
    end
    local remotes = eggRemotes()
    local remote = remotes and remotes:FindFirstChild("Code")
    if not remote then
        return
    end
    for _, code in ipairs({ "CHRISTMAS", "BOB", "SANTA", "METEOR", "200FRUITS", "CHOCOTRADE" }) do
        if ClaimState.Codes and not ExtraState.Codes[code] and extraReady("code " .. code) then
            local ok, res = pcall(function()
                return remote:InvokeServer(code)
            end)
            local text = ok and (res == true and "Done" or type(res) == "string" and res) or "No answer"
            if text == "Done" or text == "Used" then
                ExtraState.Codes[code] = true
                pcall(function()
                    writefile("SphinxChopEgg_Codes_" .. LocalPlayer.UserId .. ".json", game:GetService("HttpService"):JSONEncode(ExtraState.Codes))
                end)
            else
                extraMark("code " .. code, text == "Wrong" and 3600 or 120)
            end
            if text == "Done" then
                extraNotify(code, "Redeemed")
            end
            task.wait(1.5)
        end
    end
end
local function bestTrailKey()
    local shared, cfg = sharedConfig(), eggConfig()
    if not shared or type(shared.Trails) ~= "table" then
        return nil
    end
    local best, bestForce = nil, 0
    for _, trail in pairs(shared.Trails) do
        if type(trail) == "table" and trail.Key and ownedHas("Trails", trail.Key) then
            local force = cfg and cfg.Training and cfg.Training.TrailForce and tonumber(cfg.Training.TrailForce[trail.Key]) or 1
            if force > bestForce then
                best, bestForce = trail.Key, force
            end
        end
    end
    return best
end
local function bestMount()
    if not ExtraState.Mounts then
        local eg = eggGame()
        local mod = eg and eg:FindFirstChild("Mounts")
        if mod then
            local ok, res = pcall(require, mod)
            if ok and type(res) == "table" then
                ExtraState.Mounts = res
            end
        end
    end
    local mounts = ExtraState.Mounts
    if not mounts or type(mounts.List) ~= "table" then
        return nil
    end
    local best = nil
    for _, mount in pairs(mounts.List) do
        if type(mount) == "table" and mount.Key and ownedHas("MountsOwned", mount.Key) and (not best or (mount.Bonus or 1) > (best.Bonus or 1)) then
            best = mount
        end
    end
    return best
end
local function runEquipBuy()
    local remotes = eggRemotes()
    if not remotes or not LocalPlayer then
        return
    end
    local cfg = eggConfig()
    if EquipState.Axe then
        local level = tonumber(LocalPlayer:GetAttribute("AxeLevel")) or 0
        if level > 0 and (tonumber(LocalPlayer:GetAttribute("AxeSkin")) or 0) ~= level and extraReady("equip axe") then
            extraMark("equip axe", 60)
            local remote = remotes:FindFirstChild("AxeShop")
            if remote then
                pcall(function()
                    remote:InvokeServer("Equip", level)
                end)
            end
        end
    end
    if EquipState.Trail and extraReady("equip trail") then
        local key = bestTrailKey()
        if key and LocalPlayer:GetAttribute("TrailLook") ~= key then
            extraMark("equip trail", 60)
            local remote = remotes:FindFirstChild("Trail")
            if remote then
                pcall(function()
                    remote:FireServer("wear", key)
                end)
            end
        end
    end
    if EquipState.Mount and extraReady("equip mount") then
        local mount = bestMount()
        if mount and LocalPlayer:GetAttribute("EquippedMount") ~= mount.Key then
            extraMark("equip mount", 60)
            local remote = remotes:FindFirstChild("MountShop")
            if remote then
                pcall(function()
                    remote:InvokeServer("Equip", mount.Key)
                end)
            end
        end
    end
    if EquipState.BuyAxe and cfg and cfg.Axes and type(cfg.Axes.List) == "table" and extraReady("buy axe") then
        local nextLevel = (tonumber(LocalPlayer:GetAttribute("AxeLevel")) or 0) + 1
        local axe = cfg.Axes.List[nextLevel]
        if axe and (tonumber(LocalPlayer:GetAttribute("TimePoints")) or 0) >= (tonumber(axe.Price) or math.huge) then
            extraMark("buy axe", 60)
            local remote = remotes:FindFirstChild("AxeShop")
            if remote then
                pcall(function()
                    remote:InvokeServer("Buy", nextLevel)
                end)
                extraNotify("Axe", tostring(axe.Name or "Bought"))
            end
        end
    end
    if EquipState.BuyGarden and extraReady("buy garden") then
        local eg = eggGame()
        if eg and eg:GetAttribute("GardenOn") == true then
            local best, bestPrice = nil, nil
            for _, sign in ipairs(game:GetService("CollectionService"):GetTagged("GardenSign")) do
                local price = sign:GetAttribute("Price")
                if sign:GetAttribute("OwnerUserId") == LocalPlayer.UserId and sign:GetAttribute("Locked") ~= true and type(price) == "number" and price >= 0 and (not bestPrice or price < bestPrice) then
                    best, bestPrice = sign, price
                end
            end
            if best and (tonumber(LocalPlayer:GetAttribute("TimePoints")) or 0) >= bestPrice then
                extraMark("buy garden", 60)
                local remote = remotes:FindFirstChild("Garden")
                if remote then
                    pcall(function()
                        remote:InvokeServer(best:GetAttribute("Unlock") == true and "Unlock" or "Upgrade", best:GetAttribute("Kind"), (tonumber(best:GetAttribute("Level")) or 0) + 1)
                    end)
                    extraNotify("Garden", "Upgraded")
                end
            end
        end
    end
end
local function zoneNames()
    local trees = treesConfig()
    local out = {}
    if trees and type(trees.Zones) == "table" then
        for i, zone in ipairs(trees.Zones) do
            out[#out + 1] = tostring(zone.Name or ("Zone " .. i))
        end
    end
    if #out == 0 then
        for i = 1, 12 do
            out[#out + 1] = "Zone " .. i
        end
    end
    return out
end
local function zoneSpot(index)
    local lobby = workspace:FindFirstChild("Lobby")
    local zones = lobby and lobby:FindFirstChild("TreeZones")
    local zone = zones and zones:FindFirstChild("Zone" .. index)
    local ground = zone and zone:FindFirstChild("Ground")
    if ground and ground:IsA("BasePart") then
        return Vector3.new(ground.Position.X - ground.Size.X / 2 + 2, 3, 0)
    end
    return Vector3.new(index == 1 and 97 or 189 + 56 * (index - 2) - 26, 3, 0)
end
local function placeSpot(name)
    if name == "Sell Shop" then
        return petSellSpot()
    end
    if name == "Farm" then
        return zoneSpot(1)
    end
    local plot = plotInst()
    local frame = plot and plot:GetAttribute("Frame")
    local shared = sharedConfig()
    local scale = shared and shared.Layout and tonumber(shared.Layout.Scale) or 1
    if name == "Training" then
        local base = plot and plot:FindFirstChild("Base")
        local training = base and base:FindFirstChild("Training")
        local spot = training and training:FindFirstChild("TrainingSpot")
        if spot and spot:IsA("BasePart") then
            return spot.Position
        end
        if typeof(frame) == "CFrame" and shared and shared.Layout and shared.Layout.Training then
            return (frame * Vector3.new(shared.Layout.Training.X * scale, 0, -shared.Layout.Training.Depth * scale))
        end
        return nil
    end
    if name == "Base" then
        if typeof(frame) == "CFrame" then
            return (frame * Vector3.new(0, 0, -14 * scale))
        end
        return nil
    end
    for i, zoneName in ipairs(zoneNames()) do
        if zoneName == name then
            return zoneSpot(i)
        end
    end
    local index = tonumber(string.match(tostring(name), "%d+"))
    return index and zoneSpot(index) or nil
end
local function goToPlace()
    GoState.Token = GoState.Token + 1
    local token = GoState.Token
    local spot = placeSpot(GoState.Place)
    if not spot then
        extraNotify("Go To", "Place not found")
        return
    end
    task.spawn(function()
        WalkToTarget(spot, token, function(t)
            return GoState.Token == t
        end)
    end)
end
local function hopNow()
    if HopState.Busy then
        return
    end
    HopState.Busy = true
    task.spawn(function()
        local ok, data = pcall(function()
            return game:GetService("HttpService"):JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100")).data
        end)
        local servers = {}
        if ok and type(data) == "table" then
            for _, server in ipairs(data) do
                if server.id ~= game.JobId and (server.playing or 0) > 0 and (server.playing or 0) < (server.maxPlayers or 0) - 1 then
                    servers[#servers + 1] = server
                end
            end
        end
        table.sort(servers, function(a, b)
            return (a.playing or 0) < (b.playing or 0)
        end)
        if #servers == 0 then
            extraNotify("Server", "No other server found")
            HopState.Busy = false
            return
        end
        for _ = 1, math.min(3, #servers) do
            local server = table.remove(servers, HopState.Pick == "Smallest" and 1 or math.random(#servers))
            local failed, started = false, os.clock()
            local conn = LocalPlayer.OnTeleport:Connect(function(state)
                if state == Enum.TeleportState.Failed then
                    failed = true
                end
            end)
            pcall(function()
                game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, server.id, LocalPlayer)
            end)
            while not failed and os.clock() - started < 25 do
                task.wait(0.2)
            end
            conn:Disconnect()
        end
        HopState.Busy = false
    end)
end
local function extraCashText()
    local wallet = LocalPlayer and LocalPlayer:FindFirstChild("Wallet")
    local cash = wallet and wallet:FindFirstChild("Cash")
    return "$" .. formatNum(cash and cash.Value or 0) .. " | " .. formatNum(LocalPlayer and LocalPlayer:GetAttribute("Force") or 0) .. " Force | " .. formatNum(LocalPlayer and LocalPlayer:GetAttribute("TimePoints") or 0) .. " TP"
end
local function extraPenText()
    local pets = {}
    for _, pet in pairs(attrJson("PenPets")) do
        if type(pet) == "table" and type(pet.Species) == "string" then
            pets[#pets + 1] = {
                name = tostring(pet.Species),
                income = petIncomeOf(pet.Tier, pet.Mutation, pet.Giant, pet.Species)
            }
        end
    end
    table.sort(pets, function(a, b)
        return a.income > b.income
    end)
    if #pets == 0 then
        return "No pets"
    end
    return pets[1].name .. " $" .. formatNum(pets[1].income) .. "/s (" .. #pets .. " in pen)"
end
local function extraNextUpgradeText()
    local cfg = eggConfig()
    local parts = {}
    if cfg and cfg.Axes and type(cfg.Axes.List) == "table" and LocalPlayer then
        local axe = cfg.Axes.List[(tonumber(LocalPlayer:GetAttribute("AxeLevel")) or 0) + 1]
        if axe then
            parts[#parts + 1] = tostring(axe.Name or "Axe") .. " " .. formatNum(axe.Price) .. " TP"
        end
    end
    local bestPrice = nil
    if LocalPlayer then
        for _, sign in ipairs(game:GetService("CollectionService"):GetTagged("GardenSign")) do
            local price = sign:GetAttribute("Price")
            if sign:GetAttribute("OwnerUserId") == LocalPlayer.UserId and sign:GetAttribute("Locked") ~= true and type(price) == "number" and (not bestPrice or price < bestPrice) then
                bestPrice = price
            end
        end
    end
    if bestPrice then
        parts[#parts + 1] = "Garden " .. formatNum(bestPrice) .. " TP"
    end
    return #parts > 0 and table.concat(parts, " | ") or "-"
end
local trackerSend
local function startExtraLoop(core)
    ExtraState.Core = core or ExtraState.Core
    if ExtraState.Started then
        return
    end
    ExtraState.Started = true
    task.spawn(function()
        while true do
            pcall(updateEsp)
            task.wait(0.5)
        end
    end)
    task.spawn(function()
        while true do
            if ClaimState.Enabled then
                pcall(runClaims)
            end
            task.wait(3)
        end
    end)
    task.spawn(function()
        while true do
            pcall(runCodes)
            task.wait(5)
        end
    end)
    task.spawn(function()
        while true do
            pcall(runEquipBuy)
            task.wait(5)
        end
    end)
    task.spawn(function()
        while true do
            pcall(trackerSend)
            task.wait(10)
        end
    end)
end
local TrackerState = {
    Share = true,
    Url = "https://chatting-soru-hub-default-rtdb.asia-southeast1.firebasedatabase.app",
    LastSignature = nil,
    LastSentAt = 0,
    LastStatus = "Idle",
    SendError = nil
}
local function trackerRequest(method, url, body)
    local req = (syn and syn.request) or request or http_request or (http and http.request)
    if type(req) ~= "function" then
        return nil, "Executor tidak punya request"
    end
    local ok, res = pcall(function()
        return req({ Url = url, Method = method, Headers = { ["Content-Type"] = "application/json" }, Body = body })
    end)
    if not ok then
        return nil, tostring(res)
    end
    local code = type(res) == "table" and tonumber(res.StatusCode or res.Status) or nil
    if code and code >= 400 then
        return nil, "HTTP " .. tostring(code)
    end
    return res, nil
end
local function trackerNowMs()
    return math.floor(workspace:GetServerTimeNow() * 1000)
end
local function trackerScan()
    local items, seen = {}, {}
    local treesCfg = treesConfig()
    local function add(kind, fruit, mut, giant, zone, pos)
        mut = tostring(mut or "Normal")
        giant = math.floor(tonumber(giant) or 0)
        zone = math.floor(tonumber(zone) or 0)
        if not fruit or fruit == "" or not pos then
            return
        end
        if (mut == "Normal" or mut == "") and giant <= 0 then
            return
        end
        local x, y, z = math.floor(pos.X + 0.5), math.floor(pos.Y + 0.5), math.floor(pos.Z + 0.5)
        local key = table.concat({ kind, tostring(fruit), mut, giant, zone, x, z }, "|")
        if seen[key] then
            return
        end
        seen[key] = true
        items[#items + 1] = {
            t = kind,
            f = tostring(fruit),
            m = mut,
            g = giant,
            z = zone,
            x = x,
            y = y,
            zz = z,
            s = mutationScore(mut)
        }
    end
    local lobby = workspace:FindFirstChild("Lobby")
    local zones = lobby and lobby:FindFirstChild("TreeZones")
    if zones then
        for _, zoneInst in ipairs(zones:GetChildren()) do
            local zi = tonumber(string.match(zoneInst.Name, "%d+"))
            local trees = zoneInst:FindFirstChild("Trees")
            if trees and zi then
                for _, tree in ipairs(trees:GetChildren()) do
                    if tree:GetAttribute("State") == "Standing" and (tonumber(tree:GetAttribute("Health")) or 0) > 0 then
                        local fruitName = treesCfg and treesCfg.Zones and treesCfg.Zones[zi] and treesCfg.Zones[zi].Fruit or tree.Name
                        local ok, pos = pcall(function()
                            return tree:GetPivot().Position
                        end)
                        if ok then
                            add("Tree", fruitName, tree:GetAttribute("Mutation"), tree:GetAttribute("Giant"), zi, pos)
                        end
                    end
                end
            end
        end
    end
    local ground = workspace:FindFirstChild("GroundFruits")
    if ground then
        for _, fruit in ipairs(ground:GetChildren()) do
            local ok, pos = pcall(function()
                return fruit:GetPivot().Position
            end)
            if ok and pos then
                local zone = 0
                for i = 1, #zoneNames() do
                    if pos.X >= zoneSpot(i).X - 10 then
                        zone = i
                    end
                end
                add("Fruit", fruit:GetAttribute("Fruit"), fruit:GetAttribute("Mutation"), fruit:GetAttribute("Giant"), zone, pos)
            end
        end
    end
    table.sort(items, function(a, b)
        if a.s ~= b.s then
            return a.s > b.s
        end
        if a.g ~= b.g then
            return a.g > b.g
        end
        if a.z ~= b.z then
            return a.z > b.z
        end
        if a.t ~= b.t then
            return a.t == "Fruit"
        end
        return a.f < b.f
    end)
    while #items > 40 do
        table.remove(items)
    end
    local parts = {}
    for _, item in ipairs(items) do
        parts[#parts + 1] = table.concat({ item.t, item.f, item.m, item.g, item.z, item.x, item.zz }, "|")
    end
    return items, table.concat(parts, ";")
end
local function trackerPut(items)
    if not game.JobId or game.JobId == "" then
        return false, "JobId kosong"
    end
    local http = game:GetService("HttpService")
    local payload = http:JSONEncode({ placeId = game.PlaceId, updatedAt = trackerNowMs(), items = http:JSONEncode(items) })
    local _, err = trackerRequest("PUT", TrackerState.Url .. "/sphinxTracker/" .. game.JobId .. ".json", payload)
    return err == nil, err
end
trackerSend = function()
    if not TrackerState.Share then
        return
    end
    local items, signature = trackerScan()
    local now = os.clock()
    if signature == TrackerState.LastSignature and now - TrackerState.LastSentAt < 30 then
        return
    end
    if #items == 0 and TrackerState.LastSignature == "" then
        TrackerState.LastSentAt = now
        return
    end
    local ok, err = trackerPut(items)
    if ok then
        TrackerState.LastSignature, TrackerState.LastSentAt, TrackerState.LastStatus, TrackerState.SendError = signature, now, "Shared " .. #items .. " items", nil
    else
        TrackerState.LastStatus, TrackerState.SendError = "Share gagal", err
    end
end
local function SphinxFruitDesc(fruit)
    if not fruit then
        return nil
    end
    local name = fruit:GetAttribute("Fruit")
    local mut = fruit:GetAttribute("Mutation")
    local giant = tonumber(fruit:GetAttribute("Giant"))
    local text = "Grabbing " .. tostring(name or "fallen fruit")
    if mut and mut ~= "Normal" and mut ~= "" then
        text = text .. " (" .. tostring(mut) .. ")"
    end
    if giant and giant > 0 then
        text = text .. " Giant " .. tostring(giant) .. "%"
    end
    return text
end
local function SphinxTreeDesc(tree, zone, gameCfg)
    if not tree then
        return nil
    end
    local fruit = gameCfg and gameCfg.Zones and gameCfg.Zones[zone] and gameCfg.Zones[zone].Fruit
    local mut = tree:GetAttribute("Mutation")
    local giant = tonumber(tree:GetAttribute("Giant"))
    local text = "Chopping zone " .. tostring(zone or "?")
    if fruit then
        text = text .. " (" .. tostring(fruit) .. ")"
    end
    if mut and mut ~= "Normal" and mut ~= "" then
        text = text .. " " .. tostring(mut)
    end
    if giant and giant > 0 then
        text = text .. " Giant " .. tostring(giant) .. "%"
    end
    return text
end
local EventState = { LastScan = 0, Target = nil, Zone = nil, Blacklist = {} }
local SnowballState = { LastScan = 0, Target = nil, Zone = nil, Blacklist = {}, Priority = "Glow" }
local function isChocolateTree(tree)
    local mut = string.lower(tostring(tree:GetAttribute("Mutation") or ""))
    if string.find(mut, "chocolate", 1, true) then
        return true
    end
    return string.find(string.lower(tree.Name), "chocolate", 1, true) ~= nil
end
local function isGlowSnowy(tree)
    return string.find(string.lower(tostring(tree:GetAttribute("Snowy") or "")), "glow", 1, true) ~= nil
end
local function isSnowSnowy(tree)
    return string.find(string.lower(tostring(tree:GetAttribute("Snowy") or "")), "snow", 1, true) ~= nil
end
local function hasSnowyAttr(tree)
    local snowy = tree:GetAttribute("Snowy")
    if snowy == nil or snowy == false or snowy == "" then
        return false
    end
    local amount = tonumber(snowy)
    if amount then
        return amount > 0
    end
    return true
end
local function snowyTier(tree)
    local mode = SnowballState.Priority or "Glow"
    local glow, snow = isGlowSnowy(tree), isSnowSnowy(tree)
    if mode == "Glow > Snow" then
        if glow then
            return 1
        end
        return snow and 2 or nil
    elseif mode == "Snow" then
        return snow and 1 or nil
    elseif mode == "Snow > Glow" then
        if snow then
            return 1
        end
        return glow and 2 or nil
    elseif mode == "All Snowy" then
        return hasSnowyAttr(tree) and 1 or nil
    end
    return glow and 1 or nil
end
local function isSnowyTarget(tree)
    return snowyTier(tree) ~= nil
end
local function chocBestZone(ctx)
    local zones = ctx.game and ctx.game.Zones
    local total = type(zones) == "table" and #zones or 1
    local best = total
    if ctx.maxZone then
        local ok, v = pcall(ctx.maxZone)
        if ok and tonumber(v) then
            best = math.floor(tonumber(v))
        end
    end
    if best < 1 then
        best = 1
    end
    if best > total then
        best = total
    end
    return best
end
local function equipPickaxe(ctx)
    local tool = nil
    if ctx.findWeapon then
        local ok, v = pcall(ctx.findWeapon)
        if ok then
            tool = v
        end
    end
    if not tool then
        for _, holder in ipairs({
    LocalPlayer and LocalPlayer.Character,
    LocalPlayer and LocalPlayer:FindFirstChildOfClass("Backpack")
}) do
            if holder then
                for _, obj in ipairs(holder:GetChildren()) do
                    local n = string.lower(obj.Name)
                    if obj:IsA("Tool") and (string.find(n, "pickaxe", 1, true) or string.find(n, "axe", 1, true)) then
                        tool = obj
                        break
                    end
                end
            end
            if tool then
                break
            end
        end
    end
    if tool and ctx.equipWeapon then
        pcall(ctx.equipWeapon, tool)
    end
    return tool
end
local function scanChocolate(ctx, exclude)
    local eventState = ctx.eventState or EventState
    local zones = ctx.game and ctx.game.Zones
    if type(zones) ~= "table" then
        return nil, nil
    end
    local lobby = workspace:FindFirstChild("Lobby")
    local treeZones = lobby and lobby:FindFirstChild("TreeZones")
    if not treeZones then
        return nil, nil
    end
    local _, _, root = ctx.parts()
    local prioBest, prioZone, prioDist = nil, nil, nil
    local normalBest, normalZone = nil, nil
    for zi = 1, chocBestZone(ctx) do
        local zoneInst = treeZones:FindFirstChild("Zone" .. zi)
        local trees = zoneInst and zoneInst:FindFirstChild("Trees")
        if trees then
            local best, bestDist = nil, nil
            for _, tree in ipairs(trees:GetChildren()) do
                local treeId = tostring(tree:GetAttribute("TreeId") or tree.Name)
                if tree ~= exclude and tree:GetAttribute("State") == "Standing" and (tonumber(tree:GetAttribute("Health")) or 0) > 0 and (ctx.allTrees and isSnowyTarget(tree) or not ctx.allTrees and isChocolateTree(tree)) and not (eventState.Blacklist[treeId] and os.clock() < eventState.Blacklist[treeId]) then
                    local ok, pos = pcall(function()
                        return tree:GetPivot().Position
                    end)
                    if ok and pos and not (pos.X > ctx.cfg.corridorX and ctx.curtain and not ctx.curtain(pos.X)) then
                        local d = root and distXZ(pos, root.Position) or 0
                        if ctx.allTrees and snowyTier(tree) == 1 then
                            if not prioBest or d < prioDist then
                                prioBest, prioZone, prioDist = tree, zi, d
                            end
                        elseif not best or d < bestDist then
                            best, bestDist = tree, d
                        end
                    end
                end
            end
            if best and not normalBest then
                normalBest, normalZone = best, zi
            end
            if not ctx.allTrees and best then
                return best, zi
            end
        end
    end
    if prioBest then
        return prioBest, prioZone
    end
    return normalBest, normalZone
end
local SphinxHangingFruit
local function SphinxChocTick(token, ctx)
    if LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit") then
        return false
    end
    local eventState = ctx.eventState or EventState
    local eventLabel = ctx.allTrees and "Snowy" or "Chocolate"
    local tree, zone = eventState.Target, eventState.Zone
    if tree and (not tree.Parent or tree:GetAttribute("State") ~= "Standing" or (tonumber(tree:GetAttribute("Health")) or 0) <= 0 or not (ctx.allTrees and isSnowyTarget(tree) or not ctx.allTrees and isChocolateTree(tree)) or (eventState.Blacklist[tostring(tree:GetAttribute("TreeId") or tree.Name)] and os.clock() < eventState.Blacklist[tostring(tree:GetAttribute("TreeId") or tree.Name)]) or (tonumber(zone) or 1) > chocBestZone(ctx)) then
        tree, zone = nil, nil
        eventState.Target, eventState.Zone = nil, nil
    end
    if not tree then
        if os.clock() - eventState.LastScan < 1 then
            return false
        end
        eventState.LastScan = os.clock()
        tree, zone = scanChocolate(ctx, nil)
        eventState.Target, eventState.Zone = tree, zone
        if not tree then
            ctx.state.status = "Scanning " .. eventLabel .. " (zone 1-" .. tostring(chocBestZone(ctx)) .. ")"
            ctx.state.nextText = nil
            return false
        end
    end
    local ok, pos = pcall(function()
        return tree:GetPivot().Position
    end)
    if not ok or not pos then
        eventState.Target = nil
        return false
    end
    if ctx.allTrees and isGlowSnowy(tree) then
        eventLabel = "Snowy Glow"
    end
    local _, _, root = ctx.parts()
    if not root then
        return false
    end
    if distXZ(pos, root.Position) > ctx.cfg.chopReach then
        local side = root.Position.X < pos.X and -1 or 1
        local radius = (tonumber(tree:GetAttribute("TrunkRadius")) or 2.4) + 4
        local stand = Vector3.new(pos.X + side * radius, 3, pos.Z)
        if ctx.allTrees then
            ctx.state.status = "Walk to zone " .. tostring(zone) .. " (" .. eventLabel .. ")"
            equipPickaxe(ctx)
            if not WalkToTarget(stand, token, ctx.tokenValid) then
                eventState.Blacklist[tostring(tree:GetAttribute("TreeId") or tree.Name)] = os.clock() + 15
                eventState.Target, eventState.Zone, ctx.state.currentTree = nil, nil, nil
                return false
            end
        else
            ctx.state.status = (TravelState.Method == "Walk" and "Walk zone " or "Spawn zone ") .. tostring(zone) .. " (" .. eventLabel .. ")"
            if not ChopTravelTo(stand) then
                if not ctx.move(token, stand, 4) then
                    eventState.Blacklist[tostring(tree:GetAttribute("TreeId") or tree.Name)] = os.clock() + 15
                    eventState.Target, eventState.Zone, ctx.state.currentTree = nil, nil, nil
                    return false
                end
            end
        end
        if not ctx.tokenValid(token) then
            return false
        end
        local _, _, root2 = ctx.parts()
        if not root2 or distXZ(pos, root2.Position) > ctx.cfg.chopReach + 6 then
            eventState.Blacklist[tostring(tree:GetAttribute("TreeId") or tree.Name)] = os.clock() + 15
            eventState.Target, eventState.Zone, ctx.state.currentTree = nil, nil, nil
            return false
        end
    end
    ctx.state.status = SphinxTreeDesc(tree, zone, ctx.game) or ("Chopping " .. eventLabel .. " zone " .. tostring(zone))
    ctx.state.currentTree = tree
    local nextTree, nextZone = scanChocolate(ctx, tree)
    ctx.state.nextText = nextTree and SphinxTreeDesc(nextTree, nextZone, ctx.game) or ("Scanning " .. eventLabel)
    local remote = ctx.remotes and ctx.remotes.TreeChop
    if not remote then
        return false
    end
    local weapon = equipPickaxe(ctx)
    if not weapon then
        ctx.state.status = "Pickaxe not found"
        return false
    end
    local lastHealth, lastDamage, chopStarted = tonumber(tree:GetAttribute("Health")) or 0, os.clock(), os.clock()
    local cooldown = (tonumber(ctx.game and ctx.game.HitCooldown) or 0.35) + 0.05
    while ctx.tokenValid(token) and tree.Parent and tree:GetAttribute("State") == "Standing" and (not ctx.allTrees or isSnowyTarget(tree)) do
        local health = tonumber(tree:GetAttribute("Health")) or 0
        if health <= 0 then
            break
        end
        if health < lastHealth then
            lastHealth, lastDamage = health, os.clock()
        elseif health > lastHealth then
            lastHealth = health
        end
        if os.clock() - lastDamage > ctx.cfg.chopNoDamage or os.clock() - chopStarted > (tonumber(ctx.cfg.chopMax) or 90) then
            eventState.Blacklist[tostring(tree:GetAttribute("TreeId") or tree.Name)] = os.clock() + 60
            break
        end
        if not weapon or weapon.Parent ~= (LocalPlayer and LocalPlayer.Character) then
            weapon = equipPickaxe(ctx)
        end
        pcall(function()
            remote:FireServer(tree)
        end)
        if ctx.allTrees then
            local waitUntil = os.clock() + swingDelay(cooldown)
            while os.clock() < waitUntil do
                if not tree.Parent or tree:GetAttribute("State") ~= "Standing" or (tonumber(tree:GetAttribute("Health")) or 0) <= 0 or not isSnowyTarget(tree) then
                    break
                end
                task.wait(math.min(0.03, waitUntil - os.clock()))
            end
        else
            task.wait(swingDelay(cooldown))
        end
    end
    if ctx.allTrees then
        if nextTree and nextTree.Parent and nextTree:GetAttribute("State") == "Standing" and (tonumber(nextTree:GetAttribute("Health")) or 0) > 0 and isSnowyTarget(nextTree) then
            eventState.Target, eventState.Zone = nextTree, nextZone
        else
            eventState.Target, eventState.Zone = nil, nil
        end
        ctx.state.currentTree = nil
        return true
    end
    if not (LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit")) and SphinxHangingFruit then
        pcall(SphinxHangingFruit, tree, token, ctx.state, ctx.cfg, ctx.tokenValid, ctx.attr)
    end
    if LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit") and ctx.carry then
        pcall(ctx.carry, token)
    end
    eventState.Target, eventState.Zone, ctx.state.currentTree = nil, nil, nil
    return true
end
local function SphinxSafeAttr(obj, name)
    if not obj then
        return nil
    end
    local ok, value = pcall(function()
        return obj:GetAttribute(name)
    end)
    if ok then
        return value
    end
    return nil
end
local function SphinxToolCount()
    local count = 0
    for _, holder in ipairs({
    LocalPlayer and LocalPlayer.Character,
    LocalPlayer and LocalPlayer:FindFirstChildOfClass("Backpack")
}) do
        if holder then
            for _, obj in ipairs(holder:GetChildren()) do
                if obj:IsA("Tool") then
                    count = count + 1
                end
            end
        end
    end
    return count
end
local function SphinxObjectPos(obj)
    if not obj then
        return nil
    end
    local okPart, isPart = pcall(function()
        return obj:IsA("BasePart")
    end)
    if okPart and isPart then
        return obj.Position
    end
    local ok, pos = pcall(function()
        return obj:GetPivot().Position
    end)
    if ok and pos then
        return pos
    end
    local prompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt and prompt.Parent and prompt.Parent:IsA("BasePart") then
        return prompt.Parent.Position
    end
    for _, descendant in ipairs(obj:GetDescendants()) do
        if descendant:IsA("BasePart") then
            return descendant.Position
        end
    end
    return nil
end
local function SphinxFindPrompt(obj)
    if not obj then
        return nil
    end
    local ok, isPrompt = pcall(function()
        return obj:IsA("ProximityPrompt")
    end)
    if ok and isPrompt then
        return obj
    end
    for _, name in ipairs({ "Interact", "Steal", "StealPrompt", "GiftPrompt", "Claim", "Collect", "BuyPrompt", "Prompt" }) do
        local prompt = obj:FindFirstChild(name, true)
        if prompt and prompt:IsA("ProximityPrompt") then
            return prompt
        end
    end
    return obj:FindFirstChildWhichIsA("ProximityPrompt", true)
end
local function SphinxInteractObject(obj, successFn)
    local function success()
        if not successFn then
            return false
        end
        local ok, value = pcall(successFn)
        return ok and value == true
    end
    if success() then
        return true
    end
    if not obj then
        return false
    end
    local prompt = SphinxFindPrompt(obj)
    if prompt then
        pcall(function()
            prompt:InputHoldBegin()
        end)
        local ok, hold = pcall(function()
            return prompt.HoldDuration
        end)
        task.wait((ok and tonumber(hold) or 0) + 0.3)
        pcall(function()
            prompt:InputHoldEnd()
        end)
        task.wait(0.4)
        if success() then
            return true
        end
        if type(fireproximityprompt) == "function" then
            pcall(fireproximityprompt, prompt)
            task.wait(0.5)
            if success() then
                return true
            end
        end
    end
    local click = obj:FindFirstChildWhichIsA("ClickDetector", true)
    if click and type(fireclickdetector) == "function" then
        pcall(fireclickdetector, click)
        task.wait(0.5)
        if success() then
            return true
        end
    end
    if not prompt and not click and type(firetouchinterest) == "function" then
        local _, _, root = characterParts()
        local part = nil
        if obj:IsA("BasePart") then
            part = obj
        else
            for _, descendant in ipairs(obj:GetDescendants()) do
                if descendant:IsA("BasePart") then
                    part = descendant
                    break
                end
            end
        end
        if root and part then
            pcall(firetouchinterest, root, part, 0)
            task.wait(0.2)
            pcall(firetouchinterest, root, part, 1)
            task.wait(0.5)
        end
    end
    return success()
end
SphinxHangingFruit = function(tree, token, state, cfg, tokenValid, attrFn)
    if not tree or not tokenValid(token) then
        return false
    end
    if attrFn and attrFn("CarriedFruit") then
        return false
    end
    local health = tonumber(SphinxSafeAttr(tree, "Health"))
    local treeState = SphinxSafeAttr(tree, "State")
    if tree.Parent and treeState == "Standing" and (health == nil or health > 0) then
        return false
    end
    local hanging = nil
    local deadline = os.clock() + 2
    while os.clock() < deadline and tokenValid(token) do
        hanging = tree:FindFirstChild("HangingFruit") or tree:FindFirstChild("HangingFruit", true)
        if hanging then
            break
        end
        task.wait(0.1)
    end
    if not hanging then
        return false
    end
    state.currentTree = tree
    local fruitName = SphinxSafeAttr(hanging, "Fruit") or SphinxSafeAttr(tree, "Fruit")
    state.status = "Grabbing " .. tostring(fruitName or "Hanging Fruit")
    local startTools = SphinxToolCount()
    local function success()
        if attrFn and attrFn("CarriedFruit") then
            return true
        end
        return SphinxToolCount() > startTools
    end
    local reach = (cfg and cfg.promptReach) or 6
    local walkDeadline = os.clock() + 8
    local lastMoveTo, lastPos, lastProgress = 0, nil, os.clock()
    while os.clock() < walkDeadline and tokenValid(token) do
        if success() then
            return true
        end
        if not hanging.Parent then
            break
        end
        local pos = SphinxObjectPos(hanging)
        local _, humanoid, root = characterParts()
        if not pos or not humanoid or not root then
            break
        end
        if distXZ(root.Position, pos) <= reach then
            break
        end
        if os.clock() - lastMoveTo >= 0.5 then
            lastMoveTo = os.clock()
            humanoid:MoveTo(Vector3.new(pos.X, root.Position.Y, pos.Z))
        end
        if not lastPos or distXZ(root.Position, lastPos) > 2 then
            lastPos, lastProgress = root.Position, os.clock()
        elseif os.clock() - lastProgress > 2 then
            humanoid.Jump = true
            lastProgress = os.clock()
        end
        task.wait(0.1)
    end
    for attempt = 1, 3 do
        if not tokenValid(token) or success() then
            break
        end
        if not hanging.Parent then
            break
        end
        state.status = "Grabbing " .. tostring(fruitName or "Hanging Fruit") .. " (" .. attempt .. "/3)"
        if SphinxInteractObject(hanging, success) then
            return true
        end
        local pos = SphinxObjectPos(hanging)
        local _, humanoid, root = characterParts()
        if pos and humanoid and root and distXZ(root.Position, pos) > reach then
            humanoid:MoveTo(Vector3.new(pos.X, root.Position.Y, pos.Z))
            task.wait(0.5)
        end
    end
    return success()
end
local GiftState = { LastScan = 0, Target = nil, Blacklist = {}, Count = 0 }
local function giftValid(gift)
    if not gift or not gift.Parent then
        return false
    end
    if GiftState.Blacklist[gift] and os.clock() < GiftState.Blacklist[gift] then
        return false
    end
    local stateAttr = string.lower(tostring(SphinxSafeAttr(gift, "State") or SphinxSafeAttr(gift, "Status") or ""))
    if stateAttr == "claimed" or stateAttr == "opened" or stateAttr == "collected" or stateAttr == "stolen" or stateAttr == "taken" then
        return false
    end
    if SphinxSafeAttr(gift, "Claimed") == true or SphinxSafeAttr(gift, "Opened") == true or SphinxSafeAttr(gift, "Collected") == true or SphinxSafeAttr(gift, "Stolen") == true then
        return false
    end
    if SphinxSafeAttr(gift, "CanSteal") == false or SphinxSafeAttr(gift, "Stealable") == false then
        return false
    end
    return SphinxObjectPos(gift) ~= nil
end
local function scanGift(ctx)
    local folder = workspace:FindFirstChild("MyHolidayGifts")
    if not folder then
        return nil
    end
    local candidates = {}
    local function add(obj, depth)
        if obj:IsA("Folder") and depth < 2 then
            for _, child in ipairs(obj:GetChildren()) do
                add(child, depth + 1)
            end
            return
        end
        if giftValid(obj) and (SphinxFindPrompt(obj) or obj:IsA("BasePart") or obj:IsA("Model")) then
            candidates[#candidates + 1] = obj
            return
        end
        if depth < 2 then
            for _, child in ipairs(obj:GetChildren()) do
                add(child, depth + 1)
            end
        end
    end
    for _, child in ipairs(folder:GetChildren()) do
        add(child, 0)
    end
    local _, _, root = ctx.parts()
    local best, bestDist = nil, nil
    for _, gift in ipairs(candidates) do
        local pos = SphinxObjectPos(gift)
        local distance = root and pos and ctx.dist(pos, root.Position) or 0
        if not best or distance < bestDist then
            best, bestDist = gift, distance
        end
    end
    return best
end
local function giftReturnBase(token, ctx)
    ctx.state.status = "Returning to base"
    ctx.state.nextText = nil
    local base = (ctx.cfg and ctx.cfg.outside) or Vector3.new(60, 3, 0)
    local character, humanoid, root = characterParts()
    if not character or not humanoid or not root then
        return false
    end
    if distXZ(root.Position, base) <= 4 then
        return true
    end
    local saved = {}
    for _, obj in ipairs(character:GetDescendants()) do
        if obj:IsA("BasePart") then
            saved[obj] = obj.CanCollide
            obj.CanCollide = false
        end
    end
    local oldSpeed = humanoid.WalkSpeed
    local core = ExtraState.Core
    local returnSpeed = core and core.fruitSpeedMode == "Normal" and oldSpeed or HoverSpeed.Value
    if core and core.hover == false then
        return WalkToTarget(base, token, ctx.tokenValid, returnSpeed, 4)
    end
    humanoid.WalkSpeed = returnSpeed
    local flyY = 15
    local deadline = os.clock() + 30
    while os.clock() < deadline and ctx.tokenValid(token) do
        character, humanoid, root = characterParts()
        if not character or not humanoid or not root or humanoid.Health <= 0 then
            break
        end
        local offset = Vector3.new(base.X - root.Position.X, 0, base.Z - root.Position.Z)
        if offset.Magnitude <= 4 then
            break
        end
        for _, obj in ipairs(character:GetDescendants()) do
            if obj:IsA("BasePart") and obj.CanCollide then
                if saved[obj] == nil then
                    saved[obj] = true
                end
                obj.CanCollide = false
            end
        end
        local direction = offset.Unit
        local speed = math.clamp(offset.Magnitude * 2, math.min(30, returnSpeed), returnSpeed)
        humanoid:MoveTo(Vector3.new(base.X, flyY, base.Z))
        local vel = root.AssemblyLinearVelocity
        local targetVy = math.clamp((flyY - root.Position.Y) * 3, -20, 25)
        root.AssemblyLinearVelocity = Vector3.new(direction.X * speed, vel.Y + (targetVy - vel.Y) * 0.35, direction.Z * speed)
        task.wait()
    end
    character, humanoid, root = characterParts()
    if humanoid then
        humanoid.WalkSpeed = oldSpeed
        if root then
            humanoid:MoveTo(root.Position)
        end
    end
    for obj, canCollide in pairs(saved) do
        if obj.Parent then
            obj.CanCollide = canCollide
        end
    end
    if root and distXZ(root.Position, base) <= 6 then
        root.CFrame = CFrame.new(base.X, base.Y, base.Z)
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        return true
    end
    return false
end
local StealState = {
    Enabled = false,
    Mode = "Walk",
    Rarity = {},
    Priority = {},
    MinGiant = 0,
    Blacklist = {},
    LastScan = 0
}
local function stealFruitZone(name)
    local cfg = treesConfig()
    if cfg and type(cfg.Zones) == "table" then
        for i, zone in ipairs(cfg.Zones) do
            if zone.Fruit == name then
                return i
            end
        end
    end
    return 0
end
local function stealFruitRarity(name)
    local cfg = eggConfig()
    if cfg and type(cfg.Fruits) == "table" then
        for _, f in pairs(cfg.Fruits) do
            if type(f) == "table" and f.Name == name then
                return f.Rarity or f.Tier
            end
        end
    end
    return nil
end
local function stealRarityOptions()
    local out, seen = {}, {}
    local cfg = eggConfig()
    if cfg and type(cfg.Fruits) == "table" then
        for _, f in pairs(cfg.Fruits) do
            local r = type(f) == "table" and (f.Rarity or f.Tier) or nil
            if r and not seen[r] then
                seen[r] = true
                out[#out + 1] = tostring(r)
            end
        end
    end
    if #out > 0 then
        table.sort(out, function(a, b)
            return tierRank(a) < tierRank(b)
        end)
        return out
    end
    local trees = treesConfig()
    if trees and type(trees.Zones) == "table" then
        for _, zone in ipairs(trees.Zones) do
            if zone.Fruit and not seen[zone.Fruit] then
                seen[zone.Fruit] = true
                out[#out + 1] = tostring(zone.Fruit)
            end
        end
    end
    if #out == 0 then
        out = { "All" }
    end
    return out
end
local function stealRarityMatch(fruit)
    local selected = StealState.Rarity or {}
    if #selected == 0 then
        return true
    end
    local rarity, zone = stealFruitRarity(fruit), stealFruitZone(fruit)
    for _, sel in ipairs(selected) do
        if sel == "All" or sel == fruit or sel == rarity or sel == "Zone " .. zone then
            return true
        end
    end
    return false
end
local function stealPriorityMatch(mut, giant)
    local selected = StealState.Priority or {}
    if #selected == 0 then
        return true, 999
    end
    local parts = mutationParts(mut)
    for i, sel in ipairs(selected) do
        if sel == "Normal" and #parts == 0 then
            return true, i
        end
        if sel == "Any mutation" and #parts > 0 then
            return true, i
        end
        if sel == "Giant" and giant > 0 then
            return true, i
        end
        for _, part in ipairs(parts) do
            if sel == part then
                return true, i
            end
        end
    end
    return false, 999
end
local function scanStealTarget()
    local _, _, myRoot = characterParts()
    local best, bestKey = nil, nil
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and not (StealState.Blacklist[player] and os.clock() < StealState.Blacklist[player]) then
            local fruit = player:GetAttribute("CarriedFruit")
            local giant = tonumber(player:GetAttribute("CarriedGiant")) or 0
            local mut = tostring(player:GetAttribute("CarriedMutation") or "Normal")
            local character = player.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if fruit and root and humanoid and humanoid.Health > 0 and giant >= StealState.MinGiant and stealRarityMatch(fruit) then
                local ok, prioIndex = stealPriorityMatch(mut, giant)
                if ok then
                    local dist = myRoot and distXZ(myRoot.Position, root.Position) or 0
                    local key = { -prioIndex, mutationScore(mut), giant, stealFruitZone(fruit), -dist }
                    local better = best == nil
                    if best then
                        for i = 1, #key do
                            if key[i] ~= bestKey[i] then
                                better = key[i] > bestKey[i]
                                break
                            end
                        end
                    end
                    if better then
                        best, bestKey = { player = player, fruit = fruit, mut = mut, giant = giant }, key
                    end
                end
            end
        end
    end
    return best
end
local function equipBat()
    local character, humanoid = characterParts()
    if not character or not humanoid then
        return nil
    end
    for _, obj in ipairs(character:GetChildren()) do
        if obj:IsA("Tool") and string.find(string.lower(obj.Name), "bat", 1, true) then
            return obj
        end
    end
    local backpack = LocalPlayer and LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack then
        for _, obj in ipairs(backpack:GetChildren()) do
            if obj:IsA("Tool") and string.find(string.lower(obj.Name), "bat", 1, true) then
                pcall(function()
                    humanoid:EquipTool(obj)
                end)
                return obj
            end
        end
    end
    return nil
end
local function batSwingRemote()
    local rs = game:GetService("ReplicatedStorage")
    local eggGame = rs:FindFirstChild("EggGame")
    local remotes = eggGame and eggGame:FindFirstChild("Remotes")
    return remotes and remotes:FindFirstChild("BatSwing") or nil
end
local function groundFruitSnapshot()
    local set = {}
    local ground = workspace:FindFirstChild("GroundFruits")
    if ground then
        for _, fruit in ipairs(ground:GetChildren()) do
            set[fruit] = true
            local uid = fruit:GetAttribute("FruitUid")
            if uid ~= nil then
                set["uid:" .. tostring(uid)] = true
            end
        end
    end
    return set
end
local function findDroppedFruit(snapshot, fruit, mut, giant, nearPos)
    local ground = workspace:FindFirstChild("GroundFruits")
    if not ground then
        return nil
    end
    local best, bestDist = nil, 60
    for _, obj in ipairs(ground:GetChildren()) do
        local uid = obj:GetAttribute("FruitUid")
        local isNew = not snapshot[obj] and not (uid ~= nil and snapshot["uid:" .. tostring(uid)])
        if isNew and obj:GetAttribute("Fruit") == fruit and tostring(obj:GetAttribute("Mutation") or "Normal") == mut and (tonumber(obj:GetAttribute("Giant")) or 0) == giant then
            local pos = SphinxObjectPos(obj)
            local dist = pos and nearPos and distXZ(pos, nearPos) or 0
            if dist < bestDist then
                best, bestDist = obj, dist
            end
        end
    end
    return best
end
local function stealReturnBase(token, ctx)
    if not (LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit")) then
        return
    end
    ctx.state.status = "Steal: bringing fruit to base"
    if ctx.carry then
        pcall(ctx.carry, token)
    end
    local _, _, root = characterParts()
    local base = (ctx.cfg and ctx.cfg.outside) or Vector3.new(60, 3, 0)
    if LocalPlayer:GetAttribute("CarriedFruit") and root and distXZ(root.Position, base) > 6 then
        giftReturnBase(token, ctx)
    end
end
local function SphinxStealTick(token, ctx)
    if not StealState.Enabled then
        return false
    end
    if LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit") then
        stealReturnBase(token, ctx)
        return true
    end
    if os.clock() - StealState.LastScan < 0.5 then
        return false
    end
    StealState.LastScan = os.clock()
    local target = scanStealTarget()
    if not target then
        ctx.state.status = "Scanning Steal"
        ctx.state.nextText = nil
        return false
    end
    local player, fruit, mut, giant = target.player, target.fruit, target.mut, target.giant
    local snapshot = groundFruitSnapshot()
    local label = tostring(fruit) .. (mut ~= "Normal" and " (" .. mut .. ")" or "") .. (giant > 0 and " Giant " .. giant .. "%" or "")
    ctx.state.status = "Steal: " .. label .. " - " .. player.Name
    ctx.state.nextText = "BatSwing, grab drop, return base"
    local _, humanoid0 = characterParts()
    local oldSpeed = humanoid0 and humanoid0.WalkSpeed or 16
    local saved, hoverCharacter = {}, nil
    local chaseSpeed = math.clamp(math.max(oldSpeed, 75), 75, 350)
    if StealState.Mode == "Instant" then
        StealState.Mode = "Walk"
    end
    local deadline, lastSwing, lastMoveTo, resetDone, dropped, lastTargetPos = os.clock() + 45, 0, 0, false, false, nil
    while ctx.tokenValid(token) and StealState.Enabled and os.clock() < deadline do
        if LocalPlayer:GetAttribute("CarriedFruit") then
            break
        end
        local character = player.Parent and player.Character
        local targetRoot = character and character:FindFirstChild("HumanoidRootPart")
        local targetHumanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not targetRoot or not targetHumanoid or targetHumanoid.Health <= 0 then
            dropped = player:GetAttribute("CarriedFruit") ~= fruit
            break
        end
        if player:GetAttribute("CarriedFruit") ~= fruit or tostring(player:GetAttribute("CarriedMutation") or "Normal") ~= mut or (tonumber(player:GetAttribute("CarriedGiant")) or 0) ~= giant then
            dropped = true
            break
        end
        lastTargetPos = targetRoot.Position
        local myCharacter, humanoid, root = characterParts()
        if not myCharacter or not humanoid or not root or humanoid.Health <= 0 then
            break
        end
        equipBat()
        local dist = distXZ(root.Position, targetRoot.Position)
        if StealState.Mode == "Reset" and not resetDone and dist > 30 then
            resetDone = true
            humanoid:MoveTo(root.Position)
            task.wait(1.5)
            local freshCharacter = player.Parent and player.Character
            local freshRoot = freshCharacter and freshCharacter:FindFirstChild("HumanoidRootPart")
            if freshRoot and ctx.tokenValid(token) and StealState.Enabled and player:GetAttribute("CarriedFruit") == fruit then
                ResetTeleportTo(Vector3.new(freshRoot.Position.X - 3, 3, freshRoot.Position.Z))
            end
        end
        myCharacter, humanoid, root = characterParts()
        if not humanoid or not root then
            break
        end
        dist = distXZ(root.Position, targetRoot.Position)
        local targetSpeed = targetHumanoid.WalkSpeed or 16
        chaseSpeed = math.clamp(math.max(oldSpeed, 75, targetSpeed + 30, targetSpeed * 1.35), 75, 350)
        local targetVel = targetRoot.AssemblyLinearVelocity
        local lead = math.clamp(dist / math.max(chaseSpeed, 1), 0, 0.35)
        local aimPos = targetRoot.Position + Vector3.new(targetVel.X, 0, targetVel.Z) * lead
        if StealState.Mode == "Hover" then
            if myCharacter ~= hoverCharacter then
                hoverCharacter = myCharacter
                for _, obj in ipairs(myCharacter:GetDescendants()) do
                    if obj:IsA("BasePart") then
                        if saved[obj] == nil then
                            saved[obj] = obj.CanCollide
                        end
                        obj.CanCollide = false
                    end
                end
            end
            humanoid.WalkSpeed = chaseSpeed
            if os.clock() - lastMoveTo >= 0.1 then
                lastMoveTo = os.clock()
                humanoid:MoveTo(Vector3.new(aimPos.X, 5, aimPos.Z))
            end
            local offset = Vector3.new(aimPos.X - root.Position.X, 0, aimPos.Z - root.Position.Z)
            local direction = offset.Magnitude > 0.1 and offset.Unit or Vector3.zero
            local speed = math.clamp(offset.Magnitude * 3 + targetSpeed, 0, chaseSpeed)
            local vel = root.AssemblyLinearVelocity
            local targetVy = math.clamp((5 - root.Position.Y) * 4, -25, 25)
            root.AssemblyLinearVelocity = Vector3.new(direction.X * speed, vel.Y + (targetVy - vel.Y) * 0.35, direction.Z * speed)
        else
            humanoid.WalkSpeed = chaseSpeed
            if os.clock() - lastMoveTo >= 0.1 then
                lastMoveTo = os.clock()
                humanoid:MoveTo(aimPos)
            end
        end
        if dist <= 7 and os.clock() - lastSwing >= 0.1 then
            lastSwing = os.clock()
            local remote = batSwingRemote()
            if remote then
                pcall(function()
                    remote:FireServer()
                end)
            end
        end
        task.wait(0.05)
    end
    for obj, canCollide in pairs(saved) do
        if obj.Parent then
            obj.CanCollide = canCollide
        end
    end
    local _, humanoid, root = characterParts()
    if humanoid then
        humanoid.WalkSpeed = oldSpeed
        if root then
            humanoid:MoveTo(root.Position)
        end
    end
    if LocalPlayer:GetAttribute("CarriedFruit") then
        stealReturnBase(token, ctx)
        return true
    end
    if dropped and ctx.tokenValid(token) and StealState.Enabled then
        ctx.state.status = "Steal: grabbing " .. label
        local dropDeadline, droppedFruit = os.clock() + 3, nil
        while os.clock() < dropDeadline and not droppedFruit do
            droppedFruit = findDroppedFruit(snapshot, fruit, mut, giant, lastTargetPos)
            if not droppedFruit then
                task.wait(0.1)
            end
        end
        if droppedFruit then
            local pos = SphinxObjectPos(droppedFruit)
            if pos then
                if StealState.Mode == "Hover" then
                    HoverGlideTo(pos, 5, function()
                        return ctx.tokenValid(token) and StealState.Enabled
                    end, chaseSpeed, 3)
                else
                    WalkToTarget(pos, token, ctx.tokenValid, 100, 3)
                end
            end
            SphinxInteractObject(droppedFruit, function()
                return LocalPlayer:GetAttribute("CarriedFruit") ~= nil
            end)
            if LocalPlayer:GetAttribute("CarriedFruit") then
                stealReturnBase(token, ctx)
                return true
            end
        end
    end
    StealState.Blacklist[player] = os.clock() + 15
    return true
end
local function buildStealTab(tab, mutationNames, core, startLoop)
    tab:CreateSection("Auto Steal Fruit")
    tab:CreateToggle({
        Name = "Auto Steal Fruit",
        Desc = "Scan carried fruit, chase player, BatSwing, grab drop, return base",
        Default = false,
        Flag = "CT2StealFruit",
        Callback = function(v)
            StealState.Enabled = v == true
            if core then
                core.stealFruit = StealState.Enabled
                if not StealState.Enabled then
                    core.token = (core.token or 0) + 1
                end
            end
            if startLoop then
                startLoop()
            end
        end
    })
    local modeElement
    modeElement = tab:CreateDropdown({
        Name = "Mode",
        Desc = "Walk: WalkTo player. Hover: hover Y5. Reset: reset-spawn near player. Instant khusus Premium",
        Options = { "Walk", "Hover", "Reset", "Instant =\018" },
        Default = "Walk",
        Flag = "CT2StealMode",
        Callback = function(v)
            local mode = tostring(v or "Walk")
            if mode == "Instant" or mode == "Instant =\018" then
                local back = StealState.Mode
                if back == "Instant" then
                    back = "Walk"
                end
                StealState.Mode = back
                extraNotify("Steal", "Mode Instant khusus Premium")
                task.defer(function()
                    if modeElement then
                        for _, m in ipairs({ "Set", "SetValue", "Update", "Refresh" }) do
                            local fn = modeElement[m]
                            if type(fn) == "function" then
                                pcall(fn, modeElement, back)
                                break
                            end
                        end
                    end
                end)
            else
                StealState.Mode = mode
            end
        end
    })
    tab:CreateSection("Filter")
    tab:CreateDropdown({
        Name = "Rarity",
        Desc = "Empty = all",
        Options = stealRarityOptions(),
        Default = {},
        Multi = true,
        Flag = "CT2StealRarity",
        Callback = function(v)
            StealState.Rarity = type(v) == "table" and v or {}
        end
    })
    local priorityOptions = { "Normal", "Any mutation", "Giant" }
    for _, name in ipairs(mutationNames or {}) do
        priorityOptions[#priorityOptions + 1] = tostring(name)
    end
    tab:CreateDropdown({
        Name = "Priority",
        Desc = "Empty = all. Urutan pilihan = prioritas",
        Options = priorityOptions,
        Default = {},
        Multi = true,
        Flag = "CT2StealPriority",
        Callback = function(v)
            StealState.Priority = type(v) == "table" and v or {}
        end
    })
    tab:CreateInput({
        Name = "Min Giant",
        Desc = "Minimum CarriedGiant %",
        Default = "0",
        Numeric = true,
        Flag = "CT2StealMinGiant",
        Callback = function(v)
            StealState.MinGiant = math.clamp(tonumber(v) or 0, 0, 100000)
        end
    })
end
local function SphinxGiftTick(token, ctx)
    local gift = GiftState.Target
    if gift and not giftValid(gift) then
        gift, GiftState.Target = nil, nil
    end
    if not gift then
        if os.clock() - GiftState.LastScan < 1 then
            return false
        end
        GiftState.LastScan = os.clock()
        gift = scanGift(ctx)
        GiftState.Target = gift
        if not gift then
            ctx.state.status = "Scanning Gift"
            ctx.state.nextText = nil
            return false
        end
    end
    local pos = SphinxObjectPos(gift)
    if not pos then
        GiftState.Target = nil
        return false
    end
    ctx.state.currentGift = gift
    local _, _, root = ctx.parts()
    if not root then
        return false
    end
    local side = root.Position.X < pos.X and -1 or 1
    local stand = Vector3.new(pos.X + side * 4, 3, pos.Z)
    ctx.state.status = "Stealing Gift"
    ctx.state.nextText = "Returning to base"
    if distXZ(root.Position, pos) > ((ctx.cfg and ctx.cfg.promptReach) or 6) then
        ChopTravelTo(stand)
        if not ctx.tokenValid(token) then
            return true
        end
        local _, _, root2 = characterParts()
        if root2 and distXZ(root2.Position, pos) > ((ctx.cfg and ctx.cfg.promptReach) or 6) then
            root2.CFrame = CFrame.new(stand)
            root2.AssemblyLinearVelocity = Vector3.zero
            root2.AssemblyAngularVelocity = Vector3.zero
        end
    end
    ctx.state.status = "Interacting Gift"
    ctx.state.nextText = "Returning to base"
    local startTools = SphinxToolCount()
    local function success()
        return not gift.Parent or (LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit")) or SphinxToolCount() > startTools
    end
    SphinxInteractObject(gift, success)
    if success() then
        GiftState.Count = GiftState.Count + 1
        ctx.state.gifts = GiftState.Count
    else
        GiftState.Blacklist[gift] = os.clock() + 30
    end
    GiftState.Target = nil
    giftReturnBase(token, ctx)
    ctx.state.currentGift = nil
    return true
end
task.spawn(function()
    while true do
        task.wait(0.5)
        local state = SphinxStateRef
        if state and not state.stop and LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit") then
            local anyOn = state.chop or state.choc or state.gift or state.stealFruit or state.train or state.hatch or state.place or state.feed or state.take or state.sell or state.equipBest or state.plant or state.upPen or state.trail or state.buyMount or state.autoMount
            local _, _, root = characterParts()
            if not anyOn and root and distXZ(root.Position, Vector3.new(60, 3, 0)) > 6 then
                local tok = state.token
                giftReturnBase(tok, {
                    state = state,
                    cfg = { outside = Vector3.new(60, 3, 0) },
                    tokenValid = function(t)
                        return SphinxStateRef and SphinxStateRef.token == t and not SphinxStateRef.stop
                    end
                })
            end
        end
    end
end)
local WatchdogState = { Timeout = 15, Cooldown = {} }
local function watchdogId(obj)
    if not obj then
        return "nil"
    end
    local ok, id = pcall(function()
        return obj:GetDebugId()
    end)
    if ok and id then
        return tostring(id)
    end
    return tostring(obj)
end
local function watchdogSignature(state, key)
    local parts = {
        tostring(state.status),
        tostring(state.nextText),
        tostring(state.fruits),
        tostring(state.fed),
        tostring(state.taken),
        tostring(state.hatched),
        tostring(state.sold),
        tostring(state.pops),
        tostring(state.gifts)
    }
    local character, humanoid, root = characterParts()
    parts[#parts + 1] = watchdogId(character)
    if root then
        parts[#parts + 1] = math.floor(root.Position.X / 2) .. "," .. math.floor(root.Position.Y / 2) .. "," .. math.floor(root.Position.Z / 2)
    end
    if humanoid then
        parts[#parts + 1] = tostring(math.floor(humanoid.Health))
    end
    parts[#parts + 1] = tostring(LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit"))
    parts[#parts + 1] = tostring(SphinxToolCount())
    if key == "chop" or key == "choc" or key == "snowball" then
        local tree = state.currentTree or EventState.Target or SnowballState.Target
        if tree then
            parts[#parts + 1] = watchdogId(tree) .. ":" .. tostring(tree.Parent ~= nil) .. ":" .. tostring(SphinxSafeAttr(tree, "State")) .. ":" .. tostring(SphinxSafeAttr(tree, "Health"))
        end
    end
    if key == "gift" then
        local gift = state.currentGift or GiftState.Target
        if gift then
            parts[#parts + 1] = watchdogId(gift) .. ":" .. tostring(gift.Parent ~= nil)
        end
    end
    return table.concat(parts, "|")
end
local function SphinxWrapWatchdog(features, state)
    for _, feature in ipairs(features) do
        if type(feature.tick) == "function" and not feature.watchdog then
            feature.watchdog = true
            local original = feature.tick
            local key = tostring(feature.key or feature.field or "feature")
            feature.tick = function(token)
                if WatchdogState.Cooldown[key] and os.clock() < WatchdogState.Cooldown[key] then
                    return false
                end
                local done, result, err = false, nil, nil
                task.spawn(function()
                    local ok, res = pcall(original, token)
                    if ok then
                        result = res
                    else
                        err = res
                    end
                    done = true
                end)
                local lastSignature = watchdogSignature(state, key)
                local lastProgress, lastCheck, travelSince = os.clock(), os.clock(), nil
                while not done do
                    task.wait(0.1)
                    if done then
                        break
                    end
                    local now = os.clock()
                    if now - lastCheck >= 0.25 then
                        lastCheck = now
                        local signature = watchdogSignature(state, key)
                        if signature ~= lastSignature then
                            lastSignature, lastProgress = signature, now
                        end
                    end
                    if ResetTeleport.Active or TravelState.Busy then
                        if not travelSince then
                            travelSince = now
                        end
                        if now - travelSince < 25 then
                            lastProgress = now
                        end
                    else
                        travelSince = nil
                    end
                    if now - lastProgress >= WatchdogState.Timeout then
                        state.status = "Timeout 15s: " .. key .. " restarting"
                        if state.token == token then
                            state.token = state.token + 1
                        end
                        local waitUntil = now + 3
                        while not done and os.clock() < waitUntil do
                            task.wait(0.1)
                        end
                        if not done then
                            WatchdogState.Cooldown[key] = os.clock() + 5
                        end
                        return true
                    end
                end
                if err then
                    error(err, 0)
                end
                return result
            end
        end
    end
end
local function MakeSphinxShim()
    local Lib = { Flags = {}, Destroyed = false }
    local Window = nil
    local WindowShim = {}
    local TabInfo = {
        Info = { Title = "Info", Icon = "info", Acc = "Status", AccIcon = "activity" },
        ["Chop and Fruits"] = { Title = "Chop", Icon = "axe", Acc = "AutoChop", AccIcon = "axe" },
        Training = { Title = "Training", Icon = "dumbbell", Acc = "AutoTrain", AccIcon = "dumbbell" },
        Feeding = { Title = "Feeding", Icon = "apple", Acc = "AutoFeed", AccIcon = "apple" },
        Eggs = { Title = "Eggs", Icon = "egg", Acc = "AutoTake", AccIcon = "egg" },
        Shop = { Title = "Shop", Icon = "shopping-cart", Acc = "Trail", AccIcon = "route" },
        Settings = { Title = "Misc", Icon = "sliders-horizontal", Acc = "Safety", AccIcon = "shield" },
        Webhook = { Title = "Webhook", Icon = "webhook", Acc = "Webhook", AccIcon = "webhook" },
        Tracker = { Title = "Tracker", Icon = "radar", Acc = "Tracker", AccIcon = "radar" },
        Steal = { Title = "Steal", Icon = "swords", Acc = "Auto Steal Fruit", AccIcon = "swords" },
        Event = { Title = "Event", Icon = "candy", Acc = "Auto Chop Chocolate", AccIcon = "candy" },
        Experiment = { Title = "Experiment", Icon = "flask-conical", Acc = "Fast Swing", AccIcon = "zap" }
    }
    local SectionInfo = {
        ["Zones (live)"] = { "Zones", "map" },
        ["Mutations to hunt"] = { "Mutations", "sparkles" },
        ["Fallen fruits"] = { "Fallen Fruits", "cherry" },
        ["Plant a Fruit"] = { "Plant", "sprout" },
        ["Auto Sell"] = { "Auto Sell", "coins" },
        ["Info Eggs"] = { "Info Eggs", "eye" },
        Pen = { "Pen", "box" },
        Webhook = { "Webhook", "webhook" },
        Tracker = { "Tracker", "radar" },
        Filter = { "Filter", "filter" },
        ["Auto Steal Fruit"] = { "Auto Steal Fruit", "swords" },
        List = { "List", "list" },
        ["Auto Chop Chocolate"] = { "Auto Chop Chocolate", "candy" },
        ["Auto Gift"] = { "Auto Gift", "gift" },
        Snowball = { "Snowball", "snowflake" },
        Training = { "Training", "dumbbell" },
        ["Fast Swing"] = { "Fast Swing", "zap" }
    }
    local TriggerInfo = { ["AutoBuy Mount"] = { "Mount", "paw-print" } }
    local LabelIcon = {
        Doing = "activity",
        Player = "user",
        Session = "clock",
        ["Your zone"] = "map-pin",
        ["Lower zones"] = "layers",
        Ground = "cherry",
        Warning = "triangle-alert",
        Status = "activity",
        ["Best first"] = "radar"
    }
    local function safeIndex(obj, key)
        if obj == nil then
            return nil
        end
        local ok, res = pcall(function()
            return obj[key]
        end)
        if ok then
            return res
        end
        return nil
    end
    local function keyCode(name)
        if type(name) ~= "string" then
            return nil
        end
        local ok, res = pcall(function()
            return Enum.KeyCode[name]
        end)
        if ok then
            return res
        end
        return nil
    end
    local function unwrap(v)
        if type(v) == "table" then
            if v[1] ~= nil then
                return v[1]
            end
            if v.Value ~= nil then
                return v.Value
            end
            if v.value ~= nil then
                return v.value
            end
            if v.Name ~= nil then
                return v.Name
            end
            if v.name ~= nil then
                return v.name
            end
            if v.Title ~= nil then
                return v.Title
            end
            if v.title ~= nil then
                return v.title
            end
        end
        return v
    end
    local function notify(title, content, kind, duration)
        local fn = safeIndex(Window, "Notify")
        if type(fn) == "function" then
            pcall(fn, Window, title or "Sphinx", content or "", kind or "info", duration or 3)
        end
    end
    local function setMenuKey(key)
        local name = unwrap(key)
        if typeof(name) == "EnumItem" then
            name = name.Name
        end
        name = tostring(name or "RightControl")
        Lib.MenuKey = name
        if Window then
            local kc = keyCode(name)
            for _, m in ipairs({ "SetKeybind", "SetToggleKey", "SetMenuKey" }) do
                local fn = safeIndex(Window, m)
                if type(fn) == "function" then
                    if kc then
                        pcall(fn, Window, kc)
                    end
                    pcall(fn, Window, name)
                    break
                end
            end
            if kc then
                pcall(function()
                    Window.ToggleKey = kc
                end)
            end
        end
    end
    function Lib.SetTheme() end
    function Lib.MainCredit() end
    function Lib.SetScriptName() end
    function Lib.Fleet() end
    function Lib.Notify(_, opts)
        if type(opts) == "table" then
            notify(opts.Title or "Sphinx", opts.Content or opts.Desc or "", "info", opts.Duration or 3)
        end
    end
    function Lib.SetKeybind(_, key)
        setMenuKey(key)
    end
    function WindowShim.SetKeybind(_, key)
        setMenuKey(key)
    end
    function WindowShim.Destroy()
        Lib.Destroyed = true
        if Window then
            for _, m in ipairs({ "Destroy", "Unload", "Close", "Remove" }) do
                local fn = safeIndex(Window, m)
                if type(fn) == "function" then
                    pcall(fn, Window)
                    break
                end
            end
            for _, f in ipairs({ "Gui", "ScreenGui", "Main", "Frame", "Root", "Holder", "UI" }) do
                local obj = safeIndex(Window, f)
                if typeof(obj) == "Instance" then
                    pcall(function()
                        obj:Destroy()
                    end)
                end
            end
        end
    end
    local function ensureAccordion(tab, title, icon)
        if tab._acc and tab._accTitle == title then
            return tab._acc
        end
        local acc = nil
        local fn = safeIndex(tab._tab, "Accordion")
        if type(fn) == "function" then
            local ok, res = pcall(fn, tab._tab, { Title = title, Icon = Icon(icon), Open = true })
            if ok and res then
                acc = res
            else
                local ok2, res2 = pcall(fn, tab._tab, { Title = title, Open = true })
                if ok2 and res2 then
                    acc = res2
                end
            end
        end
        tab._acc = acc or tab._tab
        tab._accTitle = title
        return tab._acc
    end
    local function currentAccordion(tab, elementName)
        local trig = elementName and TriggerInfo[elementName]
        if trig then
            return ensureAccordion(tab, trig[1], trig[2])
        end
        if tab._acc then
            return tab._acc
        end
        local info = TabInfo[tab._name]
        if info then
            return ensureAccordion(tab, info.Acc, info.AccIcon)
        end
        return ensureAccordion(tab, tab._name or "Main", "box")
    end
    local function createElement(tab, elementName, method, opts)
        local acc = currentAccordion(tab, elementName)
        local fn = safeIndex(acc, method)
        if type(fn) == "function" then
            local ok, res = pcall(fn, acc, opts)
            if ok then
                return res
            end
        end
        if acc ~= tab._tab then
            local fn2 = safeIndex(tab._tab, method)
            if type(fn2) == "function" then
                local ok, res = pcall(fn2, tab._tab, opts)
                if ok then
                    return res
                end
            end
        end
        return nil
    end
    local function wrapCallback(orig, normalize)
        local state = { count = 0, value = nil }
        local function fire(v)
            local nv = normalize(v)
            state.count = state.count + 1
            state.value = nv
            if orig then
                local ok, err = pcall(orig, nv)
                if not ok then
                    warn("[Sphinx] " .. tostring(err))
                end
            end
        end
        return fire, state
    end
    local function registerFlag(flag, element, fire, state, defaultValue)
        if not flag then
            return
        end
        local wrapper = { Value = defaultValue, Element = element }
        function wrapper.Set(self, value)
            local before = state and state.count or 0
            if element then
                for _, m in ipairs({ "Set", "SetValue", "Update", "Refresh" }) do
                    local fn = safeIndex(element, m)
                    if type(fn) == "function" then
                        pcall(fn, element, value)
                        break
                    end
                end
                pcall(function()
                    if element.Value ~= nil then
                        element.Value = value
                    end
                end)
            end
            self.Value = value
            if fire and state and state.count == before then
                fire(value)
            end
        end
        function wrapper.Get(self)
            return self.Value
        end
        Lib.Flags[flag] = wrapper
    end
    local function normalizeToggle(v)
        return unwrap(v) == true
    end
    local function normalizeSingle(v)
        return unwrap(v)
    end
    local function normalizeMulti(v)
        if type(v) ~= "table" then
            if v == nil then
                return {}
            end
            return { v }
        end
        if #v > 0 then
            return v
        end
        local out = {}
        for k, val in pairs(v) do
            if val == true and type(k) == "string" then
                out[#out + 1] = k
            elseif type(val) == "string" then
                out[#out + 1] = val
            end
        end
        return out
    end
    local function normalizeSlider(v)
        local n = tonumber(unwrap(v))
        if n == nil then
            return unwrap(v)
        end
        return n
    end
    local function normalizeInput(v)
        local u = unwrap(v)
        if u == nil then
            return ""
        end
        return tostring(u)
    end
    local function normalizeKeybind(v)
        local u = unwrap(v)
        if typeof(u) == "EnumItem" then
            return u.Name
        end
        if u == nil then
            return "RightControl"
        end
        return tostring(u)
    end
    local TabMethods = {}
    function TabMethods.CreateSection(tab, name)
        local info = SectionInfo[name]
        if info then
            ensureAccordion(tab, info[1], info[2])
        else
            ensureAccordion(tab, tostring(name or "Section"), "box")
        end
    end
    function TabMethods.CreateLabel(tab, opts)
        opts = opts or {}
        local title = tostring(opts.Name or opts.Title or "Info")
        local iconName = LabelIcon[title]
        if not iconName and string.sub(title, 1, 4) == "Pen " then
            iconName = "egg"
        end
        iconName = iconName or "info"
        local function readText()
            if type(opts.Update) == "function" then
                local ok, res = pcall(opts.Update)
                if ok and res ~= nil then
                    return tostring(res)
                end
            end
            return "-"
        end
        local text = readText()
        local function targetIcon(value)
            local s = string.lower(tostring(value))
            if string.find(s, "gift", 1, true) or string.find(s, "stealing", 1, true) or string.find(s, "returning to base", 1, true) then
                return Icon("gift")
            end
            if string.find(s, "chocolate", 1, true) then
                return Icon("candy")
            end
            if string.find(s, "chopping", 1, true) or string.find(s, "spawn zone", 1, true) or string.find(s, "leaving training", 1, true) or string.find(s, "teleport", 1, true) then
                return Icon("axe")
            end
            if string.find(s, "grabbing", 1, true) or string.find(s, "bringing", 1, true) or string.find(s, "fruit bag", 1, true) or string.find(s, "scanning", 1, true) then
                return Icon("cherry")
            end
            if string.find(s, "feeding", 1, true) then
                return Icon("apple")
            end
            if string.find(s, "egg", 1, true) or string.find(s, "hatching", 1, true) then
                return Icon("egg")
            end
            if string.find(s, "training", 1, true) then
                return "training"
            end
            if string.find(s, "buying", 1, true) or string.find(s, "selling", 1, true) then
                return "shop"
            end
            if string.find(s, "garden", 1, true) or string.find(s, "plant", 1, true) then
                return Icon("sprout")
            end
            if string.find(s, "equipping", 1, true) or string.find(s, "pet", 1, true) then
                return "pets"
            end
            if string.find(s, "upgrading", 1, true) then
                return "home"
            end
            if string.find(s, "waiting", 1, true) or string.find(s, "no ", 1, true) then
                return "clock"
            end
            return "bot"
        end
        local function targetIdle(value)
            local s = string.lower(tostring(value))
            return s == "" or s == "-" or string.sub(s, 1, 4) == "idle"
        end
        local function targetLines(value)
            local s = tostring(value)
            if #s > 56 then
                s = string.sub(s, 1, 53) .. "..."
            end
            local lines = { { { "Target  ", "gray" }, { s, "white" }, Size = 13 } }
            local lower = string.lower(s)
            if SphinxStateRef and SphinxStateRef.nextText then
                local n = tostring(SphinxStateRef.nextText)
                if #n > 56 then
                    n = string.sub(n, 1, 53) .. "..."
                end
                lines[#lines + 1] = { { "Next:  ", "gray" }, { n, "white" }, Size = 13 }
            end
            lines[#lines + 1] = { { "Sphinx  ", "gray" }, { "Chop Egg v1.1.24", "purple" }, Size = 13 }
            return lines
        end
        local function statusBadge(value)
            local s = string.lower(tostring(value))
            if targetIdle(s) then
                return "IDLE", "warn"
            end
            if string.find(s, "failed", 1, true) or string.find(s, "error", 1, true) or string.find(s, "detected", 1, true) then
                return "ERROR", "bad"
            end
            if string.find(s, "waiting", 1, true) or string.sub(s, 1, 3) == "no " then
                return "WAIT", "warn"
            end
            if string.find(s, "scanning", 1, true) then
                return "SCAN", "warn"
            end
            if string.find(s, "gift", 1, true) or string.find(s, "stealing", 1, true) then
                return "GIFT", "ok"
            end
            if string.find(s, "chocolate", 1, true) then
                return "CHOCO", "ok"
            end
            if string.find(s, "snow", 1, true) then
                return "SNOW", "ok"
            end
            if string.find(s, "grabbing", 1, true) or string.find(s, "bringing", 1, true) then
                return "GRAB", "ok"
            end
            if string.find(s, "chopping", 1, true) or string.find(s, "spawn zone", 1, true) or string.find(s, "walk zone", 1, true) then
                return "CHOP", "ok"
            end
            if string.find(s, "feeding", 1, true) then
                return "FEED", "ok"
            end
            if string.find(s, "training", 1, true) then
                return "TRAIN", "ok"
            end
            if string.find(s, "egg", 1, true) or string.find(s, "hatching", 1, true) then
                return "EGG", "ok"
            end
            if string.find(s, "selling", 1, true) or string.find(s, "buying", 1, true) then
                return "SHOP", "ok"
            end
            if string.find(s, "teleport", 1, true) or string.find(s, "returning", 1, true) then
                return "MOVE", "ok"
            end
            return "RUN", "ok"
        end
        local function statusDesc(value)
            local d = tostring(value)
            if SphinxStateRef and SphinxStateRef.nextText then
                d = d .. "\nNext: " .. tostring(SphinxStateRef.nextText)
            end
            return d
        end
        local targetCard, targetCardKind, lastTargetIcon = nil, nil, nil
        local function setTargetVisible(visible)
            if not targetCard then
                return
            end
            if targetCardKind == "Card" then
                local fn = safeIndex(targetCard, "SetVisible")
                if type(fn) == "function" then
                    pcall(fn, targetCard, visible)
                end
            else
                local fn = safeIndex(targetCard, visible and "Show" or "Hide")
                if type(fn) == "function" then
                    pcall(fn, targetCard)
                end
            end
        end
        if title == "Doing" then
            lastTargetIcon = targetIcon(text)
            local fn = safeIndex(Window, "Card")
            if type(fn) == "function" then
                local ok, res = pcall(fn, Window, { Icon = lastTargetIcon, Lines = targetLines(text) })
                if ok then
                    targetCard, targetCardKind = res, "Card"
                end
            end
            if targetIdle(text) then
                setTargetVisible(false)
            end
        end
        local card, cardKind = nil, nil
        if title == "Doing" then
            local badge, kind = statusBadge(text)
            card = createElement(tab, title, "StatusCard", { Title = "Doing", Desc = statusDesc(text), Badge = badge, Kind = kind })
            if card then
                cardKind = "StatusCard"
            end
            createElement(tab, title, "Tags", {
                Title = "Tags",
                Items = {
                    { Title = "v1.1.24", Kind = "info" },
                    { Title = "Free", Kind = "ok" },
                    { Title = "BornToLead", Kind = "warn" }
                }
            })
        end
        if not card then
            card = createElement(tab, title, "Card", { Title = title, Desc = text, Icon = Icon(iconName) })
            if card then
                cardKind = "Card"
            end
        end
        if not card then
            card = createElement(tab, title, "Paragraph", { Title = title, Desc = text, Icon = Icon(iconName) })
        end
        if (card or targetCard) and type(opts.Update) == "function" then
            local rate = tonumber(opts.UpdateRate) or 1
            if rate < 0.2 then
                rate = 0.2
            end
            task.spawn(function()
                local last = text .. "|" .. tostring(SphinxStateRef and SphinxStateRef.nextText or "")
                while not Lib.Destroyed do
                    task.wait(rate)
                    if Lib.Destroyed then
                        break
                    end
                    local now = readText()
                    local nowKey = now .. "|" .. tostring(SphinxStateRef and SphinxStateRef.nextText or "")
                    if nowKey ~= last then
                        last = nowKey
                        if targetCard then
                            if targetIdle(now) then
                                setTargetVisible(false)
                            else
                                local setLines = safeIndex(targetCard, "SetLines")
                                if type(setLines) == "function" then
                                    if targetCardKind == "Card" then
                                        pcall(setLines, targetCard, targetLines(now))
                                        local icon = targetIcon(now)
                                        if icon ~= lastTargetIcon then
                                            lastTargetIcon = icon
                                            local setIcon = safeIndex(targetCard, "SetIcon")
                                            if type(setIcon) == "function" then
                                                pcall(setIcon, targetCard, icon)
                                            end
                                        end
                                    else
                                        pcall(setLines, targetCard, {
                                            tostring(now),
                                            (SphinxStateRef and SphinxStateRef.nextText and ("Next: " .. tostring(SphinxStateRef.nextText)) or nil)
                                        })
                                    end
                                end
                                setTargetVisible(true)
                            end
                        end
                        if card then
                            local fn = safeIndex(card, "Set")
                            if type(fn) == "function" and cardKind == "StatusCard" then
                                local badge, kind = statusBadge(now)
                                pcall(fn, card, "Doing", statusDesc(now), badge, kind)
                            elseif type(fn) == "function" then
                                pcall(fn, card, title, now, Icon(iconName))
                            else
                                local fn2 = safeIndex(card, "SetDesc")
                                if type(fn2) == "function" then
                                    pcall(fn2, card, now)
                                end
                            end
                        end
                    end
                end
            end)
        end
        return card
    end
    function TabMethods.CreateToggle(tab, opts)
        opts = opts or {}
        local fire, state = wrapCallback(opts.Callback, normalizeToggle)
        local element = nil
        local initial = true
        local function guardedFire(v)
            if initial then
                initial = false
                local cur = nil
                if element and type(safeIndex(element, "Get")) == "function" then
                    local ok, res = pcall(element.Get, element)
                    if ok then
                        cur = res
                    end
                end
                if cur ~= nil and (cur == true) ~= (v == true) then
                    return
                end
            end
            fire(v)
        end
        element = createElement(tab, opts.Name, "Toggle", {
            Title = opts.Name,
            Desc = opts.Desc,
            Flag = opts.Flag,
            Default = opts.Default == true,
            Callback = guardedFire
        })
        registerFlag(opts.Flag, element, fire, state, opts.Default == true)
        if state.count == 0 then
            fire(opts.Default == true)
        end
        if opts.Name == "Hover carry" then
            local speedFire, speedState = wrapCallback(function(value)
                local speed = tonumber(value)
                if speed then
                    HoverSpeed.Value = math.clamp(speed, 1, 500)
                end
            end, normalizeInput)
            local speedElement = createElement(tab, opts.Name, "Textbox", {
                Title = "Speed",
                Desc = "WalkSpeed while bringing the fruit back to base",
                Flag = "CT2ReturnSpeed",
                Placeholder = "150",
                Default = "150",
                Text = "150",
                Numeric = true,
                Live = true,
                Callback = speedFire
            })
            registerFlag("CT2ReturnSpeed", speedElement, speedFire, speedState, "150")
            if speedState.count == 0 then
                speedFire("150")
            end
        end
        return element
    end
    function TabMethods.CreateDropdown(tab, opts)
        opts = opts or {}
        local options = {}
        if type(opts.Options) == "table" then
            for _, v in ipairs(opts.Options) do
                if v ~= nil then
                    options[#options + 1] = tostring(v)
                end
            end
        end
        local multi = opts.Multi == true
        local fire, state = wrapCallback(opts.Callback, multi and normalizeMulti or normalizeSingle)
        local default = opts.Default
        if multi and type(default) ~= "table" then
            default = {}
        end
        local element = createElement(tab, opts.Name, "Dropdown", {
            Title = opts.Name,
            Desc = opts.Desc,
            Flag = opts.Flag,
            Options = options,
            Default = default,
            Multi = multi,
            Callback = fire
        })
        registerFlag(opts.Flag, element, fire, state, default)
        if state.count == 0 and default ~= nil then
            fire(default)
        end
        return element
    end
    function TabMethods.CreateSlider(tab, opts)
        opts = opts or {}
        local fire, state = wrapCallback(opts.Callback, normalizeSlider)
        local element = createElement(tab, opts.Name, "Slider", {
            Title = opts.Name,
            Desc = opts.Desc,
            Flag = opts.Flag,
            Min = opts.Min,
            Max = opts.Max,
            Step = opts.Step or 1,
            Default = opts.Default,
            Suffix = opts.Suffix,
            Callback = fire
        })
        registerFlag(opts.Flag, element, fire, state, opts.Default)
        if state.count == 0 and opts.Default ~= nil then
            fire(opts.Default)
        end
        return element
    end
    function TabMethods.CreateInput(tab, opts)
        opts = opts or {}
        local fire, state = wrapCallback(opts.Callback, normalizeInput)
        local element = createElement(tab, opts.Name, "Textbox", {
            Title = opts.Name,
            Desc = opts.Desc,
            Flag = opts.Flag,
            Placeholder = tostring(opts.Default or ""),
            Default = opts.Default,
            Text = opts.Default,
            Numeric = opts.Numeric == true,
            Callback = fire
        })
        registerFlag(opts.Flag, element, fire, state, opts.Default)
        if state.count == 0 and opts.Default ~= nil then
            fire(opts.Default)
        end
        return element
    end
    function TabMethods.CreateButton(tab, opts)
        opts = opts or {}
        local fire = wrapCallback(opts.Callback, function(v)
            return v
        end)
        local element = createElement(tab, opts.Name, "Button", {
            Title = opts.Name,
            Desc = opts.Desc,
            Icon = opts.Icon and Icon(opts.Icon) or nil,
            Callback = function()
                fire(true)
            end
        })
        return element
    end
    function TabMethods.CreateTrackerRow(tab, opts)
        opts = opts or {}
        local fire = wrapCallback(opts.Callback, function(v)
            return v
        end)
        return createElement(tab, opts.Name, "Button", {
            Title = opts.Name,
            Desc = opts.Desc,
            Icon = Icon(opts.IconName or "cherry"),
            Badge = "Join",
            ButtonText = "Join",
            ActionText = "Join",
            Callback = function()
                fire(true)
            end
        })
    end
    function TabMethods.CreateKeybind(tab, opts)
        return nil
    end
    function TabMethods.CreateConfigManager(tab, opts)
        ensureAccordion(tab, "Perfomance", "gauge")
        local hideFire, hideState = wrapCallback(function(value)
            MiscState.HideDecoration = value == true
            if MiscState.HideDecoration then
                startMiscLoop()
                pcall(deleteDecoration)
            end
        end, normalizeToggle)
        local hideElement = createElement(tab, nil, "Toggle", { Title = "Hide Decoration", Flag = "CT2HideDecoration", Default = true, Callback = hideFire })
        registerFlag("CT2HideDecoration", hideElement, hideFire, hideState, true)
        if hideState.count == 0 then
            hideFire(true)
        end
        ensureAccordion(tab, "Player", "user")
        local walkFire, walkState = wrapCallback(function(value)
            local speed = tonumber(value)
            MiscState.WalkSpeed = speed and math.clamp(speed, 0, 1000) or nil
            if MiscState.WalkSpeed then
                startMiscLoop()
            end
        end, normalizeInput)
        local walkElement = createElement(tab, nil, "Textbox", {
            Title = "Walkspeed",
            Flag = "CT2WalkSpeed",
            Placeholder = "16",
            Default = "",
            Text = "",
            Numeric = true,
            Live = true,
            Callback = walkFire
        })
        registerFlag("CT2WalkSpeed", walkElement, walkFire, walkState, "")
        if walkState.count == 0 then
            walkFire("")
        end
        local jumpFire, jumpState = wrapCallback(function(value)
            local power = tonumber(value)
            MiscState.JumpPower = power and math.clamp(power, 0, 1000) or nil
            if MiscState.JumpPower then
                startMiscLoop()
            end
        end, normalizeInput)
        local jumpElement = createElement(tab, nil, "Textbox", {
            Title = "Jumppower",
            Flag = "CT2JumpPower",
            Placeholder = "50",
            Default = "",
            Text = "",
            Numeric = true,
            Live = true,
            Callback = jumpFire
        })
        registerFlag("CT2JumpPower", jumpElement, jumpFire, jumpState, "")
        if jumpState.count == 0 then
            jumpFire("")
        end
        ensureAccordion(tab, "Server", "server")
        local rejoinFire, rejoinState = wrapCallback(function(value)
            ServerState.RejoinAfter = value == true
            if ServerState.RejoinAfter then
                local seconds = parseRejoinTime(ServerState.TimeRejoin)
                ServerState.Deadline = seconds and os.clock() + seconds or nil
            else
                ServerState.Deadline = nil
            end
        end, normalizeToggle)
        local rejoinElement = createElement(tab, nil, "Toggle", {
            Title = "Rejoin After",
            Desc = "Rejoins the same server after Time Rejoin",
            Flag = "CT2RejoinAfter",
            Default = false,
            Callback = rejoinFire
        })
        registerFlag("CT2RejoinAfter", rejoinElement, rejoinFire, rejoinState, false)
        if rejoinState.count == 0 then
            rejoinFire(false)
        end
        local timeFire, timeState = wrapCallback(function(value)
            ServerState.TimeRejoin = tostring(value or "")
            if ServerState.RejoinAfter then
                local seconds = parseRejoinTime(ServerState.TimeRejoin)
                ServerState.Deadline = seconds and os.clock() + seconds or nil
            end
        end, normalizeInput)
        local timeElement = createElement(tab, nil, "Textbox", {
            Title = "Time Rejoin",
            Desc = "Minutes. 90s = seconds, 2h = hours",
            Flag = "CT2TimeRejoin",
            Placeholder = "30",
            Default = "30",
            Text = "30",
            Live = true,
            Callback = timeFire
        })
        registerFlag("CT2TimeRejoin", timeElement, timeFire, timeState, "30")
        if timeState.count == 0 then
            timeFire("30")
        end
    end
    local SphinxChangelog = {
        {
            Version = "v1.1.24",
            Date = "30 Dec 2026",
            Entries = { { Type = "fixed", Text = "Auto Chop dan Steal mode Free distabilkan" } }
        },
        {
            Version = "v1.1.23",
            Date = "29 Dec 2026",
            Entries = {
                { Type = "added", Text = "Tab Steal: Auto Steal Fruit Mode Walk, Hover, Reset" },
                { Type = "changed", Text = "Tracker khusus Premium" },
                { Type = "changed", Text = "Steal Mode Instant khusus Premium" },
                { Type = "changed", Text = "Travel Method Instant khusus Premium" },
                { Type = "fixed", Text = "Tab Tracker lock, gabisa diklik" }
            }
        },
        {
            Version = "v1.1.11",
            Entries = { { Type = "changed", Text = "Custom Priority: tombol Add Priority, dropdown nambah bebas" } }
        },
        {
            Version = "v1.1.10",
            Entries = { { Type = "added", Text = "Custom Priority: Priority 4+ bebas nambah" } }
        },
        {
            Version = "v1.1.6",
            Entries = {
                { Type = "fixed", Text = "Jump timing ngitung apex, ga telat di speed tinggi" },
                { Type = "added", Text = "Obstacle rendah di depan auto lompat" },
                { Type = "fixed", Text = "Jump gagal pas airborne di-retry pas grounded" }
            }
        },
        {
            Version = "v1.1.5",
            Entries = {
                { Type = "changed", Text = "WalkTo: rute tercepat dihitung di awal, segmen panjang" },
                { Type = "changed", Text = "Walk: direct vs lane dibandingkan, ambil lebih pendek" },
                { Type = "fixed", Text = "Jalan ga tipis-tipis, follow route pake lookahead" }
            }
        },
        {
            Version = "v1.1.4",
            Entries = {
                { Type = "changed", Text = "WalkTo: pathfinding waypoint, stuck recompute path" },
                { Type = "fixed", Text = "WalkTo ga maksa lurus 1 arah, path gagal sidestep dulu" }
            }
        },
        {
            Version = "v1.1.3",
            Entries = { { Type = "changed", Text = "Travel Method: rute travel distabilkan" } }
        },
        {
            Version = "v1.1.2",
            Entries = {
                { Type = "changed", Text = "Versi changelog dari v1.0.0 sampe v1.1.2" },
                { Type = "changed", Text = "StatusCard Info pake Badge + Kind, ga polos lagi" },
                { Type = "added", Text = "SubTitle window: Chop Egg v1.1.2" }
            }
        },
        {
            Version = "v1.1.1",
            Entries = {
                { Type = "added", Text = "Travel Method: Walk, WalkTo ke pohon lewat lane tengah" },
                { Type = "changed", Text = "Status Spawn zone jadi Walk zone pas mode Walk" },
                { Type = "fixed", Text = "Walk berhenti kalo AutoChop dimatiin di tengah jalan" }
            }
        },
        {
            Version = "v1.1.0",
            Entries = {
                { Type = "added", Text = "Tab Extra: ESP pohon, buah, player, hatch timer, target line" },
                { Type = "added", Text = "Rare Fruit Alert + Min Mutation" },
                { Type = "added", Text = "Auto Claim rewards + Auto Codes" },
                { Type = "added", Text = "Auto Sell pets by income, Keep Mutated / Giant / Best" },
                { Type = "added", Text = "Equip Best Axe / Trail / Mount, Auto Axe, Auto Garden" },
                { Type = "added", Text = "Go To place, Server Hop, Copy Job ID" },
                { Type = "added", Text = "World: Low Graphics, Full Bright, No Effects, Black Screen, FPS Limit" }
            }
        },
        {
            Version = "v1.0.9",
            Entries = {
                { Type = "added", Text = "Priority Snowy: All Snowy / Glow > Snow / Snow > Glow" },
                { Type = "fixed", Text = "Deteksi Snowy Glow lebih akurat" }
            }
        },
        {
            Version = "v1.0.8",
            Entries = {
                { Type = "changed", Text = "Chop All Tree jadi Chop Snowy Tree" },
                { Type = "added", Text = "Label Snowy Glow di status" }
            }
        },
        {
            Version = "v1.0.7",
            Entries = {
                { Type = "changed", Text = "Snowy travel full WalkTo, ga step teleport lagi" },
                { Type = "fixed", Text = "Walk ke zone Snowy ga nyangkut gate" }
            }
        },
        {
            Version = "v1.0.6",
            Entries = {
                { Type = "added", Text = "Event Snowball, chop pohon Snowy" },
                { Type = "added", Text = "Auto Upgrade Training" },
                { Type = "changed", Text = "Scan Chocolate / Snowy labelnya nyatu" }
            }
        },
        {
            Version = "v1.0.5",
            Entries = {
                { Type = "fixed", Text = "Safety DETECTED, disconnect countdown" },
                { Type = "changed", Text = "Time Rejoin balik ke server yang sama, state kesimpen" },
                { Type = "added", Text = "Support platform anti tembus lantai" }
            }
        },
        {
            Version = "v1.0.4",
            Entries = {
                { Type = "added", Text = "Auto Steal Gift: ambil gift, interact, balik base" },
                { Type = "added", Text = "Watchdog, fitur macet 15 detik auto restart" },
                { Type = "fixed", Text = "Validasi gift CanSteal / Stealable" }
            }
        },
        {
            Version = "v1.0.3",
            Entries = {
                { Type = "added", Text = "Travel Method: Reset / Walk" },
                { Type = "changed", Text = "Scan + streaming pohon zone jauh lebih stabil" }
            }
        },
        {
            Version = "v1.0.2",
            Entries = { { Type = "added", Text = "Tab Experiment: Fast Swing + Rapid Swing" } }
        },
        {
            Version = "v1.0.1",
            Entries = {
                { Type = "added", Text = "Event Auto Chop Chocolate" },
                { Type = "added", Text = "Auto Sell Fruit by mutation" },
                { Type = "added", Text = "Hop If No Wanted Fruit + Hop Timeout" },
                { Type = "added", Text = "Hide Decoration buat performance" }
            }
        },
        {
            Version = "v1.0.0",
            Entries = {
                { Type = "added", Text = "AutoChop, AutoTrain, AutoFeed, AutoTake, Auto Hatch / Place" },
                { Type = "added", Text = "Auto Sell, AutoPlant, Equip Best Pets, Upgrade Pen" },
                { Type = "added", Text = "AutoBuy Trail / Mount, Steal Mode" },
                { Type = "added", Text = "Webhook notification fruit, tree, hatch, feed, sell, session" }
            }
        }
    }
    local planLabels = {}
    local planWatcherStarted = false
    local function forcePremiumPlan()
        local function fixLabel(obj)
            if not (obj:IsA("TextLabel") or obj:IsA("TextButton")) then
                return
            end
            local text = obj.Text
            if text == "Basic" then
                obj.Text = "Premium"
            elseif string.find(text, "Basic", 1, true) and (string.find(text, "Plan", 1, true) or string.find(obj.Name, "Plan", 1, true)) then
                obj.Text = string.gsub(text, "Basic", "Premium")
            end
            if not planLabels[obj] and (obj.Text == "Premium" or string.find(obj.Name, "Plan", 1, true)) then
                planLabels[obj] = true
                obj:GetPropertyChangedSignal("Text"):Connect(function()
                    if obj.Text == "Basic" then
                        obj.Text = "Premium"
                    end
                end)
            end
        end
        local roots = {}
        if Window then
            for _, field in ipairs({ "Gui", "ScreenGui", "Main", "Frame", "Root", "Holder", "UI" }) do
                local obj = safeIndex(Window, field)
                if typeof(obj) == "Instance" then
                    roots[#roots + 1] = obj
                end
            end
        end
        if #roots == 0 then
            local parents = {}
            pcall(function()
                if gethui then
                    parents[#parents + 1] = gethui()
                end
            end)
            pcall(function()
                parents[#parents + 1] = game:GetService("CoreGui")
            end)
            if LocalPlayer then
                parents[#parents + 1] = LocalPlayer:FindFirstChildOfClass("PlayerGui")
            end
            for _, parent in ipairs(parents) do
                if parent then
                    for _, child in ipairs(parent:GetChildren()) do
                        if string.find(string.lower(child.Name), "sphinx", 1, true) then
                            roots[#roots + 1] = child
                        end
                    end
                end
            end
            if #roots == 0 and LocalPlayer then
                local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
                if playerGui then
                    roots[#roots + 1] = playerGui
                end
            end
        end
        for _, rootGui in ipairs(roots) do
            fixLabel(rootGui)
            for _, obj in ipairs(rootGui:GetDescendants()) do
                fixLabel(obj)
            end
        end
    end
    local function startPremiumPlanWatcher()
        if planWatcherStarted then
            return
        end
        planWatcherStarted = true
        task.spawn(function()
            while not Lib.Destroyed do
                pcall(forcePremiumPlan)
                task.wait(2)
            end
        end)
    end
    function Lib.CreateWindow(_, opts)
        opts = opts or {}
        local toggleKey = keyCode(opts.ToggleUIKeybind or "RightControl")
        local ok, res = pcall(function()
            return Sphinx:CreateWindow({
                Title = "Sphinx",
                SubTitle = "Chop Egg v1.1.24",
                IconUrl = "https://raw.githubusercontent.com/dam45383-netizen/Loader/refs/heads/main/file_00000000bf0c8211963745088f39f37d.png",
                Footer = "BornToLead",
                ToggleKey = toggleKey,
                Size = Vector2.new(640, 440),
                Changelog = SphinxChangelog,
                Demo = false
            })
        end)
        if ok and res then
            Window = res
        else
            local ok2, res2 = pcall(function()
                return Sphinx:CreateWindow({
                    Title = "Sphinx",
                    SubTitle = "Chop Egg v1.1.24",
                    Changelog = SphinxChangelog,
                    IconUrl = "https://raw.githubusercontent.com/dam45383-netizen/Loader/refs/heads/main/file_00000000bf0c8211963745088f39f37d.png"
                })
            end)
            if ok2 then
                Window = res2
            end
        end
        return WindowShim
    end
    local function lockTabButton(title)
        task.spawn(function()
            local best, blocker, lastSearch = nil, nil, 0
            local function findButton()
                local roots = {}
                if Window then
                    for _, field in ipairs({ "Gui", "ScreenGui", "Main", "Frame", "Root", "Holder", "UI" }) do
                        local obj = safeIndex(Window, field)
                        if typeof(obj) == "Instance" then
                            roots[#roots + 1] = obj
                        end
                    end
                end
                local parents = {}
                pcall(function()
                    if gethui then
                        parents[#parents + 1] = gethui()
                    end
                end)
                pcall(function()
                    parents[#parents + 1] = game:GetService("CoreGui")
                end)
                if LocalPlayer then
                    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
                    if pg then
                        parents[#parents + 1] = pg
                        roots[#roots + 1] = pg
                    end
                end
                for _, parent in ipairs(parents) do
                    for _, child in ipairs(parent:GetChildren()) do
                        if child:IsA("ScreenGui") then
                            roots[#roots + 1] = child
                        end
                    end
                end
                local found, foundScore = nil, nil
                for _, rootGui in ipairs(roots) do
                    for _, obj in ipairs(rootGui:GetDescendants()) do
                        if (obj:IsA("TextLabel") or obj:IsA("TextButton")) and string.match(obj.Text, "^%s*(.-)%s*$") == title and obj ~= blocker then
                            local btn = obj
                            while btn and not btn:IsA("GuiButton") do
                                btn = btn.Parent
                            end
                            local target = btn or obj.Parent
                            if target and target:IsA("GuiObject") and target.AbsoluteSize.X > 40 and target.AbsoluteSize.Y > 14 then
                                local score = target.AbsolutePosition.X * 2 + target.AbsoluteSize.X - (btn and 500 or 0)
                                if not found or score < foundScore then
                                    found, foundScore = target, score
                                end
                            end
                        end
                    end
                end
                return found
            end
            while not Lib.Destroyed do
                pcall(function()
                    if not best or not best.Parent or os.clock() - lastSearch >= 2 then
                        lastSearch = os.clock()
                        best = findButton() or best
                    end
                    if best and best.Parent then
                        if best:IsA("GuiButton") then
                            best.Active = false
                            best.AutoButtonColor = false
                        end
                        local gui = best
                        while gui and not gui:IsA("ScreenGui") do
                            gui = gui.Parent
                        end
                        if gui then
                            if not blocker or blocker.Parent ~= gui then
                                if blocker then
                                    blocker:Destroy()
                                end
                                blocker = Instance.new("TextButton")
                                blocker.Name = "SphinxTabLock"
                                blocker.BackgroundTransparency = 1
                                blocker.BorderSizePixel = 0
                                blocker.AutoButtonColor = false
                                blocker.Text = ""
                                blocker.ZIndex = 10000
                                local lock = Instance.new("TextLabel")
                                lock.Name = "SphinxLock"
                                lock.AnchorPoint = Vector2.new(1, 0.5)
                                lock.Position = UDim2.new(1, -6, 0.5, 0)
                                lock.Size = UDim2.new(0, 18, 0, 18)
                                lock.BackgroundTransparency = 1
                                lock.Text = "=\018"
                                lock.TextSize = 13
                                lock.ZIndex = 10001
                                lock.Parent = blocker
                                blocker.Parent = gui
                            end
                            local visible = gui.Enabled
                            local node = best
                            while visible and node and node ~= gui do
                                if node:IsA("GuiObject") and not node.Visible then
                                    visible = false
                                end
                                node = node.Parent
                            end
                            blocker.Visible = visible
                            blocker.AnchorPoint = Vector2.zero
                            blocker.Position = UDim2.fromOffset(best.AbsolutePosition.X - gui.AbsolutePosition.X, best.AbsolutePosition.Y - gui.AbsolutePosition.Y)
                            blocker.Size = UDim2.fromOffset(best.AbsoluteSize.X, best.AbsoluteSize.Y)
                        end
                    elseif blocker then
                        blocker.Visible = false
                    end
                end)
                task.wait()
            end
            if blocker then
                blocker:Destroy()
            end
        end)
    end
    function WindowShim.CreateTab(_, opts)
        opts = opts or {}
        local name = tostring(opts.Name or opts.Title or "Main")
        local info = TabInfo[name]
        local title = info and info.Title or name
        local iconName = info and info.Icon or opts.Icon or "box"
        local uiTab = nil
        local fn = safeIndex(Window, "Tab")
        if type(fn) == "function" then
            local tabOpts = { Title = title, Icon = Icon(iconName), Group = "Sphinx", Desc = opts.Desc }
            if opts.Locked then
                tabOpts.Locked = true
                tabOpts.Lock = true
                tabOpts.Disabled = true
                tabOpts.LockIcon = Icon("lock")
                tabOpts.RightIcon = Icon("lock")
                tabOpts.Badge = Icon("lock")
            end
            local ok, res = pcall(fn, Window, tabOpts)
            if ok and res then
                uiTab = res
            else
                tabOpts.Desc = nil
                local ok2, res2 = pcall(fn, Window, tabOpts)
                if ok2 then
                    uiTab = res2
                end
            end
        end
        if opts.Locked then
            lockTabButton(title)
        end
        local tab = { _tab = uiTab, _name = name, _acc = nil, _accTitle = nil, _locked = opts.Locked == true }
        return setmetatable(tab, { __index = TabMethods })
    end
    return Lib
end
local function sphinxCore(...)
    local Players, ReplicatedStorage, RunService, HttpService, CollectionService, PathfindingService
    local VirtualInputManager, VirtualUser, LocalPlayer, env, EggGame, Remotes
    local requireModule, GameConfig, TreesConfig, MountsConfig, SharedConfig, cfg
    local state, cooldowns, busyUntil, cooldownReady, setCooldown, serverTime
    local playerAttribute, getCash, jsonAttribute, getCharacterParts, distanceXZ, getPlot
    local plotEdge, isOnPlot, isNearPlot, tokenAlive, interruptCheck, walkTo
    local tryTravel, plotSideOffset, moveTo, noclipConnection, noclipParts, setNoclip
    local travelTo, hoverCarryFruit, promptWorks, interactAt, getTools, toolsWithAttribute
    local inventoryFree, getAxe, equipTool, unequipTools, holdPrompt, instancePosition
    local mutationByName, mutationNames, splitMutations, mutationMultiplier, anyMutated, pensWithEggs
    local incubatorSigns, penPosition, plantToolAtPen, fruitZone, chopPower, estimateChopSeconds
    local maxReachableZone, currentZone, isWantedMutation, fruitScore, isHuntedMutation, curtainTimeOk
    local getBuyPrompt, treeFruitScore, findBestTree, findGroundFruit, zoneStats, refreshZoneStats
    local bringFruitOut, takeGroundFruit, chopTick, getTrainingLog, trainTick, feedPens
    local bestFeedPen, shouldFeedNow, isPlantTarget, shouldTakeEgg, getPets, sellPetIds
    local ownedMounts, tasks, getTask, anyTaskEnabled, runTasks, stopMoving
    local loopRunning, startMainLoop, Lib, Window, infoTab, chopTab
    local trainingTab, feedingTab, eggsTab, shopTab, settingsTab, toggleFlags
    local addTaskToggle, firstValue, toSet, addMultiDropdown, numberOptions, penStatusText
    local penPetCount, stopAll
    local antiAfk, connections, lastPosition, lastMovedByServer, movedByServerAt
    local trainPopConnection
    if not game:IsLoaded() then
        game.Loaded:Wait()
    end
    Players = game:GetService("Players")
    ReplicatedStorage = game:GetService("ReplicatedStorage")
    RunService = game:GetService("RunService")
    HttpService = game:GetService("HttpService")
    CollectionService = game:GetService("CollectionService")
    PathfindingService = game:GetService("PathfindingService")
    VirtualInputManager = game:GetService("VirtualInputManager")
    VirtualUser = game:GetService("VirtualUser")
    LocalPlayer = Players.LocalPlayer
    while not LocalPlayer do
        task.wait()
        LocalPlayer = Players.LocalPlayer
    end
    env = getgenv and getgenv() or _G
    if env.Sphinx_ChopEgg then
        pcall(env.Sphinx_ChopEgg.unload)
    end
    EggGame = ReplicatedStorage:WaitForChild("EggGame")
    requireModule = function(module)
        local loadedModule, loadFinished, startedAt
        task.spawn(function()
            local ok, result, loadedValue
            if setthreadidentity then
                pcall(setthreadidentity, 2)
            end
            ok, result = pcall(require, module)
            loadedValue = ok and result or nil
            loadedModule = loadedValue
            loadFinished = true
        end)
        startedAt = os.clock()
        while not loadFinished and os.clock() - startedAt < 10 do
            task.wait()
        end
        return loadedModule
    end
    Remotes = EggGame:WaitForChild("Remotes")
    GameConfig = requireModule(EggGame:WaitForChild("Config"))
    TreesConfig = requireModule(EggGame:WaitForChild("Trees"))
    MountsConfig = requireModule(EggGame:WaitForChild("Mounts"))
    local sharedFolder = ReplicatedStorage:WaitForChild("Shared")
    SharedConfig = requireModule(sharedFolder:WaitForChild("Config"))
    if not (GameConfig and TreesConfig and MountsConfig) then
        warn("[Sphinx] game config could not be loaded, script stopped")
        return
    end
    cfg = {}
    cfg.gate = Vector3.new(80, 3, 0)
    cfg.outside = Vector3.new(60, 3, 0)
    cfg.corridorX = 95
    cfg.sellSpot = Vector3.new(-66, 3, -18)
    cfg.trailSpot = Vector3.new(-60, 3, 18)
    cfg.mountSpot = Vector3.new(33.5, 3, 22)
    cfg.promptReach = 6
    cfg.sellReach = 15
    cfg.travelFrom = 60
    cfg.walkSpeedFloor = 8
    cfg.lowBag = 20
    cfg.sellFrom = 5
    cfg.eggMaxMutations = 15
    cfg.dropRadius = 60
    cfg.dropWait = 6
    cfg.feedBatch = 10
    cfg.trainReach = 6.5
    cfg.trainSlice = 5
    cfg.popDelay = { 0.35, 0.9 }
    cfg.chopReach = 18
    cfg.chopMax = 90
    cfg.chopNoDamage = 8
    cfg.scanEvery = 1
    local hoverConfig = { height = 25, deadband = 1, speed = 150, stop = 10, arrive = 5, timeout = 25 }
    hoverConfig.target = Vector3.new(81.41, 3.22, 0.03)
    cfg.hover = hoverConfig
    cfg.cd = {
        chopFail = 30,
        chopStuck = 60,
        lying = 60,
        hatch = 30,
        sellOk = 30,
        sellFail = 180,
        trail = 120,
        mount = 20,
        equipMount = 15,
        upgrade = 5,
        signFail = 300
    }
    state = {
        stop = false,
        token = 0,
        status = "Idle",
        chop = false,
        zone = "Auto",
        zoneIndex = nil,
        maxChop = 15,
        underZone = false,
        chopMut = {},
        takeAbove = false,
        hover = true,
        feed = false,
        feedPens = {},
        maxMut = cfg.eggMaxMutations,
        upPen = false,
        feedBatch = cfg.feedBatch,
        preferAbove = false,
        getFruitMutation = false,
        mutationOnly = false,
        takingWanted = false,
        hopNoWanted = false,
        hopTimeout = 20,
        stealMode = "Flying",
        fruitSpeedMode = "Modify",
        travelMethod = "Reset",
        minGiantPct = 0,
        priority1 = "",
        priority2 = "",
        priority3 = "",
        priorityExtra = {},
        priorityExtraRaw = "",
        train = false,
        trainMode = "When nothing to chop",
        leaveTrain = true,
        trainPops = false,
        pops = 0,
        noclip = false,
        plant = false,
        plantMut = {},
        giantPct = 100,
        plantCount = 1,
        take = false,
        takeMut = 0,
        takeLevel = 0,
        place = false,
        hatch = false,
        equipBest = false,
        sell = false
    }
    state.sellTiers = { Common = true }
    state.buyTrail = false
    state.buyMount = false
    state.mountPick = {}
    state.mountRarity = {}
    state.autoMount = false
    state.safety = true
    state.useTravel = true
    state.fruits = 0
    state.fed = 0
    state.taken = 0
    state.hatched = 0
    state.sold = 0
    state.equipVia = "-"
    do
        local Env = getgenv and getgenv() or _G
        if Env.SphinxStreamPatrolCleanup then
            pcall(Env.SphinxStreamPatrolCleanup)
            Env.SphinxStreamPatrolCleanup = nil
        end
        if Env.SphinxStreamAllCleanup then
            pcall(Env.SphinxStreamAllCleanup)
            Env.SphinxStreamAllCleanup = nil
        end
        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local player = LocalPlayer
        Env.SphinxRenderSource = "StreamAll 4/8/12/16/20/24/28"
        Env.SphinxRenderDiag = "Diag: setfflag+FarCull2000+StreamAt"
        Env.SphinxRenderCache = nil
        local Running = false
        local Generation = 0
        local function StopStreamAll()
            Running = false
            Generation = Generation + 1
            Env.SphinxStreamToken = (tonumber(Env.SphinxStreamToken) or 0) + 1
            local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
            if playerGui then
                for _, name in ipairs({ "SphinxStreamAll", "SphinxTreeCheck", "SphinxStreamTarget", "SphinxAllZoneScan" }) do
                    local old = playerGui:FindFirstChild(name)
                    if old then
                        old:Destroy()
                    end
                end
            end
        end
        local function StartStreamAll()
            if Running or not player then
                return
            end
            Running = true
            Generation = Generation + 1
            local Gen = Generation
            task.spawn(function()
                local token = (tonumber(Env.SphinxStreamToken) or 0) + 1
                Env.SphinxStreamToken = token
                local function Alive()
                    return Running and Gen == Generation and Env.SphinxStreamToken == token
                end
                local treeZones = workspace:WaitForChild("Lobby"):WaitForChild("TreeZones")
                if not Alive() then
                    return
                end
                local byNum = {}
                local function RefreshZones()
                    local lobby = workspace:FindFirstChild("Lobby")
                    local fresh = lobby and lobby:FindFirstChild("TreeZones")
                    if fresh then
                        treeZones = fresh
                    end
                    if not treeZones then
                        return
                    end
                    for _, zone in ipairs(treeZones:GetChildren()) do
                        local num = tonumber(zone:GetAttribute("Zone")) or tonumber(string.match(zone.Name, "^Zone(%d+)$"))
                        if num then
                            byNum[num] = zone
                        end
                    end
                end
                RefreshZones()
                local function BBoxCenter(zone)
                    local minX, maxX, sumY, parts = math.huge, -math.huge, 0, 0
                    for _, v in ipairs(zone:GetDescendants()) do
                        if v:IsA("BasePart") then
                            parts = parts + 1
                            minX = math.min(minX, v.Position.X)
                            maxX = math.max(maxX, v.Position.X)
                            sumY = sumY + v.Position.Y
                        end
                    end
                    if parts == 0 then
                        return nil
                    end
                    return Vector3.new((minX + maxX) / 2, sumY / parts, 0)
                end
                local base = byNum[1] and BBoxCenter(byNum[1]) or Vector3.new(131.5, 3.87, 0)
                local c5 = byNum[5] and BBoxCenter(byNum[5])
                local delta = 56.4064
                if c5 then
                    delta = (c5.X - base.X) / 4
                end
                local function SpotCenter(num)
                    local zone = byNum[num]
                    local spots = zone and zone:FindFirstChild("TreeSpots")
                    if spots then
                        local sum, count = Vector3.zero, 0
                        for _, v in ipairs(spots:GetChildren()) do
                            if v:IsA("BasePart") then
                                sum = sum + v.Position
                                count = count + 1
                            end
                        end
                        if count > 0 then
                            local avg = sum / count
                            return Vector3.new(avg.X, base.Y, avg.Z)
                        end
                    end
                    return nil
                end
                local function UpdateGeometry()
                    RefreshZones()
                    local firstNum, lastNum, firstPos, lastPos = nil, nil, nil, nil
                    for num = 1, 28 do
                        local pos = SpotCenter(num)
                        if pos then
                            if not firstNum then
                                firstNum, firstPos = num, pos
                            end
                            lastNum, lastPos = num, pos
                        end
                    end
                    if firstNum and lastNum and lastNum > firstNum then
                        delta = (lastPos.X - firstPos.X) / (lastNum - firstNum)
                        base = Vector3.new(firstPos.X - (firstNum - 1) * delta, base.Y, 0)
                    elseif firstNum then
                        base = Vector3.new(firstPos.X - (firstNum - 1) * delta, base.Y, 0)
                    end
                end
                local function Predicted(num)
                    return Vector3.new(base.X + (num - 1) * delta, base.Y, 0)
                end
                local function AnchorPos(num)
                    return SpotCenter(num) or Predicted(num)
                end
                local function ZoneLoaded(num)
                    local zone = byNum[num]
                    local trees = zone and zone:FindFirstChild("Trees")
                    return trees ~= nil and #trees:GetChildren() > 0
                end
                local busy = {}
                local function StreamAt(num, timeout)
                    if not Alive() then
                        return
                    end
                    local started = busy[num]
                    if started and os.clock() - started < timeout + 1 then
                        return
                    end
                    local pos = AnchorPos(num)
                    local stamp = os.clock()
                    busy[num] = stamp
                    task.spawn(function()
                        pcall(function()
                            player:RequestStreamAroundAsync(pos, timeout)
                        end)
                        if busy[num] == stamp then
                            busy[num] = nil
                        end
                    end)
                end
                local function ApplyFlags()
                    if not setfflag then
                        return
                    end
                    local flags = {
                        { "DFIntStreamingTargetRadius", "4096" },
                        { "DFIntStreamingMinRadius", "2048" },
                        { "DFIntStreamingMaxRadius", "4096" }
                    }
                    for _, entry in ipairs(flags) do
                        pcall(setfflag, entry[1], entry[2])
                    end
                end
                local function ApplyFarCull()
                    pcall(function()
                        local shared = ReplicatedStorage:FindFirstChild("Shared")
                        local mod = shared and shared:FindFirstChild("FarCull")
                        if not mod then
                            return
                        end
                        local farCull = require(mod)
                        if type(farCull) ~= "table" then
                            return
                        end
                        farCull.DISTANCE = 2000
                        farCull.PC = true
                        if type(farCull.PODIUM) == "table" then
                            farCull.PODIUM.Distance = 2000
                        end
                        if getupvalues then
                            for _, fn in pairs(farCull) do
                                if type(fn) == "function" then
                                    local ok, ups = pcall(getupvalues, fn)
                                    if ok and type(ups) == "table" then
                                        for _, up in pairs(ups) do
                                            if type(up) == "table" then
                                                if up.Distance ~= nil then
                                                    up.Distance = 2000
                                                end
                                                if up.PcDistance ~= nil then
                                                    up.PcDistance = 2000
                                                end
                                                if up.DrawDistance ~= nil then
                                                    up.DrawDistance = 2000
                                                end
                                                if up.LowDrawDistance ~= nil then
                                                    up.LowDrawDistance = 2000
                                                end
                                                if up.FadeSeconds ~= nil then
                                                    up.FadeSeconds = 0
                                                end
                                                if up.DropSeconds ~= nil then
                                                    up.DropSeconds = 9999
                                                end
                                                if up.RiseSeconds ~= nil then
                                                    up.RiseSeconds = 0
                                                end
                                                if up.LowFps ~= nil then
                                                    up.LowFps = 0
                                                end
                                                if up.Margin ~= nil then
                                                    up.Margin = 500
                                                end
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end)
                end
                ApplyFlags()
                ApplyFarCull()
                UpdateGeometry()
                if not Alive() then
                    return
                end
                local anchors = { 4, 8, 12, 16, 20, 24, 28 }
                for _, num in ipairs(anchors) do
                    if not Alive() then
                        return
                    end
                    StreamAt(num, 4)
                    task.wait(0.2)
                end
                local cycle = 0
                while Alive() do
                    cycle = cycle + 1
                    ApplyFarCull()
                    if cycle % 10 == 1 then
                        ApplyFlags()
                    end
                    UpdateGeometry()
                    for _, num in ipairs(anchors) do
                        StreamAt(num, 1)
                    end
                    for num = 1, 28 do
                        if not ZoneLoaded(num) then
                            StreamAt(num, 3)
                        end
                    end
                    task.wait(1.5)
                end
            end)
        end
        Env.SphinxStreamAllCleanup = function()
            StopStreamAll()
        end
        StartStreamAll()
        task.spawn(function()
            while not state.stop do
                task.wait(0.25)
            end
            StopStreamAll()
        end)
    end
    cooldowns = {}
    playerAttribute = function(name)
        return LocalPlayer:GetAttribute(name)
    end
    getPlot = function()
        local plots, plotId, foundPlot
        plots = workspace:FindFirstChild("Plots")
        plotId = playerAttribute("PlotId")
        foundPlot = plots and plotId and plots:FindFirstChild("Plot" .. plotId)
        return foundPlot
    end
    plotEdge = function()
        local plot, plate, pos, pos2
        plot = getPlot()
        plate = plot and plot:FindFirstChild("Plate")
        if not plate then
            return
        end
        pos = Vector3.new(plate.Position.X, 3, plate.Position.Z)
        pos2 = pos.Z < 0 and Vector3.new(0, 0, -1) or Vector3.new(0, 0, 1)
        return pos - pos2 * (plate.Size.Z / 2), pos2, plate
    end
    getCharacterParts = function()
        local character, humanoid, root
        character = LocalPlayer.Character
        humanoid = LocalPlayer.Character and character:FindFirstChildOfClass("Humanoid")
        root = character and character:FindFirstChild("HumanoidRootPart")
        if humanoid and root and 0 < humanoid.Health then
            return character, humanoid, root
        else
            return
        end
    end
    distanceXZ = function(a, b)
        local dx, dz
        dx = a.X - b.X
        dz = a.Z - b.Z
        return math.sqrt(dx * dx + dz * dz)
    end
    tokenAlive = function(token)
        local ok
        ok = not state.stop and token == state.token
        return ok
    end
    busyUntil = 0
    cooldownReady = function(key)
        local startedAt, cooldownReadyAt
        startedAt = os.clock()
        cooldownReadyAt = cooldowns[key] or 0
        return cooldownReadyAt <= startedAt
    end
    setCooldown = function(key, seconds)
        cooldowns[key] = os.clock() + seconds
    end
    isOnPlot = function(pos)
        local edgePos, edgeDir, plate, localPos, ok
        edgePos, edgeDir, plate = plotEdge()
        if not plate then
            return false
        end
        localPos = plate.CFrame:PointToObjectSpace(pos)
        ok = math.abs(localPos.X) <= plate.Size.X / 2 and math.abs(localPos.Z) <= plate.Size.Z / 2
        return ok
    end
    isNearPlot = function(pos)
        local edgePos, edgeDir, plate, localPos, ok
        edgePos, edgeDir, plate = plotEdge()
        if not plate then
            return false
        end
        localPos = plate.CFrame:PointToObjectSpace(pos)
        ok = math.abs(localPos.X) <= plate.Size.X / 2 + 40 and math.abs(localPos.Z) <= plate.Size.Z / 2 + 40
        return ok
    end
    walkTo = function(token, target, arriveDist, timeout)
        local character, humanoid, root, walkStartedAt, lastPos, lastCheckAt
        local stuckChecks
        character, humanoid, root = getCharacterParts()
        if not humanoid then
            return false
        end
        walkStartedAt = os.clock()
        lastPos = root.Position
        lastCheckAt = os.clock()
        humanoid:MoveTo(target)
        stuckChecks = 0
        while arriveDist < distanceXZ(root.Position, target) do
            task.wait(0.05)
            if not tokenAlive(token) or not root.Parent or humanoid.Health <= 0 or timeout < os.clock() - walkStartedAt then
                return false
            end
            local interrupted = interruptCheck and interruptCheck()
            if interrupted then
                return false
            end
            if 0.6 < os.clock() - lastCheckAt then
                if distanceXZ(root.Position, lastPos) < 2 then
                    stuckChecks = stuckChecks + 1
                    humanoid.Jump = true
                    if 2 <= stuckChecks then
                        local path = PathfindingService:CreatePath({ AgentRadius = 2.5, AgentHeight = 5, AgentCanJump = true })
                        if pcall(path.ComputeAsync, path, root.Position, target) and path.Status == Enum.PathStatus.Success then
                            for _, item in ipairs(path:GetWaypoints()) do
                                if not tokenAlive(token) or timeout < os.clock() - walkStartedAt then
                                    return false
                                end
                                if item.Action == Enum.PathWaypointAction.Jump then
                                    humanoid.Jump = true
                                end
                                humanoid:MoveTo(item.Position)
                                local waypointStartedAt = os.clock()
                                while 3 < distanceXZ(root.Position, item.Position) and os.clock() - waypointStartedAt < 1.5 do
                                    task.wait(0.05)
                                end
                            end
                        end
                        stuckChecks = 0
                    end
                end
                lastPos = root.Position
                lastCheckAt = os.clock()
                humanoid:MoveTo(target)
            end
        end
        return true
    end
    tryTravel = function(token, destination)
        local character, humanoid, root, pos, startedAt, character2
        local humanoid2, root2
        character, humanoid, root = getCharacterParts()
        if not (state.useTravel and root and cooldownReady("travel") and Remotes:FindFirstChild("Travel")) then
            return false
        end
        setCooldown("travel", 1)
        busyUntil = os.clock() + 4
        pos = root.Position
        Remotes.Travel:FireServer(destination)
        startedAt = os.clock()
        while tokenAlive(token) and os.clock() - startedAt < 3 do
            task.wait(0.1)
            character2, humanoid2, root2 = getCharacterParts()
            if root2 and 15 < (root2.Position - pos).Magnitude then
                task.wait(0.4)
                return true
            end
        end
        return false
    end
    noclipParts = {}
    moveTo = function(token, target, arriveDist)
        local character, humanoid, root, edgePos, edgeDir, projectToEdge
        local rootOnPlot, targetOnPlot, rootPastCorridor, targetPastCorridor, refreshRootState, needsTravel
        local edgeDistance, lanePos, laneTargetPos
        character, humanoid, root = getCharacterParts()
        if not root then
            return false
        end
        arriveDist = arriveDist or 3
        edgePos, edgeDir = plotEdge()
        if not edgePos then
            return false
        end
        rootOnPlot = isOnPlot(root.Position)
        rootPastCorridor = cfg.corridorX < root.Position.X
        targetPastCorridor = cfg.corridorX < target.X
        projectToEdge = function(value)
            local offsetFromEdge
            offsetFromEdge = value - edgePos
            return edgePos + edgeDir * offsetFromEdge:Dot(edgeDir)
        end
        targetOnPlot = isOnPlot(target)
        refreshRootState = function()
            local character2, humanoid2, root2
            character2, humanoid2, root2 = getCharacterParts()
            if not root2 then
                return false
            end
            rootOnPlot = isOnPlot(root2.Position)
            rootPastCorridor = cfg.corridorX < root2.Position.X
            return true
        end
        needsTravel = targetPastCorridor and not rootPastCorridor and cfg.travelFrom < distanceXZ(root.Position, cfg.gate) and tryTravel(token, "Trees")
        if needsTravel then
            if not refreshRootState() then
                return false
            end
            if rootPastCorridor and not targetPastCorridor then
                lanePos = Vector3.new(root.Position.X, 3, CarryLaneZ())
                walkTo(token, lanePos, 5, 20)
                if not walkTo(token, cfg.gate, 4, 60) then
                    return false
                end
            end
            needsTravel = rootOnPlot and not targetOnPlot
            if needsTravel then
                walkTo(token, projectToEdge(root.Position), 4, 20)
                if not walkTo(token, edgePos - edgeDir * 8, 4, 40) then
                    return false
                end
            end
            if targetOnPlot then
                if not rootOnPlot then
                    if not walkTo(token, edgePos - edgeDir * 8, 4, 40) then
                        return false
                    end
                end
                local targetOffset = target - root.Position
                edgeDistance = math.abs(targetOffset:Dot(edgeDir))
                if 10 < edgeDistance then
                    walkTo(token, projectToEdge(root.Position), 4, 20)
                    if not walkTo(token, projectToEdge(target), 4, 40) then
                        return false
                    end
                end
            end
            if targetPastCorridor then
                if not rootPastCorridor then
                    if not walkTo(token, cfg.gate, 4, 60) then
                        return false
                    end
                end
                if 25 < math.abs(target.X - root.Position.X) then
                    lanePos = Vector3.new(root.Position.X, 3, CarryLaneZ())
                    walkTo(token, lanePos, 5, 15)
                    laneTargetPos = Vector3.new(target.X, 3, CarryLaneZ())
                    if not walkTo(token, laneTargetPos, 6, 60) then
                        return false
                    end
                end
            end
            return walkTo(token, target, arriveDist, 30)
        else
            if isNearPlot(target) and not isNearPlot(root.Position) and cfg.travelFrom < distanceXZ(root.Position, edgePos) and tryTravel(token, "Base") then
                if not refreshRootState() then
                    return false
                end
            end
            if rootPastCorridor and not targetPastCorridor then
                lanePos = Vector3.new(root.Position.X, 3, CarryLaneZ())
                walkTo(token, lanePos, 5, 20)
                if not walkTo(token, cfg.gate, 4, 60) then
                    return false
                end
            end
            needsTravel = rootOnPlot and not targetOnPlot
            if needsTravel then
                walkTo(token, projectToEdge(root.Position), 4, 20)
                if not walkTo(token, edgePos - edgeDir * 8, 4, 40) then
                    return false
                end
            end
            if targetOnPlot then
                if not rootOnPlot then
                    if not walkTo(token, edgePos - edgeDir * 8, 4, 40) then
                        return false
                    end
                end
                local targetOffset = target - root.Position
                edgeDistance = math.abs(targetOffset:Dot(edgeDir))
                if 10 < edgeDistance then
                    walkTo(token, projectToEdge(root.Position), 4, 20)
                    if not walkTo(token, projectToEdge(target), 4, 40) then
                        return false
                    end
                end
            end
            if targetPastCorridor then
                if not rootPastCorridor then
                    if not walkTo(token, cfg.gate, 4, 60) then
                        return false
                    end
                end
                if 25 < math.abs(target.X - root.Position.X) then
                    lanePos = Vector3.new(root.Position.X, 3, CarryLaneZ())
                    walkTo(token, lanePos, 5, 15)
                    laneTargetPos = Vector3.new(target.X, 3, CarryLaneZ())
                    if not walkTo(token, laneTargetPos, 6, 60) then
                        return false
                    end
                end
            end
            return walkTo(token, target, arriveDist, 30)
        end
    end
    setNoclip = function(enabled)
        if enabled and not noclipConnection then
            noclipConnection = RunService.Stepped:Connect(function()
                local character
                character = LocalPlayer.Character
                if not LocalPlayer.Character then
                    return
                end
                for _, descendant in ipairs(character:GetDescendants()) do
                    if descendant:IsA("BasePart") and descendant.CanCollide then
                        if noclipParts[descendant] == nil then
                            noclipParts[descendant] = true
                        end
                        descendant.CanCollide = false
                    end
                end
            end)
        elseif not enabled and noclipConnection then
            noclipConnection:Disconnect()
            noclipConnection = nil
            for item in pairs(noclipParts) do
                if item.Parent then
                    item.CanCollide = true
                end
            end
            noclipParts = {}
        end
    end
    travelTo = function(token, target, arriveDist, interrupt)
        local moveResult
        if state.noclip then
            setNoclip(true)
        end
        moveResult = moveTo(token, target, arriveDist)
        setNoclip(false)
        interruptCheck = nil
        return moveResult
    end
    promptWorks = {}
    getTools = function()
        local list
        list = {}
        for _, item in ipairs({ LocalPlayer.Character, LocalPlayer:FindFirstChildOfClass("Backpack") }) do
            if item then
                for _2, child in ipairs(item:GetChildren()) do
                    if child:IsA("Tool") then
                        list[#list + 1] = child
                    end
                end
            end
        end
        return list
    end
    mutationByName = {}
    mutationNames = {}
    serverTime = function()
        return workspace:GetServerTimeNow()
    end
    getCash = function()
        local wallet, cash, cashValue
        wallet = LocalPlayer:FindFirstChild("Wallet")
        cash = wallet and wallet:FindFirstChild("Cash")
        cashValue = cash and cash.Value or 0
        return cashValue
    end
    jsonAttribute = function(name)
        local ok, result, list, rawJson
        rawJson = playerAttribute(name) or "[]"
        ok, result = pcall(HttpService.JSONDecode, HttpService, rawJson)
        list = ok and type(result) == "table" and result or {}
        return list
    end
    plotSideOffset = function(pos, offset)
        local edgePos, edgeDir, plate, ok
        edgePos, edgeDir, plate = plotEdge()
        ok = plate and plate.Position.X < pos.X and -1 or 1
        return Vector3.new(pos.X + ok * offset, 3, pos.Z)
    end
    hoverCarryFruit = function(token)
        local character, humanoid, root, walkSpeed, jumpPower
        local useJumpPower, hoverStartedAt, lastMoveAt, rootY
        character, humanoid, root = getCharacterParts()
        if not humanoid then
            return
        end
        local hoverConfig = cfg.hover
        walkSpeed = humanoid.WalkSpeed
        jumpPower = humanoid.JumpPower
        useJumpPower = humanoid.UseJumpPower
        humanoid.UseJumpPower = true
        humanoid.WalkSpeed = cfg.fruitSpeedMode == "Normal" and walkSpeed or HoverSpeed.Value
        humanoid:MoveTo(hoverConfig.target)
        hoverStartedAt = os.clock()
        lastMoveAt = 0
        while true do
            if tokenAlive(token) and root.Parent and 0 < humanoid.Health and playerAttribute("CarriedFruit") and os.clock() - hoverStartedAt < hoverConfig.timeout then
                task.wait(0.03)
                busyUntil = os.clock() + 2
                if (root.Position - hoverConfig.target).Magnitude <= hoverConfig.stop then
                    break
                end
                rootY = root.Position.Y
                if rootY >= hoverConfig.height - hoverConfig.deadband then
                    local _vel = root.AssemblyLinearVelocity
                    if _vel.Y > 25 then
                        root.AssemblyLinearVelocity = Vector3.new(_vel.X, 25, _vel.Z)
                    end
                else
                    humanoid.JumpPower = math.clamp(math.sqrt(882.9 * (hoverConfig.height - rootY)), 55, 300)
                    humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
                    local _vy = math.clamp((hoverConfig.height - root.Position.Y) * 10, 55, 180)
                    local _vel = root.AssemblyLinearVelocity
                    if _vel.Y < _vy then
                        root.AssemblyLinearVelocity = Vector3.new(_vel.X, _vy, _vel.Z)
                    end
                end
                if 0.1 < os.clock() - lastMoveAt then
                    lastMoveAt = os.clock()
                    humanoid.WalkSpeed = cfg.fruitSpeedMode == "Normal" and walkSpeed or HoverSpeed.Value
                    humanoid:MoveTo(hoverConfig.target)
                end
                continue
            end
            while tokenAlive(token) and root.Parent and playerAttribute("CarriedFruit") and hoverConfig.arrive < (root.Position - hoverConfig.target).Magnitude and os.clock() - hoverStartedAt < hoverConfig.timeout do
                humanoid:MoveTo(hoverConfig.target)
                task.wait(0.1)
            end
            if humanoid.Parent then
                humanoid.WalkSpeed = walkSpeed
                humanoid.JumpPower = jumpPower
                humanoid.UseJumpPower = useJumpPower
            end
            return
        end
        while tokenAlive(token) and root.Parent and playerAttribute("CarriedFruit") and hoverConfig.arrive < (root.Position - hoverConfig.target).Magnitude and os.clock() - hoverStartedAt < hoverConfig.timeout do
            humanoid:MoveTo(hoverConfig.target)
            task.wait(0.1)
        end
        if humanoid.Parent then
            humanoid.WalkSpeed = walkSpeed
            humanoid.JumpPower = jumpPower
            humanoid.UseJumpPower = useJumpPower
        end
    end
    interactAt = function(token, key, fire, check, target, arriveDist, timeout)
        timeout = timeout or 2.5
        local startedAt
        if promptWorks[key] ~= false then
            fire()
            startedAt = os.clock()
            while os.clock() - startedAt < timeout do
                if check() then
                    promptWorks[key] = true
                    return true
                end
                task.wait(0.2)
            end
            if promptWorks[key] == true then
                return false
            end
        end
        if not travelTo(token, target, arriveDist) then
            return false
        end
        fire()
        startedAt = os.clock()
        while true do
            if os.clock() - startedAt >= timeout + 0.5 then
                return false
            end
            if check() then
                break
            end
            task.wait(0.2)
        end
        if promptWorks[key] == nil then
            promptWorks[key] = false
        end
        return true
    end
    toolsWithAttribute = function(name)
        local list
        list = {}
        for _, tool in ipairs(getTools()) do
            if tool:GetAttribute(name) ~= nil then
                list[#list + 1] = tool
            end
        end
        return list
    end
    inventoryFree = function(_kind)
        return math.huge
    end
    getAxe = function()
        for _, tool in ipairs(getTools()) do
            if CollectionService:HasTag(tool, "EggGameAxe") then
                return tool
            end
        end
    end
    equipTool = function(tool)
        local character, humanoid
        character, humanoid = getCharacterParts()
        if not humanoid or not tool then
            return false
        else
            if tool.Parent ~= character then
                humanoid:EquipTool(tool)
                task.wait(0.35)
            end
            return tool.Parent == character
        end
    end
    unequipTools = function()
        local character, humanoid
        character, humanoid = getCharacterParts()
        if humanoid then
            humanoid:UnequipTools()
            task.wait(0.25)
        end
    end
    holdPrompt = function(prompt)
        if not prompt or not prompt.Enabled then
            return false
        else
            prompt:InputHoldBegin()
            task.wait(prompt.HoldDuration + 0.3)
            prompt:InputHoldEnd()
            return true
        end
    end
    instancePosition = function(instance)
        local pos
        pos = instance:IsA("Attachment") and instance.WorldPosition or instance.Position
        return pos
    end
    for _, mutationConfig in ipairs(GameConfig.Mutations) do
        mutationByName[mutationConfig.Name] = mutationConfig
        if mutationConfig.Name ~= "Normal" then
            mutationNames[#mutationNames + 1] = mutationConfig.Name
        end
    end
    splitMutations = function(mutation)
        local list, gmatchFn, mutationText
        list = {}
        gmatchFn = string.gmatch
        mutationText = mutation or ""
        for item in gmatchFn(mutationText, "[^%+]+") do
            if item ~= "Normal" then
                list[#list + 1] = item
            end
        end
        return list
    end
    incubatorSigns = function()
        local list
        list = {}
        for _, instance in ipairs(CollectionService:GetTagged("IncubatorSign")) do
            if instance:GetAttribute("OwnerUserId") == LocalPlayer.UserId and instance:IsDescendantOf(workspace) then
                list[#list + 1] = instance
            end
        end
        return list
    end
    penPosition = function(xOffset)
        local edgePos, edgeDir, plate, penSign, edgeOffset, signOffset
        local penPos, appliedXOffset
        edgePos, edgeDir, plate = plotEdge()
        if not edgePos then
            return
        end
        for _, sign in ipairs(incubatorSigns()) do
            if sign:GetAttribute("Kind") == "Pen" then
                penSign = sign
            end
        end
        edgeOffset = penSign
        if penSign then
            signOffset = penSign:GetPivot().Position - edgePos
            signOffset = signOffset:Dot(edgeDir)
            edgeOffset = signOffset + 17
        end
        if not edgeOffset then
            edgeOffset = plate.Size.Z / 2
        end
        penPos = edgePos + edgeDir * edgeOffset
        appliedXOffset = xOffset or 0
        return penPos + Vector3.new(appliedXOffset, 0, 0)
    end
    fruitZone = {}
    mutationMultiplier = function(mutation)
        local multiplier = 1
        for _, mutationName in ipairs(splitMutations(mutation)) do
            local mutationConfig = mutationByName[mutationName] or {}
            local xpMultiplier = mutationConfig.XPMultiplier or 1
            multiplier = multiplier + (xpMultiplier - 1)
        end
        return multiplier
    end
    anyMutated = function(mutation, giant2)
        if #splitMutations(mutation) > 0 then
            return true
        end
        local giant = tonumber(giant2) or 0
        local minGiant = state and tonumber(state.minGiantPct) or 0
        return giant > 0 and giant >= (minGiant or 0)
    end
    pensWithEggs = function()
        local pens, plot, incubators
        pens = {}
        plot = getPlot()
        incubators = plot and plot:FindFirstChild("Incubators")
        if not incubators then
            return pens
        end
        for _, child in ipairs(incubators:GetChildren()) do
            local slot = child:GetAttribute("Slot")
            local controlPanel = child:FindFirstChild("ControlPanel")
            if slot and controlPanel and not child:GetAttribute("Locked") and child:GetAttribute("EggInside") then
                local eggTier = child:GetAttribute("EggTier")
                local eggConfig = GameConfig.EggByKey[eggTier]
                local penEntry = { slot = slot, key = eggTier }
                penEntry.index = eggConfig and eggConfig.Index or 0
                penEntry.need = eggConfig and eggConfig.XP
                penEntry.xp = child:GetAttribute("EggXP") or 0
                penEntry.mutation = child:GetAttribute("EggMutation") or "Normal"
                penEntry.giant = child:GetAttribute("EggGiant") or 0
                penEntry.prompt = controlPanel:FindFirstChild("EggPrompt", true)
                pens[#pens + 1] = penEntry
            end
        end
        table.sort(pens, function(pen, pen2)
            return pen.slot < pen2.slot
        end)
        return pens
    end
    plantToolAtPen = function(token, tool)
        local pos, startedAt
        pos = penPosition(math.random(-14, 14))
        if not pos or not travelTo(token, pos, 3) then
            return false
        else
            if not equipTool(tool) then
                return false
            end
            tool:Activate()
            startedAt = os.clock()
            while tool.Parent and os.clock() - startedAt < 2.5 do
                task.wait(0.1)
            end
            return tool.Parent == nil
        end
    end
    for zoneIndex, zoneConfig in ipairs(TreesConfig.Zones) do
        fruitZone[zoneConfig.Fruit] = zoneIndex
    end
    chopPower = function()
        local force, axeBonus
        force = playerAttribute("Force") or 1
        axeBonus = playerAttribute("AxeBonus") or 1
        return force * math.max(axeBonus, 1)
    end
    estimateChopSeconds = function(health)
        return math.max(1, math.ceil(health / math.max(chopPower() * (1 + TreesConfig.CritChance * (TreesConfig.CritMultiplier - 1)), 1))) * 0.4
    end
    maxReachableZone = function()
        local reachableZone
        reachableZone = 1
        for i, zone in ipairs(TreesConfig.Zones) do
            if estimateChopSeconds(zone.Health) <= state.maxChop then
                reachableZone = i
            end
        end
        return reachableZone
    end
    isWantedMutation = function(mutation, giant2)
        local giant = tonumber(giant2) or 0
        local minGiant = tonumber(state.minGiantPct) or 0
        local function slotMatches(slot)
            if slot == nil or slot == "" or slot == "None" then
                return false
            end
            if slot == "Any mutation" then
                return anyMutated(mutation, giant)
            end
            if slot == "Giant" then
                return giant > 0 and giant >= minGiant
            end
            for _, name in ipairs(splitMutations(mutation)) do
                if name == slot then
                    return true
                end
            end
            return false
        end
        local priorityList = { state.priority1, state.priority2, state.priority3 }
        for _, slot in ipairs(state.priorityExtra or {}) do
            priorityList[#priorityList + 1] = slot
        end
        for _, slot in ipairs(priorityList) do
            if slotMatches(slot) then
                return true
            end
        end
        local wanted = state.chopMut or {}
        if next(wanted) == nil then
            return false
        end
        if wanted["Any mutation"] and anyMutated(mutation, giant) then
            return true
        end
        if wanted.Giant and giant > 0 and giant >= minGiant then
            return true
        end
        for _, name in ipairs(splitMutations(mutation)) do
            if wanted[name] then
                return true
            end
        end
        return false
    end
    fruitScore = function(xp, mutation, giant2)
        local giant = tonumber(giant2) or 0
        local minGiant = tonumber(state.minGiantPct) or 0
        local function slotMatches(slot)
            if slot == nil or slot == "" or slot == "None" then
                return false
            end
            if slot == "Any mutation" then
                return #splitMutations(mutation) > 0 or giant > 0 and giant >= minGiant
            end
            if slot == "Giant" then
                return giant > 0 and giant >= minGiant
            end
            for _, name in ipairs(splitMutations(mutation)) do
                if name == slot then
                    return true
                end
            end
            return false
        end
        local priorityList = {}
        for _, slot in ipairs({ state.priority1, state.priority2, state.priority3 }) do
            if slot and slot ~= "" and slot ~= "None" then
                priorityList[#priorityList + 1] = slot
            end
        end
        for _, slot in ipairs(state.priorityExtra or {}) do
            if slot and slot ~= "" and slot ~= "None" then
                priorityList[#priorityList + 1] = slot
            end
        end
        local rank = 0
        for i, slot in ipairs(priorityList) do
            if slotMatches(slot) then
                rank = #priorityList - i + 2
                break
            end
        end
        if rank == 0 and isWantedMutation(mutation, giant) then
            rank = 1
        end
        local score = (tonumber(xp) or 0) * mutationMultiplier(mutation) * (1 + giant / 100)
        return score * 1000000000 ^ rank
    end
    isHuntedMutation = function(mutation, giant)
        if next(state.chopMut) ~= nil then
            return isWantedMutation(mutation, giant)
        else
            return anyMutated(mutation, giant)
        end
    end
    treeFruitScore = function(fruit, fruitName, fromPos)
        local fruitConfig, score, xP, mutation, giant, chopSeconds
        local maxHealth, travelDistance, dist
        fruitConfig = GameConfig.Fruits[fruitName]
        xP = fruitConfig and fruitConfig.XP or 1
        mutation = fruit:GetAttribute("Mutation") or "Normal"
        giant = fruit:GetAttribute("Giant") or 0
        score = fruitScore(xP, mutation, giant)
        xP = fruit:GetPivot().Position
        maxHealth = fruit:GetAttribute("MaxHealth") or 1
        chopSeconds = estimateChopSeconds(maxHealth)
        dist = distanceXZ(fromPos, xP)
        travelDistance = dist + math.max(xP.X - cfg.gate.X, 0)
        giant = chopSeconds + travelDistance / 24
        return score / (giant + 8)
    end
    curtainTimeOk = function(x)
        local trees, curtainNextClose, character, humanoid, root, baseSpeed
        local returnSeconds, totalSeconds, hover, returnDistance
        trees = EggGame:FindFirstChild("Trees")
        if not trees then
            return true
        end
        if trees:GetAttribute("CurtainClosed") == true then
            return false
        end
        curtainNextClose = trees:GetAttribute("CurtainNextClose")
        character, humanoid, root = getCharacterParts()
        if type(curtainNextClose) ~= "number" or not humanoid then
            return true
        else
            baseSpeed = math.max(humanoid.WalkSpeed, cfg.walkSpeedFloor)
            local gateDistance = math.abs(x - cfg.gate.X)
            hover = state.hover and (state.fruitSpeedMode == "Normal" and baseSpeed or HoverSpeed.Value) or baseSpeed
            returnSeconds = gateDistance / hover
            returnDistance = math.abs(x - math.min(root.Position.X, cfg.gate.X)) + 40
            hover = returnDistance / baseSpeed
            totalSeconds = hover + returnSeconds
            return totalSeconds + state.maxChop + 8 < curtainNextClose - serverTime()
        end
    end
    getBuyPrompt = function(instance)
        local buyPrompt, onlyFor
        buyPrompt = instance:FindFirstChild("BuyPrompt", true)
        if buyPrompt and buyPrompt.Enabled then
            onlyFor = instance:GetAttribute("OnlyFor")
            if onlyFor == nil or onlyFor == LocalPlayer.UserId then
                return buyPrompt
            end
        end
    end
    currentZone = function()
        local zoneIndex
        zoneIndex = state.zoneIndex or maxReachableZone()
        return zoneIndex
    end
    zoneStats = { zones = {}, lying = 0, lyingHunted = 0, treesHunted = 0, updated = 0 }
    findBestTree = function(maxZone, wantedOnly)
        local character, humanoid, root, lobby, treeZones, bestTree
        local bestScore, bestZone
        local zoneFolder, trees, list
        character, humanoid, root = getCharacterParts()
        lobby = workspace:FindFirstChild("Lobby")
        treeZones = lobby and lobby:FindFirstChild("TreeZones")
        if not (root and treeZones) then
            return
        end
        for i = 1, maxZone do
            zoneFolder = treeZones:FindFirstChild("Zone" .. i)
            trees = zoneFolder and zoneFolder:FindFirstChild("Trees")
            list = trees and trees:GetChildren() or {}
            for _, item in ipairs(list) do
                local eligible = item:GetAttribute("State") == "Standing" and cooldownReady("tree" .. tostring(item:GetAttribute("TreeId"))) and (i == maxZone or (state.underZone or state.mutationOnly) and isHuntedMutation(item:GetAttribute("Mutation"), item:GetAttribute("Giant"))) and (not wantedOnly or isHuntedMutation(item:GetAttribute("Mutation"), item:GetAttribute("Giant")))
                do
                    if eligible and state.mutationOnly and true then
                        eligible = isWantedMutation(item:GetAttribute("Mutation"), tonumber(item:GetAttribute("Giant")) or 0) == true
                    end
                end
                if eligible then
                    local scoreValue = treeFruitScore(item, i, root.Position)
                    if not bestScore or bestScore < scoreValue then
                        bestTree = item
                        bestScore = scoreValue
                        bestZone = i
                    end
                end
            end
        end
        return bestTree, bestZone, bestScore
    end
    findGroundFruit = function(maxZone, wantedOnly, aboveOnly)
        local character, humanoid, root, groundFruits, bestFruit, bestScore
        local prompt, fruitZoneIndex, fruit
        local giant, pos, candidateScore, xP, adjustedScore
        local dist
        character, humanoid, root = getCharacterParts()
        groundFruits = workspace:FindFirstChild("GroundFruits")
        if not (root and groundFruits) then
            return
        end
        for _, child in ipairs(groundFruits:GetChildren()) do
            prompt = getBuyPrompt(child)
            fruit = child:GetAttribute("Fruit") or ""
            fruitZoneIndex = fruitZone[fruit] or 0
            local zoneAllowed = aboveOnly and maxZone < fruitZoneIndex or not aboveOnly and (fruitZoneIndex <= maxZone or state.takeAbove)
            if prompt and cooldownReady("lying" .. tostring(child:GetAttribute("FruitUid"))) and zoneAllowed then
                fruit = child:GetAttribute("Mutation") or "Normal"
                giant = child:GetAttribute("Giant") or 0
                pos = child:GetPivot().Position
                local fruitAllowed = (pos.X <= cfg.corridorX or curtainTimeOk(pos.X)) and (not wantedOnly or isHuntedMutation(fruit, giant))
                do
                    local _mut = fruit
                    local _hasMut = _mut ~= nil and _mut ~= "" and _mut ~= "Normal"
                    if state.mutationOnly then
                        if not (isWantedMutation(fruit, giant)) then
                            fruitAllowed = false
                        end
                    elseif not (fruitZoneIndex == maxZone or state.getFruitMutation and _hasMut or (isWantedMutation(fruit, giant))) then
                        fruitAllowed = false
                    end
                end
                if fruitAllowed then
                    xP = child:GetAttribute("XP") or 1
                    candidateScore = fruitScore(xP, fruit, giant)
                    dist = distanceXZ(root.Position, pos)
                    local travelDistance = dist + math.max(pos.X - cfg.gate.X, 0)
                    local travelPenalty = travelDistance / 24
                    adjustedScore = candidateScore / (travelPenalty + 6)
                    if not bestScore or bestScore < adjustedScore then
                        bestFruit = child
                        bestScore = adjustedScore
                    end
                end
            end
        end
        return bestFruit, bestScore
    end
    bringFruitOut = function(token)
        local character, humanoid, root, startedAt
        character, humanoid, root = getCharacterParts()
        if not root then
            return
        end
        state.status = "Bringing the fruit out"
        if cfg.corridorX - 10 < root.Position.X then
            if state.hover and playerAttribute("CarriedFruit") then
                hoverCarryFruit(token)
            end
            if playerAttribute("CarriedFruit") then
                do
                    local _, _h = characterParts()
                    local _old = _h and _h.WalkSpeed
                    if _h and state.fruitSpeedMode ~= "Normal" then
                        _h.WalkSpeed = HoverSpeed.Value
                    end
                    travelTo(token, cfg.outside, 4)
                    local _, _h2 = characterParts()
                    if _h2 and _old then
                        _h2.WalkSpeed = _old
                    end
                end
            end
        end
        do
            local _cf = playerAttribute("CarriedFruit")
            if _cf then
                local _, _, _root = characterParts()
                local _base = cfg and cfg.outside or Vector3.new(60, 3, 0)
                if _root and distXZ(_root.Position, _base) > 6 then
                    local _tok = state.token
                    giftReturnBase(_tok, {
                        state = state,
                        cfg = cfg,
                        tokenValid = function(t)
                            return state.token == t and not state.stop
                        end
                    })
                end
            end
        end
        startedAt = os.clock()
        while playerAttribute("CarriedFruit") and os.clock() - startedAt < 1.2 do
            task.wait(0.1)
        end
    end
    takeGroundFruit = function(token, fruit)
        local prompt
        prompt = getBuyPrompt(fruit)
        if not prompt then
            return false
        end
        if not SphinxMoveOrReset(travelTo, token, instancePosition(prompt.Parent), cfg.promptReach, function()
        local shouldStop
        shouldStop = not fruit.Parent or not getBuyPrompt(fruit)
        return shouldStop
    end) then
            return false
        end
        unequipTools()
        holdPrompt(prompt)
        task.wait(0.5)
        return playerAttribute("CarriedFruit") ~= nil
    end
    refreshZoneStats = function()
        local lobby, treeZones, zoneIndex, zoneInfos, huntedTreeCount, lyingCount
        local lyingHuntedCount, groundFruits, zoneFolder, treeList, lyingZoneIndex
        local fruit, mutation, giant, mutatedLabel
        lobby = workspace:FindFirstChild("Lobby")
        treeZones = lobby and lobby:FindFirstChild("TreeZones")
        zoneIndex = currentZone()
        zoneInfos = {}
        huntedTreeCount = 0
        for scanZone = 1, #TreesConfig.Zones do
            zoneFolder = treeZones and treeZones:FindFirstChild("Zone" .. scanZone)
            local zoneInfo = {}
            zoneInfo.loaded = zoneFolder ~= nil and 0 < #(zoneFolder:FindFirstChild("Trees") and zoneFolder:FindFirstChild("Trees"):GetChildren() or {})
            zoneInfo.standing = 0
            zoneInfo.mutated = {}
            treeList = zoneFolder and zoneFolder:FindFirstChild("Trees") and zoneFolder:FindFirstChild("Trees"):GetChildren() or {}
            for _, item in ipairs(treeList) do
                if item:GetAttribute("State") == "Standing" then
                    zoneInfo.standing = zoneInfo.standing + 1
                    mutation = item:GetAttribute("Mutation") or "Normal"
                    giant = item:GetAttribute("Giant") or 0
                    if anyMutated(mutation, giant) then
                        mutatedLabel = 0 < giant and mutation == "Normal" and "Giant " .. giant .. "%" or mutation
                        zoneInfo.mutated[#zoneInfo.mutated + 1] = mutatedLabel
                        if isHuntedMutation(mutation, giant) and (scanZone == zoneIndex or scanZone < zoneIndex and state.underZone) then
                            huntedTreeCount = huntedTreeCount + 1
                        end
                    end
                end
            end
            zoneInfos[scanZone] = zoneInfo
        end
        groundFruits = workspace:FindFirstChild("GroundFruits")
        lyingCount = 0
        lyingHuntedCount = 0
        treeList = groundFruits and groundFruits:GetChildren() or {}
        for _, item in ipairs(treeList) do
            if getBuyPrompt(item) then
                lyingCount = lyingCount + 1
                fruit = item:GetAttribute("Fruit") or ""
                lyingZoneIndex = fruitZone[fruit] or 0
                if isHuntedMutation(item:GetAttribute("Mutation"), item:GetAttribute("Giant")) and (lyingZoneIndex <= zoneIndex or state.takeAbove) then
                    lyingHuntedCount = lyingHuntedCount + 1
                end
            end
        end
        zoneStats.zones = zoneInfos
        zoneStats.lying = lyingCount
        zoneStats.lyingHunted = lyingHuntedCount
        zoneStats.treesHunted = huntedTreeCount
        zoneStats.updated = os.clock()
    end
    chopTick = function(token, forceTrain)
        local bestTree, bestZone, treeScore, fallenFruit, fallenScore
        local groundFruit, treeCooldownKey, character, humanoid, root
        local droppedFruit, groundFruits, dropConnection
        local chopStartedAt, lastDamageAt, currentHealth, character2, humanoid2
        local root2, earlyScanUntil, earlyFruitFound
        state.takingWanted = false
        if not cooldownReady("chop") then
            return false
        end
        if inventoryFree("Fruits") < 1 then
            state.status = "Fruit bag full"
            setCooldown("chop", 3)
            return false
        end
        if playerAttribute("CarriedFruit") then
            bringFruitOut(token)
            return true
        end
        forceTrain = forceTrain or state.train and state.trainMode == "Always"
        do
            if state.mutationOnly then
                forceTrain = true
            end
        end
        local maxZone = currentZone()
        do
            if state.mutationOnly and true then
                local _mz = maxReachableZone()
                if _mz then
                    maxZone = _mz
                end
            end
        end
        bestTree, bestZone, treeScore = findBestTree(maxZone, forceTrain)
        fallenFruit, fallenScore = findGroundFruit(maxZone, forceTrain)
        groundFruit = state.preferAbove and findGroundFruit(maxZone, forceTrain, true)
        if groundFruit then
            local _fruitWanted = isWantedMutation(groundFruit:GetAttribute("Mutation"), tonumber(groundFruit:GetAttribute("Giant")) or 0)
            local _treeWanted = bestTree and true and isWantedMutation(bestTree:GetAttribute("Mutation"), tonumber(bestTree:GetAttribute("Giant")) or 0)
            if not _fruitWanted and not _treeWanted then
                fallenFruit = groundFruit
                fallenScore = math.huge
            end
        end
        local takeFallen = fallenFruit ~= nil and (not bestTree or (treeScore or 0) <= fallenScore)
        do
            if fallenFruit and not takeFallen and not forceTrain then
                local _c, _h, _r = getCharacterParts()
                if _r then
                    local _ok, _p = pcall(function()
                        return fallenFruit:GetPivot().Position
                    end)
                    if _ok and _p and distanceXZ(_p, _r.Position) < 30 then
                        takeFallen = true
                    end
                end
            end
        end
        if takeFallen then
            do
                state.takingWanted = true ~= nil and isWantedMutation(fallenFruit:GetAttribute("Mutation"), tonumber(fallenFruit:GetAttribute("Giant")) or 0) == true
            end
            do
                state.nextText = bestTree and SphinxTreeDesc(bestTree, bestZone, TreesConfig) or "Scanning trees"
            end
            state.status = "Grabbing a fallen fruit"
            do
                local _f = fallenFruit:GetAttribute("Fruit")
                local _m = fallenFruit:GetAttribute("Mutation")
                local _g = tonumber(fallenFruit:GetAttribute("Giant"))
                local _t = "Grabbing " .. tostring(_f or "fallen fruit")
                if _m and _m ~= "Normal" and _m ~= "" then
                    _t = _t .. " (" .. tostring(_m) .. ")"
                end
                if _g and _g > 0 then
                    _t = _t .. " Giant " .. tostring(_g) .. "%"
                end
                state.status = _t
            end
            if takeGroundFruit(token, fallenFruit) then
                state.fruits = state.fruits + 1
                bringFruitOut(token)
            else
                setCooldown("lying" .. tostring(fallenFruit:GetAttribute("FruitUid")), cfg.cd.lying)
            end
            return true
        end
        if not bestTree then
            state.status = forceTrain and "No hunted fruit right now" or "No tree left in zone " .. maxZone
            setCooldown("chop", 2)
            return false
        end
        do
            state.takingWanted = true ~= nil and isWantedMutation(bestTree:GetAttribute("Mutation"), tonumber(bestTree:GetAttribute("Giant")) or 0) == true
        end
        do
            state.nextText = fallenFruit and SphinxFruitDesc(fallenFruit) or nil
        end
        local treePos = bestTree:GetPivot().Position
        if cfg.corridorX < treePos.X and not curtainTimeOk(treePos.X) then
            state.status = "Waiting for the curtain"
            return false
        end
        treeCooldownKey = "tree" .. tostring(bestTree:GetAttribute("TreeId"))
        character, humanoid, root = getCharacterParts()
        if not root then
            return false
        end
        local statusText = "Spawn zone " .. bestZone
        state.status = statusText
        do
            local _z = TreesConfig and TreesConfig.Zones and TreesConfig.Zones[bestZone]
            local _f = _z and _z.Fruit
            local _m = bestTree:GetAttribute("Mutation")
            local _g = tonumber(bestTree:GetAttribute("Giant"))
            local _t = TravelState.Method == "Walk" and "Walk zone " .. tostring(bestZone) or statusText
            if _f then
                _t = _t .. " (" .. tostring(_f) .. ")"
            end
            if _m and _m ~= "Normal" and _m ~= "" then
                _t = _t .. " " .. tostring(_m)
            end
            if _g and _g > 0 then
                _t = _t .. " Giant " .. tostring(_g) .. "%"
            end
            state.status = _t
        end
        local sideSign = root.Position.X < treePos.X and -1 or 1
        local trunkRadius = bestTree:GetAttribute("TrunkRadius") or 2.4
        local approachX = treePos.X + sideSign * (trunkRadius + 4)
        local approachPos = Vector3.new(approachX, 3, treePos.Z)
        local treeFallen = function()
            return bestTree:GetAttribute("State") ~= "Standing"
        end
        if not ChopTravelTo(approachPos) then
            if not treeFallen() then
                setCooldown(treeCooldownKey, cfg.cd.chopFail)
            end
            return true
        end
        if treeFallen() or not equipTool(getAxe()) then
            return true
        else
            groundFruits = workspace:FindFirstChild("GroundFruits")
            droppedFruit = nil
            dropConnection = groundFruits and groundFruits.ChildAdded:Connect(function(token2)
                local dropFrom, ok5
                task.wait(0.1)
                ok5 = not droppedFruit
                dropFrom = token2:GetAttribute("DropFrom")
                if ok5 then
                    ok5 = dropFrom
                end
                if ok5 then
                    ok5 = distanceXZ(dropFrom, treePos) < cfg.dropRadius
                end
                if ok5 then
                    droppedFruit = token2
                end
            end)
            do
                local _hp = tonumber(bestTree:GetAttribute("Health"))
                local _max = tonumber(bestTree:GetAttribute("MaxHealth"))
                earlyScanUntil = _hp ~= nil and _max ~= nil and _hp == _max and os.clock() + 5 or 0
                earlyFruitFound = nil
            end
            local chopStatus = "Chopping zone " .. bestZone
            state.status = chopStatus
            do
                local _z = TreesConfig and TreesConfig.Zones and TreesConfig.Zones[bestZone]
                local _f = _z and _z.Fruit
                local _m = bestTree:GetAttribute("Mutation")
                local _g = tonumber(bestTree:GetAttribute("Giant"))
                local _t = chopStatus
                if _f then
                    _t = _t .. " (" .. tostring(_f) .. ")"
                end
                if _m and _m ~= "Normal" and _m ~= "" then
                    _t = _t .. " " .. tostring(_m)
                end
                if _g and _g > 0 then
                    _t = _t .. " Giant " .. tostring(_g) .. "%"
                end
                state.status = _t
                state.currentTree = bestTree
            end
            chopStartedAt = os.clock()
            local maxHealth = bestTree:GetAttribute("MaxHealth") or 1
            local chopTimeout = math.min(math.max(5, estimateChopSeconds(maxHealth)) * 3 + 6, cfg.chopMax)
            currentHealth = bestTree:GetAttribute("Health")
            lastDamageAt = os.clock()
            while tokenAlive(token) and state.chop and bestTree.Parent and not treeFallen() do
                character2, humanoid2, root2 = getCharacterParts()
                if not root2 or cfg.chopReach < distanceXZ(root2.Position, treePos) or playerAttribute("CarriedFruit") then
                    break
                end
                local healthNow = bestTree:GetAttribute("Health")
                if healthNow ~= currentHealth then
                    currentHealth = healthNow
                    lastDamageAt = os.clock()
                end
                if chopTimeout < os.clock() - chopStartedAt or cfg.chopNoDamage < os.clock() - lastDamageAt then
                    setCooldown(treeCooldownKey, cfg.cd.chopStuck)
                    break
                end
                Remotes.TreeChop:FireServer(bestTree)
                task.wait(swingDelay((tonumber(TreesConfig and TreesConfig.HitCooldown) or 0.35) + 0.05))
                do
                    if os.clock() < (earlyScanUntil or 0) then
                        local function _allow(_f)
                            local _name = _f:GetAttribute("Fruit")
                            local _mut = _f:GetAttribute("Mutation")
                            local _hasMut = _mut ~= nil and _mut ~= "" and _mut ~= "Normal"
                            local _z = TreesConfig and TreesConfig.Zones and TreesConfig.Zones[bestZone]
                            local _pure = _z ~= nil and _name == _z.Fruit
                            if state.mutationOnly then
                                return true ~= nil and isWantedMutation(_mut or "Normal", tonumber(_f:GetAttribute("Giant")) or 0) == true
                            end
                            return _pure or state.getFruitMutation and _hasMut
                        end
                        local _gf = workspace:FindFirstChild("GroundFruits")
                        local _c, _h, _r = getCharacterParts()
                        local _best, _bd = nil, 30
                        if _gf then
                            for _, _f in ipairs(_gf:GetChildren()) do
                                local _uid = _f:GetAttribute("FruitUid")
                                if (_uid == nil or cooldownReady("lying" .. tostring(_uid))) and _allow(_f) then
                                    local _ok, _p = pcall(function()
                                        return _f:GetPivot().Position
                                    end)
                                    if _ok and _p then
                                        local _d = distanceXZ(_p, treePos)
                                        if _r then
                                            local _d2 = distanceXZ(_p, _r.Position)
                                            if _d2 < _d then
                                                _d = _d2
                                            end
                                        end
                                        if _d < 30 and _d < _bd then
                                            _best, _bd = _f, _d
                                        end
                                    end
                                end
                            end
                        end
                        if _best then
                            droppedFruit = _best
                            earlyFruitFound = true
                        end
                    end
                end
                if earlyFruitFound then
                    break
                end
            end
            treeFallen()
            do
                local _hang = SphinxHangingFruit(bestTree, token, state, cfg, tokenAlive, playerAttribute)
                if _hang then
                    if dropConnection then
                        dropConnection:Disconnect()
                        dropConnection = nil
                    end
                    if playerAttribute("CarriedFruit") then
                        state.fruits = state.fruits + 1
                        bringFruitOut(token)
                    end
                    return true
                end
            end
            do
                earlyFruitFound = nil
                if treeFallen() or droppedFruit then
                    local _deadline = os.clock() + 5
                    local _last = nil
                    local _walkAt = 0
                    local function _allow(_f)
                        local _name = _f:GetAttribute("Fruit")
                        local _mut = _f:GetAttribute("Mutation")
                        local _hasMut = _mut ~= nil and _mut ~= "" and _mut ~= "Normal"
                        local _z = TreesConfig and TreesConfig.Zones and TreesConfig.Zones[bestZone]
                        local _pure = _z ~= nil and _name == _z.Fruit
                        if state.mutationOnly then
                            return true ~= nil and isWantedMutation(_mut or "Normal", tonumber(_f:GetAttribute("Giant")) or 0) == true
                        end
                        return _pure or state.getFruitMutation and _hasMut
                    end
                    while os.clock() < _deadline do
                        if not tokenAlive(token) then
                            break
                        end
                        if playerAttribute("CarriedFruit") then
                            break
                        end
                        local _cand = droppedFruit
                        if not _cand then
                            local _gf = workspace:FindFirstChild("GroundFruits")
                            local _c, _h, _r = getCharacterParts()
                            local _best, _bd = nil, 30
                            if _gf then
                                for _, _f in ipairs(_gf:GetChildren()) do
                                    local _uid = _f:GetAttribute("FruitUid")
                                    if (_uid == nil or cooldownReady("lying" .. tostring(_uid))) and _allow(_f) then
                                        local _ok, _p = pcall(function()
                                            return _f:GetPivot().Position
                                        end)
                                        if _ok and _p then
                                            local _d = distanceXZ(_p, treePos)
                                            if _r then
                                                local _d2 = distanceXZ(_p, _r.Position)
                                                if _d2 < _d then
                                                    _d = _d2
                                                end
                                            end
                                            if _d < 30 and _d < _bd then
                                                _best, _bd = _f, _d
                                            end
                                        end
                                    end
                                end
                            end
                            _cand = _best
                            if _cand then
                                droppedFruit = _cand
                            end
                        end
                        if _cand and not _cand.Parent then
                            droppedFruit = nil
                            _cand = nil
                        end
                        if _cand then
                            _last = _cand
                            state.takingWanted = true ~= nil and isWantedMutation(_cand:GetAttribute("Mutation"), tonumber(_cand:GetAttribute("Giant")) or 0) == true
                            local _fn = _cand:GetAttribute("Fruit")
                            local _fm = _cand:GetAttribute("Mutation")
                            local _fg = tonumber(_cand:GetAttribute("Giant"))
                            local _ft = "Grabbing " .. tostring(_fn or "fallen fruit")
                            if _fm and _fm ~= "Normal" and _fm ~= "" then
                                _ft = _ft .. " (" .. tostring(_fm) .. ")"
                            end
                            if _fg and _fg > 0 then
                                _ft = _ft .. " Giant " .. tostring(_fg) .. "%"
                            end
                            state.status = _ft
                            if state.nextFor ~= _cand then
                                state.nextFor = _cand
                                local _nt, _nz = findBestTree(currentZone(), forceTrain)
                                state.nextText = _nt and SphinxTreeDesc(_nt, _nz, TreesConfig) or "Scanning trees"
                            end
                            local _c, _h, _r = getCharacterParts()
                            local _ok, _p = pcall(function()
                                return _cand:GetPivot().Position
                            end)
                            local _d = _r and _ok and _p and distanceXZ(_p, _r.Position) or 999
                            if _h and _r and _ok and _p and _d > cfg.promptReach and os.clock() < _deadline - 1 then
                                if os.clock() - _walkAt > 0.8 then
                                    _walkAt = os.clock()
                                    _h:MoveTo(Vector3.new(_p.X, _r.Position.Y, _p.Z))
                                end
                                task.wait(0.2)
                            else
                                local _prompt = _cand:FindFirstChild("BuyPrompt", true) or _cand:FindFirstChild("Interact", true) or _cand:FindFirstChildWhichIsA("ProximityPrompt", true)
                                if _prompt then
                                    pcall(function()
                                        _prompt:InputHoldBegin()
                                    end)
                                    task.wait((tonumber(_prompt.HoldDuration) or 0) + 0.3)
                                    pcall(function()
                                        _prompt:InputHoldEnd()
                                    end)
                                    task.wait(0.5)
                                    if not playerAttribute("CarriedFruit") and type(fireproximityprompt) == "function" then
                                        pcall(fireproximityprompt, _prompt)
                                        task.wait(0.5)
                                    end
                                else
                                    takeGroundFruit(token, _cand)
                                end
                                if playerAttribute("CarriedFruit") then
                                    if dropConnection then
                                        dropConnection:Disconnect()
                                        dropConnection = nil
                                    end
                                    state.fruits = state.fruits + 1
                                    bringFruitOut(token)
                                    return true
                                end
                                task.wait(0.3)
                            end
                        else
                            state.status = "Scanning nearby fruit"
                            task.wait(0.2)
                        end
                    end
                    if _last and not playerAttribute("CarriedFruit") then
                        local _uid = _last:GetAttribute("FruitUid")
                        if _uid ~= nil then
                            setCooldown("lying" .. tostring(_uid), cfg.cd.lying)
                        end
                    end
                end
            end
            if dropConnection then
                dropConnection:Disconnect()
            end
            if not tokenAlive(token) then
                return true
            end
            if playerAttribute("CarriedFruit") then
                bringFruitOut(token)
            elseif droppedFruit and takeGroundFruit(token, droppedFruit) then
                state.fruits = state.fruits + 1
                bringFruitOut(token)
            end
            return true
        end
    end
    do
        local HttpService = game:GetService("HttpService")
        local TeleportService = game:GetService("TeleportService")
        local function saveHopState()
            if not writefile then
                return
            end
            local wanted = {}
            for name, on in pairs(state.chopMut or {}) do
                if on then
                    table.insert(wanted, name)
                end
            end
            local autoSellMutations = {}
            for name, on in pairs(AutoSellState.List or {}) do
                if on then
                    table.insert(autoSellMutations, name)
                end
            end
            local data = {
                t = os.time(),
                chop = state.chop == true,
                choc = state.choc == true,
                gift = state.gift == true,
                train = state.train == true,
                zone = state.zone,
                maxChop = state.maxChop,
                underZone = state.underZone == true,
                takeAbove = state.takeAbove == true,
                preferAbove = state.preferAbove == true,
                getFruitMutation = state.getFruitMutation == true,
                mutationOnly = state.mutationOnly == true,
                hopNoWanted = state.hopNoWanted == true,
                hopTimeout = state.hopTimeout,
                autoSellFruit = AutoSellState.Enabled == true,
                autoSellMutations = autoSellMutations,
                wanted = wanted,
                priority1 = state.priority1,
                priority2 = state.priority2,
                priority3 = state.priority3,
                priorityExtra = state.priorityExtra or {},
                minGiantPct = state.minGiantPct,
                hover = state.hover == true,
                rejoinAfter = ServerState.RejoinAfter == true,
                timeRejoin = ServerState.TimeRejoin
            }
            pcall(writefile, "SphinxChopEgg_State.json", HttpService:JSONEncode(data))
        end
        local function doTeleport(kind)
            if ServerState.Teleporting then
                return
            end
            ServerState.Teleporting = true
            state.status = kind == "hop" and "Server hop" or "Rejoin"
            saveHopState()
            task.delay(20, function()
                ServerState.Teleporting = false
            end)
            if kind == "rejoin" and game.JobId ~= "" then
                local ok = pcall(function()
                    TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
                end)
                if ok then
                    return
                end
            end
            if kind == "hop" then
                local target = nil
                pcall(function()
                    local raw = game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100")
                    local data = HttpService:JSONDecode(raw)
                    for _, server in ipairs(data.data or {}) do
                        if server.id ~= game.JobId and (server.playing or 0) > 0 and (server.playing or 0) < (server.maxPlayers or 0) then
                            target = server.id
                            break
                        end
                    end
                end)
                if target then
                    local ok = pcall(function()
                        TeleportService:TeleportToPlaceInstance(game.PlaceId, target, LocalPlayer)
                    end)
                    if ok then
                        return
                    end
                end
            end
            pcall(function()
                TeleportService:Teleport(game.PlaceId, LocalPlayer)
            end)
        end
        local function zonesReady()
            local total = 0
            pcall(function()
                total = #TreesConfig.Zones
            end)
            if total <= 0 then
                return false, 0, 0
            end
            local lobby = workspace:FindFirstChild("Lobby")
            local treeZones = lobby and lobby:FindFirstChild("TreeZones")
            if not treeZones then
                return false, 0, total
            end
            local loaded = 0
            for i = 1, total do
                local zone = treeZones:FindFirstChild("Zone" .. i)
                local trees = zone and zone:FindFirstChild("Trees")
                if trees and #trees:GetChildren() > 0 then
                    loaded = loaded + 1
                end
            end
            local ground = workspace:FindFirstChild("GroundFruits")
            return loaded == total and ground ~= nil, loaded, total
        end
        local function hasWanted()
            local check = state.mutationOnly and isWantedMutation or isHuntedMutation
            local maxZone = 1
            pcall(function()
                maxZone = maxReachableZone() or 1
            end)
            local ground = workspace:FindFirstChild("GroundFruits")
            if ground then
                for _, fruit in ipairs(ground:GetChildren()) do
                    local prompt = nil
                    pcall(function()
                        prompt = getBuyPrompt(fruit)
                    end)
                    if prompt then
                        local fruitZoneIndex = fruitZone[fruit:GetAttribute("Fruit") or ""] or 0
                        if fruitZoneIndex <= maxZone or state.takeAbove then
                            if check(fruit:GetAttribute("Mutation") or "Normal", fruit:GetAttribute("Giant") or 0) then
                                return true
                            end
                        end
                    end
                end
            end
            local lobby = workspace:FindFirstChild("Lobby")
            local treeZones = lobby and lobby:FindFirstChild("TreeZones")
            if not treeZones then
                return true
            end
            for i = 1, maxZone do
                local zone = treeZones:FindFirstChild("Zone" .. i)
                local trees = zone and zone:FindFirstChild("Trees")
                if trees then
                    if trees:GetAttribute("CurtainClosed") == true then
                        return true
                    end
                    for _, tree in ipairs(trees:GetChildren()) do
                        if tree:GetAttribute("State") == "Standing" and check(tree:GetAttribute("Mutation") or "Normal", tree:GetAttribute("Giant") or 0) then
                            return true
                        end
                    end
                end
            end
            return false
        end
        task.spawn(function()
            local emptySince = nil
            local waitingSince = nil
            while not state.stop do
                task.wait(1)
                local carried = LocalPlayer:GetAttribute("CarriedFruit")
                local carrying = carried ~= nil and carried ~= "" and carried ~= false
                local taking = state.takingWanted == true
                if ServerState.RejoinAfter and ServerState.Deadline and os.clock() >= ServerState.Deadline and not carrying and not taking then
                    ServerState.Deadline = nil
                    doTeleport("rejoin")
                elseif state.hopNoWanted and state.chop and not carrying then
                    local ready, loaded, total = zonesReady()
                    local timeout = tonumber(state.hopTimeout) or 20
                    if ready then
                        waitingSince = nil
                    elseif not waitingSince then
                        waitingSince = os.clock()
                    end
                    local timedOut = not ready and timeout > 0 and waitingSince and os.clock() - waitingSince >= timeout
                    if taking then
                        emptySince = nil
                        if waitingSince then
                            waitingSince = waitingSince + 1
                        end
                    elseif not ready and not timedOut then
                        emptySince = nil
                        if timeout > 0 then
                            local left = math.max(0, math.ceil(timeout - (os.clock() - waitingSince)))
                            state.status = "Waiting render zones " .. loaded .. "/" .. total .. " (" .. left .. "s)"
                        else
                            state.status = "Waiting render zones " .. loaded .. "/" .. total
                        end
                    elseif hasWanted() then
                        emptySince = nil
                    elseif not emptySince then
                        emptySince = os.clock()
                    elseif os.clock() - emptySince >= 5 then
                        emptySince = nil
                        waitingSince = nil
                        doTeleport("hop")
                    end
                else
                    emptySince = nil
                    waitingSince = nil
                end
            end
        end)
    end
    getTrainingLog = function()
        local plot, base, training, trainingLog
        plot = getPlot()
        base = plot and plot:FindFirstChild("Base")
        training = base and base:FindFirstChild("Training")
        trainingLog = training and training:FindFirstChild("TrainingLog")
        return trainingLog
    end
    trainTick = function(token)
        local trainingLog, character, humanoid, root, pos, ok
        local startedAt, leaveTrain, groundFruit
        trainingLog = getTrainingLog()
        character, humanoid, root = getCharacterParts()
        if not (trainingLog and root) then
            return false
        end
        pos = trainingLog:GetPivot().Position
        state.status = "Training"
        if cfg.trainReach + 1.5 < distanceXZ(root.Position, pos) then
            if not travelTo(token, plotSideOffset(pos, cfg.trainReach), 1.5) then
                return true
            end
        end
        ok = state.trainMode == "Always"
        startedAt = os.clock()
        while true do
            if not (tokenAlive(token) and state.train and os.clock() - startedAt < cfg.trainSlice) then
                return true
            end
            task.wait(0.25)
            leaveTrain = state.chop and state.leaveTrain and (0 < zoneStats.lyingHunted or 0 < zoneStats.treesHunted)
            if leaveTrain then
                state.status = "Leaving training for a mutation"
                return true
            end
            if state.chop and not ok and cooldownReady("chop") then
                leaveTrain = findBestTree(currentZone(), false)
                groundFruit = findGroundFruit(currentZone(), false)
                if leaveTrain or groundFruit then
                    break
                end
            end
        end
        return true
    end
    do
        local baseTrainTick = trainTick
        local lastTrainReset = 0
        local lastRespawnForce = 0
        local function trainAlive()
            local character, humanoid, root = characterParts()
            if character and humanoid and root and humanoid.Health > 0 then
                if SupportPlatformState.Part then
                    SupportPlatformState.Part.CanCollide = true
                end
                return true
            end
            state.status = "Respawning"
            if os.clock() - lastRespawnForce >= 5 then
                lastRespawnForce = os.clock()
                if SupportPlatformState.Part then
                    SupportPlatformState.Part.CanCollide = false
                end
                if character and humanoid then
                    pcall(function()
                        humanoid.Health = 0
                    end)
                    pcall(function()
                        character:BreakJoints()
                    end)
                end
                if root then
                    pcall(function()
                        root.Anchored = false
                    end)
                end
            end
            return false
        end
        local function trainInterrupt()
            if LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit") then
                return false
            end
            if state.gift then
                local gift = scanGift({ parts = getCharacterParts, dist = distanceXZ })
                if gift then
                    GiftState.Target = gift
                    return true
                end
            end
            if state.choc then
                local tree, zone = scanChocolate({
                    state = state,
                    game = TreesConfig,
                    parts = getCharacterParts,
                    cfg = cfg,
                    curtain = curtainTimeOk,
                    maxZone = maxReachableZone
                }, nil)
                if tree then
                    EventState.Target, EventState.Zone = tree, zone
                    return true
                end
            end
            return false
        end
        local function runTrainTick(token)
            local done, result, err = false, nil, nil
            task.spawn(function()
                local ok, res = pcall(baseTrainTick, token)
                if ok then
                    result = res
                else
                    err = res
                end
                done = true
            end)
            local started = os.clock()
            while not done do
                task.wait(0.25)
                if done then
                    break
                end
                local elapsed = os.clock() - started
                if not trainAlive() or elapsed >= 10 or elapsed >= 2 and trainInterrupt() then
                    if state.token == token then
                        state.token = token + 1
                    end
                    local waitUntil = os.clock() + 3
                    while not done and os.clock() < waitUntil do
                        task.wait(0.1)
                    end
                    return true
                end
            end
            if err then
                error(err, 0)
            end
            return result
        end
        local function trainLogPos()
            local log = getTrainingLog()
            if not log then
                return nil
            end
            local ok, pos = pcall(function()
                return log:GetPivot().Position
            end)
            if ok then
                return pos
            end
            return nil
        end
        local function trainRootPos()
            local _, _, root = getCharacterParts()
            if root then
                return root.Position
            end
            return nil
        end
        local function nearTraining(pos)
            local rootPos = trainRootPos()
            return rootPos ~= nil and distXZ(rootPos, pos) <= cfg.trainReach + 1.5
        end
        local function walkTraining(token, pos)
            state.status = "Walking to training"
            local stand = plotSideOffset(pos, cfg.trainReach)
            return walkTo(token, stand, 1.5, 30)
        end
        local function resetForTraining(token)
            if os.clock() - lastTrainReset < 15 then
                return false
            end
            lastTrainReset = os.clock()
            state.status = "Travel failed, resetting"
            local character, humanoid = characterParts()
            if not character or not humanoid then
                return false
            end
            local oldCharacter = character
            local wasAlive = humanoid.Health > 0
            pcall(function()
                humanoid.Health = 0
            end)
            task.wait(0.1)
            if humanoid.Parent and humanoid.Health > 0 then
                pcall(function()
                    character:BreakJoints()
                end)
            end
            task.wait(0.2)
            local _, h2 = characterParts()
            if h2 and h2.Health > 0 and LocalPlayer.Character == oldCharacter then
                pcall(function()
                    h2:ChangeState(Enum.HumanoidStateType.Dead)
                end)
            end
            local deadline = os.clock() + 10
            local sawDead = not wasAlive
            while os.clock() < deadline do
                if not tokenAlive(token) then
                    return false
                end
                task.wait(0.05)
                local current = LocalPlayer.Character
                if current then
                    local ch = current:FindFirstChildOfClass("Humanoid")
                    local cr = current:FindFirstChild("HumanoidRootPart")
                    if ch and ch.Health <= 0 then
                        sawDead = true
                    end
                    if cr and ch and ch.Health > 0 and (current ~= oldCharacter or sawDead) then
                        hideHealth(current)
                        task.wait(0.3)
                        return true
                    end
                end
            end
            return false
        end
        trainTick = function(token)
            if not trainAlive() then
                task.wait(0.5)
                return true
            end
            if trainInterrupt() then
                return true
            end
            local pos = trainLogPos()
            local rootPos = trainRootPos()
            if not pos or not rootPos or nearTraining(pos) then
                return runTrainTick(token)
            end
            if isOnPlot(rootPos) then
                if walkTraining(token, pos) or nearTraining(pos) then
                    return runTrainTick(token)
                end
                return true
            end
            local origin = plotEdge()
            if not state.useTravel then
                return runTrainTick(token)
            end
            if not cooldownReady("travel") then
                return true
            end
            state.status = "Travel to base"
            local travelled = tryTravel(token, "Base")
            if not tokenAlive(token) then
                return true
            end
            pos = trainLogPos() or pos
            if travelled then
                if walkTraining(token, pos) or nearTraining(pos) then
                    return runTrainTick(token)
                end
                return true
            end
            if trainInterrupt() then
                return true
            end
            if not resetForTraining(token) then
                return true
            end
            if not tokenAlive(token) then
                return true
            end
            if trainInterrupt() then
                return true
            end
            local deadline = os.clock() + 2
            while not cooldownReady("travel") and os.clock() < deadline and tokenAlive(token) do
                task.wait(0.1)
            end
            state.status = "Travel to base"
            tryTravel(token, "Base")
            if not tokenAlive(token) then
                return true
            end
            pos = trainLogPos() or pos
            if walkTraining(token, pos) or nearTraining(pos) then
                return runTrainTick(token)
            end
            return true
        end
    end
    feedPens = function()
        local pens = {}
        for _, pen in ipairs(pensWithEggs()) do
            if next(state.feedPens) == nil or state.feedPens[pen.slot] then
                pens[#pens + 1] = pen
            end
        end
        return pens
    end
    bestFeedPen = function(fruit)
        local mutations, lowBag, bestPen, bestScore, bestNewMutations
        local newMutationCount, penMutations, penMutationCount
        mutations = splitMutations(fruit:GetAttribute("Mutation"))
        lowBag = inventoryFree("Fruits") <= cfg.lowBag
        for _, pen in ipairs(feedPens()) do
            penMutations = {}
            penMutationCount = 0
            for _, penMutationName in ipairs(splitMutations(pen.mutation)) do
                penMutations[penMutationName] = true
                penMutationCount = penMutationCount + 1
            end
            local newMutations = 0
            for _, fruitMutationName in ipairs(mutations) do
                if not penMutations[fruitMutationName] then
                    newMutations = newMutations + 1
                end
            end
            if #mutations == 0 or penMutationCount + newMutations <= state.maxMut and (0 < newMutations or lowBag) then
                local candidateScore = newMutations * 1000 + pen.index
                if not bestScore or bestScore < candidateScore then
                    bestPen = pen
                    bestScore = candidateScore
                    bestNewMutations = newMutations
                end
            end
        end
        newMutationCount = bestNewMutations or 0
        return bestPen, newMutationCount
    end
    shouldFeedNow = function(fruits)
        if state.feedBatch <= #fruits or inventoryFree("Fruits") <= cfg.lowBag or not state.chop then
            return true
        end
        for _, fruitTool in ipairs(fruits) do
            local feedPen, newMutationCount = bestFeedPen(fruitTool)
            if feedPen and 0 < newMutationCount then
                return true
            end
        end
        local groundFruit = findBestTree(currentZone(), false) or findGroundFruit(currentZone(), false)
        return not groundFruit
    end
    isPlantTarget = function(egg)
        local plantMut = state.plantMut
        local mutations = splitMutations(egg.Mutation)
        if state.plantCount <= #mutations then
            return true
        end
        for _, mutationName in ipairs(mutations) do
            if plantMut[mutationName] then
                return true
            end
        end
        return plantMut.Giant == true and state.giantPct <= (egg.Giant or 0)
    end
    shouldTakeEgg = function(egg)
        if not egg.need then
            return true
        end
        if 0 < state.takeMut and state.takeMut <= #splitMutations(egg.mutation) then
            return true
        end
        if 0 < state.takeLevel and state.takeLevel <= egg.index then
            return true
        else
            return false
        end
    end
    getPets = function()
        local pets = {}
        for _, tool in ipairs(toolsWithAttribute("PetSpecies")) do
            local petEntry = { tool = tool }
            petEntry.id = tool:GetAttribute("PetId")
            petEntry.tier = tool:GetAttribute("PetTier")
            petEntry.mutation = tool:GetAttribute("PetMutation") or "Normal"
            petEntry.giant = tool:GetAttribute("PetGiant") or 0
            petEntry.income = tool:GetAttribute("PetIncome") or 0
            pets[#pets + 1] = petEntry
        end
        table.sort(pets, function(pet, pet2)
            return pet2.income < pet.income
        end)
        return pets
    end
    sellPetIds = function()
        local list
        list = {}
        for _, pet in ipairs(getPets()) do
            if state.sellTiers[pet.tier] and #splitMutations(pet.mutation) == 0 and pet.giant == 0 and pet.id then
                list[#list + 1] = pet.id
            end
        end
        return list
    end
    ownedMounts = function()
        local list, gmatchFn, mountsOwned
        list = {}
        gmatchFn = string.gmatch
        mountsOwned = playerAttribute("MountsOwned") or ""
        for mount in gmatchFn(mountsOwned, "[^,]+") do
            list[mount] = true
        end
        return list
    end
    tasks = {}
    local hatchTask = {
        key = "hatch",
        field = "hatch",
        flag = "CT2Hatch",
        status = "written",
        tick = function(token)
            local now, selectedEgg
            local ok, readyAt, pos, list
            if inventoryFree("Pets") < 1 then
                return false
            end
            now = serverTime()
            for _, penEgg in ipairs(jsonAttribute("PenEggs")) do
                readyAt = penEgg.ReadyAt or math.huge
                ok = readyAt <= now and cooldownReady("hatch" .. penEgg.Id)
                if ok then
                    selectedEgg = penEgg
                    break
                end
            end
            if not selectedEgg then
                return false
            end
            setCooldown("hatch" .. selectedEgg.Id, cfg.cd.hatch)
            state.status = "Hatching"
            readyAt = getPlot()
            ok = nil
            list = readyAt and readyAt:FindFirstChild("Eggs") and readyAt.Eggs:GetChildren() or {}
            for _, item in ipairs(list) do
                if item:GetAttribute("EggId") == selectedEgg.Id then
                    ok = item
                end
            end
            if not ok then
                return true
            end
            pos = ok:GetPivot().Position
            if equipTool(getAxe()) then
                if interactAt(token, "hatch", function()
            Remotes.HatchEgg:FireServer(selectedEgg.Id)
        end, function()
            return not ok.Parent
        end, Vector3.new(pos.X, 3, pos.Z + 6), 3, 10) then
                    state.hatched = state.hatched + 1
                end
            end
            return true
        end
    }
    local placeTask = {
        key = "place",
        field = "place",
        flag = "CT2Place",
        status = "written",
        tick = function(token)
            local eggTools
            eggTools = toolsWithAttribute("EggTier")
            if #eggTools == 0 or GameConfig.PenEggsMax <= #jsonAttribute("PenEggs") or not cooldownReady("placeEgg") then
                return false
            else
                state.status = "Placing egg"
                if not plantToolAtPen(token, eggTools[1]) then
                    setCooldown("placeEgg", 20)
                end
                return true
            end
        end
    }
    local equipBestTask = {
        key = "equipBest",
        field = "equipBest",
        flag = "CT2EquipBest",
        status = "verified",
        tick = function(token)
            local bestPet, penPets, worstPenPet
            if not cooldownReady("equip") then
                return false
            end
            bestPet = getPets()[1]
            if not bestPet then
                return false
            end
            penPets = jsonAttribute("PenPets")
            for _, item in ipairs(penPets) do
                if not worstPenPet or item.Income < worstPenPet.Income then
                    worstPenPet = item
                end
            end
            local penCount = #penPets
            local penPetLimit = playerAttribute("PenLimit") or GameConfig.PenPetLimit
            local hasRoom = penCount < penPetLimit
            local canEquip = hasRoom or (worstPenPet and worstPenPet.Income < bestPet.income)
            if not canEquip then
                return false
            else
                if cooldownReady("equipRemote") and Remotes:FindFirstChild("EquipBestPets") then
                    setCooldown("equipRemote", 600)
                    state.status = "Equipping best pets"
                    local beforePenPets = playerAttribute("PenPets")
                    Remotes.EquipBestPets:FireServer()
                    local remoteStartedAt = os.clock()
                    while playerAttribute("PenPets") == beforePenPets and os.clock() - remoteStartedAt < 3 do
                        task.wait(0.2)
                    end
                    if playerAttribute("PenPets") ~= beforePenPets then
                        setCooldown("equipRemote", 0)
                        setCooldown("equip", 3)
                        state.equipVia = "remote"
                        return true
                    end
                end
                if not hasRoom then
                    setCooldown("equip", 60)
                    return false
                end
                state.status = "Placing pet"
                state.equipVia = "walk"
                if not plantToolAtPen(token, bestPet.tool) then
                    setCooldown("equip", 30)
                end
                return true
            end
        end
    }
    local plantTask = {
        key = "plant",
        field = "plant",
        flag = "CT2Plant",
        status = "written",
        tick = function(token)
            local plot, garden, gardenPrompt, bestPlantTool
            if not cooldownReady("plant") or EggGame:GetAttribute("GardenOn") ~= true or not playerAttribute("GardenUnlocked") then
                return false
            end
            plot = getPlot()
            garden = plot and plot:FindFirstChild("Base") and plot.Base:FindFirstChild("Garden")
            gardenPrompt = garden and garden:FindFirstChild("GardenPrompt", true)
            if not gardenPrompt or not gardenPrompt.Enabled then
                return false
            end
            if string.find(string.lower(gardenPrompt.ActionText), "plant", 1, true) then
                for _, tool in ipairs(toolsWithAttribute("Fruit")) do
                    if not anyMutated(tool:GetAttribute("Mutation"), tool:GetAttribute("Giant")) then
                        local toolXp = tool:GetAttribute("XP") or 0
                        if not bestPlantTool or (bestPlantTool:GetAttribute("XP") or 0) < toolXp then
                            bestPlantTool = tool
                        end
                    end
                end
                if not bestPlantTool then
                    return false
                end
                setCooldown("plant", 60)
                state.status = "Garden pot"
                if travelTo(token, plotSideOffset(instancePosition(gardenPrompt.Parent), 4), 3) then
                    if bestPlantTool then
                        equipTool(bestPlantTool)
                    else
                        unequipTools()
                    end
                    holdPrompt(gardenPrompt)
                    task.wait(1)
                end
                return true
            else
                local gardenFruit = playerAttribute("GardenFruit") or ""
                local decodeOk, decoded = pcall(HttpService.JSONDecode, HttpService, gardenFruit)
                if not (decodeOk and type(decoded) == "table" and isPlantTarget(decoded)) then
                    return false
                end
                setCooldown("plant", 60)
                state.status = "Garden pot"
                if travelTo(token, plotSideOffset(instancePosition(gardenPrompt.Parent), 4), 3) then
                    if bestPlantTool then
                        equipTool(bestPlantTool)
                    else
                        unequipTools()
                    end
                    holdPrompt(gardenPrompt)
                    task.wait(1)
                end
                return true
            end
        end
    }
    local feedTask = {
        key = "feed",
        field = "feed",
        flag = "CT2Feed",
        status = "verified",
        tick = function(token)
            local fruitTools, fedAny, feedPen, startedAt
            if not cooldownReady("feed") then
                return false
            end
            fruitTools = toolsWithAttribute("Fruit")
            do
                local _keep = {}
                for _, _f in ipairs(fruitTools) do
                    if not ((tonumber(_f:GetAttribute("Giant")) or 0) > 0) then
                        _keep[#_keep + 1] = _f
                    end
                end
                fruitTools = _keep
            end
            if #fruitTools == 0 or not shouldFeedNow(fruitTools) then
                return false
            else
                table.sort(fruitTools, function(token2, callback)
                    local count
                    count = #splitMutations(token2:GetAttribute("Mutation"))
                    return #splitMutations(callback:GetAttribute("Mutation")) < count
                end)
                fedAny = false
                for _, item in ipairs(fruitTools) do
                    if not tokenAlive(token) then
                        break
                    end
                    feedPen = bestFeedPen(item)
                    if feedPen and feedPen.prompt then
                        state.status = "Feeding egg " .. feedPen.slot
                        if not (travelTo(token, plotSideOffset(instancePosition(feedPen.prompt.Parent), 4), 2.5) and equipTool(item)) then
                            setCooldown("feed", 10)
                            break
                        end
                        task.wait(0.2)
                        holdPrompt(feedPen.prompt)
                        startedAt = os.clock()
                        while item.Parent and os.clock() - startedAt < 3 do
                            task.wait(0.1)
                        end
                        if item.Parent then
                            setCooldown("feed", 20)
                            break
                        end
                        state.fed = state.fed + 1
                        task.wait(0.6)
                        fedAny = true
                    end
                end
                return fedAny
            end
        end
    }
    local takeTask = {
        key = "take",
        field = "take",
        flag = "CT2Take",
        status = "written",
        tick = function(token)
            local pens, selectedPen
            local eggTools
            if not cooldownReady("take") or 0 < #toolsWithAttribute("EggTier") or GameConfig.PenEggsMax <= #jsonAttribute("PenEggs") then
                return false
            else
                pens = pensWithEggs()
                table.sort(pens, function(token2, value2)
                    return value2.index < token2.index
                end)
                for _, pen in ipairs(pens) do
                    if pen.prompt and shouldTakeEgg(pen) then
                        selectedPen = pen
                        break
                    end
                end
                if not selectedPen then
                    return false
                end
                state.status = "Taking egg " .. selectedPen.slot
                if travelTo(token, plotSideOffset(instancePosition(selectedPen.prompt.Parent), 4), 2.5) then
                    unequipTools()
                    holdPrompt(selectedPen.prompt)
                    task.wait(1.5)
                end
                eggTools = toolsWithAttribute("EggTier")
                if eggTools[1] then
                    state.taken = state.taken + 1
                    plantToolAtPen(token, eggTools[1])
                end
                setCooldown("take", eggTools[1] and 5 or 30)
                return true
            end
        end
    }
    local upPenTask = {
        key = "upPen",
        field = "upPen",
        flag = "CT2UpPen",
        status = "verified",
        tick = function(token)
            local upgradeSign, price
            local price2
            if not cooldownReady("upgradePen") then
                return false
            end
            for _, sign in ipairs(incubatorSigns()) do
                price2 = sign:GetAttribute("Price")
                if sign:GetAttribute("Kind") == "Pen" and type(price2) == "number" and 0 <= price2 and price2 <= getCash() and cooldownReady("sign" .. sign:GetFullName()) then
                    upgradeSign = sign
                end
            end
            if not upgradeSign then
                return false
            end
            price = upgradeSign:GetAttribute("Price")
            state.status = "Upgrading the pen"
            if not interactAt(token, "upgradePen", function()
            Remotes.UpgradePen:FireServer()
        end, function()
            local ok
            ok = not upgradeSign.Parent or upgradeSign:GetAttribute("Price") ~= price
            return ok
        end, plotSideOffset(upgradeSign:GetPivot().Position, 4), 3) then
                setCooldown("sign" .. upgradeSign:GetFullName(), cfg.cd.signFail)
            end
            setCooldown("upgradePen", cfg.cd.upgrade)
            return true
        end
    }
    local trailTask = {
        key = "trail",
        field = "buyTrail",
        flag = "CT2Trail",
        status = "verified",
        tick = function(token)
            if not cooldownReady("trail") then
                return false
            end
            local trails = SharedConfig and SharedConfig.Trails
            if not trails then
                return false
            end
            local ownedTrails = {}
            for key, value in pairs(jsonAttribute("Trails")) do
                local trailKey = type(value) == "string" and value or key
                ownedTrails[trailKey] = true
            end
            local bestOwnedBoost = 0
            for _, trail in ipairs(SharedConfig.Trails) do
                if ownedTrails[trail.Key] then
                    bestOwnedBoost = math.max(bestOwnedBoost, trail.Boost)
                end
            end
            local bestTrail = nil
            for _, item in ipairs(SharedConfig.Trails) do
                if item.Price and item.Price <= getCash() and bestOwnedBoost < item.Boost and (not bestTrail or bestTrail.Boost < item.Boost) then
                    bestTrail = item
                end
            end
            setCooldown("trail", cfg.cd.trail)
            if not bestTrail then
                return false
            end
            state.status = "Buying trail " .. bestTrail.Key
            if interactAt(token, "trail", function()
            Remotes.Trail:FireServer("buy", bestTrail.Key)
        end, function()
            local ownedTrailPos, trailsText
            trailsText = playerAttribute("Trails") or ""
            ownedTrailPos = string.find(trailsText, bestTrail.Key, 1, true)
            return ownedTrailPos ~= nil
        end, cfg.trailSpot, 5) then
                Remotes.Trail:FireServer("wear", bestTrail.Key)
            end
            return true
        end
    }
    local buyMountTask = {
        key = "buyMount",
        field = "buyMount",
        flag = "CT2BuyMount",
        status = "written",
        tick = function(token)
            local owned, mountBonus, bestMount
            if not cooldownReady("mountBuy") then
                return false
            end
            setCooldown("mountBuy", cfg.cd.mount)
            owned = ownedMounts()
            mountBonus = playerAttribute("MountBonus") or 1
            local anyPick = next(state.mountPick) == nil and next(state.mountRarity) == nil
            for _, mount in ipairs(MountsConfig.currentShopSet(serverTime())) do
                local mountConfig = MountsConfig.byKey[mount]
                local eligible = mountConfig and mountConfig.Price and mountConfig.Price <= getCash() and not owned[mount]
                if eligible then
                    if anyPick then
                        eligible = mountBonus < mountConfig.Bonus
                    else
                        eligible = state.mountPick[mount] or state.mountRarity[mountConfig.Tier]
                    end
                    if eligible and (not bestMount or bestMount.Bonus < mountConfig.Bonus) then
                        bestMount = mountConfig
                    end
                end
            end
            if not bestMount then
                return false
            end
            state.status = "Buying mount " .. bestMount.Key
            interactAt(token, "mount", function()
                task.spawn(pcall, Remotes.MountShop.InvokeServer, Remotes.MountShop, "Buy", bestMount.Key)
            end, function()
                return ownedMounts()[bestMount.Key] == true
            end, cfg.mountSpot, 4)
            return true
        end
    }
    local autoMountTask = {
        key = "autoMount",
        field = "autoMount",
        flag = "CT2AutoMount",
        status = "written",
        tick = function(token)
            local bestMount, mountConfig
            if not cooldownReady("equipMount") then
                return false
            end
            setCooldown("equipMount", cfg.cd.equipMount)
            for mount in pairs(ownedMounts()) do
                mountConfig = MountsConfig.byKey[mount]
                if mountConfig and (not bestMount or bestMount.Bonus < mountConfig.Bonus) then
                    bestMount = mountConfig
                end
            end
            if not bestMount or playerAttribute("EquippedMount") == bestMount.Key then
                return false
            else
                state.status = "Equipping " .. bestMount.Key
                interactAt(token, "mountEquip", function()
                    task.spawn(pcall, Remotes.MountShop.InvokeServer, Remotes.MountShop, "Equip", bestMount.Key)
                end, function()
                    return playerAttribute("EquippedMount") == bestMount.Key
                end, cfg.mountSpot, 4)
                return true
            end
        end
    }
    local sellTask = {
        key = "sell",
        field = "sell",
        flag = "CT2Sell",
        status = "verified",
        tick = function(token)
            local count, soldCount, ok
            if not cooldownReady("sell") then
                return false
            end
            if #sellPetIds() < cfg.sellFrom then
                return false
            end
            state.status = "Selling pets"
            if travelTo(token, cfg.sellSpot, cfg.sellReach) then
                unequipTools()
                count = #getPets()
                Remotes.SellPets:FireServer(sellPetIds())
                task.wait(2)
                soldCount = count - #getPets()
                state.sold = state.sold + math.max(soldCount, 0)
                ok = 0 < soldCount
                if ok then
                    ok = cfg.cd.sellOk
                end
                if not ok then
                    ok = cfg.cd.sellFail
                end
                setCooldown("sell", ok)
            else
                setCooldown("sell", 60)
            end
            return true
        end
    }
    local chopTask = { key = "chop", field = "chop", flag = "CT2Chop", status = "verified", tick = chopTick }
    local trainTask = { key = "train", field = "train", flag = "CT2Train", status = "written", tick = trainTick }
    tasks[1] = hatchTask
    tasks[2] = placeTask
    tasks[3] = equipBestTask
    tasks[4] = plantTask
    tasks[5] = feedTask
    tasks[6] = takeTask
    tasks[7] = upPenTask
    tasks[8] = trailTask
    tasks[9] = buyMountTask
    tasks[10] = autoMountTask
    tasks[11] = sellTask
    tasks[12] = chopTask
    tasks[13] = trainTask
    do
        state.choc = false
        state.gift = false
        state.snowball = false
        state.stealFruit = false
        state.gifts = 0
        state.nextText = nil
        SphinxStateRef = state
        table.insert(tasks, 12, {
            key = "steal",
            field = "stealFruit",
            flag = "CT2StealFruit",
            status = "verified",
            tick = function(token)
                return SphinxStealTick(token, { state = state, cfg = cfg, tokenValid = tokenAlive, carry = bringFruitOut })
            end
        })
        table.insert(tasks, 13, {
            key = "gift",
            field = "gift",
            flag = "CT2Gift",
            status = "verified",
            tick = function(token)
                return SphinxGiftTick(token, {
                    state = state,
                    parts = getCharacterParts,
                    dist = distanceXZ,
                    move = travelTo,
                    cfg = cfg,
                    tokenValid = tokenAlive
                })
            end
        })
        table.insert(tasks, 14, {
            key = "choc",
            field = "choc",
            flag = "CT2Choc",
            status = "verified",
            tick = function(token)
                return SphinxChocTick(token, {
                    state = state,
                    game = TreesConfig,
                    remotes = Remotes,
                    parts = getCharacterParts,
                    dist = distanceXZ,
                    move = travelTo,
                    cfg = cfg,
                    tokenValid = tokenAlive,
                    curtain = curtainTimeOk,
                    maxZone = maxReachableZone,
                    findWeapon = getAxe,
                    equipWeapon = equipTool,
                    carry = bringFruitOut,
                    attr = playerAttribute
                })
            end
        })
        table.insert(tasks, 15, {
            key = "snowball",
            field = "snowball",
            flag = "CT2SnowballChopAll",
            status = "verified",
            tick = function(token)
                return SphinxChocTick(token, {
                    state = state,
                    game = TreesConfig,
                    remotes = Remotes,
                    parts = getCharacterParts,
                    dist = distanceXZ,
                    move = travelTo,
                    cfg = cfg,
                    tokenValid = tokenAlive,
                    curtain = curtainTimeOk,
                    maxZone = maxReachableZone,
                    findWeapon = getAxe,
                    equipWeapon = equipTool,
                    carry = bringFruitOut,
                    attr = playerAttribute,
                    allTrees = true,
                    eventState = SnowballState
                })
            end
        })
        SphinxWrapWatchdog(tasks, state)
    end
    task.spawn(function()
        while not state.stop do
            pcall(refreshZoneStats)
            task.wait(cfg.scanEvery)
        end
    end)
    anyTaskEnabled = function()
        for _, taskDef in ipairs(tasks) do
            if state[taskDef.field] then
                return true
            end
        end
        return false
    end
    runTasks = function(token)
        if not getCharacterParts() or playerAttribute("InventoryReady") == false then
            return false
        end
        if playerAttribute("CarriedFruit") then
            bringFruitOut(token)
            return true
        end
        for _, taskDef in ipairs(tasks) do
            if state[taskDef.field] and taskDef.tick(token) then
                return true
            end
        end
        return false
    end
    stopMoving = function()
        local character, humanoid, root
        character, humanoid, root = getCharacterParts()
        if humanoid then
            humanoid:MoveTo(root.Position)
        end
    end
    loopRunning = false
    Lib = MakeSphinxShim()
    getTask = function(key)
        for _, taskDef in ipairs(tasks) do
            if taskDef.key == key then
                return taskDef
            end
        end
    end
    startMainLoop = function()
        if anyTaskEnabled() and not loopRunning and not state.stop then
            loopRunning = true
            task.spawn(function()
                local ok, result, waitingStatus
                while anyTaskEnabled() and not state.stop do
                    ok, result = pcall(runTasks, state.token)
                    if ok then
                        if result then
                            task.wait(0.1)
                        else
                            if state.status ~= "Waiting for the curtain" then
                                waitingStatus = (state.chop or state.train) and "Waiting (nothing to do right now)" or "Waiting: AutoChop and AutoTrain are off, the other options have nothing to do"
                                state.status = waitingStatus
                            end
                            task.wait(0.5)
                        end
                    else
                        warn("[Sphinx] " .. tostring(result))
                        task.wait(2)
                    end
                end
                loopRunning = false
                state.status = "Idle"
                stopMoving()
            end)
        end
    end
    if type(Lib.SetTheme) == "function" then
        Lib:SetTheme("Midnight")
    end
    if type(Lib.MainCredit) == "function" then
        Lib:MainCredit()
        Lib:SetScriptName("Chop a Tree and Grow an Egg")
    end
    pcall(Lib.Fleet, Lib)
    local windowOpts = {
        Name = "Chop a Tree and Grow an Egg",
        Subtitle = "Sphinx",
        Icon = "egg",
        ToggleUIKeybind = "RightControl"
    }
    windowOpts.Size = UDim2.fromOffset(640, 440)
    windowOpts.MinSize = Vector2.new(520, 340)
    windowOpts.KeepOnScreen = true
    windowOpts.ConfigurationSaving = {
        Enabled = true,
        FolderName = "Sphinx",
        FileName = "Chop-a-Tree-and-Grow-an-Egg-v2",
        AutoLoad = true
    }
    windowOpts.OpenButton = { Title = "Chop Egg", Icon = "egg" }
    Window = Lib:CreateWindow(windowOpts)
    infoTab = Window:CreateTab({ Name = "Info", Desc = "What the script is doing", Icon = "info" })
    chopTab = Window:CreateTab({ Name = "Chop and Fruits", Desc = "Trees, zones, fallen fruits", Icon = "axe" })
    trainingTab = Window:CreateTab({ Name = "Training", Desc = "Train and leave for mutations", Icon = "dumbbell" })
    feedingTab = Window:CreateTab({ Name = "Feeding", Desc = "Feed the eggs, plant a fruit", Icon = "apple" })
    eggsTab = Window:CreateTab({ Name = "Eggs", Desc = "Take, place, hatch, pets", Icon = "egg" })
    shopTab = Window:CreateTab({ Name = "Shop", Desc = "Trail and mounts", Icon = "shopping-cart" })
    settingsTab = Window:CreateTab({ Name = "Settings", Desc = "Safety, movement, configs", Icon = "settings" })
    do
        local _wt = Window:CreateTab({ Name = "Webhook", Desc = "Discord webhook notifications", Icon = "webhook" })
        buildWebhookTab(_wt, mutationNames, state)
    end
    do
        local _tt = Window:CreateTab({ Name = "Tracker", Desc = "Khusus Premium", Icon = "radar", Locked = true })
        _tt:CreateSection("Tracker")
        _tt:CreateButton({
            Name = "Khusus Premium =\018",
            Desc = "Tracker cuma buat Premium",
            Icon = "lock",
            Callback = function()
                extraNotify("Tracker", "Khusus Premium")
            end
        })
    end
    do
        local _st = Window:CreateTab({ Name = "Steal", Desc = "Auto steal carried fruit", Icon = "swords" })
        buildStealTab(_st, mutationNames, state, startMainLoop)
    end
    toggleFlags = {}
    addTaskToggle = function(tab, key, name, desc)
        local task, ok
        task = getTask(key)
        toggleFlags[#toggleFlags + 1] = { flag = task.flag, field = task.field }
        ok = task.status == "verified" and "" or " (not verified in game)"
        tab:CreateToggle({
            Name = name,
            Desc = desc .. ok,
            Default = false,
            Flag = task.flag,
            Callback = function(value)
                state[task.field] = value
                if not value then
                    state.token = state.token + 1
                end
                startMainLoop()
            end
        })
    end
    do
        local _et = Window:CreateTab({ Name = "Event", Desc = "Event farming", Icon = "candy" })
        _et:CreateSection("Auto Chop Chocolate")
        addTaskToggle(_et, "choc", "Auto Chop Chocolate", "Scan zone 1 to best zone, chop only, equip pickaxe")
        _et:CreateSection("Auto Gift")
        addTaskToggle(_et, "gift", "Auto Steal Gift", "Pick one gift, interact, return to base")
        _et:CreateSection("Snowball")
        addTaskToggle(_et, "snowball", "Chop Snowy Tree", "WalkTo Snowy tree by Priority Snowy, zone 1 to best zone, no reset, no teleport, equip pickaxe, spam chop. Works with Fast Swing")
        _et:CreateDropdown({
            Name = "Priority Snowy",
            Desc = "Glow: Glow only. Glow > Snow: Glow first. Snow: Snow only. Snow > Glow: Snow first. All Snowy: any Snowy attribute",
            Options = { "Glow", "Glow > Snow", "Snow", "Snow > Glow", "All Snowy" },
            Default = "Glow",
            Flag = "CT2SnowyPriority",
            Callback = function(v)
                local valid = { Glow = true, ["Glow > Snow"] = true, Snow = true, ["Snow > Glow"] = true, ["All Snowy"] = true }
                SnowballState.Priority = valid[v] and v or "Glow"
                SnowballState.Target, SnowballState.Zone = nil, nil
            end
        })
        ForceHideDecoration()
    end
    do
        local _xt = Window:CreateTab({ Name = "Experiment", Desc = "Experimental features", Icon = "flask-conical" })
        _xt:CreateSection("Fast Swing")
        _xt:CreateLabel({
            Name = "Warning",
            Update = function()
                return "Faster cooldown increases detect risk."
            end
        })
        _xt:CreateSlider({
            Name = "Swing cooldown",
            Min = 0.01,
            Max = 0.35,
            Step = 0.01,
            Default = 0.35,
            Suffix = "s",
            Flag = "CT2SwingCooldown",
            Callback = function(v)
                SwingState.Cooldown = math.clamp(tonumber(v) or 0.35, 0.01, 0.35)
            end
        })
        _xt:CreateSlider({
            Name = "Rapid Swing",
            Desc = "Fires per cooldown window",
            Min = 1,
            Max = 5,
            Step = 1,
            Default = 1,
            Flag = "CT2RapidSwing",
            Callback = function(v)
                SwingState.Rapid = math.clamp(math.floor(tonumber(v) or 1), 1, 5)
            end
        })
        _xt:CreateToggle({
            Name = "Apply",
            Default = false,
            Flag = "CT2FastSwingApply",
            Callback = function(v)
                SwingState.Apply = v == true
            end
        })
    end
    toSet = function(value)
        local list, opts
        list = {}
        opts = type(value) == "table" and value or { value }
        for _, item in ipairs(opts) do
            list[item] = true
        end
        return list
    end
    infoTab:CreateLabel({
        Name = "Doing",
        Update = function()
            local ok
            ok = inventoryFree("Pets") < 1 and " | PET BAG FULL" or ""
            return state.status .. ok
        end,
        UpdateRate = 1
    })
    penPetCount = function()
        return #jsonAttribute("PenPets")
    end
    infoTab:CreateLabel({
        Name = "Player",
        Update = function()
            local force = playerAttribute("Force") or 0
            local incomePerSecond = playerAttribute("IncomePerSecond") or 0
            local penLimit = playerAttribute("PenLimit") or GameConfig.PenPetLimit or 0
            local timePoints = playerAttribute("TimePoints") or 0
            return ("Force %s | best zone %d | income %s/s | pen %d/%d | play points %s"):format(tostring(math.floor(force)), maxReachableZone(), tostring(math.floor(incomePerSecond)), penPetCount(), penLimit, tostring(timePoints))
        end,
        UpdateRate = 2
    })
    infoTab:CreateLabel({
        Name = "Session",
        Update = function()
            return ("fruits %d | fed %d | eggs taken %d | hatched %d | sold %d | boosts %d"):format(state.fruits, state.fed, state.taken, state.hatched, state.sold, state.pops)
        end,
        UpdateRate = 2
    })
    infoTab:CreateSection("Zones (live)")
    infoTab:CreateLabel({
        Name = "Your zone",
        Update = function()
            local zoneIndex, zoneInfo, zoneText
            zoneIndex = currentZone()
            zoneInfo = zoneStats.zones[zoneIndex]
            if not zoneInfo then
                return "zone " .. zoneIndex .. ": -"
            end
            if not zoneInfo.loaded then
                return ("zone %d (%s): not loaded yet"):format(zoneIndex, TreesConfig.Zones[zoneIndex].Fruit)
            end
            zoneText = ("zone %d (%s): %d standing"):format(zoneIndex, TreesConfig.Zones[zoneIndex].Fruit, zoneInfo.standing)
            if 0 < #zoneInfo.mutated then
                zoneText = zoneText .. " | mutated: " .. table.concat(zoneInfo.mutated, ", ")
            end
            return zoneText
        end,
        UpdateRate = 1
    })
    infoTab:CreateLabel({
        Name = "Lower zones",
        Update = function()
            local list, ok, zoneInfo
            list = {}
            for i = 1, currentZone() - 1 do
                zoneInfo = zoneStats.zones[i]
                if zoneInfo and 0 < #zoneInfo.mutated then
                    list[#list + 1] = i .. ": " .. table.concat(zoneInfo.mutated, ", ")
                end
            end
            ok = 0 < #list and table.concat(list, " | ") or "no mutated tree"
            return ok
        end,
        UpdateRate = 1
    })
    infoTab:CreateLabel({
        Name = "Ground",
        Update = function()
            return ("%d fallen fruits | %d wanted on the ground | %d wanted trees"):format(zoneStats.lying, zoneStats.lyingHunted, zoneStats.treesHunted)
        end,
        UpdateRate = 1
    })
    addTaskToggle(chopTab, "chop", "AutoChop", "Travels to the zone, picks the best tree for your settings and chops it. Fallen fruits are taken when worth more than the next tree")
    firstValue = function(value)
        local ok
        ok = type(value) == "table" and value[1] or value
        return ok
    end
    addMultiDropdown = function(tab, name, desc, flag, field, options, convert)
        tab:CreateDropdown({
            Name = name,
            Desc = desc,
            Options = options,
            Default = {},
            Multi = true,
            Flag = flag,
            Callback = function(value)
                local set, convertedSet
                set = toSet(value)
                convertedSet = convert and convert(set) or set
                state[field] = convertedSet
            end
        })
    end
    numberOptions = function(from, to, first)
        local list
        list = first and { first } or {}
        for i = from, to do
            list[#list + 1] = tostring(i)
        end
        return list
    end
    penStatusText = function(slot)
        local plot, incubators, controlPanel, xP
        local eggMutation, format, formatText, name, index, progressPercent
        local progressRatio, eggXP
        plot = getPlot()
        incubators = plot and plot:FindFirstChild("Incubators")
        if not incubators then
            return "-"
        end
        for _, child in ipairs(incubators:GetChildren()) do
            controlPanel = child:GetAttribute("Slot") == slot and child:FindFirstChild("ControlPanel")
            if controlPanel then
                if child:GetAttribute("Locked") then
                    return "Locked"
                else
                    if not child:GetAttribute("EggInside") then
                        return "Empty"
                    end
                    controlPanel = GameConfig.EggByKey[child:GetAttribute("EggTier")]
                    xP = GameConfig.EggByKey[child:GetAttribute("EggTier")] and controlPanel.XP
                    eggMutation = child:GetAttribute("EggMutation") or "Normal"
                    formatText = "%s (level %d) %d%% | %d mutations"
                    format = ("%s (level %d) %d%% | %d mutations").format
                    name = controlPanel and controlPanel.Name or "?"
                    index = controlPanel and controlPanel.Index or 0
                    progressPercent = xP
                    if xP then
                        eggXP = child:GetAttribute("EggXP") or 0
                        progressRatio = eggXP / xP
                        progressPercent = math.floor(progressRatio * 100)
                    end
                    if not progressPercent then
                        progressPercent = 100
                    end
                    format = format(formatText, name, index, progressPercent, #splitMutations(eggMutation))
                    name = child:GetAttribute("EggGiant") or 0
                    if 0 < name then
                        format = format .. " | giant " .. child:GetAttribute("EggGiant")
                    end
                    return format
                end
            end
        end
        return "-"
    end
    do
        local _d = {}
        local _el
        _d.Name = "Travel Method"
        _d.Desc = "Reset: reset-spawn at target. Walk: lane Z0 then hover Y5. Instant khusus Premium"
        _d.Options = { "Reset", "Walk", "Instant =\018" }
        _d.Default = "Reset"
        _d.Flag = "CT2TravelMethod"
        _d.Callback = function(v)
            if v == "Instant" or v == "Instant =\018" then
                local back = TravelState.Method
                if back == "Instant" then
                    back = "Reset"
                end
                state.travelMethod = SetTravelMethod(back)
                extraNotify("Travel", "Instant khusus Premium")
                task.defer(function()
                    if _el then
                        for _, m in ipairs({ "Set", "SetValue", "Update", "Refresh" }) do
                            local fn = _el[m]
                            if type(fn) == "function" then
                                pcall(fn, _el, back)
                                break
                            end
                        end
                    end
                end)
            else
                state.travelMethod = SetTravelMethod(v)
            end
        end
        _el = chopTab:CreateDropdown(_d)
    end
    local zoneOptions = { "Auto" }
    for i, zone in ipairs(TreesConfig.Zones) do
        zoneOptions[#zoneOptions + 1] = i .. " " .. zone.Fruit
    end
    chopTab:CreateDropdown({
        Name = "Zone",
        Desc = "The highest zone the player goes to. Auto = the best zone you can chop in the seconds below",
        Options = zoneOptions,
        Default = "Auto",
        Flag = "CT2Zone",
        Callback = function(value)
            local value2, parsedZoneIndex
            value2 = firstValue(value)
            state.zone = value2
            parsedZoneIndex = tonumber(string.match(tostring(value2), "^%d+"))
            state.zoneIndex = parsedZoneIndex
        end
    })
    chopTab:CreateSlider({
        Name = "Max seconds per tree",
        Desc = "Used by Auto zone only",
        Min = 3,
        Max = 60,
        Step = 1,
        Default = 15,
        Suffix = "s",
        Flag = "CT2MaxChop",
        Callback = function(value)
            local maxChopValue
            maxChopValue = tonumber(value) or 15
            state.maxChop = maxChopValue
        end
    })
    chopTab:CreateSection("Mutations to hunt")
    local mutationOptions = { "Any mutation", "Giant" }
    for _, mutation in ipairs(mutationNames) do
        mutationOptions[#mutationOptions + 1] = mutation
    end
    addMultiDropdown(chopTab, "Wanted mutations", "Wanted trees and fallen fruits go before normal ones. Priority list below ranks wanted mutations against each other. Empty = any mutated or giant fruit counts as wanted", "CT2ChopMut", "chopMut", mutationOptions)
    do
        local _i = {}
        _i.Name = "Min Giant %"
        _i.Desc = "Giant only counts as wanted or priority at this size or above. 0 = any Giant"
        _i.Default = "0"
        _i.Numeric = true
        _i.Flag = "CT2MinGiantPct"
        _i.Callback = function(v)
            state.minGiantPct = math.clamp(tonumber(v) or 0, 0, 100000)
        end
        chopTab:CreateInput(_i)
    end
    do
        local _tab = chopTab
        local _acc, _accTitle = _tab._acc, _tab._accTitle
        local _opts = { "None" }
        for _, _v in ipairs(mutationOptions) do
            _opts[#_opts + 1] = _v
        end
        local _count = 3
        local function _save()
            pcall(function()
                writefile("SphinxChopEgg_Priority.json", game:GetService("HttpService"):JSONEncode({ count = _count, extra = state.priorityExtra or {} }))
            end)
        end
        local function _make(_slot, _default)
            local _d = {}
            _d.Name = "Priority " .. _slot
            _d.Desc = "Taken before lower priorities, other wanted mutations and normal targets. None = off"
            _d.Options = _opts
            _d.Default = _default or "None"
            _d.Flag = "CT2Priority" .. _slot
            _d.Callback = function(v)
                local _val = (v == nil or v == "None") and "" or tostring(v)
                if _slot <= 3 then
                    state["priority" .. _slot] = _val
                else
                    state.priorityExtra[_slot - 3] = _val
                end
                _save()
            end
            local _prevAcc, _prevTitle = _tab._acc, _tab._accTitle
            if _acc then
                _tab._acc, _tab._accTitle = _acc, _accTitle
            end
            _tab:CreateDropdown(_d)
            _tab._acc, _tab._accTitle = _prevAcc, _prevTitle
        end
        for _n = 1, 3 do
            _make(_n)
        end
        local _savedCount, _savedExtra = 3, {}
        if readfile then
            local _ok, _raw = pcall(readfile, "SphinxChopEgg_Priority.json")
            if _ok and type(_raw) == "string" and #_raw > 2 then
                local _ok2, _data = pcall(function()
                    return game:GetService("HttpService"):JSONDecode(_raw)
                end)
                if _ok2 and type(_data) == "table" then
                    _savedCount = math.clamp(tonumber(_data.count) or 3, 3, 23)
                    if type(_data.extra) == "table" then
                        _savedExtra = _data.extra
                    end
                end
            end
        end
        for _n = 4, _savedCount do
            _count = _n
            state.priorityExtra[_n - 3] = tostring(_savedExtra[_n - 3] or "")
            _make(_n, state.priorityExtra[_n - 3] ~= "" and state.priorityExtra[_n - 3] or "None")
        end
        local _b = {}
        _b.Name = "Add Priority"
        _b.Desc = "Add another priority dropdown below"
        _b.Callback = function()
            if _count >= 23 then
                return
            end
            _count = _count + 1
            state.priorityExtra[_count - 3] = ""
            _make(_count, "None")
            _save()
        end
        _tab:CreateButton(_b)
    end
    chopTab:CreateToggle({
        Name = "Also chop lower zones for them",
        Desc = "Normally only the Zone above is chopped. On: a tree of a LOWER zone is chopped too, but only if it has a wanted mutation",
        Default = false,
        Flag = "CT2UnderZone",
        Callback = function(value)
            state.underZone = value
        end
    })
    chopTab:CreateSection("Fallen fruits")
    chopTab:CreateToggle({
        Name = "Take fruits from higher zones",
        Desc = "A fruit that fell in a zone above yours is still picked up, even if that zone is too hard to chop",
        Default = false,
        Flag = "CT2TakeAbove",
        Callback = function(value)
            state.takeAbove = value
        end
    })
    chopTab:CreateToggle({
        Name = "Prefer fruits from higher zones",
        Desc = "A fruit lying in a zone ABOVE yours is always taken before chopping a tree (the higher zone, the more XP). Only when the curtain leaves time for the round trip",
        Default = false,
        Flag = "CT2PreferAbove",
        Callback = function(value)
            state.preferAbove = value
        end
    })
    do
        local _t = {}
        _t.Name = "Get Fruit If Have Mutation"
        _t.Desc = "On: small fallen fruits are only taken if they have a mutation. Off: only fruits pure from your zone are taken"
        _t.Default = false
        _t.Flag = "CT2GetFruitMutation"
        _t.Callback = function(v)
            state.getFruitMutation = v
        end
        chopTab:CreateToggle(_t)
    end
    do
        local _t = {}
        _t.Name = "Mutation Only"
        _t.Desc = "On: only trees and fallen fruits matching Wanted mutations or the Priority list are chopped or taken, up to your max zone. Other trees are left standing"
        _t.Default = false
        _t.Flag = "CT2MutationOnly"
        _t.Callback = function(v)
            state.mutationOnly = v
        end
        chopTab:CreateToggle(_t)
    end
    do
        local _t = {}
        _t.Name = "Hop If No Wanted Fruit"
        _t.Desc = "On: waits until every Zone and Trees folder is rendered, checks wanted trees up to your max zone and wanted fallen fruits, hops server if none. Needs AutoChop on"
        _t.Default = false
        _t.Flag = "CT2HopNoWanted"
        _t.Callback = function(v)
            state.hopNoWanted = v
        end
        chopTab:CreateToggle(_t)
    end
    do
        local _i = {}
        _i.Name = "Hop Timeout"
        _i.Desc = "Seconds waiting all zones render before checking anyway. 0 = wait forever"
        _i.Default = "20"
        _i.Numeric = true
        _i.Flag = "CT2HopTimeout"
        _i.Callback = function(v)
            state.hopTimeout = math.clamp(tonumber(v) or 20, 0, 600)
        end
        chopTab:CreateInput(_i)
    end
    do
        local _d = {}
        _d.Name = "Steal Mode"
        _d.Desc = "Flying: return like now"
        _d.Options = { "Flying" }
        _d.Default = "Flying"
        _d.Flag = "CT2StealModeFlying"
        _d.Callback = function(v)
            state.stealMode = "Flying"
        end
        chopTab:CreateDropdown(_d)
    end
    do
        local _s = {}
        _s.Name = "Speed"
        _s.Desc = "Modify: fruit return speed follows the Speed input below (150). Normal: fruit return speed follows your WalkSpeed"
        _s.Options = { "Modify", "Normal" }
        _s.Default = "Modify"
        _s.Flag = "CT2FruitSpeed"
        _s.Callback = function(v)
            local _m = v == "Normal" and "Normal" or "Modify"
            state.fruitSpeedMode = _m
            cfg.fruitSpeedMode = _m
        end
        chopTab:CreateDropdown(_s)
    end
    chopTab:CreateToggle({
        Name = "Hover carry",
        Desc = "While a fruit is carried: floats 25 studs up at Speed back to the gate, like your [TP] script. Off = walks back",
        Default = true,
        Flag = "CT2Hover",
        Callback = function(value)
            state.hover = value
        end
    })
    chopTab:CreateToggle({
        Name = "No collision while walking",
        Desc = "Your character walks through trees, walls and players while the script moves it (only on your screen; put back when the walk ends). Not verified in game",
        Default = false,
        Flag = "CT2Noclip",
        Callback = function(value)
            state.noclip = value
            if not value then
                setNoclip(false)
            end
        end
    })
    do
        local _opts = { "Normal", "Any mutation", "Giant" }
        for _, _v in ipairs(mutationNames) do
            _opts[#_opts + 1] = _v
        end
        chopTab:CreateSection("Auto Sell")
        startPetSellLoop(state)
        startExtraLoop(state)
        chopTab:CreateDropdown({
            Name = "Max Rarity",
            Desc = "Sell bag pets up to this rarity. Auto Sell toggle is in Eggs tab",
            Options = tierOptions(),
            Default = "Common",
            Flag = "CT2SellMaxRarity",
            Callback = function(v)
                PetSellState.MaxRarity = tostring(v or "Common")
            end
        })
        chopTab:CreateToggle({
            Name = "Keep Mutated",
            Default = true,
            Flag = "CT2SellKeepMutated",
            Callback = function(v)
                PetSellState.KeepMutated = v == true
            end
        })
        chopTab:CreateToggle({
            Name = "Keep Giant",
            Default = true,
            Flag = "CT2SellKeepGiant",
            Callback = function(v)
                PetSellState.KeepGiant = v == true
            end
        })
        chopTab:CreateSlider({
            Name = "Keep Best",
            Desc = "Best pets by income are never sold",
            Min = 0,
            Max = 50,
            Step = 1,
            Default = 5,
            Flag = "CT2SellKeepBest",
            Callback = function(v)
                PetSellState.KeepBest = math.clamp(math.floor(tonumber(v) or 5), 0, 50)
            end
        })
        chopTab:CreateSlider({
            Name = "Sell At",
            Desc = "Sell when this many pets are ready",
            Min = 1,
            Max = 100,
            Step = 1,
            Default = 10,
            Suffix = " pets",
            Flag = "CT2SellAt",
            Callback = function(v)
                PetSellState.SellAt = math.clamp(math.floor(tonumber(v) or 10), 1, 100)
            end
        })
        chopTab:CreateButton({
            Name = "Sell Now",
            Callback = function()
                PetSellState.Once = true
            end
        })
        chopTab:CreateLabel({
            Name = "To Sell",
            UpdateRate = 2,
            Update = function()
                local ids, total = petSellList()
                return #ids > 0 and #ids .. " ($" .. formatNum(total) .. ")" or "0"
            end
        })
        chopTab:CreateLabel({
            Name = "Sold",
            UpdateRate = 2,
            Update = function()
                return tostring(PetSellState.Sold)
            end
        })
        local _d = {}
        _d.Name = "List Mutation"
        _d.Desc = "Backpack fruits with these mutations are sold. Empty = nothing is sold"
        _d.Options = _opts
        _d.Default = {}
        _d.Multi = true
        _d.Flag = "CT2AutoSellMutation"
        _d.Callback = function(v)
            local _set = {}
            if type(v) == "table" then
                for _k, _val in pairs(v) do
                    if type(_k) == "string" and _val == true then
                        _set[_k] = true
                    elseif type(_val) == "string" then
                        _set[_val] = true
                    end
                end
            end
            AutoSellState.List = _set
        end
        chopTab:CreateDropdown(_d)
        local _t = {}
        _t.Name = "Auto Sell Fruit"
        _t.Desc = "On: sells backpack fruits matching List Mutation"
        _t.Default = false
        _t.Flag = "CT2AutoSellFruit"
        _t.Callback = function(v)
            AutoSellState.Enabled = v == true
            if AutoSellState.Enabled then
                startAutoSellLoop()
            end
        end
        chopTab:CreateToggle(_t)
        local _xt2 = chopTab
        local _okTab, _tabRes = pcall(function()
            return Window:CreateTab({ Name = "Extra", Desc = "ESP, claim, world, server", Icon = "sparkles" })
        end)
        if _okTab and _tabRes then
            _xt2 = _tabRes
        end
        local _mutOpts = {}
        for _, _v in ipairs(mutationNames) do
            _mutOpts[#_mutOpts + 1] = _v
        end
        if #_mutOpts == 0 then
            _mutOpts = { "Normal" }
        end
        local _alertDefault = _mutOpts[#_mutOpts]
        for _, _v in ipairs(_mutOpts) do
            if _v == "Rainbow" then
                _alertDefault = "Rainbow"
            end
        end
        EspState.AlertMutation = _alertDefault
        _xt2:CreateSection("ESP")
        _xt2:CreateToggle({
            Name = "Tree ESP",
            Default = false,
            Flag = "CT2EspTrees",
            Callback = function(v)
                EspState.Trees = v == true
            end
        })
        _xt2:CreateToggle({
            Name = "Fruit ESP",
            Default = false,
            Flag = "CT2EspFruits",
            Callback = function(v)
                EspState.Fruits = v == true
            end
        })
        _xt2:CreateDropdown({
            Name = "Show",
            Options = { "Name", "XP", "Distance" },
            Default = { "Name", "XP", "Distance" },
            Multi = true,
            Flag = "CT2EspShow",
            Callback = function(v)
                local set = {}
                if type(v) == "table" then
                    for k, val in pairs(v) do
                        if type(k) == "string" and val == true then
                            set[k] = true
                        elseif type(val) == "string" then
                            set[val] = true
                        end
                    end
                end
                EspState.Show = set
            end
        })
        _xt2:CreateDropdown({
            Name = "Min Mutation",
            Options = _mutOpts,
            Default = "Normal",
            Flag = "CT2EspMutation",
            Callback = function(v)
                EspState.MinMutation = tostring(v or "Normal")
            end
        })
        _xt2:CreateSlider({
            Name = "Limit",
            Min = 5,
            Max = 40,
            Step = 1,
            Default = 15,
            Flag = "CT2EspLimit",
            Callback = function(v)
                EspState.Limit = math.clamp(math.floor(tonumber(v) or 15), 5, 40)
            end
        })
        _xt2:CreateToggle({
            Name = "Hatch Timers",
            Default = false,
            Flag = "CT2EspHatch",
            Callback = function(v)
                EspState.Hatch = v == true
            end
        })
        _xt2:CreateToggle({
            Name = "Player ESP",
            Default = false,
            Flag = "CT2EspPlayers",
            Callback = function(v)
                EspState.Players = v == true
            end
        })
        _xt2:CreateToggle({
            Name = "Target Line",
            Default = false,
            Flag = "CT2EspTargetLine",
            Callback = function(v)
                EspState.TargetLine = v == true
            end
        })
        _xt2:CreateSection("Alerts")
        _xt2:CreateToggle({
            Name = "Rare Fruit Alert",
            Default = false,
            Flag = "CT2AlertFruit",
            Callback = function(v)
                EspState.Alert = v == true
            end
        })
        _xt2:CreateDropdown({
            Name = "Alert Min Mutation",
            Options = _mutOpts,
            Default = _alertDefault,
            Flag = "CT2AlertMutation",
            Callback = function(v)
                EspState.AlertMutation = tostring(v or _alertDefault)
            end
        })
        _xt2:CreateSection("World")
        _xt2:CreateToggle({
            Name = "Low Graphics",
            Default = settingValue("LowGraphics", false),
            Flag = "CT2LowGraphics",
            Callback = function(v)
                setGameSetting("LowGraphics", false, v == true)
            end
        })
        _xt2:CreateToggle({
            Name = "Hide Other Pets",
            Default = settingValue("HideOthersPets", false),
            Flag = "CT2HidePets",
            Callback = function(v)
                setGameSetting("HideOthersPets", false, v == true)
            end
        })
        _xt2:CreateToggle({
            Name = "Small Pets",
            Default = settingValue("SmallPets", false),
            Flag = "CT2SmallPets",
            Callback = function(v)
                setGameSetting("SmallPets", false, v == true)
            end
        })
        _xt2:CreateToggle({
            Name = "Hide Mutation Effects",
            Default = settingValue("MutationEffects", true),
            Flag = "CT2HideMutations",
            Callback = function(v)
                setGameSetting("MutationEffects", true, v == true)
            end
        })
        _xt2:CreateToggle({
            Name = "Full Bright",
            Default = false,
            Flag = "CT2FullBright",
            Callback = function(v)
                pcall(setFullBright, v == true)
            end
        })
        _xt2:CreateToggle({
            Name = "No Effects",
            Default = false,
            Flag = "CT2NoEffects",
            Callback = function(v)
                pcall(setNoEffects, v == true)
            end
        })
        _xt2:CreateSlider({
            Name = "Max Zoom",
            Min = 50,
            Max = 1000,
            Step = 10,
            Default = math.clamp(LocalPlayer and LocalPlayer.CameraMaxZoomDistance or 128, 50, 1000),
            Flag = "CT2MaxZoom",
            Callback = function(v)
                if LocalPlayer then
                    LocalPlayer.CameraMaxZoomDistance = math.clamp(tonumber(v) or 128, 50, 1000)
                end
            end
        })
        _xt2:CreateToggle({
            Name = "Black Screen",
            Default = false,
            Flag = "CT2BlackScreen",
            Callback = function(v)
                pcall(function()
                    game:GetService("RunService"):Set3dRenderingEnabled(v ~= true)
                end)
            end
        })
        _xt2:CreateSlider({
            Name = "FPS Limit",
            Desc = "0 = off",
            Min = 0,
            Max = 240,
            Step = 5,
            Default = 0,
            Flag = "CT2FpsLimit",
            Callback = function(v)
                local n = math.floor(tonumber(v) or 0)
                if setfpscap and (n > 0 or WorldState.Capped) then
                    WorldState.Capped = n > 0
                    pcall(setfpscap, n > 0 and math.max(n, 10) or 240)
                end
            end
        })
        _xt2:CreateSection("Rewards")
        local _rewardOpts = {
            "Quests",
            "Index",
            "Daily Gift",
            "Free Gift",
            "Offline Cash",
            "Garden Fruit",
            "Moon Egg",
            "Holiday Gifts",
            "Holiday Wheel",
            "Snowman"
        }
        for _, _v in ipairs(_rewardOpts) do
            ClaimState.Kinds[_v] = true
        end
        _xt2:CreateToggle({
            Name = "Auto Claim",
            Desc = "Garden, Moon and Snowman only run while AutoChop is off",
            Default = false,
            Flag = "CT2AutoClaim",
            Callback = function(v)
                ClaimState.Enabled = v == true
            end
        })
        _xt2:CreateDropdown({
            Name = "Rewards",
            Options = _rewardOpts,
            Default = _rewardOpts,
            Multi = true,
            Flag = "CT2ClaimKinds",
            Callback = function(v)
                local set = {}
                if type(v) == "table" then
                    for k, val in pairs(v) do
                        if type(k) == "string" and val == true then
                            set[k] = true
                        elseif type(val) == "string" then
                            set[val] = true
                        end
                    end
                end
                ClaimState.Kinds = set
            end
        })
        _xt2:CreateLabel({
            Name = "Claimed",
            UpdateRate = 2,
            Update = function()
                local ready = 0
                for _, q in pairs(attrJson("Quests")) do
                    if type(q) == "table" and q.done == true then
                        ready = ready + 1
                    end
                end
                return ExtraState.Claimed .. " claimed | " .. ready .. " quests ready | " .. formatNum(LocalPlayer and LocalPlayer:GetAttribute("HolidaySpins") or 0) .. " spins"
            end
        })
        _xt2:CreateToggle({
            Name = "Auto Codes",
            Default = false,
            Flag = "CT2AutoCodes",
            Callback = function(v)
                ClaimState.Codes = v == true
            end
        })
        _xt2:CreateSection("Equip")
        _xt2:CreateButton({
            Name = "Equip Now",
            Callback = function()
                local remotes = eggRemotes()
                local remote = remotes and remotes:FindFirstChild("EquipBestPets")
                if remote then
                    pcall(function()
                        remote:FireServer()
                    end)
                end
            end
        })
        _xt2:CreateToggle({
            Name = "Best Axe",
            Default = false,
            Flag = "CT2WearAxe",
            Callback = function(v)
                EquipState.Axe = v == true
            end
        })
        _xt2:CreateToggle({
            Name = "Best Trail",
            Default = false,
            Flag = "CT2WearTrail",
            Callback = function(v)
                EquipState.Trail = v == true
            end
        })
        _xt2:CreateToggle({
            Name = "Best Mount",
            Default = false,
            Flag = "CT2WearMount",
            Callback = function(v)
                EquipState.Mount = v == true
            end
        })
        _xt2:CreateToggle({
            Name = "Auto Axe",
            Desc = "Buy next axe with Time Points",
            Default = false,
            Flag = "CT2BuyAxe",
            Callback = function(v)
                EquipState.BuyAxe = v == true
            end
        })
        _xt2:CreateToggle({
            Name = "Auto Garden",
            Desc = "Unlock or upgrade garden with Time Points",
            Default = false,
            Flag = "CT2BuyGarden",
            Callback = function(v)
                EquipState.BuyGarden = v == true
            end
        })
        _xt2:CreateSection("Go To")
        local _placeOpts = { "Base", "Farm", "Sell Shop", "Training" }
        for _, _v in ipairs(zoneNames()) do
            _placeOpts[#_placeOpts + 1] = _v
        end
        _xt2:CreateDropdown({
            Name = "Place",
            Options = _placeOpts,
            Default = "Base",
            Flag = "CT2GoPlace",
            Callback = function(v)
                GoState.Place = tostring(v or "Base")
            end
        })
        _xt2:CreateButton({
            Name = "Go",
            Callback = function()
                goToPlace()
            end
        })
        _xt2:CreateButton({
            Name = "Stop Go",
            Callback = function()
                GoState.Token = GoState.Token + 1
            end
        })
        _xt2:CreateSection("Server")
        _xt2:CreateDropdown({
            Name = "Hop Pick",
            Options = { "Random", "Smallest" },
            Default = "Random",
            Flag = "CT2HopPick",
            Callback = function(v)
                HopState.Pick = tostring(v or "Random")
            end
        })
        _xt2:CreateButton({
            Name = "Hop Now",
            Callback = function()
                hopNow()
            end
        })
        _xt2:CreateButton({
            Name = "Copy Job ID",
            Callback = function()
                if setclipboard then
                    pcall(setclipboard, game.JobId)
                    extraNotify("Server", "Job ID copied")
                end
            end
        })
        _xt2:CreateLabel({
            Name = "Server Info",
            UpdateRate = 2,
            Update = function()
                return #Players:GetPlayers() .. " players | " .. string.sub(tostring(game.JobId), 1, 8)
            end
        })
        _xt2:CreateSection("Info")
        _xt2:CreateLabel({
            Name = "Player Info",
            UpdateRate = 2,
            Update = function()
                return extraCashText()
            end
        })
        _xt2:CreateLabel({
            Name = "In Pen",
            UpdateRate = 2,
            Update = function()
                return extraPenText()
            end
        })
        _xt2:CreateLabel({
            Name = "Next Upgrades",
            UpdateRate = 2,
            Update = function()
                return extraNextUpgradeText()
            end
        })
    end
    addTaskToggle(trainingTab, "train", "AutoTrain", "Stands at your training log on the plot")
    local trainModeOptions = {
        Name = "Train mode",
        Desc = "When nothing to chop = trains between trips. Always = stays at the log and only leaves (with AutoChop on) for a wanted mutation"
    }
    trainModeOptions.Options = { "When nothing to chop", "Always" }
    trainModeOptions.Default = "When nothing to chop"
    trainModeOptions.Flag = "CT2TrainMode"
    trainModeOptions.Callback = function(value)
        state.trainMode = firstValue(value)
    end
    trainingTab:CreateDropdown(trainModeOptions)
    trainingTab:CreateToggle({
        Name = "Stop training for mutations",
        Desc = "Leaves the log as soon as a wanted mutated tree stands or a wanted fruit lies on the ground (Wanted mutations list, or any mutation)",
        Default = true,
        Flag = "CT2LeaveTrain",
        Callback = function(value)
            state.leaveTrain = value
        end
    })
    trainingTab:CreateToggle({
        Name = "Auto tap training boosts",
        Desc = "Taps the free boost buttons that pop up while training (x2, red x5...). Paid Robux pops are never touched",
        Default = false,
        Flag = "CT2TrainPops",
        Callback = function(value)
            state.trainPops = value
        end
    })
    addTaskToggle(feedingTab, "feed", "AutoFeed Eggs", "Mutated fruits go to an egg that lacks the mutation (never twice), plain fruits to the highest egg. A mutated fruit with no taker waits in the bag")
    feedingTab:CreateSlider({
        Name = "Feed every",
        Desc = "With AutoChop on, goes home to feed once this many fruits are in the bag (a mutation an egg lacks is fed at once)",
        Min = 1,
        Max = 50,
        Step = 1,
        Default = cfg.feedBatch,
        Suffix = "fruits",
        Flag = "CT2FeedBatch",
        Callback = function(value)
            local feedBatch
            feedBatch = tonumber(value) or cfg.feedBatch
            state.feedBatch = feedBatch
        end
    })
    local penOptions = {}
    local incubatorCount = GameConfig.IncubatorPrices and #GameConfig.IncubatorPrices or 4
    for penIndex = 1, math.max(4, incubatorCount) do
        penOptions[#penOptions + 1] = "Pen " .. penIndex
    end
    addMultiDropdown(feedingTab, "Egg to feed", "Which pens get fed. Empty = all of them", "CT2FeedPens", "feedPens", penOptions, function(value)
        local list
        list = {}
        for item in pairs(value) do
            list[tonumber(string.match(item, "%d+"))] = true
        end
        return list
    end)
    local maxMutOptions = {
        Name = "Max mutation per egg",
        Desc = "An egg with this many mutations gets no more mutated fruit (the game allows 15)"
    }
    maxMutOptions.Options = numberOptions(1, cfg.eggMaxMutations)
    maxMutOptions.Default = tostring(cfg.eggMaxMutations)
    maxMutOptions.Flag = "CT2MaxMut"
    maxMutOptions.Callback = function(value)
        local eggMaxMutations
        eggMaxMutations = tonumber(firstValue(value)) or cfg.eggMaxMutations
        state.maxMut = eggMaxMutations
    end
    feedingTab:CreateDropdown(maxMutOptions)
    addTaskToggle(feedingTab, "upPen", "AutoUpgrade pen", "Buys the next pen upgrade when you can pay (works from anywhere)")
    feedingTab:CreateSection("Plant a Fruit")
    addTaskToggle(feedingTab, "plant", "AutoPlant a Fruit", "Plants your best plain fruit in the garden pot. Every 5 minutes the pot can ADD a mutation (they pile up, never twice the same). The fruit is taken back by the rules below")
    local plantCountOptions = {
        Name = "Take at X mutations",
        Desc = "The fruit stays in the pot until it has this many mutations (1 = take at the first one)"
    }
    plantCountOptions.Options = numberOptions(1, cfg.eggMaxMutations)
    plantCountOptions.Default = "1"
    plantCountOptions.Flag = "CT2PlantCount"
    plantCountOptions.Callback = function(value)
        local plantCountValue
        plantCountValue = tonumber(firstValue(value)) or 1
        state.plantCount = plantCountValue
    end
    feedingTab:CreateDropdown(plantCountOptions)
    addMultiDropdown(feedingTab, "Or take early on", "Optional: also take the fruit as soon as it gets one of these, even before X. Giant uses the % below", "CT2PlantMut", "plantMut", mutationOptions)
    feedingTab:CreateInput({
        Name = "Giant %",
        Desc = "Minimum size to take back when Giant is picked (100 to 1000)",
        Default = "100",
        Numeric = true,
        Flag = "CT2GiantPct",
        Callback = function(value)
            local giantPctValue
            giantPctValue = tonumber(value) or 100
            state.giantPct = giantPctValue
        end
    })
    addTaskToggle(eggsTab, "take", "AutoTake eggs", "Takes an incubator egg to the pen. The rules below add up: any one of them is enough, and a finished egg is always taken")
    local takeMutOptions = { Name = "If there is X mutation", Desc = "Takes the egg once it has at least this many mutations" }
    takeMutOptions.Options = numberOptions(1, cfg.eggMaxMutations, "Off")
    takeMutOptions.Default = "Off"
    takeMutOptions.Flag = "CT2TakeMut"
    takeMutOptions.Callback = function(value)
        local takeMutValue
        takeMutValue = tonumber(firstValue(value)) or 0
        state.takeMut = takeMutValue
    end
    eggsTab:CreateDropdown(takeMutOptions)
    local takeLevelCallback = function(value)
        local takeLevelValue
        takeLevelValue = tonumber(value) or 0
        state.takeLevel = takeLevelValue
    end
    eggsTab:CreateInput({
        Name = "Level to take",
        Desc = "Takes the egg once it reaches this level (1 to " .. #GameConfig.Eggs .. "). 0 = off",
        Default = "0",
        Numeric = true,
        Flag = "CT2TakeLevel",
        Callback = takeLevelCallback
    })
    eggsTab:CreateSection("Info Eggs")
    for penIndex = 1, #penOptions do
        local penSlot = penIndex
        eggsTab:CreateLabel({
            Name = "Pen " .. penIndex,
            Update = function()
                return penStatusText(penSlot)
            end,
            UpdateRate = 2
        })
    end
    eggsTab:CreateSection("Pen")
    addTaskToggle(eggsTab, "place", "Auto Place Eggs", "Puts the eggs from your bag in the pen")
    addTaskToggle(eggsTab, "hatch", "Auto Hatch", "Hatches pen eggs when their timer ends")
    addTaskToggle(eggsTab, "equipBest", "Equip Best Pets", "Fills the pen with your best pets")
    addTaskToggle(eggsTab, "sell", "Auto Sell", "Sells bag pets up to Max Rarity in Auto Sell section, Keep Mutated / Giant / Best")
    addMultiDropdown(eggsTab, "Rarities to sell (old, unused)", nil, "CT2SellTiers", "sellTiers", table.clone(GameConfig.Tiers))
    addTaskToggle(shopTab, "trail", "AutoBuy best trail", "Buys the best trail you can pay and wears it (works from anywhere)")
    addTaskToggle(shopTab, "buyMount", "AutoBuy Mount", "Checks the shop (3 mounts, new set every 5 minutes) and buys what the two lists allow. Both empty = only a mount better than yours")
    local mountOptions = {}
    for _, mount in ipairs(MountsConfig.List) do
        if mount.Price then
            mountOptions[#mountOptions + 1] = mount.Key
        end
    end
    addMultiDropdown(shopTab, "Mount to buy", "Buys these as soon as they are in the shop", "CT2MountPick", "mountPick", mountOptions)
    addMultiDropdown(shopTab, "Rarity to buy", "Buys any mount of these rarities when it shows up", "CT2MountRarity", "mountRarity", { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret", "Supreme", "Celestial" })
    addTaskToggle(shopTab, "autoMount", "AutoMount", "Equips your best mount each time you get a better one")
    do
        shopTab:CreateSection("Training")
        shopTab:CreateToggle({
            Name = "Auto Upgrade Training",
            Desc = "Fire TrainUpgrade every 1s",
            Default = false,
            Flag = "CT2AutoUpgradeTraining",
            Callback = function(v)
                TrainUpgradeState.Enabled = v == true
                if TrainUpgradeState.Enabled then
                    startTrainUpgradeLoop()
                end
            end
        })
    end
    settingsTab:CreateToggle({
        Name = "Stop on rollback",
        Desc = "Turns everything off if the server snaps you back",
        Default = true,
        Flag = "CT2Safety",
        Callback = function(value)
            state.safety = value
        end
    })
    settingsTab:CreateToggle({
        Name = "Use travel buttons",
        Desc = "Takes the game's own Trees / Base travel instead of walking the long way",
        Default = true,
        Flag = "CT2Travel",
        Callback = function(value)
            state.useTravel = value
        end
    })
    antiAfk = false
    local antiAfkGeneration = 0
    settingsTab:CreateToggle({
        Name = "Anti-AFK",
        Default = true,
        Flag = "CT2AntiAfk",
        Callback = function(value)
            local myGeneration
            antiAfk = value
            antiAfkGeneration = antiAfkGeneration + 1
            myGeneration = antiAfkGeneration
            if not value then
                return
            end
            task.spawn(function()
                while antiAfk and myGeneration == antiAfkGeneration and not state.stop do
                    pcall(function()
                        local mouseX
                        mouseX = math.random(10, 300)
                        VirtualInputManager:SendMouseMoveEvent(mouseX, math.random(10, 300), game)
                    end)
                    task.wait(60)
                end
            end)
        end
    })
    stopAll = function()
        local flags
        for _, item in ipairs(toggleFlags) do
            state[item.field] = false
            flags = Lib.Flags and Lib.Flags[item.flag]
            if flags then
                pcall(function()
                    flags:Set(false, true)
                end)
            end
        end
        state.token = state.token + 1
        state.status = "Idle"
        stopMoving()
    end
    settingsTab:CreateButton({ Name = "Stop everything", Icon = "octagon-x", Callback = stopAll })
    settingsTab:CreateKeybind({
        Name = "Menu key",
        Default = "RightControl",
        Flag = "CT2MenuKey",
        OnChanged = function(value)
            pcall(function()
                Window:SetKeybind(value)
            end)
        end
    })
    settingsTab:CreateConfigManager({ Name = "Configs" })
    connections = {}
    connections[1] = LocalPlayer.Idled:Connect(function()
        if antiAfk then
            pcall(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new())
            end)
        end
    end)
    lastPosition = nil
    lastMovedByServer = nil
    movedByServerAt = 0
    connections[2] = RunService.Heartbeat:Connect(function()
        local character, humanoid, root, movedByServer, pos, ok
        local startedAt
        character, humanoid, root = getCharacterParts()
        if not root then
            lastPosition = nil
            return
        end
        movedByServer = character:GetAttribute("MovedByServer")
        if movedByServer ~= lastMovedByServer then
            lastMovedByServer = movedByServer
            movedByServerAt = os.clock()
        end
        pos = root.Position
        ok = lastPosition and state.safety and anyTaskEnabled() and 1.5 < os.clock() - movedByServerAt
        if ok then
            startedAt = os.clock()
            ok = busyUntil < startedAt and not ResetTeleport.Active and ResetTeleport.Until < startedAt
        end
        if ok then
            ok = 25 < distanceXZ(pos, lastPosition)
        end
        if ok then
            stopAll()
            warn("[Sphinx] DETECTED")
            pcall(function()
                if SphinxDetectedDisconnecting then
                    return
                end
                SphinxDetectedDisconnecting = true
                task.spawn(function()
                    for i = 3, 1, -1 do
                        pcall(function()
                            Lib:Notify({ Title = "DETECTED", Content = "Disconnecting in " .. i, Duration = 1 })
                        end)
                        task.wait(1)
                    end
                    pcall(function()
                        LocalPlayer:Kick("DETECTED")
                    end)
                end)
            end)
        end
        lastPosition = pos
    end)
    if Remotes:FindFirstChild("TrainPop") then
        trainPopConnection = Remotes.TrainPop.OnClientEvent:Connect(function(action, popId, _unused, _extra)
            local popDelaySeconds
            if action ~= "Show" or _extra ~= nil or popId == nil or not state.trainPops then
                return
            else
                popDelaySeconds = cfg.popDelay[1] + math.random() * (cfg.popDelay[2] - cfg.popDelay[1])
                task.delay(popDelaySeconds, function()
                    if state.stop or not state.trainPops then
                        return
                    else
                        Remotes.TrainPop:FireServer(popId)
                        state.pops = state.pops + 1
                        return
                    end
                end)
                return
            end
        end)
        connections[4] = trainPopConnection
    end
    do
        local raw = nil
        if readfile then
            local ok, result = pcall(readfile, "SphinxChopEgg_State.json")
            if ok then
                raw = result
            end
        end
        if type(raw) == "string" and #raw > 2 then
            local ok, data = pcall(function()
                return game:GetService("HttpService"):JSONDecode(raw)
            end)
            if ok and type(data) == "table" and os.time() - (tonumber(data.t) or 0) < 600 then
                if writefile then
                    pcall(writefile, "SphinxChopEgg_State.json", "")
                end
                local flags = Lib and Lib.Flags
                local function setFlag(name, value)
                    local flag = flags and flags[name]
                    if flag and flag.Set then
                        pcall(flag.Set, flag, value)
                    end
                end
                if data.zone then
                    setFlag("CT2Zone", data.zone)
                end
                if data.maxChop then
                    setFlag("CT2MaxChop", data.maxChop)
                end
                setFlag("CT2ChopMut", data.wanted or {})
                local wantedSet = {}
                for _, name in ipairs(data.wanted or {}) do
                    wantedSet[name] = true
                end
                state.chopMut = wantedSet
                setFlag("CT2Priority1", data.priority1 and data.priority1 ~= "" and data.priority1 or "None")
                setFlag("CT2Priority2", data.priority2 and data.priority2 ~= "" and data.priority2 or "None")
                setFlag("CT2Priority3", data.priority3 and data.priority3 ~= "" and data.priority3 or "None")
                state.priority1 = data.priority1 or ""
                state.priority2 = data.priority2 or ""
                state.priority3 = data.priority3 or ""
                state.priorityExtra = type(data.priorityExtra) == "table" and data.priorityExtra or {}
                for _pi, _pv in ipairs(state.priorityExtra) do
                    setFlag("CT2Priority" .. _pi + 3, _pv ~= "" and _pv or "None")
                end
                setFlag("CT2MinGiantPct", tostring(data.minGiantPct or 0))
                state.minGiantPct = tonumber(data.minGiantPct) or 0
                setFlag("CT2UnderZone", data.underZone == true)
                setFlag("CT2TakeAbove", data.takeAbove == true)
                setFlag("CT2PreferAbove", data.preferAbove == true)
                setFlag("CT2GetFruitMutation", data.getFruitMutation == true)
                setFlag("CT2MutationOnly", data.mutationOnly == true)
                state.mutationOnly = data.mutationOnly == true
                setFlag("CT2HopNoWanted", data.hopNoWanted == true)
                state.hopNoWanted = data.hopNoWanted == true
                setFlag("CT2HopTimeout", tostring(data.hopTimeout or 20))
                state.hopTimeout = math.clamp(tonumber(data.hopTimeout) or 20, 0, 600)
                setFlag("CT2AutoSellMutation", data.autoSellMutations or {})
                local autoSellSet = {}
                for _, name in ipairs(data.autoSellMutations or {}) do
                    autoSellSet[name] = true
                end
                AutoSellState.List = autoSellSet
                setFlag("CT2AutoSellFruit", data.autoSellFruit == true)
                AutoSellState.Enabled = data.autoSellFruit == true
                if AutoSellState.Enabled then
                    startAutoSellLoop()
                end
                setFlag("CT2Hover", data.hover ~= false)
                if data.timeRejoin then
                    setFlag("CT2TimeRejoin", tostring(data.timeRejoin))
                end
                ServerState.TimeRejoin = tostring(data.timeRejoin or ServerState.TimeRejoin)
                setFlag("CT2RejoinAfter", data.rejoinAfter == true)
                ServerState.RejoinAfter = data.rejoinAfter == true
                if ServerState.RejoinAfter then
                    local seconds = parseRejoinTime(ServerState.TimeRejoin)
                    ServerState.Deadline = seconds and os.clock() + seconds or nil
                end
                if data.chop then
                    setFlag("CT2Chop", true)
                    if not state.chop then
                        state.chop = true
                        pcall(startMainLoop)
                    end
                end
                if data.choc then
                    setFlag("CT2Choc", true)
                    if not state.choc then
                        state.choc = true
                        pcall(startMainLoop)
                    end
                end
                if data.gift then
                    setFlag("CT2Gift", true)
                    if not state.gift then
                        state.gift = true
                        pcall(startMainLoop)
                    end
                end
                if data.train then
                    setFlag("CT2Train", true)
                    if not state.train then
                        state.train = true
                        pcall(startMainLoop)
                    end
                end
            end
        end
    end
    connections[3] = LocalPlayer.CharacterAdded:Connect(function()
        state.token = state.token + (ResetTeleport.Active and 0 or 1)
    end)
    env.Sphinx_ChopEgg = {
        state = state,
        flags = Lib.Flags,
        unload = function()
            stopAll()
            state.stop = true
            antiAfk = false
            for key, connection in pairs(connections) do
                connection:Disconnect()
            end
            setNoclip(false)
            pcall(function()
                Window:Destroy()
            end)
            env.Sphinx_ChopEgg = nil
        end
    }
    startMainLoop()
end

pcall(function()
    local g = getgenv()
    local oldKey = "AK" .. "kiwi_ChopEgg"
    if g and g[oldKey] and g[oldKey].unload then
        g[oldKey].unload()
    end
end)
sphinxCore(nil)
