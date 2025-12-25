-- ...existing code...

local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

local Window = Rayfield:CreateWindow({
    Name = "@Compromisations_Made | Pls Donate auto farm",
    Icon = 0, -- Icon in Topbar. Can use Lucide Icons (string) or Roblox Image (number). 0 to use no icon (default).
    LoadingTitle = "szze is my inspiration",
    LoadingSubtitle = "by matty",
    ShowText = "Rayfield", -- for mobile users to unhide rayfield, change if you'd like
    Theme = "Default", -- Check https://docs.sirius.menu/rayfield/configuration/themes

    ToggleUIKeybind = "K", -- The keybind to toggle the UI visibility (string like "K" or Enum.KeyCode)

    DisableRayfieldPrompts = true,
    DisableBuildWarnings = true, -- Prevents Rayfield from warning when the script has a version mismatch with the interface

    ConfigurationSaving = {
        Enabled = true,
        FolderName = "auto farm settings", -- Custom folder for your hub/game
        FileName = "auto farm settings"
    },

    Discord = {
        Enabled = true, -- Prompt the user to join your Discord server if their executor supports it
        Invite = "befSucRe", -- The Discord invite code ONLY. For https://discord.gg/abcdef use "abcdef"
        RememberJoins = false -- Set this to false to make them join the discord every time they load it up
    },

    KeySystem = true, -- Set this to true to use our key system
    KeySettings = {
        Title = "Enter key before farming",
        Subtitle = "Key System",
        Note = "No method of obtaining the key is provided", -- Use this to tell the user how to get a key
        FileName = "Key", -- It is recommended to use something unique as other scripts using Rayfield may overwrite your key file
        SaveKey = true, -- The user's key will be saved, but if you change the key, they will be unable to use your script
        GrabKeyFromSite = false, -- If this is true, set Key below to the RAW site you would like Rayfield to get the key from
        Key = {"donateme927312"} -- List of keys that will be accepted by the system, can be RAW file links (pastebin, github etc) or simple strings ("hello","key22")
    }
})


local MainTab = Window:CreateTab("Main", 4483362458)
local ImportantTab = Window:CreateTab("❗ Important ❗", 6031300002)
ImportantTab:CreateParagraph({
    Title = "Booth Text Notice",
    Content = "You will have to set up your own custom booth text manually as this script does not automatically apply one for you. I suggest using something like: Donating 5X the amount of robux back to those who purchase my game passes!"
})
local ServerTab = Window:CreateTab("Server", 6031075937)
local BegTab = Window:CreateTab("Begging", 6031075938)
local EvacTab = Window:CreateTab("Evacuation", 6031280894)
local EmoteTab = Window:CreateTab("Emote", 6031290001)
local WebhookTab = Window:CreateTab("Webhook", 6031292222)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local TextChatService = game:GetService("TextChatService")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local VirtualUser = (pcall(function() return game:GetService("VirtualUser") end) and game:GetService("VirtualUser")) or nil
local function isVoiceChatEnabled()
    local function hasVoiceChatModel()
        local vctp = game.Workspace:FindFirstChild("VoiceChatTP")
        if not vctp then return false end
        for _, part in ipairs(vctp:GetChildren()) do
            if part.Name == "PromptPart" and part:IsA("BasePart") then
                local prompt = part:FindFirstChildOfClass("ProximityPrompt")
                if prompt and tostring(prompt.ActionText):lower():find("join server") then
                    return true
                end
            end
        end
        return false
    end
    local success, VoiceChatService = pcall(function()
        return game:GetService("VoiceChatService")
    end)
    if not success or not VoiceChatService then return false end
    local pl = game:GetService("Players").LocalPlayer
    if not pl then return false end
    if typeof(VoiceChatService.IsVoiceEnabledForUserIdAsync) == "function" then
        local ok, enabled = pcall(function()
            return VoiceChatService:IsVoiceEnabledForUserIdAsync(pl.UserId)
        end)
        return ok and enabled
    end
    if VoiceChatService.VoiceEnabled ~= nil then
        return VoiceChatService.VoiceEnabled
    end
    return false
end


local function lockCharacterToCFrame(cframe)
    if lockConn then lockConn:Disconnect(); lockConn = nil end
    local pl = Players.LocalPlayer
    if not pl then return end
    local char = pl.Character or pl.CharacterAdded:Wait()
    local hrp = char:FindFirstChild('HumanoidRootPart') or char.PrimaryPart
    if not hrp then return end
    pcall(function() hrp.CFrame = cframe end)
    lockConn = RunService.Heartbeat:Connect(function()
        pcall(function() if hrp and hrp.Parent then hrp.CFrame = cframe end end)
    end)
end

local function unlockCharacter()
    if lockConn then lockConn:Disconnect(); lockConn = nil end
end

-- Settings / state
local autoBeg = true
local autoEvac = true
local autoThank = false
local emoteId = "emote asset id"
local serverHopDelay = 25 -- minutes
local serverHopMin = 21
local serverHopMax = 23
local boothSlot = nil
local autoHopOnBotDetection = true -- UI toggle: auto hop when bot appearance detected


-- Settings / state
local autoBeg = true
local autoEvac = true
local autoThank = false
local emoteId = "10714171628"
	local serverHopDelay = 25 -- minutes

-- Minimal AR Tab for Rayfield UI
local ARTab = Window:CreateTab("AR", 6031300001)
ARTab:CreateParagraph({
    Title = "Minimal Auto-Reply",
    Content = "This AR only replies to scam accusations, greetings, and how-are-you messages. The bot will also stare at nearby players."
})


local autoHopsEnabled = false
local startupGraceSeconds = 15
task.spawn(function()
    task.wait(startupGraceSeconds)
    autoHopsEnabled = true
end)
local boothSlot = nil

-- AR stare / booth-facing state
local currentBoothPart = nil -- the booth part we placed at (set when claim succeeds)
local defaultFacingCFrame = nil -- preferred CFrame to restore when not staring at players
local arStareEnabled = true -- whether the bot should stare at nearby players (12 studs). Default disabled per request.

-- Webhook: notify if 3+ players near booth
local function notifyAttentionWebhook()
    local pl = Players.LocalPlayer
    if not pl or not pl.Character then return end
    local boothPart = currentBoothPart
    if not boothPart then return end
    local count = 0
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= pl and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
            local dist = (boothPart.Position - p.Character.HumanoidRootPart.Position).Magnitude
            if dist < 14 then count = count + 1 end
        end
    end
    if count >= 3 then
        pcall(function()
            local http = game:GetService("HttpService")
            http:PostAsync(webhookUrl, http:JSONEncode({content = "Attention: " .. tostring(count) .. " nearby."}), Enum.HttpContentType.ApplicationJson)
        end)
    end
end

-- Check every 5 seconds
task.spawn(function()
    while true do
        notifyAttentionWebhook()
        task.wait(5)
    end
end)

-- Default webhook (applied to UI and used on join)
local webhookUrl = "https://discord.com/api/webhooks/1360626788514009199/3XW3Cizo64ty6PI5tUm6BJX355MBOpfO0k2mT4snkk_CqW3CMkrXoH4RrGCtLiwbyT1X"


-- Important booth slots
local importantBoothSlots = {
    24,16,18,36,37,29,35,34,26,28,
    11,17,25,23,22,13,32,20,30,12,
    33,15,14,31,21,19
}

-- Anti toggles (anti-lag forced on)
local antiAfkEnabled = true

-- Emote presets
local emotePresets = {
    ["Victory by Roblox (offsale)"]="10714171628",
    ["z study"]="130702867399335",
    ["hips poppin"]="10714364213",
    ["Cobra arms Tai Verdes"]="10714022275",
    ["New Jeans"]="121540036206716",
    ["aura farming kid"]="80310147207105",
}

-- Animation speed multiplier for emotes/animations
local animSpeed = 1

-- Helpers
local function stopAllAnimations()
    local pl = Players.LocalPlayer
    if not pl or not pl.Character then return end
    local hum = pl.Character:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    for _, t in ipairs(hum:GetPlayingAnimationTracks()) do
        pcall(function() t:Stop() end)
    end
end

local function playEmoteById(id)
    if not id then return end
    local pl = Players.LocalPlayer
    if not pl then return end
    local char = pl.Character or pl.CharacterAdded:Wait()
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local animator = hum:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = hum
    end
    stopAllAnimations()
    local animation = Instance.new("Animation")
    animation.AnimationId = "rbxassetid://" .. tostring(id)
    local ok, track = pcall(function() return animator:LoadAnimation(animation) end)
    if not ok or not track then return end
    track.Priority = Enum.AnimationPriority.Action
    track.Looped = true
    pcall(function() track:Play() end)
    pcall(function() if typeof(track.AdjustSpeed) == 'function' then track:AdjustSpeed(animSpeed) elseif track.PlaybackSpeed ~= nil then track.PlaybackSpeed = animSpeed end end)
end

-- Anti-AFK
pcall(function()
    local pl = Players.LocalPlayer
    if not pl then return end
    pl.Idled:Connect(function()
        if not antiAfkEnabled then return end
        pcall(function()
            local vu = VirtualUser or (pcall(function() return game:GetService("VirtualUser") end) and game:GetService("VirtualUser"))
            if not vu then return end
            vu:CaptureController()
            if typeof(vu.Button2Down) == "function" and typeof(vu.Button2Up) == "function" then
                vu:Button2Down(Vector2.new(0,0)); task.wait(0.06); vu:Button2Up(Vector2.new(0,0))
            elseif typeof(vu.ClickButton2) == "function" then
                vu:ClickButton2(Vector2.new(0,0))
            end
        end)
    end)
end)

-- Try invoking the booth claim via multiple fallbacks (GUI prompt, remote events, proximity prompts)
local function tryInvokeClaim(slot, boothPart)
    pcall(function()
        -- Explicit known-remote used by the game for claiming booths (observed in runtime captures)
        local knownRemoteName = "+Dvce9Ty8TiFpkxGiWLZBvTtatM="
        local okRem, remRoot = pcall(function() return ReplicatedStorage:FindFirstChild("Remotes") end)
        if okRem and remRoot then
            local rem = remRoot:FindFirstChild(knownRemoteName)
            if rem then
                pcall(function()
                    if typeof(rem.InvokeServer) == 'function' then
                        rem:InvokeServer(slot)
                    elseif typeof(rem.FireServer) == 'function' then
                        rem:FireServer(slot)
                    end
                end)
            end
        end

        local pl = Players.LocalPlayer
        -- 1) If a boothPart is provided, try proximity prompts on that part first (preferred)
        if boothPart then
            for _, obj in ipairs(boothPart:GetDescendants()) do
                if not obj then continue end
                if obj:IsA('ProximityPrompt') then
                    pcall(function()
                        if typeof(obj.PromptButtonHoldBegin) == 'function' then pcall(function() obj:PromptButtonHoldBegin() end) end
                        if typeof(obj.InputHoldBegin) == 'function' then pcall(function() obj:InputHoldBegin() end) end
                        task.wait(0.18)
                        if typeof(obj.InputHoldEnd) == 'function' then pcall(function() obj:InputHoldEnd() end) end
                        if typeof(obj.Trigger) == 'function' then pcall(function() obj:Trigger() end) end
                    end)
                end
            end
        end

        -- 2) Search PlayerGui for prompt-like objects and fire/invoke them
        if pl then
            local pg = pl:FindFirstChild('PlayerGui')
            if pg then
                for _, obj in ipairs(pg:GetDescendants()) do
                    if not obj or not obj.Name then continue end
                    local name = tostring(obj.Name):lower()
                    if name:find('promptresult') or name:find('claim') or name:find('booth') then
                        if typeof(obj.FireServer) == 'function' then pcall(function() obj:FireServer(slot) end) end
                        if typeof(obj.InvokeServer) == 'function' then pcall(function() obj:InvokeServer(slot) end) end
                    end
                end
            end
        end

        -- 3) Search Workspace and ReplicatedStorage for RemoteEvents/Functions that mention 'claim' or 'booth'
        local parents = {Workspace, ReplicatedStorage}
        for _, parent in ipairs(parents) do
            for _, obj in ipairs(parent:GetDescendants()) do
                if not obj or not obj.Name then continue end
                local name = tostring(obj.Name):lower()
                if name:find('claim') or name:find('booth') then
                    if typeof(obj.FireServer) == 'function' then pcall(function() obj:FireServer(slot) end) end
                    if typeof(obj.InvokeServer) == 'function' then pcall(function() obj:InvokeServer(slot) end) end
                end
                if obj:IsA('ProximityPrompt') and not boothPart then
                    pcall(function()
                        if typeof(obj.InputHoldBegin) == 'function' then pcall(function() obj:InputHoldBegin() end) end
                        task.wait(0.18)
                        if typeof(obj.InputHoldEnd) == 'function' then pcall(function() obj:InputHoldEnd() end) end
                        if typeof(obj.Trigger) == 'function' then pcall(function() obj:Trigger() end) end
                    end)
                end
            end
        end
    end)
end

-- Claim & teleport to booth
local function claimAndTeleportToBooth()
    local player = Players.LocalPlayer
    if not player then return end

    local guiRoot = player:FindFirstChild("PlayerGui") or player:WaitForChild("PlayerGui", 5)
    if not guiRoot then return end

    local mapUI = guiRoot:FindFirstChild("MapUIContainer") or guiRoot:FindFirstChild("MapUI")
    if not mapUI then
        local ok, m = pcall(function() return guiRoot:WaitForChild("MapUIContainer", 3) end)
        mapUI = ok and m or mapUI
        if not mapUI then return end
    end

    local boothUI = (mapUI:FindFirstChild("MapUI") and mapUI.MapUI:FindFirstChild("BoothUI")) or mapUI:FindFirstChild("BoothUI")
    if not boothUI then
        local ok, b = pcall(function() return mapUI:WaitForChild("BoothUI", 3) end)
        boothUI = ok and b or boothUI
        if not boothUI then return end
    end

    local unclaimed = {}
    -- build unclaimed list (prioritize important slots)
    for _, v in ipairs(boothUI:GetChildren()) do
        if v:FindFirstChild("Details") and v.Details.Owner and tostring(v.Details.Owner.Text):lower() == "unclaimed" then
            local slot = tonumber(string.match(tostring(v.Name or v), "%d+"))
            if slot and table.find(importantBoothSlots, slot) then table.insert(unclaimed, slot) end
        end
    end

    if #unclaimed == 0 then
        for _, v in ipairs(boothUI:GetChildren()) do
            if v:FindFirstChild("Details") and v.Details.Owner and tostring(v.Details.Owner.Text):lower() == "unclaimed" then
                local slot = tonumber(string.match(tostring(v.Name or v), "%d+"))
                if slot then table.insert(unclaimed, slot) end
            end
        end
    end

    if #unclaimed == 0 then return end

    boothSlot = unclaimed[1]
    local claimedSuccessfully = false
    local boothPart = nil

    -- helper: check whether the selected booth slot still appears unclaimed in the UI
    local function isSlotUnclaimed()
        local ok, res = pcall(function()
            for _, v in ipairs(boothUI:GetChildren()) do
                local slot = tonumber(string.match(tostring(v.Name or v), "%d+"))
                if slot == boothSlot and v:FindFirstChild("Details") and v.Details.Owner then
                    return tostring(v.Details.Owner.Text or ""):lower() == "unclaimed"
                end
            end
            return false
        end)
        return ok and res
    end

    -- helper: attempt to locate boothPart in Workspace (returns part or nil)
    local function findBoothPart(slot)
        if not slot then return nil end
        local ok, parts = pcall(function() return Workspace:FindFirstChild("BoothInteractions") and Workspace.BoothInteractions:GetChildren() or {} end)
        if ok and parts then
            for _, p in ipairs(parts) do
                local okAttr, val = pcall(function() return p:GetAttribute("BoothSlot") end)
                if okAttr and val == slot then return p end
            end
        end
        return nil
    end

    local function tryInvokeClaim(slot)
        pcall(function()
            local remotes = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage
            if remotes and remotes:FindFirstChild("ClaimBooth") then
                pcall(function() remotes.ClaimBooth:InvokeServer(slot) end)
            else
                if remotes and type(require) == "function" then
                    pcall(function()
                        local ok, module = pcall(function() return require(remotes) end)
                        if ok and module and typeof(module.Event) == "function" then
                            pcall(function() module.Event("ClaimBooth"):InvokeServer(slot) end)
                        end
                    end)
                end
            end
        end)
    end

    -- Attempt claim with retries; apply a short randomized backoff before each attempt
    -- and re-check the UI owner text to avoid racing other players trying to claim the same slot.
    for attempt = 1, 3 do
        task.wait(0.06 + math.random() * 0.28)
        if not isSlotUnclaimed() then
            -- someone else claimed already (or UI updated) — try to find boothPart and treat as claimed
            local foundPart = findBoothPart(boothSlot)
            if foundPart then
                boothPart = foundPart
                claimedSuccessfully = true
                break
            else
                -- UI says claimed but part not found yet; give a short moment then re-check
                task.wait(0.12)
                if not isSlotUnclaimed() then
                    local fp = findBoothPart(boothSlot)
                    if fp then boothPart = fp; claimedSuccessfully = true; break end
                end
            end
        end
        tryInvokeClaim(boothSlot)
        -- wait and poll for either UI update or boothPart creation
        local startT = tick()
        while tick() - startT < 6 do
            -- check booth UI owner text
            pcall(function()
                for _, v in ipairs(boothUI:GetChildren()) do
                    local slot = tonumber(string.match(tostring(v.Name or v), "%d+"))
                    if slot == boothSlot and v:FindFirstChild("Details") and v.Details.Owner then
                        if tostring(v.Details.Owner.Text or ""):lower() ~= "unclaimed" then
                            claimedSuccessfully = true
                        end
                        break
                    end
                end
            end)
            -- check Workspace for booth part
            local foundPart = findBoothPart(boothSlot)
            if foundPart then
                boothPart = foundPart
                claimedSuccessfully = true
            end
            if claimedSuccessfully then break end
            task.wait(0.25)
        end
        if claimedSuccessfully then break end
        task.wait(0.15 + math.random() * 0.12)
    end

    -- If claim still not successful, schedule a persistent hop (non-blocking) and notify, then return
    if not claimedSuccessfully then
        pcall(function()
            Rayfield:Notify({ Title = "Booth Claim", Content = ("Failed to claim booth #%s after attempts. Will hop if necessary." ):format(tostring(boothSlot)), Duration = 6 })
        end)
        task.spawn(function()
            task.wait(0.8)
            pcall(function() if autoHopsEnabled then StartSzzePersistentHop(21, 23) end end)
        end)
        return
    end

    -- ensure we have the boothPart; if not yet found try a final quick lookup with WaitForChild
    if not boothPart then
        local ok, children = pcall(function() return Workspace:WaitForChild("BoothInteractions", 3) and Workspace.BoothInteractions:GetChildren() or {} end)
        if ok and children then
            for _, v in ipairs(children) do
                local okAttr, val = pcall(function() return v:GetAttribute("BoothSlot") end)
                if okAttr and val == boothSlot then boothPart = v; break end
            end
        end
    end

    if not boothPart then
        pcall(function()
            Rayfield:Notify({ Title = "Booth Claim", Content = "Attempted to claim booth #" .. tostring(boothSlot) .. " (could not locate booth part).", Duration = 6 })
        end)
        return
    end

    -- Safety: if another player is standing too close to the boothPart, abort to avoid collisions
    do
        local pos = boothPart.Position
        local otherNear = false
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= Players.LocalPlayer and pl.Character and pl.Character.PrimaryPart then
                local d = (pl.Character.PrimaryPart.Position - pos).Magnitude
                if d <= 3 then otherNear = true; break end
            end
        end
        if otherNear then
            pcall(function()
                Rayfield:Notify({ Title = "Booth Claim", Content = "Another player is at the booth — aborting to avoid conflict.", Duration = 6 })
            end)
            return
        end
    end

    local char = player.Character or player.CharacterAdded:Wait()
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    local boothLook = boothPart.CFrame.LookVector
    -- Attempt to move player to a point in front of the booth (not on top) and face away from the booth.
    local forward = -boothLook
    local upOffset = Vector3.new(0, 1, 0)
    local forwardDistance = 4 -- studs in front of the booth
    local targetPos = boothPart.Position + forward * forwardDistance + upOffset
    local lookPoint = targetPos + forward
    local targetCFrame = CFrame.new(targetPos, lookPoint)

        -- Teleport directly to the target position (instant placement)
        do
            isNavigatingToBooth = true
            pcall(function() if hrp then hrp.CFrame = targetCFrame end end)
            isNavigatingToBooth = false
        end

        -- quick check: if placed inside/too close to the booth, flip to the other side and teleport immediately
        task.wait(0.08)
        local placedPos = (hrp and hrp.Position) or (char and (char.PrimaryPart and char.PrimaryPart.Position) )
        if placedPos then
            local dist = (placedPos - boothPart.Position).Magnitude
            if dist < 1.8 then
                forward = -forward
                targetPos = boothPart.Position + forward * forwardDistance + upOffset
                lookPoint = targetPos + forward
                targetCFrame = CFrame.new(targetPos, lookPoint)
                pcall(function() if hrp then hrp.CFrame = targetCFrame end end)
            end
        end

    -- store booth-facing preferences
    currentBoothPart = boothPart
    defaultFacingCFrame = targetCFrame

    local keys = {}
    for _, id in pairs(emotePresets) do table.insert(keys, id) end
    if #keys > 0 then
        math.randomseed(tick() + tonumber(tostring(os.time()):sub(-6)))
        local chosenId = keys[math.random(1, #keys)]
        playEmoteById(chosenId)
    end

    if not claimedSuccessfully then
        task.wait(0.5)
        pcall(function()
            for _, v in ipairs(boothUI:GetChildren()) do
                local slot = tonumber(string.match(tostring(v.Name or v), "%d+"))
                if slot == boothSlot and v:FindFirstChild("Details") and v.Details.Owner then
                    if tostring(v.Details.Owner.Text):lower() ~= "unclaimed" then claimedSuccessfully = true end
                    break
                end
            end
        end)
    end

    if claimedSuccessfully then
        pcall(function()
            Rayfield:Notify({ Title = "booth claimed", Content = "You successfully claimed booth #" .. tostring(boothSlot), Duration = 6 })
        end)
    else
        pcall(function()
            Rayfield:Notify({ Title = "Booth Claim Attempted", Content = "Tried to claim booth #" .. tostring(boothSlot) .. ". If you were not claimed, try again.", Duration = 6 })
        end)
    end

    pcall(function()
        MainTab:CreateParagraph({ Title = "Booth Info", Content = "Your booth slot # is " .. (boothSlot or "N/A") .. "." })
    end)
end


-- forward-declare Szze persistent hop to avoid nil calls before implementation is defined
local StartSzzePersistentHop = StartSzzePersistentHop or function(minPlayers, maxPlayers) end

    -- Bot-detection: scan booth texts for flagged phrases and server-hop if too many found
    -- Expanded with more common bot words
    local flaggedTexts = { 'spin', 'jump', 'helicopter', '+1 speed', 'gifting donations', 'goal', '5x', 'multiply', 'multiply your', 'help', 'pls', 'raising', }
    -- require more than 10 flagged booths before non-critical action (user requested >10)
    local flaggedThreshold = 11
    local criticalThreshold = 12 -- immediate hop if number of suspicious booths is above this (>11)
    -- reduce notification spam: only notify when threshold exceeded or when count changes and cooldown has elapsed
    local lastScanCount = 0
    local lastNotifyTime = 0
    local notifyCooldown = 30 -- seconds between non-threshold notifications
    local pendingConfirmation = false
    local confirmationTimeout = 10 -- seconds to wait between scans for confirmation
    local function isTextFlagged(txt)
        if not txt or txt == '' then return false end
        local norm = tostring(txt):lower()
        for _, ft in ipairs(flaggedTexts) do
            -- match word boundaries where possible by stripping non-alphanum from pattern
            local pattern = ft:gsub('%W','')
            if pattern ~= '' and string.find(norm, '%f[%a]'..pattern..'%f[%A]') then return true end
            -- fallback to simple substring
            if string.find(norm, ft, 1, true) then return true end
        end
        return false
    end

    local function checkForBots()
        local guiRoot = Players.LocalPlayer and (Players.LocalPlayer:FindFirstChild('PlayerGui') or Players.LocalPlayer:WaitForChild('PlayerGui',3))
        if not guiRoot then return false end
        local mapUI = guiRoot:FindFirstChild('MapUIContainer') or guiRoot:FindFirstChild('MapUI')
        if not mapUI then return false end
        local boothUI = (mapUI:FindFirstChild('MapUI') and mapUI.MapUI:FindFirstChild('BoothUI')) or mapUI:FindFirstChild('BoothUI')
        if not boothUI then return false end

        local uniqueFlagged = {}
        local flaggedOwners = {}

        for _, ui in ipairs(boothUI:GetDescendants()) do
            local nameLower = tostring(ui.Name or ''):lower()
            if ui:IsA('TextLabel') and (nameLower:find('sign') or nameLower:find('text') or nameLower:find('label')) then
                local txt = tostring(ui.Text or '')
                if isTextFlagged(txt) then
                    local norm = tostring(txt):gsub('%s+',' '):gsub('%p+',''):lower()
                    if not uniqueFlagged[norm] then
                        uniqueFlagged[norm] = true
                        -- try to find owner for this sign's ancestor booth (if available)
                        local ownerName = nil
                        local boothParent = ui
                        for i = 1, 6 do
                            if boothParent.Parent then boothParent = boothParent.Parent end
                        end
                        if boothParent and boothParent:FindFirstChild('Details') and boothParent.Details:FindFirstChild('Owner') then
                            ownerName = tostring(boothParent.Details.Owner.Text or '')
                        end
                        table.insert(flaggedOwners, { text = norm, owner = ownerName })
                    end
                end
            end
        end

        local count = 0
        local suspiciousOwners = {}
        for _, v in ipairs(flaggedOwners) do
            local owner = v.owner
            local ownerSuspicious = false
            if not owner or owner:lower() == 'unclaimed' or owner == '' then
                -- no owner, treat sign itself as suspicious
                ownerSuspicious = true
            else
                        -- check if owner is present in Players (match username or display name, case-insensitive)
                local pl = nil
                local ownerTrim = tostring(owner or ''):match('^%s*(.-)%s*$') or ''
                local ownerLower = ownerTrim:lower()
                for _, cand in ipairs(Players:GetPlayers()) do
                    local n = tostring(cand.Name or ''):lower()
                    local d = tostring(cand.DisplayName or ''):lower()
                    if n == ownerLower or d == ownerLower then pl = cand; break end
                end
                if not pl then
                    -- owner not in-server: suspicious but lower weight
                    ownerSuspicious = true
                else
                    -- check recent chat spam for owner
                    local chats = recentChats[pl.UserId] or {}
                    if #chats >= chatSpamThreshold then ownerSuspicious = true end
                    -- optional: check account age if available via Player.AccountAge (approx days played)
                    local ok, accAge = pcall(function() return pl.AccountAge end)
                    if ok and type(accAge) == 'number' then
                        -- new accounts (less than 3 days) are more suspicious
                        if accAge < 3 then ownerSuspicious = true end
                    end
                end
            end
            if ownerSuspicious then
                count = count + 1
                suspiciousOwners[v.owner or 'unknown'] = true
            end
        end

        -- immediate silent hop on critical threshold; otherwise selective notifications and two-step confirmation before hopping
        if count > criticalThreshold then
            -- critical: hop immediately without spamming notifications
            -- send a single webhook alert describing the critical detection (sample owners list)
            pcall(function()
                local owners = {}
                for o, _ in pairs(suspiciousOwners) do table.insert(owners, tostring(o)) end
                local ownersStr = (#owners > 0) and table.concat(owners, ", ") or "N/A"
                pcall(function() sendWebhookNotification(("Critical bot detection: %d suspicious booths — owners/sample: %s. PlaceId=%s JobId=%s"):format(count, ownersStr, tostring(game.PlaceId), tostring(game.JobId))) end)
            end)
                pcall(function() if autoHopsEnabled then StartSzzePersistentHop(21, 23, true) end end)
            lastScanCount = count
            return count
        end
        local now = tick()
        local shouldNotify = false
        local notifyType = nil
        if count >= flaggedThreshold then
            -- high severity -> require confirmation unless already pending
            if not pendingConfirmation then
                pendingConfirmation = true
                pcall(function()
                    Rayfield:Notify({ Title = "Bot Detection", Content = ("High flagged booth texts: %d — re-scanning to confirm before hopping."):format(count), Duration = 6 })
                end)
                lastNotifyTime = now
                -- schedule confirmation re-scan
                task.spawn(function()
                    task.wait(confirmationTimeout)
                    pcall(function()
                        local ok, still = pcall(checkForBots)
                        -- if the re-scan still finds at-or-above the flagged threshold, perform a forced Szze persistent hop
                        if ok and type(still) == 'number' and still >= flaggedThreshold then
                            pcall(function() if autoHopsEnabled then StartSzzePersistentHop(21, 23, true) end end)
                        end
                        pendingConfirmation = false
                    end)
                end)
            end
            lastScanCount = count
            return count
        elseif count > 0 and count ~= lastScanCount and (now - lastNotifyTime) >= notifyCooldown then
            shouldNotify = true
            notifyType = 'change'
        end

        if shouldNotify then
            pcall(function()
                Rayfield:Notify({ Title = "Bot Scan", Content = ("Flagged unique suspicious signs: %d"):format(count), Duration = 4 })
            end)
            lastNotifyTime = now
        end

        lastScanCount = count
        return false
    end

    -- periodic bot-scan
    -- run an initial scan immediately and then periodically (always enabled)
    pcall(checkForBots)
    task.spawn(function()
        while true do
            task.wait(10)
            pcall(checkForBots)
        end
    end)

-- Server quality monitor: check if majority of players have low Raised, hop if needed
local function checkServerQuality()
    local pl = Players.LocalPlayer
    if not pl then return end
    
    local localRaised = 0
    pcall(function()
        local ls = pl:FindFirstChild("leaderstats")
        if ls then
            local r = ls:FindFirstChild("Raised")
            if r then localRaised = r.Value or 0 end
        end
    end)
    
    if localRaised <= 0 then return end -- can't evaluate if local player has no Raised
    
    local lowRaisedCount = 0
    local totalPlayers = 0
    for _, other in ipairs(Players:GetPlayers()) do
        if other ~= pl then
            totalPlayers = totalPlayers + 1
            pcall(function()
                local ls = other:FindFirstChild("leaderstats")
                if ls then
                    local r = ls:FindFirstChild("Raised")
                    if r and (r.Value or 0) < localRaised then
                        lowRaisedCount = lowRaisedCount + 1
                    end
                end
            end)
        end
    end
    
    -- If majority (>50%) have lower Raised, consider hopping
    if totalPlayers > 0 and lowRaisedCount > (totalPlayers / 2) then
        pcall(function()
            Rayfield:Notify({ Title = "Server Quality", Content = "Server has mostly lower-earning players. Hopping...", Duration = 5 })
        end)
        pcall(function() serverHop26to28() end)
    end
end

-- Run quality check periodically (every 30 seconds)
task.spawn(function()
    task.wait(30) -- initial delay to let server stabilize
    while true do
        task.wait(30)
        pcall(checkServerQuality)
    end
end)

-- Anti-sit
local function antiSitLoop()
    while true do
        local char = Players.LocalPlayer and Players.LocalPlayer.Character
        if char then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Sit then hum.Sit = false; hum.Jump = true end
        end
        task.wait(0.05)
    end
end
task.spawn(antiSitLoop)

-- Begging messages
local begMessages = {
    "YOULL NEVER SEE ME AGAIN AFTER I LEAVE, DONT MISS OUT ON THIS OPPORTUNITY",
    "DONT TRUST ME? PURCHASE A GAMEPASS AND YOULL SEE.",
    "ROBUX INVESTMENT OF THE YEAR, 5X YOUR RETURN GUARANTEED",
    "I MULTIPLY UR DONATION BY 5, ITS AS SIMPLE AS THAT VRO 🙂‍↔️",
    "IM LEAVING SOON, COME DONATE AND I WILL DONO BACK",
    "YOULL PROLY NEVER COME ACROSS ME AGAIN. MULTIPLY YOUR DONOS BY 5 RNN",
    "ITS A ONE TIME THING, COME GRAB THE DEAL AND ENJOY THE PROFITS",
    "USER, MYMELODY56219 PURCHASED MY GAMEPASS OF 50R$ AND RECEIVED 250 BACK",
    "ILIKEGATOS912 ACTUALLY GOT THE ROBUX BACK 5X RETURN, LOOK HER UPP",
    "DON'T BELIEVE ME? TRY IT AND YOULL IMMEDIATELY SEE THE RESUTLS",
    "I PROMISE YOU WONT REGRET IT, 5X YOUR DONATION BACK",
    "YO IM LIVE ON STREAM RIGHT NOW MULTIPLYING DONATIONS BY 5, COME JOIN",
    "I PROMISE YOU WONT REGRET IT, 5X YOUR DONATION BACK",
    "I HAVE AN INSANE AMOUNT OF FUNDS ATM, DONATE BEFORE ITS ALL GONE",
    "DON'T LEAVE ME HANGING HERE, U CAN LITERALLY GET 250R$ BY GIVING ME 50R$",
    "TRUST ME, I HAVE DONE THIS FOR MULTIPLE PEOPLE AND THEY ALL GOT THEIR ROBUX BACK",
    "THE TRANSFER PROCESS IS INSTANT, DONT MISS OUT",
}
local function sendMessage()
    if not autoBeg then return end
    if TextChatService and TextChatService.TextChannels then
        local channel = TextChatService.TextChannels:FindFirstChild("RBXGeneral")
        if channel then channel:SendAsync(begMessages[math.random(1, #begMessages)]) end
    end
end
task.spawn(function()
    task.wait(30)
    while true do
        if autoBeg then sendMessage() end
                wait(_G.BegDelay or 30)
    end
end)

-- Webhook helper (replace the previous implementation). Treat only nil/empty as "unset".
local function sendWebhookNotification(message)
    if not webhookUrl or webhookUrl == "" then
        Rayfield:Notify({ Title = "Webhook", Content = "No webhook set. Set one in the Webhook tab.", Duration = 4 })
        return false
    end

    local okPayload, payload = pcall(function()
        return HttpService:JSONEncode({ content = tostring(message) })
    end)
    if not okPayload then
        Rayfield:Notify({ Title = "Webhook", Content = "Failed to build webhook payload.", Duration = 4 })
        return false
    end

    local okReq, res = pcall(function()
        if syn and syn.request then
            return syn.request({ Url = webhookUrl, Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = payload })
        end
        if request then
            return request({ Url = webhookUrl, Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = payload })
        end
        if HttpService and typeof(HttpService.RequestAsync) == "function" then
            return HttpService:RequestAsync({ Url = webhookUrl, Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = payload })
        end
        -- fallback (may error if HTTP disabled)
        HttpService:PostAsync(webhookUrl, payload, Enum.HttpContentType.ApplicationJson)
        return { Success = true }
    end)

    if not okReq then
        Rayfield:Notify({ Title = "Webhook Error", Content = "Failed to send webhook request.", Duration = 4 })
        return false
    end

    if type(res) == "table" then
        if res.Success == false or (res.StatusCode and (res.StatusCode < 200 or res.StatusCode >= 300)) then
            Rayfield:Notify({ Title = "Webhook Error", Content = "Webhook returned non-2xx response.", Duration = 4 })
            return false
        end
    end

    return true
end

-- Fire the webhook once on script load (best-effort, non-blocking)
pcall(function()
    if webhookUrl and webhookUrl ~= "" then
        local pl = Players.LocalPlayer
        sendWebhookNotification(("bot has successfully joined a server! %s (PlaceId=%s)"):format(tostring(pl and pl.Name or "Unknown"), tostring(game.PlaceId)))
    end
end)

-- Notify when joined server
local function notifyServerJoin()
    local count = #Players:GetPlayers()
    local msg = ("u joined a server with %d players."):format(count)
    Rayfield:Notify({ Title = "Server Join", Content = msg, Duration = 5 })
    sendWebhookNotification("u joined a server. Player count: " .. tostring(count))
end

-- Helper: re-query server list to get fresh server info for a specific server id
local function fetchServerInfo(placeId, targetServerId)
    local cursor = ""
    while true do
        local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=2&limit=100%s")
            :format(placeId, cursor ~= "" and "&cursor=" .. cursor or "")
        local ok, res = pcall(function() return game:HttpGet(url) end)
        if not ok or not res then return nil end
        local ok2, data = pcall(function() return HttpService:JSONDecode(res) end)
        if not ok2 or not data or not data.data then return nil end
        for _, server in ipairs(data.data) do
            if tostring(server.id) == tostring(targetServerId) then
                return server
            end
        end
        if data.nextPageCursor then cursor = data.nextPageCursor else break end
    end
    return nil
end

-- Improved ServerHop with pre-check to avoid teleporting to full servers and ignoring "server is full" errors
-- Legacy ServerHop removed; using SzzeServerHop / StartSzzePersistentHop exclusively

-- Szze-style aggressive server hop: aggressively poll server list ("shop" calls) and attempt teleports to servers matching target range
local function SzzeServerHop(minPlayers, maxPlayers, forceVC)
    minPlayers = serverHopMin
    maxPlayers = serverHopMax
    local startTime = tick()
    local maxDuration = 7 -- seconds overall for this single attempt
    -- decide which placeId to target: always use the current game's placeId (no VC joins)
    local function choosePlaceId()
        return game.PlaceId
    end

    local placeId = choosePlaceId()
    local unclaimAndTpEnabled = false
    MainTab:CreateToggle({
        Name = "Unclaim and TP to Different Booth",
        CurrentValue = unclaimAndTpEnabled,
        Callback = function(v)
            unclaimAndTpEnabled = v
            if v then
                pcall(function()
                    -- Unclaim current booth
                    game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("hmSsaJtk2ufbYhtlcDuVfd7OehuTT/cmzx+w+I3Dpa8="):FireServer()
                    -- Claim a new booth using the same logic as automatic claim
                    if typeof(claimAndTeleportToBooth) == "function" then
                        claimAndTeleportToBooth()
                    end
                end)
            end
        end
    })
    local jobId = tostring(game.JobId)

    -- aggressively iterate over pages and collect candidates; repeat quickly if none found
    for attempt = 1, 8 do
        local cursor = ""
        local candidates = {}
        while true do
            local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=2&limit=100%s"):format(placeId, cursor ~= "" and "&cursor="..cursor or "")
            local ok, res = pcall(function() return game:HttpGet(url) end)
            if not ok or not res then break end
            local ok2, data = pcall(function() return HttpService:JSONDecode(res) end)
            if not ok2 or not data or not data.data then break end
            for _, server in ipairs(data.data) do
                local sid = tostring(server.id)
                local playing = tonumber(server.playing) or 0
                local maxp = tonumber(server.maxPlayers) or 1000
                if sid ~= jobId and playing >= minPlayers and playing <= maxPlayers and playing < maxp then
                    table.insert(candidates, { id = sid, playing = playing, maxPlayers = maxp })
                end
            end
            if data.nextPageCursor then cursor = data.nextPageCursor else break end
            -- small pause to avoid hammering too hard but still be aggressive
            task.wait(0.02)
        end

        if #candidates > 0 then
            -- preferentially try servers with higher player counts within range
            table.sort(candidates, function(a,b) return a.playing > b.playing end)
            for _, entry in ipairs(candidates) do
                local target = entry.id
                -- fresh-check
                local fresh = fetchServerInfo(placeId, target)
                if fresh then
                    local playing = tonumber(fresh.playing) or 0
                    local maxp = tonumber(fresh.maxPlayers) or 1000
                    if playing >= minPlayers and playing <= maxPlayers and playing < maxp then
                        pcall(function() Rayfield:Notify({ Title = "Server Hop", Content = ("Attempting teleport to server (%s players)"):format(playing), Duration = 4 }) end)
                        pcall(function() sendWebhookNotification("ServerHop: teleporting to server id: " .. tostring(target) .. " playing=" .. tostring(playing)) end)
                        local oldJob = game.JobId
                        local ok, err = pcall(function()
                            TeleportService:TeleportToPlaceInstance(placeId, target, Players.LocalPlayer)
                        end)
                        if ok then
                            -- wait a short while for job change but bound by overall maxDuration
                            local teleWaitIters = 10
                            for i=1, teleWaitIters do
                                task.wait(0.25)
                                if tostring(game.JobId) ~= tostring(oldJob) then
                                    return true
                                end
                                if (tick() - startTime) > maxDuration then
                                    -- timed out overall
                                    return false
                                end
                            end
                        else
                            -- on error, continue to next candidate
                            pcall(function() sendWebhookNotification("teleport error: " .. tostring(err)) end)
                        end
                    end
                end
            end
        end

        -- if we didn't teleport yet, do a very short wait and retry (aggressive)
        if (tick() - startTime) > maxDuration then break end
        task.wait(0.05 + math.random() * 0.07)
    end

    return false
end

-- persistent Szze hop with cooldown/guard to avoid overlapping persistent hops
local szzeHopRunning = false
local lastSzzeHopTime = 0
StartSzzePersistentHop = function(minPlayers, maxPlayers, force, forceVC)
    minPlayers = serverHopMin
    maxPlayers = serverHopMax
    -- enforce serverHopDelay (in minutes) between persistent hops unless forced
    local now = tick()
    if not force and (now - lastSzzeHopTime) < (serverHopDelay * 60) then return end
    if szzeHopRunning then return end
    szzeHopRunning = true
    lastSzzeHopTime = now
    task.spawn(function()
        while true do
            local ok, res = pcall(function() return SzzeServerHop(minPlayers, maxPlayers, forceVC) end)
            if ok and res == true then break end
            task.wait(0.8 + math.random() * 1.2)
        end
        szzeHopRunning = false
    end)
end


-- periodic server-hop task (uses default range 21-23 and will retry until success)
task.spawn(function()
    while true do
        task.wait(serverHopDelay * 60)
        pcall(function()
            if (tick() - lastSzzeHopTime) >= (serverHopDelay * 60) and not szzeHopRunning and autoHopsEnabled then
                StartSzzePersistentHop(serverHopMin, serverHopMax, true)
            end
        end)
    end
end)


-- Low population monitor: hop if player count < 15
task.spawn(function()
    local popThreshold = 15
    local checkInterval = 10
    while true do
        task.wait(checkInterval)
        local ok, count = pcall(function() return #Players:GetPlayers() end)
        count = (ok and count) or 0
        if count < popThreshold and autoHopsEnabled and not szzeHopRunning and (tick() - lastSzzeHopTime) > 30 then
            pcall(function()
                Rayfield:Notify({ Title = "Low Population", Content = ("Player count is low (%d). Server hopping..."):format(count), Duration = 5 })
                StartSzzePersistentHop(serverHopMin, serverHopMax, true)
            end)
        end
    end
end)

-- Evacuate on mod detection
local modUsernames = { ["haz3mn"]=true, ["zenuux"]=true, ["kreekcraft"]=true }
local function kickAndHop()
    Players.LocalPlayer:Kick("A moderator has been detected. Server hopping...")
    task.wait(2)
        pcall(function() if autoHopsEnabled then StartSzzePersistentHop(21, 23) end end)
end
local function scanForModsAndEvacuate()
    for _, p in ipairs(Players:GetPlayers()) do
        if modUsernames[string.lower(p.Name or "")] or modUsernames[string.lower(p.DisplayName or "")] then kickAndHop(); return end
    end
end
task.spawn(function() while true do if autoEvac then scanForModsAndEvacuate() end; task.wait(5) end end)
Players.PlayerAdded:Connect(function(p)
    if modUsernames[string.lower(p.Name or "")] or modUsernames[string.lower(p.DisplayName or "")] then kickAndHop() end
end)

-- Wear last outfit auto-confirm
local function tryFireWearLastOutfitOnce()
    pcall(function()
        local pl = Players.LocalPlayer
        if not pl then return end
        local function tryFireOnObject(obj)
            if not obj then return false end
            for _, d in ipairs(obj:GetDescendants()) do
                if d.Name == "PromptResult" then
                    if typeof(d.FireServer) == "function" then pcall(function() d:FireServer(true) end); return true
                    elseif typeof(d.InvokeServer) == "function" then pcall(function() d:InvokeServer(true) end); return true end
                end
            end
            return false
        end
        local pg = pl:FindFirstChild("PlayerGui") or pl:WaitForChild("PlayerGui", 5)
        if pg and tryFireOnObject(pg) then return end
        for _, c in ipairs(pl:GetChildren()) do
            if c.Name == "PromptResult" then
                if typeof(c.FireServer) == "function" then pcall(function() c:FireServer(true) end); return
                elseif typeof(c.InvokeServer) == "function" then pcall(function() c:InvokeServer(true) end); return end
            end
        end
    end)
end
tryFireWearLastOutfitOnce()

do
    local pl = Players.LocalPlayer
    if pl then
        local function onDescendantAdded(desc)
            if not desc then return end
            if desc.Name == "PromptResult" then
                pcall(function()
                    if typeof(desc.FireServer) == "function" then desc:FireServer(true)
                    elseif typeof(desc.InvokeServer) == "function" then desc:InvokeServer(true) end
                end)
            elseif desc.Name == "PromptWearLastOutfit" then
                pcall(function()
                    for _, d in ipairs(desc:GetDescendants()) do
                        if d.Name == "PromptResult" then
                            if typeof(d.FireServer) == "function" then d:FireServer(true); break
                            elseif typeof(d.InvokeServer) == "function" then d:InvokeServer(true); break end
                        end
                    end
                end)
            end
        end
        if pl:FindFirstChild("PlayerGui") then
            pl.PlayerGui.DescendantAdded:Connect(onDescendantAdded)
        else
            pl:GetPropertyChangedSignal("PlayerGui"):Connect(function()
                if pl.PlayerGui then pl.PlayerGui.DescendantAdded:Connect(onDescendantAdded) end
            end)
        end
        pl.ChildAdded:Connect(function(child)
            if child and child.Name == "PromptResult" then
                pcall(function()
                    if typeof(child.FireServer) == "function" then child:FireServer(true)
                    elseif typeof(child.InvokeServer) == "function" then child:InvokeServer(true) end
                end)
            end
        end)
    end
end

-- UI content
do
    local pl = Players.LocalPlayer
    local name = "Player"
    if pl then name = pl.DisplayName or pl.Name or "Player" end
    MainTab:CreateParagraph({ Title = "Welcome", Content = "Hello, " .. tostring(name) .. " TYSM for using my script!" })
end

MainTab:CreateParagraph({ Title = "Server Info", Content = "You joined a server with " .. #Players:GetPlayers() .. " players.\nYour booth slot # will be shown after claiming a booth." })

MainTab:CreateToggle({ Name = "Anti-AFK", CurrentValue = antiAfkEnabled, Callback = function(val) antiAfkEnabled = val end })

MainTab:CreateToggle({
    Name = "Disable 3D Rendering (default ON)",
    CurrentValue = disableRendering,
    Callback = function(val)
        disableRendering = val
        pcall(function()
            RunService:Set3dRenderingEnabled(not val)
        end)
    end
})

-- Anti-lag feature: aggressively disable visual effects and decals to improve FPS
local antiLagEnabled = true
local antiLagSnapshot = { parts = {}, lighting = {} }
local function applyAntiLag(enable)
    if enable then
        antiLagSnapshot.parts = {}
        pcall(function()
            for _, obj in ipairs(Workspace:GetDescendants()) do
                -- skip invalid or removed objects
                if obj and obj.Parent then
                    -- disable particle/beam/trail/sparkle/fire/smoke
                    if obj:IsA('ParticleEmitter') or obj:IsA('Trail') or obj:IsA('Beam') or obj:IsA('Sparkles') or obj:IsA('Fire') or obj:IsA('Smoke') then
                        antiLagSnapshot.parts[obj] = antiLagSnapshot.parts[obj] or {}
                        antiLagSnapshot.parts[obj].Enabled = obj.Enabled
                        pcall(function() obj.Enabled = false end)
                    end
                    -- reduce sound volumes
                    if obj:IsA('Sound') then
                        antiLagSnapshot.parts[obj] = antiLagSnapshot.parts[obj] or {}
                        antiLagSnapshot.parts[obj].Volume = obj.Volume
                        pcall(function() obj.Volume = 0 end)
                    end
                    -- disable small lights to reduce rendering cost
                    if obj:IsA('PointLight') or obj:IsA('SpotLight') or obj:IsA('SurfaceLight') then
                        antiLagSnapshot.parts[obj] = antiLagSnapshot.parts[obj] or {}
                        if typeof(obj.Enabled) == 'boolean' then antiLagSnapshot.parts[obj].Enabled = obj.Enabled end
                        pcall(function() if typeof(obj.Enabled) == 'boolean' then obj.Enabled = false end end)
                    end
                    -- hide decals and textures
                    if obj:IsA('Decal') or obj:IsA('Texture') then
                        antiLagSnapshot.parts[obj] = antiLagSnapshot.parts[obj] or {}
                        antiLagSnapshot.parts[obj].Transparency = obj.Transparency
                        pcall(function() obj.Transparency = 1 end)
                    end
                    -- small gui optimization: disable SurfaceGuis
                    if obj:IsA('SurfaceGui') or obj:IsA(' BillboardGui') then
                        antiLagSnapshot.parts[obj] = antiLagSnapshot.parts[obj] or {}
                        if typeof(obj.Enabled) == 'boolean' then
                            antiLagSnapshot.parts[obj].Enabled = obj.Enabled
                            pcall(function() obj.Enabled = false end)
                        end
                    end
                end
            end
            -- lighting adjustments
            local Lighting = game:GetService('Lighting')
            antiLagSnapshot.lighting.GlobalShadows = Lighting.GlobalShadows
            antiLagSnapshot.lighting.Brightness = Lighting.Brightness
            antiLagSnapshot.lighting.OutdoorAmbient = Lighting.OutdoorAmbient
            antiLagSnapshot.lighting.Ambient = Lighting.Ambient
            pcall(function()
                Lighting.GlobalShadows = false
                Lighting.Brightness = 1
                Lighting.OutdoorAmbient = Color3.fromRGB(128,128,128)
                Lighting.Ambient = Color3.fromRGB(128,128,128)
            end)
        end)
    else
        pcall(function()
            for obj, props in pairs(antiLagSnapshot.parts or {}) do
                if obj and obj.Parent then
                    pcall(function()
                        if props.Enabled ~= nil and typeof(obj.Enabled) == 'boolean' then obj.Enabled = props.Enabled end
                        if props.Transparency ~= nil and (obj:IsA('Decal') or obj:IsA('Texture')) then obj.Transparency = props.Transparency end
                        if props.Volume ~= nil and obj:IsA('Sound') then pcall(function() obj.Volume = props.Volume end) end
                    end)
                end
            end
            local Lighting = game:GetService('Lighting')
            if antiLagSnapshot.lighting then
                pcall(function()
                    Lighting.GlobalShadows = antiLagSnapshot.lighting.GlobalShadows or Lighting.GlobalShadows
                    Lighting.Brightness = antiLagSnapshot.lighting.Brightness or Lighting.Brightness
                    Lighting.OutdoorAmbient = antiLagSnapshot.lighting.OutdoorAmbient or Lighting.OutdoorAmbient
                    Lighting.Ambient = antiLagSnapshot.lighting.Ambient or Lighting.Ambient
                end)
            end
            antiLagSnapshot = { parts = {}, lighting = {} }
        end)
    end
end

MainTab:CreateToggle({ Name = "Anti-Lag (aggressive)", CurrentValue = antiLagEnabled, Callback = function(v)
    antiLagEnabled = v
    pcall(function() applyAntiLag(v) end)
end })


-- ServerTab UI for all server hop features
ServerTab:CreateParagraph({ Title = "Server Hopping", Content = "All server hopping features use the 21-23 player range. VC server hop has a 35% chance to trigger." })
ServerTab:CreateButton({ Name = "Server Hop - persistent (21-23)", Callback = function()
    pcall(function() StartSzzePersistentHop(serverHopMin, serverHopMax, true) end)
end })
ServerTab:CreateButton({ Name = "Server Hop - persistent (VC, 35% chance)", Callback = function()
    local forceVC = (math.random() < 0.35)
    pcall(function() StartSzzePersistentHop(serverHopMin, serverHopMax, true, forceVC) end)
end })
ServerTab:CreateSlider({ Name = "Server Hop Delay", Range = {5, 60}, Increment = 5, Suffix = "minutes", CurrentValue = serverHopDelay, Callback = function(v) serverHopDelay = v end })
ServerTab:CreateToggle({ Name = "Auto Hop on Bot Detection", CurrentValue = autoHopOnBotDetection, Callback = function(v) autoHopOnBotDetection = v end })

-- Remove server hop UI from MainTab


-- Test Donation Button (simulates a donation for testing)
MainTab:CreateButton({
    Name = "Test Donation (will server hop)",
    Callback = function()
        local pl = game:GetService("Players").LocalPlayer
        if not pl then return end
        local leaderstats = pl:FindFirstChild("leaderstats") or pl:WaitForChild("leaderstats", 5)
        if not leaderstats then return end
        local raised = leaderstats:FindFirstChild("Raised") or leaderstats:WaitForChild("Raised", 5)
        if not raised then return end
        local old = raised.Value
        raised.Value = old + math.random(1, 10)
        Rayfield:Notify({ Title = "Test Donation", Content = "Simulated a donation! Raised is now " .. tostring(raised.Value), Duration = 4 })
    end
})

BegTab:CreateParagraph({ Title = "Begging Features", Content = "The messages may get you banned" })
BegTab:CreateToggle({ Name = "Auto Beg", CurrentValue = autoBeg, Callback = function(val) autoBeg = val end })
BegTab:CreateSlider({
    Name = "Begging Delay (seconds)",
    Range = {7, 12},
    Increment = 1,
    Suffix = "s",
    CurrentValue = math.random(7,12),
    Flag = "BegDelay",
    Callback = function(value)
        _G.BegDelay = value
    end,
})

EvacTab:CreateParagraph({ Title = "Evacuation Features", Content = "Shop (serverhop) when a watched user is detected." })
EvacTab:CreateParagraph({ Title = "You will be teleported if the following users are found", Content = "1. haz3mn\n2. zenuux\n3. kreekcraft" })
EvacTab:CreateToggle({ Name = "Auto Evacuate (Detect Mods)", CurrentValue = autoEvac, Callback = function(val) autoEvac = val end })

EmoteTab:CreateParagraph({ Title = "Emotes", Content = "Play preset emotes or input an emote asset ID." })
EmoteTab:CreateButton({ Name = "Stop animations", Callback = stopAllAnimations })
EmoteTab:CreateInput({ Name = "Input Asset ID", PlaceholderText = "Enter Emote Asset ID", RemoveTextAfterFocusLost = false, CurrentValue = emoteId, Callback = function(val) emoteId = val end })
EmoteTab:CreateButton({ Name = "Play Catalog Emote (input asset id)", Callback = function() playEmoteById(emoteId) end })
EmoteTab:CreateParagraph({ Title = "Preset Emotes (can be edited in the code)", Content = "Tap a preset to play it." })
for name, id in pairs(emotePresets) do
    EmoteTab:CreateButton({ Name = name, Callback = (function(i) return function() playEmoteById(i) end end)(id) })
end

-- Animation speed slider for emotes
EmoteTab:CreateSlider({ Name = "Emote Speed (useless AF)", Range = {0.2, 4}, Increment = 0.1, CurrentValue = animSpeed, Callback = function(v) animSpeed = tonumber(v) or animSpeed end })

-- Minimal AR pattern replies: only scam, greetings, and how-are-you
local PatternReplies = {
    -- Greetings
    { TriggerPattern = "hello", ReplyPool = { "hey", "hi", "hello", "yo", "hey there", "sup" } },
    { TriggerPattern = "hi", ReplyPool = { "hey", "hello", "hi there", "yo", "wassup" } },
    { TriggerPattern = "yo", ReplyPool = { "yo", "sup", "hey", "what’s good" } },
    { TriggerPattern = "sup", ReplyPool = { "not much, you?", "chilling", "just walking around", "nm, what about you" } },
    { TriggerPattern = "hey", ReplyPool = { "hey", "hi", "what’s up", "yo", "hey hey" } },
    -- How are you / hru / similar
    { TriggerPattern = "how are you", ReplyPool = { "i’m good, you?", "doing fine, you?", "pretty chill today", "can’t complain", "feeling alright" } },
    { TriggerPattern = "hru", ReplyPool = { "i’m good hbu", "fine, you?", "doing okay", "pretty good", "can’t complain" } },
    { TriggerPattern = "how you doing", ReplyPool = { "i’m alright, you?", "doing okay", "not bad, just hanging", "fine, thanks" } },
    { TriggerPattern = "how’s it going", ReplyPool = { "going good", "all good here", "pretty good", "just chilling" } },
    -- Scam
    { TriggerPattern = "scam", ReplyPool = { "nah, not a scam, i've donated to many other users before", "nah not a scam — i've donated to others before, promise" } },
    { TriggerPattern = "is this a scam", ReplyPool = { "nah, not a scam, i've donated to many other users before", "nope, it's legit, i've donated before" } },
}



-- AR enhancements
    local perPlayerCooldown = 12 -- seconds between replies to the same player
    local replyTimestamps = {} -- map player.UserId -> last reply tick
    local arResponseDelay = 2.5 -- seconds to wait before sending an AR reply
local replyHistory = {} -- map userId -> last reply string (avoid repeating)
-- dedupe recent messages to avoid duplicate replies for the same chat message
local recentMessageHashes = {} -- map hash -> timestamp
local recentMessageWindow = 2 -- seconds during which a repeated identical message is ignored
-- track recent chat timestamps per player for bot/activity heuristics
local recentChats = {} -- map userId -> array of timestamps
local chatWindow = 12 -- seconds to consider recent chat activity
local chatSpamThreshold = 3 -- messages within window considered spammy
-- Promotion messages cooldown (avoid spamming promotional lines)
local promotionCooldown = 200 -- seconds between promotional messages
local lastPromotionTime = 0
-- AR current target (keeps the chosen nearby player between ticks)
local currentTarget = nil -- { Root = Instance, Player = Player }
-- Navigation state
local isNavigatingToBooth = false
local navigationWalkSpeed = 30 -- temporary increased walkspeed while navigating

-- Create a non-disabling toggle: show current state but ignore attempts to toggle it off.
ARTab:CreateToggle({ Name = "Auto Reply (AR) (Always Enabled)", CurrentValue = autoReplyEnabled, Callback = function(v)
    -- keep AR forced on; do not allow user to disable via the toggle
    if not autoReplyEnabled then autoReplyEnabled = true end
    -- optionally provide a subtle notification if they attempt to turn it off
    if v == false then
        pcall(function()
            Rayfield:Notify({ Title = "Auto Reply", Content = "Auto Reply is required and cannot be disabled.", Duration = 4 })
        end)
    end
end })
ARTab:CreateToggle({ Name = "Skip Unrecognized Messages", CurrentValue = autoReplyNoRespond, Callback = function(v) autoReplyNoRespond = v end })
ARTab:CreateParagraph({ Title = "AR Info", Content = "Replies when nearby players chat. Uses expanded keyword checks and per-player cooldowns. Only one reply will be sent per message." })


-- Only one toggle for Face Nearby Players
local arStareEnabled = true
ARTab:CreateToggle({
    Name = "Face Nearby Players (AR stare)",
    CurrentValue = arStareEnabled,
    Callback = function(v)
        arStareEnabled = v
    end
})

-- AR reply delay slider (0-10s)
ARTab:CreateSlider({ Name = "AR Reply Delay (seconds)", Range = {0, 10}, Increment = 1, CurrentValue = arResponseDelay, Callback = function(v)
    arResponseDelay = math.max(0, tonumber(v) or 0)
end })


-- (Removed Merge ChatPatterns input/button from AR tab)

local function trySendChatReply(text)
    -- delay sending to appear more natural and avoid instant bot-like replies
    task.spawn(function()
        -- add a small randomized extra delay between 0.2 and 1.2 seconds
        local extra = 0.2 + math.random() * 1.0
        task.wait((arResponseDelay or 0) + extra)
        pcall(function()
            local channel = TextChatService and TextChatService.TextChannels and TextChatService.TextChannels:FindFirstChild("RBXGeneral")
            if channel then channel:SendAsync(text) else Players:Chat(text) end
        end)
    end)
end

-- New handler: keyword-based category matching with priority fallbacks
local function pickResponseForMessage(msgLower, uid)
    -- 1) PatternReplies (user-provided patterns with capture support)
    for _, pat in ipairs(PatternReplies) do
        local patStr = tostring(pat.TriggerPattern or ''):lower()
        if patStr ~= '' then
            -- Prefer whole-word/frontier matches first to avoid substring preemption
            local ok, captures = pcall(function()
                -- try frontier (whole-word) match first: %f[] ensures word boundaries
                local frontierPat = "%f[%w]" .. patStr .. "%f[%W]"
                if string.match(msgLower, frontierPat) then
                    -- try to collect captures if the TriggerPattern is a pattern with captures
                    local m = { string.match(msgLower, patStr) }
                    if #m > 0 then return m end
                    return true
                end
                -- fallback to a plain substring search (safe, plain = true)
                local s = string.find(msgLower, patStr, 1, true)
                if s then return true end
                -- final attempt: allow full pattern matching (for patterns with captures)
                local m2 = { string.match(msgLower, patStr) }
                if #m2 > 0 then return m2 end
                return false
            end)
            if ok and captures then
                -- pick a reply and substitute captures (supports %1, %2 .. in reply strings)
                local pool = pat.ReplyPool or pat.ReplyPool or {}
                if type(pool) == 'table' and #pool > 0 then
                    local chosen = pool[math.random(1, #pool)]
                    if type(captures) == 'table' and #captures > 0 then
                        for i = 1, #captures do
                            chosen = string.gsub(chosen, '%%'..i, tostring(captures[i]))
                        end
                    end
                    -- optional debug logging to trace pattern matches
                    if _G.__AR_DEBUG then
                        pcall(function()
                            print(('[AR DEBUG] matched pattern "%s" for msg "%s" -> reply "%s"'):format(patStr, msgLower, tostring(chosen)))
                        end)
                    end
                    -- avoid repeating same reply to uid where possible
                    if uid then
                        local last = replyHistory[uid]
                        local attempts = 0
                        while last and chosen == last and attempts < 6 and #pool > 1 do
                            chosen = pool[math.random(1, #pool)]
                            attempts = attempts + 1
                        end
                    end
                    return chosen
                end
            end
        end
    end
    -- check categories in a reasonable order — Donations and Greetings first, then others
    local priority = { "Donations", "Greetings", "Thanks", "Questions", "Praise", "Casual", "AFK", "System", "Negative" }
    for _, cat in ipairs(priority) do
        local entry = Responses[cat]
        if entry and entry.Keywords and entry.Lines and #entry.Lines > 0 then
            for _, kw in ipairs(entry.Keywords) do
                -- use plain substring match for multi-word keywords too
                if string.find(msgLower, kw, 1, true) then
                    -- pick a randomized line but avoid repeating the last reply to this uid when possible
                    local lines = entry.Lines
                    local chosen = lines[math.random(1, #lines)]
                    if uid then
                        local last = replyHistory[uid]
                        local attempts = 0
                        while last and chosen == last and attempts < 6 and #lines > 1 do
                            chosen = lines[math.random(1, #lines)]
                            attempts = attempts + 1
                        end
                    end
                    return chosen
                end
            end
        end
    end
    -- if none matched, return nil (caller will handle 'Other' depending on autoReplyNoRespond)
    return nil
end

local function handleAutoReply(speakerPlayer, message)
    -- Szze-style: always check nearby chat (12 studs), dedupe, cooldowns; respect Skip Unrecognized Messages
    if not speakerPlayer or speakerPlayer == Players.LocalPlayer then return end
    if not message or type(message) ~= 'string' then return end
    if isNavigatingToBooth then return end -- avoid AR interrupting navigation
    local myChar = Players.LocalPlayer and Players.LocalPlayer.Character
    local theirChar = speakerPlayer and speakerPlayer.Character
    if not myChar or not theirChar then return end
    -- prefer HumanoidRootPart, fallback to PrimaryPart
    local myRoot = myChar:FindFirstChild('HumanoidRootPart') or myChar.PrimaryPart
    local theirRoot = theirChar:FindFirstChild('HumanoidRootPart') or theirChar.PrimaryPart
    if not myRoot or not theirRoot then return end
    local distance = (myRoot.Position - theirRoot.Position).Magnitude
    if distance > 9 then return end -- 9-stud proximity requirement

    local uid = (speakerPlayer and speakerPlayer.UserId) or nil
    if uid and replyTimestamps[uid] and (tick() - replyTimestamps[uid]) < perPlayerCooldown then return end

    local msgLower = string.lower(message)
    local hash = msgLower .. '|' .. tostring(speakerPlayer.UserId)
    local now = tick()
    for h, t in pairs(recentMessageHashes) do if now - t > recentMessageWindow then recentMessageHashes[h] = nil end end
    if recentMessageHashes[hash] then return end
    recentMessageHashes[hash] = now

    -- Try to pick a response from categories
    local chosen = pickResponseForMessage(msgLower, uid)
    if not chosen then
        if autoReplyNoRespond then
            return
        end
        -- fallback to Other category
        local other = Responses.Other
        if other and other.Lines and #other.Lines > 0 then chosen = other.Lines[math.random(1, #other.Lines)] end
    end

    if chosen then
        -- send reply (trySendChatReply applies its own randomized delay)
        task.spawn(function()
            trySendChatReply(chosen)
            if uid then
                replyTimestamps[uid] = tick()
                replyHistory[uid] = chosen
            end
        end)
    end

    -- promotional messages are handled by a proximity-duration watcher (separate task)
end

-- Attach to existing players and future players
local function recordChatAndHandle(p, msg)
    pcall(function()
        if p and p.UserId then
            recentChats[p.UserId] = recentChats[p.UserId] or {}
            table.insert(recentChats[p.UserId], tick())
            -- purge old entries
            for i = #recentChats[p.UserId], 1, -1 do
                if tick() - recentChats[p.UserId][i] > chatWindow then table.remove(recentChats[p.UserId], i) end
            end
        end
    end)
    pcall(function() handleAutoReply(p, msg) end)
end

for _, p in ipairs(Players:GetPlayers()) do
    p.Chatted:Connect(function(msg) recordChatAndHandle(p, msg) end)
end
Players.PlayerAdded:Connect(function(p)
    p.Chatted:Connect(function(msg) recordChatAndHandle(p, msg) end)
end)

-- Proximity-duration monitor: track players within 9 studs; if they stay >= 6s, send promotional messages
do
    local proximityEntry = {} -- map userId -> enterTick
    local checkInterval = 0.25
    local requiredDuration = 6 -- seconds in range to trigger promo
    task.spawn(function()
        while true do
            task.wait(checkInterval)
            -- skip while navigating to booth to avoid interrupting movement
            if isNavigatingToBooth then
                -- continue to next iteration
            else
                local pl = Players.LocalPlayer
                if pl and pl.Character then
                    local hrp = pl.Character:FindFirstChild('HumanoidRootPart') or pl.Character.PrimaryPart
                    if hrp then
                        local now = tick()
                        local nearbyList = {}
                        for _, other in ipairs(Players:GetPlayers()) do
                            if other ~= pl and other.Character then
                                local otr = other.Character:FindFirstChild('HumanoidRootPart') or other.Character.PrimaryPart
                                if otr then
                                    local d = (otr.Position - hrp.Position).Magnitude
                                    if d <= 9 then
                                        table.insert(nearbyList, other)
                                        if not proximityEntry[other.UserId] then proximityEntry[other.UserId] = now end
                                    else
                                        proximityEntry[other.UserId] = nil
                                    end
                                end
                            end
                        end

                        -- remove entries for players no longer present
                        for uid, t in pairs(proximityEntry) do
                            local found = false
                            for _, o in ipairs(nearbyList) do if o.UserId == uid then found = true; break end end
                            if not found then proximityEntry[uid] = nil end
                        end

                        -- check if any have been in range long enough
                        if #nearbyList > 0 then
                            local longEnough = {}
                            for _, o in ipairs(nearbyList) do
                                local s = proximityEntry[o.UserId]
                                if s and (now - s) >= requiredDuration then table.insert(longEnough, o) end
                            end
                            if #longEnough > 0 and (now - lastPromotionTime) >= promotionCooldown then
                                -- decide single vs multi
                                if #longEnough == 1 then
                                    task.spawn(function()
                                        task.wait(arResponseDelay)
                                        trySendChatReply("BE THE NEXT PERSON TO DONATE AND GET A 5X DONO BACK!")
                                    end)
                                else
                                    task.spawn(function()
                                        task.wait(arResponseDelay)
                                        trySendChatReply("YOU ALL STAYING AROUND? DONATE NOW AND GET 5X DONO BACK!")
                                    end)
                                end
                                lastPromotionTime = now
                                -- clear proximity entries so we don't repeat immediately
                                for _, o in ipairs(longEnough) do proximityEntry[o.UserId] = nil end
                            end
                        end
                    end
                end
            end
        end
    end)
end

-- AR stare loop: face nearby players (within 12 studs) while they're close; otherwise face away from booth
task.spawn(function()
    local stareTimeouts = {} -- player.UserId -> timestamp when started staring
    while true do
        task.wait(0.30)
        if arStareEnabled then
            local pl = Players.LocalPlayer
            if pl and pl.Character then
                local hrp = pl.Character:FindFirstChild('HumanoidRootPart') or pl.Character.PrimaryPart
                if hrp then
                    local now = tick()
                    local candidates = {}
                    for _, other in ipairs(Players:GetPlayers()) do
                        if other ~= pl and other.Character then
                            local otr = other.Character:FindFirstChild('HumanoidRootPart') or other.Character.PrimaryPart
                            if otr then
                                local d = (otr.Position - hrp.Position).Magnitude
                                if d <= 9 then table.insert(candidates, {root = otr, player = other, dist = d}) end
                            end
                        end
                    end
                    -- Remove ignored players (stared at for 30s with no response)
                    for i = #candidates, 1, -1 do
                        local uid = candidates[i].player.UserId
                        if stareTimeouts[uid] and now - stareTimeouts[uid] > 30 then
                            table.remove(candidates, i)
                        end
                    end
                    if #candidates > 0 then
                        local chosen = nil
                        if currentTarget and currentTarget.Player then
                            for _, c in ipairs(candidates) do if c.player == currentTarget.Player then chosen = c; break end end
                        end
                        if not chosen then chosen = candidates[math.random(1, #candidates)] end
                        currentTarget = { Root = chosen.root, Player = chosen.player }
                        -- set/refresh stare timeout
                        if not stareTimeouts[chosen.player.UserId] then
                            stareTimeouts[chosen.player.UserId] = now
                        end
                        pcall(function()
                            local targetPos = chosen.root.Position
                            local fromPos = hrp.Position
                            local toPos = Vector3.new(targetPos.X, fromPos.Y, targetPos.Z)
                            local dir = (toPos - fromPos).Unit
                            local fromLook = hrp.CFrame.LookVector
                            local fromLookXZ = Vector3.new(fromLook.X, 0, fromLook.Z)
                            if fromLookXZ.Magnitude < 0.001 then fromLookXZ = Vector3.new(0,0,-1) end
                            fromLookXZ = fromLookXZ.Unit
                            local toLookXZ = Vector3.new(dir.X, 0, dir.Z).Unit
                            local t = 0.45
                            local newLook = fromLookXZ:Lerp(toLookXZ, t)
                            if newLook.Magnitude > 0.001 then newLook = newLook.Unit end
                            if not isNavigatingToBooth then
                                hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + Vector3.new(newLook.X, 0, newLook.Z))
                            end
                        end)
                    else
                        currentTarget = nil
                        if currentBoothPart and defaultFacingCFrame then
                            local lookVec = defaultFacingCFrame.LookVector
                            pcall(function() hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + Vector3.new(lookVec.X, 0, lookVec.Z)) end)
                        end
                    end
                end
            end
        end
    end
end)

-- Booth attention monitor: notify webhook when more than 3 players surround the bot's booth
do
    local notified = true
    local cooldown = 120 -- seconds between notifications
    local lastNotify = 0
    task.spawn(function()
        while true do
            task.wait(6)
            if currentBoothPart and currentBoothPart.Parent then
                local pos = currentBoothPart.Position
                local count = 0
                for _, pl in ipairs(Players:GetPlayers()) do
                    if pl ~= Players.LocalPlayer and pl.Character and pl.Character.PrimaryPart then
                        local d = (pl.Character.PrimaryPart.Position - pos).Magnitude
                        if d <= 9 then count = count + 1 end
                    end
                end
                if count > 5 and (tick() - lastNotify) >= cooldown then
                    lastNotify = tick()
                    pcall(function()
                        -- send webhook notification with message (ensure it goes through)
                        if type(sendWebhookNotification) == 'function' then
                            sendWebhookNotification("your bot is gaining attention.. ("..count.." players nearby)")
                        end
                    end)
                    pcall(function()
                        Rayfield:Notify({ Title = "Booth Attention", Content = ("Your booth has %d nearby players."):format(count), Duration = 6 })
                    end)
                    pcall(function()
                        -- send chat message mentioning the player
                        local pl = Players.LocalPlayer
                        if pl then
                            local playerName = pl.Name or "Player"
                            local channel = TextChatService and TextChatService.TextChannels and TextChatService.TextChannels:FindFirstChild("RBXGeneral")
                            if channel then
                                channel:SendAsync("@here" .. playerName .. " your bot is gaining attention")
                            end
                        end
                    end)
                end
            end
        end
    end)
end

-- Webhook tab UI (persisted via Rayfield config, but always uses the above webhook)
WebhookTab:CreateButton({
    Name = "Test Webhook",
    Callback = function()
        local ok = false
        pcall(function()
            local HttpService = game:GetService("HttpService")
            local payload = HttpService:JSONEncode({ content = "Test webhook from PLS DONATE script." })
            if syn and syn.request then
                syn.request({ Url = webhookUrl, Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = payload })
            elseif request then
                request({ Url = webhookUrl, Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = payload })
            elseif HttpService and typeof(HttpService.RequestAsync) == "function" then
                HttpService:RequestAsync({ Url = webhookUrl, Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = payload })
            else
                HttpService:PostAsync(webhookUrl, payload, Enum.HttpContentType.ApplicationJson)
            end
            ok = true
        end)
        if ok then
            Rayfield:Notify({ Title = "Webhook", Content = "Test message sent.", Duration = 4 })
        else
            Rayfield:Notify({ Title = "Webhook", Content = "Test failed. Check webhook or HTTP permissions.", Duration = 5 })
        end
    end,
})


local function serverHop26to28(forceVC)
    -- Query public servers, filter by player count (21-23), and avoid servers where majority have low Raised values
    pcall(function()
        local httpService = game:GetService("HttpService")
        local TeleportService = game:GetService("TeleportService")
        local Players = game:GetService("Players")
        local LocalPlayer = Players.LocalPlayer
        local PlaceId = game.PlaceId
        local JobId = tostring(game.JobId)
        -- VC server hop logic (35% chance)
        if forceVC == nil then
            if math.random() < 0.35 then
                PlaceId = 8737602449 -- Example VC placeId, replace as needed
            end
        elseif forceVC == true then
            PlaceId = 8737602449
        end
        -- Get local player's current Raised value as a quality threshold
        local localRaised = 0
        pcall(function()
            local ls = LocalPlayer:FindFirstChild("leaderstats")
            if ls then
                local r = ls:FindFirstChild("Raised")
                if r then localRaised = r.Value or 0 end
            end
        end)
        local req = syn and syn.request or (request or http_request or http and http.request)
        if not req then return end
        local ok, response = pcall(function()
            return req({ Url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Desc&limit=100&excludeFullGames=true", PlaceId) })
        end)
        if not ok or not response or not response.Body then return end
        local body = nil
        pcall(function() body = httpService:JSONDecode(response.Body) end)
        if not body or type(body) ~= 'table' or not body.data then return end
        local minPlayers = serverHopMin
        local maxPlayers = serverHopMax
        local candidates = {}
        for _, server in pairs(body.data) do
            local playing = server.playing or 0
            if type(playing) == 'number' and playing >= minPlayers and playing <= maxPlayers and tostring(server.id) ~= JobId then
                table.insert(candidates, server)
            end
        end
        if #candidates == 0 then return end
        local maxRetries = 5
        for retry = 1, math.min(maxRetries, #candidates) do
            local selectedServer = candidates[math.random(1, #candidates)]
            pcall(function()
                TeleportService:TeleportToPlaceInstance(PlaceId, tostring(selectedServer.id), LocalPlayer)
            end)
            break
        end
    end)
end

pcall(function()
    local pl = game:GetService("Players").LocalPlayer
    if not pl then return end
    local leaderstats = pl:WaitForChild("leaderstats", 15)
    if not leaderstats then return end
    local raised = leaderstats:WaitForChild("Raised", 15)
    if not raised then return end
    local lastValue = raised.Value
    raised:GetPropertyChangedSignal("Value"):Connect(function()
        local ok, newValue = pcall(function() return raised.Value end)
        if not ok or type(newValue) ~= "number" then return end
        if newValue > lastValue then
            -- Kick the local player to present the disconnect dialog (emulates the old UX), then start a persistent hop
            pcall(function()
                Rayfield:Notify({ Title = "Donation Received", Content = "Donation detected — starting Szze hop immediately...", Duration = 5 })
            end)
            -- Start Szze persistent hop immediately (force bypass)
            pcall(function() if autoHopsEnabled then StartSzzePersistentHop(21, 23, true) else StartSzzePersistentHop(21,23,true) end end)
            pcall(function() sendWebhookNotification(("@here 💰 Player %s received a donation! New total: %d"):format(tostring(pl.Name or "Unknown"), newValue)) end)
            -- kick immediately (no delay)
            pcall(function() pl:Kick("Donation received! Server hopping...") end)
        end
        lastValue = newValue
    end)
end)

-- Ensure anti-lag is applied immediately on script execution (best-effort)
pcall(function() if applyAntiLag and typeof(applyAntiLag) == 'function' then applyAntiLag(true) end end)

-- Initial booth claim: attempt immediately once character is available on script load (5s startup delay)
task.spawn(function()
    local pl = Players.LocalPlayer
    if not pl then return end
    local char = pl.Character or pl.CharacterAdded:Wait()
    task.wait(3) -- 5s delay after joining/loading up
    pcall(claimAndTeleportToBooth)
end)


-- Donation listener: show Rayfield notification, kick, and server hop
pcall(function()
    local pl = game:GetService("Players").LocalPlayer
    if not pl then return end
    local leaderstats = pl:WaitForChild("leaderstats", 15)
    if not leaderstats then return end
    local raised = leaderstats:WaitForChild("Raised", 15)
    if not raised then return end
    local lastValue = raised.Value
    raised:GetPropertyChangedSignal("Value"):Connect(function()
        local ok, newValue = pcall(function() return raised.Value end)
        if not ok or type(newValue) ~= "number" then return end
        if newValue > lastValue then
            local delta = newValue - lastValue
            -- Show Rayfield notification with donation amount and total
            pcall(function()
                Rayfield:Notify({
                    Title = "Donation Received 💰",
                    Content = ("Received %d  — Total: %d"):format(delta, newValue),
                    Duration = 6,
                    BackgroundColor = (customTheme and customTheme.NotificationBackground) or nil
                })
            end)
            -- Kick the local player to present the disconnect dialog, then start a persistent hop
            pcall(function() pl:Kick("Donation received! Server hopping...") end)
            task.wait(1.5)
            pcall(function() StartSzzePersistentHop(21, 23, true) end)
        end
        lastValue = newValue
    end)
end)