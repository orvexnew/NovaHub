local Rayfield = loadstring(game:HttpGet("https://sirius.menu/gen2"))()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer
local BikesFolder = workspace:WaitForChild("Bikes")
local QuietRidersFolder = ReplicatedStorage:WaitForChild("QuietRiders")
local BikesConfigFolder = QuietRidersFolder:WaitForChild("Bikes")
local BikeNamesModule = require(QuietRidersFolder:WaitForChild("BikeNames"))

local function getSharedModule(name)
    local mod = QuietRidersFolder:FindFirstChild(name)
    if mod then
        local ok, res = pcall(require, mod)
        if ok then return res end
    end
    return nil
end

local function getClientModule(name)
    local ps = LocalPlayer:FindFirstChild("PlayerScripts")
    local qr = ps and ps:FindFirstChild("QuietRidersClient")
    local mod = qr and qr:FindFirstChild(name)
    if mod then
        local ok, res = pcall(require, mod)
        if ok then return res end
    end
    return nil
end

local function getDebugFunc()
    local ps = LocalPlayer:FindFirstChild("PlayerScripts")
    local qr = ps and ps:FindFirstChild("QuietRidersClient")
    return qr and qr:FindFirstChild("QuietRidersDebug")
end

local Mods = {
    Highway = getSharedModule("Highway"),
    Traffic = getClientModule("Traffic"),
    Mirrors = getClientModule("Mirrors"),
    RiderInput = getClientModule("RiderInput"),
    BikeView = getClientModule("BikeView"),
    BikeDriver = getClientModule("BikeDriver"),
    CrashScreen = getClientModule("CrashScreen"),
    Settings = getClientModule("Settings"),
    Graphics = getClientModule("Graphics")
}

local function deepCopy(t)
    if type(t) ~= "table" then return t end
    local copy = {}
    for k, v in pairs(t) do
        copy[k] = deepCopy(v)
    end
    return copy
end

-- Tabela única de estado para evitar limite de 200 locals no Luau
local State = {
    OriginalConfigs = {},
    BikeListNames = {},
    DisplayToIdMap = {},

    -- Motor & Impulso
    powerMult = 1,
    topSpeedMult = 1,
    nitroEnabled = false,
    nitroStrength = 60,
    nitroActive = false,
    autoGas = false,

    -- Dirigibilidade
    gripMult = 1,
    brakeMult = 1,
    leanAngle = 48,
    agilityMult = 1,

    -- Manobras
    wheelieAnyBike = false,
    autoWheelie = false,
    autoStoppie = false,
    autoBurnout = false,

    -- Ar & Voo
    bikeFly = false,
    bikeFlySpeed = 80,
    bikeJump = false,
    bikeJumpPower = 45,
    lowGravity = false,
    defaultGravity = workspace.Gravity,

    -- Proteção
    noCrash = false,
    ghostTraffic = false,
    autoRecover = false,
    noDeathScreen = false,
    noCameraShake = false,
    origHeadBob = (Mods.Settings and Mods.Settings.HeadBob) or 2,

    -- Personagem
    walkSpeedEnabled = false,
    walkSpeedValue = 32,
    noclip = false,

    -- Auto Ride & Retrovisores
    autoRide = false,
    autoRideTargetKmh = 140,
    autoRideLane = 2,
    autoRideWeave = true,
    autoRideWheelie = false,

    autoPunch = false,
    longReach = false,
    longReachValue = 12,
    origReach = (Mods.Mirrors and Mods.Mirrors.Tuning and Mods.Mirrors.Tuning.Reach) or 1.35,
    origTouch = (Mods.Mirrors and Mods.Mirrors.Tuning and Mods.Mirrors.Tuning.Touch) or 0.85,
    antiAfk = false,

    -- ESP
    espBike = false,
    espShowSpeed = false,
    playerChams = false,
    trafficEsp = false,
    showMirrors = false,
    findMyBike = false,

    bikeEspObjects = {},
    playerChamsObjects = {},
    trafficEspObjects = {},
    mirrorHighlights = {},
    myBikeMarker = nil,

    -- Personalização
    nonstopFlames = false,
    customFlame = false,
    customFlameColor = Color3.fromRGB(255, 120, 30),

    underglow = false,
    rainbowUnderglow = false,
    underglowColor = Color3.fromRGB(0, 170, 255),

    customPaint = false,
    rainbowPaint = false,
    customPaintColor = Color3.fromRGB(255, 40, 40),
    originalBikeColors = {},

    bikeTrail = false,
    bikeTrailObjects = {},

    spoofedStatsBikeId = "Original",
    spoofedSoundBikeId = "Original",
    speedoSpoof = false,
    speedoSpoofMult = 1.5,

    lockTime = false,
    lockTimeHour = 12,
    noFog = false,
    origFogEnd = Lighting.FogEnd,

    customFOV = false,
    customFOVValue = 70,
    customZoom = false,
    customZoomValue = 30
}

for id, info in pairs(BikeNamesModule.Bikes) do
    local displayName = info.Display or id
    table.insert(State.BikeListNames, displayName)
    State.DisplayToIdMap[displayName] = id
end
table.sort(State.BikeListNames)

local function getBikeData(moduleScript)
    local ok, data = pcall(require, moduleScript)
    if not ok or type(data) ~= "table" then return nil end
    if not State.OriginalConfigs[moduleScript.Name] then
        State.OriginalConfigs[moduleScript.Name] = deepCopy(data)
    end
    return data, State.OriginalConfigs[moduleScript.Name]
end

for _, mod in ipairs(BikesConfigFolder:GetChildren()) do
    if mod:IsA("ModuleScript") then
        getBikeData(mod)
    end
end

local function getMyBike()
    for _, bike in ipairs(BikesFolder:GetChildren()) do
        if bike:GetAttribute("OwnerId") == LocalPlayer.UserId or bike:GetAttribute("DriverId") == LocalPlayer.UserId then
            return bike
        end
    end
    return nil
end

local function applyAllBikeMods()
    local sourceStatsOrig = (State.spoofedStatsBikeId ~= "Original") and State.OriginalConfigs[State.spoofedStatsBikeId] or nil
    local sourceAudioOrig = (State.spoofedSoundBikeId ~= "Original") and State.OriginalConfigs[State.spoofedSoundBikeId] or nil

    for _, mod in ipairs(BikesConfigFolder:GetChildren()) do
        if mod:IsA("ModuleScript") then
            local data, orig = getBikeData(mod)
            if data and orig then
                local base = sourceStatsOrig or orig

                for _, key in ipairs({"Engine", "Transmission", "Tires", "Suspension", "Aero", "Brakes", "Handling", "Electronics", "Mass", "Modes"}) do
                    if base[key] then
                        data[key] = deepCopy(base[key])
                    end
                end

                -- Engine Sound Spoofer
                if sourceAudioOrig and sourceAudioOrig.Audio then
                    local newAudio = deepCopy(sourceAudioOrig.Audio)
                    local targetIdle = (data.Engine and data.Engine.IdleRPM) or 1250
                    local targetRedline = (data.Engine and data.Engine.Redline) or 14500
                    local srcIdle = (sourceAudioOrig.Engine and sourceAudioOrig.Engine.IdleRPM) or 1250
                    local srcRedline = (sourceAudioOrig.Engine and sourceAudioOrig.Engine.Redline) or 14500

                    if newAudio.Layers then
                        for idx, layer in ipairs(newAudio.Layers) do
                            if idx == 1 then
                                layer.IdleTail = nil
                                layer.RPM = targetIdle
                            else
                                local ratio = math.clamp((layer.RPM - srcIdle) / math.max(1, srcRedline - srcIdle), 0.1, 1.1)
                                layer.RPM = math.floor(targetIdle + ratio * (targetRedline - targetIdle))
                            end
                            if layer.CoastRPM then
                                local cRatio = math.clamp((layer.CoastRPM - srcIdle) / math.max(1, srcRedline - srcIdle), 0.1, 1.1)
                                layer.CoastRPM = math.floor(targetIdle + cRatio * (targetRedline - targetIdle))
                            end
                        end
                    end
                    data.Audio = newAudio
                elseif orig.Audio then
                    data.Audio = deepCopy(orig.Audio)
                end

                -- Potência equilibrada
                if data.Engine and data.Engine.Torque and base.Engine and base.Engine.Torque then
                    for i, pair in ipairs(base.Engine.Torque) do
                        if data.Engine.Torque[i] then
                            data.Engine.Torque[i][2] = pair[2] * State.powerMult
                        end
                    end
                end
                if data.Transmission and base.Transmission then
                    local baseClutch = base.Transmission.ClutchCapacity or 260
                    local baseFinal = base.Transmission.Final or 2.5
                    data.Transmission.ClutchCapacity = baseClutch * math.max(1, State.powerMult * 1.25)
                    data.Transmission.Final = baseFinal / State.topSpeedMult
                end

                -- Velocidade Final e Troca de Marcha
                local baseRedline = (base.Engine and base.Engine.Redline) or 14500
                local newRedline = math.floor(baseRedline * State.topSpeedMult)
                if data.Engine then
                    data.Engine.Redline = newRedline
                    data.Engine.ShiftLight = math.floor(newRedline * 0.94)
                    local lastIdx = #data.Engine.Torque
                    if lastIdx > 0 and data.Engine.Torque[lastIdx] then
                        data.Engine.Torque[lastIdx][1] = newRedline + 500
                    end
                end
                if data.Transmission and base.Transmission then
                    local baseLight = base.Transmission.AutoUpRPMLight or 5400
                    data.Transmission.AutoUpRPM = math.floor(newRedline * 0.96)
                    data.Transmission.AutoUpRPMLight = math.floor(baseLight * State.topSpeedMult)
                end

                -- Dirigibilidade
                if data.Tires and base.Tires then
                    if data.Tires.Front and base.Tires.Front then
                        data.Tires.Front.Grip = (base.Tires.Front.Grip or 1.2) * State.gripMult
                    end
                    if data.Tires.Rear and base.Tires.Rear then
                        data.Tires.Rear.Grip = (base.Tires.Rear.Grip or 1.3) * State.gripMult
                    end
                end
                if data.Brakes and base.Brakes then
                    data.Brakes.FrontTorque = (base.Brakes.FrontTorque or 1100) * State.brakeMult
                    data.Brakes.RearTorque = (base.Brakes.RearTorque or 550) * State.brakeMult
                end
                if data.Handling and base.Handling then
                    data.Handling.MaxLean = State.leanAngle
                    data.Handling.Agility = (base.Handling.Agility or 6) * State.agilityMult
                    data.Handling.AgilityFast = (base.Handling.AgilityFast or 4.5) * State.agilityMult
                end
                if data.Aero and base.Aero then
                    local baseWing = base.Aero.FrontWing or 0.05
                    data.Aero.FrontWing = baseWing + (State.powerMult - 1) * 0.12
                end

                -- Manobras
                if data.Stunts then
                    data.Stunts.Wheelie = State.wheelieAnyBike and true or (orig.Stunts and orig.Stunts.Wheelie)
                    data.Stunts.Stoppie = State.wheelieAnyBike and true or (orig.Stunts and orig.Stunts.Stoppie)
                end
            end
        end
    end

    local myBike = getMyBike()
    if myBike then
        if not myBike:GetAttribute("OriginalBikeId") then
            myBike:SetAttribute("OriginalBikeId", myBike:GetAttribute("Bike"))
        end
        local realId = myBike:GetAttribute("OriginalBikeId")
        if State.spoofedSoundBikeId ~= "Original" then
            myBike:SetAttribute("Bike", State.spoofedSoundBikeId)
        else
            myBike:SetAttribute("Bike", realId)
        end
    end
end

-- Hooks Seguros
if Mods.BikeDriver and Mods.BikeDriver.step then
    local oldStep = Mods.BikeDriver.step
    Mods.BikeDriver.step = function(self, dt, input)
        if State.noCrash and self and self.sim then
            self.sim.crash = nil
            self.grace = 1
        end
        local res = oldStep(self, dt, input)
        if State.noCrash and self and self.sim then
            self.sim.crash = nil
        end
        return res
    end
end

if Mods.CrashScreen then
    local oldShow = Mods.CrashScreen.show
    local oldFatal = Mods.CrashScreen.fatal
    Mods.CrashScreen.show = function(...)
        if State.noDeathScreen then
            local pg = LocalPlayer:FindFirstChild("PlayerGui")
            local cs = pg and pg:FindFirstChild("QRCrashScreen")
            if cs then cs.Enabled = false end
            return
        end
        return oldShow(...)
    end
    Mods.CrashScreen.fatal = function(...)
        if State.noDeathScreen then return false end
        return oldFatal(...)
    end
end

if Mods.Traffic then
    local oldTouch = Mods.Traffic.touch
    local oldSolid = Mods.Traffic.solid
    Mods.Traffic.touch = function(...)
        if State.ghostTraffic then return nil end
        return oldTouch(...)
    end
    Mods.Traffic.solid = function(...)
        if State.ghostTraffic then return end
        return oldSolid(...)
    end
end

if Mods.BikeView then
    local oldInstruments = Mods.BikeView.instruments
    Mods.BikeView.instruments = function(self, dt)
        local realSpeed = self.speed
        if State.speedoSpoof then
            self.speed = realSpeed * State.speedoSpoofMult
        end
        oldInstruments(self, dt)
        self.speed = realSpeed
    end
end

-- Botão Mobile para Nitro
local isTouchDevice = UserInputService.TouchEnabled
local mobileGui = Instance.new("ScreenGui")
mobileGui.Name = "MotoHubMobileUI"
mobileGui.ResetOnSpawn = false
mobileGui.Enabled = false
mobileGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local nitroBtn = Instance.new("TextButton")
nitroBtn.Name = "NitroMobileBtn"
nitroBtn.Size = UDim2.new(0, 74, 0, 74)
nitroBtn.Position = UDim2.new(0.84, 0, 0.55, 0)
nitroBtn.BackgroundColor3 = Color3.fromRGB(220, 45, 45)
nitroBtn.BackgroundTransparency = 0.2
nitroBtn.Text = "NITRO"
nitroBtn.TextColor3 = Color3.new(1, 1, 1)
nitroBtn.Font = Enum.Font.GothamBlack
nitroBtn.TextSize = 14
nitroBtn.Draggable = true
nitroBtn.Parent = mobileGui

local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(1, 0)
btnCorner.Parent = nitroBtn

nitroBtn.MouseButton1Down:Connect(function()
    State.nitroActive = true
    nitroBtn.BackgroundColor3 = Color3.fromRGB(40, 200, 90)
end)
nitroBtn.MouseButton1Up:Connect(function()
    State.nitroActive = false
    nitroBtn.BackgroundColor3 = Color3.fromRGB(220, 45, 45)
end)

UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.LeftShift and State.nitroEnabled then
        State.nitroActive = true
    elseif input.KeyCode == Enum.KeyCode.Space and State.bikeJump then
        local myBike = getMyBike()
        local root = myBike and myBike:FindFirstChild("Root")
        if root and myBike:GetAttribute("State") == "Riding" then
            root.AssemblyLinearVelocity = root.AssemblyLinearVelocity + Vector3.new(0, State.bikeJumpPower, 0)
        end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.LeftShift then
        State.nitroActive = false
    end
end)

UserInputService.JumpRequest:Connect(function()
    if State.bikeJump then
        local myBike = getMyBike()
        local root = myBike and myBike:FindFirstChild("Root")
        if root and myBike:GetAttribute("State") == "Riding" then
            root.AssemblyLinearVelocity = root.AssemblyLinearVelocity + Vector3.new(0, State.bikeJumpPower, 0)
        end
    end
end)

LocalPlayer.Idled:Connect(function()
    if State.antiAfk then
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end
end)

local function createBikeESP(bikeModel)
    if not bikeModel:IsA("Model") or State.bikeEspObjects[bikeModel] then return end
    if bikeModel:GetAttribute("OwnerId") == LocalPlayer.UserId then return end

    local playerName = bikeModel.Name:match("^([^_]+)") or "Piloto"
    local bikeId = bikeModel:GetAttribute("OriginalBikeId") or bikeModel:GetAttribute("Bike") or bikeModel.Name:match("_(.+)$")
    local bikeDisplayName = (bikeId and BikeNamesModule.of(bikeId)) or tostring(bikeId or "Moto")
    local studsPerMeter = (bikeId and State.OriginalConfigs[bikeId] and State.OriginalConfigs[bikeId].Geometry and State.OriginalConfigs[bikeId].Geometry.StudsPerMeter) or 4.44

    local bb = Instance.new("BillboardGui")
    bb.Name = "MotoESP_UI"
    bb.AlwaysOnTop = true
    bb.Size = UDim2.new(0, 220, 0, 56)
    bb.StudsOffset = Vector3.new(0, 3.8, 0)
    bb.Adornee = bikeModel.PrimaryPart or bikeModel:FindFirstChildWhichIsA("BasePart")
    bb.Parent = bikeModel

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.TextColor3 = Color3.new(1, 1, 1)
    lbl.TextStrokeTransparency = 0.2
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 13
    lbl.Text = string.format("%s\n[%s]", playerName, bikeDisplayName)
    lbl.Parent = bb

    State.bikeEspObjects[bikeModel] = { gui = bb, label = lbl, playerName = playerName, bikeName = bikeDisplayName, studsPerMeter = studsPerMeter }
end

BikesFolder.ChildAdded:Connect(function(child)
    if State.espBike then
        task.wait(0.25)
        createBikeESP(child)
    end
end)

BikesFolder.ChildRemoved:Connect(function(child)
    if State.bikeEspObjects[child] then
        if State.bikeEspObjects[child].gui then State.bikeEspObjects[child].gui:Destroy() end
        State.bikeEspObjects[child] = nil
    end
end)

-- ==========================================
-- INTERFACE RAYFIELD GEN2 (SEM CREATE_LABEL)
-- ==========================================
local Window = Rayfield:CreateWindow({
    name = "Moto Hub",
    subtitle = "Quiet Riders",
    sidebarLayout = not isTouchDevice,
    theme = "default"
})

-- ABA 1: INFORMAÇÕES
local infoParagraph
do
    local TabInfo = Window:CreateTab({ name = "Informações", icon = "lucide:info" })
    TabInfo:CreateSection({ name = "Status da Moto Atual" })

    infoParagraph = TabInfo:CreateParagraph({
        title = "Telemetria ao Vivo",
        content = "Moto Atual: Nenhuma spawnada\nEstado: A pé | Motor: Desligado\nVelocidade: 0 KM/H | Corte: 0 RPM"
    })

    TabInfo:CreateSection({ name = "Manutenção" })
    TabInfo:CreateButton({
        name = "Restaurar Configurações Originais",
        description = "Reseta potência, velocidade, aderência e som da moto",
        callback = function()
            State.powerMult = 1
            State.topSpeedMult = 1
            State.gripMult = 1
            State.brakeMult = 1
            State.leanAngle = 48
            State.agilityMult = 1
            State.wheelieAnyBike = false
            State.spoofedStatsBikeId = "Original"
            State.spoofedSoundBikeId = "Original"
            applyAllBikeMods()
        end
    })
end

-- ABA 2: MOTO
do
    local TabMoto = Window:CreateTab({ name = "Moto", icon = "lucide:bike" })

    TabMoto:CreateSection({ name = "Motor & Impulso" })
    TabMoto:CreateSlider({
        name = "Potência (More Power)",
        description = "Multiplicador calibrado de torque e embreagem",
        range = { 1, 2.2 },
        increment = 0.05,
        value = 1,
        suffix = "x",
        callback = function(val)
            State.powerMult = val
            applyAllBikeMods()
        end
    })

    TabMoto:CreateSlider({
        name = "Velocidade Final (Top Speed)",
        description = "Aumenta o Redline, alonga a relação e ajusta a troca de marcha",
        range = { 1, 1.45 },
        increment = 0.05,
        value = 1,
        suffix = "x",
        callback = function(val)
            State.topSpeedMult = val
            applyAllBikeMods()
        end
    })

    TabMoto:CreateToggle({
        name = "Nitro (Shift / Botão Mobile)",
        description = "Aplica impulso extra enquanto segura Shift ou o botão na tela",
        value = false,
        callback = function(state)
            State.nitroEnabled = state
            mobileGui.Enabled = state and isTouchDevice
        end
    })

    TabMoto:CreateSlider({
        name = "Força do Nitro",
        range = { 20, 150 },
        increment = 5,
        value = 60,
        suffix = " studs/s",
        callback = function(val)
            State.nitroStrength = val
        end
    })

    TabMoto:CreateToggle({
        name = "Auto Gas (Acelerador Automático)",
        description = "Mantém o acelerador pressionado continuamente",
        value = false,
        callback = function(state)
            State.autoGas = state
            if not state and Mods.RiderInput then
                Mods.RiderInput.override(nil)
            end
        end
    })

    TabMoto:CreateSection({ name = "Dirigibilidade" })
    TabMoto:CreateSlider({
        name = "Aderência dos Pneus (Grip)",
        range = { 1, 2.5 },
        increment = 0.1,
        value = 1,
        suffix = "x",
        callback = function(val)
            State.gripMult = val
            applyAllBikeMods()
        end
    })

    TabMoto:CreateSlider({
        name = "Força dos Freios (Brakes)",
        range = { 1, 2.5 },
        increment = 0.1,
        value = 1,
        suffix = "x",
        callback = function(val)
            State.brakeMult = val
            applyAllBikeMods()
        end
    })

    TabMoto:CreateSlider({
        name = "Inclinação Máxima (Lean Angle)",
        range = { 35, 65 },
        increment = 1,
        value = 48,
        suffix = "°",
        callback = function(val)
            State.leanAngle = val
            applyAllBikeMods()
        end
    })

    TabMoto:CreateSlider({
        name = "Agilidade na Curva (Turn In Speed)",
        range = { 1, 2.0 },
        increment = 0.1,
        value = 1,
        suffix = "x",
        callback = function(val)
            State.agilityMult = val
            applyAllBikeMods()
        end
    })

    TabMoto:CreateSection({ name = "Manobras" })
    TabMoto:CreateToggle({
        name = "Wheelie Any Bike (Grau em Qualquer Moto)",
        description = "Libera empinar e RL em motos de arrancada/Drag",
        value = false,
        callback = function(state)
            State.wheelieAnyBike = state
            applyAllBikeMods()
        end
    })

    TabMoto:CreateToggle({
        name = "Auto Wheelie (Empinar Automático)",
        value = false,
        callback = function(state)
            State.autoWheelie = state
            if not state and Mods.RiderInput then Mods.RiderInput.override(nil) end
        end
    })

    TabMoto:CreateToggle({
        name = "Auto Stoppie (RL Automático)",
        value = false,
        callback = function(state)
            State.autoStoppie = state
            if not state and Mods.RiderInput then Mods.RiderInput.override(nil) end
        end
    })

    TabMoto:CreateToggle({
        name = "Auto Burnout (Borrachão)",
        value = false,
        callback = function(state)
            State.autoBurnout = state
            if not state and Mods.RiderInput then Mods.RiderInput.override(nil) end
        end
    })

    TabMoto:CreateSection({ name = "Ar & Voo" })
    TabMoto:CreateToggle({
        name = "Bike Fly (Voar com a Moto)",
        value = false,
        callback = function(state)
            State.bikeFly = state
            local myBike = getMyBike()
            local root = myBike and myBike:FindFirstChild("Root")
            if root and not state then
                root.Anchored = false
            end
        end
    })

    TabMoto:CreateSlider({
        name = "Velocidade do Voo",
        range = { 30, 250 },
        increment = 10,
        value = 80,
        suffix = " studs/s",
        callback = function(val)
            State.bikeFlySpeed = val
        end
    })

    TabMoto:CreateToggle({
        name = "Bike Jump (Pulo com a Moto)",
        value = false,
        callback = function(state)
            State.bikeJump = state
        end
    })

    TabMoto:CreateToggle({
        name = "Low Gravity (Gravidade Baixa)",
        value = false,
        callback = function(state)
            State.lowGravity = state
            workspace.Gravity = state and 65 or State.defaultGravity
        end
    })

    TabMoto:CreateSection({ name = "Proteção" })
    TabMoto:CreateToggle({
        name = "No Crash (Não Cair)",
        value = false,
        callback = function(state)
            State.noCrash = state
        end
    })

    TabMoto:CreateToggle({
        name = "Ghost Traffic (Atravessar Tráfego)",
        description = "Ignora colisões com os carros da rodovia",
        value = false,
        callback = function(state)
            State.ghostTraffic = state
        end
    })

    TabMoto:CreateToggle({
        name = "Auto Recover (Levantar Automático)",
        description = "Reseta a moto automaticamente se você cair",
        value = false,
        callback = function(state)
            State.autoRecover = state
        end
    })

    TabMoto:CreateToggle({
        name = "No Death Screen (Sem Tela Preta)",
        value = false,
        callback = function(state)
            State.noDeathScreen = state
            if state then
                local pg = LocalPlayer:FindFirstChild("PlayerGui")
                local cs = pg and pg:FindFirstChild("QRCrashScreen")
                if cs then cs.Enabled = false end
            end
        end
    })

    TabMoto:CreateToggle({
        name = "No Camera Shake (Sem Tremor)",
        value = false,
        callback = function(state)
            State.noCameraShake = state
            if Mods.Settings then
                Mods.Settings.HeadBob = state and 0 or State.origHeadBob
            end
        end
    })

    TabMoto:CreateSection({ name = "Personagem" })
    TabMoto:CreateToggle({
        name = "Ativar WalkSpeed Customizado",
        value = false,
        callback = function(state)
            State.walkSpeedEnabled = state
            local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if hum and not state then hum.WalkSpeed = 16 end
        end
    })

    TabMoto:CreateSlider({
        name = "Velocidade a Pé",
        range = { 16, 120 },
        increment = 2,
        value = 32,
        callback = function(val)
            State.walkSpeedValue = val
        end
    })

    TabMoto:CreateToggle({
        name = "Noclip (Atravessar Paredes a Pé)",
        value = false,
        callback = function(state)
            State.noclip = state
        end
    })
end

-- ABA 3: AUTO
do
    local TabAuto = Window:CreateTab({ name = "Auto", icon = "lucide:bot" })

    TabAuto:CreateSection({ name = "Piloto Automático (Auto Ride)" })
    TabAuto:CreateToggle({
        name = "Ativar Auto Ride",
        description = "Pilota automaticamente pela rodovia desviando do tráfego",
        value = false,
        callback = function(state)
            State.autoRide = state
            if not state and Mods.RiderInput then
                Mods.RiderInput.override(nil)
            end
        end
    })

    TabAuto:CreateSlider({
        name = "Velocidade Alvo (Target Speed)",
        range = { 60, 320 },
        increment = 10,
        value = 140,
        suffix = " KM/H",
        callback = function(val)
            State.autoRideTargetKmh = val
        end
    })

    TabAuto:CreateSlider({
        name = "Faixa Preferida (Lane)",
        range = { 1, 4 },
        increment = 1,
        value = 2,
        callback = function(val)
            State.autoRideLane = val
        end
    })

    TabAuto:CreateToggle({
        name = "Desviar de Carros (Weave)",
        description = "Troca de faixa automaticamente quando há tráfego à frente",
        value = true,
        callback = function(state)
            State.autoRideWeave = state
        end
    })

    TabAuto:CreateToggle({
        name = "Empinar nas Retas (Wheelie On Straights)",
        value = false,
        callback = function(state)
            State.autoRideWheelie = state
        end
    })

    TabAuto:CreateSection({ name = "Retrovisores" })
    TabAuto:CreateToggle({
        name = "Auto Punch (Quebrar Retrovisores)",
        description = "Soca automaticamente os retrovisores ao passar pelos carros",
        value = false,
        callback = function(state)
            State.autoPunch = state
        end
    })

    TabAuto:CreateToggle({
        name = "Long Reach (Alcance Longo)",
        description = "Aumenta a distância para acertar os retrovisores",
        value = false,
        callback = function(state)
            State.longReach = state
            if Mods.Mirrors and Mods.Mirrors.Tuning then
                Mods.Mirrors.Tuning.Reach = state and State.longReachValue or State.origReach
                Mods.Mirrors.Tuning.Touch = state and (State.longReachValue * 0.7) or State.origTouch
            end
        end
    })

    TabAuto:CreateSlider({
        name = "Distância do Alcance",
        range = { 3, 25 },
        increment = 1,
        value = 12,
        suffix = " studs",
        callback = function(val)
            State.longReachValue = val
            if State.longReach and Mods.Mirrors and Mods.Mirrors.Tuning then
                Mods.Mirrors.Tuning.Reach = val
                Mods.Mirrors.Tuning.Touch = val * 0.7
            end
        end
    })

    TabAuto:CreateSection({ name = "Geral" })
    TabAuto:CreateToggle({
        name = "Anti AFK",
        value = false,
        callback = function(state)
            State.antiAfk = state
        end
    })
end

-- ABA 4: ESP
do
    local TabESP = Window:CreateTab({ name = "ESP", icon = "lucide:eye" })

    TabESP:CreateSection({ name = "Pilotos" })
    TabESP:CreateToggle({
        name = "ESP Pilotos (Nome & Moto)",
        value = false,
        callback = function(state)
            State.espBike = state
            if state then
                for _, bike in ipairs(BikesFolder:GetChildren()) do
                    createBikeESP(bike)
                end
            else
                for _, data in pairs(State.bikeEspObjects) do
                    if data.gui then data.gui:Destroy() end
                end
                table.clear(State.bikeEspObjects)
            end
        end
    })

    TabESP:CreateToggle({
        name = "Mostrar Velocidade (KM/H)",
        value = false,
        callback = function(state)
            State.espShowSpeed = state
        end
    })

    TabESP:CreateToggle({
        name = "Player Chams (Contorno nos Pilotos)",
        value = false,
        callback = function(state)
            State.playerChams = state
            if not state then
                for _, hl in pairs(State.playerChamsObjects) do
                    if hl then hl:Destroy() end
                end
                table.clear(State.playerChamsObjects)
            end
        end
    })

    TabESP:CreateSection({ name = "Estrada & Veículos" })
    TabESP:CreateToggle({
        name = "Traffic ESP (Carros do Tráfego)",
        value = false,
        callback = function(state)
            State.trafficEsp = state
            if not state then
                for _, bb in pairs(State.trafficEspObjects) do
                    if bb then bb:Destroy() end
                end
                table.clear(State.trafficEspObjects)
            end
        end
    })

    TabESP:CreateToggle({
        name = "Show Mirrors (Destacar Retrovisores)",
        value = false,
        callback = function(state)
            State.showMirrors = state
            if not state then
                for _, hl in pairs(State.mirrorHighlights) do
                    if hl then hl:Destroy() end
                end
                table.clear(State.mirrorHighlights)
            end
        end
    })

    TabESP:CreateToggle({
        name = "Find My Bike (Localizar Minha Moto)",
        description = "Ative ou desative o marcador da sua moto quando quiser",
        value = false,
        callback = function(state)
            State.findMyBike = state
            if not state and State.myBikeMarker then
                if State.myBikeMarker.bb then State.myBikeMarker.bb:Destroy() end
                if State.myBikeMarker.hl then State.myBikeMarker.hl:Destroy() end
                State.myBikeMarker = nil
            end
        end
    })
end

-- ABA 5: PERSONALIZAÇÃO
do
    local TabPers = Window:CreateTab({ name = "Personalização", icon = "lucide:palette" })

    TabPers:CreateSection({ name = "Escapamento & Luzes" })
    TabPers:CreateToggle({
        name = "Nonstop Flames (Fogo Contínuo)",
        value = false,
        callback = function(state)
            State.nonstopFlames = state
        end
    })

    TabPers:CreateToggle({
        name = "Ativar Cor Personalizada das Chamas",
        value = false,
        callback = function(state)
            State.customFlame = state
        end
    })

    TabPers:CreateColorPicker({
        name = "Flame Color (Cor das Chamas)",
        color = Color3.fromRGB(255, 120, 30),
        callback = function(col)
            State.customFlameColor = col
        end
    })

    TabPers:CreateToggle({
        name = "Underglow (Neon Embaixo da Moto)",
        value = false,
        callback = function(state)
            State.underglow = state
            if not state then
                local myBike = getMyBike()
                local root = myBike and myBike:FindFirstChild("Root")
                local light = root and root:FindFirstChild("MotoHubUnderglow")
                if light then light:Destroy() end
            end
        end
    })

    TabPers:CreateToggle({
        name = "Rainbow Underglow (Neon RGB)",
        value = false,
        callback = function(state)
            State.rainbowUnderglow = state
        end
    })

    TabPers:CreateColorPicker({
        name = "Cor do Underglow",
        color = Color3.fromRGB(0, 170, 255),
        callback = function(col)
            State.underglowColor = col
        end
    })

    TabPers:CreateSection({ name = "Pintura & Rastro" })
    TabPers:CreateToggle({
        name = "Custom Paint (Pintura Personalizada)",
        value = false,
        callback = function(state)
            State.customPaint = state
            if not state then
                for part, col in pairs(State.originalBikeColors) do
                    if part and part.Parent then part.Color = col end
                end
                table.clear(State.originalBikeColors)
            end
        end
    })

    TabPers:CreateToggle({
        name = "Rainbow Paint (Pintura RGB)",
        value = false,
        callback = function(state)
            State.rainbowPaint = state
        end
    })

    TabPers:CreateColorPicker({
        name = "Cor da Pintura",
        color = Color3.fromRGB(255, 40, 40),
        callback = function(col)
            State.customPaintColor = col
        end
    })

    TabPers:CreateToggle({
        name = "Bike Trail (Rastro na Moto)",
        value = false,
        callback = function(state)
            State.bikeTrail = state
            if not state then
                for _, obj in ipairs(State.bikeTrailObjects) do
                    if obj and obj.Parent then obj:Destroy() end
                end
                table.clear(State.bikeTrailObjects)
            end
        end
    })

    TabPers:CreateSection({ name = "Spoofers" })
    local dropdownOptions = { "Original" }
    for _, name in ipairs(State.BikeListNames) do
        table.insert(dropdownOptions, name)
    end

    TabPers:CreateDropdown({
        name = "Bike Stats Spoofer (Usar Status)",
        description = "Copia motor, câmbio e física da moto escolhida (re-spawne a moto)",
        options = dropdownOptions,
        value = "Original",
        callback = function(selected)
            State.spoofedStatsBikeId = (selected == "Original") and "Original" or (State.DisplayToIdMap[selected] or "Original")
            applyAllBikeMods()
        end
    })

    TabPers:CreateDropdown({
        name = "Engine Sound Spoofer (Ronco)",
        description = "Troca o som do motor pelo da moto escolhida (re-spawne a moto)",
        options = dropdownOptions,
        value = "Original",
        callback = function(selected)
            State.spoofedSoundBikeId = (selected == "Original") and "Original" or (State.DisplayToIdMap[selected] or "Original")
            applyAllBikeMods()
        end
    })

    TabPers:CreateToggle({
        name = "Speedometer Spoofer (Falsificar Painel)",
        description = "Multiplica a velocidade exibida no velocímetro da moto",
        value = false,
        callback = function(state)
            State.speedoSpoof = state
        end
    })

    TabPers:CreateSlider({
        name = "Multiplicador do Velocímetro",
        range = { 0.5, 3.0 },
        increment = 0.1,
        value = 1.5,
        suffix = "x",
        callback = function(val)
            State.speedoSpoofMult = val
        end
    })

    TabPers:CreateSection({ name = "Clima & Hora" })
    TabPers:CreateDropdown({
        name = "Set Weather (Clima Oficial)",
        options = { "Clear", "Overcast", "Rain", "Storm", "Fog" },
        value = "Clear",
        callback = function(weather)
            local dbg = getDebugFunc()
            if dbg then
                pcall(function() dbg:Invoke("look", { Lighting.ClockTime, weather }) end)
            end
        end
    })

    TabPers:CreateToggle({
        name = "Lock Time (Travar Horário)",
        value = false,
        callback = function(state)
            State.lockTime = state
        end
    })

    TabPers:CreateSlider({
        name = "Horário do Dia",
        range = { 0, 23 },
        increment = 1,
        value = 12,
        suffix = "h",
        callback = function(val)
            State.lockTimeHour = val
        end
    })

    TabPers:CreateToggle({
        name = "No Fog (Remover Neblina)",
        value = false,
        callback = function(state)
            State.noFog = state
            if not state then Lighting.FogEnd = State.origFogEnd end
        end
    })

    TabPers:CreateSection({ name = "Visuais & Câmera" })
    TabPers:CreateToggle({
        name = "Ativar Field Of View (FOV)",
        value = false,
        callback = function(state)
            State.customFOV = state
            if not state and workspace.CurrentCamera then
                workspace.CurrentCamera.FieldOfView = 70
            end
        end
    })

    TabPers:CreateSlider({
        name = "Field Of View (FOV)",
        range = { 50, 120 },
        increment = 1,
        value = 70,
        suffix = "°",
        callback = function(val)
            State.customFOVValue = val
        end
    })

    TabPers:CreateToggle({
        name = "Ativar Camera Zoom Livre",
        value = false,
        callback = function(state)
            State.customZoom = state
            if not state then
                LocalPlayer.CameraMaxZoomDistance = 128
            end
        end
    })

    TabPers:CreateSlider({
        name = "Camera Zoom Máximo",
        range = { 10, 200 },
        increment = 5,
        value = 30,
        suffix = " studs",
        callback = function(val)
            State.customZoomValue = val
        end
    })
end

-- ==========================================
-- LOOPS DE EXECUÇÃO
-- ==========================================
local lastRecoverAt = 0
local lastPunchAt = 0
local lastInfoUpdate = 0

RunService.Stepped:Connect(function()
    if State.noclip and LocalPlayer.Character then
        for _, part in ipairs(LocalPlayer.Character:GetDescendants()) do
            if part:IsA("BasePart") then
                part.CanCollide = false
            end
        end
    end
end)

RunService.RenderStepped:Connect(function(dt)
    local now = os.clock()
    local rgbColor = Color3.fromHSV((now * 0.25) % 1, 1, 1)
    local myBike = getMyBike()
    local myRoot = myBike and myBike:FindFirstChild("Root")

    -- Atualiza Aba Informações
    if now - lastInfoUpdate > 0.25 then
        lastInfoUpdate = now
        if infoParagraph and infoParagraph.Set then
            if myBike and myRoot then
                local realId = myBike:GetAttribute("OriginalBikeId") or myBike:GetAttribute("Bike") or "Desconhecida"
                local displayName = BikeNamesModule.of(realId) or realId
                local state = myBike:GetAttribute("State") or "Parada"
                local engineOn = myBike:GetAttribute("Engine") and "Ligado" or "Desligado"
                local cfg = State.OriginalConfigs[realId]
                local spm = (cfg and cfg.Geometry and cfg.Geometry.StudsPerMeter) or 4.44
                local kmh = math.floor((myRoot.AssemblyLinearVelocity.Magnitude / spm) * 3.6)
                local redline = math.floor(((cfg and cfg.Engine and cfg.Engine.Redline) or 14500) * State.topSpeedMult)

                infoParagraph:Set({
                    title = "Telemetria ao Vivo",
                    content = string.format("Moto Atual: %s (%s)\nEstado: %s | Motor: %s\nVelocidade: %d KM/H | Corte: %d RPM", displayName, realId, state, engineOn, kmh, redline)
                })
            else
                infoParagraph:Set({
                    title = "Telemetria ao Vivo",
                    content = "Moto Atual: Nenhuma spawnada\nEstado: A pé | Motor: Desligado\nVelocidade: 0 KM/H | Corte: 0 RPM"
                })
            end
        end
    end

    -- WalkSpeed
    if State.walkSpeedEnabled and LocalPlayer.Character then
        local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum and not hum.Sit then
            hum.WalkSpeed = State.walkSpeedValue
        end
    end

    -- Nitro
    if State.nitroEnabled and State.nitroActive and myRoot and myBike:GetAttribute("State") == "Riding" then
        myRoot.AssemblyLinearVelocity = myRoot.AssemblyLinearVelocity + (myRoot.CFrame.LookVector * State.nitroStrength * dt * 2.5)
    end

    -- Bike Fly
    if State.bikeFly and myRoot and myBike:GetAttribute("State") == "Riding" then
        myRoot.Anchored = true
        local cam = workspace.CurrentCamera
        local moveDir = Vector3.zero
        local walkVec = (Mods.RiderInput and Mods.RiderInput.walk()) or Vector2.zero
        if cam then
            moveDir = (cam.CFrame.LookVector * walkVec.Y) + (cam.CFrame.RightVector * walkVec.X)
        end
        if moveDir.Magnitude > 0 then
            moveDir = moveDir.Unit
        end
        local camYaw = cam and select(2, cam.CFrame:ToEulerAnglesYXZ()) or 0
        myRoot.CFrame = CFrame.new(myRoot.Position + moveDir * State.bikeFlySpeed * dt) * CFrame.Angles(0, camYaw, 0)
        myRoot.AssemblyLinearVelocity = Vector3.zero
    end

    -- Auto Recover
    if State.autoRecover and myBike and myBike:GetAttribute("State") == "Crashed" and (now - lastRecoverAt > 2) then
        lastRecoverAt = now
        local dbg = getDebugFunc()
        if dbg then pcall(function() dbg:Invoke("do", "Recover") end) end
    end

    -- Auto Ride & Controles Automáticos
    if Mods.RiderInput then
        if State.autoRide and myRoot and myBike:GetAttribute("State") == "Riding" and Mods.Highway then
            local s = Mods.Highway.project(myRoot.Position)
            local targetLane = State.autoRideLane

            if State.autoRideWeave and Mods.Traffic and Mods.Traffic.cars then
                local currentLaneLat = Mods.Highway.laneLat(targetLane)
                for _, car in pairs(Mods.Traffic.cars) do
                    if car.s and car.lat then
                        local aheadDist = Mods.Highway.ahead(s, car.s)
                        if aheadDist > 0 and aheadDist < 140 and math.abs(car.lat - currentLaneLat) < 8.5 then
                            targetLane = (targetLane < 4) and (targetLane + 1) or (targetLane - 1)
                            break
                        end
                    end
                end
            end

            local desiredLat = Mods.Highway.laneLat(targetLane)
            local _, roadForward = Mods.Highway.axes(s + 35)
            local targetPos = (Mods.Highway.frame(s + 35, desiredLat)).Position
            local toTarget = (targetPos - myRoot.Position) * Vector3.new(1, 0, 1)
            local localDir = myRoot.CFrame:VectorToObjectSpace(toTarget.Magnitude > 0.1 and toTarget.Unit or roadForward)
            local steerCmd = math.clamp(localDir.X * 2.4, -1, 1)

            local currentKmh = (myRoot.AssemblyLinearVelocity.Magnitude / 4.44) * 3.6
            local throttleCmd = (currentKmh < State.autoRideTargetKmh) and 1 or 0
            local brakeCmd = (currentKmh > State.autoRideTargetKmh + 15) and 0.4 or 0
            local curv = math.abs(Mods.Highway.curvature(s))
            local bodyCmd = (State.autoRideWheelie and curv < 0.0015 and currentKmh > 60 and currentKmh < State.autoRideTargetKmh) and 0.85 or 0

            Mods.RiderInput.override({
                throttle = throttleCmd,
                steer = steerCmd,
                brakeFront = brakeCmd,
                brakeRear = brakeCmd * 0.5,
                body = bodyCmd,
                tuck = (currentKmh > 160 and bodyCmd == 0)
            })
        elseif State.autoGas or State.autoWheelie or State.autoStoppie or State.autoBurnout then
            local baseRead = Mods.RiderInput.last()
            Mods.RiderInput.override({
                throttle = (State.autoGas or State.autoWheelie or State.autoBurnout) and 1 or baseRead.throttle,
                steer = baseRead.steer,
                brakeFront = (State.autoStoppie or State.autoBurnout) and 1 or baseRead.brakeFront,
                brakeRear = baseRead.brakeRear,
                body = State.autoWheelie and 1 or (State.autoStoppie and -1 or baseRead.body),
                tuck = baseRead.tuck
            })
        end
    end

    -- Auto Punch
    if State.autoPunch and myRoot and myBike:GetAttribute("State") == "Riding" and (now - lastPunchAt > 0.35) then
        if Mods.Traffic and Mods.Traffic.cars then
            for _, car in pairs(Mods.Traffic.cars) do
                if car.cf and (car.cf.Position - myRoot.Position).Magnitude < (State.longReach and State.longReachValue + 10 or 18) then
                    if not car[-1] or not car[1] then
                        lastPunchAt = now
                        local dbg = getDebugFunc()
                        if dbg then pcall(function() dbg:Invoke("do", "Punch") end) end
                        break
                    end
                end
            end
        end
    end

    -- ESP Pilotos
    if State.espBike then
        for bike, data in pairs(State.bikeEspObjects) do
            if not bike or not bike.Parent then
                if data.gui then data.gui:Destroy() end
                State.bikeEspObjects[bike] = nil
            else
                local root = bike.PrimaryPart or bike:FindFirstChildWhichIsA("BasePart")
                if root then
                    if not data.gui.Adornee then data.gui.Adornee = root end
                    if State.espShowSpeed then
                        local kmh = math.floor((root.AssemblyLinearVelocity.Magnitude / data.studsPerMeter) * 3.6)
                        data.label.Text = string.format("%s\n[%s]\n%d KM/H", data.playerName, data.bikeName, kmh)
                    else
                        data.label.Text = string.format("%s\n[%s]", data.playerName, data.bikeName)
                    end
                end
            end
        end
    end

    -- Player Chams
    if State.playerChams then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then
                if not State.playerChamsObjects[plr] or not State.playerChamsObjects[plr].Parent then
                    local hl = Instance.new("Highlight")
                    hl.FillColor = Color3.fromRGB(0, 200, 255)
                    hl.OutlineColor = Color3.new(1, 1, 1)
                    hl.FillTransparency = 0.5
                    hl.Adornee = plr.Character
                    hl.Parent = plr.Character
                    State.playerChamsObjects[plr] = hl
                end
            end
        end
    end

    -- Traffic ESP & Show Mirrors
    local qrTraffic = workspace:FindFirstChild("QRTraffic")
    if qrTraffic then
        for _, carModel in ipairs(qrTraffic:GetChildren()) do
            if State.trafficEsp then
                if not State.trafficEspObjects[carModel] then
                    local mainPart = carModel:FindFirstChild("Paint") or carModel:FindFirstChildWhichIsA("BasePart")
                    if mainPart then
                        local bb = Instance.new("BillboardGui")
                        bb.AlwaysOnTop = true
                        bb.Size = UDim2.new(0, 140, 0, 36)
                        bb.StudsOffset = Vector3.new(0, 4, 0)
                        bb.Adornee = mainPart
                        bb.Parent = carModel

                        local lbl = Instance.new("TextLabel")
                        lbl.Size = UDim2.new(1, 0, 1, 0)
                        lbl.BackgroundTransparency = 1
                        lbl.TextColor3 = Color3.fromRGB(255, 200, 50)
                        lbl.TextStrokeTransparency = 0.2
                        lbl.Font = Enum.Font.GothamBold
                        lbl.TextSize = 11
                        lbl.Text = carModel.Name
                        lbl.Parent = bb
                        State.trafficEspObjects[carModel] = bb
                    end
                end
            end

            if State.showMirrors then
                for _, mName in ipairs({"MirrorL", "MirrorR"}) do
                    local mirrorPart = carModel:FindFirstChild(mName)
                    if mirrorPart and mirrorPart:IsA("BasePart") then
                        if mirrorPart.Transparency < 0.9 then
                            if not State.mirrorHighlights[mirrorPart] then
                                local hl = Instance.new("Highlight")
                                hl.FillColor = Color3.fromRGB(255, 230, 0)
                                hl.OutlineColor = Color3.new(1, 1, 1)
                                hl.FillTransparency = 0.2
                                hl.Adornee = mirrorPart
                                hl.Parent = mirrorPart
                                State.mirrorHighlights[mirrorPart] = hl
                            end
                        elseif State.mirrorHighlights[mirrorPart] then
                            State.mirrorHighlights[mirrorPart]:Destroy()
                            State.mirrorHighlights[mirrorPart] = nil
                        end
                    end
                end
            end
        end
    end

    -- Find My Bike
    if State.findMyBike then
        if myBike and myRoot then
            if not State.myBikeMarker then
                local bb = Instance.new("BillboardGui")
                bb.AlwaysOnTop = true
                bb.Size = UDim2.new(0, 180, 0, 44)
                bb.StudsOffset = Vector3.new(0, 4.5, 0)
                bb.Adornee = myRoot
                bb.Parent = myBike

                local lbl = Instance.new("TextLabel")
                lbl.Size = UDim2.new(1, 0, 1, 0)
                lbl.BackgroundTransparency = 1
                lbl.TextColor3 = Color3.fromRGB(80, 255, 120)
                lbl.TextStrokeTransparency = 0.2
                lbl.Font = Enum.Font.GothamBlack
                lbl.TextSize = 13
                lbl.Parent = bb

                local hl = Instance.new("Highlight")
                hl.FillColor = Color3.fromRGB(80, 255, 120)
                hl.OutlineColor = Color3.new(1, 1, 1)
                hl.FillTransparency = 0.65
                hl.Adornee = myBike
                hl.Parent = myBike

                State.myBikeMarker = { bb = bb, lbl = lbl, hl = hl }
            end
            local charRoot = LocalPlayer.Character and LocalPlayer.Character.PrimaryPart
            local dist = charRoot and math.floor((charRoot.Position - myRoot.Position).Magnitude / 4.44) or 0
            State.myBikeMarker.lbl.Text = string.format("MINHA MOTO\n[%dm]", dist)
        end
    end

    -- Personalização da Moto
    if myBike and myRoot then
        if State.nonstopFlames or State.customFlame then
            local exhaust = myRoot:FindFirstChild("Exhaust")
            if exhaust then
                for _, obj in ipairs(exhaust:GetChildren()) do
                    if obj:IsA("ParticleEmitter") then
                        if State.nonstopFlames then
                            obj.Rate = 85
                            obj.Enabled = true
                        end
                        if State.customFlame then
                            obj.Color = ColorSequence.new(State.customFlameColor)
                        end
                    end
                end
            end
        end

        if State.underglow or State.rainbowUnderglow then
            local light = myRoot:FindFirstChild("MotoHubUnderglow")
            if not light then
                light = Instance.new("PointLight")
                light.Name = "MotoHubUnderglow"
                light.Range = 14
                light.Brightness = 3
                light.Parent = myRoot
            end
            light.Color = State.rainbowUnderglow and rgbColor or State.underglowColor
        end

        if State.customPaint or State.rainbowPaint then
            local visual = myBike:FindFirstChild("Visual")
            local body = visual and visual:FindFirstChild("Body")
            if body then
                local paintCol = State.rainbowPaint and rgbColor or State.customPaintColor
                for _, part in ipairs(body:GetDescendants()) do
                    if part:IsA("BasePart") and part.Name ~= "Windscreen" and not part:GetAttribute("Lamp") then
                        if not State.originalBikeColors[part] then
                            State.originalBikeColors[part] = part.Color
                        end
                        part.Color = paintCol
                    end
                end
            end
        end

        if State.bikeTrail and #State.bikeTrailObjects == 0 then
            local a0 = Instance.new("Attachment", myRoot)
            a0.Position = Vector3.new(0, 0.5, 2)
            local a1 = Instance.new("Attachment", myRoot)
            a1.Position = Vector3.new(0, -0.5, 2)
            local tr = Instance.new("Trail")
            tr.Attachment0 = a0
            tr.Attachment1 = a1
            tr.Lifetime = 0.6
            tr.Color = ColorSequence.new(rgbColor)
            tr.Parent = myRoot
            table.insert(State.bikeTrailObjects, a0)
            table.insert(State.bikeTrailObjects, a1)
            table.insert(State.bikeTrailObjects, tr)
        end
    end

    if State.lockTime then
        Lighting.ClockTime = State.lockTimeHour
    end
    if State.noFog then
        Lighting.FogEnd = 100000
    end
    local cam = workspace.CurrentCamera
    if cam and State.customFOV then
        cam.FieldOfView = State.customFOVValue
    end
    if State.customZoom then
        LocalPlayer.CameraMaxZoomDistance = State.customZoomValue
    end
end)
