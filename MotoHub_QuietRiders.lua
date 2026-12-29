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

local function deepCopy(t)
    if type(t) ~= "table" then return t end
    local copy = {}
    for k, v in pairs(t) do
        copy[k] = deepCopy(v)
    end
    return copy
end

-- ==========================================
-- VARIÁVEIS DE CONTROLE E BACKUP
-- ==========================================
local OriginalConfigs = {}
local BikeListNames = {}
local DisplayToIdMap = {}

for id, info in pairs(BikeNamesModule.Bikes) do
    local displayName = info.Display or id
    table.insert(BikeListNames, displayName)
    DisplayToIdMap[displayName] = id
end
table.sort(BikeListNames)

-- Moto: Motor & Nitro
local currentPowerMult = 1
local currentTopSpeedMult = 1
local nitroEnabled = false
local nitroForce = 120
local nitroKey = Enum.KeyCode.LeftShift

-- Moto: Dirigibilidade
local currentGripMult = 1
local currentBrakeMult = 1
local currentLeanAngle = 45
local currentAgilityMult = 1

-- Moto: Manobras & Ar
local wheelieAnyBike = false
local bikeFlyEnabled = false
local bikeFlySpeed = 120
local bikeJumpPower = 60
local lowGravityEnabled = false
local defaultGravity = workspace.Gravity

-- Moto: Proteção
local noCrashEnabled = false
local noDeathScreenEnabled = false
local noCameraShakeEnabled = false

-- Moto: Personagem
local customWalkSpeedEnabled = false
local customWalkSpeed = 32
local noclipEnabled = false

-- Auto
local antiAfkEnabled = false

-- ESP
local espBikeEnabled = false
local espShowSpeed = false
local playerChamsEnabled = false
local findMyBikeEnabled = false
local espObjects = {}
local chamsObjects = {}
local myBikeMarker = nil

-- Personalização: Estilo da Moto
local underglowEnabled = false
local rainbowUnderglowEnabled = false
local underglowColor = Color3.fromRGB(0, 170, 255)
local customPaintEnabled = false
local rainbowPaintEnabled = false
local customPaintColor = Color3.fromRGB(255, 0, 80)
local bikeTrailEnabled = false
local bikeTrailColor = Color3.fromRGB(0, 200, 255)
local nonstopFlamesEnabled = false
local customFlameEnabled = false
local customFlameColor = Color3.fromRGB(255, 120, 30)

-- Personalização: Spoofers
local spoofedSoundBikeId = "Original"
local spoofedStatsBikeId = "Original"

-- Personalização: Clima & Hora
local lockTimeEnabled = false
local lockedTimeValue = 12

-- Personalização: Câmera
local customFOVEnabled = false
local customFOVValue = 70
local customZoomEnabled = false
local customZoomValue = 30

-- ==========================================
-- FUNÇÕES AUXILIARES DA MOTO
-- ==========================================
local function getMyBike()
    for _, bike in ipairs(BikesFolder:GetChildren()) do
        if bike:GetAttribute("OwnerId") == LocalPlayer.UserId or bike:GetAttribute("DriverId") == LocalPlayer.UserId then
            return bike
        end
    end
    return nil
end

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

local function applyAllBikeMods()
    local sourceStatsOrig = (spoofedStatsBikeId ~= "Original") and OriginalConfigs[spoofedStatsBikeId] or nil
    local sourceAudioOrig = (spoofedSoundBikeId ~= "Original") and OriginalConfigs[spoofedSoundBikeId] or nil

    for _, mod in ipairs(BikesConfigFolder:GetChildren()) do
        if mod:IsA("ModuleScript") then
            local data, orig = getBikeData(mod)
            if data and orig then
                local base = sourceStatsOrig or orig

                if sourceStatsOrig then
                    data.Engine = deepCopy(sourceStatsOrig.Engine)
                    data.Transmission = deepCopy(sourceStatsOrig.Transmission)
                    data.Tires = deepCopy(sourceStatsOrig.Tires)
                    data.Suspension = deepCopy(sourceStatsOrig.Suspension)
                    data.Aero = deepCopy(sourceStatsOrig.Aero)
                    data.Brakes = deepCopy(sourceStatsOrig.Brakes)
                    data.Handling = deepCopy(sourceStatsOrig.Handling)
                    data.Electronics = deepCopy(sourceStatsOrig.Electronics)
                    data.Mass = deepCopy(sourceStatsOrig.Mass)
                    data.Modes = deepCopy(sourceStatsOrig.Modes)
                else
                    data.Engine = deepCopy(orig.Engine)
                    data.Transmission = deepCopy(orig.Transmission)
                    data.Tires = deepCopy(orig.Tires)
                    data.Suspension = deepCopy(orig.Suspension)
                    data.Aero = deepCopy(orig.Aero)
                    data.Brakes = deepCopy(orig.Brakes)
                    data.Handling = deepCopy(orig.Handling)
                    data.Electronics = deepCopy(orig.Electronics)
                    data.Mass = deepCopy(orig.Mass)
                    data.Modes = deepCopy(orig.Modes)
                end

                if sourceAudioOrig and sourceAudioOrig.Audio then
                    data.Audio = deepCopy(sourceAudioOrig.Audio)
                elseif orig.Audio then
                    data.Audio = deepCopy(orig.Audio)
                end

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
                    data.Transmission.ClutchCapacity = baseClutch * math.max(1, currentPowerMult * 1.2)
                    data.Transmission.Final = baseFinal / currentTopSpeedMult
                end

                local baseRedline = (base.Engine and base.Engine.Redline) or 14500
                local newRedline = math.floor(baseRedline * currentTopSpeedMult)
                if data.Engine then
                    data.Engine.Redline = newRedline
                    data.Engine.ShiftLight = math.floor(newRedline * 0.95)
                    local lastIdx = #data.Engine.Torque
                    if lastIdx > 0 and data.Engine.Torque[lastIdx] then
                        data.Engine.Torque[lastIdx][1] = newRedline + 500
                    end
                end
                if data.Transmission and base.Transmission then
                    local baseLight = base.Transmission.AutoUpRPMLight or 5400
                    data.Transmission.AutoUpRPM = math.floor(newRedline * 0.97)
                    data.Transmission.AutoUpRPMLight = math.floor(baseLight * currentTopSpeedMult)
                end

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
                    data.Aero.FrontWing = baseWing * math.max(1, (currentPowerMult * 0.6))
                end

                if data.Stunts then
                    data.Stunts.Wheelie = wheelieAnyBike and true or (orig.Stunts and orig.Stunts.Wheelie)
                    data.Stunts.Stoppie = wheelieAnyBike and true or (orig.Stunts and orig.Stunts.Stoppie)
                end
            end
        end
    end
end

-- ==========================================
-- HOOKS DE PROTEÇÃO
-- ==========================================
local hooksInitialized = false
local origHeadBob = nil

local function initClientHooks()
    if hooksInitialized then return end
    hooksInitialized = true

    local BikeDriver = getClientModule("BikeDriver")
    if BikeDriver and BikeDriver.step then
        local oldStep = BikeDriver.step
        BikeDriver.step = function(self, dt, input)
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

    local CrashScreen = getClientModule("CrashScreen")
    if CrashScreen then
        local oldShow = CrashScreen.show
        local oldFatal = CrashScreen.fatal

        CrashScreen.show = function(...)
            if noDeathScreenEnabled then
                local pg = LocalPlayer:FindFirstChild("PlayerGui")
                local cs = pg and pg:FindFirstChild("QRCrashScreen")
                if cs then cs.Enabled = false end
                return
            end
            return oldShow(...)
        end

        CrashScreen.fatal = function(...)
            if noDeathScreenEnabled then
                return false
            end
            return oldFatal(...)
        end
    end

    local SettingsMod = getClientModule("Settings")
    if SettingsMod then
        origHeadBob = SettingsMod.HeadBob
    end
end

-- ==========================================
-- LÓGICA DO ESP, CHAMS E MARCADOR DA MOTO
-- ==========================================
local function getFormattedBikeName(bikeId)
    if not bikeId then return "Moto Desconhecida" end
    return BikeNamesModule.of(bikeId) or tostring(bikeId)
end

local function createBikeESP(bikeModel)
    if not bikeModel:IsA("Model") or espObjects[bikeModel] then return end

    local ownerId = bikeModel:GetAttribute("OwnerId")
    if ownerId == LocalPlayer.UserId then return end

    local playerName = bikeModel.Name:match("^([^_]+)") or "Desconhecido"
    local bikeId = bikeModel:GetAttribute("Bike") or bikeModel.Name:match("_(.+)$")
    local bikeDisplayName = getFormattedBikeName(bikeId)

    local studsPerMeter = 4.44
    if bikeId and OriginalConfigs[bikeId] and OriginalConfigs[bikeId].Geometry then
        studsPerMeter = OriginalConfigs[bikeId].Geometry.StudsPerMeter or 4.44
    end

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "MotoESP_UI"
    billboard.AlwaysOnTop = true
    billboard.Size = UDim2.new(0, 240, 0, 60)
    billboard.StudsOffset = Vector3.new(0, 3.8, 0)
    billboard.Adornee = bikeModel.PrimaryPart or bikeModel:FindFirstChildWhichIsA("BasePart")
    billboard.Parent = bikeModel

    local textLabel = Instance.new("TextLabel")
    textLabel.Size = UDim2.new(1, 0, 1, 0)
    textLabel.BackgroundTransparency = 1
    textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    textLabel.TextStrokeTransparency = 0.2
    textLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    textLabel.Font = Enum.Font.GothamBold
    textLabel.TextSize = 13
    textLabel.Text = string.format("%s\n[%s]", playerName, bikeDisplayName)
    textLabel.Parent = billboard

    espObjects[bikeModel] = {
        gui = billboard,
        label = textLabel,
        playerName = playerName,
        bikeName = bikeDisplayName,
        studsPerMeter = studsPerMeter
    }
end

local function clearAllBikeESP()
    for _, data in pairs(espObjects) do
        if data.gui and data.gui.Parent then
            data.gui:Destroy()
        end
    end
    table.clear(espObjects)
end

local function updateChams()
    if not playerChamsEnabled then
        for _, hl in pairs(chamsObjects) do
            if hl and hl.Parent then hl:Destroy() end
        end
        table.clear(chamsObjects)
        return
    end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            if not chamsObjects[plr.Character] then
                local hl = Instance.new("Highlight")
                hl.Name = "QR_PlayerChams"
                hl.FillColor = Color3.fromRGB(0, 170, 255)
                hl.OutlineColor = Color3.fromRGB(255, 255, 255)
                hl.FillTransparency = 0.55
                hl.OutlineTransparency = 0
                hl.Adornee = plr.Character
                hl.Parent = plr.Character
                chamsObjects[plr.Character] = hl
            end
        end
    end
end

local function updateMyBikeMarker()
    if not findMyBikeEnabled then
        if myBikeMarker and myBikeMarker.Parent then
            myBikeMarker:Destroy()
        end
        myBikeMarker = nil
        return
    end

    local myBike = getMyBike()
    if not myBike then
        if myBikeMarker and myBikeMarker.Parent then
            myBikeMarker:Destroy()
            myBikeMarker = nil
        end
        return
    end

    local root = myBike.PrimaryPart or myBike:FindFirstChildWhichIsA("BasePart")
    if not root then return end

    if not myBikeMarker or not myBikeMarker.Parent or myBikeMarker.Adornee ~= root then
        if myBikeMarker then myBikeMarker:Destroy() end
        local bb = Instance.new("BillboardGui")
        bb.Name = "QR_MyBikeMarker"
        bb.AlwaysOnTop = true
        bb.Size = UDim2.new(0, 200, 0, 50)
        bb.StudsOffset = Vector3.new(0, 4.2, 0)
        bb.Adornee = root
        bb.Parent = myBike

        local lbl = Instance.new("TextLabel")
        lbl.Name = "InfoLabel"
        lbl.Size = UDim2.new(1, 0, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.TextColor3 = Color3.fromRGB(80, 255, 140)
        lbl.TextStrokeTransparency = 0.15
        lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 14
        lbl.Text = "MINHA MOTO"
        lbl.Parent = bb

        myBikeMarker = bb
    end

    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local lbl = myBikeMarker:FindFirstChild("InfoLabel")
    if hrp and lbl then
        local dist = math.floor((hrp.Position - root.Position).Magnitude)
        lbl.Text = string.format("MINHA MOTO\n[%dm]", dist)
    end
end

BikesFolder.ChildAdded:Connect(function(child)
    if espBikeEnabled then
        task.wait(0.25)
        createBikeESP(child)
    end
end)

BikesFolder.ChildRemoved:Connect(function(child)
    if espObjects[child] then
        if espObjects[child].gui then espObjects[child].gui:Destroy() end
        espObjects[child] = nil
    end
end)

-- ==========================================
-- ANTI AFK
-- ==========================================
LocalPlayer.Idled:Connect(function()
    if antiAfkEnabled then
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end
end)

-- ==========================================
-- ESTILO DA MOTO (UNDERGLOW, PINTURA E TRAIL)
-- ==========================================
local function applyBikeVisuals(myBike, hue)
    if not myBike then return end
    local root = myBike:FindFirstChild("Root")

    if root then
        local light = root:FindFirstChild("QR_Underglow")
        if underglowEnabled or rainbowUnderglowEnabled then
            if not light then
                light = Instance.new("PointLight")
                light.Name = "QR_Underglow"
                light.Range = 14
                light.Brightness = 3
                light.Parent = root
            end
            light.Enabled = true
            light.Color = rainbowUnderglowEnabled and Color3.fromHSV(hue, 1, 1) or underglowColor
        elseif light then
            light.Enabled = false
        end

        local trail = root:FindFirstChild("QR_BikeTrail")
        if bikeTrailEnabled then
            if not trail then
                local att0 = Instance.new("Attachment")
                att0.Name = "QR_TrailAtt0"
                att0.Position = Vector3.new(0, -0.3, 1.5)
                att0.Parent = root

                local att1 = Instance.new("Attachment")
                att1.Name = "QR_TrailAtt1"
                att1.Position = Vector3.new(0, 0.3, 1.5)
                att1.Parent = root

                trail = Instance.new("Trail")
                trail.Name = "QR_BikeTrail"
                trail.Attachment0 = att0
                trail.Attachment1 = att1
                trail.Lifetime = 0.65
                trail.LightEmission = 1
                trail.MinLength = 0.1
                trail.WidthScale = NumberSequence.new(0.8, 0)
                trail.Parent = root
            end
            trail.Enabled = true
            trail.Color = ColorSequence.new(rainbowPaintEnabled and Color3.fromHSV(hue, 1, 1) or bikeTrailColor)
        elseif trail then
            trail.Enabled = false
        end
    end

    if customPaintEnabled or rainbowPaintEnabled then
        local visual = myBike:FindFirstChild("Visual")
        local body = visual and visual:FindFirstChild("Body")
        if body then
            local targetCol = rainbowPaintEnabled and Color3.fromHSV(hue, 1, 1) or customPaintColor
            for _, part in ipairs(body:GetDescendants()) do
                if part:IsA("BasePart") and not part:GetAttribute("Lamp") and part.Name ~= "Windscreen" then
                    if not part:GetAttribute("QR_OrigColor") then
                        part:SetAttribute("QR_OrigColor", part.Color)
                    end
                    part.Color = targetCol
                end
            end
        end
    end
end

local function restoreBikePaint()
    local myBike = getMyBike()
    if not myBike then return end
    local visual = myBike:FindFirstChild("Visual")
    local body = visual and visual:FindFirstChild("Body")
    if body then
        for _, part in ipairs(body:GetDescendants()) do
            if part:IsA("BasePart") and part:GetAttribute("QR_OrigColor") then
                part.Color = part:GetAttribute("QR_OrigColor")
            end
        end
    end
end

-- ==========================================
-- LOOP PRINCIPAL (FÍSICA, VOO, ESP, VISUAIS)
-- ==========================================
local flyBodyVel = nil
local flyBodyGyro = nil

local function clearFlyInstances()
    if flyBodyVel then flyBodyVel:Destroy() flyBodyVel = nil end
    if flyBodyGyro then flyBodyGyro:Destroy() flyBodyGyro = nil end
end

RunService.Stepped:Connect(function()
    if noclipEnabled and LocalPlayer.Character then
        for _, part in ipairs(LocalPlayer.Character:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then
                part.CanCollide = false
            end
        end
    end
end)

RunService.RenderStepped:Connect(function()
    local hue = (os.clock() * 0.25) % 1
    local myBike = getMyBike()
    local root = myBike and (myBike.PrimaryPart or myBike:FindFirstChild("Root"))

    if nitroEnabled and root and UserInputService:IsKeyDown(nitroKey) then
        local look = root.CFrame.LookVector
        root.AssemblyLinearVelocity = root.AssemblyLinearVelocity + (look * (nitroForce * 0.05))
    end

    if bikeFlyEnabled and root then
        if not flyBodyVel or flyBodyVel.Parent ~= root then
            clearFlyInstances()
            flyBodyVel = Instance.new("BodyVelocity")
            flyBodyVel.MaxForce = Vector3.new(9e5, 9e5, 9e5)
            flyBodyVel.Parent = root

            flyBodyGyro = Instance.new("BodyGyro")
            flyBodyGyro.MaxTorque = Vector3.new(9e5, 9e5, 9e5)
            flyBodyGyro.P = 9000
            flyBodyGyro.Parent = root
        end

        local cam = workspace.CurrentCamera
        local moveDir = Vector3.zero
        if cam then
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir += cam.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir -= cam.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir -= cam.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir += cam.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveDir += Vector3.new(0, 1, 0) end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then moveDir -= Vector3.new(0, 1, 0) end
            flyBodyGyro.CFrame = cam.CFrame
        end
        flyBodyVel.Velocity = (moveDir.Magnitude > 0 and moveDir.Unit or Vector3.zero) * bikeFlySpeed
    else
        clearFlyInstances()
    end

    if customWalkSpeedEnabled and LocalPlayer.Character then
        local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum and hum.WalkSpeed ~= customWalkSpeed then
            hum.WalkSpeed = customWalkSpeed
        end
    end

    if espBikeEnabled then
        for bike, data in pairs(espObjects) do
            if not bike or not bike.Parent then
                if data.gui then data.gui:Destroy() end
                espObjects[bike] = nil
            else
                local bRoot = bike.PrimaryPart or bike:FindFirstChildWhichIsA("BasePart")
                if bRoot then
                    if not data.gui.Adornee then data.gui.Adornee = bRoot end
                    if espShowSpeed then
                        local kmh = math.floor((bRoot.AssemblyLinearVelocity.Magnitude / data.studsPerMeter) * 3.6)
                        data.label.Text = string.format("%s\n[%s]\n%d KM/H", data.playerName, data.bikeName, kmh)
                    else
                        data.label.Text = string.format("%s\n[%s]", data.playerName, data.bikeName)
                    end
                end
            end
        end
    end

    updateChams()
    updateMyBikeMarker()
    applyBikeVisuals(myBike, hue)

    if (nonstopFlamesEnabled or customFlameEnabled) and root then
        local exhaust = root:FindFirstChild("Exhaust")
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

    if lockTimeEnabled then
        Lighting.ClockTime = lockedTimeValue
    end

    local cam = workspace.CurrentCamera
    if cam and customFOVEnabled then
        cam.FieldOfView = customFOVValue
    end
    if customZoomEnabled then
        LocalPlayer.CameraMaxZoomDistance = customZoomValue
    end
end)

-- ==========================================
-- INTERFACE RAYFIELD GEN2
-- ==========================================
local Window = Rayfield:CreateWindow({
    name = "Moto Hub",
    subtitle = "Quiet Riders",
    sidebarLayout = true,
    theme = "default"
})

-- ==========================================
-- 1. CATEGORIA: INFORMAÇÕES
-- ==========================================
local TabInfo = Window:CreateTab({
    name = "Informações",
    icon = "lucide:info"
})

TabInfo:CreateSection({ name = "Moto Atual" })

local StatBikeName = TabInfo:CreateText({
    name = "Modelo da Moto",
    text = "Nenhuma moto encontrada"
})

local StatBikeSpecs = TabInfo:CreateText({
    name = "Especificações Técnicas",
    text = "Aguardando moto..."
})

local StatTelemetry = TabInfo:CreateStat({
    name = "Velocidade Atual",
    value = 0,
    suffix = " KM/H",
    compact = true
})

local StatBikeState = TabInfo:CreateText({
    name = "Estado da Moto",
    text = "Desmontado / Parada"
})

TabInfo:CreateSection({ name = "Sessão" })

TabInfo:CreateText({
    name = "Piloto",
    text = string.format("%s (@%s)", LocalPlayer.DisplayName, LocalPlayer.Name)
})

task.spawn(function()
    while not Window.unloaded do
        local myBike = getMyBike()
        if myBike then
            local bikeId = myBike:GetAttribute("Bike") or myBike.Name:match("_(.+)$") or "Desconhecida"
            local displayName = getFormattedBikeName(bikeId)
            local cfg = OriginalConfigs[bikeId]
            local manufacturer = myBike:GetAttribute("Manufacturer") or (cfg and cfg.Manufacturer) or "N/A"
            local category = (cfg and cfg.Category) or "N/A"
            local year = (cfg and cfg.Year) and tostring(cfg.Year) or "N/A"
            local displacement = (cfg and cfg.Engine and cfg.Engine.Displacement) and (cfg.Engine.Displacement .. " cc") or "N/A"

            StatBikeName:Set(string.format("%s (%s)", displayName, bikeId))
            StatBikeSpecs:Set(string.format("Fabricante: %s | Categoria: %s | Ano: %s | Cilindrada: %s", manufacturer, category, year, displacement))

            local stateAttr = myBike:GetAttribute("State") or "Desconhecido"
            local engineOn = myBike:GetAttribute("Engine") == true and "Ligado" or "Desligado"
            local keyState = myBike:GetAttribute("Key") or "Out"
            StatBikeState:Set(string.format("Status: %s | Motor: %s | Chave: %s", stateAttr, engineOn, keyState))

            local root = myBike.PrimaryPart or myBike:FindFirstChild("Root")
            if root then
                local spm = (cfg and cfg.Geometry and cfg.Geometry.StudsPerMeter) or 4.44
                local kmh = math.floor((root.AssemblyLinearVelocity.Magnitude / spm) * 3.6)
                StatTelemetry:Set(kmh)
            end
        else
            StatBikeName:Set("Nenhuma moto spawnada no mapa")
            StatBikeSpecs:Set("Spawne uma moto para visualizar a ficha técnica.")
            StatBikeState:Set("Sem moto ativa")
            StatTelemetry:Set(0)
        end
        task.wait(0.25)
    end
end)

-- ==========================================
-- 2. CATEGORIA: MOTO
-- ==========================================
local TabMoto = Window:CreateTab({
    name = "Moto",
    icon = "lucide:bike"
})

TabMoto:CreateSection({ name = "Motor & Nitro" })

TabMoto:CreateSlider({
    name = "Potência do Motor",
    description = "Multiplica o torque do motor e a capacidade da embreagem",
    range = { 1, 5 },
    increment = 0.1,
    value = 1,
    suffix = "x",
    callback = function(val)
        currentPowerMult = val
        applyAllBikeMods()
    end
})

TabMoto:CreateSlider({
    name = "Velocidade Final",
    description = "Aumenta o corte de giro, alonga a relação e ajusta a troca de marcha",
    range = { 1, 2.5 },
    increment = 0.05,
    value = 1,
    suffix = "x",
    callback = function(val)
        currentTopSpeedMult = val
        applyAllBikeMods()
    end
})

TabMoto:CreateToggle({
    name = "Ativar Nitro",
    description = "Aplica impulso extra enquanto segura a tecla de Nitro",
    value = false,
    callback = function(state)
        nitroEnabled = state
    end
})

TabMoto:CreateSlider({
    name = "Força do Nitro",
    range = { 30, 300 },
    increment = 10,
    value = 120,
    callback = function(val)
        nitroForce = val
    end
})

TabMoto:CreateKeybind({
    name = "Tecla do Nitro",
    value = Enum.KeyCode.LeftShift,
    onChanged = function(key)
        nitroKey = key
    end
})

TabMoto:CreateSection({ name = "Dirigibilidade" })

TabMoto:CreateSlider({
    name = "Aderência dos Pneus",
    description = "Aumenta o grip para evitar derrapagens em alta velocidade",
    range = { 1, 3 },
    increment = 0.1,
    value = 1,
    suffix = "x",
    callback = function(val)
        currentGripMult = val
        applyAllBikeMods()
    end
})

TabMoto:CreateSlider({
    name = "Força dos Freios",
    description = "Multiplica a potência de frenagem dianteira e traseira",
    range = { 1, 3 },
    increment = 0.1,
    value = 1,
    suffix = "x",
    callback = function(val)
        currentBrakeMult = val
        applyAllBikeMods()
    end
})

TabMoto:CreateSlider({
    name = "Ângulo Máximo de Inclinação",
    description = "Define o limite de inclinação da moto nas curvas",
    range = { 30, 75 },
    increment = 1,
    value = 45,
    suffix = "°",
    callback = function(val)
        currentLeanAngle = val
        applyAllBikeMods()
    end
})

TabMoto:CreateSlider({
    name = "Agilidade nas Curvas",
    description = "Aumenta a velocidade de resposta ao deitar a moto",
    range = { 1, 2.5 },
    increment = 0.1,
    value = 1,
    suffix = "x",
    callback = function(val)
        currentAgilityMult = val
        applyAllBikeMods()
    end
})

TabMoto:CreateSection({ name = "Manobras & Ar" })

TabMoto:CreateToggle({
    name = "Liberar Grau em Qualquer Moto",
    description = "Permite empinar e dar RL em motos bloqueadas",
    value = false,
    callback = function(state)
        wheelieAnyBike = state
        applyAllBikeMods()
    end
})

TabMoto:CreateToggle({
    name = "Voar com a Moto",
    description = "Use WASD + Espaço/Ctrl para voar livremente com a moto",
    value = false,
    callback = function(state)
        bikeFlyEnabled = state
        if not state then clearFlyInstances() end
    end
})

TabMoto:CreateSlider({
    name = "Velocidade de Voo",
    range = { 40, 400 },
    increment = 10,
    value = 120,
    callback = function(val)
        bikeFlySpeed = val
    end
})

TabMoto:CreateButton({
    name = "Pular com a Moto",
    description = "Impulsiona a moto verticalmente para cima",
    callback = function()
        local myBike = getMyBike()
        local root = myBike and (myBike.PrimaryPart or myBike:FindFirstChild("Root"))
        if root then
            root.AssemblyLinearVelocity = root.AssemblyLinearVelocity + Vector3.new(0, bikeJumpPower, 0)
        end
    end
})

TabMoto:CreateSlider({
    name = "Força do Pulo da Moto",
    range = { 20, 200 },
    increment = 5,
    value = 60,
    callback = function(val)
        bikeJumpPower = val
    end
})

TabMoto:CreateToggle({
    name = "Gravidade Baixa",
    description = "Reduz a gravidade do mapa para saltos mais longos",
    value = false,
    callback = function(state)
        lowGravityEnabled = state
        workspace.Gravity = state and 65 or defaultGravity
    end
})

TabMoto:CreateSection({ name = "Proteção" })

TabMoto:CreateToggle({
    name = "Não Cair",
    description = "Impede quedas por impacto ou ao virar no grau",
    value = false,
    callback = function(state)
        initClientHooks()
        noCrashEnabled = state
    end
})

TabMoto:CreateToggle({
    name = "Sem Tela de Morte",
    description = "Remove a tela preta e bloqueia quedas fatais",
    value = false,
    callback = function(state)
        initClientHooks()
        noDeathScreenEnabled = state
        if state then
            local pg = LocalPlayer:FindFirstChild("PlayerGui")
            local cs = pg and pg:FindFirstChild("QRCrashScreen")
            if cs then cs.Enabled = false end
        end
    end
})

TabMoto:CreateToggle({
    name = "Sem Tremor de Câmera",
    description = "Desativa o balanço da cabeça em alta velocidade",
    value = false,
    callback = function(state)
        initClientHooks()
        noCameraShakeEnabled = state
        local SettingsMod = getClientModule("Settings")
        if SettingsMod then
            SettingsMod.HeadBob = state and 0 or (origHeadBob or 2)
        end
    end
})

TabMoto:CreateSection({ name = "Personagem" })

TabMoto:CreateToggle({
    name = "Ativar Velocidade a Pé",
    value = false,
    callback = function(state)
        customWalkSpeedEnabled = state
        if not state and LocalPlayer.Character then
            local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if hum then hum.WalkSpeed = 16 end
        end
    end
})

TabMoto:CreateSlider({
    name = "Velocidade do Personagem",
    range = { 16, 120 },
    increment = 2,
    value = 32,
    callback = function(val)
        customWalkSpeed = val
    end
})

TabMoto:CreateToggle({
    name = "Atravessar Paredes",
    description = "Desativa a colisão do personagem a pé",
    value = false,
    callback = function(state)
        noclipEnabled = state
    end
})

-- ==========================================
-- 3. CATEGORIA: AUTO
-- ==========================================
local TabAuto = Window:CreateTab({
    name = "Auto",
    icon = "lucide:bot"
})

TabAuto:CreateSection({ name = "Geral" })

TabAuto:CreateToggle({
    name = "Anti AFK",
    description = "Evita ser desconectado por inatividade",
    value = false,
    callback = function(state)
        antiAfkEnabled = state
    end
})

-- ==========================================
-- 4. CATEGORIA: ESP
-- ==========================================
local TabESP = Window:CreateTab({
    name = "ESP",
    icon = "lucide:eye"
})

TabESP:CreateSection({ name = "Pilotos" })

TabESP:CreateToggle({
    name = "ESP Pilotos e Motos",
    description = "Exibe o nome do jogador e o modelo real da moto",
    value = false,
    callback = function(state)
        espBikeEnabled = state
        if state then
            for _, bike in ipairs(BikesFolder:GetChildren()) do
                createBikeESP(bike)
            end
        else
            clearAllBikeESP()
        end
    end
})

TabESP:CreateToggle({
    name = "Mostrar Velocidade (KM/H)",
    description = "Adiciona a velocidade em tempo real abaixo do nome no ESP",
    value = false,
    callback = function(state)
        espShowSpeed = state
    end
})

TabESP:CreateToggle({
    name = "Destacar Pilotos (Chams)",
    description = "Aplica contorno luminoso visível através de paredes nos jogadores",
    value = false,
    callback = function(state)
        playerChamsEnabled = state
        updateChams()
    end
})

TabESP:CreateSection({ name = "Minha Moto" })

TabESP:CreateToggle({
    name = "Localizar Minha Moto",
    description = "Exibe um marcador opcional com a distância até a sua moto",
    value = false,
    callback = function(state)
        findMyBikeEnabled = state
        updateMyBikeMarker()
    end
})

-- ==========================================
-- 5. CATEGORIA: PERSONALIZAÇÃO
-- ==========================================
local TabPers = Window:CreateTab({
    name = "Personalização",
    icon = "lucide:palette"
})

TabPers:CreateSection({ name = "Estilo da Moto" })

TabPers:CreateToggle({
    name = "Neon Inferior",
    description = "Adiciona iluminação neon embaixo da moto",
    value = false,
    callback = function(state)
        underglowEnabled = state
    end
})

TabPers:CreateToggle({
    name = "Neon RGB",
    value = false,
    callback = function(state)
        rainbowUnderglowEnabled = state
    end
})

TabPers:CreateColorPicker({
    name = "Cor do Neon",
    color = Color3.fromRGB(0, 170, 255),
    callback = function(color)
        underglowColor = color
    end
})

TabPers:CreateToggle({
    name = "Pintura Personalizada",
    description = "Altera a cor das carenagens da sua moto",
    value = false,
    callback = function(state)
        customPaintEnabled = state
        if not state and not rainbowPaintEnabled then
            restoreBikePaint()
        end
    end
})

TabPers:CreateToggle({
    name = "Pintura RGB",
    value = false,
    callback = function(state)
        rainbowPaintEnabled = state
        if not state and not customPaintEnabled then
            restoreBikePaint()
        end
    end
})

TabPers:CreateColorPicker({
    name = "Cor da Pintura",
    color = Color3.fromRGB(255, 0, 80),
    callback = function(color)
        customPaintColor = color
    end
})

TabPers:CreateToggle({
    name = "Rastro da Moto",
    description = "Adiciona um rastro luminoso atrás da moto",
    value = false,
    callback = function(state)
        bikeTrailEnabled = state
    end
})

TabPers:CreateColorPicker({
    name = "Cor do Rastro",
    color = Color3.fromRGB(0, 200, 255),
    callback = function(color)
        bikeTrailColor = color
    end
})

TabPers:CreateToggle({
    name = "Fogo Contínuo no Escapamento",
    description = "Mantém chamas saindo do escape continuamente",
    value = false,
    callback = function(state)
        nonstopFlamesEnabled = state
    end
})

TabPers:CreateToggle({
    name = "Ativar Cor do Fogo",
    value = false,
    callback = function(state)
        customFlameEnabled = state
    end
})

TabPers:CreateColorPicker({
    name = "Cor das Chamas",
    color = Color3.fromRGB(255, 120, 30),
    callback = function(color)
        customFlameColor = color
    end
})

TabPers:CreateSection({ name = "Spoofers" })

local dropdownOptions = { "Original" }
for _, name in ipairs(BikeListNames) do
    table.insert(dropdownOptions, name)
end

TabPers:CreateDropdown({
    name = "Simular Física de Outra Moto",
    description = "Copia motor, câmbio e física da moto escolhida (re-spawne a moto)",
    options = dropdownOptions,
    value = "Original",
    callback = function(selected)
        spoofedStatsBikeId = (selected == "Original") and "Original" or (DisplayToIdMap[selected] or "Original")
        applyAllBikeMods()
    end
})

TabPers:CreateDropdown({
    name = "Simular Ronco de Outra Moto",
    description = "Copia o som do motor, turbina e estouros (re-spawne a moto)",
    options = dropdownOptions,
    value = "Original",
    callback = function(selected)
        spoofedSoundBikeId = (selected == "Original") and "Original" or (DisplayToIdMap[selected] or "Original")
        applyAllBikeMods()
    end
})

TabPers:CreateSection({ name = "Clima & Hora" })

TabPers:CreateDropdown({
    name = "Definir Clima",
    options = { "Limpo (Dia)", "Pôr do Sol", "Noite Clara", "Neblina Densa" },
    value = "Limpo (Dia)",
    callback = function(selected)
        if selected == "Limpo (Dia)" then
            Lighting.ClockTime = 14
            Lighting.FogEnd = 100000
            Lighting.Brightness = 2
        elseif selected == "Pôr do Sol" then
            Lighting.ClockTime = 17.8
            Lighting.FogEnd = 100000
            Lighting.Brightness = 1.5
        elseif selected == "Noite Clara" then
            Lighting.ClockTime = 1
            Lighting.FogEnd = 100000
            Lighting.Brightness = 1
        elseif selected == "Neblina Densa" then
            Lighting.FogEnd = 450
        end
    end
})

TabPers:CreateToggle({
    name = "Travar Horário do Mapa",
    value = false,
    callback = function(state)
        lockTimeEnabled = state
    end
})

TabPers:CreateSlider({
    name = "Horário Travado",
    range = { 0, 24 },
    increment = 0.5,
    value = 12,
    suffix = "h",
    callback = function(val)
        lockedTimeValue = val
    end
})

TabPers:CreateSection({ name = "Câmera" })

TabPers:CreateToggle({
    name = "Ativar Campo de Visão (FOV)",
    value = false,
    callback = function(state)
        customFOVEnabled = state
        if not state and workspace.CurrentCamera then
            workspace.CurrentCamera.FieldOfView = 70
        end
    end
})

TabPers:CreateSlider({
    name = "Campo de Visão (FOV)",
    range = { 50, 120 },
    increment = 1,
    value = 70,
    suffix = "°",
    callback = function(val)
        customFOVValue = val
    end
})

TabPers:CreateToggle({
    name = "Ativar Zoom Livre da Câmera",
    value = false,
    callback = function(state)
        customZoomEnabled = state
        if not state then
            LocalPlayer.CameraMaxZoomDistance = 128
        end
    end
})

TabPers:CreateSlider({
    name = "Distância Máxima de Zoom",
    range = { 10, 200 },
    increment = 5,
    value = 30,
    suffix = " studs",
    callback = function(val)
        customZoomValue = val
    end
})
