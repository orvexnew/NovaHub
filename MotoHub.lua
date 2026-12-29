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

local HighwayMod = getSharedModule("Highway")
local TrafficMod = getClientModule("Traffic")
local MirrorsMod = getClientModule("Mirrors")
local RiderInputMod = getClientModule("RiderInput")
local BikeViewMod = getClientModule("BikeView")
local BikeDriverMod = getClientModule("BikeDriver")
local CrashScreenMod = getClientModule("CrashScreen")
local SettingsMod = getClientModule("Settings")
local GraphicsMod = getClientModule("Graphics")

local function deepCopy(t)
    if type(t) ~= "table" then return t end
    local copy = {}
    for k, v in pairs(t) do
        copy[k] = deepCopy(v)
    end
    return copy
end

local OriginalConfigs = {}
local BikeListNames = {}
local DisplayToIdMap = {}

for id, info in pairs(BikeNamesModule.Bikes) do
    local displayName = info.Display or id
    table.insert(BikeListNames, displayName)
    DisplayToIdMap[displayName] = id
end
table.sort(BikeListNames)

local function getBikeData(moduleScript)
    local ok, data = pcall(require, moduleScript)
    if not ok or type(data) ~= "table" then return nil end
    if not OriginalConfigs[moduleScript.Name] then
        OriginalConfigs[moduleScript.Name] = deepCopy(data)
    end
    return data, OriginalConfigs[moduleScript.Name]
end

for _, mod in ipairs(BikesConfigFolder:GetChildren()) do
    if mod:IsA("ModuleScript") then
        getBikeData(mod)
    end
end

-- Variáveis de Estado
local currentPowerMult = 1
local currentTopSpeedMult = 1
local nitroEnabled = false
local nitroStrength = 60
local nitroActive = false
local autoGasEnabled = false

local currentGripMult = 1
local currentBrakeMult = 1
local currentLeanAngle = 48
local currentAgilityMult = 1

local wheelieAnyBike = false
local autoWheelie = false
local autoStoppie = false
local autoBurnout = false

local bikeFlyEnabled = false
local bikeFlySpeed = 80
local bikeJumpEnabled = false
local bikeJumpPower = 45
local lowGravityEnabled = false
local defaultGravity = workspace.Gravity

local noCrashEnabled = false
local ghostTrafficEnabled = false
local autoRecoverEnabled = false
local noDeathScreenEnabled = false
local noCameraShakeEnabled = false
local origHeadBob = SettingsMod and SettingsMod.HeadBob or 2

local walkSpeedEnabled = false
local walkSpeedValue = 16
local noclipEnabled = false

local autoRideEnabled = false
local autoRideTargetKmh = 140
local autoRideLane = 2
local autoRideWeave = true
local autoRideWheelie = false

local autoPunchEnabled = false
local longReachEnabled = false
local longReachValue = 12
local origReach = MirrorsMod and MirrorsMod.Tuning.Reach or 1.35
local origTouch = MirrorsMod and MirrorsMod.Tuning.Touch or 0.85
local antiAfkEnabled = false

local espBikeEnabled = false
local espShowSpeed = false
local playerChamsEnabled = false
local trafficEspEnabled = false
local showMirrorsEnabled = false
local findMyBikeEnabled = false

local bikeEspObjects = {}
local playerChamsObjects = {}
local trafficEspObjects = {}
local mirrorHighlights = {}
local myBikeMarker = nil

local nonstopFlamesEnabled = false
local customFlameEnabled = false
local customFlameColor = Color3.fromRGB(255, 120, 30)

local underglowEnabled = false
local rainbowUnderglowEnabled = false
local underglowColor = Color3.fromRGB(0, 170, 255)

local customPaintEnabled = false
local rainbowPaintEnabled = false
local customPaintColor = Color3.fromRGB(255, 40, 40)
local originalBikeColors = {}

local bikeTrailEnabled = false
local bikeTrailObjects = {}

local spoofedStatsBikeId = "Original"
local spoofedSoundBikeId = "Original"
local speedoSpoofEnabled = false
local speedoSpoofMult = 1.5

local lockTimeEnabled = false
local lockTimeHour = 12
local noFogEnabled = false
local origFogEnd = Lighting.FogEnd

local customFOVEnabled = false
local customFOVValue = 70
local customZoomEnabled = false
local customZoomValue = 30

local function getMyBike()
    for _, bike in ipairs(BikesFolder:GetChildren()) do
        if bike:GetAttribute("OwnerId") == LocalPlayer.UserId or bike:GetAttribute("DriverId") == LocalPlayer.UserId then
            return bike
        end
    end
    return nil
end

local function applyAllBikeMods()
    local sourceStatsOrig = (spoofedStatsBikeId ~= "Original") and OriginalConfigs[spoofedStatsBikeId] or nil
    local sourceAudioOrig = (spoofedSoundBikeId ~= "Original") and OriginalConfigs[spoofedSoundBikeId] or nil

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
                            data.Engine.Torque[i][2] = pair[2] * currentPowerMult
                        end
                    end
                end
                if data.Transmission and base.Transmission then
                    local baseClutch = base.Transmission.ClutchCapacity or 260
                    local baseFinal = base.Transmission.Final or 2.5
                    data.Transmission.ClutchCapacity = baseClutch * math.max(1, currentPowerMult * 1.25)
                    data.Transmission.Final = baseFinal / currentTopSpeedMult
                end

                -- Velocidade Final e Troca de Marcha
                local baseRedline = (base.Engine and base.Engine.Redline) or 14500
                local newRedline = math.floor(baseRedline * currentTopSpeedMult)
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
                    data.Transmission.AutoUpRPMLight = math.floor(baseLight * currentTopSpeedMult)
                end

                -- Dirigibilidade
                if data.Tires and base.Tires then
                    if data.Tires.Front and base.Tires.Front then
                        data.Tires.Front.Grip = (base.Tires.Front.Grip or 1.2) * currentGripMult
                    end
                    if data.Tires.Rear and base.Tires.Rear then
                        data.Tires.Rear.Grip = (base.Tires.Rear.Grip or 1.3) * currentGripMult
                    end
                end
                if data.Brakes and base.Brakes then
                    data.Brakes.FrontTorque = (base.Brakes.FrontTorque or 1100) * currentBrakeMult
                    data.Brakes.RearTorque = (base.Brakes.RearTorque or 550) * currentBrakeMult
                end
                if data.Handling and base.Handling then
                    data.Handling.MaxLean = currentLeanAngle
                    data.Handling.Agility = (base.Handling.Agility or 6) * currentAgilityMult
                    data.Handling.AgilityFast = (base.Handling.AgilityFast or 4.5) * currentAgilityMult
                end
                if data.Aero and base.Aero then
                    local baseWing = base.Aero.FrontWing or 0.05
                    data.Aero.FrontWing = baseWing + (currentPowerMult - 1) * 0.12
                end

                -- Manobras
                if data.Stunts then
                    data.Stunts.Wheelie = wheelieAnyBike and true or (orig.Stunts and orig.Stunts.Wheelie)
                    data.Stunts.Stoppie = wheelieAnyBike and true or (orig.Stunts and orig.Stunts.Stoppie)
                end
            end
        end
    end

    -- Atualiza atributo Bike para o FleetMix/H2DragAudio trocar o ronco contínuo
    local myBike = getMyBike()
    if myBike then
        if not myBike:GetAttribute("OriginalBikeId") then
            myBike:SetAttribute("OriginalBikeId", myBike:GetAttribute("Bike"))
        end
        local realId = myBike:GetAttribute("OriginalBikeId")
        if spoofedSoundBikeId ~= "Original" then
            myBike:SetAttribute("Bike", spoofedSoundBikeId)
        else
            myBike:SetAttribute("Bike", realId)
        end
    end
end

-- Hooks no Cliente
if BikeDriverMod and BikeDriverMod.step then
    local oldStep = BikeDriverMod.step
    BikeDriverMod.step = function(self, dt, input)
        if noCrashEnabled and self and self.sim then
            self.sim.crash = nil
            self.grace = 1
        end
        local res = oldStep(self, dt, input)
        if noCrashEnabled and self and self.sim then
            self.sim.crash = nil
        end
        return res
    end
end

if CrashScreenMod then
    local oldShow = CrashScreenMod.show
    local oldFatal = CrashScreenMod.fatal
    CrashScreenMod.show = function(...)
        if noDeathScreenEnabled then
            local pg = LocalPlayer:FindFirstChild("PlayerGui")
            local cs = pg and pg:FindFirstChild("QRCrashScreen")
            if cs then cs.Enabled = false end
            return
        end
        return oldShow(...)
    end
    CrashScreenMod.fatal = function(...)
        if noDeathScreenEnabled then return false end
        return oldFatal(...)
    end
end

if TrafficMod then
    local oldTouch = TrafficMod.touch
    local oldSolid = TrafficMod.solid
    TrafficMod.touch = function(...)
        if ghostTrafficEnabled then return nil end
        return oldTouch(...)
    end
    TrafficMod.solid = function(...)
        if ghostTrafficEnabled then return end
        return oldSolid(...)
    end
end

if BikeViewMod then
    local oldInstruments = BikeViewMod.instruments
    BikeViewMod.instruments = function(self, dt)
        local realSpeed = self.speed
        if speedoSpoofEnabled then
            self.speed = realSpeed * speedoSpoofMult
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
    nitroActive = true
    nitroBtn.BackgroundColor3 = Color3.fromRGB(40, 200, 90)
end)
nitroBtn.MouseButton1Up:Connect(function()
    nitroActive = false
    nitroBtn.BackgroundColor3 = Color3.fromRGB(220, 45, 45)
end)

UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.LeftShift and nitroEnabled then
        nitroActive = true
    elseif input.KeyCode == Enum.KeyCode.Space and bikeJumpEnabled then
        local myBike = getMyBike()
        local root = myBike and myBike:FindFirstChild("Root")
        if root and myBike:GetAttribute("State") == "Riding" then
            root.AssemblyLinearVelocity = root.AssemblyLinearVelocity + Vector3.new(0, bikeJumpPower, 0)
        end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.LeftShift then
        nitroActive = false
    end
end)

UserInputService.JumpRequest:Connect(function()
    if bikeJumpEnabled then
        local myBike = getMyBike()
        local root = myBike and myBike:FindFirstChild("Root")
        if root and myBike:GetAttribute("State") == "Riding" then
            root.AssemblyLinearVelocity = root.AssemblyLinearVelocity + Vector3.new(0, bikeJumpPower, 0)
        end
    end
end)

-- Anti AFK
LocalPlayer.Idled:Connect(function()
    if antiAfkEnabled then
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end
end)

-- Funções ESP
local function createBikeESP(bikeModel)
    if not bikeModel:IsA("Model") or bikeEspObjects[bikeModel] then return end
    if bikeModel:GetAttribute("OwnerId") == LocalPlayer.UserId then return end

    local playerName = bikeModel.Name:match("^([^_]+)") or "Piloto"
    local bikeId = bikeModel:GetAttribute("OriginalBikeId") or bikeModel:GetAttribute("Bike") or bikeModel.Name:match("_(.+)$")
    local bikeDisplayName = (bikeId and BikeNamesModule.of(bikeId)) or tostring(bikeId or "Moto")
    local studsPerMeter = (bikeId and OriginalConfigs[bikeId] and OriginalConfigs[bikeId].Geometry and OriginalConfigs[bikeId].Geometry.StudsPerMeter) or 4.44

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

    bikeEspObjects[bikeModel] = { gui = bb, label = lbl, playerName = playerName, bikeName = bikeDisplayName, studsPerMeter = studsPerMeter }
end

BikesFolder.ChildAdded:Connect(function(child)
    if espBikeEnabled then
        task.wait(0.25)
        createBikeESP(child)
    end
end)

BikesFolder.ChildRemoved:Connect(function(child)
    if bikeEspObjects[child] then
        if bikeEspObjects[child].gui then bikeEspObjects[child].gui:Destroy() end
        bikeEspObjects[child] = nil
    end
end)

-- Interface Rayfield Gen2
local Window = Rayfield:CreateWindow({
    name = "Moto Hub",
    subtitle = "Quiet Riders",
    sidebarLayout = not isTouchDevice,
    theme = "default"
})

-- ABA 1: INFORMAÇÕES
local TabInfo = Window:CreateTab({ name = "Informações", icon = "lucide:info" })
TabInfo:CreateSection({ name = "Status da Moto Atual" })

local lblBikeName = TabInfo:CreateLabel({ text = "Moto Atual: Nenhuma" })
local lblBikeState = TabInfo:CreateLabel({ text = "Estado: A pé | Motor: Desligado" })
local lblBikeStats = TabInfo:CreateLabel({ text = "Velocidade: 0 KM/H | Redline: 0 RPM" })

TabInfo:CreateSection({ name = "Manutenção" })
TabInfo:CreateButton({
    name = "Restaurar Configurações Originais",
    description = "Reseta potência, velocidade, aderência e som da moto",
    callback = function()
        currentPowerMult = 1
        currentTopSpeedMult = 1
        currentGripMult = 1
        currentBrakeMult = 1
        currentLeanAngle = 48
        currentAgilityMult = 1
        wheelieAnyBike = false
        spoofedStatsBikeId = "Original"
        spoofedSoundBikeId = "Original"
        applyAllBikeMods()
    end
})

-- ABA 2: MOTO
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
        currentPowerMult = val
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
        currentTopSpeedMult = val
        applyAllBikeMods()
    end
})

TabMoto:CreateToggle({
    name = "Nitro (Shift / Botão Mobile)",
    description = "Aplica impulso extra enquanto segura Shift ou o botão na tela",
    value = false,
    callback = function(state)
        nitroEnabled = state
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
        nitroStrength = val
    end
})

TabMoto:CreateToggle({
    name = "Auto Gas (Acelerador Automático)",
    description = "Mantém o acelerador pressionado continuamente",
    value = false,
    callback = function(state)
        autoGasEnabled = state
        if not state and RiderInputMod then
            RiderInputMod.override(nil)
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
        currentGripMult = val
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
        currentBrakeMult = val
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
        currentLeanAngle = val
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
        currentAgilityMult = val
        applyAllBikeMods()
    end
})

TabMoto:CreateSection({ name = "Manobras" })
TabMoto:CreateToggle({
    name = "Wheelie Any Bike (Grau em Qualquer Moto)",
    description = "Libera empinar e RL em motos de arrancada/Drag",
    value = false,
    callback = function(state)
        wheelieAnyBike = state
        applyAllBikeMods()
    end
})

TabMoto:CreateToggle({
    name = "Auto Wheelie (Empinar Automático)",
    value = false,
    callback = function(state)
        autoWheelie = state
        if not state and RiderInputMod then RiderInputMod.override(nil) end
    end
})

TabMoto:CreateToggle({
    name = "Auto Stoppie (RL Automático)",
    value = false,
    callback = function(state)
        autoStoppie = state
        if not state and RiderInputMod then RiderInputMod.override(nil) end
    end
})

TabMoto:CreateToggle({
    name = "Auto Burnout (Borrachão)",
    value = false,
    callback = function(state)
        autoBurnout = state
        if not state and RiderInputMod then RiderInputMod.override(nil) end
    end
})

TabMoto:CreateSection({ name = "Ar & Voo" })
TabMoto:CreateToggle({
    name = "Bike Fly (Voar com a Moto)",
    value = false,
    callback = function(state)
        bikeFlyEnabled = state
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
        bikeFlySpeed = val
    end
})

TabMoto:CreateToggle({
    name = "Bike Jump (Pulo com a Moto)",
    value = false,
    callback = function(state)
        bikeJumpEnabled = state
    end
})

TabMoto:CreateToggle({
    name = "Low Gravity (Gravidade Baixa)",
    value = false,
    callback = function(state)
        lowGravityEnabled = state
        workspace.Gravity = state and 65 or defaultGravity
    end
})

TabMoto:CreateSection({ name = "Proteção" })
TabMoto:CreateToggle({
    name = "No Crash (Não Cair)",
    value = false,
    callback = function(state)
        noCrashEnabled = state
    end
})

TabMoto:CreateToggle({
    name = "Ghost Traffic (Atravessar Tráfego)",
    description = "Ignora colisões com os carros da rodovia",
    value = false,
    callback = function(state)
        ghostTrafficEnabled = state
    end
})

TabMoto:CreateToggle({
    name = "Auto Recover (Levantar Automático)",
    description = "Reseta a moto automaticamente se você cair",
    value = false,
    callback = function(state)
        autoRecoverEnabled = state
    end
})

TabMoto:CreateToggle({
    name = "No Death Screen (Sem Tela Preta)",
    value = false,
    callback = function(state)
        noDeathScreenEnabled = state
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
        noCameraShakeEnabled = state
        if SettingsMod then
            SettingsMod.HeadBob = state and 0 or origHeadBob
        end
    end
})

TabMoto:CreateSection({ name = "Personagem" })
TabMoto:CreateToggle({
    name = "Ativar WalkSpeed Customizado",
    value = false,
    callback = function(state)
        walkSpeedEnabled = state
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
        walkSpeedValue = val
    end
})

TabMoto:CreateToggle({
    name = "Noclip (Atravessar Paredes a Pé)",
    value = false,
    callback = function(state)
        noclipEnabled = state
    end
})

-- ABA 3: AUTO
local TabAuto = Window:CreateTab({ name = "Auto", icon = "lucide:bot" })

TabAuto:CreateSection({ name = "Piloto Automático (Auto Ride)" })
TabAuto:CreateToggle({
    name = "Ativar Auto Ride",
    description = "Pilota automaticamente pela rodovia desviando do tráfego",
    value = false,
    callback = function(state)
        autoRideEnabled = state
        if not state and RiderInputMod then
            RiderInputMod.override(nil)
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
        autoRideTargetKmh = val
    end
})

TabAuto:CreateSlider({
    name = "Faixa Preferida (Lane)",
    range = { 1, 4 },
    increment = 1,
    value = 2,
    callback = function(val)
        autoRideLane = val
    end
})

TabAuto:CreateToggle({
    name = "Desviar de Carros (Weave)",
    description = "Troca de faixa automaticamente quando há tráfego à frente",
    value = true,
    callback = function(state)
        autoRideWeave = state
    end
})

TabAuto:CreateToggle({
    name = "Empinar nas Retas (Wheelie On Straights)",
    value = false,
    callback = function(state)
        autoRideWheelie = state
    end
})

TabAuto:CreateSection({ name = "Retrovisores" })
TabAuto:CreateToggle({
    name = "Auto Punch (Quebrar Retrovisores)",
    description = "Soca automaticamente os retrovisores ao passar pelos carros",
    value = false,
    callback = function(state)
        autoPunchEnabled = state
    end
})

TabAuto:CreateToggle({
    name = "Long Reach (Alcance Longo)",
    description = "Aumenta a distância para acertar os retrovisores",
    value = false,
    callback = function(state)
        longReachEnabled = state
        if MirrorsMod and MirrorsMod.Tuning then
            MirrorsMod.Tuning.Reach = state and longReachValue or origReach
            MirrorsMod.Tuning.Touch = state and (longReachValue * 0.7) or origTouch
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
        longReachValue = val
        if longReachEnabled and MirrorsMod and MirrorsMod.Tuning then
            MirrorsMod.Tuning.Reach = val
            MirrorsMod.Tuning.Touch = val * 0.7
        end
    end
})

TabAuto:CreateSection({ name = "Geral" })
TabAuto:CreateToggle({
    name = "Anti AFK",
    value = false,
    callback = function(state)
        antiAfkEnabled = state
    end
})

-- ABA 4: ESP
local TabESP = Window:CreateTab({ name = "ESP", icon = "lucide:eye" })

TabESP:CreateSection({ name = "Pilotos" })
TabESP:CreateToggle({
    name = "ESP Pilotos (Nome & Moto)",
    value = false,
    callback = function(state)
        espBikeEnabled = state
        if state then
            for _, bike in ipairs(BikesFolder:GetChildren()) do
                createBikeESP(bike)
            end
        else
            for _, data in pairs(bikeEspObjects) do
                if data.gui then data.gui:Destroy() end
            end
            table.clear(bikeEspObjects)
        end
    end
})

TabESP:CreateToggle({
    name = "Mostrar Velocidade (KM/H)",
    value = false,
    callback = function(state)
        espShowSpeed = state
    end
})

TabESP:CreateToggle({
    name = "Player Chams (Contorno nos Pilotos)",
    value = false,
    callback = function(state)
        playerChamsEnabled = state
        if not state then
            for _, hl in pairs(playerChamsObjects) do
                if hl then hl:Destroy() end
            end
            table.clear(playerChamsObjects)
        end
    end
})

TabESP:CreateSection({ name = "Estrada & Veículos" })
TabESP:CreateToggle({
    name = "Traffic ESP (Carros do Tráfego)",
    value = false,
    callback = function(state)
        trafficEspEnabled = state
        if not state then
            for _, bb in pairs(trafficEspObjects) do
                if bb then bb:Destroy() end
            end
            table.clear(trafficEspObjects)
        end
    end
})

TabESP:CreateToggle({
    name = "Show Mirrors (Destacar Retrovisores)",
    value = false,
    callback = function(state)
        showMirrorsEnabled = state
        if not state then
            for _, hl in pairs(mirrorHighlights) do
                if hl then hl:Destroy() end
            end
            table.clear(mirrorHighlights)
        end
    end
})

TabESP:CreateToggle({
    name = "Find My Bike (Localizar Minha Moto)",
    description = "Ative ou desative o marcador da sua moto quando quiser",
    value = false,
    callback = function(state)
        findMyBikeEnabled = state
        if not state and myBikeMarker then
            if myBikeMarker.bb then myBikeMarker.bb:Destroy() end
            if myBikeMarker.hl then myBikeMarker.hl:Destroy() end
            myBikeMarker = nil
        end
    end
})

-- ABA 5: PERSONALIZAÇÃO
local TabPers = Window:CreateTab({ name = "Personalização", icon = "lucide:palette" })

TabPers:CreateSection({ name = "Escapamento & Luzes" })
TabPers:CreateToggle({
    name = "Nonstop Flames (Fogo Contínuo)",
    value = false,
    callback = function(state)
        nonstopFlamesEnabled = state
    end
})

TabPers:CreateToggle({
    name = "Ativar Cor Personalizada das Chamas",
    value = false,
    callback = function(state)
        customFlameEnabled = state
    end
})

TabPers:CreateColorPicker({
    name = "Flame Color (Cor das Chamas)",
    color = Color3.fromRGB(255, 120, 30),
    callback = function(col)
        customFlameColor = col
    end
})

TabPers:CreateToggle({
    name = "Underglow (Neon Embaixo da Moto)",
    value = false,
    callback = function(state)
        underglowEnabled = state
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
        rainbowUnderglowEnabled = state
    end
})

TabPers:CreateColorPicker({
    name = "Cor do Underglow",
    color = Color3.fromRGB(0, 170, 255),
    callback = function(col)
        underglowColor = col
    end
})

TabPers:CreateSection({ name = "Pintura & Rastro" })
TabPers:CreateToggle({
    name = "Custom Paint (Pintura Personalizada)",
    value = false,
    callback = function(state)
        customPaintEnabled = state
        if not state then
            for part, col in pairs(originalBikeColors) do
                if part and part.Parent then part.Color = col end
            end
            table.clear(originalBikeColors)
        end
    end
})

TabPers:CreateToggle({
    name = "Rainbow Paint (Pintura RGB)",
    value = false,
    callback = function(state)
        rainbowPaintEnabled = state
    end
})

TabPers:CreateColorPicker({
    name = "Cor da Pintura",
    color = Color3.fromRGB(255, 40, 40),
    callback = function(col)
        customPaintColor = col
    end
})

TabPers:CreateToggle({
    name = "Bike Trail (Rastro na Moto)",
    value = false,
    callback = function(state)
        bikeTrailEnabled = state
        if not state then
            for _, obj in ipairs(bikeTrailObjects) do
                if obj and obj.Parent then obj:Destroy() end
            end
            table.clear(bikeTrailObjects)
        end
    end
})

TabPers:CreateSection({ name = "Spoofers" })
local dropdownOptions = { "Original" }
for _, name in ipairs(BikeListNames) do
    table.insert(dropdownOptions, name)
end

TabPers:CreateDropdown({
    name = "Bike Stats Spoofer (Usar Status)",
    description = "Copia motor, câmbio e física da moto escolhida (re-spawne a moto)",
    options = dropdownOptions,
    value = "Original",
    callback = function(selected)
        spoofedStatsBikeId = (selected == "Original") and "Original" or (DisplayToIdMap[selected] or "Original")
        applyAllBikeMods()
    end
})

TabPers:CreateDropdown({
    name = "Engine Sound Spoofer (Ronco)",
    description = "Troca o som do motor pelo da moto escolhida (re-spawne a moto)",
    options = dropdownOptions,
    value = "Original",
    callback = function(selected)
        spoofedSoundBikeId = (selected == "Original") and "Original" or (DisplayToIdMap[selected] or "Original")
        applyAllBikeMods()
    end
})

TabPers:CreateToggle({
    name = "Speedometer Spoofer (Falsificar Painel)",
    description = "Multiplica a velocidade exibida no velocímetro da moto",
    value = false,
    callback = function(state)
        speedoSpoofEnabled = state
    end
})

TabPers:CreateSlider({
    name = "Multiplicador do Velocímetro",
    range = { 0.5, 3.0 },
    increment = 0.1,
    value = 1.5,
    suffix = "x",
    callback = function(val)
        speedoSpoofMult = val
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
        lockTimeEnabled = state
    end
})

TabPers:CreateSlider({
    name = "Horário do Dia",
    range = { 0, 23 },
    increment = 1,
    value = 12,
    suffix = "h",
    callback = function(val)
        lockTimeHour = val
    end
})

TabPers:CreateToggle({
    name = "No Fog (Remover Neblina)",
    value = false,
    callback = function(state)
        noFogEnabled = state
        if not state then Lighting.FogEnd = origFogEnd end
    end
})

TabPers:CreateSection({ name = "Visuais & Câmera" })
TabPers:CreateToggle({
    name = "Ativar Field Of View (FOV)",
    value = false,
    callback = function(state)
        customFOVEnabled = state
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
        customFOVValue = val
    end
})

TabPers:CreateToggle({
    name = "Ativar Camera Zoom Livre",
    value = false,
    callback = function(state)
        customZoomEnabled = state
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
        customZoomValue = val
    end
})

-- Loops Principais
local lastRecoverAt = 0
local lastPunchAt = 0
local lastInfoUpdate = 0

RunService.Stepped:Connect(function()
    if noclipEnabled and LocalPlayer.Character then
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
    if now - lastInfoUpdate > 0.2 then
        lastInfoUpdate = now
        if myBike and myRoot then
            local realId = myBike:GetAttribute("OriginalBikeId") or myBike:GetAttribute("Bike") or "Desconhecida"
            local displayName = BikeNamesModule.of(realId) or realId
            local state = myBike:GetAttribute("State") or "Parada"
            local engineOn = myBike:GetAttribute("Engine") and "Ligado" or "Desligado"
            local cfg = OriginalConfigs[realId]
            local spm = (cfg and cfg.Geometry and cfg.Geometry.StudsPerMeter) or 4.44
            local kmh = math.floor((myRoot.AssemblyLinearVelocity.Magnitude / spm) * 3.6)
            local redline = math.floor(((cfg and cfg.Engine and cfg.Engine.Redline) or 14500) * currentTopSpeedMult)

            lblBikeName:Set("Moto Atual: " .. displayName .. " (" .. realId .. ")")
            lblBikeState:Set("Estado: " .. state .. " | Motor: " .. engineOn)
            lblBikeStats:Set(string.format("Velocidade: %d KM/H | Corte: %d RPM", kmh, redline))
        else
            lblBikeName:Set("Moto Atual: Nenhuma spawnada")
            lblBikeState:Set("Estado: A pé | Motor: Desligado")
            lblBikeStats:Set("Velocidade: 0 KM/H | Redline: 0 RPM")
        end
    end

    -- WalkSpeed
    if walkSpeedEnabled and LocalPlayer.Character then
        local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum and not hum.Sit then
            hum.WalkSpeed = walkSpeedValue
        end
    end

    -- Nitro
    if nitroEnabled and nitroActive and myRoot and myBike:GetAttribute("State") == "Riding" then
        myRoot.AssemblyLinearVelocity = myRoot.AssemblyLinearVelocity + (myRoot.CFrame.LookVector * nitroStrength * dt * 2.5)
    end

    -- Bike Fly
    if bikeFlyEnabled and myRoot and myBike:GetAttribute("State") == "Riding" then
        myRoot.Anchored = true
        local cam = workspace.CurrentCamera
        local moveDir = Vector3.zero
        local walkVec = RiderInputMod and RiderInputMod.walk() or Vector2.zero
        if cam then
            moveDir = (cam.CFrame.LookVector * walkVec.Y) + (cam.CFrame.RightVector * walkVec.X)
        end
        if moveDir.Magnitude > 0 then
            moveDir = moveDir.Unit
        end
        local camYaw = cam and select(2, cam.CFrame:ToEulerAnglesYXZ()) or 0
        myRoot.CFrame = CFrame.new(myRoot.Position + moveDir * bikeFlySpeed * dt) * CFrame.Angles(0, camYaw, 0)
        myRoot.AssemblyLinearVelocity = Vector3.zero
    end

    -- Auto Recover
    if autoRecoverEnabled and myBike and myBike:GetAttribute("State") == "Crashed" and (now - lastRecoverAt > 2) then
        lastRecoverAt = now
        local dbg = getDebugFunc()
        if dbg then pcall(function() dbg:Invoke("do", "Recover") end) end
    end

    -- Auto Ride & Controles Automáticos via RiderInput.override
    if RiderInputMod then
        if autoRideEnabled and myRoot and myBike:GetAttribute("State") == "Riding" and HighwayMod then
            local s, lat = HighwayMod.project(myRoot.Position)
            local targetLane = autoRideLane

            -- Weave (desvio automático de carros na mesma faixa)
            if autoRideWeave and TrafficMod and TrafficMod.cars then
                local currentLaneLat = HighwayMod.laneLat(targetLane)
                for _, car in pairs(TrafficMod.cars) do
                    if car.s and car.lat then
                        local aheadDist = HighwayMod.ahead(s, car.s)
                        if aheadDist > 0 and aheadDist < 140 and math.abs(car.lat - currentLaneLat) < 8.5 then
                            targetLane = (targetLane < 4) and (targetLane + 1) or (targetLane - 1)
                            break
                        end
                    end
                end
            end

            local desiredLat = HighwayMod.laneLat(targetLane)
            local _, roadForward, roadRight = HighwayMod.axes(s + 35)
            local targetPos = (HighwayMod.frame(s + 35, desiredLat)).Position
            local toTarget = (targetPos - myRoot.Position) * Vector3.new(1, 0, 1)
            local localDir = myRoot.CFrame:VectorToObjectSpace(toTarget.Magnitude > 0.1 and toTarget.Unit or roadForward)
            local steerCmd = math.clamp(localDir.X * 2.4, -1, 1)

            local currentKmh = (myRoot.AssemblyLinearVelocity.Magnitude / 4.44) * 3.6
            local throttleCmd = (currentKmh < autoRideTargetKmh) and 1 or 0
            local brakeCmd = (currentKmh > autoRideTargetKmh + 15) and 0.4 or 0
            local curv = math.abs(HighwayMod.curvature(s))
            local bodyCmd = (autoRideWheelie and curv < 0.0015 and currentKmh > 60 and currentKmh < autoRideTargetKmh) and 0.85 or 0

            RiderInputMod.override({
                throttle = throttleCmd,
                steer = steerCmd,
                brakeFront = brakeCmd,
                brakeRear = brakeCmd * 0.5,
                body = bodyCmd,
                tuck = (currentKmh > 160 and bodyCmd == 0)
            })
        elseif autoGasEnabled or autoWheelie or autoStoppie or autoBurnout then
            local baseRead = RiderInputMod.last()
            RiderInputMod.override({
                throttle = (autoGasEnabled or autoWheelie or autoBurnout) and 1 or baseRead.throttle,
                steer = baseRead.steer,
                brakeFront = (autoStoppie or autoBurnout) and 1 or baseRead.brakeFront,
                brakeRear = baseRead.brakeRear,
                body = autoWheelie and 1 or (autoStoppie and -1 or baseRead.body),
                tuck = baseRead.tuck
            })
        end
    end

    -- Auto Punch
    if autoPunchEnabled and myRoot and myBike:GetAttribute("State") == "Riding" and (now - lastPunchAt > 0.35) then
        if TrafficMod and TrafficMod.cars then
            for _, car in pairs(TrafficMod.cars) do
                if car.cf and (car.cf.Position - myRoot.Position).Magnitude < (longReachEnabled and longReachValue + 10 or 18) then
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
    if espBikeEnabled then
        for bike, data in pairs(bikeEspObjects) do
            if not bike or not bike.Parent then
                if data.gui then data.gui:Destroy() end
                bikeEspObjects[bike] = nil
            else
                local root = bike.PrimaryPart or bike:FindFirstChildWhichIsA("BasePart")
                if root then
                    if not data.gui.Adornee then data.gui.Adornee = root end
                    if espShowSpeed then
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
    if playerChamsEnabled then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then
                if not playerChamsObjects[plr] or not playerChamsObjects[plr].Parent then
                    local hl = Instance.new("Highlight")
                    hl.FillColor = Color3.fromRGB(0, 200, 255)
                    hl.OutlineColor = Color3.new(1, 1, 1)
                    hl.FillTransparency = 0.5
                    hl.Adornee = plr.Character
                    hl.Parent = plr.Character
                    playerChamsObjects[plr] = hl
                end
            end
        end
    end

    -- Traffic ESP & Show Mirrors
    local qrTraffic = workspace:FindFirstChild("QRTraffic")
    if qrTraffic then
        for _, carModel in ipairs(qrTraffic:GetChildren()) do
            if trafficEspEnabled then
                if not trafficEspObjects[carModel] then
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
                        trafficEspObjects[carModel] = bb
                    end
                end
            end

            if showMirrorsEnabled then
                for _, mName in ipairs({"MirrorL", "MirrorR"}) do
                    local mirrorPart = carModel:FindFirstChild(mName)
                    if mirrorPart and mirrorPart:IsA("BasePart") then
                        if mirrorPart.Transparency < 0.9 then
                            if not mirrorHighlights[mirrorPart] then
                                local hl = Instance.new("Highlight")
                                hl.FillColor = Color3.fromRGB(255, 230, 0)
                                hl.OutlineColor = Color3.new(1, 1, 1)
                                hl.FillTransparency = 0.2
                                hl.Adornee = mirrorPart
                                hl.Parent = mirrorPart
                                mirrorHighlights[mirrorPart] = hl
                            end
                        elseif mirrorHighlights[mirrorPart] then
                            mirrorHighlights[mirrorPart]:Destroy()
                            mirrorHighlights[mirrorPart] = nil
                        end
                    end
                end
            end
        end
    end

    -- Find My Bike (Opcional)
    if findMyBikeEnabled then
        if myBike and myRoot then
            if not myBikeMarker then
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

                myBikeMarker = { bb = bb, lbl = lbl, hl = hl }
            end
            local charRoot = LocalPlayer.Character and LocalPlayer.Character.PrimaryPart
            local dist = charRoot and math.floor((charRoot.Position - myRoot.Position).Magnitude / 4.44) or 0
            myBikeMarker.lbl.Text = string.format("MINHA MOTO\n[%dm]", dist)
        end
    end

    -- Personalização da Moto (Chamas, Underglow, Pintura, Trail)
    if myBike and myRoot then
        -- Chamas
        if nonstopFlamesEnabled or customFlameEnabled then
            local exhaust = myRoot:FindFirstChild("Exhaust")
            if exhaust then
                for _, obj in ipairs(exhaust:GetChildren()) do
                    if obj:IsA("ParticleEmitter") then
                        if nonstopFlamesEnabled then
                            obj.Rate = 85
                            obj.Enabled = true
                        end
                        if customFlameEnabled then
                            obj.Color = ColorSequence.new(customFlameColor)
                        end
                    end
                end
            end
        end

        -- Underglow
        if underglowEnabled or rainbowUnderglowEnabled then
            local light = myRoot:FindFirstChild("MotoHubUnderglow")
            if not light then
                light = Instance.new("PointLight")
                light.Name = "MotoHubUnderglow"
                light.Range = 14
                light.Brightness = 3
                light.Parent = myRoot
            end
            light.Color = rainbowUnderglowEnabled and rgbColor or underglowColor
        end

        -- Pintura
        if customPaintEnabled or rainbowPaintEnabled then
            local visual = myBike:FindFirstChild("Visual")
            local body = visual and visual:FindFirstChild("Body")
            if body then
                local paintCol = rainbowPaintEnabled and rgbColor or customPaintColor
                for _, part in ipairs(body:GetDescendants()) do
                    if part:IsA("BasePart") and part.Name ~= "Windscreen" and not part:GetAttribute("Lamp") then
                        if not originalBikeColors[part] then
                            originalBikeColors[part] = part.Color
                        end
                        part.Color = paintCol
                    end
                end
            end
        end

        -- Trail
        if bikeTrailEnabled and #bikeTrailObjects == 0 then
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
            table.insert(bikeTrailObjects, a0)
            table.insert(bikeTrailObjects, a1)
            table.insert(bikeTrailObjects, tr)
        end
    end

    -- Clima, Hora e Câmera
    if lockTimeEnabled then
        Lighting.ClockTime = lockTimeHour
    end
    if noFogEnabled then
        Lighting.FogEnd = 100000
    end
    local cam = workspace.CurrentCamera
    if cam and customFOVEnabled then
        cam.FieldOfView = customFOVValue
    end
    if customZoomEnabled then
        LocalPlayer.CameraMaxZoomDistance = customZoomValue
    end
end)
