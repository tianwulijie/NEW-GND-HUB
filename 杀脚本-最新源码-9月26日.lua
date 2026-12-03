local LoaderEnvironment = (type(getgenv) == "function" and getgenv()) or _G
local LoaderGuard = LoaderEnvironment.__KRGuard

local function GuardLoader(stage)
    if LoaderEnvironment.__KRLoaderBlocked == true then
        error("loader_stopped", 0)
    end
    if type(LoaderGuard) == "function" then
        LoaderGuard(stage)
    end
end

local function GuardedHttpGet(url)
    GuardLoader("main_http_before")
    local body = game:HttpGet(url)
    GuardLoader("main_http_after")
    return body
end

local function GuardedRequest(options)
    GuardLoader("main_request_before")
    local requestFunction =
        (type(syn) == "table" and syn.request)
        or (type(fluxus) == "table" and fluxus.request)
        or (type(http) == "table" and http.request)
        or request
        or http_request

    if type(requestFunction) ~= "function" then
        error("request_unavailable", 0)
    end

    local response = requestFunction(options)
    GuardLoader("main_request_after")
    return response
end

local function GuardedCompile(source)
    if type(source) ~= "string" or source == "" then
        error("remote_source_invalid", 0)
    end

    GuardLoader("main_compile_before")
    local chunk = loadstring(source)
    source = nil
    GuardLoader("main_compile_after")

    if type(chunk) ~= "function" then
        error("remote_compile_failed", 0)
    end
    return chunk
end

local function LoadRemote(url)
    local body = GuardedHttpGet(url)
    local chunk = GuardedCompile(body)
    body = nil
    GuardLoader("main_execute_before")
    local result = chunk()
    GuardLoader("main_execute_after")
    return result
end

local function LoadRemoteRequest(options)
    local response = GuardedRequest(options)
    local body = type(response) == "table" and (response.Body or response.body) or nil
    local chunk = GuardedCompile(body)
    body = nil
    GuardLoader("main_execute_before")
    local result = chunk()
    GuardLoader("main_execute_after")
    return result
end

local success, library = pcall(function()
    return LoadRemote("https://www.kr520.top/Kill_Hub/UI.lua")
end)

if not success then
    print("欢迎使用")  
    return
end

local function readWhitelistState()
    local environment = nil

    if type(getgenv) == "function" then
        local ok, result = pcall(getgenv)
        if ok and type(result) == "table" then
            environment = result
        end
    end

    local environmentAllowed = environment ~= nil and (
        rawget(environment, "isWhitelisted") == true
        or rawget(environment, "IsWhitelisted") == true
    )

    local globalAllowed = type(_G) == "table" and (
        rawget(_G, "isWhitelisted") == true
        or rawget(_G, "IsWhitelisted") == true
    )

    return environmentAllowed or globalAllowed
end

local isAuth = readWhitelistState()
local isLocked = not isAuth
local lockTitle = "未解锁"

local protectedControls = {
    Button = true,
    Toggle = true,
    Slider = true,
    Dropdown = true,
    Textbox = true,
    Input = true,
    Colorpicker = true,
    ColorPicker = true,
    Keybind = true,
    MultiDropdown = true,
}

local freeControls = {
    ["浏览器"] = true,
    ["重新加入服务器"] = true,
    ["加入延迟低的服务器"] = true,
    ["加入新手服务器"] = true,
    ["自杀"] = true,
    ["布娃娃模式"] = true,
    ["翻译过的Dex"] = true,
    ["低画质脚本"] = true,
    ["显示侧边栏"] = true,
    ["速度提升"] = true,
    ["计时器位置"] = true,
    ["显示聊天"] = true,
    ["显示被隐藏的信息"] = true,
    ["路径点名称"] = true,
    ["保存位置"] = true,
    ["传送到该点"] = true,
    ["删除该点"] = true,
    ["亮度数值"] = true,
    ["无阴影"] = true,
    ["除雾"] = true,
    ["总开关"] = true,
    ["启用可视化修改"] = true,
    ["材质"] = true,
    ["碰撞箱颜色"] = true,
    ["碰撞箱颜色 (命中)"] = true,
    ["碰撞箱透明度"] = true,
    ["碰撞箱透明度 (命中)"] = true,
    ["自动停止冲刺"] = true,
    ["无冲刺过渡"] = true,
    ["启用发电机透视"] = true,
    ["显示进度 %"] = true,
    ["显示距离"] = true,
    ["过滤假发电机"] = true,
    ["透视颜色"] = true,
    ["启用物品透视"] = true,
    ["物品透视颜色"] = true,
    ["发电机助手"] = true,
    ["选择发电机"] = true,
    ["传送到发电机"] = true,
    ["调试射线"] = true,
    ["显示碰撞箱"] = true,
    ["碰撞箱缩放"] = true,
    ["碰撞箱Z偏移"] = true,
    ["碰撞箱持续时间"] = true,
    ["Sk8控制"] = true,
    ["自动移除1×4弹窗"] = true,
    ["访客666 - 空中控制"] = true,
    ["(可视化)狂暴速度范围"] = true,
    ["(可视化)404错误范围"] = true,
    ["动画整合包"] = true,
    ["皮肤包"] = true,
}

local premiumSections = {
    ["幸存者透视"] = true,
    ["杀手透视"] = true,
    ["物品互动"] = true,
    ["机会"] = true,
    ["碰撞箱设置"] = true,
    ["自瞄"] = true,
    ["有蚊子！"] = true,
    ["杀死全部人"] = true,
    ["吸力"] = true,
    ["权限设置"] = true,
    ["修改系统"] = true,
}

local protectedContainers = {
    Tab = true,
    Section = true,
}

local proxyCache = setmetatable({}, { __mode = "k" })
local protectInterface

local function copyConfig(config)
    local result = {}
    for key, value in pairs(config) do
        result[key] = value
    end
    return result
end

local function createLockedConfig(config)
    if type(config) ~= "table" then
        return config
    end

    local originalName = config.Name
    if config.FreeAccess == true
        or (type(originalName) == "string" and freeControls[originalName] == true)
    then
        return config
    end

    local lockedConfig = copyConfig(config)
    lockedConfig.Locked = true
    lockedConfig.LockedTitle = lockTitle

    return lockedConfig
end

local function createSectionConfig(config)
    if type(config) ~= "table" then
        return config
    end

    local sectionName = config.Name or config.Title
    if type(sectionName) ~= "string" or premiumSections[sectionName] ~= true then
        return config
    end

    local lockedConfig = copyConfig(config)
    lockedConfig.Locked = true
    lockedConfig.TextLocked = lockTitle
    return lockedConfig
end

protectInterface = function(target)
    if not isLocked or type(target) ~= "table" then
        return target
    end

    if proxyCache[target] then
        return proxyCache[target]
    end

    local proxy = {}
    proxyCache[target] = proxy

    return setmetatable(proxy, {
        __index = function(_, key)
            local value = target[key]

            if type(value) == "function" then
                if protectedControls[key] then
                    return function(_, config, ...)
                        return value(target, createLockedConfig(config), ...)
                    end
                end

                if key == "Section" then
                    return function(_, config, ...)
                        return protectInterface(value(target, createSectionConfig(config), ...))
                    end
                end

                if protectedContainers[key] then
                    return function(_, ...)
                        return protectInterface(value(target, ...))
                    end
                end

                return function(_, ...)
                    return value(target, ...)
                end
            end

            if type(value) == "table" then
                return protectInterface(value)
            end

            return value
        end,
        __newindex = function(_, key, value)
            target[key] = value
        end,
    })
end

local RawWindow = library:CreateWindow({
    Name = "殺脚本┃被遗弃",
    SubName = "猎物终将会被屈服",
    Keybind = Enum.KeyCode.RightShift,
    Logo = 93541172717831,
    Theme = "Dark"
})

local Window = protectInterface(RawWindow)

Window.CurrentConfig = "None"

Window:TabDivider()

Window:CreateHomeTab({
    Name = "仪表盘",
    Logo = "84830962019412",
    DiscordInvite = "",
      SupportedExecutors = { "Delta", "Synapse X", "Krnl", "Codex", "Arceus X" },
      UnsupportedExecutors = { "Roblox Studio" },
      Segments = {
          Details = { Text = "你的信息", Icon = "no" },
          Script = { Text = "更新日志", Icon = "no" },
      },
    Changelog = {
        {
            Title = "殺脚本 - 9月20日",
            Description = "ESP重写",
        },
        {
            Title = "殺脚本重做版",
            Description = "重写一部分功能",
        },
    },
})

local AuthTab = RawWindow:Tab("授权测试", "84830962019412")

local AuthSection = AuthTab:Section({
    Name = "版本与授权",
    SubName = isAuth and "高级版授权有效，全部功能已解锁" or "免费版可正常使用，核心功能需购买高级授权",
    Logo = "84830962019412",
    Collapsible = true,
    Collapsed = false,
})

AuthSection:Divider({
    Name = isAuth and "当前版本：高级版" or "当前版本：免费版",
})

AuthSection:Divider({
    Name = isAuth and "高级功能已全部开放" or "遮罩显示未解锁的功能需要高级授权",
})

local AuthTestButton
AuthTestButton = AuthSection:Button({
    Name = "高级功能测试",
    Locked = not isAuth,
    LockedTitle = lockTitle,
    Callback = function()
        if AuthTestButton then
            AuthTestButton.UpdateText("高级功能测试：已通过")
        end
    end,
})

local FengYu = Window:Tab("开发者", "84830962019412")

local Feng = FengYu:Section({
    Name = "开发者卡片",
    Logo = "84830962019412",
    Collapsible = true,
    Collapsed = true,
})

Feng:Social({
    Name = "殺脚本创始人",
    SubName = "单殺",
    SmlName = "你好，你很好吗",
    Logo = "rbxassetid://10418960920"
})

Feng:Social({
    Name = "殺脚本现作者",
    SubName = "风御 X",
    SmlName = "yoU Too sLoW WANT To TRy AGAIN?",
    copy = "1926190957",
    Cbn = "复制QQ号",
    Logo = "rbxassetid://114277328620293"
})

Feng:Social({
    Name = "落叶脚本中心作者",
    SubName = "kr X",
    SmlName = "这是干什么的",
    copy = "1826649340",
    Cbn = "复制QQ号",
    Logo = "rbxassetid://89985745713907"
})

Feng:Divider({ Name = "殺脚本代理列表" })

Feng:Social({
    Name = "董事会(代理)",
    SubName = "闪烁猫(被遗弃代肝)",
    SmlName = "天下无双",
    copy = "96130761",
    Cbn = "复制快手号",
    Logo = "rbxassetid://70743990637031"
})

Window:TabDivider()

local FengYu = Window:Tab("服务器", "132419977785712")

local Feng = FengYu:Section({
    Name = "服务器列表",
    SubName = "选择你需要的服务器",
    Logo = "84830962019412",
    Collapsible = true,
    Collapsed = true,
})

Feng:Button({
    Name = "浏览器",
    Callback = function()
        local TeleportService = game:GetService("TeleportService")
        local HttpService = game:GetService("HttpService")
        local Players = game:GetService("Players")

        local serverBrowserGui = Instance.new("ScreenGui")
        serverBrowserGui.Name = "ServerBrowserGui"
        serverBrowserGui.Parent = game.CoreGui

        local mainFrame = Instance.new("Frame")
        mainFrame.Name = "MainFrame"
        mainFrame.Size = UDim2.new(0, 400, 0, 300)
        mainFrame.Position = UDim2.new(0.5, -200, 0.5, -150)
        mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
        mainFrame.BorderSizePixel = 0
        mainFrame.Active = true
        mainFrame.Draggable = true
        mainFrame.Parent = serverBrowserGui

        local titleBar = Instance.new("Frame")
        titleBar.Name = "TitleBar"
        titleBar.Size = UDim2.new(1, 0, 0, 30)
        titleBar.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
        titleBar.BorderSizePixel = 0
        titleBar.Parent = mainFrame

        local titleText = Instance.new("TextLabel")
        titleText.Name = "TitleText"
        titleText.Size = UDim2.new(1, -30, 1, 0)
        titleText.Position = UDim2.new(0, 10, 0, 0)
        titleText.BackgroundTransparency = 1
        titleText.Text = "服务器浏览器"
        titleText.TextColor3 = Color3.fromRGB(255, 255, 255)
        titleText.TextSize = 16
        titleText.Font = Enum.Font.SourceSansBold
        titleText.TextXAlignment = Enum.TextXAlignment.Left
        titleText.Parent = titleBar

        local closeButton = Instance.new("TextButton")
        closeButton.Name = "CloseButton"
        closeButton.Size = UDim2.new(0, 20, 0, 20)
        closeButton.Position = UDim2.new(1, -25, 0, 5)
        closeButton.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
        closeButton.Text = "X"
        closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
        closeButton.Font = Enum.Font.SourceSansBold
        closeButton.TextSize = 14
        closeButton.Parent = titleBar

        local serverList = Instance.new("ScrollingFrame")
        serverList.Name = "ServerList"
        serverList.Size = UDim2.new(1, -20, 1, -80)
        serverList.Position = UDim2.new(0, 10, 0, 40)
        serverList.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
        serverList.BorderSizePixel = 0
        serverList.ScrollBarThickness = 6
        serverList.CanvasSize = UDim2.new(0, 0, 0, 0)
        serverList.Parent = mainFrame

        local refreshButton = Instance.new("TextButton")
        refreshButton.Name = "RefreshButton"
        refreshButton.Size = UDim2.new(0, 100, 0, 30)
        refreshButton.Position = UDim2.new(0, 10, 1, -35)
        refreshButton.BackgroundColor3 = Color3.fromRGB(50, 120, 200)
        refreshButton.Text = "刷新"
        refreshButton.TextColor3 = Color3.fromRGB(255, 255, 255)
        refreshButton.Font = Enum.Font.SourceSansBold
        refreshButton.TextSize = 14
        refreshButton.Parent = mainFrame

        local statusLabel = Instance.new("TextLabel")
        statusLabel.Name = "StatusLabel"
        statusLabel.Size = UDim2.new(0, 280, 0, 30)
        statusLabel.Position = UDim2.new(0, 120, 1, -35)
        statusLabel.BackgroundTransparency = 1
        statusLabel.Text = "准备就绪"
        statusLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
        statusLabel.TextSize = 14
        statusLabel.Font = Enum.Font.SourceSans
        statusLabel.TextXAlignment = Enum.TextXAlignment.Left
        statusLabel.Parent = mainFrame

        local UIListLayout = Instance.new("UIListLayout")
        UIListLayout.Parent = serverList
        UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
        UIListLayout.Padding = UDim.new(0, 5)

        local function createServerButton(serverInfo, index)
            local serverButton = Instance.new("Frame")
            serverButton.Name = "ServerButton_" .. index
            serverButton.Size = UDim2.new(1, -10, 0, 50)
            serverButton.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
            serverButton.BorderSizePixel = 0

            local playerCount = Instance.new("TextLabel")
            playerCount.Name = "PlayerCount"
            playerCount.Size = UDim2.new(0, 80, 1, 0)
            playerCount.BackgroundTransparency = 1
            playerCount.Text = serverInfo.playing .. "/" .. serverInfo.maxPlayers
            playerCount.TextColor3 = Color3.fromRGB(255, 255, 255)
            playerCount.TextSize = 14
            playerCount.Font = Enum.Font.SourceSans
            playerCount.Parent = serverButton

            local pingLabel = Instance.new("TextLabel")
            pingLabel.Name = "PingLabel"
            pingLabel.Size = UDim2.new(0, 80, 0, 20)
            pingLabel.Position = UDim2.new(0, 90, 0, 5)
            pingLabel.BackgroundTransparency = 1
            pingLabel.Text = "延迟: " .. (serverInfo.ping or "N/A")
            pingLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
            pingLabel.TextSize = 12
            pingLabel.Font = Enum.Font.SourceSans
            pingLabel.TextXAlignment = Enum.TextXAlignment.Left
            pingLabel.Parent = serverButton

            local idLabel = Instance.new("TextLabel")
            idLabel.Name = "IdLabel"
            idLabel.Size = UDim2.new(0, 200, 0, 20)
            idLabel.Position = UDim2.new(0, 90, 0, 25)
            idLabel.BackgroundTransparency = 1
            idLabel.Text = "ID: " .. serverInfo.id
            idLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
            idLabel.TextSize = 12
            idLabel.Font = Enum.Font.SourceSans
            idLabel.TextXAlignment = Enum.TextXAlignment.Left
            idLabel.Parent = serverButton

            local joinButton = Instance.new("TextButton")
            joinButton.Name = "JoinButton"
            joinButton.Size = UDim2.new(0, 60, 0, 25)
            joinButton.Position = UDim2.new(1, -70, 0.5, -12.5)
            joinButton.BackgroundColor3 = Color3.fromRGB(70, 150, 70)
            joinButton.Text = "加入"
            joinButton.TextColor3 = Color3.fromRGB(255, 255, 255)
            joinButton.Font = Enum.Font.SourceSansBold
            joinButton.TextSize = 14
            joinButton.Parent = serverButton

            joinButton.MouseButton1Click:Connect(function()
                statusLabel.Text = "正在加入服务器..."
                TeleportService:TeleportToPlaceInstance(game.PlaceId, serverInfo.id)
            end)

            return serverButton
        end

        local function fetchServers()
            statusLabel.Text = "正在获取服务器..."
            for _, child in pairs(serverList:GetChildren()) do
                if child:IsA("Frame") then child:Destroy() end
            end

            local success, result = pcall(function()
                return HttpService:JSONDecode(GuardedHttpGet(
                    "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"
                ))
            end)

            if success and result and result.data then
                for i, server in ipairs(result.data) do
                    local btn = createServerButton({
                        id = server.id,
                        playing = server.playing,
                        maxPlayers = server.maxPlayers,
                        ping = server.ping
                    }, i)
                    btn.Parent = serverList
                end
                serverList.CanvasSize = UDim2.new(0, 0, 0, UIListLayout.AbsoluteContentSize.Y + 10)
                statusLabel.Text = "找到 " .. #result.data .. " 个服务器"
            else
                statusLabel.Text = "获取服务器失败"
            end
        end

        refreshButton.MouseButton1Click:Connect(fetchServers)
        closeButton.MouseButton1Click:Connect(function()
            serverBrowserGui:Destroy()
        end)
        fetchServers()
    end
})

Feng:Button({
    Name = "重新加入服务器",
    Callback = function()
        pcall(function()
            game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, game.JobId, game.Players.LocalPlayer)
        end)
    end
})

Feng:Button({
    Name = "加入延迟低的服务器",
    Callback = function()
        local function findRandomServer()
            local success, data = pcall(function()
                return game:GetService("HttpService"):JSONDecode(
                    GuardedHttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100")
                )
            end)
            if success and data and data.data then
                local available = {}
                for _, srv in ipairs(data.data) do
                    if srv.playing < srv.maxPlayers and srv.id ~= game.JobId then
                        table.insert(available, srv)
                    end
                end
                if #available > 0 then
                    local chosen = available[math.random(1, #available)]
                    return chosen.id
                end
            end
            return nil
        end
        local serverId = findRandomServer()
        if serverId then
            pcall(function()
                game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, serverId, game.Players.LocalPlayer)
            end)
        end
    end
})

Feng:Button({
    Name = "加入新手服务器",
    Callback = function()
        local function findSmallerServer()
            local success, data = pcall(function()
                return game:GetService("HttpService"):JSONDecode(
                    GuardedHttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100")
                )
            end)
            if success and data and data.data then
                table.sort(data.data, function(a, b) return a.playing < b.playing end)
                local currentPlayers = #game.Players:GetPlayers()
                for _, srv in ipairs(data.data) do
                    if srv.playing < currentPlayers and srv.id ~= game.JobId and srv.playing > 0 then
                        return srv.id
                    end
                end
                for _, srv in ipairs(data.data) do
                    if srv.id ~= game.JobId and srv.playing > 0 then
                        return srv.id
                    end
                end
            end
            return nil
        end
        local serverId = findSmallerServer()
        if serverId then
            pcall(function()
                game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, serverId, game.Players.LocalPlayer)
            end)
        end
    end
})

local FengYu = Window:Tab("通用区", "73542239032835")

local Feng = FengYu:Section({
    Name = "主要列表",
    SubName = "本地修改阶段",
    Logo = "73542239032835",
    Collapsible = true,
    Collapsed = true,
})

do
    local localPlayer = game:GetService("Players").LocalPlayer

Feng:Button({
    Name = "自杀",
    Callback = function()
        local char = localPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then 
            hum.Health = 0 
        end
    end
})
end

do
    local localPlayer = game:GetService("Players").LocalPlayer
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local UserInputService = game:GetService("UserInputService")

    local Ragdolls = require(
        ReplicatedStorage:WaitForChild("Modules")
            :WaitForChild("Rendering")
            :WaitForChild("Ragdolls")
    )

    local function RagdollEnable()
        local char = localPlayer.Character
        local hum = char and char:FindFirstChild("Humanoid")
        if not hum then return end
        hum.PlatformStand = true
        Ragdolls.EnableRagdoll(char)
    end

    local function RagdollDisable()
        local char = localPlayer.Character
        local hum = char and char:FindFirstChild("Humanoid")
        if not hum then return end
        hum.PlatformStand = false
        Ragdolls.DisableRagdoll(char)
    end

    localPlayer.CharacterAdded:Connect(function()
        RagdollDisable()
    end)

Feng:Toggle({
    Name = "布娃娃模式",
    Value = false,
    Callback = function(state)
        if state then
            RagdollEnable()
        else
            RagdollDisable()
        end
    end
})
end

Feng:Button({
    Name = "翻译过的Dex",
    Callback = function()
        LoadRemote("https://gitee.com/cmbhbh/cmbh/raw/master/Bex.lua")
    end
})

Feng:Button({
    Name = "低画质脚本",
    Callback = function()
        LoadRemote(
        "https://raw.githubusercontent.com/vexroxd/My-Script-/main/roblox%20fps%20unlocker%20script.lua"
        )
    end
})

Feng:Button({
    Name = "无敌",
    Callback = function()
        LoadRemoteRequest({
    Url = "https://www.kr520.top/xksoamcow.lua"
})
    end
})

do
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local Players = game:GetService("Players")
    local LP = Players.LocalPlayer

    local InvisEnabled = false
    local OriginalSerialize = nil
    local HookedSerialize = nil

    local ok, CharRepl = pcall(function()
        return require(
            ReplicatedStorage:WaitForChild("Systems")
                :WaitForChild("Player")
                :WaitForChild("Game")
                :WaitForChild("CharacterReplication")
        )
    end)

    if ok and CharRepl and CharRepl.Serialize then
        OriginalSerialize = CharRepl.Serialize
        HookedSerialize = hookfunction(OriginalSerialize, newcclosure(function(...)
            if not InvisEnabled then
                return HookedSerialize(...)
            end
            local args = { ... }
            if typeof(args[1]) ~= "CFrame" then
                return HookedSerialize(...)
            end
            if typeof(args[2]) ~= "Vector3" then
                return HookedSerialize(...)
            end
            return HookedSerialize(args[1], args[2] + Vector3.new(0, 5000, 0))
        end))
    end

Feng:Toggle({
    Name = "隐身",
    Value = false,
    Callback = function(value)
        InvisEnabled = value
        if HookedSerialize and not value and OriginalSerialize then
            restorefunction(OriginalSerialize)
            HookedSerialize = hookfunction(OriginalSerialize, newcclosure(function(...)
                if not InvisEnabled then
                    return HookedSerialize(...)
                end
                local args = { ... }
                if typeof(args[1]) ~= "CFrame" then
                    return HookedSerialize(...)
                end
                if typeof(args[2]) ~= "Vector3" then
                    return HookedSerialize(...)
                end
                return HookedSerialize(args[1], args[2] + Vector3.new(0, 5000, 0))
            end))
        end
    end
})
end


do
    local Players = game:GetService("Players")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local localPlayer = Players.LocalPlayer

    local sidebarVisibilityEnabled = false
    local sidebarHandler
    local playerInfo

    task.spawn(function()
        local ok, module = pcall(function()
            return require(
                ReplicatedStorage:WaitForChild("Systems")
                    :WaitForChild("Player")
                    :WaitForChild("UI")
                    :WaitForChild("SidebarHandler")
            )
        end)
        if ok then
            sidebarHandler = module
        end
    end)

    task.spawn(function()
        while localPlayer do
            local playerGui = localPlayer:FindFirstChild("PlayerGui")
            if playerGui then
                local tempUI = playerGui:FindFirstChild("TemporaryUI")
                if tempUI then
                    local info = tempUI:FindFirstChild("PlayerInfo")
                    if info then
                        playerInfo = info
                    end
                    if not tempUI:GetAttribute("CatsakenSidebarHook") then
                        tempUI:SetAttribute("CatsakenSidebarHook", true)
                        tempUI.ChildAdded:Connect(function(child)
                            if child.Name == "PlayerInfo" then
                                playerInfo = child
                            end
                        end)
                    end
                end
            end
            task.wait(0.5)
        end
    end)

    task.spawn(function()
        while task.wait() do
            if sidebarVisibilityEnabled and sidebarHandler then
                if sidebarHandler.MenusHidden then
                    if playerInfo then
                        playerInfo.Position = UDim2.new(0, 100, 1, -70)
                    end
                    pcall(function()
                        sidebarHandler:ToggleSidebarButtons(true)
                    end)
                end
            end
        end
    end)

Feng:Toggle({
    Name = "显示侧边栏",
    Value = false,
    Callback = function(value)
        sidebarVisibilityEnabled = value
        if not value then
            if playerInfo then
                playerInfo.Position = UDim2.new(0, 20, 1, -20)
            end
            if sidebarHandler then
                pcall(function()
                    sidebarHandler:ToggleSidebarButtons(false)
                end)
            end
        end
    end
})
end

do
    local antiBlindFreezeEnabled = false

    game:GetService("RunService").RenderStepped:Connect(function()
        if antiBlindFreezeEnabled then
            local Lighting = game:GetService("Lighting")
            for _, effect in pairs(Lighting:GetChildren()) do
                if effect:IsA("BlurEffect") or effect:IsA("ColorCorrectionEffect") or effect:IsA("BloomEffect") or effect:IsA("DepthOfFieldEffect") then
                    effect.Enabled = false
                end
            end
            local camera = workspace.CurrentCamera
            if camera then
                for _, effect in pairs(camera:GetChildren()) do
                    if effect:IsA("BlurEffect") or effect:IsA("ColorCorrectionEffect") or effect:IsA("BloomEffect") or effect:IsA("DepthOfFieldEffect") then
                        effect.Enabled = false
                    end
                end
            end
        end
    end)

    task.spawn(function()
        while task.wait() do
            if antiBlindFreezeEnabled then
                pcall(function()
                    local playersFolder = workspace:FindFirstChild("Players")
                    if playersFolder then
                        local killersFolder = playersFolder:FindFirstChild("Killers")
                        if killersFolder then
                            for _, killerModel in ipairs(killersFolder:GetChildren()) do
                                local speedMults = killerModel:FindFirstChild("SpeedMultipliers")
                                if speedMults then
                                    local stun = speedMults:FindFirstChild("Stunned")
                                    if stun then stun.Value = 1 end
                                end
                            end
                        end
                        local survivorsFolder = playersFolder:FindFirstChild("Survivors")
                        if survivorsFolder then
                            for _, survModel in ipairs(survivorsFolder:GetChildren()) do
                                local speedMults = survModel:FindFirstChild("SpeedMultipliers")
                                if speedMults then
                                    local stun = speedMults:FindFirstChild("Stunned")
                                    if stun then stun.Value = 1 end
                                end
                            end
                        end
                    end
                end)
            end
        end
    end)

Feng:Toggle({
    Name = "防眩晕",
    Value = false,
    Callback = function(value)
        antiBlindFreezeEnabled = value
    end
})
end

do
    local speedBoostEnabled = false
    local RunService = game:GetService("RunService")
    local Players = game:GetService("Players")
    local localPlayer = Players.LocalPlayer

Feng:Toggle({
    Name = "速度提升",
    Value = false,
    Callback = function(value)
        speedBoostEnabled = value
        if value then
            task.spawn(function()
                while speedBoostEnabled do
                    local char = localPlayer.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")
                    local hum = char and char:FindFirstChildOfClass("Humanoid")
                    if hrp and hum and hum.MoveDirection.Magnitude > 0 then
                        hrp:TranslateBy(hum.MoveDirection * 7 * RunService.RenderStepped:Wait())
                    else
                        RunService.RenderStepped:Wait()
                    end
                end
            end)
        end
    end
})
end

do
    local Players = game:GetService("Players")
    local localPlayer = Players.LocalPlayer

    local TimerPos = { side = "Middle" }

    local function applyTimerPos()
        local rt = localPlayer.PlayerGui:FindFirstChild("RoundTimer")
        local m = rt and rt:FindFirstChild("Main")
        if not m then return end
        local x = (TimerPos.side == "Middle") and 0.5 or 0.9
        m.Position = UDim2.new(x, 0, m.Position.Y.Scale, m.Position.Y.Offset)
    end

    applyTimerPos()
    localPlayer.CharacterAdded:Connect(function()
        task.wait(0.5)
        applyTimerPos()
    end)

Feng:Dropdown({
    Name = "计时器位置",
    Values = { "中间", "右侧" },
    Value = "中间",
    Callback = function(selected)
        TimerPos.side = (selected == "中间") and "Middle" or "Right"
        applyTimerPos()
    end
})
end

do
    local TextChatService = game:GetService("TextChatService")

    local function setChatVisible(v)
        local cfg = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
        if cfg then cfg.Enabled = v end
    end

Feng:Toggle({
    Name = "显示聊天",
    Value = false,
    Callback = function(value)
        setChatVisible(value)
    end
})
end

do
    local Players = game:GetService("Players")

    local Privacy = {
        enabled = false,
        originals = {},
        keys = { "HideKillerWins", "HidePlaytime", "HideSurvivorWins" },
        conn = nil,
    }

    local function getPrivacy(player)
        local pd = player:FindFirstChild("PlayerData")
        local st = pd and pd:FindFirstChild("Settings")
        return st and st:FindFirstChild("Privacy")
    end

    local function saveOriginals(player)
        local privacy = getPrivacy(player)
        if not privacy then return end
        Privacy.originals[player.UserId] = Privacy.originals[player.UserId] or {}
        for _, key in ipairs(Privacy.keys) do
            local v = privacy:FindFirstChild(key)
            if v then Privacy.originals[player.UserId][key] = v.Value end
        end
    end

    local function reveal(player)
        local privacy = getPrivacy(player)
        if not privacy then return end
        for _, key in ipairs(Privacy.keys) do
            local v = privacy:FindFirstChild(key)
            if v then v.Value = false end
        end
    end

    local function restore(player)
        local privacy = getPrivacy(player)
        local saved = Privacy.originals[player.UserId]
        if not privacy or not saved then return end
        for key, val in pairs(saved) do
            local v = privacy:FindFirstChild(key)
            if v then v.Value = val end
        end
    end

    local function applyAll(enable)
        for _, player in ipairs(Players:GetPlayers()) do
            if enable then
                saveOriginals(player)
                reveal(player)
            else
                restore(player)
            end
        end
    end

Feng:Toggle({
    Name = "显示被隐藏的信息",
    Value = false,
    Callback = function(value)
        Privacy.enabled = value
        applyAll(value)
        if value then
            if not Privacy.conn then
                Privacy.conn = Players.PlayerAdded:Connect(function(player)
                    task.wait(1)
                    if Privacy.enabled then
                        saveOriginals(player)
                        reveal(player)
                    end
                end)
            end
        else
            if Privacy.conn then
                Privacy.conn:Disconnect()
                Privacy.conn = nil
            end
        end
    end
})
end

do
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local UserInputService = game:GetService("UserInputService")
    local localPlayer = Players.LocalPlayer

    local Fly = {
        enabled = false,
        speed = 50,
        conn = nil,
        gyro = nil,
        vel = nil,
    }

    local function stopFly()
        if Fly.conn then Fly.conn:Disconnect() Fly.conn = nil end
        if Fly.gyro then Fly.gyro:Destroy() Fly.gyro = nil end
        if Fly.vel then Fly.vel:Destroy() Fly.vel = nil end

        local char = localPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then hum.AutoRotate = true end
    end

    local function startFly()
        local char = localPlayer.Character or localPlayer.CharacterAdded:Wait()
        local root = char:WaitForChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hum then return end

        hum.AutoRotate = false

        Fly.gyro = Instance.new("BodyGyro")
        Fly.gyro.P = 30000
        Fly.gyro.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
        Fly.gyro.CFrame = root.CFrame
        Fly.gyro.Parent = root

        Fly.vel = Instance.new("BodyVelocity")
        Fly.vel.MaxForce = Vector3.new(9e9, 9e9, 9e9)
        Fly.vel.Velocity = Vector3.zero
        Fly.vel.Parent = root

        Fly.conn = RunService.Heartbeat:Connect(function()
            local cam = workspace.CurrentCamera
            local look = cam.CFrame.LookVector
            local right = cam.CFrame.RightVector
            local move = hum.MoveDirection

            local forwardAmt = move:Dot(Vector3.new(look.X, 0, look.Z).Unit)
            local rightAmt = move:Dot(Vector3.new(right.X, 0, right.Z).Unit)

            local upAmt = 0
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then upAmt = 1 end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then upAmt = -1 end

            local velocity = look * forwardAmt + right * rightAmt + Vector3.new(0, upAmt, 0)
            if velocity.Magnitude > 1 then velocity = velocity.Unit end

            Fly.vel.Velocity = velocity * Fly.speed
            Fly.gyro.CFrame = CFrame.lookAt(root.Position, root.Position + look, cam.CFrame.UpVector)
        end)
    end

Feng:Toggle({
    Name = "飞行",
    Value = false,
    Callback = function(value)
        Fly.enabled = value
        if value then 
            startFly() 
        else 
            stopFly() 
        end
    end
})

Feng:Slider({
    Name = "飞行速度",
    Value = { 
        Min = 5, 
        Max = 150, 
        Default = 50 
    },
    Callback = function(value)
        Fly.speed = value
    end
})
end

local Feng = FengYu:Section({
    Name = "保存点",
    SubName = "标记位置并传送",
    Logo = "84830962019412",
    Collapsible = true,
    Collapsed = true,
})

do
    local HttpService = game:GetService("HttpService")
    local LocalPlayer = game:GetService("Players").LocalPlayer

    local FOLDER_NAME    = Window.RootFolder or "DoomsenseForsaken"
    local WAYPOINTS_FILE = FOLDER_NAME .. "/Waypoints.json"

    pcall(function()
        if isfolder and makefolder and not isfolder(FOLDER_NAME) then
            makefolder(FOLDER_NAME)
        end
    end)

    local Waypoints       = {}
    local wpDropdownObj   = nil
    local WP_Name_Value   = ""
    local WP_Selected_Val = nil

    local function GetRoot(char)
        if not char or typeof(char) ~= "Instance" then return nil end
        return char:FindFirstChild("HumanoidRootPart")
            or char:FindFirstChild("Torso")
            or char:FindFirstChild("UpperTorso")
            or char.PrimaryPart
    end

    local function SaveWaypoints()
        pcall(function()
            local data = {}
            for name, cf in pairs(Waypoints) do
                data[name] = { cf:GetComponents() }
            end
            writefile(WAYPOINTS_FILE, HttpService:JSONEncode(data))
        end)
    end

    local function LoadWaypoints()
        pcall(function()
            if isfile and isfile(WAYPOINTS_FILE) then
                local data = HttpService:JSONDecode(readfile(WAYPOINTS_FILE))
                if data then
                    for name, comps in pairs(data) do
                        if type(comps) == "table" and #comps == 12 then
                            Waypoints[name] = CFrame.new(unpack(comps))
                        end
                    end
                end
            end
        end)
    end

    LoadWaypoints()

    local function GetWaypointsList()
        local list = {}
        for name, _ in pairs(Waypoints) do
            table.insert(list, name)
        end
        table.sort(list)
        if #list == 0 then
            table.insert(list, "")
        end
        return list
    end

    local function RefreshWPList()
        if wpDropdownObj then
            pcall(function()
                wpDropdownObj.Refresh(GetWaypointsList())
            end)
        end
    end

Feng:Textbox({
    Name = "路径点名称",
    Placeholder = "输入路径点名称",
    Callback = function(val)
        WP_Name_Value = tostring(val or "")
    end
})

wpDropdownObj = Feng:Dropdown({
    Name = "已保存路径点",
    Options = GetWaypointsList(),
    Callback = function(val)
        WP_Selected_Val = val
    end
})

Feng:Button({
    Name = "保存位置",
    Callback = function()
        local name = tostring(WP_Name_Value or "")
        if name == "" then return end
        local root = GetRoot(LocalPlayer.Character)
        if root then
            Waypoints[name] = root.CFrame
            SaveWaypoints()
            RefreshWPList()
            WP_Selected_Val = name
        end
    end
})

Feng:Button({
    Name = "传送到该点",
    Callback = function()
        local name = WP_Selected_Val
        if not name or name == "" or not Waypoints[name] then return end
        local root = GetRoot(LocalPlayer.Character)
        if root then
            root.CFrame = Waypoints[name]
        end
    end
})

Feng:Button({
    Name = "删除该点",
    Callback = function()
        local name = WP_Selected_Val
        if not name or name == "" or not Waypoints[name] then return end
        Waypoints[name] = nil
        SaveWaypoints()
        WP_Selected_Val = nil
        RefreshWPList()
    end
})

    RefreshWPList()
end

local Feng = FengYu:Section({
    Name = "场景设置",
    SubName = "地图上的视觉效果",
    Logo = "100851815815313",
    Collapsible = true,
    Collapsed = true,
})

do
    local _env = {
        Brightness = 0,
        GlobalShadows = false,
        NoFog = false,
        Fullbright = false
    }

    if not game.Lighting:GetAttribute("FogStart") then
        game.Lighting:SetAttribute("FogStart", game.Lighting.FogStart)
    end
    if not game.Lighting:GetAttribute("FogEnd") then
        game.Lighting:SetAttribute("FogEnd", game.Lighting.FogEnd)
    end

    local originalFogDensity = nil
    local fog = game.Lighting:FindFirstChildOfClass("Atmosphere")
    if fog and not fog:GetAttribute("Density") then
        fog:SetAttribute("Density", fog.Density)
        originalFogDensity = fog.Density
    end

    local lightingConnection = nil

    local function updateLighting()
        game.Lighting.FogStart = _env.NoFog and 0 or game.Lighting:GetAttribute("FogStart")
        game.Lighting.FogEnd = _env.NoFog and math.huge or game.Lighting:GetAttribute("FogEnd")

        local fog = game.Lighting:FindFirstChildOfClass("Atmosphere")
        if fog then
            if not fog:GetAttribute("Density") then
                fog:SetAttribute("Density", fog.Density)
            end
            fog.Density = _env.NoFog and 0 or fog:GetAttribute("Density")
        end

        if _env.Fullbright then
            game.Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
            game.Lighting.Brightness = _env.Brightness or 0
            game.Lighting.GlobalShadows = not _env.GlobalShadows
        else
            game.Lighting.OutdoorAmbient = Color3.fromRGB(55, 55, 55)
            game.Lighting.Brightness = 0
            game.Lighting.GlobalShadows = true
        end
    end

    local function toggleLightingLoop(enabled)
        if enabled then
            if lightingConnection then
                lightingConnection:Disconnect()
            end
            lightingConnection = game:GetService("RunService").RenderStepped:Connect(updateLighting)
        else
            if lightingConnection then
                lightingConnection:Disconnect()
                lightingConnection = nil
            end
            game.Lighting.OutdoorAmbient = Color3.fromRGB(55, 55, 55)
            game.Lighting.Brightness = 0
            game.Lighting.GlobalShadows = true
            game.Lighting.FogStart = game.Lighting:GetAttribute("FogStart") or 0
            game.Lighting.FogEnd = game.Lighting:GetAttribute("FogEnd") or math.huge
            if fog then
                fog.Density = fog:GetAttribute("Density") or originalFogDensity
            end
        end
    end

Feng:Slider({
    Name = "亮度数值",
    Value = { 
        Min = 0, 
        Max = 3, 
        Default = 0 
    },
    Callback = function(value)
        _env.Brightness = value
    end
})

Feng:Toggle({
    Name = "无阴影",
    Value = false,
    Callback = function(state)
        _env.GlobalShadows = state
    end
})

Feng:Toggle({
    Name = "除雾",
    Value = false,
    Callback = function(state)
        _env.NoFog = state
    end
})

Feng:Toggle({
    Name = "总开关",
    Value = false,
    Callback = function(state)
        _env.Fullbright = state
        toggleLightingLoop(state)
    end
})
end

local FengYu = Window:Tab("渲染", "74798041009051")