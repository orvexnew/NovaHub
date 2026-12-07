--[[
    MENU DE TESTE — Delta (ambiente de teste do seu próprio jogo)
    UI: Rayfield Gen2 (https://sirius.menu/gen2), com fallback para o Rayfield clássico

    Abas: Farm | Visual | Teleporte | Oficina | Mercado
]]

---------------------------------------------------------------------
-- Limpeza de execução anterior (pode rodar o script de novo sem duplicar)
---------------------------------------------------------------------
if getgenv().MenuTeste and getgenv().MenuTeste.Cleanup then
    pcall(getgenv().MenuTeste.Cleanup)
end

local State = { vivo = true, conns = {} }
getgenv().MenuTeste = State

---------------------------------------------------------------------
-- Serviços
---------------------------------------------------------------------
local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local StarterGui        = game:GetService("StarterGui")
local LP = Players.LocalPlayer

---------------------------------------------------------------------
-- Configuração
---------------------------------------------------------------------
local CF_MERCADO   = CFrame.new(1990.77, 46.3094, -1893.45, 0.97456, -3.79781e-08, -0.224126, 2.67682e-08, 1, -5.30543e-08, 0.224126, 4.57051e-08, 0.97456)
local CF_MOTOKA    = CFrame.new(1991.4, 46.2441, -1891.77, -0.204811, -3.87989e-08, 0.978802, -7.65633e-09, 1, 3.80371e-08, -0.978802, 2.96395e-10, -0.204811)
local CF_OFICINA   = CFrame.new(548.243, 23.0624, 513.44, 0.602882, -1.18196e-08, 0.79783, -1.7867e-09, 1, 1.61648e-08, -0.79783, -1.11709e-08, 0.602882)
local CF_DESMANCHE = CFrame.new(2009.74, 56.5176, -121.005, 0.167922, 8.0375e-08, -0.9858, -3.04475e-08, 1, 7.63463e-08, 0.9858, 1.71949e-08, 0.167922)

local PRECO = { Lockpick = 800, Bomba = 3500 }
local ESPERA_BOMBA   = 15   -- segundos até o caixa explodir
local RAIO_DINHEIRO  = 80   -- só coleta dinheiro até essa distância do caixa
local DIST_SEGURA    = 25   -- distância para se afastar enquanto a bomba explode
local PECAS_POR_MOTO = 5

---------------------------------------------------------------------
-- Carregar UI (Gen2, com fallback)
---------------------------------------------------------------------
local Rayfield
do
    local ok = pcall(function()
        Rayfield = loadstring(game:HttpGet("https://sirius.menu/gen2"))()
    end)
    if not ok or not Rayfield then
        Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()
    end
end

-- A Gen2 usa chaves minúsculas (name, callback...) e a clássica usa PascalCase.
-- Mandamos as duas para funcionar em qualquer uma.
local PASCAL = {
    name = "Name", currentvalue = "CurrentValue", callback = "Callback", flag = "Flag",
    icon = "Icon", theme = "Theme", subtitle = "LoadingSubtitle", title = "Title",
    content = "Content", duration = "Duration", text = "Text",
}
local function both(t)
    local o = {}
    for k, v in pairs(t) do
        o[k] = v
        if PASCAL[k] then o[PASCAL[k]] = v end
    end
    return o
end

local function notificar(titulo, texto, dur)
    dur = dur or 4
    local ok = pcall(function()
        Rayfield:Notify(both({ title = titulo, content = texto, duration = dur }))
    end)
    if not ok then
        pcall(function()
            StarterGui:SetCore("SendNotification", { Title = titulo, Text = texto, Duration = dur })
        end)
    end
    print("[" .. titulo .. "] " .. texto)
end

local Window = Rayfield:CreateWindow(both({
    name = "Menu de Teste",
    subtitle = "Delta • ambiente de teste",
    theme = "Default",
    LoadingTitle = "Menu de Teste",
    ConfigurationSaving = { Enabled = false },
}))

local function criarAba(nome, icone)
    local ok, tab = pcall(function()
        return Window:CreateTab(both({ name = nome, icon = icone or 0 }))
    end)
    if ok and tab then return tab end
    return Window:CreateTab(nome, icone or 0)
end

local function criarBotao(tab, nome, cb)
    local ok, b = pcall(function()
        return tab:CreateButton(both({ name = nome, callback = function()
            task.spawn(function()
                local s, e = pcall(cb)
                if not s then notificar("Erro", tostring(e), 6) end
            end)
        end }))
    end)
    if not ok then warn("Botão falhou:", nome, b) end
    return b
end

local function criarToggle(tab, nome, flag, cb)
    local ok, t = pcall(function()
        return tab:CreateToggle(both({ name = nome, currentvalue = false, flag = flag, callback = function(v)
            local s, e = pcall(cb, v)
            if not s then notificar("Erro", tostring(e), 6) end
        end }))
    end)
    if not ok then warn("Toggle falhou:", nome, t) end
    return t
end

local function setToggle(t, valor)
    if t then pcall(function() t:Set(valor) end) end
end

local function criarLabel(tab, texto)
    local ok, l = pcall(function() return tab:CreateLabel(texto) end)
    if ok and l then return l end
    ok, l = pcall(function() return tab:CreateLabel(both({ name = texto, text = texto })) end)
    return ok and l or nil
end

local function setLabel(l, texto)
    if not l then return end
    if not pcall(function() l:Set(texto) end) then
        pcall(function() l:Set(both({ name = texto, text = texto })) end)
    end
end

---------------------------------------------------------------------
-- Utilitários de personagem / posição / prompts
---------------------------------------------------------------------
local function getHRP()
    local c = LP.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function getHum()
    local c = LP.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function teleportar(cf)
    local char, hrp = LP.Character, getHRP()
    if not char or not hrp then return false end
    local hum = getHum()
    -- Se estiver sentado (moto/banco), solta antes, senão o weld segura o personagem
    if hum and hum.SeatPart then
        hum.Sit = false
        task.wait(0.15)
    end
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
    char:PivotTo(cf)
    return true
end

local function posicaoDe(obj)
    if not obj or not obj.Parent then return nil end
    if obj:IsA("ProximityPrompt") then return posicaoDe(obj.Parent) end
    if obj:IsA("Attachment") then return obj.WorldPosition end
    if obj:IsA("BasePart") then return obj.Position end
    if obj:IsA("Model") then
        local ok, piv = pcall(function() return obj:GetPivot() end)
        if ok and piv then return piv.Position end
    end
    local p = obj:FindFirstChildWhichIsA("BasePart", true)
    return p and p.Position or nil
end

-- Teleporta para perto de um objeto (a `dist` studs dele, do lado em que você está)
local function teleportarPerto(obj, dist)
    local alvo, hrp = posicaoDe(obj), getHRP()
    if not alvo or not hrp then return false end
    dist = dist or 3
    local dir = (hrp.Position - alvo) * Vector3.new(1, 0, 1)
    if dir.Magnitude < 0.1 then dir = Vector3.new(0, 0, 1) end
    local destino = alvo + dir.Unit * dist + Vector3.new(0, 2.5, 0)
    return teleportar(CFrame.lookAt(destino, Vector3.new(alvo.X, destino.Y, alvo.Z)))
end

local function dispararPrompt(prompt)
    if not prompt or not prompt:IsA("ProximityPrompt") or not prompt.Parent then return false end
    if typeof(fireproximityprompt) == "function" then
        if pcall(fireproximityprompt, prompt) then return true end
    end
    return pcall(function()
        prompt:InputHoldBegin()
        task.wait(prompt.HoldDuration + 0.05)
        prompt:InputHoldEnd()
    end)
end

---------------------------------------------------------------------
-- Dinheiro / inventário / compras
---------------------------------------------------------------------
local function lerDinheiro()
    local ls = LP:FindFirstChild("leaderstats")
    if not ls then return nil end
    local escolhido
    for _, v in ipairs(ls:GetChildren()) do
        local n = v.Name:lower()
        if n:find("dinheiro") or n:find("money") or n:find("cash") or n:find("grana") or n:find("r%$") then
            escolhido = v
            break
        end
    end
    if not escolhido then
        for _, v in ipairs(ls:GetChildren()) do
            if v:IsA("IntValue") or v:IsA("NumberValue") then escolhido = v break end
        end
    end
    if not escolhido then return nil end
    if escolhido:IsA("StringValue") then
        local s = escolhido.Value:gsub(",%d%d?$", "")  -- remove centavos "R$ 1.234,56"
        return tonumber((s:gsub("[^%d]", "")))
    end
    return tonumber(escolhido.Value)
end

local function acharTool(nome)
    nome = nome:lower()
    for _, recipiente in ipairs({ LP:FindFirstChild("Backpack"), LP.Character }) do
        if recipiente then
            for _, t in ipairs(recipiente:GetChildren()) do
                if t:IsA("Tool") and t.Name:lower():find(nome) then return t end
            end
        end
    end
    return nil
end

local function equipar(nome)
    local t, hum = acharTool(nome), getHum()
    if t and hum and t.Parent ~= LP.Character then
        pcall(function() hum:EquipTool(t) end)
        task.wait(0.2)
    end
    return t ~= nil
end

local comprando = false
-- Retorna: sucesso (bool), motivo ("sem_dinheiro" / "erro" / nil)
local function comprar(item)
    if comprando then
        notificar("Mercado", "Já existe uma compra em andamento.")
        return false, "ocupado"
    end
    local preco = PRECO[item]
    local saldo = lerDinheiro()
    if saldo == nil then
        notificar("Mercado", "Não encontrei o dinheiro no leaderstats.")
        return false, "erro"
    end
    if saldo < preco then
        notificar("Mercado", ("Dinheiro insuficiente para %s: você tem %d, precisa de %d."):format(item, saldo, preco), 6)
        return false, "sem_dinheiro"
    end

    local hrp = getHRP()
    if not hrp then return false, "erro" end
    comprando = true
    local voltar = hrp.CFrame

    teleportar(CF_MERCADO)
    task.wait(0.6)
    local ok, res = pcall(function()
        return ReplicatedStorage.Crimes.Remotes.Shop:InvokeServer("Buy", item, "MercadoNegro")
    end)
    task.wait(0.3)
    teleportar(voltar)
    comprando = false

    if not ok then
        notificar("Mercado", "Erro ao comprar " .. item .. ": " .. tostring(res), 6)
        return false, "erro"
    end
    if res == false then
        notificar("Mercado", "O servidor recusou a compra de " .. item .. ".")
        return false, "erro"
    end
    notificar("Mercado", item .. " comprado(a)!")
    return true
end

---------------------------------------------------------------------
-- Listas (ATMs e motos), ordenadas da mais perto para a mais longe
---------------------------------------------------------------------
local function pastaATMs()
    local c = workspace:FindFirstChild("Crimes")
    return c and c:FindFirstChild("ATMs")
end

local function listarATMs()
    local lista, pasta, hrp = {}, pastaATMs(), getHRP()
    if not pasta then return lista end
    local origem = hrp and hrp.Position or Vector3.zero
    for _, atm in ipairs(pasta:GetChildren()) do
        local crime = atm:FindFirstChild("CrimeATM", true)
        local prompt = crime and crime:FindFirstChildWhichIsA("ProximityPrompt", true)
        local pos = posicaoDe(crime or atm)
        if pos then
            table.insert(lista, {
                nome = atm.Name, obj = atm, ponto = crime or atm, prompt = prompt,
                pos = pos, dist = (pos - origem).Magnitude,
            })
        end
    end
    table.sort(lista, function(a, b) return a.dist < b.dist end)
    return lista
end

local function listarMotos()
    local lista, pasta, hrp = {}, workspace:FindFirstChild("MotosDaCidade"), getHRP()
    if not pasta then return lista end
    local origem = hrp and hrp.Position or Vector3.zero
    for _, moto in ipairs(pasta:GetChildren()) do
        local seat = moto:FindFirstChild("DriveSeat", true)
        local pos = posicaoDe(seat or moto)
        if pos then
            table.insert(lista, {
                nome = moto.Name, obj = moto, ponto = seat or moto,
                pos = pos, dist = (pos - origem).Magnitude,
            })
        end
    end
    table.sort(lista, function(a, b) return a.dist < b.dist end)
    return lista
end

---------------------------------------------------------------------
-- FARM: Clique instantâneo
---------------------------------------------------------------------
local holdOriginal = setmetatable({}, { __mode = "k" })

local function deixarInstantaneo(p)
    if p:IsA("ProximityPrompt") then
        if holdOriginal[p] == nil then holdOriginal[p] = p.HoldDuration end
        p.HoldDuration = 0
    end
end

local function setCliqueInstantaneo(on)
    if State.conns.clique then State.conns.clique:Disconnect() State.conns.clique = nil end
    if on then
        for _, d in ipairs(workspace:GetDescendants()) do deixarInstantaneo(d) end
        State.conns.clique = workspace.DescendantAdded:Connect(deixarInstantaneo)
        notificar("Farm", "Clique instantâneo ativado.")
    else
        for p, original in pairs(holdOriginal) do
            if p and p.Parent then p.HoldDuration = original end
        end
        table.clear(holdOriginal)
        notificar("Farm", "Clique instantâneo desativado.")
    end
end

---------------------------------------------------------------------
-- FARM: Auto Lockpick (seu código, ligado a um toggle)
---------------------------------------------------------------------
local function buscarInterfaceLockpick()
    local playerGui = LP:FindFirstChild("PlayerGui")
    if not playerGui then return nil, nil end
    local frameLockpick = playerGui:FindFirstChild("Lockpick", true)
    if not frameLockpick or not frameLockpick.Parent then return nil, nil end

    local pontaAgulha, botaoDestravar
    for _, obj in ipairs(frameLockpick:GetDescendants()) do
        if obj:IsA("Frame") and obj.Size == UDim2.fromOffset(16, 16) then
            pontaAgulha = obj
        elseif obj:IsA("TextButton") and obj.Text == "DESTRAVAR" then
            botaoDestravar = obj
        end
    end
    return pontaAgulha, botaoDestravar
end

local function setAutoLockpick(on)
    if State.conns.lockpick then State.conns.lockpick:Disconnect() State.conns.lockpick = nil end
    if not on then notificar("Farm", "Auto Lockpick desativado.") return end

    local ultimo = 0
    State.conns.lockpick = RunService.RenderStepped:Connect(function()
        if os.clock() - ultimo < 0.36 then return end
        local ponta, botao = buscarInterfaceLockpick()
        if not ponta or not botao then return end

        local cor = ponta.BackgroundColor3
        if cor.R < 0.99 or cor.G < 0.99 or cor.B < 0.99 then
            ultimo = os.clock()
            if typeof(firesignal) == "function" then
                firesignal(botao.MouseButton1Click)
            else
                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
                task.delay(0.02, function()
                    VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
                end)
            end
        end
    end)
    notificar("Farm", "Auto Lockpick ativado. Abra uma lockpick para testar.")
end

---------------------------------------------------------------------
-- FARM: Auto Caixa (ATM)
---------------------------------------------------------------------
local function coletarDinheiro(centro)
    local pasta = workspace:FindFirstChild("DinheiroNoChao")
    if not pasta then return 0 end
    local coletados = 0
    for _, d in ipairs(pasta:GetChildren()) do
        if not State.autoCaixa then break end
        local prompt = d:FindFirstChildWhichIsA("ProximityPrompt", true)
        local pos = prompt and posicaoDe(prompt)
        if prompt and prompt.Enabled and pos and (not centro or (pos - centro).Magnitude <= RAIO_DINHEIRO) then
            teleportarPerto(prompt, 2)
            task.wait(0.2)
            if dispararPrompt(prompt) then coletados += 1 end
            task.wait(0.25)
        end
    end
    return coletados
end

-- Retorna true (ok), false (tentar de novo depois) ou "parar"
local function cicloCaixa()
    -- 1) Garantir a bomba
    if not acharTool("Bomba") then
        local ok, motivo = comprar("Bomba")
        if not ok then
            return (motivo == "sem_dinheiro") and "parar" or false
        end
        task.wait(0.5)
        if not acharTool("Bomba") then
            notificar("Auto Caixa", "Comprei, mas não achei a ferramenta 'Bomba' na mochila. Tentando mesmo assim.")
        end
    end
    if not State.autoCaixa then return false end

    -- 2) Caixa disponível mais perto
    local alvo
    for _, a in ipairs(listarATMs()) do
        if a.prompt and a.prompt.Enabled then alvo = a break end
    end
    if not alvo then
        notificar("Auto Caixa", "Nenhum caixa disponível agora. Tentando de novo em alguns segundos.")
        return false
    end

    -- 3) Teleportar e colocar a bomba
    teleportarPerto(alvo.ponto, 3)
    task.wait(0.4)
    equipar("Bomba")
    if not dispararPrompt(alvo.prompt) then
        notificar("Auto Caixa", "Falha ao disparar o prompt do " .. alvo.nome .. ".")
        return false
    end
    notificar("Auto Caixa", "Bomba colocada no " .. alvo.nome .. ". Aguardando " .. ESPERA_BOMBA .. "s...")

    -- 4) Afastar e esperar a explosão
    task.wait(0.3)
    teleportarPerto(alvo.ponto, DIST_SEGURA)
    for _ = 1, ESPERA_BOMBA do
        if not State.autoCaixa then return false end
        task.wait(1)
    end
    task.wait(1)

    -- 5) Coletar o dinheiro (duas passadas, caso apareça mais depois)
    local total = coletarDinheiro(alvo.pos)
    task.wait(1)
    total += coletarDinheiro(alvo.pos)
    notificar("Auto Caixa", ("Coletei %d pilha(s) de dinheiro."):format(total))
    return true
end

local toggleCaixa
local function setAutoCaixa(on)
    State.autoCaixa = on
    if not on then notificar("Farm", "Auto Caixa desativado.") return end
    notificar("Farm", "Auto Caixa ativado.")
    task.spawn(function()
        while State.autoCaixa and State.vivo do
            local ok, r = pcall(cicloCaixa)
            if not ok then
                notificar("Auto Caixa", "Erro: " .. tostring(r), 6)
                r = false
            end
            if r == "parar" then
                State.autoCaixa = false
                setToggle(toggleCaixa, false)
                notificar("Auto Caixa", "Interrompido: sem dinheiro para a bomba.", 6)
                break
            end
            task.wait(r and 2 or 5)
        end
    end)
end

---------------------------------------------------------------------
-- FARM: Auto tirar peças + iniciar
---------------------------------------------------------------------
local function promptsDaMoto(moto)
    local seat = moto:FindFirstChild("DriveSeat", true)
    local inicio, etapas = nil, {}
    for _, d in ipairs((seat or moto):GetDescendants()) do
        if d:IsA("ProximityPrompt") and d.Parent then
            if d.Parent.Name == "CrimeDesmanche" then
                inicio = d
            elseif d.Parent.Name == "CrimeEtapa" then
                table.insert(etapas, d)
            end
        end
    end
    return seat, inicio, etapas
end

local function motoDisponivel(moto)
    local _, inicio, etapas = promptsDaMoto(moto)
    if inicio and inicio.Enabled then return true end
    for _, p in ipairs(etapas) do if p.Enabled then return true end end
    return false
end

local function desmancharMoto(moto, flagAtivo)
    local seat, inicio = promptsDaMoto(moto)
    teleportarPerto(seat or moto, 3)
    task.wait(0.4)

    if inicio and inicio.Enabled then
        dispararPrompt(inicio)
        task.wait(1)
    end

    local tiradas = 0
    for _ = 1, 20 do
        if tiradas >= PECAS_POR_MOTO or (flagAtivo and not State[flagAtivo]) or not moto.Parent then break end
        local _, _, etapas = promptsDaMoto(moto)
        local fez = false
        for _, p in ipairs(etapas) do
            if p.Enabled then
                teleportarPerto(p, 2)
                task.wait(0.2)
                if dispararPrompt(p) then
                    tiradas += 1
                    fez = true
                end
                task.wait(0.8)
                if tiradas >= PECAS_POR_MOTO then break end
            end
        end
        if not fez then task.wait(0.6) end
    end
    return tiradas
end

local function desmancharMaisProxima(flagAtivo)
    for _, m in ipairs(listarMotos()) do
        if motoDisponivel(m.obj) then
            notificar("Desmanche", "Desmanchando: " .. m.nome)
            local n = desmancharMoto(m.obj, flagAtivo)
            notificar("Desmanche", ("%s: %d/%d peças tiradas."):format(m.nome, n, PECAS_POR_MOTO))
            return true
        end
    end
    notificar("Desmanche", "Nenhuma moto com desmanche disponível.")
    return false
end

local function setAutoPecas(on)
    State.autoPecas = on
    if not on then notificar("Farm", "Auto tirar peças desativado.") return end
    notificar("Farm", "Auto tirar peças + iniciar ativado.")
    task.spawn(function()
        while State.autoPecas and State.vivo do
            local ok, achou = pcall(desmancharMaisProxima, "autoPecas")
            task.wait((ok and achou) and 1.5 or 5)
        end
    end)
end

---------------------------------------------------------------------
-- VISUAL: ESP
---------------------------------------------------------------------
local pastaESP = Instance.new("Folder")
pastaESP.Name = "MenuTesteESP"
pcall(function() pastaESP.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
if not pastaESP.Parent then pastaESP.Parent = LP:WaitForChild("PlayerGui") end

local ESP = { policia = {}, atm = {}, moto = {} }

local function parteBase(obj)
    if obj:IsA("BasePart") then return obj end
    if obj:IsA("Model") then
        return obj.PrimaryPart or obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChildWhichIsA("BasePart", true)
    end
    return obj:FindFirstChildWhichIsA("BasePart", true)
end

local function criarMarcador(obj, cor, comHighlight)
    local base = parteBase(obj)
    if not base then return nil end

    local bb = Instance.new("BillboardGui")
    bb.AlwaysOnTop = true
    bb.Size = UDim2.fromOffset(200, 40)
    bb.StudsOffset = Vector3.new(0, 3.5, 0)
    bb.Adornee = base
    bb.Parent = pastaESP

    local lbl = Instance.new("TextLabel")
    lbl.BackgroundTransparency = 1
    lbl.Size = UDim2.fromScale(1, 1)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 13
    lbl.TextColor3 = cor
    lbl.TextStrokeTransparency = 0.3
    lbl.Parent = bb

    local hl
    if comHighlight then
        hl = Instance.new("Highlight")
        hl.Adornee = obj
        hl.FillColor = cor
        hl.FillTransparency = 0.6
        hl.OutlineColor = cor
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Parent = pastaESP
    end
    return { bb = bb, lbl = lbl, hl = hl }
end

local function destruirMarcador(m)
    if m.bb then m.bb:Destroy() end
    if m.hl then m.hl:Destroy() end
end

local function limparESP(cat)
    for obj, m in pairs(ESP[cat]) do destruirMarcador(m) ESP[cat][obj] = nil end
end

local function sincronizarESP(cat, alvos)
    local marcadores = ESP[cat]
    for obj, m in pairs(marcadores) do
        if not alvos[obj] or not obj.Parent then
            destruirMarcador(m)
            marcadores[obj] = nil
        end
    end
    local hrp = getHRP()
    for obj, info in pairs(alvos) do
        local m = marcadores[obj]
        if not m then
            m = criarMarcador(obj, info.cor, info.hl)
            marcadores[obj] = m
        end
        if m then
            local pos = posicaoDe(obj)
            local dist = (hrp and pos) and ("  [%dm]"):format((pos - hrp.Position).Magnitude) or ""
            m.lbl.Text = info.texto .. dist
        end
    end
end

local function ehPolicia(plr)
    local t = plr.Team
    if not t then return false end
    local n = t.Name:lower()
    return n == "polícia" or n == "policia" or n:find("^pol") ~= nil
end

task.spawn(function()
    while State.vivo do
        -- Polícia
        if State.espPolicia then
            local alvos = {}
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LP and plr.Character and ehPolicia(plr) then
                    alvos[plr.Character] = { texto = "POLÍCIA • " .. plr.DisplayName, cor = Color3.fromRGB(40, 140, 255), hl = true }
                end
            end
            sincronizarESP("policia", alvos)
        else
            limparESP("policia")
        end

        -- ATMs
        if State.espATM then
            local alvos, pasta = {}, pastaATMs()
            if pasta then
                for _, atm in ipairs(pasta:GetChildren()) do
                    alvos[atm] = { texto = "ATM • " .. atm.Name, cor = Color3.fromRGB(60, 230, 110), hl = true }
                end
            end
            sincronizarESP("atm", alvos)
        else
            limparESP("atm")
        end

        -- Motos
        if State.espMoto then
            local alvos, pasta = {}, workspace:FindFirstChild("MotosDaCidade")
            if pasta then
                for _, moto in ipairs(pasta:GetChildren()) do
                    alvos[moto] = { texto = "MOTO • " .. moto.Name, cor = Color3.fromRGB(255, 190, 40), hl = false }
                end
            end
            sincronizarESP("moto", alvos)
        else
            limparESP("moto")
        end

        task.wait(0.5)
    end
end)

---------------------------------------------------------------------
-- OFICINA: Anti RagDoll (Anti Queda)
---------------------------------------------------------------------
local VALORES_ANTI = {
    Ativa = false, VelocidadeMinima = 999999, PerdaDeVelocidade = 999999, TomboGraus = 180,
    TempoNoChao = 0, Impulso = 0, GarupaCaiJunto = false, SemSubirDepois = 0,
}
local backupQueda

local function obterConfigMoto()
    local ok, cfg = pcall(function()
        local moto = ReplicatedStorage:WaitForChild("Moto", 5)
        return require(moto:WaitForChild("Config", 5))
    end)
    return ok and cfg or nil
end

local function setAntiRagdoll(on)
    local cfg = obterConfigMoto()
    if not cfg or type(cfg.Queda) ~= "table" then
        notificar("Oficina", "Não encontrei ReplicatedStorage.Moto.Config.Queda.")
        return
    end
    if on then
        backupQueda = {}
        for k, v in pairs(VALORES_ANTI) do
            backupQueda[k] = cfg.Queda[k]
            cfg.Queda[k] = v
        end
        notificar("Oficina", "Anti RagDoll ativado (quedas desativadas).")
    elseif backupQueda then
        for k, v in pairs(backupQueda) do cfg.Queda[k] = v end
        backupQueda = nil
        notificar("Oficina", "Anti RagDoll desativado (valores originais restaurados).")
    end
end

---------------------------------------------------------------------
-- INTERFACE
---------------------------------------------------------------------
local AbaFarm      = criarAba("Farm", "tractor")
local AbaVisual    = criarAba("Visual", "eye")
local AbaTeleporte = criarAba("Teleporte", "map-pin")
local AbaOficina   = criarAba("Oficina", "wrench")
local AbaMercado   = criarAba("Mercado", "shopping-cart")

-- Farm
criarToggle(AbaFarm, "Clique instantâneo", "CliqueInstantaneo", setCliqueInstantaneo)
criarToggle(AbaFarm, "Auto Lockpick", "AutoLockpick", setAutoLockpick)
toggleCaixa = criarToggle(AbaFarm, "Auto Caixa (ATM)", "AutoCaixa", setAutoCaixa)
criarLabel(AbaFarm, "Auto Moto — em breve")
criarToggle(AbaFarm, "Auto tirar peças + iniciar", "AutoPecas", setAutoPecas)
criarBotao(AbaFarm, "Desmanchar moto mais próxima (1x)", function() desmancharMaisProxima(nil) end)

-- Visual
criarToggle(AbaVisual, "ESP Polícia", "EspPolicia", function(v) State.espPolicia = v end)
criarToggle(AbaVisual, "ESP Caixa (ATM)", "EspATM", function(v) State.espATM = v end)
criarToggle(AbaVisual, "ESP Moto", "EspMoto", function(v) State.espMoto = v end)

-- Teleporte: locais fixos
criarBotao(AbaTeleporte, "Motoka Loko", function() teleportar(CF_MOTOKA) end)
criarBotao(AbaTeleporte, "Oficina", function() teleportar(CF_OFICINA) end)
criarBotao(AbaTeleporte, "Desmanche", function() teleportar(CF_DESMANCHE) end)

-- Teleporte: listas com seletor (mais perto → mais longe)
local function criarSeletor(tab, titulo, listar)
    local sel = { lista = {}, i = 1 }
    local label = criarLabel(tab, titulo .. ": toque em Atualizar lista")

    local function mostrar(avisar)
        local item = sel.lista[sel.i]
        local texto
        if item then
            texto = ("%s %d/%d: %s (%dm)"):format(titulo, sel.i, #sel.lista, item.nome, item.dist)
        else
            texto = titulo .. ": nenhum encontrado"
        end
        setLabel(label, texto)
        if avisar then notificar(titulo, texto, 3) end
    end

    criarBotao(tab, "Atualizar lista — " .. titulo, function()
        sel.lista = listar()
        sel.i = 1
        mostrar(true)
    end)
    criarBotao(tab, "◀ Anterior — " .. titulo, function()
        if #sel.lista == 0 then return end
        sel.i = (sel.i - 2) % #sel.lista + 1
        mostrar(true)
    end)
    criarBotao(tab, "Próximo ▶ — " .. titulo, function()
        if #sel.lista == 0 then return end
        sel.i = sel.i % #sel.lista + 1
        mostrar(true)
    end)
    criarBotao(tab, "Teleportar — " .. titulo, function()
        local item = sel.lista[sel.i]
        if not item then notificar(titulo, "Atualize a lista primeiro.") return end
        if not item.obj.Parent then notificar(titulo, "Esse item não existe mais. Atualize a lista.") return end
        teleportarPerto(item.ponto, 4)
    end)
end

criarSeletor(AbaTeleporte, "Caixa", listarATMs)
criarSeletor(AbaTeleporte, "Moto", listarMotos)

-- Oficina
criarToggle(AbaOficina, "Anti RagDoll (Anti Queda)", "AntiRagdoll", setAntiRagdoll)

-- Mercado
criarBotao(AbaMercado, "Comprar Lockpick (800)", function() comprar("Lockpick") end)
criarBotao(AbaMercado, "Comprar Bomba (3500)", function() comprar("Bomba") end)
criarBotao(AbaMercado, "Ver meu dinheiro", function()
    local d = lerDinheiro()
    notificar("Mercado", d and ("Você tem " .. d) or "Não encontrei o dinheiro no leaderstats.")
end)

---------------------------------------------------------------------
-- Cleanup (chamado se o script for executado de novo)
---------------------------------------------------------------------
State.Cleanup = function()
    State.vivo = false
    State.autoCaixa = false
    State.autoPecas = false
    for _, c in pairs(State.conns) do pcall(function() c:Disconnect() end) end
    for p, original in pairs(holdOriginal) do
        if p and p.Parent then p.HoldDuration = original end
    end
    if backupQueda then pcall(setAntiRagdoll, false) end
    pcall(function() pastaESP:Destroy() end)
    pcall(function() Rayfield:Destroy() end)
end

notificar("Menu de Teste", "Carregado! Bons testes.", 4)
