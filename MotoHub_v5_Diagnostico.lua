-- ==========================================
-- MOTO HUB v5 (QUIET RIDERS) - PARTE 1/2
-- ==========================================
if getgenv().MotoHubCleanup then
    pcall(getgenv().MotoHubCleanup)
end

local Rayfield = loadstring(game:HttpGet("https://sirius.menu/gen2"))()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer

-- Inicialização com timeout: evita ficar preso em WaitForChild indefinidamente.
local function waitFor(parent, childName, timeout)
    local obj = parent:WaitForChild(childName, timeout or 12)
    if not obj then
        warn("[MotoHub] ERRO: não encontrou '" .. childName .. "' dentro de " .. parent:GetFullName())
    else
        print("[MotoHub] OK: " .. obj:GetFullName())
    end
    return obj
end

local function safeRequire(moduleScript, label)
    if not moduleScript then
        warn("[MotoHub] ERRO: módulo ausente: " .. label)
        return nil
    end
    local ok, result = pcall(require, moduleScript)
    if not ok then
        warn("[MotoHub] ERRO ao carregar " .. label .. ": " .. tostring(result))
        return nil
    end
    print("[MotoHub] OK: módulo carregado: " .. label)
    return result
end

print("[MotoHub] Iniciando dependências...")
local BikesFolder = waitFor(workspace, "Bikes", 12)
if not BikesFolder then return end

local QuietRiders = waitFor(ReplicatedStorage, "QuietRiders", 12)
if not QuietRiders then
    warn("[MotoHub] Inicialização interrompida: ReplicatedStorage.QuietRiders não existe/ não está replicado neste jogo.")
    return
end

local BikesConfigFolder = waitFor(QuietRiders, "Bikes", 12)
local BikeNamesScript = waitFor(QuietRiders, "BikeNames", 12)
local HighwayScript = waitFor(QuietRiders, "Highway", 12)
if not BikesConfigFolder or not BikeNamesScript or not HighwayScript then
    warn("[MotoHub] Inicialização interrompida: faltam dependências do QuietRiders.")
    return
end

local BikeNamesModule = safeRequire(BikeNamesScript, "BikeNames")
local HighwayModule = safeRequire(HighwayScript, "Highway")
if not BikeNamesModule or not HighwayModule then
    warn("[MotoHub] Inicialização interrompida: um ou mais módulos não puderam ser carregados.")
    return
end
print("[MotoHub] Dependências iniciais carregadas.")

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

local function getDebugRemote()
    local ps = LocalPlayer:FindFirstChild("PlayerScripts")
    local qr = ps and ps:FindFirstChild("QuietRidersClient")
    return qr and qr:FindFirstChild("QuietRidersDebug")
end

local function deepCopy(t)
    if type(t) ~= "table" then return t end
    local copy = {}
    for k, v in pairs(t) do copy[k] = deepCopy(v) end
    return copy
end

-- ==========================================
-- ESTADO GLOBAL DO HUB
-- ==========================================
local State = {
    PowerMult = 1,
    TopSpeedMult = 1,
    NitroActive = false,
    NitroPower = 60,
    AutoGas = false,

    GripMult = 1,
    BrakeMult = 1,
    LeanAngle = 45,
    AgilityMult = 1,

    WheelieAnyBike = false,
    AutoWheelie = false,
    AutoStoppie = false,
    AutoBurnout = false,

    FlyEnabled = false,
    FlySpeed = 120,
    JumpPower = 55,
    LowGravity = false,

    NoCrash = false,
    GhostTraffic = false,
    AutoRecover = false,
    NoDeathScreen = false,
    NoCameraShake = false,

    WalkSpeedEnabled = false,
    WalkSpeedValue = 16,
    Noclip = false,

    AutoRide = false,
    AutoRideSpeed = 180,
    AutoRideLane = 2,
    AutoRideWeave = true,
    AutoRideWheelie = false,
    AutoPunch = false,
    LongReach = false,
    AntiAFK = true,

    EspPilots = false,
    EspSpeed = false,
    PlayerChams = false,
    TrafficEsp = false,
    ShowMirrors = false,
    FindMyBike = false,

    NonstopFlames = false,
    CustomFlameEnabled = false,
    FlameColor = Color3.fromRGB(255, 110, 20),
    UnderglowEnabled = false,
    RainbowUnderglow = false,
    UnderglowColor = Color3.fromRGB(0, 170, 255),
    CustomPaintEnabled = false,
    RainbowPaint = false,
    PaintColor = Color3.fromRGB(220, 30, 30),
    BikeTrail = false,

    SpoofStatsId = "Original",
    SpoofSoundId = "Original",
    TurboH2Drag = false,
    SpeedoMult = 1,

    LockTime = false,
    TimeValue = 14,
    NoFog = false,
    FOVEnabled = false,
    FOVValue = 70,
    ZoomEnabled = false,
    ZoomValue = 30
}

local OriginalConfigs = {}
local BikeListNames = {}
local DisplayToIdMap = {}

for id, info in pairs(BikeNamesModule.Bikes) do
    local dName = info.Display or id
    table.insert(BikeListNames, dName)
    DisplayToIdMap[dName] = id
end
table.sort(BikeListNames)

local FleetMixAssets = {
    ["CBR1000RRR"] = "115009922105632", ["CBR600RR21"] = "80096421289513",
    ["R6_2017"] = "126165244034055", ["ZX6R24"] = "70451427875947",
    ["Z800"] = "113029613413065", ["R7_2022"] = "101869602668276",
    ["R9_2025"] = "101869602668276", ["PanigaleV4S"] = "94470820993179",
    ["M1000RRDrag"] = "124771761584190", ["HayabusaTT"] = "100788383877139",
    ["Hayabusa1300"] = "92931920557008", ["MT09"] = "121140904513547",
    ["R1_2017"] = "101869602668276", ["PanigaleV4R"] = "94470820993179",
    ["GSXR1000"] = "121807728605758", ["ZX10R16"] = "97291389839968",
    ["ZX10R21"] = "94933643352229", ["S1000RR25"] = "86899346063638",
    ["Superbike1000"] = "124771761584190", ["GSXR1000Drag"] = "121807728605758",
    ["S1000HP4"] = "86899346063638", ["StreetfighterV4L"] = "94470820993179"
}

local function getBikeData(mod)
    local ok, data = pcall(require, mod)
    if not ok or type(data) ~= "table" then return nil end
    if not OriginalConfigs[mod.Name] then
        OriginalConfigs[mod.Name] = deepCopy(data)
    end
    return data, OriginalConfigs[mod.Name]
end

for _, mod in ipairs(BikesConfigFolder:GetChildren()) do
    if mod:IsA("ModuleScript") then getBikeData(mod) end
end

local function getMyBike()
    for _, bike in ipairs(BikesFolder:GetChildren()) do
        if bike:GetAttribute("OwnerId") == LocalPlayer.UserId or bike:GetAttribute("DriverId") == LocalPlayer.UserId then
            return bike
        end
    end
    return nil
end

local function getRealBikeId(bikeModel)
    if not bikeModel then return nil end
    return bikeModel:GetAttribute("OriginalBikeId") or bikeModel:GetAttribute("Bike") or bikeModel.Name:match("_(.+)$")
end

-- ==========================================
-- CONFIGURAÇÃO DE MOTOR, FÍSICA E ÁUDIO
-- ==========================================
local function rescaleAudioLayers(targetAudio, sourceAudio, targetIdle, targetRedline, sourceIdle, sourceRedline)
    if not targetAudio or not sourceAudio then return end
    local rescaled = deepCopy(sourceAudio)
    local sRange = math.max(1000, (sourceRedline or 14000) - (sourceIdle or 1200))
    local tRange = math.max(1000, (targetRedline or 14000) - (targetIdle or 1200))

    if rescaled.Layers then
        for _, layer in ipairs(rescaled.Layers) do
            if layer.RPM then
                local ratio = math.clamp((layer.RPM - (sourceIdle or 1200)) / sRange, 0, 1.1)
                layer.RPM = math.floor((targetIdle or 1200) + ratio * tRange)
            end
            if layer.CoastRPM then
                local cRatio = math.clamp((layer.CoastRPM - (sourceIdle or 1200)) / sRange, 0, 1.1)
                layer.CoastRPM = math.floor((targetIdle or 1200) + cRatio * tRange)
            end
        end
    end
    return rescaled
end

local function applyAllBikeMods()
    local srcStats = (State.SpoofStatsId ~= "Original") and OriginalConfigs[State.SpoofStatsId] or nil
    local srcAudio = (State.SpoofSoundId ~= "Original") and OriginalConfigs[State.SpoofSoundId] or nil

    for _, mod in ipairs(BikesConfigFolder:GetChildren()) do
        if mod:IsA("ModuleScript") then
            local data, orig = getBikeData(mod)
            if data and orig then
                local base = srcStats or orig
                for _, key in ipairs({"Engine", "Transmission", "Tires", "Suspension", "Aero", "Brakes", "Handling", "Electronics", "Mass", "Modes"}) do
                    if base[key] then data[key] = deepCopy(base[key]) end
                end

                local tIdle = (data.Engine and data.Engine.IdleRPM) or 1200
                local tRed = (data.Engine and data.Engine.Redline) or 14000
                if srcAudio and srcAudio.Audio then
                    local sIdle = (srcAudio.Engine and srcAudio.Engine.IdleRPM) or 1200
                    local sRed = (srcAudio.Engine and srcAudio.Engine.Redline) or 14000
                    data.Audio = rescaleAudioLayers(data.Audio, srcAudio.Audio, tIdle, tRed, sIdle, sRed)
                elseif orig.Audio then
                    data.Audio = deepCopy(orig.Audio)
                end

                if data.Engine and data.Engine.Torque and base.Engine and base.Engine.Torque then
                    for i, pair in ipairs(base.Engine.Torque) do
                        if data.Engine.Torque[i] then
                            data.Engine.Torque[i][2] = pair[2] * State.PowerMult
                        end
                    end
                end
                if data.Transmission and base.Transmission then
                    data.Transmission.ClutchCapacity = (base.Transmission.ClutchCapacity or 260) * math.max(1, State.PowerMult * 1.25)
                    data.Transmission.Final = (base.Transmission.Final or 2.5) / State.TopSpeedMult
                end

                local newRedline = math.floor(tRed * State.TopSpeedMult)
                if data.Engine then
                    data.Engine.Redline = newRedline
                    data.Engine.ShiftLight = math.floor(newRedline * 0.95)
                    local lastIdx = #data.Engine.Torque
                    if lastIdx > 0 and data.Engine.Torque[lastIdx] then
                        data.Engine.Torque[lastIdx][1] = newRedline + 500
                    end
                end
                if data.Transmission and base.Transmission then
                    data.Transmission.AutoUpRPM = math.floor(newRedline * 0.97)
                    data.Transmission.AutoUpRPMLight = math.floor((base.Transmission.AutoUpRPMLight or 5400) * State.TopSpeedMult)
                end

                if data.Tires and base.Tires then
                    if data.Tires.Front and base.Tires.Front then
                        data.Tires.Front.Grip = (base.Tires.Front.Grip or 1.2) * State.GripMult
                    end
                    if data.Tires.Rear and base.Tires.Rear then
                        data.Tires.Rear.Grip = (base.Tires.Rear.Grip or 1.3) * State.GripMult
                    end
                end
                if data.Brakes and base.Brakes then
                    data.Brakes.FrontTorque = (base.Brakes.FrontTorque or 1100) * State.BrakeMult
                    data.Brakes.RearTorque = (base.Brakes.RearTorque or 550) * State.BrakeMult
                end
                if data.Handling and base.Handling then
                    data.Handling.MaxLean = State.LeanAngle
                    data.Handling.Agility = (base.Handling.Agility or 6) * State.AgilityMult
data.Handling.AgilityFast = (base.Handling.AgilityFast or 4.5) * State.AgilityMult
end
if data.Aero and base.Aero then
data.Aero.FrontWing = (base.Aero.FrontWing or 0.05) * math.max(1, State.PowerMult * 0.65)
end
if data.Stunts then
data.Stunts.Wheelie = State.WheelieAnyBike and true or (orig.Stunts and orig.Stunts.Wheelie)
data.Stunts.Stoppie = State.WheelieAnyBike and true or (orig.Stunts and orig.Stunts.Stoppie)
end
end
end
end
end
-- ==========================================
-- HOOKS (FLY, PULO, NO CRASH, ÁUDIO H2 DRAG, VELOCÍMETRO)
-- ==========================================
local activeDriver = nil
local pendingJump = false
local hooksDone = false
local function attachTurboToAudio(audioObj, bikeView)
if not audioObj or audioObj._hasTurbo then return end
audioObj._hasTurbo = true
local folder = audioObj.folder
if not folder then return end
local function makeChan(name, tMin, tMax, loop)
local p = Instance.new("AudioPlayer")
p.Name = name
p.Asset = "rbxassetid://134150471773201"
p.Volume = 0
p.Looping = loop
p.PlaybackRegion = NumberRange.new(tMin, tMax)
if loop then p.LoopRegion = p.PlaybackRegion end
p.Parent = folder
if audioObj.wire and audioObj.out then
audioObj.wire(p, audioObj.out)
end
return p
end
local spoolA = makeChan("TurboSpoolA", 0.55, 2.75, true)
local spoolB = makeChan("TurboSpoolB", 3.55, 5.75, true)
local bypass = makeChan("TurboBypass", 6.0, 7.8, false)
local sA, sB, armed = 0, 0, false
local oldUpd = audioObj.update
audioObj.update = function(self, dt, firstPerson)
oldUpd(self, dt, firstPerson)
if not State.TurboH2Drag then
if sA > 0 or sB > 0 then
spoolA:Stop(); spoolB:Stop(); bypass:Stop()
sA, sB, armed = 0, 0, false
end
return
end
local st = bikeView.state
local thr = math.clamp(st.throttle or 0, 0, 1)
local red = (bikeView.config.Engine and bikeView.config.Engine.Redline) or 14000
local rpmRatio = (st.rpm or 0) / red
local load = math.clamp(((st.load or 0.5) - 0.4) * 2, 0, 1)
local target = thr * (load * 0.62 + 0.38)
local running = bikeView.bike:GetAttribute("Engine") and bikeView.bike:GetAttribute("State") ~= "Crashed"
local function stepSpool(plr, cur, tgt, rate)
local nxt = cur + (tgt - cur) * (1 - math.exp(-dt * rate))
if nxt > 0.01 and plr.IsReady and not plr.IsPlaying then
plr.TimePosition = plr.PlaybackRegion.Min
plr:Play()
elseif nxt < 0.004 and plr.IsPlaying then
plr:Stop()
end
plr.PlaybackSpeed = 0.58 + 0.49 * nxt
plr.Volume = nxt * 0.25
return nxt
end
if running then
local avg = (sA + sB) * 0.5
if thr > 0.32 and avg > 0.2 then armed = true end
if armed and thr < 0.08 then
armed = false
if avg > 0.1 and bypass.IsReady then
bypass.Volume = avg * 0.75
bypass.PlaybackSpeed = avg * 0.15 + 0.87
bypass.TimePosition = 6
bypass:Play()
end
end
sA = stepSpool(spoolA, sA, target * math.clamp((rpmRatio - 0.21) / 0.51, 0, 1), 6.3)
sB = stepSpool(spoolB, sB, target * math.clamp((rpmRatio - 0.28) / 0.54, 0, 1), 3.8)
else
spoolA:Stop(); spoolB:Stop(); bypass:Stop()
sA, sB, armed = 0, 0, false
end
end
end
local function initHooks()
if hooksDone then return end
hooksDone = true
-- 1. BikeDriver (Fly, Pulo, Nitro e No Crash)
local BikeDriver = getClientModule("BikeDriver")
if BikeDriver and BikeDriver.step then
local oldStep = BikeDriver.step
BikeDriver.step = function(self, dt, input)
activeDriver = self
if self and self.sim then
if State.NoCrash then
self.sim.crash = nil
self.grace = 1
end
if pendingJump then
pendingJump = false
self.sim.vel = self.sim.vel + Vector3.new(0, State.JumpPower / (self.S or 4.44), 0)
end
if State.NitroActive and self.root then
local fwd = self.root.CFrame.LookVector
self.sim.vel = self.sim.vel + fwd * (State.NitroPower * dt / (self.S or 4.44))
end
if State.FlyEnabled and self.root then
local cam = workspace.CurrentCamera
local moveDir = Vector3.zero
if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir += cam.CFrame.LookVector end
if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir -= cam.CFrame.LookVector end
if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir += cam.CFrame.RightVector end
if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir -= cam.CFrame.RightVector end
if UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsKeyDown(Enum.KeyCode.E) then moveDir += Vector3.new(0, 1, 0) end
if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.Q) then moveDir -= Vector3.new(0, 1, 0) end
local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
if hum and hum.MoveDirection.Magnitude > 0.05 then
local flatLook = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
local flatRight = Vector3.new(cam.CFrame.RightVector.X, 0, cam.CFrame.RightVector.Z)
if flatLook.Magnitude > 0.01 then flatLook = flatLook.Unit end
if flatRight.Magnitude > 0.01 then flatRight = flatRight.Unit end
local fwdAmt = hum.MoveDirection:Dot(flatLook)
local rightAmt = hum.MoveDirection:Dot(flatRight)
moveDir += (cam.CFrame.LookVector * fwdAmt) + (cam.CFrame.RightVector * rightAmt)
end
if moveDir.Magnitude > 0 then moveDir = moveDir.Unit end
local flyMeters = moveDir * (State.FlySpeed / (self.S or 4.44))
self.sim.vel = flyMeters
self.sim.ang = Vector3.zero
self.sim.pos = self.sim.pos + flyMeters * dt
self.sim.crash = nil
local flatCam = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
if flatCam.Magnitude > 0.01 then
self.sim.rot = CFrame.lookAt(Vector3.zero, flatCam.Unit)
end
self.root.CFrame = CFrame.new(self.sim.pos * (self.S or 4.44)) * self.sim.rot
self.root.AssemblyLinearVelocity = moveDir * State.FlySpeed
self.root.AssemblyAngularVelocity = Vector3.zero
return
end
end
local res = oldStep(self, dt, input)
if State.NoCrash and self and self.sim then
self.sim.crash = nil
end
return res
end
end
-- 2. CrashScreen (No Death Screen)
local CrashScreen = getClientModule("CrashScreen")
if CrashScreen then
local oldShow = CrashScreen.show
CrashScreen.show = function(...)
if State.NoDeathScreen then
local cs = LocalPlayer:FindFirstChild("PlayerGui") and LocalPlayer.PlayerGui:FindFirstChild("QRCrashScreen")
if cs then cs.Enabled = false end
return
end
return oldShow(...)
end
CrashScreen.fatal = function(...)
if State.NoDeathScreen then return false end
return false
end
end
-- 3. Traffic (Ghost Traffic)
local TrafficMod = getClientModule("Traffic")
if TrafficMod then
local oldTouch = TrafficMod.touch
TrafficMod.touch = function(...)
if State.GhostTraffic then return nil end
return oldTouch(...)
end
local oldSolid = TrafficMod.solid
TrafficMod.solid = function(pos)
if State.GhostTraffic then return oldSolid(nil) end
return oldSolid(pos)
end
end
-- 4. BikeView (Speedometer Spoofer)
local BikeViewMod = getClientModule("BikeView")
if BikeViewMod and BikeViewMod.update then
local oldViewUpd = BikeViewMod.update
BikeViewMod.update = function(self, dt, st, near)
if st and type(st) == "table" and st.speed and State.SpeedoMult ~= 1 then
local fakeSt = table.clone(st)
fakeSt.speed = st.speed * State.SpeedoMult
return oldViewUpd(self, dt, fakeSt, near)
end
return oldViewUpd(self, dt, st, near)
end
end
-- 5. BikeAudio (Troca Definitiva de Ronco + Turbina H2 Drag)
local BikeAudioMod = getClientModule("BikeAudio")
if BikeAudioMod and BikeAudioMod.new then
local oldAudioNew = BikeAudioMod.new
BikeAudioMod.new = function(bikeView, isLocal)
local audioObj
if isLocal and State.SpoofSoundId ~= "Original" then
local targetId = State.SpoofSoundId
local origAttr = bikeView.bike:GetAttribute("Bike")
if not bikeView.bike:GetAttribute("OriginalBikeId") then
bikeView.bike:SetAttribute("OriginalBikeId", origAttr)
end
local srcCfg = OriginalConfigs[targetId]
local fakeCfg = deepCopy(bikeView.config)
if srcCfg and srcCfg.Audio then
local tIdle = (fakeCfg.Engine and fakeCfg.Engine.IdleRPM) or 1200
local tRed = (fakeCfg.Engine and fakeCfg.Engine.Redline) or 14000
local sIdle = (srcCfg.Engine and srcCfg.Engine.IdleRPM) or 1200
local sRed = (srcCfg.Engine and srcCfg.Engine.Redline) or 14000
fakeCfg.Audio = rescaleAudioLayers(fakeCfg.Audio, srcCfg.Audio, tIdle, tRed, sIdle, sRed)
end
local proxyView = setmetatable({ config = fakeCfg }, { __index = bikeView, __newindex = bikeView })
if targetId == "H2Drag" then
local h2Mod = getClientModule("H2DragAudio")
audioObj = h2Mod and h2Mod.new(proxyView, isLocal) or oldAudioNew(proxyView, isLocal)
elseif FleetMixAssets[targetId] then
local fleetMod = getClientModule("FleetMix")
audioObj = fleetMod and fleetMod.new(proxyView, isLocal, FleetMixAssets[targetId]) or oldAudioNew(proxyView, isLocal)
else
bikeView.bike:SetAttribute("Bike", targetId)
audioObj = oldAudioNew(proxyView, isLocal)
bikeView.bike:SetAttribute("Bike", origAttr)
end
else
audioObj = oldAudioNew(bikeView, isLocal)
end
if isLocal and audioObj then
attachTurboToAudio(audioObj, bikeView)
end
return audioObj
end
end
end
local function forceReloadMyBikeAudio()
local myBike = getMyBike()
if not myBike then return end
local ps = LocalPlayer:FindFirstChild("PlayerScripts")
local qr = ps and ps:FindFirstChild("QuietRidersClient")
local BikeViewMod = qr and safeRequire(qr:FindFirstChild("BikeView"), "BikeView")
local BikeAudioMod = qr and safeRequire(qr:FindFirstChild("BikeAudio"), "BikeAudio")
if not (BikeViewMod and BikeAudioMod) then return end
for _, gcObj in ipairs(getgc(true)) do
if type(gcObj) == "table" and rawget(gcObj, "bike") == myBike and rawget(gcObj, "audio") then
pcall(function() gcObj.audio:destroy() end)
gcObj.audio = BikeAudioMod.new(gcObj, true)
break
end
end
end
-- ==========================================
-- MOTO HUB v5 (QUIET RIDERS) - PARTE 2/2
-- ==========================================

-- ==========================================
-- CONTROLES MOBILE & TECLADO (NITRO E PULO)
-- ==========================================
local IsMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local MobileGui = Instance.new("ScreenGui")
MobileGui.Name = "MotoHubMobileUI"
MobileGui.ResetOnSpawn = false
MobileGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local function createMobileBtn(name, labelText, pos, color, onDown, onUp)
    local btn = Instance.new("TextButton")
    btn.Name = name
    btn.Size = UDim2.new(0, 68, 0, 68)
    btn.Position = pos
    btn.BackgroundColor3 = color
    btn.BackgroundTransparency = 0.2
    btn.Text = labelText
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.AutoButtonColor = true
    btn.Draggable = true
    btn.Visible = false
    btn.Parent = MobileGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = btn

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.new(1, 1, 1)
    stroke.Thickness = 2
    stroke.Transparency = 0.45
    stroke.Parent = btn

    btn.MouseButton1Down:Connect(function() if onDown then onDown() end end)
    btn.MouseButton1Up:Connect(function() if onUp then onUp() end end)
    btn.TouchEnded:Connect(function() if onUp then onUp() end end)
    return btn
end

local NitroMobileBtn = createMobileBtn("NitroBtn", "NITRO", UDim2.new(0.82, 0, 0.42, 0), Color3.fromRGB(0, 140, 255),
    function() State.NitroActive = true end,
    function() State.NitroActive = false end
)

local JumpMobileBtn = createMobileBtn("JumpBtn", "PULAR", UDim2.new(0.82, 0, 0.56, 0), Color3.fromRGB(255, 130, 0),
    function() if getMyBike() then pendingJump = true end end,
    nil
)

local Connections = {}
table.insert(Connections, UserInputService.InputBegan:Connect(function(inp, gp)
    if gp then return end
    if inp.KeyCode == Enum.KeyCode.LeftShift and NitroMobileBtn.Visible then
        State.NitroActive = true
    elseif inp.KeyCode == Enum.KeyCode.Space and JumpMobileBtn.Visible and getMyBike() then
        pendingJump = true
    end
end))

table.insert(Connections, UserInputService.InputEnded:Connect(function(inp)
    if inp.KeyCode == Enum.KeyCode.LeftShift then
        State.NitroActive = false
    end
end))

-- ==========================================
-- GERENCIADORES DE ESP E ESTÉTICA
-- ==========================================
local EspCache = {}
local ChamsCache = {}
local TrafficEspCache = {}
local MirrorEspCache = {}
local MyBikeMarker = nil
local ActiveUnderglow = nil
local ActiveTrail = nil

local function clearTableInstances(tbl)
    for k, obj in pairs(tbl) do
        if typeof(obj) == "Instance" then obj:Destroy()
        elseif type(obj) == "table" and obj.gui then obj.gui:Destroy() end
        tbl[k] = nil
    end
end

local function createPilotEsp(bikeModel)
    if not bikeModel:IsA("Model") or EspCache[bikeModel] then return end
    if bikeModel:GetAttribute("OwnerId") == LocalPlayer.UserId then return end

    local pName = bikeModel.Name:match("^([^_]+)") or "Piloto"
    local bId = getRealBikeId(bikeModel)
    local bName = (bId and BikeNamesModule.of(bId)) or bId or "Moto"
    local spm = (bId and OriginalConfigs[bId] and OriginalConfigs[bId].Geometry and OriginalConfigs[bId].Geometry.StudsPerMeter) or 4.44

    local bb = Instance.new("BillboardGui")
    bb.Name = "QREspPilot"
    bb.AlwaysOnTop = true
    bb.Size = UDim2.new(0, 220, 0, 56)
    bb.StudsOffset = Vector3.new(0, 3.8, 0)
    bb.Adornee = bikeModel.PrimaryPart or bikeModel:FindFirstChildWhichIsA("BasePart")
    bb.Parent = bikeModel

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.fromScale(1, 1)
    lbl.BackgroundTransparency = 1
    lbl.TextColor3 = Color3.new(1, 1, 1)
    lbl.TextStrokeTransparency = 0.2
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 13
    lbl.Text = pName .. "\n[" .. bName .. "]"
    lbl.Parent = bb

    EspCache[bikeModel] = { gui = bb, label = lbl, pName = pName, bName = bName, spm = spm }
end

-- ==========================================
-- INTERFACE RAYFIELD GEN2 (5 ABAS)
-- ==========================================
local Window = Rayfield:CreateWindow({
    name = "Moto Hub",
    subtitle = "Quiet Riders v5",
    sidebarLayout = not IsMobile,
    theme = "default"
})

local InfoVehicleText, InfoTelemetryText, InfoTuningText

-- 1. ABA: INFORMAÇÕES (DESIGN LIMPO E ORGANIZADO)
do
    local TabInfo = Window:CreateTab({ name = "Informações", icon = "lucide:info" })

    TabInfo:CreateSection({ name = "Moto & Piloto" })
    InfoVehicleText = TabInfo:CreateText({
        text = "Modelo: Nenhuma moto ativa\nEstado: A pé  |  Motor: Desligado"
    })

    TabInfo:CreateSection({ name = "Telemetria em Tempo Real" })
    InfoTelemetryText = TabInfo:CreateText({
        text = "Velocidade: 0 KM/H  |  Marcha: N\nTorque Máx: 0 Nm  |  Corte: 0 RPM"
    })

    TabInfo:CreateSection({ name = "Modificações Ativas" })
    InfoTuningText = TabInfo:CreateText({
        text = "Potência: 1.0x  |  Vel. Máx: 1.0x\nRonco: Original  |  Turbina H2: Desativada"
    })

    TabInfo:CreateSection({ name = "Ações Rápidas" })
    TabInfo:CreateButton({
        name = "Ir até Minha Moto",
        description = "Teleporta você diretamente para cima da sua moto",
        callback = function()
            local b = getMyBike()
            local char = LocalPlayer.Character
            if b and b.PrimaryPart and char and char.PrimaryPart then
                char:PivotTo(b.PrimaryPart.CFrame * CFrame.new(0, 3.5, 0))
            end
        end
    })

    TabInfo:CreateButton({
        name = "Desvirar Moto",
        description = "Reseta a moto na pista caso tenha caído",
        callback = function()
            local dbg = getDebugRemote()
            if dbg then dbg:Invoke("do", "Recover") end
        end
    })

    TabInfo:CreateButton({
        name = "Restaurar Padrões",
        description = "Reseta potência, velocidade, aderência e ronco",
        callback = function()
            State.PowerMult = 1; State.TopSpeedMult = 1
            State.GripMult = 1; State.BrakeMult = 1
            State.SpoofStatsId = "Original"; State.SpoofSoundId = "Original"
            State.TurboH2Drag = false
            applyAllBikeMods()
            forceReloadMyBikeAudio()
        end
    })
end

-- 2. ABA: MOTO
do
    local TabMoto = Window:CreateTab({ name = "Moto", icon = "lucide:bike" })

    TabMoto:CreateSection({ name = "Motor & Impulso" })
    TabMoto:CreateSlider({
        name = "Potência",
        range = { 1, 2.5 }, increment = 0.05, value = 1, suffix = "x",
        callback = function(v) State.PowerMult = v; applyAllBikeMods() end
    })
    TabMoto:CreateSlider({
        name = "Velocidade Máxima",
        range = { 1, 1.6 }, increment = 0.05, value = 1, suffix = "x",
        callback = function(v) State.TopSpeedMult = v; applyAllBikeMods() end
    })
    TabMoto:CreateToggle({
        name = "Botão Nitro",
        description = "Ativa nitro no Shift (PC) ou botão na tela (Mobile)",
        value = false,
        callback = function(s) initHooks(); NitroMobileBtn.Visible = s; if not s then State.NitroActive = false end end
    })
    TabMoto:CreateSlider({
        name = "Força do Nitro",
        range = { 20, 150 }, increment = 5, value = 60,
        callback = function(v) State.NitroPower = v end
    })
    TabMoto:CreateToggle({
        name = "Acelerador Automático",
        value = false,
        callback = function(s) State.AutoGas = s end
    })

    TabMoto:CreateSection({ name = "Dirigibilidade" })
    TabMoto:CreateSlider({
        name = "Aderência",
        range = { 1, 3 }, increment = 0.1, value = 1, suffix = "x",
        callback = function(v) State.GripMult = v; applyAllBikeMods() end
    })
    TabMoto:CreateSlider({
        name = "Freios",
        range = { 1, 3 }, increment = 0.1, value = 1, suffix = "x",
        callback = function(v) State.BrakeMult = v; applyAllBikeMods() end
    })
    TabMoto:CreateSlider({
        name = "Inclinação Máxima",
        range = { 35, 70 }, increment = 1, value = 45, suffix = "°",
        callback = function(v) State.LeanAngle = v; applyAllBikeMods() end
    })
    TabMoto:CreateSlider({
        name = "Agilidade nas Curvas",
        range = { 1, 2.5 }, increment = 0.1, value = 1, suffix = "x",
        callback = function(v) State.AgilityMult = v; applyAllBikeMods() end
    })

    TabMoto:CreateSection({ name = "Manobras" })
    TabMoto:CreateToggle({
        name = "Grau em Qualquer Moto",
        description = "Libera empinar e RL até em motos de arrancada",
        value = false,
        callback = function(s) State.WheelieAnyBike = s; applyAllBikeMods() end
    })
    TabMoto:CreateToggle({
        name = "Empinar Automático",
        value = false,
        callback = function(s) State.AutoWheelie = s; if s then State.AutoStoppie = false; State.AutoBurnout = false end end
    })
    TabMoto:CreateToggle({
        name = "RL Automático",
        value = false,
        callback = function(s) State.AutoStoppie = s; if s then State.AutoWheelie = false; State.AutoBurnout = false end end
    })
    TabMoto:CreateToggle({
        name = "Borrachão Automático",
        value = false,
        callback = function(s) State.AutoBurnout = s; if s then State.AutoWheelie = false; State.AutoStoppie = false end end
    })

    TabMoto:CreateSection({ name = "Voo & Ar" })
    TabMoto:CreateToggle({
        name = "Fly Moto",
        description = "Voe livremente direcionando pela câmera e analógico/WASD",
        value = false,
        callback = function(s) initHooks(); State.FlyEnabled = s end
    })
    TabMoto:CreateSlider({
        name = "Velocidade do Fly",
        range = { 30, 350 }, increment = 10, value = 120,
        callback = function(v) State.FlySpeed = v end
})
TabMoto:CreateToggle({
name = "Pulo Moto",
description = "Pule com a moto no Espaço (PC) ou botão PULAR (Mobile)",
value = false,
callback = function(s) initHooks(); JumpMobileBtn.Visible = s end
})
TabMoto:CreateSlider({
name = "Altura do Pulo",
range = { 25, 150 }, increment = 5, value = 55,
callback = function(v) State.JumpPower = v end
})
TabMoto:CreateToggle({
name = "Gravidade Baixa",
value = false,
callback = function(s) State.LowGravity = s; workspace.Gravity = s and 65 or 196.2 end
})
TabMoto:CreateSection({ name = "Proteção" })
TabMoto:CreateToggle({
name = "Não Cair",
value = false,
callback = function(s) initHooks(); State.NoCrash = s end
})
TabMoto:CreateToggle({
name = "Atravessar Tráfego",
value = false,
callback = function(s) initHooks(); State.GhostTraffic = s end
})
TabMoto:CreateToggle({
name = "Levantar Automático",
value = false,
callback = function(s) State.AutoRecover = s end
})
TabMoto:CreateToggle({
name = "Sem Tela de Morte",
value = false,
callback = function(s) initHooks(); State.NoDeathScreen = s end
})
TabMoto:CreateToggle({
name = "Sem Tremor de Câmera",
value = false,
callback = function(s)
local sm = getClientModule("Settings")
if sm then sm.HeadBob = s and 0 or 2 end
end
})
TabMoto:CreateSection({ name = "Personagem" })
TabMoto:CreateToggle({
name = "Velocidade a Pé",
value = false,
callback = function(s) State.WalkSpeedEnabled = s end
})
TabMoto:CreateSlider({
name = "Valor da Velocidade",
range = { 16, 100 }, increment = 2, value = 24,
callback = function(v) State.WalkSpeedValue = v end
})
TabMoto:CreateToggle({
name = "Atravessar Paredes",
value = false,
callback = function(s) State.Noclip = s end
})
end
-- 3. ABA: AUTO
do
local TabAuto = Window:CreateTab({ name = "Auto", icon = "lucide:bot" })
TabAuto:CreateSection({ name = "Piloto Automático" })
TabAuto:CreateToggle({
name = "Ativar Auto Ride",
value = false,
callback = function(s)
State.AutoRide = s
if not s then
local dbg = getDebugRemote()
if dbg then dbg:Invoke("input", nil) end
end
end
})
TabAuto:CreateSlider({
name = "Velocidade Alvo",
range = { 60, 420 }, increment = 10, value = 180, suffix = " KM/H",
callback = function(v) State.AutoRideSpeed = v end
})
TabAuto:CreateSlider({
name = "Faixa Preferida",
range = { 1, 4 }, increment = 1, value = 2,
callback = function(v) State.AutoRideLane = v end
})
TabAuto:CreateToggle({
name = "Desviar de Carros",
value = true,
callback = function(s) State.AutoRideWeave = s end
})
TabAuto:CreateToggle({
name = "Empinar nas Retas",
value = false,
callback = function(s) State.AutoRideWheelie = s end
})
TabAuto:CreateSection({ name = "Retrovisores" })
TabAuto:CreateToggle({
name = "Soco Automático",
description = "Quebra retrovisores automaticamente ao passar perto",
value = false,
callback = function(s) State.AutoPunch = s end
})
TabAuto:CreateToggle({
name = "Longo Alcance",
description = "Aumenta a distância do soco nos retrovisores",
value = false,
callback = function(s)
local m = getClientModule("Mirrors")
if m and m.Tuning then
m.Tuning.Reach = s and 14 or 1.35
m.Tuning.Touch = s and 10 or 0.85
end
end
})
TabAuto:CreateSection({ name = "Geral" })
TabAuto:CreateToggle({
name = "Anti AFK",
value = true,
callback = function(s) State.AntiAFK = s end
})
end
-- 4. ABA: ESP
do
local TabESP = Window:CreateTab({ name = "ESP", icon = "lucide:eye" })
TabESP:CreateSection({ name = "Pilotos" })
TabESP:CreateToggle({
name = "ESP Pilotos",
description = "Mostra nome e modelo da moto dos jogadores",
value = false,
callback = function(s)
State.EspPilots = s
if s then
for _, b in ipairs(BikesFolder:GetChildren()) do createPilotEsp(b) end
else
clearTableInstances(EspCache)
end
end
})
TabESP:CreateToggle({
name = "Mostrar Velocidade",
value = false,
callback = function(s) State.EspSpeed = s end
})
TabESP:CreateToggle({
name = "Contorno Pilotos",
value = false,
callback = function(s)
State.PlayerChams = s
if not s then clearTableInstances(ChamsCache) end
end
})
TabESP:CreateSection({ name = "Estrada & Veículos" })
TabESP:CreateToggle({
name = "ESP Tráfego",
value = false,
callback = function(s)
State.TrafficEsp = s
if not s then clearTableInstances(TrafficEspCache) end
end
})
TabESP:CreateToggle({
name = "Destacar Retrovisores",
value = false,
callback = function(s)
State.ShowMirrors = s
if not s then clearTableInstances(MirrorEspCache) end
end
})
TabESP:CreateToggle({
name = "Encontrar Minha Moto",
description = "Marca sua moto com contorno verde e distância",
value = false,
callback = function(s)
State.FindMyBike = s
if not s and MyBikeMarker then
MyBikeMarker:Destroy()
MyBikeMarker = nil
end
end
})
end
-- 5. ABA: PERSONALIZAÇÃO
do
local TabPers = Window:CreateTab({ name = "Personalização", icon = "lucide:palette" })
TabPers:CreateSection({ name = "Escapamento" })
TabPers:CreateToggle({
name = "Fogo Contínuo",
value = false,
callback = function(s) State.NonstopFlames = s end
})
TabPers:CreateToggle({
name = "Cor Personalizada",
value = false,
callback = function(s) State.CustomFlameEnabled = s end
})
TabPers:CreateColorPicker({
name = "Cor das Chamas",
color = Color3.fromRGB(255, 110, 20),
callback = function(c) State.FlameColor = c end
})
TabPers:CreateSection({ name = "Luzes, Pintura & Rastro" })
TabPers:CreateToggle({
name = "Neon Inferior",
value = false,
callback = function(s)
State.UnderglowEnabled = s
if not s and ActiveUnderglow then ActiveUnderglow:Destroy(); ActiveUnderglow = nil end
end
})
TabPers:CreateToggle({
name = "Neon RGB",
value = false,
callback = function(s) State.RainbowUnderglow = s end
})
TabPers:CreateColorPicker({
name = "Cor do Neon",
color = Color3.fromRGB(0, 170, 255),
callback = function(c) State.UnderglowColor = c end
})
TabPers:CreateToggle({
name = "Pintura Personalizada",
value = false,
callback = function(s) State.CustomPaintEnabled = s end
})
TabPers:CreateToggle({
name = "Pintura RGB",
value = false,
callback = function(s) State.RainbowPaint = s end
})
TabPers:CreateColorPicker({
name = "Cor da Moto",
color = Color3.fromRGB(220, 30, 30),
callback = function(c) State.PaintColor = c end
})
TabPers:CreateToggle({
name = "Rastro Luminoso",
value = false,
callback = function(s)
State.BikeTrail = s
if not s and ActiveTrail then ActiveTrail:Destroy(); ActiveTrail = nil end
end
})
TabPers:CreateSection({ name = "Spoofers" })
local bikeDropdown = { "Original" }
for _, n in ipairs(BikeListNames) do table.insert(bikeDropdown, n) end
TabPers:CreateDropdown({
name = "Simular Status",
description = "Copia motor, câmbio e física de outra moto",
options = bikeDropdown,
value = "Original",
callback = function(sel)
State.SpoofStatsId = (sel == "Original") and "Original" or (DisplayToIdMap[sel] or "Original")
applyAllBikeMods()
end
})
TabPers:CreateDropdown({
name = "Trocar Ronco",
description = "Aplica instantaneamente o som do motor escolhido",
options = bikeDropdown,
value = "Original",
callback = function(sel)
initHooks()
State.SpoofSoundId = (sel == "Original") and "Original" or (DisplayToIdMap[sel] or "Original")
applyAllBikeMods()
forceReloadMyBikeAudio()
end
})
TabPers:CreateToggle({
name = "Kit Turbina H2 Drag",
description = "Adiciona enchimento de turbina e espirro em qualquer moto",
value = false,
callback = function(s)
initHooks()
State.TurboH2Drag = s
forceReloadMyBikeAudio()
end
})
TabPers:CreateSlider({
name = "Multiplicar Velocímetro",
range = { 0.5, 3 }, increment = 0.1, value = 1, suffix = "x",
callback = function(v) initHooks(); State.SpeedoMult = v end
})
TabPers:CreateSection({ name = "Clima & Câmera" })
TabPers:CreateDropdown({
name = "Clima do Mapa",
options = { "Clear", "Cloudy", "Overcast", "Rain" },
value = "Clear",
callback = function(w)
local gfx = getClientModule("Graphics")
if gfx and gfx.setWeather then gfx.setWeather(w) end
end
})
TabPers:CreateToggle({
name = "Travar Horário",
value = false,
callback = function(s) State.LockTime = s end
})
TabPers:CreateSlider({
name = "Hora do Dia",
range = { 0, 23 }, increment = 1, value = 14, suffix = "h",
callback = function(v) State.TimeValue = v end
})
TabPers:CreateToggle({
name = "Remover Neblina",
value = false,
callback = function(s) State.NoFog = s end
})
TabPers:CreateToggle({
name = "Campo de Visão (FOV)",
value = false,
callback = function(s)
State.FOVEnabled = s
if not s and workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = 70 end
end
})
TabPers:CreateSlider({
name = "Valor do FOV",
range = { 50, 120 }, increment = 1, value = 70, suffix = "°",
callback = function(v) State.FOVValue = v end
})
TabPers:CreateToggle({
name = "Zoom Livre",
value = false,
callback = function(s)
State.ZoomEnabled = s
if not s then LocalPlayer.CameraMaxZoomDistance = 128 end
end
})
TabPers:CreateSlider({
name = "Distância Máx. Zoom",
range = { 15, 250 }, increment = 5, value = 30,
callback = function(v) State.ZoomValue = v end
})
end
-- ==========================================
-- LOOPS DE ATUALIZAÇÃO E LIMPEZA
-- ==========================================
table.insert(Connections, BikesFolder.ChildAdded:Connect(function(c)
if State.EspPilots then task.wait(0.25); createPilotEsp(c) end
end))
table.insert(Connections, BikesFolder.ChildRemoved:Connect(function(c)
if EspCache[c] then
if EspCache[c].gui then EspCache[c].gui:Destroy() end
EspCache[c] = nil
end
end))
table.insert(Connections, LocalPlayer.Idled:Connect(function()
if State.AntiAFK then
local vu = game:GetService("VirtualUser")
vu:CaptureController()
vu:ClickButton2(Vector2.new())
end
end))
local slowTick = 0
table.insert(Connections, RunService.RenderStepped:Connect(function(dt)
local myBike = getMyBike()
local myRoot = myBike and (myBike:FindFirstChild("Root") or myBike.PrimaryPart)
local char = LocalPlayer.Character
local hum = char and char:FindFirstChildOfClass("Humanoid")
local dbg = getDebugRemote()
local rgbColor = Color3.fromHSV((os.clock() * 0.25) % 1, 0.9, 1)
-- 1. Personagem (WalkSpeed & Noclip)
if hum and State.WalkSpeedEnabled then
hum.WalkSpeed = State.WalkSpeedValue
end
if char and State.Noclip then
for _, p in ipairs(char:GetDescendants()) do
if p:IsA("BasePart") then p.CanCollide = false end
end
end
-- 2. Auto Gas / Manobras / Auto Ride / Auto Recover / Auto Punch
if myBike and myRoot and dbg then
local bState = myBike:GetAttribute("State")
if State.AutoRecover and bState == "Crashed" then
dbg:Invoke("do", "Recover")
end
if State.AutoPunch then
local mMod = getClientModule("Mirrors")
if mMod and mMod.find then
for _, gcObj in ipairs(getgc(true)) do
if type(gcObj) == "table" and rawget(gcObj, "bike") == myBike and rawget(gcObj, "rig") then
if mMod.find(gcObj, 0.8) then dbg:Invoke("do", "Punch") end
break
end
end
end
end
if State.AutoRide and bState == "Riding" then
local spm = 4.44
local kmh = (myRoot.AssemblyLinearVelocity.Magnitude / spm) * 3.6
local s, lat = HighwayModule.project(myRoot.Position)
local targetLane = State.AutoRideLane
if State.AutoRideWeave then
local tMod = getClientModule("Traffic")
if tMod and tMod.cars then
local bestLane = targetLane
local minDanger = 999
for lane = 1, 4 do
local lLat = HighwayModule.laneLat(lane)
local danger = math.abs(lane - targetLane) * 0.5
for _, car in pairs(tMod.cars) do
if car.s and car.lat then
local ahead = HighwayModule.ahead(s, car.s)
if ahead > -15 and ahead < 160 and math.abs(car.lat - lLat) < 10 then
danger = danger + (200 - ahead)
end
end
end
if danger < minDanger then minDanger = danger; bestLane = lane end
end
targetLane = bestLane
end
end
local desiredLat = HighwayModule.laneLat(targetLane)
local latErr = desiredLat - lat
local steerCmd = math.clamp(latErr * 0.08, -0.75, 0.75)
local thrCmd = (kmh < State.AutoRideSpeed) and 1 or 0
local brkCmd = (kmh > State.AutoRideSpeed + 12) and 0.4 or 0
local curv = math.abs(HighwayModule.curvature(s + 80))
local bodyCmd = (State.AutoRideWheelie and curv < 0.002 and kmh > 60 and kmh < State.AutoRideSpeed) and 1 or 0
dbg:Invoke("input", {
throttle = thrCmd, steer = steerCmd,
brakeFront = brkCmd, brakeRear = 0, body = bodyCmd, tuck = (bodyCmd == 0 and kmh > 140)
})
elseif State.AutoGas or State.AutoWheelie or State.AutoStoppie or State.AutoBurnout then
local ov = {}
if State.AutoGas then ov.throttle = 1 end
if State.AutoWheelie then ov.throttle = 1; ov.body = 1 end
if State.AutoStoppie then ov.brakeFront = 0.85; ov.body = -1 end
if State.AutoBurnout then ov.throttle = 1; ov.brakeFront = 1 end
dbg:Invoke("input", ov)
end
end
-- 3. Estética da Moto (Chamas, Neon, Pintura, Rastro)
if myBike and myRoot then
local exhaust = myRoot:FindFirstChild("Exhaust")
if exhaust and (State.NonstopFlames or State.CustomFlameEnabled) then
for _, pe in ipairs(exhaust:GetChildren()) do
if pe:IsA("ParticleEmitter") then
if State.NonstopFlames then pe.Rate = 85; pe.Enabled = true end
if State.CustomFlameEnabled then pe.Color = ColorSequence.new(State.FlameColor) end
end
end
end
if State.UnderglowEnabled then
if not ActiveUnderglow or ActiveUnderglow.Parent ~= myRoot then
if ActiveUnderglow then ActiveUnderglow:Destroy() end
ActiveUnderglow = Instance.new("PointLight")
ActiveUnderglow.Range = 14
ActiveUnderglow.Brightness = 3.5
ActiveUnderglow.Parent = myRoot
end
ActiveUnderglow.Color = State.RainbowUnderglow and rgbColor or State.UnderglowColor
end
if State.CustomPaintEnabled or State.RainbowPaint then
local pCol = State.RainbowPaint and rgbColor or State.PaintColor
for _, part in ipairs(myBike:GetDescendants()) do
if part:IsA("BasePart") and (part.Name == "Paint" or part.Name == "Body" or part.Name:find("Fairing")) then
part.Color = pCol
end
end
end
if State.BikeTrail then
if not ActiveTrail or ActiveTrail.Parent ~= myRoot then
if ActiveTrail then ActiveTrail:Destroy() end
local a0 = myRoot:FindFirstChild("TrailA0") or Instance.new("Attachment", myRoot)
a0.Name = "TrailA0"; a0.Position = Vector3.new(0, -0.5, 2.2)
local a1 = myRoot:FindFirstChild("TrailA1") or Instance.new("Attachment", myRoot)
a1.Name = "TrailA1"; a1.Position = Vector3.new(0, 0.2, 2.2)
ActiveTrail = Instance.new("Trail")
ActiveTrail.Attachment0 = a0; ActiveTrail.Attachment1 = a1
ActiveTrail.Lifetime = 0.65; ActiveTrail.LightEmission = 0.8
ActiveTrail.Parent = myRoot
end
ActiveTrail.Color = ColorSequence.new(State.RainbowUnderglow and rgbColor or State.UnderglowColor)
end
end
-- 4. Clima, Horário & Câmera
if State.LockTime then Lighting.ClockTime = State.TimeValue end
if State.NoFog then
local air = Lighting:FindFirstChild("QRAir")
if air and air:IsA("Atmosphere") then air.Density = 0; air.Haze = 0 end
end
if State.FOVEnabled and workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = State.FOVValue end
if State.ZoomEnabled then LocalPlayer.CameraMaxZoomDistance = State.ZoomValue end
-- 5. Atualização Lenta (ESP e Aba Informações)
slowTick += dt
if slowTick >= 0.15 then
slowTick = 0
-- Telemetria da Aba Informações
if InfoVehicleText and InfoTelemetryText and InfoTuningText then
if myBike and myRoot then
local realId = getRealBikeId(myBike)
local dName = (realId and BikeNamesModule.of(realId)) or realId or "Desconhecida"
local stStr = myBike:GetAttribute("State") or "Estacionada"
local engStr = myBike:GetAttribute("Engine") and "Ligado" or "Desligado"
local cfg = realId and OriginalConfigs[realId]
local spm = (cfg and cfg.Geometry and cfg.Geometry.StudsPerMeter) or 4.44
local kmh = math.floor((myRoot.AssemblyLinearVelocity.Magnitude / spm) * 3.6)
local liveMod = realId and BikesConfigFolder:FindFirstChild(realId)
local liveData = liveMod and safeRequire(liveMod, "LiveData")
local maxTq = 0
if liveData and liveData.Engine and liveData.Engine.Torque then
for _, pr in ipairs(liveData.Engine.Torque) do
if pr[2] > maxTq then maxTq = math.floor(pr[2]) end
end
end
local redRpm = (liveData and liveData.Engine and liveData.Engine.Redline) or 0
pcall(function()
InfoVehicleText:SetText(string.format("Modelo: %s\nEstado: %s  |  Motor: %s", dName, stStr, engStr))
InfoTelemetryText:SetText(string.format("Velocidade: %d KM/H\nTorque Máx: %d Nm  |  Corte: %d RPM", kmh, maxTq, redRpm))
end)
else
pcall(function()
InfoVehicleText:SetText("Modelo: Nenhuma moto spawnada\nEstado: A pé  |  Motor: Desligado")
InfoTelemetryText:SetText("Velocidade: 0 KM/H\nTorque Máx: 0 Nm  |  Corte: 0 RPM")
end)
end
pcall(function()
InfoTuningText:SetText(string.format(
"Potência: %.2fx  |  Vel. Máx: %.2fx\nRonco: %s  |  Turbina H2: %s",
State.PowerMult, State.TopSpeedMult, State.SpoofSoundId, State.TurboH2Drag and "Ativa" or "Off"
))
end)
end
-- ESP Pilotos & Chams
if State.EspPilots then
for bike, data in pairs(EspCache) do
if not bike or not bike.Parent then
if data.gui then data.gui:Destroy() end
EspCache[bike] = nil
else
local rt = bike.PrimaryPart or bike:FindFirstChildWhichIsA("BasePart")
if rt then
data.gui.Adornee = rt
if State.EspSpeed then
local k = math.floor((rt.AssemblyLinearVelocity.Magnitude / data.spm) * 3.6)
data.label.Text = string.format("%s\n[%s] • %d KM/H", data.pName, data.bName, k)
else
data.label.Text = string.format("%s\n[%s]", data.pName, data.bName)
end
end
end
end
end
if State.PlayerChams then
for _, plr in ipairs(Players:GetPlayers()) do
if plr ~= LocalPlayer and plr.Character then
if not ChamsCache[plr] or ChamsCache[plr].Parent ~= plr.Character then
local hl = Instance.new("Highlight")
hl.FillColor = Color3.fromRGB(0, 170, 255)
hl.FillTransparency = 0.65
hl.OutlineColor = Color3.new(1, 1, 1)
hl.Parent = plr.Character
ChamsCache[plr] = hl
end
end
end
end
-- Find My Bike (Opcional)
if State.FindMyBike and myBike then
if not MyBikeMarker or MyBikeMarker.Parent ~= myBike then
if MyBikeMarker then MyBikeMarker:Destroy() end
MyBikeMarker = Instance.new("Highlight")
MyBikeMarker.FillColor = Color3.fromRGB(40, 220, 90)
MyBikeMarker.FillTransparency = 0.6
MyBikeMarker.OutlineColor = Color3.new(1, 1, 1)
MyBikeMarker.Parent = myBike
end
end
-- ESP Tráfego & Retrovisores
local trafficFolder = workspace:FindFirstChild("QRTraffic")
if trafficFolder then
for _, car in ipairs(trafficFolder:GetChildren()) do
if State.TrafficEsp then
local paint = car:FindFirstChild("Paint")
if paint and not TrafficEspCache[car] then
local bb = Instance.new("BillboardGui")
bb.AlwaysOnTop = true; bb.Size = UDim2.new(0, 120, 0, 30)
bb.StudsOffset = Vector3.new(0, 3, 0); bb.Adornee = paint; bb.Parent = car
local l = Instance.new("TextLabel")
l.Size = UDim2.fromScale(1, 1); l.BackgroundTransparency = 1
l.TextColor3 = Color3.fromRGB(255, 200, 50); l.TextStrokeTransparency = 0.3
l.Font = Enum.Font.GothamBold; l.TextSize = 11; l.Text = car.Name
l.Parent = bb
TrafficEspCache[car] = bb
end
end
if State.ShowMirrors then
for _, mName in ipairs({"MirrorL", "MirrorR"}) do
local mPart = car:FindFirstChild(mName)
if mPart and mPart:IsA("BasePart") then
if mPart.Transparency < 0.9 then
if not MirrorEspCache[mPart] then
local hl = Instance.new("Highlight")
hl.FillColor = Color3.fromRGB(255, 230, 0)
hl.FillTransparency = 0.25
hl.OutlineColor = Color3.fromRGB(255, 80, 0)
hl.Parent = mPart
MirrorEspCache[mPart] = hl
end
elseif MirrorEspCache[mPart] then
MirrorEspCache[mPart]:Destroy()
MirrorEspCache[mPart] = nil
end
end
end
end
end
end
end
end))
-- Função de Limpeza para Re-execução Segura
getgenv().MotoHubCleanup = function()
for _, conn in ipairs(Connections) do pcall(function() conn:Disconnect() end) end
clearTableInstances(EspCache)
clearTableInstances(ChamsCache)
clearTableInstances(TrafficEspCache)
clearTableInstances(MirrorEspCache)
if MyBikeMarker then MyBikeMarker:Destroy() end
if ActiveUnderglow then ActiveUnderglow:Destroy() end
if ActiveTrail then ActiveTrail:Destroy() end
if MobileGui then MobileGui:Destroy() end
workspace.Gravity = 196.2
end