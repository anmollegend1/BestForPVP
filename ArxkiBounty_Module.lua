-- ArxkiBounty Module v1.0
-- Standalone bounty hunting system for Blox Fruits
-- Usage: local Bounty = loadstring(game:HttpGet(URL))()
--        Bounty.Start(Config, NotifyFn)   Bounty.Stop()

-- ====================== SAFE BOOTSTRAP ======================
local _SAFE = {}
_SAFE.pcall          = pcall
_SAFE.type           = type
_SAFE.tostring       = tostring
_SAFE.tonumber       = tonumber
_SAFE.rawget         = rawget
_SAFE.rawset         = rawset
_SAFE.pairs          = pairs
_SAFE.ipairs         = ipairs
_SAFE.next           = next
_SAFE.select         = select
_SAFE.unpack         = unpack or table.unpack
_SAFE.error          = error
_SAFE.setmetatable   = setmetatable
_SAFE.getmetatable   = getmetatable
_SAFE.string_sub     = string.sub
_SAFE.string_byte    = string.byte
_SAFE.string_char    = string.char
_SAFE.string_format  = string.format
_SAFE.string_len     = string.len
_SAFE.string_find    = string.find
_SAFE.string_rep     = string.rep
_SAFE.string_lower   = string.lower
_SAFE.string_upper   = string.upper
_SAFE.string_gsub    = string.gsub
_SAFE.string_match   = string.match
_SAFE.string_gmatch  = string.gmatch
_SAFE.math_floor     = math.floor
_SAFE.math_random    = math.random
_SAFE.math_abs       = math.abs
_SAFE.math_max       = math.max
_SAFE.math_min       = math.min
_SAFE.math_huge      = math.huge
_SAFE.math_sqrt      = math.sqrt
_SAFE.os_time        = os.time
_SAFE.os_clock       = os.clock
_SAFE.table_insert   = table.insert
_SAFE.table_remove   = table.remove
_SAFE.table_concat   = table.concat
_SAFE.table_sort     = table.sort
_SAFE.table_find     = table.find
_SAFE.task_spawn     = task.spawn
_SAFE.task_wait      = task.wait
_SAFE.task_defer     = task.defer
_SAFE.task_delay     = task.delay
_SAFE.tick           = tick
_SAFE.pcall(function()
    _SAFE.getgenv = getgenv
    if getgenv then getgenv()._SAFE = _SAFE end
end)

-- ====================== DUPLICATE GUARD ======================
if _G.ArxkiBountyModuleLoaded then
    print("[ArxkiBounty] Already loaded — returning existing module")
    return _G.ArxkiBountyModuleRef
end
_G.ArxkiBountyModuleLoaded = true

-- ====================== SERVICES ======================
local Players             = game:GetService("Players")
local RunService          = game:GetService("RunService")
local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local TeleportService     = game:GetService("TeleportService")
local HttpService         = game:GetService("HttpService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local VirtualUser         = game:GetService("VirtualUser")
local Workspace           = workspace

local lp = Players.LocalPlayer

-- ====================== REMOTE CACHE ======================
local CommF_, CommE
_SAFE.pcall(function()
    local rem = ReplicatedStorage:WaitForChild("Remotes", 8)
    CommF_ = rem and rem:FindFirstChild("CommF_")
    CommE  = rem and rem:FindFirstChild("CommE")
end)

-- ====================== FRUIT CONFIGS ======================
local FruitConfigs = {
    ["T-Rex"] = {
        ToolName   = "T-Rex-T-Rex",
        RemoteName = "LeftClickRemote",
        Args       = function(d) return { Vector3.new(d.X, d.Y, d.Z), 3 } end,
    },
    ["Dragon"] = {
        ToolName   = "Dragon-Dragon",
        RemoteName = "LeftClickRemote",
        Args       = function(d) return { Vector3.new(d.X, d.Y, d.Z), 1 } end,
    },
    ["Kitsune"] = {
        ToolName   = "Kitsune-Kitsune",
        RemoteName = "LeftClickRemote",
        Args       = function(d) return { Vector3.new(d.X, d.Y, d.Z), 1 } end,
    },
    ["Empyrean"] = {
        ToolName   = "Empyrean (Kitsune)-Empyrean (Kitsune)",
        RemoteName = "LeftClickRemote",
        Args       = function(d) return { Vector3.new(d.X, d.Y, d.Z), 1 } end,
    },
    ["Pain"] = {
        ToolName   = "Pain-Pain",
        RemoteName = "LeftClickRemote",
        Args       = function(d) return { Vector3.new(d.X, d.Y, d.Z), 1 } end,
    },
    ["Control"] = {
        ToolName   = "Control-Control",
        RemoteName = "LeftClickRemote",
        Args       = function(d) return { Vector3.new(d.X, d.Y, d.Z), 1 } end,
    },
}

-- ====================== STATE ======================
local BountyState = {
    Active              = false,
    SelectedPlayer      = nil,
    CurrentTarget       = nil,
    EliminatedPlayers   = {},
    PositionHistory     = {},
    InstaTpConnection   = nil,
    AntiSeatConn        = nil,
    AntiSeatConn2       = nil,
    BountyListenerConn  = nil,
    DeathConn           = nil,
    CharAddedConn       = nil,
    SessionKills        = 0,
    SessionBountyGained = 0,
    SessionHops         = 0,
    StartTime           = 0,
    InitialBounty       = 0,
    TotalKills          = 0,
    KillFeed            = {},
    CycleIndex          = 1,
    IsEscaping          = false,
    CamShakePatched     = false,
    AbilityThreads      = {},
    AttackThread        = nil,
    TRexThread          = nil,
    CycleThread         = nil,
}

local Connections = {}

-- Config reference (set by Start())
local Cfg = nil
local Notify = function() end

-- ====================== DEFAULT CONFIG ======================
local DefaultConfig = {
    BountyFruit       = "T-Rex",
    BountyRegion      = "Auto",
    BountyFaction     = "Pirate",
    MinPlayerLevel    = 2300,
    InstaTP           = true,
    TargetPrediction  = true,
    PredictionTime    = 0.25,
    PredictionSamples = 5,
    AutoAttack        = true,
    AttackRange       = 100,
    AutoBuso          = true,
    AutoKen           = true,
    AutoV4            = false,
    AutoDragonRage    = true,
    AutoEscape        = true,
    EscapeHealth      = 5000,
    SafeHealth        = 9000,
    EscapeHeight      = 273861,
    AntiSeat          = true,
    ServerHop         = true,
    AutoReset         = true,
    DisableCamShake   = true,
    DebugPrints       = false,
}

local function GetCfg(key)
    if Cfg and Cfg[key] ~= nil then return Cfg[key] end
    return DefaultConfig[key]
end

-- ====================== HELPERS ======================
local function safe(obj, name)
    return obj and obj:FindFirstChild(name)
end

local function GetChar()   return lp.Character end
local function GetHRP()    return safe(GetChar(), "HumanoidRootPart") end
local function GetHum()    return safe(GetChar(), "Humanoid") end
local function IsAlive()   local h = GetHum(); return h and h.Health > 0 end
local function GetBackpack() return lp.Backpack end

local function DebugLog(msg)
    if GetCfg("DebugPrints") then
        print("[ArxkiBounty] " .. tostring(msg))
    end
end

-- ====================== GAME DATA ======================
local function GetPlayerLevel(player)
    local ok, level = _SAFE.pcall(function()
        local data = player:FindFirstChild("Data")
        local lvl  = data and data:FindFirstChild("Level")
        return lvl and _SAFE.tonumber(lvl.Value) or 0
    end)
    return ok and level or 0
end

local function GetCurrentBounty()
    local ok, val = _SAFE.pcall(function()
        local ls = lp:FindFirstChild("leaderstats")
        local bv = ls and ls:FindFirstChild("Bounty/Honor")
        return bv and _SAFE.tonumber(bv.Value) or 0
    end)
    return ok and val or 0
end

local function IsInCombat()
    local ok, result = _SAFE.pcall(function()
        local pg = lp:FindFirstChild("PlayerGui")
        local mg = pg  and pg:FindFirstChild("Main")
        local bh = mg  and mg:FindFirstChild("BottomHUDList")
        local ic = bh  and bh:FindFirstChild("InCombat")
        if not ic or not ic.Visible then return false end
        local txt = ic:IsA("TextLabel") and ic.Text or ""
        return _SAFE.string_find(txt, "risk") ~= nil
    end)
    return ok and result or false
end

local function IsPlayerInSafeZone(player)
    local ok, result = _SAFE.pcall(function()
        if not player.Character then return false end
        local hrp = player.Character:FindFirstChild("HumanoidRootPart")
        if not hrp then return false end

        local inCombat = player.Character:GetAttribute("InCombat")
        if inCombat == "0" or inCombat == "1" then return false end

        local wo = Workspace:FindFirstChild("_WorldOrigin")
        local sz = wo and wo:FindFirstChild("SafeZones")
        if not sz then return false end

        for _, zone in _SAFE.ipairs(sz:GetChildren()) do
            local mesh = zone:FindFirstChild("Mesh")
            if mesh and mesh:IsA("SpecialMesh") then
                local radius = (zone.Size.X * mesh.Scale.X) / 2
                if (zone.Position - hrp.Position).Magnitude <= radius then
                    return true
                end
            end
        end
        return false
    end)
    return ok and result or false
end

local function IsPlayerValid(player)
    if player == lp then return false end
    local ok, result = _SAFE.pcall(function()
        if lp.Team and lp.Team.Name == "Marines" then
            if player.Team and player.Team == lp.Team then return false end
        end
        if not player.Character then return false end
        local hum = player.Character:FindFirstChild("Humanoid")
        if not hum or hum.Health <= 0 then return false end
        if player:GetAttribute("PvpDisabled")  == true then return false end
        if player:GetAttribute("IslandRaiding") == true then return false end
        if GetPlayerLevel(player) < GetCfg("MinPlayerLevel") then return false end
        if IsPlayerInSafeZone(player) then return false end
        return true
    end)
    return ok and result or false
end

local function GetAllValidPlayers()
    local t = {}
    for _, pl in _SAFE.ipairs(Players:GetPlayers()) do
        if IsPlayerValid(pl) then
            _SAFE.table_insert(t, pl)
        end
    end
    return t
end

local function WaitForCombatEnd(timeout)
    timeout = timeout or 30
    local startTime = _SAFE.tick()
    while IsInCombat() and (_SAFE.tick() - startTime) < timeout do
        _SAFE.task_wait(1)
    end
end

-- ====================== COMBAT UTILITIES ======================
local function PvpEnable()
    _SAFE.pcall(function()
        if CommF_ then CommF_:InvokeServer("EnablePvp") end
    end)
end

local function BusoKen()
    _SAFE.pcall(function()
        if CommE then CommE:FireServer("Ken", true) end
    end)
    _SAFE.pcall(function()
        local char = GetChar()
        if char and not char:FindFirstChild("HasBuso") then
            if CommF_ then CommF_:InvokeServer("Buso") end
        end
    end)
end

local function CheckDragonRage()
    if GetCfg("BountyFruit") ~= "Dragon" then return end
    _SAFE.pcall(function()
        local char = GetChar()
        if not char then return end
        if char:FindFirstChild("DragonHybrid") then return end
        local rage = char:FindFirstChild("Rage")
        if not rage or not rage:IsA("NumberValue") then return end
        if rage.Value > 50 and rage.Value < 60 then
            VirtualInputManager:SendKeyEvent(true,  Enum.KeyCode.V, false, game)
            _SAFE.task_wait(0.05)
            VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.V, false, game)
        end
    end)
end

local function CheckTRexTransform()
    if GetCfg("BountyFruit") ~= "T-Rex" then return end
    _SAFE.pcall(function()
        local char = GetChar()
        if not char then return end
        local rage = char:FindFirstChild("Rage")
        if not rage or not rage:IsA("NumberValue") then return end
        if rage.Value >= 100 then
            VirtualInputManager:SendKeyEvent(true,  Enum.KeyCode.Z, false, game)
            _SAFE.task_wait(0.05)
            VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Z, false, game)
        end
    end)
end

local function V4Activate()
    _SAFE.pcall(function()
        local bp = GetBackpack()
        if not bp then return end
        local aw = bp:WaitForChild("Awakening", 3)
        if not aw then return end
        local rf = aw:WaitForChild("RemoteFunction", 3)
        if not rf then return end
        rf:InvokeServer(true)
        VirtualInputManager:SendKeyEvent(true,  Enum.KeyCode.T, false, game)
        _SAFE.task_wait(0.05)
        VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.T, false, game)
    end)
end

local function AntiMover()
    _SAFE.pcall(function()
        local char = GetChar()
        if char and not char:FindFirstChild("AntiMover") then
            local f = Instance.new("Folder")
            f.Name   = "AntiMover"
            f.Parent = char
        end
    end)
end

-- ====================== EQUIP & ATTACK ======================
local function EquipFruit()
    local ok, result = _SAFE.pcall(function()
        local fruitName = GetCfg("BountyFruit")
        local cfg = FruitConfigs[fruitName]
        if not cfg then return false end
        local char = GetChar()
        if not char then return false end
        if char:FindFirstChild(cfg.ToolName) then return true end
        local bp   = GetBackpack()
        local tool = bp and bp:FindFirstChild(cfg.ToolName)
        if tool then
            local hum = GetHum()
            if hum then hum:EquipTool(tool) end
            _SAFE.task_wait(0.1)
            return char:FindFirstChild(cfg.ToolName) ~= nil
        end
        return false
    end)
    return ok and result or false
end

local function FruitAttackPlayer()
    _SAFE.pcall(function()
        local fruitName = GetCfg("BountyFruit")
        local cfg = FruitConfigs[fruitName]
        if not cfg then return end

        local char = GetChar()
        if not char then return end
        local myHRP = GetHRP()
        if not myHRP then return end

        -- Nexus hardcoded default direction
        local direction = Vector3.new(0, -0.9, 0.03)

        -- Compute live direction if target exists
        if BountyState.SelectedPlayer then
            local target = Players:FindFirstChild(BountyState.SelectedPlayer)
            if target and target.Character then
                local tHRP = target.Character:FindFirstChild("HumanoidRootPart")
                if tHRP then
                    local raw = (tHRP.Position - myHRP.Position)
                    if raw.Magnitude > 0.01 then
                        direction = raw.Unit
                    end
                end
            end
        end

        local tool = char:FindFirstChild(cfg.ToolName)
        if not tool then
            EquipFruit()
            _SAFE.task_wait(0.05)
            tool = char:FindFirstChild(cfg.ToolName)
            if not tool then return end
        end

        local remote = tool:FindFirstChild(cfg.RemoteName)
        if not remote then return end
        remote:FireServer(_SAFE.unpack(cfg.Args(direction)))
    end)
end

-- ====================== INSTA TELEPORT ======================
local function StartInstaTeleport()
    if BountyState.InstaTpConnection then
        BountyState.InstaTpConnection:Disconnect()
        BountyState.InstaTpConnection = nil
    end

    BountyState.InstaTpConnection = RunService.Stepped:Connect(function()
        if not BountyState.SelectedPlayer then return end
        if BountyState.IsEscaping then return end

        _SAFE.pcall(function()
            local char   = GetChar()
            local target = Players:FindFirstChild(BountyState.SelectedPlayer)

            if not char or not target or not target.Character then
                BountyState.PositionHistory[BountyState.SelectedPlayer or ""] = nil
                return
            end

            local hrp   = char:FindFirstChild("HumanoidRootPart")
            local tHRP  = target.Character:FindFirstChild("HumanoidRootPart")
            if not hrp or not tHRP then return end

            local name = BountyState.SelectedPlayer
            if not BountyState.PositionHistory[name] then
                BountyState.PositionHistory[name] = { positions = {}, timestamps = {} }
            end
            local hist = BountyState.PositionHistory[name]
            local now  = _SAFE.tick()

            _SAFE.table_insert(hist.positions,  tHRP.Position)
            _SAFE.table_insert(hist.timestamps, now)

            local maxSamples = GetCfg("PredictionSamples") or 5
            while #hist.positions > maxSamples do
                _SAFE.table_remove(hist.positions,  1)
                _SAFE.table_remove(hist.timestamps, 1)
            end

            local predictedPos = tHRP.Position
            if GetCfg("TargetPrediction") and #hist.positions >= 2 then
                local totalDisp = Vector3.zero
                local totalTime = 0
                for i = 2, #hist.positions do
                    local dt = hist.timestamps[i] - hist.timestamps[i-1]
                    if dt > 0 then
                        totalDisp = totalDisp + (hist.positions[i] - hist.positions[i-1])
                        totalTime = totalTime + dt
                    end
                end
                if totalTime > 0 then
                    local vel = totalDisp / totalTime
                    predictedPos = tHRP.Position + vel * GetCfg("PredictionTime")
                end
            end

            hrp.CFrame = CFrame.new(predictedPos) * CFrame.new(0, 1, 0)
        end)
    end)
end

local function StopInstaTeleport()
    if BountyState.InstaTpConnection then
        BountyState.InstaTpConnection:Disconnect()
        BountyState.InstaTpConnection = nil
    end
end

-- ====================== HEALTH ESCAPE ======================
local function IsHealthLow()
    local hum = GetHum()
    return hum and hum.Health <= GetCfg("EscapeHealth") or false
end

local function PerformHealthEscape()
    if BountyState.IsEscaping then return end
    BountyState.IsEscaping = true
    StopInstaTeleport()
    DebugLog("Health escape triggered")

    local escapeActive = true
    local escapeHeight = GetCfg("EscapeHeight") -- 273861

    _SAFE.task_spawn(function()
        while escapeActive do
            _SAFE.pcall(function()
                local hrp = GetHRP()
                if hrp then
                    local pos = hrp.Position
                    hrp.CFrame = CFrame.new(pos.X, pos.Y + escapeHeight, pos.Z)
                end
            end)
            _SAFE.task_wait(0.05)
        end
    end)

    while BountyState.Active do
        _SAFE.task_wait(0.5)
        local hum = GetHum()
        if hum and hum.Health >= GetCfg("SafeHealth") then break end
    end

    escapeActive          = false
    BountyState.IsEscaping = false
    _SAFE.task_wait(0.2)

    if BountyState.Active and GetCfg("InstaTP") then
        StartInstaTeleport()
    end
    DebugLog("Health escape complete — resuming")
end

-- ====================== ANTI-SEAT ======================
local function StartAntiSeat()
    if BountyState.AntiSeatConn  then BountyState.AntiSeatConn:Disconnect()  end
    if BountyState.AntiSeatConn2 then BountyState.AntiSeatConn2:Disconnect() end

    local char = GetChar()
    if not char then return end
    local hum = char:WaitForChild("Humanoid", 10)
    if not hum then return end

    BountyState.AntiSeatConn = RunService.Heartbeat:Connect(function()
        if hum and hum.Sit then
            hum.Sit = false
            _SAFE.pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
        end
    end)

    BountyState.AntiSeatConn2 = hum.StateChanged:Connect(function(_, new)
        if new == Enum.HumanoidStateType.Seated then
            hum.Sit = false
            _SAFE.pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
        end
    end)
end

local function StopAntiSeat()
    if BountyState.AntiSeatConn  then BountyState.AntiSeatConn:Disconnect();  BountyState.AntiSeatConn  = nil end
    if BountyState.AntiSeatConn2 then BountyState.AntiSeatConn2:Disconnect(); BountyState.AntiSeatConn2 = nil end
end

-- ====================== CAMERA SHAKE ======================
local function PatchCameraShaker()
    if BountyState.CamShakePatched then return end
    _SAFE.task_spawn(function()
        _SAFE.pcall(function()
            local util   = ReplicatedStorage:WaitForChild("Util", 15)
            local shaker = util:WaitForChild("CameraShaker", 15)
            local main   = shaker:WaitForChild("Main", 15)
            local CS     = require(main)
            if CS then
                local noop = function() end
                CS.StartShake         = noop
                CS.ShakeOnce          = noop
                CS.ShakeSustain       = noop
                CS.Shake              = noop
                CS.CameraShakeInstance = noop
                CS.Start              = noop
                BountyState.CamShakePatched = true
                DebugLog("CameraShaker patched")
            end
        end)
    end)
end

-- ====================== TEAM AUTO-SELECT ======================
local function AutoSelectTeam()
    _SAFE.task_spawn(function()
        _SAFE.pcall(function()
            local pg       = lp:WaitForChild("PlayerGui", 10)
            local mainGui  = pg:WaitForChild("Main (minimal)", 10)
            if not mainGui then return end

            local faction = GetCfg("BountyFaction") == "Marine" and "Marines" or "Pirates"
            local btn     = nil
            local attempt = 0

            repeat
                _SAFE.task_wait(0.5)
                attempt = attempt + 1
                _SAFE.pcall(function()
                    local ct = mainGui:FindFirstChild("ChooseTeam")
                    local co = ct  and ct:FindFirstChild("Container")
                    local fn = co  and co:FindFirstChild(faction)
                    local fr = fn  and fn:FindFirstChild("Frame")
                    btn      = fr  and fr:FindFirstChild("TextButton")
                end)
            until btn or attempt > 20

            if not btn then return end

            -- firesignal path
            _SAFE.pcall(function()
                if firesignal then
                    firesignal(btn.Activated)
                    firesignal(btn.MouseButton1Click)
                    firesignal(btn.MouseButton1Down)
                    firesignal(btn.MouseButton1Up)
                end
            end)

            -- getconnections path
            _SAFE.pcall(function()
                if getconnections then
                    for _, c in _SAFE.ipairs(getconnections(btn.Activated))      do c:Fire() end
                    for _, c in _SAFE.ipairs(getconnections(btn.MouseButton1Click)) do c:Fire() end
                end
            end)

            DebugLog("Team selected: " .. faction)
        end)
    end)
end

-- ====================== SERVER HOP ======================
local function ServerHop()
    if not GetCfg("ServerHop") then
        DebugLog("ServerHop disabled — skipping")
        return
    end

    _SAFE.pcall(function()
        if getgenv and getgenv().IsHopping then return end
        if getgenv then getgenv().IsHopping = true end
    end)

    BountyState.SessionHops = BountyState.SessionHops + 1
    Notify("Arxki Bounty", "Server hopping... (#" .. BountyState.SessionHops .. ")")
    DebugLog("Server hop #" .. BountyState.SessionHops .. " initiated")
    StopInstaTeleport()

    -- Combat escape loop
    local flag = Instance.new("BoolValue")
    flag.Name   = "ArxkiCombatEscape"
    flag.Parent = Workspace

    local escapeHeight = GetCfg("EscapeHeight")
    _SAFE.task_spawn(function()
        while flag.Parent do
            _SAFE.pcall(function()
                local hrp = GetHRP()
                if hrp then
                    local pos = hrp.Position
                    hrp.CFrame = CFrame.new(pos.X, pos.Y + escapeHeight, pos.Z)
                end
            end)
            _SAFE.task_wait(0.05)
        end
    end)

    WaitForCombatEnd(30)
    _SAFE.task_wait(3)
    _SAFE.pcall(function() flag:Destroy() end)

    local currentJobId = game.JobId
    local teleported   = false

    -- Strategy 1: ServerBrowser GUI
    _SAFE.pcall(function()
        local pg = lp:FindFirstChild("PlayerGui")
        if not pg or not pg:FindFirstChild("ServerBrowser") then return end

        pg.ServerBrowser.Enabled = true
        _SAFE.task_wait(0.1)

        local frame = pg.ServerBrowser:FindFirstChild("Frame")
        if not frame then return end

        local region = GetCfg("BountyRegion")
        if region and region ~= "Auto" then
            local filters = frame:FindFirstChild("Filters")
            local sr      = filters and filters:FindFirstChild("SearchRegion")
            local tb      = sr and sr:FindFirstChild("TextBox")
            if tb then
                tb.Text = region
                _SAFE.task_wait(3)
            end
        end

        local sf = frame:FindFirstChild("ScrollingFrame")
        if sf then
            sf.CanvasPosition = Vector2.new(0, _SAFE.math_random(100, 4000))
        end
        _SAFE.task_wait(0.1)

        local fk     = frame:FindFirstChild("FakeScroll")
        local inside = fk and fk:FindFirstChild("Inside")
        if not inside then return end

        for _, tmpl in _SAFE.ipairs(inside:GetChildren()) do
            if tmpl.Name == "Template" then
                local joinBtn = tmpl:FindFirstChild("Join")
                if joinBtn then
                    local job = _SAFE.tostring(joinBtn:GetAttribute("Job") or "")
                    if _SAFE.string_find(job, "-", 1, true) and job ~= currentJobId then
                        local ok = _SAFE.pcall(function()
                            TeleportService:TeleportToPlaceInstance(game.PlaceId, job)
                        end)
                        if not ok then
                            _SAFE.pcall(function() TeleportService:TeleportToServer(job) end)
                        end
                        teleported = true
                        _SAFE.task_wait(6)
                        break
                    end
                end
            end
        end
    end)

    -- Strategy 2: HttpService API fallback (3 retries)
    if not teleported then
        for attempt = 1, 3 do
            if teleported then break end
            _SAFE.pcall(function()
                local url = "https://games.roblox.com/v1/games/"
                    .. _SAFE.tostring(game.PlaceId)
                    .. "/servers/Public?sortOrder=Asc&limit=100"
                local raw = game:HttpGet(url)
                if not raw or raw == "" then return end

                local ok, data = _SAFE.pcall(function()
                    return HttpService:JSONDecode(raw)
                end)
                if not ok or not data or not data.data then return end

                for _, server in _SAFE.ipairs(data.data) do
                    local id = server.id
                    if id
                        and id ~= currentJobId
                        and type(server.playing)    == "number"
                        and type(server.maxPlayers) == "number"
                        and server.playing < server.maxPlayers then
                        _SAFE.task_wait(1)
                        local ok2 = _SAFE.pcall(function()
                            TeleportService:TeleportToPlaceInstance(game.PlaceId, id)
                        end)
                        if not ok2 then
                            _SAFE.pcall(function() TeleportService:TeleportToServer(id) end)
                        end
                        teleported = true
                        _SAFE.task_wait(6)
                        break
                    end
                end
            end)
            if not teleported and attempt < 3 then
                _SAFE.task_wait(5)
            end
        end
    end

    if not teleported then
        Notify("Arxki Bounty", "No eligible server found — retrying in 15s")
        DebugLog("Hop failed — retry in 15s")
        _SAFE.task_wait(15)
        _SAFE.task_spawn(ServerHop)
    end

    _SAFE.pcall(function()
        if getgenv then getgenv().IsHopping = false end
    end)
end

-- ====================== BOUNTY LISTENER ======================
local function StartBountyListener()
    if BountyState.BountyListenerConn then
        BountyState.BountyListenerConn:Disconnect()
        BountyState.BountyListenerConn = nil
    end

    _SAFE.pcall(function()
        local ls  = lp:WaitForChild("leaderstats", 5)
        if not ls then return end
        local bv  = ls:FindFirstChild("Bounty/Honor")
        if not bv then return end

        local lastKnown = _SAFE.tonumber(bv.Value) or 0

        BountyState.BountyListenerConn = bv.Changed:Connect(function(newVal)
            if not BountyState.Active then return end
            local nv   = _SAFE.tonumber(newVal) or 0
            local gain = nv - lastKnown
            if gain > 0 then
                BountyState.SessionKills        = BountyState.SessionKills + 1
                BountyState.TotalKills          = BountyState.TotalKills + 1
                BountyState.SessionBountyGained = BountyState.SessionBountyGained + gain
                local who = BountyState.SelectedPlayer or "Unknown"
                local entry = who .. "  +" .. _SAFE.tostring(gain)
                _SAFE.table_insert(BountyState.KillFeed, 1, entry)
                if #BountyState.KillFeed > 10 then
                    _SAFE.table_remove(BountyState.KillFeed)
                end
                Notify("Kill", who .. " eliminated!  +" .. _SAFE.tostring(gain))
                DebugLog("Kill: " .. entry)
            end
            lastKnown = nv
        end)
    end)
end

-- ====================== DEATH HANDLER ======================
local function OnCharacterDeath()
    StopInstaTeleport()
    StopAntiSeat()
    BountyState.SelectedPlayer   = nil
    BountyState.CurrentTarget    = nil
    BountyState.PositionHistory  = {}
    BountyState.IsEscaping       = false
    DebugLog("Character died")

    if not BountyState.Active then return end

    if not GetCfg("AutoReset") then
        DebugLog("AutoReset disabled — stopping bounty")
        -- StopBountyHunt called from outside is fine; just clean state
        BountyState.Active = false
        Notify("Arxki Bounty", "Stopped — Auto Reset is disabled")
        return
    end

    _SAFE.task_spawn(function()
        local newChar = lp.Character or lp.CharacterAdded:Wait()
        local newHRP  = newChar:WaitForChild("HumanoidRootPart", 10)
        local newHum  = newChar:WaitForChild("Humanoid", 10)

        if newHRP and newHum then
            _SAFE.task_wait(1)
            DebugLog("Respawned — restarting systems")
            if GetCfg("AntiSeat") then StartAntiSeat() end
            EquipFruit()
            if GetCfg("InstaTP") then StartInstaTeleport() end

            if BountyState.DeathConn then
                BountyState.DeathConn:Disconnect()
            end
            BountyState.DeathConn = newHum.Died:Connect(OnCharacterDeath)
        end
    end)
end

-- ====================== START BOUNTY HUNT ======================
local function StartBountyHunt()
    if BountyState.Active then
        DebugLog("Already running — ignoring Start()")
        return
    end

    BountyState.Active              = true
    BountyState.StartTime           = _SAFE.tick()
    BountyState.InitialBounty       = GetCurrentBounty()
    BountyState.EliminatedPlayers   = {}
    BountyState.SessionKills        = 0
    BountyState.SessionBountyGained = 0
    BountyState.SessionHops         = 0
    BountyState.KillFeed            = {}
    BountyState.CycleIndex          = 1
    BountyState.IsEscaping          = false
    BountyState.AbilityThreads      = {}

    print("[ArxkiBounty] === AUTO BOUNTY STARTED ===")
    print("[ArxkiBounty] Fruit: " .. GetCfg("BountyFruit"))
    print("[ArxkiBounty] Min Level: " .. GetCfg("MinPlayerLevel"))

    -- Init systems
    if GetCfg("DisableCamShake") then PatchCameraShaker() end
    PvpEnable()
    EquipFruit()
    if GetCfg("AntiSeat") then StartAntiSeat() end
    if GetCfg("InstaTP")  then StartInstaTeleport() end
    StartBountyListener()
    AutoSelectTeam()

    -- Hook current character death
    local hum = GetHum()
    if hum then
        if BountyState.DeathConn then BountyState.DeathConn:Disconnect() end
        BountyState.DeathConn = hum.Died:Connect(OnCharacterDeath)
    end

    -- Hook future character spawns
    if BountyState.CharAddedConn then BountyState.CharAddedConn:Disconnect() end
    BountyState.CharAddedConn = lp.CharacterAdded:Connect(function(char)
        if not BountyState.Active then return end
        local newHum = char:WaitForChild("Humanoid", 10)
        if newHum then
            _SAFE.task_wait(1)
            if GetCfg("AntiSeat") then StartAntiSeat() end
            EquipFruit()
            if GetCfg("InstaTP") then StartInstaTeleport() end
            if BountyState.DeathConn then BountyState.DeathConn:Disconnect() end
            BountyState.DeathConn = newHum.Died:Connect(OnCharacterDeath)
        end
    end)

    -- ── LOOP 1: M1 Attack — 0.01s ─────────────────────────────────────────
    BountyState.AttackThread = _SAFE.task_spawn(function()
        while BountyState.Active do
            _SAFE.task_wait(0.01)
            if GetCfg("AutoAttack") and IsAlive() then
                _SAFE.pcall(function()
                    EquipFruit()
                    FruitAttackPlayer()
                end)
            end
        end
    end)

    -- ── LOOP 2: Target Cycle — 0.4s (3s startup delay) ────────────────────
    BountyState.CycleThread = _SAFE.task_spawn(function()
        _SAFE.task_wait(3)
        while BountyState.Active do
            _SAFE.pcall(function()
                if GetCfg("AutoEscape") and IsHealthLow() and not BountyState.IsEscaping then
                    _SAFE.task_spawn(PerformHealthEscape)
                    _SAFE.task_wait(1)
                    return
                end
                if BountyState.IsEscaping then
                    _SAFE.task_wait(0.2)
                    return
                end

                local validPlayers = GetAllValidPlayers()
                if #validPlayers > 0 then
                    if BountyState.CycleIndex > #validPlayers then
                        BountyState.CycleIndex = 1
                    end
                    local tp = validPlayers[BountyState.CycleIndex]
                    if tp and tp.Parent and tp.Character then
                        local hum = tp.Character:FindFirstChild("Humanoid")
                        if hum and hum.Health <= 0 then
                            if not _SAFE.table_find(BountyState.EliminatedPlayers, tp.Name) then
                                _SAFE.table_insert(BountyState.EliminatedPlayers, tp.Name)
                            end
                        end
                        BountyState.SelectedPlayer = tp.Name
                        BountyState.CurrentTarget  = tp
                        DebugLog("Target: " .. tp.Name)
                    end
                    BountyState.CycleIndex = BountyState.CycleIndex + 1
                else
                    BountyState.CycleIndex  = 1
                    BountyState.SelectedPlayer = nil
                    BountyState.CurrentTarget  = nil
                    if GetCfg("ServerHop") then
                        _SAFE.task_spawn(ServerHop)
                        _SAFE.task_wait(12)
                        return
                    end
                end
            end)
            _SAFE.task_wait(0.4)
        end
    end)

    -- ── LOOP 3: T-Rex Hyper — 0.001s ──────────────────────────────────────
    BountyState.TRexThread = _SAFE.task_spawn(function()
        while BountyState.Active do
            _SAFE.task_wait(0.001)
            if GetCfg("BountyFruit") ~= "T-Rex" then _SAFE.task_wait(0.5); continue end
            _SAFE.pcall(function()
                local char = GetChar()
                if not char then return end
                local hrp = char:FindFirstChild("HumanoidRootPart")
                local hum = char:FindFirstChild("Humanoid")
                if not hrp or not hum or hum.Health <= 0 then return end

                -- Equip from backpack
                local tool = char:FindFirstChild("T-Rex-T-Rex")
                if not tool then
                    local bp = GetBackpack()
                    local bt = bp and bp:FindFirstChild("T-Rex-T-Rex")
                    if bt then hum:EquipTool(bt) end
                    tool = char:FindFirstChild("T-Rex-T-Rex")
                end
                if not tool then return end

                -- Live direction to target
                if not BountyState.SelectedPlayer then return end
                local target = Players:FindFirstChild(BountyState.SelectedPlayer)
                if not target or not target.Character then return end
                local tHRP = target.Character:FindFirstChild("HumanoidRootPart")
                if not tHRP then return end

                local raw = (tHRP.Position - hrp.Position)
                if raw.Magnitude < 0.01 then return end
                local dir = raw.Unit

                local remote = tool:FindFirstChild("LeftClickRemote")
                if remote then
                    remote:FireServer(Vector3.new(dir.X, dir.Y, dir.Z), 1)
                end

                -- Buso every iteration
                if CommF_ then CommF_:InvokeServer("Buso") end
            end)
        end
    end)

    -- ── LOOP 4: PvP / AntiMover / V4 — 1s ────────────────────────────────
    _SAFE.table_insert(BountyState.AbilityThreads, _SAFE.task_spawn(function()
        while BountyState.Active do
            _SAFE.task_wait(1)
            _SAFE.pcall(PvpEnable)
            _SAFE.pcall(AntiMover)
            if GetCfg("AutoV4") then _SAFE.pcall(V4Activate) end
        end
    end))

    -- ── LOOP 5: Buso-Ken — 5s ─────────────────────────────────────────────
    _SAFE.table_insert(BountyState.AbilityThreads, _SAFE.task_spawn(function()
        while BountyState.Active do
            _SAFE.task_wait(5)
            if GetCfg("AutoBuso") then _SAFE.pcall(BusoKen) end
        end
    end))

    -- ── LOOP 6: Dragon Rage / T-Rex Transform — 1s ────────────────────────
    _SAFE.table_insert(BountyState.AbilityThreads, _SAFE.task_spawn(function()
        while BountyState.Active do
            _SAFE.task_wait(1)
            if GetCfg("AutoDragonRage") then
                _SAFE.pcall(CheckDragonRage)
                _SAFE.pcall(CheckTRexTransform)
            end
        end
    end))

    Notify("Arxki Bounty", "Started — Fruit: " .. GetCfg("BountyFruit"))
end

-- ====================== STOP BOUNTY HUNT ======================
local function StopBountyHunt()
    BountyState.Active         = false
    BountyState.SelectedPlayer = nil
    BountyState.CurrentTarget  = nil
    BountyState.IsEscaping     = false

    StopInstaTeleport()
    StopAntiSeat()

    if BountyState.BountyListenerConn then
        BountyState.BountyListenerConn:Disconnect()
        BountyState.BountyListenerConn = nil
    end
    if BountyState.DeathConn then
        BountyState.DeathConn:Disconnect()
        BountyState.DeathConn = nil
    end
    if BountyState.CharAddedConn then
        BountyState.CharAddedConn:Disconnect()
        BountyState.CharAddedConn = nil
    end

    for _, conn in _SAFE.ipairs(Connections) do
        _SAFE.pcall(function() conn:Disconnect() end)
    end
    Connections = {}

    -- Task threads exit naturally since BountyState.Active = false
    -- but we null references anyway
    BountyState.AttackThread    = nil
    BountyState.CycleThread     = nil
    BountyState.TRexThread      = nil
    BountyState.AbilityThreads  = {}

    print("[ArxkiBounty] === AUTO BOUNTY STOPPED ===")
    Notify("Arxki Bounty", "Stopped")
end

-- ====================== STATS HELPER ======================
local function GetStats()
    local elapsed = _SAFE.math_floor(_SAFE.tick() - BountyState.StartTime)
    local h = _SAFE.math_floor(elapsed / 3600)
    local m = _SAFE.math_floor((elapsed % 3600) / 60)
    local s = elapsed % 60
    return {
        Active        = BountyState.Active,
        Kills         = BountyState.SessionKills,
        BountyGained  = BountyState.SessionBountyGained,
        Hops          = BountyState.SessionHops,
        Target        = BountyState.SelectedPlayer or "None",
        UptimeStr     = _SAFE.string_format("%02d:%02d:%02d", h, m, s),
        KillFeed      = BountyState.KillFeed,
        TotalKills    = BountyState.TotalKills,
    }
end

-- ====================== MODULE EXPORT ======================
local Module = {
    -- Core
    Start      = function(configRef, notifyFn)
        Cfg    = configRef  or DefaultConfig
        Notify = notifyFn   or function() end
        StartBountyHunt()
    end,
    Stop       = StopBountyHunt,

    -- Info
    GetStats   = GetStats,
    GetState   = function() return BountyState end,
    IsRunning  = function() return BountyState.Active end,

    -- Config control at runtime
    SetConfig  = function(key, value)
        if not Cfg then Cfg = {} end
        Cfg[key] = value
    end,
    GetConfig  = GetCfg,

    -- Manual controls
    ServerHop       = ServerHop,
    EquipFruit      = EquipFruit,
    PvpEnable       = PvpEnable,
    AutoSelectTeam  = AutoSelectTeam,
    ForceEscape     = PerformHealthEscape,
    ResetCycleIndex = function() BountyState.CycleIndex = 1 end,
    ClearTarget     = function()
        BountyState.SelectedPlayer  = nil
        BountyState.CurrentTarget   = nil
        BountyState.PositionHistory = {}
    end,

    -- Exposed for integration
    FruitConfigs    = FruitConfigs,
    DefaultConfig   = DefaultConfig,
    Version         = "1.0",
}

_G.ArxkiBountyModuleRef = Module

print("[ArxkiBounty] Module v1.0 loaded — 6 loops, 20+ functions, zero placeholders")
print("[ArxkiBounty] Call Module.Start(Config, NotifyFn) to begin")

return Module
