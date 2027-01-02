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
    BikeAudio = getClientModule("BikeAudio"),
    FleetMix = getClientModule("FleetMix"),
    H2DragAudio = getClientModule("H2DragAudio"),
    H2RTrialMix = getClientModule("H2RTrialMix"),
    CrashScreen = getClientModule("CrashScreen"),
    Settings = getClientModule("Settings"),
    Graphics = getClientModule("Graphics"),
    PhoneMaps = getClientModule("PhoneMaps"),
    ExhaustFX = getClientModule("ExhaustFX"),
    ExhaustProfiles = getSharedModule("ExhaustProfiles")
}

local FleetMixIds = {
    CBR1000RRR = "115009922105632",
    CBR600RR21 = "80096421289513",
    R6_2017 = "126165244034055",
    ZX6R24 = "70451427875947",
    Z800 = "113029613413065",
    R7_2022 = "101869602668276",
    R9_2025 = "101869602668276",
    PanigaleV4S = "94470820993179",
    M1000RRDrag = "124771761584190",
    HayabusaTT = "100788383877139",
    Hayabusa1300 = "92931920557008",
    MT09 = "121140904513547",
    R1_2017 = "101869602668276",
    PanigaleV4R = "94470820993179",
    GSXR1000 = "121807728605758",
    ZX10R16 = "97291389839968",
    ZX10R21 = "94933643352229",
    S1000RR25 = "86899346063638",
    Superbike1000 = "124771761584190",
    GSXR1000Drag = "121807728605758",
    S1000HP4 = "86899346063638",
    StreetfighterV4L = "94470820993179"
}

local function deepCopy(t)
    if type(t) ~= "table" then return t end
    local copy = {}
    for k, v in pairs(t) do
        copy[k] = deepCopy(v)
    end
    return copy
end

local State = {
    OriginalConfigs = {},
    BikeListNames = {},
    DisplayToIdMap = {},
    ActiveBikeViews = {},

    powerMult = 1,
    topSpeedMult = 1,
    nitroEnabled = false,
    nitroStrength = 60,
    nitroActive = false,
    autoGas = false,

    gripMult = 1,
    brakeMult = 1,
    leanAngle = 48,
    agilityMult = 1,

    wheelieAnyBike = false,
    autoWheelie = false,
    autoStoppie = false,
    autoBurnout = false,

    bikeFly = false,
    bikeFlySpeed = 60,
    bikeJumpButtonVisible = false,
    bikeJumpPower = 22,
    pendingJump = false,
    lowGravity = false,
    defaultGravity = workspace.Gravity,

    noCrash = false,
    ghostTraffic = false,
    autoRecover = false,
    noDeathScreen = false,
    noCameraShake = false,
    origHeadBob = (Mods.Settings and Mods.Settings.HeadBob) or 2,

    walkSpeedEnabled = false,
    walkSpeedValue = 32,
    noclip = false,

    autoRide = false,
    autoRideTargetKmh = 140,
    autoRideLane = 2,
    autoRideWeave = true,
    autoRideWheelie = false,
    autoRideStyle = "Cruzeiro",
    autoRideGap = 140,
    autoRideLastSteer = 0,
    autoRideLastSteerErr = 0,
    autoRideLastLaneSwitch = 0,
    autoRideActiveLane = 2,

    autoPunch = false,
    longReach = false,
    longReachValue = 12,
    origReach = (Mods.Mirrors and Mods.Mirrors.Tuning and Mods.Mirrors.Tuning.Reach) or 1.35,
    origTouch = (Mods.Mirrors and Mods.Mirrors.Tuning and Mods.Mirrors.Tuning.Touch) or 0.85,
    antiAfk = false,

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

    nonstopFlames = false,
    customFlame = false,
    customFlameColor = Color3.fromRGB(255, 120, 30),
    flameCoreColor = Color3.fromRGB(90, 130, 255),
    flameHotColor = Color3.fromRGB(255, 236, 190),
    flameBodyColor = Color3.fromRGB(255, 140, 45),
    flameTipColor = Color3.fromRGB(190, 40, 10),
    flameScale = 1.0,
    flameLength = 1.0,
    flameLife = 1.0,
    exhaustSparks = true,
    exhaustPuff = true,
    exhaustGlowEnabled = true,
    exhaustGlowBrightness = 3.2,
    exhaustGlowRange = 9,
    exhaustProfileSpoof = "Original",
    popVolume = 1.0,
    popPitch = 1.0,
    bangChanceMult = 1.0,
    limiterChanceMult = 1.0,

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
    h2SpoolGain = 1.0,
    h2BypassGain = 1.0,
    speedoSpoof = false,
    speedoSpoofMult = 1.5,

    lockTime = false,
    lockTimeHour = 12,
    noFog = false,
    origFogEnd = Lighting.FogEnd,

    customFOV = false,
    customFOVValue = 70,
    customZoom = false,
    customZoomValue = 30,

    graphicsQuality = "High",
    cinematicMode = false,
    mapHeadingUp = true,
    mapThemeOverride = "Auto",
    language = "pt",
    antiShimmy = true,
    spoofedStatsLabel = "Original",
    spoofedSoundLabel = "Original"
}

local PaidBikeIds = {
    HayabusaTT = true,
    GSXR1000Drag = true,
    H2Drag = true
}

State.LabelToIdMap = {}

for id, info in pairs(BikeNamesModule.Bikes) do
    local displayName = info.Display or id
    local label = PaidBikeIds[id] and (displayName .. " [VIP]") or displayName
    State.DisplayToIdMap[displayName] = id
    State.LabelToIdMap[label] = id
    State.LabelToIdMap[displayName] = id
    table.insert(State.BikeListNames, label)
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

local function getBikeSpm(bike)
    local bikeId = bike and bike:GetAttribute("Bike")
    local cfg = bikeId and State.OriginalConfigs[bikeId]
    return (cfg and cfg.Geometry and cfg.Geometry.StudsPerMeter) or 4.44
end

local function approach(current, target, maxDelta)
    local diff = target - current
    if math.abs(diff) <= maxDelta then return target end
    return current + math.sign(diff) * maxDelta
end

local function lerp(a, b, t)
    if math and type(math.lerp) == "function" then
        return math.lerp(a, b, t)
    end
    return a + (b - a) * t
end

local function isInputBlocked()
    if UserInputService:GetFocusedTextBox() then return true end
    if Mods.RiderInput and type(Mods.RiderInput.blocked) == "function" then
        local ok, blocked = pcall(Mods.RiderInput.blocked)
        if ok and blocked then return true end
    end
    return false
end

-- Engine Sound Spoofer (Melhorado com H2DragAudio e H2RTrialMix)
local function ensureAudioSafeView(bikeView, targetOrig)
    if not bikeView then return nil end
    bikeView.config = bikeView.config or {}
    local srcCfg = targetOrig or State.OriginalConfigs["H2Drag"]
    bikeView.config.Engine = bikeView.config.Engine or (srcCfg and deepCopy(srcCfg.Engine)) or { Redline = 13500, IdleRPM = 1400 }
    bikeView.config.Audio = bikeView.config.Audio or (srcCfg and deepCopy(srcCfg.Audio)) or { Layers = {} }
    bikeView.state = bikeView.state or {
        throttle = 0,
        rpm = bikeView.config.Engine.IdleRPM or 1400,
        load = 0.4,
        gear = 1,
        clutch = 1,
        limiter = false,
        rearDown = false,
        slideR = 0,
        frontDown = false,
        slideF = 0,
        omegaR = 0
    }
    return bikeView
end

local function wrapH2DragAudio(audioObj, bikeView)
    if not audioObj or type(audioObj.update) ~= "function" then
        return audioObj
    end

    local origUpdate = audioObj.update
    audioObj.update = function(self, dt, isLocal)
        ensureAudioSafeView(bikeView)
        local ok = pcall(origUpdate, self, dt, isLocal)
        if not ok then return end

        local folder = bikeView.root and bikeView.root:FindFirstChild("Audio")
        if folder then
            for _, child in ipairs(folder:GetChildren()) do
                if child:IsA("AudioPlayer") then
                    if child.Name == "SpoolA" or child.Name == "SpoolB" then
                        child.Volume = math.clamp(child.Volume * State.h2SpoolGain, 0, 3)
                    elseif child.Name == "Bypass" then
                        child.Volume = math.clamp(child.Volume * State.h2BypassGain, 0, 3)
                    end
                end
            end
        end
    end
    return audioObj
end

-- Engine Sound Spoofer (mantém o áudio no motor/config sem deixar mudo)
local origBikeAudioNew = Mods.BikeAudio and Mods.BikeAudio.new

local function getAudioConfigForId(soundId, fallbackId)
    local targetId = (soundId and soundId ~= "Original") and soundId or fallbackId
    local orig = targetId and State.OriginalConfigs[targetId]
    if orig and orig.Audio then
        return deepCopy(orig.Audio)
    end
    return nil
end

local function buildBikeViewForAudio(bike, root)
    local bikeId = bike and bike:GetAttribute("Bike")
    local cfg = (bikeId and State.OriginalConfigs[bikeId]) or {}
    return {
        bike = bike,
        root = root,
        S = (cfg.Geometry and cfg.Geometry.StudsPerMeter) or 4.44,
        config = deepCopy(cfg),
        state = {
            throttle = 0,
            rpm = (cfg.Engine and cfg.Engine.IdleRPM) or 1400,
            load = 0.4,
            gear = 1,
            clutch = 1,
            limiter = false,
            rearDown = false,
            slideR = 0,
            frontDown = false,
            slideF = 0,
            omegaR = 0
        }
    }
end

local function createAudioForView(bikeView, isLocal)
    if not origBikeAudioNew then return nil end
    local realId = bikeView and bikeView.bike and bikeView.bike:GetAttribute("Bike")
    local targetId = (isLocal and State.spoofedSoundBikeId ~= "Original") and State.spoofedSoundBikeId or nil
    local targetOrig = targetId and State.OriginalConfigs[targetId] or nil
    ensureAudioSafeView(bikeView, targetOrig or (realId and State.OriginalConfigs[realId]))

    if targetId and targetOrig and targetOrig.Audio then
        bikeView.config.Audio = deepCopy(targetOrig.Audio)
    elseif realId and State.OriginalConfigs[realId] and State.OriginalConfigs[realId].Audio then
        bikeView.config.Audio = deepCopy(State.OriginalConfigs[realId].Audio)
    end

    local ok, audioObj = pcall(origBikeAudioNew, bikeView, isLocal)
    if ok and audioObj then
        if targetId == "H2Drag" then
            return wrapH2DragAudio(audioObj, bikeView)
        end
        return audioObj
    end

    -- Fallback seguro: restaura Audio original e tenta novamente para não ficar mudo
    local realOrig = realId and State.OriginalConfigs[realId]
    if realOrig and realOrig.Audio then
        bikeView.config.Audio = deepCopy(realOrig.Audio)
    end
    local okFallback, fallbackObj = pcall(origBikeAudioNew, bikeView, isLocal)
    return okFallback and fallbackObj or nil
end

if Mods.BikeAudio and origBikeAudioNew then
    Mods.BikeAudio.new = function(bikeView, isLocal)
        if bikeView and bikeView.bike then
            State.ActiveBikeViews[bikeView.bike] = bikeView
        end
        local audioObj = createAudioForView(bikeView, isLocal)
        if bikeView and audioObj then
            bikeView.audio = audioObj
        end
        return audioObj
    end

    local origBikeAudioUpdate = Mods.BikeAudio.update
    if type(origBikeAudioUpdate) == "function" then
        Mods.BikeAudio.update = function(self, dt, isLocal)
            if self and self.view and self.view.bike then
                State.ActiveBikeViews[self.view.bike] = self.view
            end
            return origBikeAudioUpdate(self, dt, isLocal)
        end
    end
end


local function normalizeAudioAssetId(assetId)
    if not assetId or assetId == "Original" then return nil end
    if assetId == "H2RTT" then return "rbxassetid://73564093424411" end
    if FleetMixIds and FleetMixIds[assetId] then
        return "rbxassetid://" .. tostring(FleetMixIds[assetId])
    end
    local cfg = State.OriginalConfigs[assetId]
    local layer1 = cfg and cfg.Audio and cfg.Audio.Layers and cfg.Audio.Layers[1]
    if layer1 and layer1.Id then
        return tostring(layer1.Id)
    end
    if type(assetId) == "number" then
        return "rbxassetid://" .. tostring(assetId)
    end
    if type(assetId) == "string" then
        if assetId:match("^rbxassetid://") then return assetId end
        if assetId:match("^%d+$") then return "rbxassetid://" .. assetId end
    end
    return tostring(assetId)
end

local function ensureAudioPlayerPlaying(player, regionStart)
    if not player or not player:IsA("AudioPlayer") then return end
    task.spawn(function()
        local t0 = os.clock()
        while player.Parent and (not player.IsReady) and (os.clock() - t0 < 15) do
            task.wait(0.1)
        end
        if not player.Parent then return end
        if regionStart then
            pcall(function() player.TimePosition = regionStart end)
        end
        if not player.IsPlaying then
            pcall(function() player:Play() end)
        end
    end)
end

local function applyAudioAssetInPlace(root, soundId, fallbackId)
    local audioFolder = root and root:FindFirstChild("Audio")
    if not audioFolder then return false end

    local targetId = (soundId and soundId ~= "Original") and soundId or fallbackId
    local assetStr = normalizeAudioAssetId(targetId)
    local origCfg = targetId and State.OriginalConfigs[targetId]
    local layersCfg = origCfg and origCfg.Audio and origCfg.Audio.Layers

    local updated = 0
    for _, desc in ipairs(audioFolder:GetDescendants()) do
        if desc:IsA("AudioPlayer") then
            local name = desc.Name
            local isEngine = name:match("^Engine%d+$")
            local isCoast = name:match("^Coast%d+$")
            local isSpecial = (name == "FreeLimiter") or (name == "TwinSpool")

            if isEngine or isCoast or isSpecial then
                local chosenAsset = assetStr
                if isEngine and layersCfg then
                    local idx = tonumber(name:match("^Engine(%d+)$"))
                    local lCfg = idx and layersCfg[idx]
                    if lCfg and lCfg.Id then chosenAsset = tostring(lCfg.Id) end
                elseif isCoast and layersCfg then
                    local idx = tonumber(name:match("^Coast(%d+)$"))
                    local lCfg = idx and layersCfg[idx]
                    if lCfg and lCfg.Coast then chosenAsset = tostring(lCfg.Coast) end
                elseif name == "FreeLimiter" and origCfg and origCfg.Audio and origCfg.Audio.FreeLimiter and origCfg.Audio.FreeLimiter.Id then
                    chosenAsset = tostring(origCfg.Audio.FreeLimiter.Id)
                end

                if chosenAsset then
                    pcall(function() desc.Asset = chosenAsset end)
                end

                local region = desc.LoopRegion
                if region and region.Max > region.Min then
                    pcall(function() desc.PlaybackRegion = region end)
                    ensureAudioPlayerPlaying(desc, region.Min)
                else
                    ensureAudioPlayerPlaying(desc, nil)
                end
                updated += 1
            end
        end
    end

    local masterFader = audioFolder:FindFirstChild("Engine")
    if masterFader and masterFader:IsA("AudioFader") and masterFader.Volume == 0 then
        masterFader.Volume = 0.5
    end

    return updated > 0
end

local function reloadMyBikeAudio()
    local myBike = getMyBike()
    if not myBike then return end
    local root = myBike:FindFirstChild("Root")
    if not root then return end

    local realId = myBike:GetAttribute("Bike")
    local view = State.ActiveBikeViews[myBike]
    if not view then
        view = buildBikeViewForAudio(myBike, root)
        State.ActiveBikeViews[myBike] = view
    else
        view.root = view.root or root
    end

    local audioCfg = getAudioConfigForId(State.spoofedSoundBikeId, realId)
    if audioCfg then
        view.config = view.config or {}
        view.config.Audio = audioCfg
    end

    -- Atualiza in-place preservando OwnBikeOut (barramento do RideAudio)
    local existingAudio = root:FindFirstChild("Audio")
    local existingBus = root:FindFirstChild("OwnBikeOut")
    if existingAudio and existingBus and view.audio then
        if applyAudioAssetInPlace(root, State.spoofedSoundBikeId, realId) then
            return
        end
    end

    -- Fallback: recria apenas Audio (nunca destroi OwnBikeOut)
    if not origBikeAudioNew then return end
    pcall(function()
        if view.audio and type(view.audio.destroy) == "function" then
            view.audio:destroy()
        end
        local oldFolder = root:FindFirstChild("Audio")
        if oldFolder then
            oldFolder:Destroy()
        end
        view.audio = createAudioForView(view, true)
    end)
end

local function mergeInPlace(target, source)
    if type(target) ~= "table" or type(source) ~= "table" then return end
    for k in pairs(target) do
        if source[k] == nil then
            target[k] = nil
        end
    end
    for k, v in pairs(source) do
        if type(v) == "table" then
            if type(target[k]) ~= "table" then
                target[k] = {}
            end
            mergeInPlace(target[k], v)
        else
            target[k] = v
        end
    end
end

local function applyAllBikeMods()
    local sourceStatsOrig = (State.spoofedStatsBikeId ~= "Original") and State.OriginalConfigs[State.spoofedStatsBikeId] or nil
    local keysToCopy = {"Engine", "Transmission", "Tires", "Suspension", "Aero", "Brakes", "Handling", "Electronics", "Mass", "Modes"}

    for _, mod in ipairs(BikesConfigFolder:GetChildren()) do
        if mod:IsA("ModuleScript") then
            local data, orig = getBikeData(mod)
            if data and orig then
                local base = sourceStatsOrig or orig

                for _, key in ipairs(keysToCopy) do
                    if base[key] then
                        if type(data[key]) ~= "table" then
                            data[key] = {}
                        end
                        mergeInPlace(data[key], base[key])
                    end
                end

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

                if data.Stunts then
                    data.Stunts.Wheelie = State.wheelieAnyBike and true or (orig.Stunts and orig.Stunts.Wheelie)
                    data.Stunts.Stoppie = State.wheelieAnyBike and true or (orig.Stunts and orig.Stunts.Stoppie)
                end
            end
        end
    end

    local myBike = getMyBike()
    local activeView = myBike and State.ActiveBikeViews[myBike]
    if activeView and type(activeView.config) == "table" then
        local realId = myBike:GetAttribute("Bike")
        local mod = realId and BikesConfigFolder:FindFirstChild(realId)
        local data = mod and getBikeData(mod)
        if data then
            for _, key in ipairs(keysToCopy) do
                if data[key] then
                    if type(activeView.config[key]) ~= "table" then
                        activeView.config[key] = {}
                    end
                    mergeInPlace(activeView.config[key], data[key])
                end
            end
            if data.Audio then
                activeView.config.Audio = deepCopy(data.Audio)
            end
        end
    end
end

local function clearBikeVisualEffects(bike)
    if not bike then return end
    local root = bike:FindFirstChild("Root")
    if root then
        local light = root:FindFirstChild("MotoHubUnderglow")
        if light then light:Destroy() end
    end
    for part, col in pairs(State.originalBikeColors) do
        if part and part.Parent and part:IsDescendantOf(bike) then
            part.Color = col
            State.originalBikeColors[part] = nil
        end
    end
end

local function applyExhaustSettings()
    local myBike = getMyBike()
    if not myBike then return end
    local view = State.ActiveBikeViews[myBike]
    if Mods.ExhaustProfiles and Mods.ExhaustProfiles.of then
        local targetId = (State.exhaustProfileSpoof ~= "Original") and State.exhaustProfileSpoof or (myBike:GetAttribute("Bike") or "?")
        local ok, prof = pcall(function() return Mods.ExhaustProfiles.of(targetId) end)
        if ok and type(prof) == "table" then
            if prof.Flame then
                prof.Flame.Scale = State.flameScale
                prof.Flame.Length = State.flameLength
                prof.Flame.Life = State.flameLife
                if State.customFlame then
                    prof.Flame.Core = State.flameCoreColor
                    prof.Flame.Hot = State.flameHotColor
                    prof.Flame.Body = State.flameBodyColor
                    prof.Flame.Tip = State.flameTipColor
                end
            end
            if prof.Light then
                prof.Light.Brightness = State.exhaustGlowEnabled and State.exhaustGlowBrightness or 0
                prof.Light.Range = State.exhaustGlowRange
            end
            if prof.Pops then
                prof.Pops.Volume = math.clamp(State.popVolume, 0.2, 2.5)
            end
        end
    end

    if view and view.exhaustFX and view.exhaustFX.outlets then
        for _, outlet in ipairs(view.exhaustFX.outlets) do
            if outlet.puff then outlet.puff.Enabled = State.exhaustPuff end
            if outlet.sparks then outlet.sparks.Enabled = State.exhaustSparks end
            if outlet.glow then
                outlet.glow.Enabled = State.exhaustGlowEnabled
                outlet.glow.Brightness = State.exhaustGlowEnabled and State.exhaustGlowBrightness or 0
            end
            if State.customFlame then
                if outlet.core then outlet.core.Color = ColorSequence.new(State.flameCoreColor, State.flameHotColor) end
                if outlet.tongue then
                    outlet.tongue.Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, State.flameHotColor),
                        ColorSequenceKeypoint.new(0.35, State.flameBodyColor),
                        ColorSequenceKeypoint.new(1, State.flameTipColor)
                    })
                end
                if outlet.lick then
                    outlet.lick.Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, State.flameHotColor),
                        ColorSequenceKeypoint.new(0.3, State.flameBodyColor),
                        ColorSequenceKeypoint.new(1, State.flameTipColor)
                    })
                end
            end
        end
    end
end

local function previewBackfire(isBang)
    local myBike = getMyBike()
    if not myBike then return end
    local view = State.ActiveBikeViews[myBike]
    if view and Mods.ExhaustFX and Mods.ExhaustFX.fire then
        pcall(function()
            applyExhaustSettings()
            Mods.ExhaustFX.fire(view, 5, isBang and "bang" or "pop")
        end)
        return
    end
    local myRoot = myBike:FindFirstChild("Root")
    local exhaust = myRoot and (myRoot:FindFirstChild("Flames") or myRoot:FindFirstChild("Exhaust"))
    if exhaust then
        for _, obj in ipairs(exhaust:GetChildren()) do
            if obj:IsA("ParticleEmitter") then
                obj:Emit(isBang and 10 or 5)
            end
        end
    end
end

local function previewEngineSound()
    local myBike = getMyBike()
    if not myBike then return end
    local view = State.ActiveBikeViews[myBike]
    if not view or not view.audio then
        reloadMyBikeAudio()
        task.wait(0.15)
        view = State.ActiveBikeViews[myBike]
    end
    if view and view.audio and type(view.audio.shot) == "function" then
        pcall(function()
            view.audio:shot("Pop1", 0.65, 1.0)
            task.delay(0.16, function()
                if view and view.audio and type(view.audio.shot) == "function" then
                    pcall(function() view.audio:shot("Pop2", 0.7, 1.05) end)
                end
            end)
        end)
    end
    previewBackfire(true)
end

-- Hook no BikeDriver (Fly, Pulo e No Crash)
if Mods.BikeDriver and Mods.BikeDriver.step then
    local oldStep = Mods.BikeDriver.step
    Mods.BikeDriver.step = function(self, dt, input)
        if self and self.sim then
            if State.noCrash then
                self.sim.crash = nil
                self.grace = 1
            end

            if State.pendingJump then
                State.pendingJump = false
                self.sim.vel = self.sim.vel + Vector3.new(0, State.bikeJumpPower, 0)
                self.sim.pos = self.sim.pos + Vector3.new(0, 0.35, 0)
            end

            if State.bikeFly then
                self.sim.crash = nil
                local cam = workspace.CurrentCamera
                local walkVec = (Mods.RiderInput and Mods.RiderInput.walk()) or Vector2.zero
                local moveDir = Vector3.zero
                if cam then
                    moveDir = (cam.CFrame.LookVector * walkVec.Y) + (cam.CFrame.RightVector * walkVec.X)
                end
                if moveDir.Magnitude > 0 then
                    moveDir = moveDir.Unit
                end
                local camYaw = cam and select(2, cam.CFrame:ToEulerAnglesYXZ()) or 0
                self.sim.vel = moveDir * State.bikeFlySpeed
                self.sim.ang = Vector3.zero
                self.sim.pos = self.sim.pos + (self.sim.vel * dt)
                self.sim.rot = CFrame.Angles(0, camYaw, 0)

                if self.root and self.S then
                    local cf = CFrame.new(self.sim.pos * self.S) * self.sim.rot
                    self.root.CFrame = cf
                    self.root.AssemblyLinearVelocity = self.sim.vel * self.S
                    self.root.AssemblyAngularVelocity = Vector3.zero
                end
                return
            end
        end

        local res = oldStep(self, dt, input)

        if self and self.sim then
            if State.noCrash then
                self.sim.crash = nil
            end
            if State.antiShimmy and self.root then
                local speed = self.root.AssemblyLinearVelocity.Magnitude
                if speed > 28 then
                    local yawDamp = math.clamp(1 - (dt * (speed > 75 and 8 or 5)), 0.55, 0.97)
                    local av = self.root.AssemblyAngularVelocity
                    -- Preserva o eixo de arfagem (empinar/RL) e reduz apenas a oscilação de guidão/yaw
                    local localAng = self.root.CFrame:VectorToObjectSpace(av)
                    localAng = Vector3.new(localAng.X, localAng.Y * yawDamp, localAng.Z * math.max(yawDamp, 0.78))
                    self.root.AssemblyAngularVelocity = self.root.CFrame:VectorToWorldSpace(localAng)
                    if type(self.sim.ang) == "userdata" then
                        self.sim.ang = Vector3.new(self.sim.ang.X, self.sim.ang.Y * yawDamp, self.sim.ang.Z)
                    end
                end
            end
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
        if oldShow then return oldShow(...) end
    end
    Mods.CrashScreen.fatal = function(...)
        if State.noDeathScreen then return false end
        if oldFatal then return oldFatal(...) end
    end
end

if Mods.Traffic then
    local oldTouch = Mods.Traffic.touch
    local oldSolid = Mods.Traffic.solid
    Mods.Traffic.touch = function(...)
        if State.ghostTraffic then return nil end
        if oldTouch then return oldTouch(...) end
    end
    Mods.Traffic.solid = function(...)
        if State.ghostTraffic then return end
        if oldSolid then return oldSolid(...) end
    end
end

if Mods.BikeView and Mods.BikeView.instruments then
    local oldInstruments = Mods.BikeView.instruments
    Mods.BikeView.instruments = function(self, dt)
        local realSpeed = self.speed
        if State.speedoSpoof and type(realSpeed) == "number" then
            self.speed = realSpeed * State.speedoSpoofMult
        end
        oldInstruments(self, dt)
        self.speed = realSpeed
    end
end

-- Sistema de Idiomas (I18N) & Reconstrução Completa da UI
local I18N = {
    pt = {
        langDisplay = "Português (Brasil)",
        winTitle = "Orvex",
        winSubtitle = "Quiet Riders • Painel & Categorias",
        btnNitro = "NITRO",
        btnJump = "PULAR",
        myBikeLabel = "MINHA MOTO",
        noBikeMounted = "Nenhuma moto montada",
        onFoot = "A pé",
        engineOn = "Ligado",
        engineOff = "Desligado",
        stateStopped = "Parada",
        unknownBike = "Desconhecida",
        lblModel = "Modelo",
        lblStatus = "Status",
        lblEngine = "Motor",
        lblSpeed = "Velocidade",
        lblRedline = "Corte de Giro",
        lblPower = "Potência",
        lblTopSpeed = "Vel. Máx",
        lblSound = "Ronco",
        lblPhysics = "Física",
        lblWeather = "Clima",
        lblTime = "Hora",
        lblQuality = "Qualidade",
        lblCinema = "Cinema",
        tabDashboard = "Painel",
        secBikeSummary = "Resumo da Moto",
        secLiveTelemetry = "Telemetria ao Vivo",
        secSpooferAudio = "Spoofer & Áudio",
        secEnvCamera = "Ambiente & Câmera",
        secQuickActions = "Ações Rápidas",
        btnResyncAudio = "Re-sincronizar Ronco Atual",
        descResyncAudio = "Reaplica o áudio selecionado na moto imediatamente",
        btnResetAll = "Restaurar Tudo para o Padrão",
        descResetAll = "Volta potência, dirigibilidade, status e ronco ao original",
        btnClearVisuals = "Limpar Efeitos Visuais da Moto",
        descClearVisuals = "Remove neon, rastro e restaura a pintura original da moto",
        tabRider = "Piloto",
        secEngineAccel = "Motor & Aceleração",
        slPower = "Potência",
        slTopSpeed = "Velocidade Máxima",
        tgNitro = "Nitro",
        descNitro = "Shift no PC ou botão flutuante no Mobile",
        slNitroStrength = "Força do Nitro",
        tgAutoGas = "Acelerador Automático",
        secHandling = "Dirigibilidade",
        slGrip = "Aderência",
        slBrakes = "Freios",
        slLean = "Inclinação",
        slAgility = "Agilidade",
        secStunts = "Manobras",
        tgWheelieAny = "Grau em Qualquer Moto",
        tgAutoWheelie = "Empinar Automático",
        tgAutoStoppie = "RL Automático",
        tgAutoBurnout = "Borrachão",
        secJumpFly = "Pulo, Voo & Física",
        btnJumpBike = "Pular com a Moto",
        descJumpBike = "Clique para pular agora (ou pressione Espaço no PC)",
        tgJumpBtn = "Botão Flutuante de Pulo",
        descJumpBtn = "Exibe o botão PULAR na tela (ideal para Mobile)",
        slJumpHeight = "Altura do Pulo",
        tgFlyBike = "Fly Moto",
        descFlyBike = "Voa na direção da câmera",
        slFlySpeed = "Velocidade do Voo",
        tgLowGravity = "Gravidade Baixa",
        secSafety = "Segurança & Anti-Queda",
        tgNoCrash = "Não Cair",
        tgGhostTraffic = "Atravessar Tráfego",
        tgAutoRecover = "Levantar Automático",
        tgNoDeathScreen = "Sem Tela de Morte",
        tgNoCamShake = "Sem Tremor de Câmera",
        tabAuto = "Automação",
        secAutoRide = "Piloto Automático",
        tgAutoRide = "Piloto Automático",
        slTargetSpeed = "Velocidade Alvo",
        slLane = "Faixa da Pista",
        ddRideStyle = "Estilo do Piloto",
        styleCruise = "Cruzeiro",
        styleConservative = "Conservador",
        styleAggressive = "Agressivo",
        slFollowGap = "Distância de Seguimento",
        tgWeave = "Desviar de Carros",
        tgWheelieStraight = "Empinar nas Retas",
        secMirrors = "Retrovisores",
        tgAutoPunch = "Soco Automático",
        tgLongReach = "Alcance Longo",
        slPunchDist = "Distância do Soco",
        tabESP = "Esp",
        secRiders = "Pilotos",
        tgEspRiders = "ESP Pilotos",
        tgShowSpeed = "Mostrar Velocidade",
        tgPlayerChams = "Contorno Pilotos",
        secTrafficRoad = "Veículos & Estrada",
        tgTrafficEsp = "ESP Tráfego",
        tgShowMirrors = "Destacar Retrovisores",
        tgFindMyBike = "Localizar Minha Moto",
        tabCustom = "Personalização",
        secExhaustNeon = "Escape, Fogo & Neon",
        tgNonstopFlames = "Fogo Contínuo",
        tgCustomFlame = "Cor do Fogo",
        cpFlameColor = "Selecionar Cor do Fogo",
        btnTestFlames = "Testar Chamas (Preview Backfire)",
        descTestFlames = "Dispara um estouro/bang com luz para testar cor e tamanho",
        tgUnderglow = "Neon Inferior",
        tgRainbowUnderglow = "Neon RGB",
        cpUnderglow = "Selecionar Cor do Neon",
        secPaintTrail = "Pintura & Rastro",
        tgCustomPaint = "Pintura Customizada",
        tgRainbowPaint = "Pintura RGB",
        cpPaint = "Selecionar Cor da Pintura",
        tgBikeTrail = "Rastro na Moto",
        secGraphicsHeader = "━━━ Gráficos ━━━",
        secWeatherCam = "Clima, Céu & Câmera",
        ddWeather = "Clima",
        ddLightingPreset = "Preset de Iluminação",
        ddQuality = "Qualidade Gráfica",
        tgCinematic = "Modo Cinema",
        descCinematic = "Ativa desfoque de fundo e contraste cinematográfico",
        tgLockTime = "Sincronizar & Travar Hora",
        slHour = "Hora",
        tgNoFog = "Remover Neblina",
        tgCustomFOV = "Campo de Visão (FOV)",
        slFOV = "Valor do FOV",
        tgCustomZoom = "Zoom Livre",
        slZoom = "Distância do Zoom",
        tabSpoofer = "Spoofer",
        secEngineSoundSpeedo = "Motor, Ronco & Painel",
        tgAntiShimmy = "Anti-Shimmy (Estabilizador de Guidão)",
        descAntiShimmy = "Reduz trepidação e oscilação do guidão em alta velocidade",
        ddCopyPhysicsFree = "Motor — Grátis (Marca - Moto)",
        ddCopyPhysicsPaid = "Motor — Pagas (Marca - Moto)",
        ddSwapSoundFree = "Ronco — Grátis (Marca - Moto)",
        ddSwapSoundPaid = "Ronco — Pagas (Marca - Moto)",
        ddCopyPhysics = "Copiar Física de Moto",
        descCopyPhysics = "Re-spawne a moto para aplicar a física",
        ddSwapSound = "Trocar Ronco do Motor",
        descSwapSound = "Aplica instantaneamente na moto atual",
        btnPreviewSound = "Preview de Ronco & Estouro",
        descPreviewSound = "Reproduz uma prévia rápida do ronco selecionado + chama",
        slSpoolGain = "Ganho do Supercharger (H2 Drag)",
        slBypassGain = "Volume do Bypass (H2 Drag)",
        tgSpeedoSpoof = "Spoof de Velocímetro",
        slSpeedoScale = "Escala do Painel",
        tabPlayer = "Player",
        secCharacter = "Personagem",
        tgWalkSpeed = "Velocidade a Pé",
        slWalkSpeed = "Valor da Velocidade",
        tgNoclip = "Atravessar Paredes",
        secGeneral = "Geral",
        tgAntiAfk = "Anti AFK",
        tabSettings = "Configurações",
        secLanguage = "Idioma da Interface",
        ddLanguage = "Idioma",
        descLanguage = "Destrói e reconstrói todo o Hub no idioma selecionado",
    },
    en = {
        langDisplay = "English",
        winTitle = "Orvex",
        winSubtitle = "Quiet Riders • Dashboard & Categories",
        btnNitro = "NITRO",
        btnJump = "JUMP",
        myBikeLabel = "MY BIKE",
        noBikeMounted = "No bike mounted",
        onFoot = "On foot",
        engineOn = "On",
        engineOff = "Off",
        stateStopped = "Stopped",
        unknownBike = "Unknown",
        lblModel = "Model",
        lblStatus = "Status",
        lblEngine = "Engine",
        lblSpeed = "Speed",
        lblRedline = "Redline",
        lblPower = "Power",
        lblTopSpeed = "Top Speed",
        lblSound = "Sound",
        lblPhysics = "Physics",
        lblWeather = "Weather",
        lblTime = "Time",
        lblQuality = "Quality",
        lblCinema = "Cinema",
        tabDashboard = "Dashboard",
        secBikeSummary = "Bike Summary",
        secLiveTelemetry = "Live Telemetry",
        secSpooferAudio = "Spoofer & Audio",
        secEnvCamera = "Environment & Camera",
        secQuickActions = "Quick Actions",
        btnResyncAudio = "Resync Current Sound",
        descResyncAudio = "Reapplies the selected engine audio immediately",
        btnResetAll = "Restore All to Default",
        descResetAll = "Resets power, handling, stats and sound to original",
        btnClearVisuals = "Clear Bike Visual Effects",
        descClearVisuals = "Removes neon, trail and restores original bike paint",
        tabRider = "Rider",
        secEngineAccel = "Engine & Acceleration",
        slPower = "Power",
        slTopSpeed = "Top Speed",
        tgNitro = "Nitro",
        descNitro = "Shift on PC or floating button on Mobile",
        slNitroStrength = "Nitro Strength",
        tgAutoGas = "Auto Throttle",
        secHandling = "Handling",
        slGrip = "Grip",
        slBrakes = "Brakes",
        slLean = "Lean Angle",
        slAgility = "Agility",
        secStunts = "Stunts",
        tgWheelieAny = "Wheelie Any Bike",
        tgAutoWheelie = "Auto Wheelie",
        tgAutoStoppie = "Auto Stoppie",
        tgAutoBurnout = "Auto Burnout",
        secJumpFly = "Jump, Fly & Physics",
        btnJumpBike = "Jump Bike",
        descJumpBike = "Click to jump now (or press Space on PC)",
        tgJumpBtn = "Floating Jump Button",
        descJumpBtn = "Shows the JUMP button on screen (great for Mobile)",
        slJumpHeight = "Jump Height",
        tgFlyBike = "Fly Bike",
        descFlyBike = "Flies toward camera direction",
        slFlySpeed = "Fly Speed",
        tgLowGravity = "Low Gravity",
        secSafety = "Safety & Anti-Crash",
        tgNoCrash = "No Crash",
        tgGhostTraffic = "Ghost Traffic",
        tgAutoRecover = "Auto Recover",
        tgNoDeathScreen = "No Death Screen",
        tgNoCamShake = "No Camera Shake",
        tabAuto = "Automation",
        secAutoRide = "Autopilot",
        tgAutoRide = "Autopilot",
        slTargetSpeed = "Target Speed",
        slLane = "Highway Lane",
        ddRideStyle = "Rider Style",
        styleCruise = "Cruzeiro",
        styleConservative = "Conservador",
        styleAggressive = "Agressivo",
        slFollowGap = "Follow Distance",
        tgWeave = "Avoid Traffic",
        tgWheelieStraight = "Wheelie on Straights",
        secMirrors = "Mirrors",
        tgAutoPunch = "Auto Punch",
        tgLongReach = "Long Reach",
        slPunchDist = "Punch Distance",
        tabESP = "Esp",
        secRiders = "Riders",
        tgEspRiders = "ESP Riders",
        tgShowSpeed = "Show Speed",
        tgPlayerChams = "Rider Outline",
        secTrafficRoad = "Vehicles & Road",
        tgTrafficEsp = "Traffic ESP",
        tgShowMirrors = "Highlight Mirrors",
        tgFindMyBike = "Locate My Bike",
        tabCustom = "Customization",
        secExhaustNeon = "Exhaust, Flames & Neon",
        tgNonstopFlames = "Nonstop Flames",
        tgCustomFlame = "Flame Color",
        cpFlameColor = "Select Flame Color",
        btnTestFlames = "Test Flames (Backfire Preview)",
        descTestFlames = "Fires a pop/bang with light to test color and size",
        tgUnderglow = "Underglow Neon",
        tgRainbowUnderglow = "RGB Neon",
        cpUnderglow = "Select Neon Color",
        secPaintTrail = "Paint & Trail",
        tgCustomPaint = "Custom Paint",
        tgRainbowPaint = "RGB Paint",
        cpPaint = "Select Paint Color",
        tgBikeTrail = "Bike Trail",
        secGraphicsHeader = "━━━ Graphics ━━━",
        secWeatherCam = "Weather, Sky & Camera",
        ddWeather = "Weather",
        ddLightingPreset = "Lighting Preset",
        ddQuality = "Graphics Quality",
        tgCinematic = "Cinematic Mode",
        descCinematic = "Enables background blur and cinematic contrast",
        tgLockTime = "Sync & Lock Time",
        slHour = "Hour",
        tgNoFog = "Remove Fog",
        tgCustomFOV = "Field of View (FOV)",
        slFOV = "FOV Value",
        tgCustomZoom = "Free Zoom",
        slZoom = "Zoom Distance",
        tabSpoofer = "Spoofer",
        secEngineSoundSpeedo = "Engine, Sound & Speedo",
        tgAntiShimmy = "Anti-Shimmy (Handlebar Damper)",
        descAntiShimmy = "Reduces handlebar wobble and oscillation at high speed",
        ddCopyPhysicsFree = "Engine — Free (Brand - Bike)",
        ddCopyPhysicsPaid = "Engine — Paid (Brand - Bike)",
        ddSwapSoundFree = "Sound — Free (Brand - Bike)",
        ddSwapSoundPaid = "Sound — Paid (Brand - Bike)",
        ddCopyPhysics = "Copy Bike Physics",
        descCopyPhysics = "Respawn bike to apply physics",
        ddSwapSound = "Swap Engine Sound",
        descSwapSound = "Applies instantly to current bike",
        btnPreviewSound = "Preview Sound & Backfire",
        descPreviewSound = "Plays a quick preview of the selected sound + flame",
        slSpoolGain = "Supercharger Gain (H2 Drag)",
        slBypassGain = "Bypass Volume (H2 Drag)",
        tgSpeedoSpoof = "Speedometer Spoof",
        slSpeedoScale = "Dashboard Scale",
        tabPlayer = "Player",
        secCharacter = "Character",
        tgWalkSpeed = "Walk Speed",
        slWalkSpeed = "Speed Value",
        tgNoclip = "Noclip",
        secGeneral = "General",
        tgAntiAfk = "Anti AFK",
        tabSettings = "Settings",
        secLanguage = "Interface Language",
        ddLanguage = "Language",
        descLanguage = "Destroys and rebuilds the entire Hub in the selected language",
    }
}

local function tr(key)
    local lang = I18N[State.language] or I18N.pt
    return lang[key] or I18N.pt[key] or key
end

local isTouchDevice = UserInputService.TouchEnabled
local mobileGui, nitroBtn, nitroStroke, jumpBtn
local Window
local infoBikeText, infoPerfText, infoAudioText, infoEnvText
local isRebuildingUI = false

local function getUiContainers()
    local containers = {}
    local function add(c)
        if c then table.insert(containers, c) end
    end
    pcall(function() if gethui then add(gethui()) end end)
    pcall(function() add(game:GetService("CoreGui")) end)
    add(LocalPlayer:FindFirstChild("PlayerGui"))
    return containers
end

local function isLikelyRayfieldGui(gui)
    if not gui or not gui:IsA("ScreenGui") then return false end
    local n = string.lower(gui.Name or "")
    if string.find(n, "rayfield") or string.find(n, "orvex") or string.find(n, "motohub") or string.find(n, "sirius") then
        return true
    end
    for _, d in ipairs(gui:GetDescendants()) do
        if d:IsA("TextLabel") or d:IsA("TextButton") then
            local t = d.Text or ""
            if string.find(t, "Orvex") or string.find(t, "Moto Hub v11") or string.find(t, "Quiet Riders •") then
                return true
            end
        end
    end
    return false
end

local function destroyHubUI()
    if mobileGui and mobileGui.Parent then
        pcall(function() mobileGui:Destroy() end)
    end
    mobileGui, nitroBtn, nitroStroke, jumpBtn = nil, nil, nil, nil

    if Window then
        pcall(function()
            if type(Window.Destroy) == "function" then
                Window:Destroy()
            elseif type(Window.destroy) == "function" then
                Window:destroy()
            elseif type(Window.Close) == "function" then
                Window:Close()
            end
        end)
        Window = nil
    end

    if Rayfield then
        pcall(function()
            if type(Rayfield.Destroy) == "function" then
                Rayfield:Destroy()
            elseif type(Rayfield.destroy) == "function" then
                Rayfield:destroy()
            end
        end)
    end

    -- Fallback: remove qualquer ScreenGui antiga do Rayfield / MotoHub em gethui, CoreGui ou PlayerGui
    for _, container in ipairs(getUiContainers()) do
        pcall(function()
            for _, child in ipairs(container:GetChildren()) do
                if isLikelyRayfieldGui(child) then
                    child:Destroy()
                end
            end
        end)
    end

    infoBikeText, infoPerfText, infoAudioText, infoEnvText = nil, nil, nil, nil
end

local function buildHubUI()
    destroyHubUI()

    -- Controles Mobile & Teclado (recriados no idioma selecionado)
    mobileGui = Instance.new("ScreenGui")
    mobileGui.Name = "MotoHubMobileUI"
    mobileGui.ResetOnSpawn = false
    mobileGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

    nitroBtn = Instance.new("TextButton")
    nitroBtn.Name = "NitroBtn"
    nitroBtn.Size = UDim2.new(0, 74, 0, 74)
    nitroBtn.Position = UDim2.new(0.84, 0, 0.24, 0)
    nitroBtn.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
    nitroBtn.BackgroundTransparency = 0.12
    nitroBtn.Text = tr("btnNitro")
    nitroBtn.TextColor3 = Color3.fromRGB(255, 210, 60)
    nitroBtn.Font = Enum.Font.GothamBlack
    nitroBtn.TextSize = 13
    nitroBtn.Visible = State.nitroEnabled and isTouchDevice
    nitroBtn.Draggable = true
    nitroBtn.AutoButtonColor = false
    nitroBtn.Parent = mobileGui
    Instance.new("UICorner", nitroBtn).CornerRadius = UDim.new(1, 0)

    nitroStroke = Instance.new("UIStroke")
    nitroStroke.Name = "NitroStroke"
    nitroStroke.Thickness = 2.5
    nitroStroke.Color = Color3.fromRGB(255, 90, 40)
    nitroStroke.Transparency = 0.05
    nitroStroke.Parent = nitroBtn

    local nitroGrad = Instance.new("UIGradient")
    nitroGrad.Rotation = 45
    nitroGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 35)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 190, 40))
    })
    nitroGrad.Parent = nitroStroke

    nitroBtn.MouseButton1Down:Connect(function()
        State.nitroActive = true
        nitroBtn.BackgroundColor3 = Color3.fromRGB(25, 140, 75)
        nitroBtn.TextColor3 = Color3.new(1, 1, 1)
        nitroStroke.Color = Color3.fromRGB(90, 255, 150)
    end)
    nitroBtn.MouseButton1Up:Connect(function()
        State.nitroActive = false
        nitroBtn.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
        nitroBtn.TextColor3 = Color3.fromRGB(255, 210, 60)
        nitroStroke.Color = Color3.fromRGB(255, 90, 40)
    end)

    jumpBtn = Instance.new("TextButton")
    jumpBtn.Name = "JumpBtn"
    jumpBtn.Size = UDim2.new(0, 68, 0, 68)
    jumpBtn.Position = UDim2.new(0.85, 0, 0.58, 0)
    jumpBtn.BackgroundColor3 = Color3.fromRGB(35, 130, 230)
    jumpBtn.BackgroundTransparency = 0.2
    jumpBtn.Text = tr("btnJump")
    jumpBtn.TextColor3 = Color3.new(1, 1, 1)
    jumpBtn.Font = Enum.Font.GothamBlack
    jumpBtn.TextSize = 13
    jumpBtn.Visible = State.bikeJumpButtonVisible
    jumpBtn.Draggable = true
    jumpBtn.Parent = mobileGui
    Instance.new("UICorner", jumpBtn).CornerRadius = UDim.new(1, 0)

    jumpBtn.MouseButton1Click:Connect(function()
        State.pendingJump = true
    end)

    -- Interface Rayfield Gen2
    Window = Rayfield:CreateWindow({
        name = tr("winTitle"),
        subtitle = tr("winSubtitle"),
        sidebarLayout = true,
        theme = "default"
    })

    do
        local TabPainel = Window:CreateTab({ name = tr("tabDashboard"), icon = "lucide:gauge" })

        TabPainel:CreateSection({ name = tr("secBikeSummary") })
        infoBikeText = TabPainel:CreateText({
            text = string.format("━━━━━━━━━━━━━━━━━━━━━━\n%s: %s\n%s: %s\n%s: %s\n━━━━━━━━━━━━━━━━━━━━━━", tr("lblModel"), tr("noBikeMounted"), tr("lblStatus"), tr("onFoot"), tr("lblEngine"), tr("engineOff"))
        })

        TabPainel:CreateSection({ name = tr("secLiveTelemetry") })
        infoPerfText = TabPainel:CreateText({
            text = string.format("%s: 0 KM/H\n%s: 0 RPM\n%s: %.2fx  |  %s: %.2fx", tr("lblSpeed"), tr("lblRedline"), tr("lblPower"), State.powerMult, tr("lblTopSpeed"), State.topSpeedMult)
        })

        TabPainel:CreateSection({ name = tr("secSpooferAudio") })
        infoAudioText = TabPainel:CreateText({
            text = string.format("%s: %s\n%s: %s\nSpool: %.1fx  |  Bypass: %.1fx", tr("lblSound"), State.spoofedSoundBikeId, tr("lblPhysics"), State.spoofedStatsBikeId, State.h2SpoolGain, State.h2BypassGain)
        })

        TabPainel:CreateSection({ name = tr("secEnvCamera") })
        infoEnvText = TabPainel:CreateText({
            text = string.format("%s: --  |  %s: --\n%s: %s  |  %s: %s", tr("lblWeather"), tr("lblTime"), tr("lblQuality"), tostring(State.graphicsQuality), tr("lblCinema"), State.cinematicMode and "ON" or "OFF")
        })

        TabPainel:CreateSection({ name = tr("secQuickActions") })
        TabPainel:CreateButton({
            name = tr("btnResyncAudio"),
            description = tr("descResyncAudio"),
            callback = function() reloadMyBikeAudio() end
        })

        TabPainel:CreateButton({
            name = tr("btnResetAll"),
            description = tr("descResetAll"),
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
                State.h2SpoolGain = 1.0
                State.h2BypassGain = 1.0
                applyAllBikeMods()
                reloadMyBikeAudio()
            end
        })

        TabPainel:CreateButton({
            name = tr("btnClearVisuals"),
            description = tr("descClearVisuals"),
            callback = function()
                State.underglow = false
                State.rainbowUnderglow = false
                State.customPaint = false
                State.rainbowPaint = false
                State.bikeTrail = false
                for _, obj in ipairs(State.bikeTrailObjects) do
                    if obj and obj.Parent then obj:Destroy() end
                end
                table.clear(State.bikeTrailObjects)
                clearBikeVisualEffects(getMyBike())
            end
        })
    end

    do
        local TabMoto = Window:CreateTab({ name = tr("tabRider"), icon = "lucide:bike" })

        TabMoto:CreateSection({ name = tr("secEngineAccel") })
        TabMoto:CreateSlider({ name = tr("slPower"), range = { 1, 2.2 }, increment = 0.05, value = State.powerMult, suffix = "x", callback = function(val) State.powerMult = val applyAllBikeMods() end })
        TabMoto:CreateSlider({ name = tr("slTopSpeed"), range = { 1, 1.45 }, increment = 0.05, value = State.topSpeedMult, suffix = "x", callback = function(val) State.topSpeedMult = val applyAllBikeMods() end })
        TabMoto:CreateToggle({ name = tr("tgNitro"), description = tr("descNitro"), value = State.nitroEnabled, callback = function(enabled) State.nitroEnabled = enabled if nitroBtn then nitroBtn.Visible = enabled and isTouchDevice end end })
        TabMoto:CreateSlider({ name = tr("slNitroStrength"), range = { 20, 150 }, increment = 5, value = State.nitroStrength, callback = function(val) State.nitroStrength = val end })
        TabMoto:CreateToggle({ name = tr("tgAutoGas"), value = State.autoGas, callback = function(enabled) State.autoGas = enabled if not enabled and Mods.RiderInput then Mods.RiderInput.override(nil) end end })

        TabMoto:CreateSection({ name = tr("secHandling") })
        TabMoto:CreateSlider({ name = tr("slGrip"), range = { 1, 2.5 }, increment = 0.1, value = State.gripMult, suffix = "x", callback = function(val) State.gripMult = val applyAllBikeMods() end })
        TabMoto:CreateSlider({ name = tr("slBrakes"), range = { 1, 2.5 }, increment = 0.1, value = State.brakeMult, suffix = "x", callback = function(val) State.brakeMult = val applyAllBikeMods() end })
        TabMoto:CreateSlider({ name = tr("slLean"), range = { 35, 65 }, increment = 1, value = State.leanAngle, suffix = "°", callback = function(val) State.leanAngle = val applyAllBikeMods() end })
        TabMoto:CreateSlider({ name = tr("slAgility"), range = { 1, 2.0 }, increment = 0.1, value = State.agilityMult, suffix = "x", callback = function(val) State.agilityMult = val applyAllBikeMods() end })

        TabMoto:CreateSection({ name = tr("secStunts") })
        TabMoto:CreateToggle({ name = tr("tgWheelieAny"), value = State.wheelieAnyBike, callback = function(enabled) State.wheelieAnyBike = enabled applyAllBikeMods() end })
        TabMoto:CreateToggle({ name = tr("tgAutoWheelie"), value = State.autoWheelie, callback = function(enabled) State.autoWheelie = enabled if not enabled and Mods.RiderInput then Mods.RiderInput.override(nil) end end })
        TabMoto:CreateToggle({ name = tr("tgAutoStoppie"), value = State.autoStoppie, callback = function(enabled) State.autoStoppie = enabled if not enabled and Mods.RiderInput then Mods.RiderInput.override(nil) end end })
        TabMoto:CreateToggle({ name = tr("tgAutoBurnout"), value = State.autoBurnout, callback = function(enabled) State.autoBurnout = enabled if not enabled and Mods.RiderInput then Mods.RiderInput.override(nil) end end })

        TabMoto:CreateSection({ name = tr("secJumpFly") })
        TabMoto:CreateButton({ name = tr("btnJumpBike"), description = tr("descJumpBike"), callback = function() State.pendingJump = true end })
        TabMoto:CreateToggle({ name = tr("tgJumpBtn"), description = tr("descJumpBtn"), value = State.bikeJumpButtonVisible, callback = function(enabled) State.bikeJumpButtonVisible = enabled if jumpBtn then jumpBtn.Visible = enabled end end })
        TabMoto:CreateSlider({ name = tr("slJumpHeight"), range = { 10, 60 }, increment = 2, value = State.bikeJumpPower, callback = function(val) State.bikeJumpPower = val end })
        TabMoto:CreateToggle({ name = tr("tgFlyBike"), description = tr("descFlyBike"), value = State.bikeFly, callback = function(enabled) State.bikeFly = enabled end })
        TabMoto:CreateSlider({ name = tr("slFlySpeed"), range = { 20, 200 }, increment = 10, value = State.bikeFlySpeed, callback = function(val) State.bikeFlySpeed = val end })
        TabMoto:CreateToggle({ name = tr("tgLowGravity"), value = State.lowGravity, callback = function(enabled) State.lowGravity = enabled workspace.Gravity = enabled and 65 or State.defaultGravity end })

        TabMoto:CreateSection({ name = tr("secSafety") })
        TabMoto:CreateToggle({ name = tr("tgNoCrash"), value = State.noCrash, callback = function(enabled) State.noCrash = enabled end })
        TabMoto:CreateToggle({ name = tr("tgGhostTraffic"), value = State.ghostTraffic, callback = function(enabled) State.ghostTraffic = enabled end })
        TabMoto:CreateToggle({ name = tr("tgAutoRecover"), value = State.autoRecover, callback = function(enabled) State.autoRecover = enabled end })
        TabMoto:CreateToggle({
            name = tr("tgNoDeathScreen"),
            value = State.noDeathScreen,
            callback = function(enabled)
                State.noDeathScreen = enabled
                if enabled then
                    local pg = LocalPlayer:FindFirstChild("PlayerGui")
                    local cs = pg and pg:FindFirstChild("QRCrashScreen")
                    if cs then cs.Enabled = false end
                end
            end
        })
        TabMoto:CreateToggle({ name = tr("tgNoCamShake"), value = State.noCameraShake, callback = function(enabled) State.noCameraShake = enabled if Mods.Settings then Mods.Settings.HeadBob = enabled and 0 or State.origHeadBob end end })
        TabMoto:CreateToggle({ name = tr("tgAntiShimmy"), description = tr("descAntiShimmy"), value = State.antiShimmy, callback = function(enabled) State.antiShimmy = enabled end })
    end

    do
        local TabAuto = Window:CreateTab({ name = tr("tabAuto"), icon = "lucide:bot" })

        TabAuto:CreateSection({ name = tr("secAutoRide") })
        TabAuto:CreateToggle({
            name = tr("tgAutoRide"),
            value = State.autoRide,
            callback = function(enabled)
                State.autoRide = enabled
                State.autoRideLastSteer = 0
                State.autoRideLastSteerErr = 0
                State.autoRideActiveLane = State.autoRideLane
                if not enabled and Mods.RiderInput then Mods.RiderInput.override(nil) end
            end
        })
        TabAuto:CreateSlider({ name = tr("slTargetSpeed"), range = { 60, 320 }, increment = 10, value = State.autoRideTargetKmh, suffix = " KM/H", callback = function(val) State.autoRideTargetKmh = val end })
        TabAuto:CreateSlider({ name = tr("slLane"), range = { 1, 4 }, increment = 1, value = State.autoRideLane, callback = function(val) State.autoRideLane = val end })

        local styleOpts = (State.language == "en") and { "Cruise", "Conservative", "Aggressive" } or { "Cruzeiro", "Conservador", "Agressivo" }
        local styleToInternal = { Cruise = "Cruzeiro", Conservative = "Conservador", Aggressive = "Agressivo", Cruzeiro = "Cruzeiro", Conservador = "Conservador", Agressivo = "Agressivo" }
        local internalToStyle = (State.language == "en") and { Cruzeiro = "Cruise", Conservador = "Conservative", Agressivo = "Aggressive" } or { Cruzeiro = "Cruzeiro", Conservador = "Conservador", Agressivo = "Agressivo" }
        TabAuto:CreateDropdown({ name = tr("ddRideStyle"), options = styleOpts, value = internalToStyle[State.autoRideStyle] or styleOpts[1], callback = function(val) State.autoRideStyle = styleToInternal[val] or "Cruzeiro" end })
        TabAuto:CreateSlider({ name = tr("slFollowGap"), range = { 60, 260 }, increment = 10, value = State.autoRideGap, suffix = " studs", callback = function(val) State.autoRideGap = val end })
        TabAuto:CreateToggle({ name = tr("tgWeave"), value = State.autoRideWeave, callback = function(enabled) State.autoRideWeave = enabled end })
        TabAuto:CreateToggle({ name = tr("tgWheelieStraight"), value = State.autoRideWheelie, callback = function(enabled) State.autoRideWheelie = enabled end })

        TabAuto:CreateSection({ name = tr("secMirrors") })
        TabAuto:CreateToggle({ name = tr("tgAutoPunch"), value = State.autoPunch, callback = function(enabled) State.autoPunch = enabled end })
        TabAuto:CreateToggle({
            name = tr("tgLongReach"),
            value = State.longReach,
            callback = function(enabled)
                State.longReach = enabled
                if Mods.Mirrors and Mods.Mirrors.Tuning then
                    Mods.Mirrors.Tuning.Reach = enabled and State.longReachValue or State.origReach
                    Mods.Mirrors.Tuning.Touch = enabled and (State.longReachValue * 0.7) or State.origTouch
                end
            end
        })
        TabAuto:CreateSlider({
            name = tr("slPunchDist"),
            range = { 3, 25 },
            increment = 1,
            value = State.longReachValue,
            suffix = " studs",
            callback = function(val)
                State.longReachValue = val
                if State.longReach and Mods.Mirrors and Mods.Mirrors.Tuning then
                    Mods.Mirrors.Tuning.Reach = val
                    Mods.Mirrors.Tuning.Touch = val * 0.7
                end
            end
        })
    end

    do
        local TabESP = Window:CreateTab({ name = tr("tabESP"), icon = "lucide:eye" })
        TabESP:CreateSection({ name = tr("secRiders") })
        TabESP:CreateToggle({
            name = tr("tgEspRiders"),
            value = State.espBike,
            callback = function(enabled)
                State.espBike = enabled
                if enabled then
                    for _, bike in ipairs(BikesFolder:GetChildren()) do createBikeESP(bike) end
                else
                    for _, data in pairs(State.bikeEspObjects) do if data.gui then data.gui:Destroy() end end
                    table.clear(State.bikeEspObjects)
                end
            end
        })
        TabESP:CreateToggle({ name = tr("tgShowSpeed"), value = State.espShowSpeed, callback = function(enabled) State.espShowSpeed = enabled end })
        TabESP:CreateToggle({
            name = tr("tgPlayerChams"),
            value = State.playerChams,
            callback = function(enabled)
                State.playerChams = enabled
                if not enabled then
                    for _, hl in pairs(State.playerChamsObjects) do if hl then hl:Destroy() end end
                    table.clear(State.playerChamsObjects)
                end
            end
        })
        TabESP:CreateSection({ name = tr("secTrafficRoad") })
        TabESP:CreateToggle({
            name = tr("tgTrafficEsp"),
            value = State.trafficEsp,
            callback = function(enabled)
                State.trafficEsp = enabled
                if not enabled then
                    for _, bb in pairs(State.trafficEspObjects) do if bb then bb:Destroy() end end
                    table.clear(State.trafficEspObjects)
                end
            end
        })
        TabESP:CreateToggle({
            name = tr("tgShowMirrors"),
            value = State.showMirrors,
            callback = function(enabled)
                State.showMirrors = enabled
                if not enabled then
                    for _, hl in pairs(State.mirrorHighlights) do if hl then hl:Destroy() end end
                    table.clear(State.mirrorHighlights)
                end
            end
        })
        TabESP:CreateToggle({
            name = tr("tgFindMyBike"),
            value = State.findMyBike,
            callback = function(enabled)
                State.findMyBike = enabled
                if not enabled and State.myBikeMarker then
                    if State.myBikeMarker.bb then State.myBikeMarker.bb:Destroy() end
                    if State.myBikeMarker.hl then State.myBikeMarker.hl:Destroy() end
                    State.myBikeMarker = nil
                end
            end
        })
    end

    do
        local TabPers = Window:CreateTab({ name = tr("tabCustom"), icon = "lucide:palette" })
        TabPers:CreateSection({ name = tr("secExhaustNeon") })
        TabPers:CreateToggle({ name = tr("tgNonstopFlames"), value = State.nonstopFlames, callback = function(enabled) State.nonstopFlames = enabled end })
        TabPers:CreateToggle({ name = tr("tgCustomFlame"), value = State.customFlame, callback = function(enabled) State.customFlame = enabled applyExhaustSettings() end })
        TabPers:CreateColorPicker({ name = tr("cpFlameColor"), color = State.customFlameColor, callback = function(col) State.customFlameColor = col State.flameBodyColor = col applyExhaustSettings() end })
        TabPers:CreateButton({ name = tr("btnTestFlames"), description = tr("descTestFlames"), callback = function() previewBackfire(true) end })
        TabPers:CreateToggle({
            name = tr("tgUnderglow"),
            value = State.underglow,
            callback = function(enabled)
                State.underglow = enabled
                if not enabled then
                    local myBike = getMyBike()
                    local root = myBike and myBike:FindFirstChild("Root")
                    local light = root and root:FindFirstChild("MotoHubUnderglow")
                    if light then light:Destroy() end
                end
            end
        })
        TabPers:CreateToggle({ name = tr("tgRainbowUnderglow"), value = State.rainbowUnderglow, callback = function(enabled) State.rainbowUnderglow = enabled end })
        TabPers:CreateColorPicker({ name = tr("cpUnderglow"), color = State.underglowColor, callback = function(col) State.underglowColor = col end })

        TabPers:CreateSection({ name = tr("secPaintTrail") })
        TabPers:CreateToggle({
            name = tr("tgCustomPaint"),
            value = State.customPaint,
            callback = function(enabled)
                State.customPaint = enabled
                if not enabled then
                    for part, col in pairs(State.originalBikeColors) do if part and part.Parent then part.Color = col end end
                    table.clear(State.originalBikeColors)
                end
            end
        })
        TabPers:CreateToggle({ name = tr("tgRainbowPaint"), value = State.rainbowPaint, callback = function(enabled) State.rainbowPaint = enabled end })
        TabPers:CreateColorPicker({ name = tr("cpPaint"), color = State.customPaintColor, callback = function(col) State.customPaintColor = col end })
        TabPers:CreateToggle({
            name = tr("tgBikeTrail"),
            value = State.bikeTrail,
            callback = function(enabled)
                State.bikeTrail = enabled
                if not enabled then
                    for _, obj in ipairs(State.bikeTrailObjects) do if obj and obj.Parent then obj:Destroy() end end
                    table.clear(State.bikeTrailObjects)
                end
            end
        })

        TabPers:CreateSection({ name = tr("secGraphicsHeader") })
        TabPers:CreateSection({ name = tr("secWeatherCam") })
        TabPers:CreateDropdown({
            name = tr("ddWeather"),
            options = { "Clear", "Cloudy", "Overcast", "Rain" },
            value = (Mods.Graphics and Mods.Graphics.weather) or "Clear",
            callback = function(weather)
                if Mods.Graphics and Mods.Graphics.setWeather then
                    pcall(function() Mods.Graphics.setWeather(weather) end)
                else
                    local dbg = getDebugFunc()
                    if dbg then pcall(function() dbg:Invoke("look", { Lighting.ClockTime, weather }) end) end
                end
            end
        })
        TabPers:CreateDropdown({
            name = tr("ddLightingPreset"),
            options = { "Golden hour", "Wet dusk", "Rainy night", "Clear night", "Sunrise", "Daylight", "Overcast" },
            value = "Daylight",
            callback = function(selected)
                if Mods.Graphics and Mods.Graphics.Showcase then
                    for _, item in ipairs(Mods.Graphics.Showcase) do
                        if item[3] == selected then
                            pcall(function()
                                if Mods.Graphics.setTime then Mods.Graphics.setTime(item[1]) end
                                if Mods.Graphics.setWeather then Mods.Graphics.setWeather(item[2]) end
                            end)
                            break
                        end
                    end
                end
            end
        })
        TabPers:CreateDropdown({
            name = tr("ddQuality"),
            options = { "Low", "Medium", "High", "Ultra" },
            value = State.graphicsQuality,
            callback = function(levelName)
                local map = { Low = 1, Medium = 2, High = 3, Ultra = 4 }
                State.graphicsQuality = levelName
                if Mods.Graphics and Mods.Graphics.quality then pcall(function() Mods.Graphics.quality(map[levelName] or 3) end) end
            end
        })
        TabPers:CreateToggle({ name = tr("tgCinematic"), description = tr("descCinematic"), value = State.cinematicMode, callback = function(enabled) State.cinematicMode = enabled if Mods.Graphics and Mods.Graphics.cinematic then pcall(function() Mods.Graphics.cinematic(enabled) end) end end })
        TabPers:CreateToggle({ name = tr("tgLockTime"), value = State.lockTime, callback = function(enabled) State.lockTime = enabled end })
        TabPers:CreateSlider({
            name = tr("slHour"),
            range = { 0, 23 },
            increment = 1,
            value = State.lockTimeHour,
            suffix = "h",
            callback = function(val)
                State.lockTimeHour = val
                if State.lockTime and Mods.Graphics and Mods.Graphics.turnTime then
                    pcall(function()
                        local diff = (val - (Mods.Graphics.hour or Lighting.ClockTime)) % 24
                        Mods.Graphics.turnTime(diff)
                    end)
                end
            end
        })
        TabPers:CreateToggle({ name = tr("tgNoFog"), value = State.noFog, callback = function(enabled) State.noFog = enabled if not enabled then Lighting.FogEnd = State.origFogEnd end end })
        TabPers:CreateToggle({ name = tr("tgCustomFOV"), value = State.customFOV, callback = function(enabled) State.customFOV = enabled if not enabled and workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = 70 end end })
        TabPers:CreateSlider({ name = tr("slFOV"), range = { 50, 120 }, increment = 1, value = State.customFOVValue, suffix = "°", callback = function(val) State.customFOVValue = val end })
        TabPers:CreateToggle({ name = tr("tgCustomZoom"), value = State.customZoom, callback = function(enabled) State.customZoom = enabled if not enabled then LocalPlayer.CameraMaxZoomDistance = 128 end end })
        TabPers:CreateSlider({ name = tr("slZoom"), range = { 10, 200 }, increment = 5, value = State.customZoomValue, suffix = " studs", callback = function(val) State.customZoomValue = val end })
    end

    do
        local TabSpoofer = Window:CreateTab({ name = tr("tabSpoofer"), icon = "lucide:audio-waveform" })
        TabSpoofer:CreateSection({ name = tr("secEngineSoundSpeedo") })

        local statsOptions = { "Original" }
        local soundOptions = { "Original", "H2R TT (Trial Mix)" }

        for _, label in ipairs(State.BikeListNames) do
            table.insert(statsOptions, label)
            table.insert(soundOptions, label)
        end

        local function resolveBikeId(selected)
            if not selected or selected == "Original" then return "Original" end
            if selected == "H2R TT (Trial Mix)" then return "H2RTT" end
            local clean = selected:gsub("%s*%[VIP%]%s*$", "")
            return State.LabelToIdMap[selected]
                or State.LabelToIdMap[clean]
                or State.DisplayToIdMap[clean]
                or "Original"
        end

        TabSpoofer:CreateDropdown({
            name = tr("lblPhysics") == "Physics" and "Engine" or "Motor",
            description = tr("descCopyPhysics"),
            options = statsOptions,
            value = State.spoofedStatsLabel,
            callback = function(selected)
                State.spoofedStatsLabel = selected
                State.spoofedStatsBikeId = resolveBikeId(selected)
                applyAllBikeMods()
            end
        })
        TabSpoofer:CreateDropdown({
            name = tr("lblSound") == "Sound" and "Sound" or "Ronco",
            description = tr("descSwapSound"),
            options = soundOptions,
            value = State.spoofedSoundLabel,
            callback = function(selected)
                local chosen = (type(selected) == "table" and selected[1]) or selected
                State.spoofedSoundLabel = chosen
                State.spoofedSoundBikeId = resolveBikeId(chosen)
                reloadMyBikeAudio()
            end
        })
        TabSpoofer:CreateButton({ name = tr("btnPreviewSound"), description = tr("descPreviewSound"), callback = function() previewEngineSound() end })
        TabSpoofer:CreateSlider({ name = tr("slSpoolGain"), range = { 0.5, 2.5 }, increment = 0.1, value = State.h2SpoolGain, suffix = "x", callback = function(val) State.h2SpoolGain = val end })
        TabSpoofer:CreateSlider({ name = tr("slBypassGain"), range = { 0.5, 2.5 }, increment = 0.1, value = State.h2BypassGain, suffix = "x", callback = function(val) State.h2BypassGain = val end })
        TabSpoofer:CreateToggle({ name = tr("tgSpeedoSpoof"), value = State.speedoSpoof, callback = function(enabled) State.speedoSpoof = enabled end })
        TabSpoofer:CreateSlider({ name = tr("slSpeedoScale"), range = { 0.5, 3.0 }, increment = 0.1, value = State.speedoSpoofMult, suffix = "x", callback = function(val) State.speedoSpoofMult = val end })
    end

    do
        local TabPlayer = Window:CreateTab({ name = tr("tabPlayer"), icon = "lucide:user" })
        TabPlayer:CreateSection({ name = tr("secCharacter") })
        TabPlayer:CreateToggle({
            name = tr("tgWalkSpeed"),
            value = State.walkSpeedEnabled,
            callback = function(enabled)
                State.walkSpeedEnabled = enabled
                local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                if hum and not enabled then hum.WalkSpeed = 16 end
            end
        })
        TabPlayer:CreateSlider({ name = tr("slWalkSpeed"), range = { 16, 120 }, increment = 2, value = State.walkSpeedValue, callback = function(val) State.walkSpeedValue = val end })
        TabPlayer:CreateToggle({ name = tr("tgNoclip"), value = State.noclip, callback = function(enabled) State.noclip = enabled end })
        TabPlayer:CreateSection({ name = tr("secGeneral") })
        TabPlayer:CreateToggle({ name = tr("tgAntiAfk"), value = State.antiAfk, callback = function(enabled) State.antiAfk = enabled end })
    end

    do
        local TabSettings = Window:CreateTab({ name = tr("tabSettings"), icon = "lucide:settings" })
        TabSettings:CreateSection({ name = tr("secLanguage") })
        TabSettings:CreateDropdown({
            name = tr("ddLanguage"),
            description = tr("descLanguage"),
            options = { "Português (Brasil)", "English" },
            value = (State.language == "en") and "English" or "Português (Brasil)",
            callback = function(selected)
                local targetLang = (selected == "English") and "en" or "pt"
                if targetLang ~= State.language and not isRebuildingUI then
                    isRebuildingUI = true
                    State.language = targetLang
                    task.defer(function()
                        buildHubUI()
                        isRebuildingUI = false
                    end)
                end
            end
        })
    end
end

-- Inicializa a interface no idioma padrão
buildHubUI()

UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.LeftShift and State.nitroEnabled then
        State.nitroActive = true
    elseif input.KeyCode == Enum.KeyCode.Space then
        State.pendingJump = true
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.LeftShift then
        State.nitroActive = false
    end
end)

LocalPlayer.Idled:Connect(function()
    if State.antiAfk then
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end
end)

-- Funções de ESP
local function createBikeESP(bikeModel)
    if not bikeModel:IsA("Model") or State.bikeEspObjects[bikeModel] then return end
    if bikeModel:GetAttribute("OwnerId") == LocalPlayer.UserId then return end

    local playerName = bikeModel.Name:match("^([^_]+)") or "Piloto"
    local bikeId = bikeModel:GetAttribute("Bike") or bikeModel.Name:match("_(.+)$")
    local bikeDisplayName = (bikeId and BikeNamesModule.of(bikeId)) or tostring(bikeId or "Moto")
    local studsPerMeter = getBikeSpm(bikeModel)

    local bb = Instance.new("BillboardGui")
    bb.Name = "MotoESP_UI"
    bb.AlwaysOnTop = true
    bb.Size = UDim2.new(0, 200, 0, 50)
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
    State.ActiveBikeViews[child] = nil
    clearBikeVisualEffects(child)
    if State.bikeEspObjects[child] then
        if State.bikeEspObjects[child].gui then State.bikeEspObjects[child].gui:Destroy() end
        State.bikeEspObjects[child] = nil
    end
end)


local function setTextSafe(element, text)
    if not element then return end
    pcall(function()
        if element.Set then
            element:Set(text)
        elseif element.SetText then
            element:SetText(text)
        end
    end)
end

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
    local bikeState = myBike and myBike:GetAttribute("State")

    if now - lastInfoUpdate > 0.25 then
        lastInfoUpdate = now
        if myBike and myRoot then
            local realId = myBike:GetAttribute("Bike") or tr("unknownBike")
            local displayName = BikeNamesModule.of(realId) or realId
            local currentState = bikeState or tr("stateStopped")
            local engineOn = myBike:GetAttribute("Engine") and tr("engineOn") or tr("engineOff")
            local cfg = State.OriginalConfigs[realId]
            local spm = getBikeSpm(myBike)
            local kmh = math.floor((myRoot.AssemblyLinearVelocity.Magnitude / spm) * 3.6)
            local redline = math.floor(((cfg and cfg.Engine and cfg.Engine.Redline) or 14500) * State.topSpeedMult)

            setTextSafe(infoBikeText, string.format("━━━━━━━━━━━━━━━━━━━━━━\n%s: %s\n%s: %s\n%s: %s\n━━━━━━━━━━━━━━━━━━━━━━", tr("lblModel"), displayName, tr("lblStatus"), currentState, tr("lblEngine"), engineOn))
            setTextSafe(infoPerfText, string.format("%s: %d KM/H\n%s: %d RPM\n%s: %.2fx  |  %s: %.2fx", tr("lblSpeed"), kmh, tr("lblRedline"), redline, tr("lblPower"), State.powerMult, tr("lblTopSpeed"), State.topSpeedMult))
        else
            setTextSafe(infoBikeText, string.format("━━━━━━━━━━━━━━━━━━━━━━\n%s: %s\n%s: %s\n%s: %s\n━━━━━━━━━━━━━━━━━━━━━━", tr("lblModel"), tr("noBikeMounted"), tr("lblStatus"), tr("onFoot"), tr("lblEngine"), tr("engineOff")))
            setTextSafe(infoPerfText, string.format("%s: 0 KM/H\n%s: 0 RPM\n%s: %.2fx  |  %s: %.2fx", tr("lblSpeed"), tr("lblRedline"), tr("lblPower"), State.powerMult, tr("lblTopSpeed"), State.topSpeedMult))
        end

        setTextSafe(infoAudioText, string.format("%s: %s\n%s: %s\nSpool: %.1fx  |  Bypass: %.1fx", tr("lblSound"), State.spoofedSoundBikeId, tr("lblPhysics"), State.spoofedStatsBikeId, State.h2SpoolGain, State.h2BypassGain))
        local weatherNow = (Mods.Graphics and Mods.Graphics.weather) or "--"
        local clockNow = (Mods.Graphics and Mods.Graphics.clock and pcall(Mods.Graphics.clock) and Mods.Graphics.clock()) or string.format("%.1fh", Lighting.ClockTime)
        local cinemaNow = State.cinematicMode and "ON" or "OFF"
        setTextSafe(infoEnvText, string.format("%s: %s  |  %s: %s\n%s: %s  |  %s: %s", tr("lblWeather"), tostring(weatherNow), tr("lblTime"), tostring(clockNow), tr("lblQuality"), tostring(State.graphicsQuality), tr("lblCinema"), cinemaNow))
    end

    if State.walkSpeedEnabled and LocalPlayer.Character then
        local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum and not hum.Sit then
            hum.WalkSpeed = State.walkSpeedValue
        end
    end

    if State.nitroEnabled and State.nitroActive and myRoot and bikeState == "Riding" then
        myRoot.AssemblyLinearVelocity = myRoot.AssemblyLinearVelocity + (myRoot.CFrame.LookVector * State.nitroStrength * dt * 2.5)
    end

    if State.autoRecover and myBike and bikeState == "Crashed" and (now - lastRecoverAt > 2) then
        lastRecoverAt = now
        local dbg = getDebugFunc()
        if dbg then pcall(function() dbg:Invoke("do", "Recover") end) end
    end

    if Mods.RiderInput and not isInputBlocked() then
        if State.autoRide and myRoot and bikeState == "Riding" and Mods.Highway then
            local safeDt = math.clamp(dt, 1/240, 0.05)
            local s = Mods.Highway.project(myRoot.Position)
            local spm = getBikeSpm(myBike)
            local currentKmh = (myRoot.AssemblyLinearVelocity.Magnitude / spm) * 3.6
            local speedFactor = math.clamp(currentKmh / 240, 0, 1)

            if type(State.autoRideActiveLane) ~= "number" then
                State.autoRideActiveLane = State.autoRideLane
            end
            local targetLane = State.autoRideActiveLane

            if State.autoRideWeave and Mods.Traffic and Mods.Traffic.cars and (now - State.autoRideLastLaneSwitch > 1.1) then
                local currentLaneLat = Mods.Highway.laneLat(targetLane)
                local blockedAhead = false
                for _, car in pairs(Mods.Traffic.cars) do
                    if car.s and car.lat then
                        local aheadDist = Mods.Highway.ahead(s, car.s)
                        if aheadDist > 0 and aheadDist < State.autoRideGap and math.abs(car.lat - currentLaneLat) < 8.5 then
                            blockedAhead = true
                            break
                        end
                    end
                end
                if blockedAhead then
                    local candidates = {}
                    for lane = 1, 4 do
                        if lane ~= targetLane then
                            local laneLat = Mods.Highway.laneLat(lane)
                            local clear = true
                            for _, car in pairs(Mods.Traffic.cars) do
                                if car.s and car.lat then
                                    local dist = math.abs(Mods.Highway.ahead(s, car.s))
                                    if dist < State.autoRideGap * 0.65 and math.abs(car.lat - laneLat) < 8.5 then
                                        clear = false
                                        break
                                    end
                                end
                            end
                            if clear then table.insert(candidates, lane) end
                        end
                    end
                    if #candidates > 0 then
                        table.sort(candidates, function(a, b)
                            return math.abs(a - State.autoRideLane) < math.abs(b - State.autoRideLane)
                        end)
                        targetLane = candidates[1]
                        State.autoRideActiveLane = targetLane
                        State.autoRideLastLaneSwitch = now
                    end
                end
            elseif (now - State.autoRideLastLaneSwitch > 2.0) and targetLane ~= State.autoRideLane then
                local desiredHomeLat = Mods.Highway.laneLat(State.autoRideLane)
                local homeClear = true
                if Mods.Traffic and Mods.Traffic.cars then
                    for _, car in pairs(Mods.Traffic.cars) do
                        if car.s and car.lat then
                            local dist = math.abs(Mods.Highway.ahead(s, car.s))
                            if dist < State.autoRideGap * 0.7 and math.abs(car.lat - desiredHomeLat) < 8.5 then
                                homeClear = false
                                break
                            end
                        end
                    end
                end
                if homeClear then
                    targetLane = State.autoRideLane
                    State.autoRideActiveLane = targetLane
                    State.autoRideLastLaneSwitch = now
                end
            end

            local curv = math.abs(Mods.Highway.curvature(s))
            local speedStuds = myRoot.AssemblyLinearVelocity.Magnitude
            local lookDist = math.clamp(42 + (speedStuds * 0.55), 42, 115)
            local desiredLat = Mods.Highway.laneLat(targetLane)

            -- Guarda contra mureta: calcula deslocamento lateral relativo ao centro da pista
            local roadFrame = Mods.Highway.frame(s, 0)
            local roadRight = roadFrame.RightVector
            local roadOffset = (myRoot.Position - roadFrame.Position):Dot(roadRight)
            local lane1Lat = Mods.Highway.laneLat(1)
            local lane4Lat = Mods.Highway.laneLat(4)
            local minLat = math.min(lane1Lat, lane4Lat) + 3.0
            local maxLat = math.max(lane1Lat, lane4Lat) - 3.0
            local clampedLat = math.clamp(desiredLat, minLat, maxLat)

            local _, roadForward = Mods.Highway.axes(s + lookDist)
            local targetPos = (Mods.Highway.frame(s + lookDist, clampedLat)).Position
            local toTarget = (targetPos - myRoot.Position) * Vector3.new(1, 0, 1)
            local localDir = myRoot.CFrame:VectorToObjectSpace(toTarget.Magnitude > 0.1 and toTarget.Unit or roadForward)

            local laneError = clampedLat - roadOffset
            local latCorrection = math.clamp(laneError * 0.045, -0.25, 0.25)

            local styleGain = (State.autoRideStyle == "Agressivo" and 1.85) or (State.autoRideStyle == "Conservador" and 1.15) or 1.45
            local speedDamp = 1 - (speedFactor * 0.42)
            local curveScale = math.clamp(1 - (curv * 260), 0.40, 1)

            local steerErr = (localDir.X * styleGain * speedDamp * curveScale) + latCorrection
            local steerDeriv = (steerErr - State.autoRideLastSteerErr) / safeDt
            State.autoRideLastSteerErr = steerErr

            local kd = 0.08 + (speedFactor * 0.11)
            local rawSteer = steerErr - math.clamp(steerDeriv * kd, -0.35, 0.35)
            if math.abs(rawSteer) < 0.025 then rawSteer = 0 end

            local maxSteer = lerp(
                (State.autoRideStyle == "Agressivo" and 0.78) or 0.62,
                (State.autoRideStyle == "Agressivo" and 0.42) or 0.30,
                speedFactor
            )

            -- Se estiver encostando na mureta externa, força retorno suave para dentro da pista
            if roadOffset < minLat then
                rawSteer = math.max(rawSteer, 0.12)
                State.autoRideActiveLane = math.max(State.autoRideActiveLane, 2)
            elseif roadOffset > maxLat then
                rawSteer = math.min(rawSteer, -0.12)
                State.autoRideActiveLane = math.min(State.autoRideActiveLane, 3)
            end

            local targetSteer = math.clamp(rawSteer, -maxSteer, maxSteer)
            local slewRate = lerp(4.4, 2.2, speedFactor)
            if State.autoRideStyle == "Agressivo" then slewRate = slewRate * 1.2 end
            State.autoRideLastSteer = approach(State.autoRideLastSteer, targetSteer, slewRate * safeDt)

            local curveSpeedCap = (curv > 0.0022 and 0.72) or (curv > 0.0012 and 0.85) or 1.0
            local targetKmh = State.autoRideTargetKmh * curveSpeedCap
            local throttleCmd = (currentKmh < targetKmh) and 1 or 0
            local brakeCmd = (currentKmh > targetKmh + 14) and 0.45 or 0
            local bodyCmd = (State.autoRideWheelie and curv < 0.0012 and currentKmh > 60 and currentKmh < targetKmh - 10) and 0.85 or 0

            Mods.RiderInput.override({
                throttle = throttleCmd,
                steer = State.autoRideLastSteer,
                brakeFront = brakeCmd,
                brakeRear = brakeCmd * 0.5,
                body = bodyCmd,
                tuck = (currentKmh > 160 and bodyCmd == 0)
            })
        elseif State.autoGas or State.autoWheelie or State.autoStoppie or State.autoBurnout then
            State.autoRideLastSteer = 0
            local baseRead = Mods.RiderInput.last() or {}
            Mods.RiderInput.override({
                throttle = (State.autoGas or State.autoWheelie or State.autoBurnout) and 1 or (baseRead.throttle or 0),
                steer = baseRead.steer or 0,
                brakeFront = (State.autoStoppie or State.autoBurnout) and 1 or (baseRead.brakeFront or 0),
                brakeRear = baseRead.brakeRear or 0,
                body = State.autoWheelie and 1 or (State.autoStoppie and -1 or (baseRead.body or 0)),
                tuck = baseRead.tuck or false
            })
        end
    end

    if State.autoPunch and myRoot and bikeState == "Riding" and (now - lastPunchAt > 0.35) then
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
            local dist = charRoot and math.floor((charRoot.Position - myRoot.Position).Magnitude / getBikeSpm(myBike)) or 0
            State.myBikeMarker.lbl.Text = string.format("%s\n[%dm]", tr("myBikeLabel"), dist)
        end
    end

    if myBike and myRoot then
        if State.nonstopFlames then
            local exhaust = myRoot:FindFirstChild("Exhaust")
            if exhaust then
                for _, obj in ipairs(exhaust:GetChildren()) do
                    if obj:IsA("ParticleEmitter") then
                        obj.Rate = 85
                        obj.Enabled = true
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
        if Mods.Graphics and Mods.Graphics.turnTime and Mods.Graphics.hour then
            local diff = State.lockTimeHour - Mods.Graphics.hour
            if math.abs(diff) > 0.05 then
                pcall(function() Mods.Graphics.turnTime(diff) end)
            end
        else
            Lighting.ClockTime = State.lockTimeHour
        end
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
