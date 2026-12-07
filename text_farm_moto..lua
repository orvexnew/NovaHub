local Rayfield = loadstring(game:HttpGet("https://sirius.menu/gen2"))()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local LocalPlayer = Players.LocalPlayer

local Window = Rayfield:CreateWindow({
    name = "Meu Script",
    subtitle = "Painel Principal",
    theme = "default",
    sidebarLayout = true,
    configuration = {
        autoSave = true,
        autoLoad = true,
        fileName = "ConfigPrincipal"
    }
})

-- ==========================================
-- CATEGORIAS (ABAS À ESQUERDA)
-- ==========================================
local FarmTab = Window:CreateTab({ name = "Farm" })
local VisualTab = Window:CreateTab({ name = "Visual" })
local TeleporteTab = Window:CreateTab({ name = "Teleporte" })
local OficinaTab = Window:CreateTab({ name = "Oficina" })

-- ==========================================
-- FUNÇÃO AUXILIAR DE POSIÇÃO E TELEPORTE
-- ==========================================
local function obterPosicaoAlvo(instancia)
    if not instancia then return nil end
    if instancia:IsA("BasePart") then return instancia.CFrame end
    if instancia:IsA("Model") then
        if instancia.PrimaryPart then return instancia.PrimaryPart.CFrame end
        local part = instancia:FindFirstChildWhichIsA("BasePart", true)
        if part then return part.CFrame end
    end
    return nil
end

local function teleportar(destinoCFrame)
    if not destinoCFrame then return end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not hum or not root then return end

    local veiculoAlvo = nil

    if hum.Sit and hum.SeatPart then
        local modelo = hum.SeatPart:FindFirstAncestorOfClass("Model")
        if modelo and modelo ~= char then
            veiculoAlvo = modelo
        end
    end

    if not veiculoAlvo then
        local spawned = workspace:FindFirstChild("SpawnedVehicles")
        if spawned then
            for _, veiculo in ipairs(spawned:GetChildren()) do
                local driveSeat = veiculo:FindFirstChild("DriveSeat")
                local body = veiculo:FindFirstChild("Body")
                local bodySeat = body and body:FindFirstChild("Seat")

                if (driveSeat and driveSeat.Occupant == hum) or (bodySeat and bodySeat.Occupant == hum) then
                    veiculoAlvo = veiculo
                    break
                end
            end
        end
    end

    if veiculoAlvo then
        for _, part in ipairs(veiculoAlvo:GetDescendants()) do
            if part:IsA("BasePart") then
                part.AssemblyLinearVelocity = Vector3.zero
                part.AssemblyAngularVelocity = Vector3.zero
            end
        end
        veiculoAlvo:PivotTo(destinoCFrame + Vector3.new(0, 3, 0))
    else
        root.AssemblyLinearVelocity = Vector3.zero
        char:PivotTo(destinoCFrame + Vector3.new(0, 3, 0))
    end
end

-- ==========================================
-- SISTEMA DE PROMPT INSTANTÂNEO
-- ==========================================
local PromptInstantaneoAtivo = false
local BackupPrompts = setmetatable({}, { __mode = "k" })

local function aplicarPromptInstantaneo(prompt)
    if not prompt or not prompt:IsA("ProximityPrompt") then return end
    if BackupPrompts[prompt] == nil then
        BackupPrompts[prompt] = prompt.HoldDuration
    end
    prompt.HoldDuration = 0
end

local function restaurarPrompts()
    for prompt, duracaoOriginal in pairs(BackupPrompts) do
        if prompt and prompt.Parent then
            prompt.HoldDuration = duracaoOriginal
        end
    end
    table.clear(BackupPrompts)
end

ProximityPromptService.PromptShown:Connect(function(prompt)
    if PromptInstantaneoAtivo then
        aplicarPromptInstantaneo(prompt)
    end
end)

ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
    if PromptInstantaneoAtivo then
        aplicarPromptInstantaneo(prompt)
        if typeof(fireproximityprompt) == "function" then
            fireproximityprompt(prompt)
        end
    end
end)

-- ==========================================
-- SISTEMA DE AUTO LOCKPICK
-- ==========================================
local AutoLockpickAtivo = false
local UltimoDisparoLockpick = 0

local function buscarInterfaceLockpick()
    local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
    if not playerGui then return nil, nil end

    local frameLockpick = playerGui:FindFirstChild("Lockpick", true)
    if not frameLockpick or not frameLockpick.Parent then return nil, nil end

    -- Localiza a ponta redonda do ponteiro (Size 16x16 dentro da agulha)
    local pontaAgulha = nil
    for _, obj in ipairs(frameLockpick:GetDescendants()) do
        if obj:IsA("Frame") and obj.Size == UDim2.fromOffset(16, 16) then
            pontaAgulha = obj
            break
        end
    end

    -- Localiza o botão "DESTRAVAR"
    local botaoDestravar = nil
    for _, obj in ipairs(frameLockpick:GetDescendants()) do
        if obj:IsA("TextButton") and obj.Text == "DESTRAVAR" then
            botaoDestravar = obj
            break
        end
    end

    return pontaAgulha, botaoDestravar
end

RunService.RenderStepped:Connect(function()
    if not AutoLockpickAtivo then return end
    if os.clock() - UltimoDisparoLockpick < 0.36 then return end

    local pontaAgulha, botaoDestravar = buscarInterfaceLockpick()
    if not pontaAgulha or not botaoDestravar then return end

    -- No script do jogo, quando a agulha sai da zona alvo ela fica branca (1, 1, 1).
    -- Quando entra na zona laranja, ela muda para v_u_9.Accent (cor diferente de branco).
    local cor = pontaAgulha.BackgroundColor3
    local estaNoAlvo = (cor.R < 0.99 or cor.G < 0.99 or cor.B < 0.99)

    if estaNoAlvo then
        UltimoDisparoLockpick = os.clock()
        if typeof(firesignal) == "function" then
            firesignal(botaoDestravar.MouseButton1Click)
        else
            VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
            task.delay(0.02, function()
                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
            end)
        end
    end
end)

-- ==========================================
-- ABA: FARM
-- ==========================================
FarmTab:CreateSection({ name = "Automação de Crimes" })

FarmTab:CreateToggle({
    name = "Auto Lockpick",
    description = "Acerta automaticamente todos os pinos da lockpick quando o ponteiro entra na zona laranja.",
    flag = "AutoLockpick",
    value = false,
    callback = function(Value)
        AutoLockpickAtivo = Value
    end
})

FarmTab:CreateSection({ name = "Interações & Utilidades" })

FarmTab:CreateToggle({
    name = "Prompt Instantâneo",
    description = "Remove o tempo de espera (HoldDuration) ao interagir com caixas, motos e objetos.",
    flag = "PromptInstantaneo",
    value = false,
    callback = function(Value)
        PromptInstantaneoAtivo = Value
        if Value then
            for _, desc in ipairs(workspace:GetDescendants()) do
                if desc:IsA("ProximityPrompt") then
                    aplicarPromptInstantaneo(desc)
                end
            end
        else
            restaurarPrompts()
        end
    end
})

-- ==========================================
-- SISTEMA DE ESP OTIMIZADO (EVENT-DRIVEN)
-- ==========================================
local ESPState = {
    Policia = false,
    ATM = false,
    Motos = false
}

local ESPObjects = {}

local function removerESP(alvo)
    local dados = ESPObjects[alvo]
    if dados then
        if dados.Highlight then dados.Highlight:Destroy() end
        if dados.Billboard then dados.Billboard:Destroy() end
        ESPObjects[alvo] = nil
    end
end

local function aplicarESP(alvo, texto, cor)
    if not alvo or ESPObjects[alvo] then return end

    local adornee = alvo:IsA("Model") and (alvo.PrimaryPart or alvo:FindFirstChildWhichIsA("BasePart", true)) or alvo
    if not adornee or not adornee:IsA("BasePart") then return end

    local highlight = Instance.new("Highlight")
    highlight.Name = "Gen2ESP_Highlight"
    highlight.FillColor = cor
    highlight.OutlineColor = Color3.new(1, 1, 1)
    highlight.FillTransparency = 0.55
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Adornee = alvo
    highlight.Parent = alvo

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "Gen2ESP_Label"
    billboard.Adornee = adornee
    billboard.Size = UDim2.new(0, 160, 0, 36)
    billboard.StudsOffset = Vector3.new(0, 2.8, 0)
    billboard.AlwaysOnTop = true
    billboard.MaxDistance = 5000
    billboard.Parent = adornee

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.TextColor3 = cor
    label.TextStrokeTransparency = 0.25
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.Text = texto
    label.Parent = billboard

    ESPObjects[alvo] = {
        Highlight = highlight,
        Billboard = billboard,
        Label = label,
        BaseText = texto,
        Part = adornee
    }
end

local function isPolicia(player)
    if player == LocalPlayer then return false end
    if player.Team then
        local tName = string.lower(player.Team.Name)
        if string.find(tName, "polic") or string.find(tName, "políc") then
            return true
        end
    end
    local leaderstats = player:FindFirstChild("leaderstats")
    if leaderstats then
        for _, stat in ipairs(leaderstats:GetChildren()) do
            local val = string.lower(tostring(stat.Value))
            if string.find(val, "polic") or string.find(val, "políc") then
return true
end
end
end
return false
end
local function atualizarTodosESPs()
for _, player in ipairs(Players:GetPlayers()) do
local char = player.Character
if char then
if ESPState.Policia and isPolicia(player) then
aplicarESP(char, "[Polícia] " .. player.DisplayName, Color3.fromRGB(0, 140, 255))
else
removerESP(char)
end
end
end
local crimes = workspace:FindFirstChild("Crimes")
local atms = crimes and crimes:FindFirstChild("ATMs")
if atms then
for _, atm in ipairs(atms:GetChildren()) do
if ESPState.ATM then
aplicarESP(atm, "Caixa (ATM)", Color3.fromRGB(0, 255, 120))
else
removerESP(atm)
end
end
end
local motos = workspace:FindFirstChild("MotosDaCidade")
if motos then
for _, moto in ipairs(motos:GetChildren()) do
if ESPState.Motos then
aplicarESP(moto, "Moto (Lockpick)", Color3.fromRGB(255, 170, 0))
else
removerESP(moto)
end
end
end
end
local function registrarJogador(player)
if player == LocalPlayer then return end
player.CharacterAdded:Connect(function()
task.wait(0.5)
atualizarTodosESPs()
end)
player:GetPropertyChangedSignal("Team"):Connect(atualizarTodosESPs)
end
for _, p in ipairs(Players:GetPlayers()) do registrarJogador(p) end
Players.PlayerAdded:Connect(registrarJogador)
local function conectarPasta(pasta)
if not pasta then return end
pasta.ChildAdded:Connect(function()
task.wait(0.2)
atualizarTodosESPs()
end)
pasta.ChildRemoved:Connect(function(child)
removerESP(child)
end)
end
task.spawn(function()
local crimes = workspace:WaitForChild("Crimes", 10)
if crimes then conectarPasta(crimes:WaitForChild("ATMs", 10)) end
conectarPasta(workspace:WaitForChild("MotosDaCidade", 10))
end)
local acumulador = 0
RunService.Heartbeat:Connect(function(dt)
acumulador += dt
if acumulador < 0.15 then return end
acumulador = 0
if not next(ESPObjects) then return end
local myChar = LocalPlayer.Character
local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
for alvo, dados in pairs(ESPObjects) do
if not alvo or not alvo.Parent or not dados.Part or not dados.Part.Parent then
removerESP(alvo)
elseif myRoot then
local dist = math.floor((myRoot.Position - dados.Part.Position).Magnitude)
dados.Label.Text = string.format("%s [%dm]", dados.BaseText, dist)
end
end
end)
-- ==========================================
-- ABA: VISUAL
-- ==========================================
VisualTab:CreateSection({ name = "ESP Jogadores" })
VisualTab:CreateToggle({
name = "ESP Polícia",
description = "Destaca jogadores no time Polícia ou com classificação policial.",
flag = "ESPPolicia",
value = false,
callback = function(Value)
ESPState.Policia = Value
atualizarTodosESPs()
end
})
VisualTab:CreateSection({ name = "ESP Mapa & Veículos" })
VisualTab:CreateToggle({
name = "ESP Caixa (ATM)",
description = "Mostra todos os caixas em workspace.Crimes.ATMs.",
flag = "ESPATM",
value = false,
callback = function(Value)
ESPState.ATM = Value
atualizarTodosESPs()
end
})
VisualTab:CreateToggle({
name = "ESP Motos (Lockpick)",
description = "Localiza motos disponíveis em workspace.MotosDaCidade.",
flag = "ESPMotos",
value = false,
callback = function(Value)
ESPState.Motos = Value
atualizarTodosESPs()
end
})
-- ==========================================
-- ABA: TELEPORTE
-- ==========================================
TeleporteTab:CreateSection({ name = "Locais Fixos" })
TeleporteTab:CreateButton({
name = "Motoka Loko",
callback = function()
teleportar(CFrame.new(1991.74, 46.5709, -1895.51, 0.995244, -7.08572e-09, -0.0974165, 9.33232e-09, 1, 2.26061e-08, 0.0974165, -2.34077e-08, 0.995244))
end
})
TeleporteTab:CreateButton({
name = "Oficina",
callback = function()
teleportar(CFrame.new(548.915, 23.0624, 512.395, -0.176273, -9.60326e-08, 0.984341, -4.76535e-08, 1, 8.90266e-08, -0.984341, -3.12143e-08, -0.176273))
end
})
TeleporteTab:CreateButton({
name = "Desmanche",
callback = function()
teleportar(CFrame.new(2018.81, 56.5176, -118.867, 0.0690955, -1.19765e-13, -0.99761, 1.44551e-12, 1, -1.99342e-14, 0.99761, -1.44067e-12, 0.0690955))
end
})
TeleporteTab:CreateSection({ name = "Caixas Eletrônicos (ATMs)" })
local MapaATMs = {}
local ATMSelecionado = nil
local function obterListaATMs()
table.clear(MapaATMs)
local opcoes = {}
local temp = {}
local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
local crimes = workspace:FindFirstChild("Crimes")
local atms = crimes and crimes:FindFirstChild("ATMs")
if atms then
for i, atm in ipairs(atms:GetChildren()) do
local cf = obterPosicaoAlvo(atm)
if cf then
local dist = myRoot and math.floor((myRoot.Position - cf.Position).Magnitude) or 99999
table.insert(temp, {
cf = cf,
dist = dist,
nome = string.format("ATM #%d [%dm]", i, dist)
})
end
end
end
table.sort(temp, function(a, b) return a.dist < b.dist end)
for _, item in ipairs(temp) do
MapaATMs[item.nome] = item.cf
table.insert(opcoes, item.nome)
end
if #opcoes == 0 then
table.insert(opcoes, "Nenhum ATM encontrado")
end
return opcoes
end
local DropdownATM = TeleporteTab:CreateDropdown({
name = "Selecionar Caixa (ATM)",
options = obterListaATMs(),
forgetState = true,
callback = function(opcao)
ATMSelecionado = opcao
end
})
local GrupoATM = TeleporteTab:CreateGroup()
GrupoATM:CreateButton({
name = "Teleportar ATM",
callback = function()
if ATMSelecionado and MapaATMs[ATMSelecionado] then
teleportar(MapaATMs[ATMSelecionado])
else
Rayfield:Notify({ title = "Aviso", content = "Selecione um ATM válido primeiro." })
end
end
})
GrupoATM:CreateButton({
name = "Atualizar Lista",
callback = function()
local novaLista = obterListaATMs()
DropdownATM:Refresh(novaLista)
ATMSelecionado = novaLista[1]
end
})
TeleporteTab:CreateSection({ name = "Motos (Lockpick)" })
local MapaMotos = {}
local MotoSelecionada = nil
local function obterListaMotos()
table.clear(MapaMotos)
local opcoes = {}
local temp = {}
local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
local motos = workspace:FindFirstChild("MotosDaCidade")
if motos then
for i, moto in ipairs(motos:GetChildren()) do
local cf = obterPosicaoAlvo(moto)
if cf then
local dist = myRoot and math.floor((myRoot.Position - cf.Position).Magnitude) or 99999
table.insert(temp, {
cf = cf,
dist = dist,
nome = string.format("%s (#%d) [%dm]", moto.Name, i, dist)
})
end
end
end
table.sort(temp, function(a, b) return a.dist < b.dist end)
for _, item in ipairs(temp) do
MapaMotos[item.nome] = item.cf
table.insert(opcoes, item.nome)
end
if #opcoes == 0 then
table.insert(opcoes, "Nenhuma moto encontrada")
end
return opcoes
end
local DropdownMotos = TeleporteTab:CreateDropdown({
name = "Selecionar Moto",
options = obterListaMotos(),
forgetState = true,
callback = function(opcao)
MotoSelecionada = opcao
end
})
local GrupoMotos = TeleporteTab:CreateGroup()
GrupoMotos:CreateButton({
name = "Teleportar Moto",
callback = function()
if MotoSelecionada and MapaMotos[MotoSelecionada] then
teleportar(MapaMotos[MotoSelecionada])
else
Rayfield:Notify({ title = "Aviso", content = "Selecione uma moto válida primeiro." })
end
end
})
GrupoMotos:CreateButton({
name = "Atualizar Lista",
callback = function()
local novaLista = obterListaMotos()
DropdownMotos:Refresh(novaLista)
MotoSelecionada = novaLista[1]
end
})
-- ==========================================
-- ABA: OFICINA (MODIFICAÇÕES DA MOTO)
-- ==========================================
OficinaTab:CreateSection({ name = "Proteção e Desempenho" })
local MotoConfig = nil
local BackupQueda = nil
local function obterMotoConfig()
if MotoConfig then return MotoConfig end
local motoFolder = ReplicatedStorage:FindFirstChild("Moto")
local configModule = motoFolder and motoFolder:FindFirstChild("Config")
if configModule then
local ok, res = pcall(require, configModule)
if ok and type(res) == "table" then
MotoConfig = res
if res.Queda and not BackupQueda then
BackupQueda = table.clone(res.Queda)
end
end
end
return MotoConfig
end
OficinaTab:CreateToggle({
name = "Anti-Ragdoll (Anti-Queda)",
description = "Impede que você e o garupa caiam da moto ao bater ou empinar demais.",
flag = "AntiRagdollMoto",
value = false,
callback = function(Value)
local cfg = obterMotoConfig()
if not cfg or not cfg.Queda then
Rayfield:Notify({ title = "Erro", content = "Módulo Moto.Config não encontrado." })
return
end
if Value then
cfg.Queda.Ativa = false
cfg.Queda.VelocidadeMinima = 999999
cfg.Queda.PerdaDeVelocidade = 999999
cfg.Queda.TomboGraus = 180
cfg.Queda.TempoNoChao = 0
cfg.Queda.Impulso = 0
cfg.Queda.GarupaCaiJunto = false
cfg.Queda.SemSubirDepois = 0
elseif BackupQueda then
for k, v in pairs(BackupQueda) do
cfg.Queda[k] = v
end
end
end
})
OficinaTab:CreateToggle({
name = "Sem Gasto de Gasolina",
description = "Desativa o consumo de combustível da moto.",
flag = "SemGastoGasolina",
value = false,
callback = function(Value)
local cfg = obterMotoConfig()
if cfg and cfg.Gasolina then
cfg.Gasolina.Ativo = not Value
end
end
})

-- ==========================================
-- FARM MOTO (ROUBO + DESMANCHE)
-- ==========================================
local FarmMotoAtivo = false
local FarmMotoExecutando = false
local FarmMotoParar = false

local function farmMotoAviso(msg)
    Rayfield:Notify({ title = "Farm Moto", content = msg })
end

local function farmMotoPosicaoPrompt(prompt)
    local atual = prompt and prompt.Parent
    while atual and atual ~= workspace do
        local cf = obterPosicaoAlvo(atual)
        if cf then return cf end
        atual = atual.Parent
    end
    return nil
end

local function farmMotoAguardarPrompt(parent, nome, timeout)
    local inicio = os.clock()
    while os.clock() - inicio < (timeout or 8) do
        if FarmMotoParar then return nil end
        local obj = parent and parent:FindFirstChild(nome)
        if obj then
            local prompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
            if prompt then return prompt end
        end
        task.wait(0.15)
    end
    return nil
end

local function farmMotoDisparar(prompt)
    if not prompt or not prompt.Parent then return false end
    if typeof(fireproximityprompt) ~= "function" then
        farmMotoAviso("fireproximityprompt não está disponível neste ambiente.")
        return false
    end
    pcall(function()
        prompt.HoldDuration = 0
        fireproximityprompt(prompt)
    end)
    return true
end

local function farmMotoEncontrarVeiculo(nomeMoto)
    local spawned = workspace:FindFirstChild("SpawnedVehicles")
    if not spawned then return nil end
    local inicio = os.clock()
    while os.clock() - inicio < 12 do
        if FarmMotoParar then return nil end
        local exato = spawned:FindFirstChild(nomeMoto)
        if exato and exato:FindFirstChild("DriveSeat", true) then return exato end
        for _, veiculo in ipairs(spawned:GetChildren()) do
            if veiculo.Name == nomeMoto or veiculo.Name:find(nomeMoto, 1, true) then
                if veiculo:FindFirstChild("DriveSeat", true) then return veiculo end
            end
        end
        task.wait(0.2)
    end
    return nil
end

local function farmMotoEsperarLockpick(timeout)
    local inicio = os.clock()
    local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
    while os.clock() - inicio < (timeout or 35) do
        if FarmMotoParar then return false end
        local gui = playerGui and playerGui:FindFirstChild("Lockpick", true)
        if not gui then
            task.wait(0.7)
            gui = playerGui and playerGui:FindFirstChild("Lockpick", true)
            if not gui then return true end
        end
        task.wait(0.1)
    end
    return false
end

local function farmMotoProcessar(moto, desmanche)
    if FarmMotoParar or not moto or not moto.Parent then return false end
    local driveSeat = moto:FindFirstChild("DriveSeat", true)
    local rouboFolder = driveSeat and driveSeat:FindFirstChild("CrimeRoubo")
    local rouboPrompt = rouboFolder and rouboFolder:FindFirstChildWhichIsA("ProximityPrompt", true)
    if not rouboPrompt then return false end

    -- Vai até a moto e inicia o roubo.
    teleportar(farmMotoPosicaoPrompt(rouboPrompt))
    task.wait(0.35)
    farmMotoDisparar(rouboPrompt)

    -- O Auto Lockpick já existente no painel executa a interface.
    local lockpickConcluida = farmMotoEsperarLockpick(40)
    if FarmMotoParar or not lockpickConcluida then return false end

    -- Aguarda a moto aparecer em SpawnedVehicles e utiliza o prompt de pilotagem.
    local veiculo = farmMotoEncontrarVeiculo(moto.Name)
    if not veiculo then return false end
    local seat = veiculo:FindFirstChild("DriveSeat", true)
    local pilotPrompt = seat and seat:FindFirstChild("ProximityPilotar", true)
    if not pilotPrompt then return false end
    teleportar(farmMotoPosicaoPrompt(pilotPrompt))
    task.wait(0.3)
    farmMotoDisparar(pilotPrompt)
    task.wait(0.6)

    -- Vai ao ponto de desmanche indicado no caminho fornecido.
    local desmancheSeat = desmanche and desmanche:FindFirstChild("DriveSeat", true)
    local promptDesmanche = desmancheSeat and desmancheSeat:FindFirstChild("CrimeDesmanche")
    promptDesmanche = promptDesmanche and promptDesmanche:FindFirstChildWhichIsA("ProximityPrompt", true)
    local promptEtapaFolder = desmancheSeat and desmancheSeat:FindFirstChild("CrimeEtapa")
    local promptEtapa = promptEtapaFolder and promptEtapaFolder:FindFirstChildWhichIsA("ProximityPrompt", true)
    if not promptDesmanche or not promptEtapa then return false end

    teleportar(farmMotoPosicaoPrompt(promptDesmanche))
    task.wait(0.35)
    farmMotoDisparar(promptDesmanche)
    task.wait(0.25)

    -- Executa no máximo seis etapas. Encerra se CrimeEtapa desaparecer
    -- e permanecer ausente durante 1,1 segundo.
    for etapa = 1, 6 do
        if FarmMotoParar then return false end
        local atualSeat = desmanche and desmanche:FindFirstChild("DriveSeat", true)
        local pastaEtapa = atualSeat and atualSeat:FindFirstChild("CrimeEtapa")
        local atualPrompt = pastaEtapa and pastaEtapa:FindFirstChildWhichIsA("ProximityPrompt", true)
        if not pastaEtapa or not atualPrompt then
            local sumiuDesde = os.clock()
            while os.clock() - sumiuDesde < 1.1 do
                if FarmMotoParar then return false end
                local seatCheck = desmanche and desmanche:FindFirstChild("DriveSeat", true)
                if seatCheck and seatCheck:FindFirstChild("CrimeEtapa") then
                    break
                end
                task.wait(0.1)
            end
            local seatCheck = desmanche and desmanche:FindFirstChild("DriveSeat", true)
            if not seatCheck or not seatCheck:FindFirstChild("CrimeEtapa") then
                return true
            end
        else
            farmMotoDisparar(atualPrompt)
            task.wait(0.2)
        end
    end
    return true
end

FarmTab:CreateSection({ name = "Farm de Motos" })
FarmTab:CreateToggle({
    name = "Farm Moto",
    description = "Compra Lockpick, inicia o roubo, utiliza Auto Lockpick e tenta concluir o desmanche das motos disponíveis.",
    flag = "FarmMoto",
    value = false,
    callback = function(Value)
        FarmMotoAtivo = Value
        FarmMotoParar = not Value
        if not Value then return end
        if FarmMotoExecutando then return end

        FarmMotoExecutando = true
        FarmMotoParar = false
        task.spawn(function()
            local autoLockpickAnterior = AutoLockpickAtivo
            AutoLockpickAtivo = true

            local crimes = workspace:FindFirstChild("Crimes")
            local mercado = crimes and crimes:FindFirstChild("MercadoNegro")
            local shopPart = mercado and mercado:FindFirstChild("HumanoidRootPart")
            local shopPromptFolder = shopPart and shopPart:FindFirstChild("CrimeShop")
            local shopPrompt = shopPromptFolder and shopPromptFolder:FindFirstChildWhichIsA("ProximityPrompt", true)
            local motosFolder = workspace:FindFirstChild("MotosDaCidade")
            local desmanche = motosFolder and motosFolder:FindFirstChild("vovo_d19 Moto")

            if not shopPrompt or not motosFolder or not desmanche then
                farmMotoAviso("Não encontrei MercadoNegro, MotosDaCidade ou o ponto vovo_d19 Moto.")
                FarmMotoAtivo = false
                FarmMotoExecutando = false
                AutoLockpickAtivo = autoLockpickAnterior
                return
            end

            -- Compra a Lockpick uma vez antes de iniciar a sequência.
            teleportar(farmMotoPosicaoPrompt(shopPrompt))
            task.wait(0.35)
            farmMotoDisparar(shopPrompt)
            task.wait(0.4)
            local shopEvent = ReplicatedStorage:FindFirstChild("Crimes")
            shopEvent = shopEvent and shopEvent:FindFirstChild("Remotes")
            shopEvent = shopEvent and shopEvent:FindFirstChild("Shop")
            if shopEvent then
                pcall(function()
                    shopEvent:InvokeServer("Buy", "Lockpick", "MercadoNegro")
                end)
            else
                farmMotoAviso("Remote de compra não encontrado.")
            end
            task.wait(0.8)

            while FarmMotoAtivo and not FarmMotoParar do
                local lista = {}
                for _, moto in ipairs(motosFolder:GetChildren()) do
                    if moto ~= desmanche and moto:FindFirstChild("DriveSeat", true) then
                        local ds = moto:FindFirstChild("DriveSeat", true)
                        if ds:FindFirstChild("CrimeRoubo") then
                            table.insert(lista, moto)
                        end
                    end
                end
                if #lista == 0 then break end

                local concluiuAlguma = false
                for _, moto in ipairs(lista) do
                    if not FarmMotoAtivo or FarmMotoParar then break end
                    if moto.Parent == motosFolder then
                        local ok, resultado = pcall(farmMotoProcessar, moto, desmanche)
                        if ok and resultado then concluiuAlguma = true end
                        task.wait(0.5)
                    end
                end
                if not concluiuAlguma then break end
            end

            AutoLockpickAtivo = autoLockpickAnterior
            FarmMotoAtivo = false
            FarmMotoExecutando = false
            FarmMotoParar = false
            farmMotoAviso("Sequência encerrada.")
        end)
    end
})

