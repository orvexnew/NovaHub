local Rayfield = loadstring(game:HttpGet("https://sirius.menu/gen2"))()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer

-- Criação da Janela (sidebarLayout = true organiza categorias e funções em colunas)
local Window = Rayfield:CreateWindow({
    name = "Painel de Testes",
    subtitle = "Delta Executor",
    sidebarLayout = true,
    configuration = {
        autoSave = false,
        autoLoad = false
    }
})

-- ==========================================
-- FUNÇÕES AUXILIARES GERAIS
-- ==========================================
local function ativarPromptSeguro(prompt)
    if not prompt or not prompt:IsA("ProximityPrompt") then return false end
    if not prompt.Enabled then return false end

    prompt.HoldDuration = 0
    if typeof(fireproximityprompt) == "function" then
        fireproximityprompt(prompt)
        return true
    end
    return false
end

local function teleportarPara(cframeDestino)
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if root and cframeDestino then
        root.CFrame = cframeDestino
        return true
    end
    return false
end

local function obterCFrameObjeto(obj)
    if not obj then return nil end
    if obj:IsA("BasePart") then
        return obj.CFrame
    elseif obj:IsA("Model") then
        return obj:GetPivot()
    end
    local part = obj:FindFirstChildWhichIsA("BasePart", true)
    return part and part.CFrame or nil
end

local function comprarItemMercado(nomeItem)
    local crimes = ReplicatedStorage:FindFirstChild("Crimes")
    local remotes = crimes and crimes:FindFirstChild("Remotes")
    local shop = remotes and remotes:FindFirstChild("Shop")

    if shop and shop:IsA("RemoteFunction") then
        local ok, res = pcall(function()
            return shop:InvokeServer("Buy", nomeItem, "MercadoNegro")
        end)
        return ok, res
    end
    return false, "Remote Shop não encontrado"
end

-- ==========================================
-- 1. CATEGORIA: FARM
-- ==========================================
local TabFarm = Window:CreateTab({
    name = "Farm"
})

-- Função 1: Clique Instantâneo (ProximityPrompt)
local CliqueInstantaneoAtivo = false
local PromptConn = nil

TabFarm:CreateToggle({
    name = "Clique instantâneo",
    description = "Remove o tempo de espera para interagir com objetos e prompts.",
    value = false,
    callback = function(estado)
        CliqueInstantaneoAtivo = estado
        if estado then
            for _, obj in ipairs(workspace:GetDescendants()) do
                if obj:IsA("ProximityPrompt") then
                    obj.HoldDuration = 0
                end
            end
            if not PromptConn then
                PromptConn = ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
                    if CliqueInstantaneoAtivo then
                        prompt.HoldDuration = 0
                        if typeof(fireproximityprompt) == "function" then
                            fireproximityprompt(prompt)
                        end
                    end
                end)
            end
        else
            if PromptConn then
                PromptConn:Disconnect()
                PromptConn = nil
            end
        end
    end
})

-- Função 2: Auto Lockpick
local AutoLockpickConn = nil

local function buscarInterfaceLockpick()
    local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
    if not playerGui then return nil, nil end

    local frameLockpick = playerGui:FindFirstChild("Lockpick", true)
    if not frameLockpick or not frameLockpick.Parent then return nil, nil end

    local pontaAgulha = nil
    local botaoDestravar = nil

    for _, obj in ipairs(frameLockpick:GetDescendants()) do
        if obj:IsA("Frame") and obj.Size == UDim2.fromOffset(16, 16) then
            pontaAgulha = obj
        elseif obj:IsA("TextButton") and obj.Text == "DESTRAVAR" then
            botaoDestravar = obj
        end
    end

    return pontaAgulha, botaoDestravar
end

TabFarm:CreateToggle({
    name = "Auto Lockpick",
    description = "Destrava automaticamente quando a agulha entra na zona laranja.",
    value = false,
    callback = function(estado)
        if AutoLockpickConn then
            AutoLockpickConn:Disconnect()
            AutoLockpickConn = nil
        end

        if estado then
            local UltimoDisparo = 0
            AutoLockpickConn = RunService.RenderStepped:Connect(function()
                if os.clock() - UltimoDisparo < 0.36 then return end

                local pontaAgulha, botaoDestravar = buscarInterfaceLockpick()
                if not pontaAgulha or not botaoDestravar then return end

                local cor = pontaAgulha.BackgroundColor3
                if cor.R < 0.99 or cor.G < 0.99 or cor.B < 0.99 then
                    UltimoDisparo = os.clock()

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
        end
    end
})

-- Função 3: Auto Caixa (Atm)
local AutoCaixaAtivo = false

local function possuiBomba()
    local char = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChild("Backpack")

    if char and char:FindFirstChild("Bomba") then
        return true
    end
    if backpack and backpack:FindFirstChild("Bomba") then
        return true
    end
    return false
end

local function garantirBombaObrigatoria()
    if possuiBomba() then
        return true
    end

    comprarItemMercado("Bomba")
    task.wait(0.6)

    return possuiBomba()
end

local function buscarPromptATM(atmModel)
    local crimeATM = atmModel:FindFirstChild("CrimeATM", true)
    if crimeATM then
        local prompt = crimeATM:FindFirstChildWhichIsA("ProximityPrompt")
        if prompt and prompt.Enabled then
            return prompt
        end
    end
    return nil
end

local function obterATMMaisProximoDisponivel()
    local crimes = workspace:FindFirstChild("Crimes")
    local atms = crimes and crimes:FindFirstChild("ATMs")
    if not atms then return nil, nil end

    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local posJogador = root and root.Position or Vector3.zero

    local melhorATM = nil
    local melhorPrompt = nil
    local menorDist = math.huge

    for _, atm in ipairs(atms:GetChildren()) do
        local prompt = buscarPromptATM(atm)
        if prompt then
            local cf = obterCFrameObjeto(atm)
            if cf then
                local dist = (cf.Position - posJogador).Magnitude
                if dist < menorDist then
                    menorDist = dist
                    melhorATM = atm
                    melhorPrompt = prompt
                end
            end
        end
    end

    return melhorATM, melhorPrompt
end

local function coletarTodoDinheiroNoChao()
    local pastaDinheiro = workspace:FindFirstChild("DinheiroNoChao")
    if not pastaDinheiro then return end

    for _, item in ipairs(pastaDinheiro:GetChildren()) do
        if not AutoCaixaAtivo or Window.unloaded then break end

        local objDinheiro = item:FindFirstChild("Dinheiro") or item
        local prompt = objDinheiro:FindFirstChildWhichIsA("ProximityPrompt", true)

        if prompt and prompt.Enabled then
            local cf = obterCFrameObjeto(objDinheiro)
            if cf then
                teleportarPara(cf * CFrame.new(0, 2.5, 0))
                task.wait(0.2)
                ativarPromptSeguro(prompt)
                task.wait(0.25)
            end
        end
    end
end

local ToggleAutoCaixa = TabFarm:CreateToggle({
    name = "Auto Caixa (Atm)",
    description = "Compra bomba (obrigatório), teleporta ao ATM, planta, aguarda 15s e coleta todo o dinheiro.",
    value = false,
    callback = function(estado)
        AutoCaixaAtivo = estado

        if estado then
            task.spawn(function()
                while AutoCaixaAtivo and not Window.unloaded do
                    -- 1. Verifica/compra bomba (obrigatório)
                    if not garantirBombaObrigatoria() then
                        Window:Notify({
                            title = "Auto Caixa Interrompido",
                            content = "Não foi possível obter a Bomba no Mercado Negro.",
                            duration = 4
                        })
                        AutoCaixaAtivo = false
                        ToggleAutoCaixa:Set(false, true)
                        break
                    end

                    if not AutoCaixaAtivo or Window.unloaded then break end

                    -- 2. Localiza e teleporta a um caixa disponível
                    local atm, promptATM = obterATMMaisProximoDisponivel()
                    if atm and promptATM then
                        local cfATM = obterCFrameObjeto(atm)
                        if cfATM then
                            teleportarPara(cfATM * CFrame.new(0, 2, -2.5))
                            task.wait(0.35)

                            -- 3. Coloca a bomba (confirma novamente se tem bomba)
                            if possuiBomba() and promptATM and promptATM.Enabled then
                                ativarPromptSeguro(promptATM)

                                -- 4. Esperar 15 segundos
                                local tempoRestante = 15.5
while tempoRestante > 0 and AutoCaixaAtivo and not Window.unloaded do
task.wait(0.5)
tempoRestante -= 0.5
end
if not AutoCaixaAtivo or Window.unloaded then break end
-- 5. Pegar todo o dinheiro
coletarTodoDinheiroNoChao()
end
end
end
task.wait(1)
end
end)
end
end
})
-- Função 4: Auto Moto - Não implementada
local ToggleAutoMoto = TabFarm:CreateToggle({
name = "Auto Moto",
description = "Em breve (Não implementado).",
value = false,
callback = function() end
})
ToggleAutoMoto:Lock("Em desenvolvimento")
-- Função 5: Auto tirar peças + iniciar
local AutoTirarPecasAtivo = false
local function obterMotoAlvoDesmanche()
local motosFolder = workspace:FindFirstChild("MotosDaCidade")
if not motosFolder then return nil end
local char = LocalPlayer.Character
local root = char and char:FindFirstChild("HumanoidRootPart")
local posJogador = root and root.Position or Vector3.zero
local melhorMoto = nil
local menorDist = 35
for _, moto in ipairs(motosFolder:GetChildren()) do
local driveSeat = moto:FindFirstChild("DriveSeat")
if driveSeat then
local temDesmanche = driveSeat:FindFirstChild("CrimeDesmanche") or driveSeat:FindFirstChild("CrimeEtapa")
if temDesmanche then
local dist = (driveSeat.Position - posJogador).Magnitude
if dist < menorDist then
menorDist = dist
melhorMoto = moto
end
end
end
end
return melhorMoto
end
TabFarm:CreateToggle({
name = "Auto tirar peças + iniciar",
description = "Inicia o desmanche da moto próxima e retira automaticamente as 5 peças.",
value = false,
callback = function(estado)
AutoTirarPecasAtivo = estado
if estado then
task.spawn(function()
while AutoTirarPecasAtivo and not Window.unloaded do
local moto = obterMotoAlvoDesmanche()
local driveSeat = moto and moto:FindFirstChild("DriveSeat")
if driveSeat then
local crimeDesmanche = driveSeat:FindFirstChild("CrimeDesmanche")
local promptIniciar = crimeDesmanche and crimeDesmanche:FindFirstChildWhichIsA("ProximityPrompt")
if promptIniciar and promptIniciar.Enabled then
ativarPromptSeguro(promptIniciar)
task.wait(0.35)
end
local crimeEtapa = driveSeat:FindFirstChild("CrimeEtapa")
if crimeEtapa then
for _, item in ipairs(crimeEtapa:GetDescendants()) do
if not AutoTirarPecasAtivo or Window.unloaded then break end
if item:IsA("ProximityPrompt") and item.Enabled then
ativarPromptSeguro(item)
task.wait(0.25)
end
end
end
end
task.wait(0.3)
end
end)
end
end
})
-- ==========================================
-- 2. CATEGORIA: VISUAL (ESP)
-- ==========================================
local TabVisual = Window:CreateTab({
name = "Visual"
})
local function aplicarESP(alvo, tag, cor, texto)
if not alvo then return end
local highlight = alvo:FindFirstChild(tag .. "_Highlight")
if not highlight then
highlight = Instance.new("Highlight")
highlight.Name = tag .. "_Highlight"
highlight.FillColor = cor
highlight.OutlineColor = Color3.new(1, 1, 1)
highlight.FillTransparency = 0.5
highlight.OutlineTransparency = 0
highlight.Parent = alvo
end
local adornee = alvo:IsA("Model") and (alvo.PrimaryPart or alvo:FindFirstChildWhichIsA("BasePart")) or alvo
if adornee and not alvo:FindFirstChild(tag .. "_Billboard") then
local bb = Instance.new("BillboardGui")
bb.Name = tag .. "_Billboard"
bb.Adornee = adornee
bb.Size = UDim2.new(0, 120, 0, 30)
bb.StudsOffset = Vector3.new(0, 3, 0)
bb.AlwaysOnTop = true
bb.Parent = alvo
local label = Instance.new("TextLabel")
label.Size = UDim2.fromScale(1, 1)
label.BackgroundTransparency = 1
label.Text = texto
label.TextColor3 = cor
label.TextStrokeTransparency = 0.3
label.Font = Enum.Font.GothamBold
label.TextSize = 13
label.Parent = bb
end
end
local function limparESP(container, tag)
for _, desc in ipairs(container:GetDescendants()) do
if desc.Name == tag .. "_Highlight" or desc.Name == tag .. "_Billboard" then
desc:Destroy()
end
end
end
local EspPoliciaAtivo = false
local EspCaixaAtivo = false
local EspMotoAtivo = false
task.spawn(function()
while not Window.unloaded do
if EspPoliciaAtivo then
for _, player in ipairs(Players:GetPlayers()) do
if player ~= LocalPlayer and player.Character then
local isPolicia = player.Team and string.find(string.lower(player.Team.Name), "pol") ~= nil
if isPolicia then
aplicarESP(player.Character, "ESP_Policia", Color3.fromRGB(0, 140, 255), "Polícia: " .. player.Name)
else
limparESP(player.Character, "ESP_Policia")
end
end
end
end
if EspCaixaAtivo then
local crimes = workspace:FindFirstChild("Crimes")
local atms = crimes and crimes:FindFirstChild("ATMs")
if atms then
for _, atm in ipairs(atms:GetChildren()) do
aplicarESP(atm, "ESP_ATM", Color3.fromRGB(0, 220, 100), "Caixa ATM")
end
end
end
if EspMotoAtivo then
local motos = workspace:FindFirstChild("MotosDaCidade")
if motos then
for _, moto in ipairs(motos:GetChildren()) do
aplicarESP(moto, "ESP_Moto", Color3.fromRGB(255, 170, 0), moto.Name)
end
end
end
task.wait(1)
end
end)
TabVisual:CreateToggle({
name = "Esp Polícia",
description = "Destaca jogadores pertencentes ao time da Polícia.",
value = false,
callback = function(estado)
EspPoliciaAtivo = estado
if not estado then
limparESP(workspace, "ESP_Policia")
end
end
})
TabVisual:CreateToggle({
name = "Esp Caixa (Atm)",
description = "Destaca todos os caixas eletrônicos em workspace.Crimes.ATMs.",
value = false,
callback = function(estado)
EspCaixaAtivo = estado
if not estado then
limparESP(workspace, "ESP_ATM")
end
end
})
TabVisual:CreateToggle({
name = "Esp Moto",
description = "Destaca as motos disponíveis em workspace.MotosDaCidade.",
value = false,
callback = function(estado)
EspMotoAtivo = estado
if not estado then
limparESP(workspace, "ESP_Moto")
end
end
})
-- ==========================================
-- 3. CATEGORIA: TELEPORTE
-- ==========================================
local TabTeleporte = Window:CreateTab({
name = "Teleporte"
})
local function teleportarComNotificacao(cframeDestino)
if not teleportarPara(cframeDestino) then
Window:Notify({
title = "Erro no Teleporte",
content = "Personagem ou destino inválido.",
duration = 3
})
end
end
TabTeleporte:CreateSection({ name = "Locais Fixos" })
TabTeleporte:CreateButton({
name = "Motoka Loko",
callback = function()
teleportarComNotificacao(CFrame.new(1991.4, 46.2441, -1891.77, -0.204811, -3.87989e-08, 0.978802, -7.65633e-09, 1, 3.80371e-08, -0.978802, 2.96395e-10, -0.204811))
end
})
TabTeleporte:CreateButton({
name = "Oficina",
callback = function()
teleportarComNotificacao(CFrame.new(548.243, 23.0624, 513.44, 0.602882, -1.18196e-08, 0.79783, -1.7867e-09, 1, 1.61648e-08, -0.79783, -1.11709e-08, 0.602882))
end
})
TabTeleporte:CreateButton({
name = "Desmanche",
callback = function()
teleportarComNotificacao(CFrame.new(2009.74, 56.5176, -121.005, 0.167922, 8.0375e-08, -0.9858, -3.04475e-08, 1, 7.63463e-08, 0.9858, 1.71949e-08, 0.167922))
end
})
-- Teleporte Caixa (Atm)
TabTeleporte:CreateSection({ name = "Teleporte Caixa (Atm)" })
local MapaCaixas = {}
local CaixaSelecionada = nil
local function listarCaixasOrdenadas()
table.clear(MapaCaixas)
local opcoes = {}
local temp = {}
local char = LocalPlayer.Character
local root = char and char:FindFirstChild("HumanoidRootPart")
local posJogador = root and root.Position or Vector3.zero
local crimes = workspace:FindFirstChild("Crimes")
local atms = crimes and crimes:FindFirstChild("ATMs")
if atms then
for i, atm in ipairs(atms:GetChildren()) do
local cf = obterCFrameObjeto(atm)
if cf then
local dist = (cf.Position - posJogador).Magnitude
table.insert(temp, {
rotulo = string.format("%s #%d (%.0fm)", atm.Name, i, dist),
cframe = cf,
distancia = dist
})
end
end
end
table.sort(temp, function(a, b) return a.distancia < b.distancia end)
for _, item in ipairs(temp) do
table.insert(opcoes, item.rotulo)
MapaCaixas[item.rotulo] = item.cframe
end
return opcoes
end
local DropdownCaixas = TabTeleporte:CreateDropdown({
name = "Selecionar Caixa (Atm)",
options = listarCaixasOrdenadas(),
placeholder = "Nenhum caixa encontrado",
callback = function(opcao)
CaixaSelecionada = opcao
end
})
local GrupoBotoesCaixa = TabTeleporte:CreateGroup({ direction = "row" })
GrupoBotoesCaixa:CreateButton({
name = "Teleportar",
callback = function()
if CaixaSelecionada and MapaCaixas[CaixaSelecionada] then
teleportarComNotificacao(MapaCaixas[CaixaSelecionada] * CFrame.new(0, 3, 0))
else
Window:Toast({ title = "Selecione um caixa primeiro" })
end
end
})
GrupoBotoesCaixa:CreateButton({
name = "Atualizar Lista",
callback = function()
local novaLista = listarCaixasOrdenadas()
DropdownCaixas:Refresh(novaLista)
CaixaSelecionada = novaLista[1]
if CaixaSelecionada then
DropdownCaixas:Set(CaixaSelecionada, true)
end
Window:Toast({ title = "Lista de caixas atualizada" })
end
})
-- Teleporte Moto
TabTeleporte:CreateSection({ name = "Teleporte Moto" })
local MapaMotos = {}
local MotoSelecionada = nil
local function listarMotosOrdenadas()
table.clear(MapaMotos)
local opcoes = {}
local temp = {}
local char = LocalPlayer.Character
local root = char and char:FindFirstChild("HumanoidRootPart")
local posJogador = root and root.Position or Vector3.zero
local motos = workspace:FindFirstChild("MotosDaCidade")
if motos then
for i, moto in ipairs(motos:GetChildren()) do
local cf = obterCFrameObjeto(moto)
if cf then
local dist = (cf.Position - posJogador).Magnitude
table.insert(temp, {
rotulo = string.format("%s #%d (%.0fm)", moto.Name, i, dist),
cframe = cf,
distancia = dist
})
end
end
end
table.sort(temp, function(a, b) return a.distancia < b.distancia end)
for _, item in ipairs(temp) do
table.insert(opcoes, item.rotulo)
MapaMotos[item.rotulo] = item.cframe
end
return opcoes
end
local DropdownMotos = TabTeleporte:CreateDropdown({
name = "Selecionar Moto",
options = listarMotosOrdenadas(),
placeholder = "Nenhuma moto encontrada",
callback = function(opcao)
MotoSelecionada = opcao
end
})
local GrupoBotoesMoto = TabTeleporte:CreateGroup({ direction = "row" })
GrupoBotoesMoto:CreateButton({
name = "Teleportar",
callback = function()
if MotoSelecionada and MapaMotos[MotoSelecionada] then
teleportarComNotificacao(MapaMotos[MotoSelecionada] * CFrame.new(0, 4, 0))
else
Window:Toast({ title = "Selecione uma moto primeiro" })
end
end
})
GrupoBotoesMoto:CreateButton({
name = "Atualizar Lista",
callback = function()
local novaLista = listarMotosOrdenadas()
DropdownMotos:Refresh(novaLista)
MotoSelecionada = novaLista[1]
if MotoSelecionada then
DropdownMotos:Set(MotoSelecionada, true)
end
Window:Toast({ title = "Lista de motos atualizada" })
end
})
-- ==========================================
-- 4. CATEGORIA: OFICINA
-- ==========================================
local TabOficina = Window:CreateTab({
name = "Oficina"
})
local ConfigOriginalMoto = nil
TabOficina:CreateToggle({
name = "Anti RagDoll (Anti Queda)",
description = "Impede que o personagem caia da moto em colisões ou curvas.",
value = false,
callback = function(estado)
local sucesso, err = pcall(function()
local Moto = ReplicatedStorage:WaitForChild("Moto", 5)
local Config = require(Moto:WaitForChild("Config", 5))
if estado then
if not ConfigOriginalMoto then
ConfigOriginalMoto = {
Ativa = Config.Queda.Ativa,
VelocidadeMinima = Config.Queda.VelocidadeMinima,
PerdaDeVelocidade = Config.Queda.PerdaDeVelocidade,
TomboGraus = Config.Queda.TomboGraus,
TempoNoChao = Config.Queda.TempoNoChao,
Impulso = Config.Queda.Impulso,
GarupaCaiJunto = Config.Queda.GarupaCaiJunto,
SemSubirDepois = Config.Queda.SemSubirDepois
}
end
Config.Queda.Ativa = false
Config.Queda.VelocidadeMinima = 999999
Config.Queda.PerdaDeVelocidade = 999999
Config.Queda.TomboGraus = 180
Config.Queda.TempoNoChao = 0
Config.Queda.Impulso = 0
Config.Queda.GarupaCaiJunto = false
Config.Queda.SemSubirDepois = 0
Window:Notify({
title = "ANTI-RAG Ativado",
content = "Configuração de quedas desativada.",
duration = 3
})
else
if ConfigOriginalMoto then
for chave, valor in pairs(ConfigOriginalMoto) do
Config.Queda[chave] = valor
end
Window:Notify({
title = "ANTI-RAG Desativado",
content = "Configuração original de quedas restaurada.",
duration = 3
})
end
end
end)
if not sucesso then
warn("Erro ao aplicar Anti-RagDoll:", err)
end
end
})
-- ==========================================
-- 5. CATEGORIA: MERCADO
-- ==========================================
local TabMercado = Window:CreateTab({
name = "Mercado"
})
TabMercado:CreateSection({ name = "Mercado Negro" })
TabMercado:CreateButton({
name = "Comprar Lockpick",
description = "Compra uma Lockpick diretamente no Mercado Negro.",
callback = function()
local ok = comprarItemMercado("Lockpick")
if ok then
Window:Toast({
title = "Compra enviada",
subtitle = "Lockpick (Mercado Negro)"
})
else
Window:Notify({
title = "Erro na Compra",
content = "Não foi possível comprar a Lockpick.",
duration = 3
})
end
end
})
TabMercado:CreateButton({
name = "Comprar Bomba",
description = "Compra uma Bomba diretamente no Mercado Negro.",
callback = function()
local ok = comprarItemMercado("Bomba")
if ok then
Window:Toast({
title = "Compra enviada",
subtitle = "Bomba (Mercado Negro)"
})
else
Window:Notify({
title = "Erro na Compra",
content = "Não foi possível comprar a Bomba.",
duration = 3
})
end
end
})
