repeat wait() until game:IsLoaded() and game.Players.LocalPlayer and game:GetService("Players").LocalPlayer.PlayerGui:FindFirstChild("Main (minimal)")

task.spawn(function()
    local args = {
        "SetTeam",
        "Marines"
    }
    game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("CommF_"):InvokeServer(unpack(args))
end)


spawn(function ()
    for i,v in pairs(getconnections(game.Players.LocalPlayer.Idled)) do
        v:Disable()
    end
end)

local player = game.Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local hrp = character:WaitForChild("HumanoidRootPart")
local humanoid = character:WaitForChild("Humanoid")
local RunService = game:GetService("RunService")
local isTweening = false

local ReplicatedStorage = game:GetService("ReplicatedStorage")

player.CharacterAdded:Connect(function(newCharacter)
    character = newCharacter
    hrp = character:WaitForChild("HumanoidRootPart")
    humanoid = character:WaitForChild("Humanoid")
    isTweening = false
    if getgenv().startTween then
        getgenv().startTween:Cancel()
    end
    local tweenPart = workspace:FindFirstChild("TweenPart")
    if tweenPart then
        tweenPart:Destroy()
    end
end)

RunService.Heartbeat:Connect(function ()
    pcall(function ()
        if isTweening and character and workspace:FindFirstChild("TweenPart") then
            hrp.CFrame = workspace.TweenPart.CFrame
        end
    end)
end)

local function creatTweenPart()
    local part = Instance.new("Part")
    part.Size = Vector3.new(1, 1, 1)
    part.Anchored = true
    part.CanCollide = false
    part.CFrame = game.Players.LocalPlayer.Character.HumanoidRootPart.CFrame
    part.Transparency = 1
    part.Name = "TweenPart"
    part.Parent = workspace
    return part
end

local function tp(pos)
    isTweening = false
    character.HumanoidRootPart.CFrame = pos
end

local function tween(targetCFrame, disabled_tp)
    if not character then return end
    local TweenPart = workspace:FindFirstChild("TweenPart") or creatTweenPart()
    TweenPart.CFrame = game.Players.LocalPlayer.Character.HumanoidRootPart.CFrame

    if getgenv().startTween then
        getgenv().startTween:Cancel()
    end

    local distance = (targetCFrame.Position - TweenPart.Position).Magnitude
    
    if distance < 150 and not disabled_tp then
        tp(targetCFrame)
        return
    end

    local TweenService = game:GetService("TweenService")

    local tweenInfo = TweenInfo.new(distance / 300, Enum.EasingStyle.Linear)
    
    isTweening = true

    getgenv().startTween = TweenService:Create(TweenPart, tweenInfo, {CFrame = targetCFrame})
    getgenv().startTween:Play()
    getgenv().startTween.Completed:Wait()

end

local function tween_mob(targetPosition, mob)
    local hrp = mob:FindFirstChild("HumanoidRootPart")
    local humanoid = mob:FindFirstChild("Humanoid")
    if not humanoid or not hrp then return end
    
    for _, part in pairs(mob:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = false
        end
    end

    hrp.Anchored = false
    humanoid.WalkSpeed = 350
    
    humanoid:MoveTo(targetPosition.Position)

end

local Net = require(ReplicatedStorage.Modules.Net)
local RegisterAttack = Net:RemoteEvent("RegisterAttack", true)
local RegisterHit = Net:RemoteEvent("RegisterHit", true)
local sessionId = tostring(player.UserId):sub(2,4) .. tostring(coroutine.running()):sub(11,15)

task.spawn(function()
    RegisterHit:FireServer(sessionId)
end)

local function getEnemies(range)
    local targets = {}
    local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return targets end
    
    for _, folder in {workspace.Enemies} do
        for _, enemy in pairs(folder:GetChildren()) do
            if enemy == player.Character then continue end
            local root = enemy:FindFirstChild("HumanoidRootPart")
            local hum = enemy:FindFirstChild("Humanoid")
            if root and hum and hum.Health > 0 and (root.Position - hrp.Position).Magnitude <= range then
                table.insert(targets, enemy)
            end
        end
    end
    return targets
end

local function attack()
    local char = player.Character
    if not char or not char:FindFirstChildOfClass("Tool") then return end
    
    local enemies = getEnemies(55)
    if #enemies == 0 then return end
    
    local hitList = {}
    local mainPart = nil
    
    local priorityParts = {"Head", "UpperTorso", "HumanoidRootPart", "RightHand", "LeftHand"}
    
    for _, enemy in ipairs(enemies) do
        local chosen = nil
        for _, name in ipairs(priorityParts) do
            chosen = enemy:FindFirstChild(name)
            if chosen then break end
        end
        if not chosen then chosen = enemy:FindFirstChild("HumanoidRootPart") end
        
        if chosen then
            table.insert(hitList, {enemy, chosen})
            if not mainPart then mainPart = chosen end
        end
    end
    
    if not mainPart then return end

    if not char:FindFirstChild("HasBuso") then
        ReplicatedStorage.Remotes.CommF_:InvokeServer("Buso")
    end

    RegisterAttack:FireServer(-math.huge)
    RegisterHit:FireServer(mainPart, hitList, nil, sessionId)
    
    task.delay(0.025, function()
        RegisterHit:FireServer(true, nil, nil, sessionId)
    end)
end

spawn(function()
    while task.wait() do
        if player.Character then
            attack()
        end
    end
end)

local function checkItem(itemList_)
    local InventoryController = require(ReplicatedStorage.Controllers.UI.Inventory)
    local ItemReplication = require(ReplicatedStorage.Util.ItemReplication)
    
    local count_ = 0 -- จำนวน item ที่มี
    local mastery_ = 0
    local is_has = false -- ถ้ามี item จะเป็น true

    for _, item in ipairs(InventoryController:GetTiles()) do
        local itemId = item.ItemId
        local uid = item.NetworkedUID
        local count = ItemReplication.Quantity.readClient(itemId, uid) or 0
        local mastery = ItemReplication.Mastery.readClient(itemId, uid) or 0

        for _, target in ipairs(itemList_) do
            if itemId == target.id then
                count_ = count
                mastery_ = mastery
                is_has = true
            end
        end
    end

    return count_, is_has, mastery_

end

local function equipTool(typeTool)
    pcall(function()
        local backpack = game:GetService("Players").LocalPlayer.Backpack:GetChildren()
        for _, v in pairs(backpack) do
            if v:IsA("Tool") and (v.ToolTip == typeTool or v.Name == typeTool) then
                humanoid:EquipTool(v)
            end
        end
    end)
end

local function getConnectEnemy(_name)
    if not hrp then return nil end

    local enemySpawns = workspace._WorldOrigin.EnemySpawns:GetChildren()
    local enemySpawned = workspace.Enemies:GetChildren()
    local enemiesList = _name
    local closestTarget = nil
    local closestDistance = math.huge

    for _, enemy in pairs(enemySpawned) do
        for _, enemyName in pairs(enemiesList) do
            if string.find(enemy.Name, enemyName) and enemy:FindFirstChild("Humanoid") and enemy.Humanoid.Health > 0 then
                local targetHrp = enemy:FindFirstChild("HumanoidRootPart")
                if targetHrp then
                    local dist = (targetHrp.Position - hrp.Position).Magnitude
                    if dist < closestDistance then
                        closestDistance = dist
                        closestTarget = enemy
                    end
                end
            end
        end
    end

    if not closestTarget then
        for _, spawnPoint in pairs(enemySpawns) do
            for _, enemyName in pairs(enemiesList) do
                if string.find(spawnPoint.Name, enemyName) then
                    local dist = (spawnPoint.CFrame.Position - hrp.Position).Magnitude
                    if dist < closestDistance then
                        closestDistance = dist
                        closestTarget = spawnPoint
                    end
                end
            end
        end
    end

    if closestTarget then
        closestTarget:SetAttribute("inUse", true)
        if closestTarget:FindFirstChild("HumanoidRootPart") then
            closestTarget.HumanoidRootPart.CanCollide = false
        end
        return closestTarget
    end

    return nil
end

local function bringMob(enemyObject)
    local connectingEnemy = enemyObject
    local enemySpawned = workspace.Enemies:GetChildren()
    local allowned = {}

    for _, v in pairs(enemySpawned) do
        if not v:GetAttribute("inUse") and v.Name == connectingEnemy.Name then
            table.insert(allowned, v)
        end
    end

    for _, _v in pairs(allowned) do
        tween_mob(connectingEnemy:FindFirstChild("HumanoidRootPart"), _v)
    end

    return
end

local function getBlackPack(item)
    if not player or not character then return end
    return player.Backpack:FindFirstChild(item) or character:FindFirstChild(item)
end

local material_required = {
    ["blaze ember"] = 0,
    ["dragon scale"] = 0
}

local function check_blaze_ember_required()
    local item_list = {["Dragonstorm"] = {{id = 224}}, ["Dragonheart"] = {{id = 207}}}
    local dragon_weapons = {}

    for item_name, id in pairs(item_list) do
        -- if not not_have[i] then not_have[i] =  end
        dragon_weapons[item_name] = select(2, checkItem(id))
    end

    for item_name_2, value in pairs(dragon_weapons) do
        if item_name_2 == "Dragonstorm" and not value then
            material_required["blaze ember"] += 30
            material_required["dragon scale"] += 15
        elseif item_name_2 == "Dragonheart" and not value then
            material_required["blaze ember"] += 15
        end
    end
end

check_blaze_ember_required()

local quest_progress = nil

local function is_character_ready()
    character = player.Character or character
    if character then
        hrp = character:FindFirstChild("HumanoidRootPart") or hrp
        humanoid = character:FindFirstChild("Humanoid") or humanoid
    end

    return character
        and character.Parent
        and hrp
        and hrp.Parent
        and humanoid
        and humanoid.Parent
        and humanoid.Health > 0
end

local function wait_character_ready(timeout)
    local startedAt = os.clock()
    repeat task.wait(0.2)
        if is_character_ready() then
            return true
        end
    until os.clock() - startedAt >= (timeout or 10)

    return false
end

local function get_dragon_hunter_quest()
    if not wait_character_ready(10) then
        return false
    end

    tween(CFrame.new(5862.44091796875, 1208.8970947265625, 807.572998046875))
    task.wait(1)
    local quest_remote = ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Net"):WaitForChild("RF/DragonHunter")

    local function get_quest_text()
        local success, response = pcall(function()
            return quest_remote:InvokeServer({Context = "Check"})
        end)

        if not success or type(response) ~= "table" or type(response.Text) ~= "string" then
            return nil
        end

        return response.Text
    end

    local quest_text = get_quest_text()
    if not quest_text then
        pcall(function()
            quest_remote:InvokeServer({Context = "RequestQuest"})
        end)
        task.wait(0.3)
        quest_text = get_quest_text()
    end

    if not quest_text then
        quest_progress = nil
        return false
    end

    quest_progress = string.lower(quest_text)
    return true
end

local function attack_hydra_Enforcer()
    local targetMons = {"Hydra Enforcer"}
    pcall(function()
        local anemy = getConnectEnemy(targetMons)
        local _anemyPos;
        if anemy:IsA("Part") then -- หาตำแหน่งที่แท้จริงเด้อ
            _anemyPos = anemy.Position
        else
            _anemyPos = nil
        end
        repeat task.wait()
            tween(CFrame.new(_anemyPos or anemy.HumanoidRootPart.Position) * CFrame.new(0,30,0))
            equipTool("Melee")
            spawn(function()
                bringMob(anemy)
            end)
        until anemy.Humanoid.Health <= 0
    end)
end

local function attack_venomous_assailant()
    local targetMons = {"Venomous Assailant"}
    pcall(function()
        local anemy = getConnectEnemy(targetMons)
        local _anemyPos;
        if anemy:IsA("Part") then -- หาตำแหน่งที่แท้จริงเด้อ
            _anemyPos = anemy.Position
        else
            _anemyPos = nil
        end
        repeat task.wait()
            tween(CFrame.new(_anemyPos or anemy.HumanoidRootPart.Position) * CFrame.new(0,30,0))
            equipTool("Melee")
            spawn(function()
                bringMob(anemy)
            end)
        until anemy.Humanoid.Health <= 0
    end)
end

local TargetPos;
local TargetPart;
local treePosIndex = 1

local oldIndex
oldIndex = hookmetamethod(game, "__index", function(self, key)
    -- ดักจับเมื่อสคริปต์พยายามอ่านค่า Hit หรือ Target จาก Mouse
    if not checkcaller() and (key == "Hit" or key == "Target") then
        if key == "Hit" then
            return TargetPos -- บังคับให้เมาส์ชี้ไปที่ตำแหน่งนี้เสมอ
        elseif key == "Target" then
            -- เลือกส่งค่า Instance บางอย่างกลับไป (เช่น ส่วนหัวของศัตรู)
            return TargetPart or workspace.Baseplate 
        end
    end
    return oldIndex(self, key)
end)

local function destroy_tree()
    if not character then return end
    local function find_ember_template()
        for _, obj in pairs(workspace:GetChildren()) do
            if obj.Name == "EmberTemplate" then
                return obj, obj:FindFirstChild("Part") or obj:FindFirstChildWhichIsA("BasePart", true)
            end
        end
        return nil, nil
    end

    local function collect_ember_template()
        local ember, emberPart = find_ember_template()
        if not emberPart then return false end

        if getgenv().startTween then
            getgenv().startTween:Cancel()
        end
        isTweening = false

        repeat task.wait()
            emberPart = ember:FindFirstChild("Part") or ember:FindFirstChildWhichIsA("BasePart", true)
            if emberPart then
                tp(CFrame.new(emberPart.Position))
            end
        until not ember.Parent

        return true
    end

    local hoverCFrame = CFrame.new(5290.61572265625, 1005.3836059570312, 392.62457275390625)
    local shootTimePerTree = 5
    local VirtualInputManager = game:GetService("VirtualInputManager")
    local CommF_ = game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("CommF_")
    local tree_pos = {
        CFrame.new(5343.02734375, 1003.6050415039062, 343.50286865234375),
        CFrame.new(5359.365234375, 1003.6050415039062, 368.66339111328125),
        CFrame.new(5240.2734375, 1003.6050415039062, 446.0009765625),
        CFrame.new(5232.31982421875, 1003.6050415039062, 415.39447021484375)
    }

    local function ensure_cannon()
        local _, hasCannon = checkItem({{id = 23}})
        if not hasCannon then
            CommF_:InvokeServer("BuyItem", "Cannon")
            task.wait(0.5)
        end

        if not getBlackPack("Cannon") then
            local args = {
                "LoadItem",
                "Cannon"
            }
            CommF_:InvokeServer(unpack(args))
            task.wait(0.5)
        end
    end

    local function get_next_tree_pos()
        if treePosIndex > #tree_pos then
            treePosIndex = 1
        end

        local nextPos = tree_pos[treePosIndex]
        treePosIndex += 1
        return nextPos
    end

    if collect_ember_template() then
        return true
    end

    ensure_cannon()

    local startedAt = os.clock()

    repeat task.wait()
        if collect_ember_template() then
            return true
        end
        equipTool("Gun")
        tween(hoverCFrame)
        TargetPart = nil
        TargetPos = get_next_tree_pos()
        VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0)
        VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 0)
        if collect_ember_template() then
            return true
        end
    until os.clock() - startedAt >= shootTimePerTree

    return
end

local function get_blaze_embers()
    if not quest_progress and not get_dragon_hunter_quest() then
        return
    end

    warn(quest_progress)
    local start_blaze_ember = checkItem({{id = 587}})
    local end_blaze_ember = start_blaze_ember + 3
    local startedAt = os.clock()
    repeat task.wait()
        if not is_character_ready() then
            quest_progress = nil
            return
        end

        -- EmberTemplate
        for i, v in pairs(workspace:GetChildren()) do
            if v.Name == "EmberTemplate" then
                repeat task.wait()
                    if v:FindFirstChild("Part") then
                        tp(CFrame.new(v.Part.Position))
                    end
                until not v.Parent
            end
        end

        if string.find(quest_progress, " enforcers") then
            attack_hydra_Enforcer()
        elseif string.find(quest_progress, "venomous") then
            attack_venomous_assailant()
        elseif string.find(quest_progress, "trees") then
            destroy_tree()
        else
            return
        end
    until checkItem({{id = 587}}) >= end_blaze_ember or os.clock() - startedAt >= 30
    quest_progress = nil
    get_dragon_hunter_quest()
end

local function get_dragon_scale()
    local targetMons = {"Dragon Crew Warrior", "Dragon Crew Archer"}
    pcall(function()
        local anemy = getConnectEnemy(targetMons)
        local _anemyPos;
        if anemy:IsA("Part") then -- หาตำแหน่งที่แท้จริงเด้อ
            _anemyPos = anemy.Position
        else
            _anemyPos = nil
        end
        repeat task.wait()
            tween(CFrame.new(_anemyPos or anemy.HumanoidRootPart.Position) * CFrame.new(0,30,0))
            equipTool("Melee")
            spawn(function()
                bringMob(anemy)
            end)
        until anemy.Humanoid.Health <= 0
    end)
end

local function buy_dojo_weapons()
    tween(CFrame.new(5865.9189453125, 1209.7281494140625, 810.3138427734375))
    for i, v in pairs({"Dragonheart", "Dragonstorm"}) do
        ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Net"):WaitForChild("RF/Craft"):InvokeServer("Craft", v, 1, {})
        task.wait(0.5)
    end
end

local function farm_sword_mastery()
    if not getBlackPack("Dragonheart") then
        local args = {
            "LoadItem",
            "Dragonheart"
        }
        game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("CommF_"):InvokeServer(unpack(args))
        task.wait(0.5)
    end
    local targetMons = {"Reborn Skeleton", "Living Zombie", "Demonic Soul", "Posessed Mummy", "Ghost"}
    pcall(function()
        local anemy = getConnectEnemy(targetMons)
        if not anemy or not anemy:FindFirstChild("Humanoid") then return end
        local _anemyPos;
        if anemy:IsA("Part") then -- หาตำแหน่งที่แท้จริงเด้อ
            _anemyPos = anemy.Position
        else
            _anemyPos = nil
        end
        repeat task.wait()
            tween(CFrame.new(_anemyPos or anemy.HumanoidRootPart.Position) * CFrame.new(0,30,0))
            equipTool("Sword")
            spawn(function()
                bringMob(anemy)
            end)
        until anemy.Humanoid.Health <= 0
    end)
end

local function farm_gun_mastery()
    local VirtualInputManager = game:GetService("VirtualInputManager")

    if not getBlackPack("Dragonstorm") then
        local args = {
            "LoadItem",
            "Dragonstorm"
        }
        game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("CommF_"):InvokeServer(unpack(args))
        task.wait(0.5)
    end

    local targetMons = {"Reborn Skeleton", "Living Zombie", "Demonic Soul", "Posessed Mummy", "Ghost"}
    pcall(function()
        local anemy = getConnectEnemy(targetMons)
        if not anemy or not anemy:FindFirstChild("Humanoid") then return end
        local _anemyPos;
        if anemy:IsA("Part") then -- หาตำแหน่งที่แท้จริงเด้อ
            _anemyPos = anemy.Position
        else
            _anemyPos = nil
        end
        local start_health = anemy.Humanoid.Health
        local target_health = start_health * 0.73
        local useGun = false
        local gunXIndex = 1
        local lastGunMoveAt = 0
        local gunXOffsets = {-10, -5, 0, 5, 10}

        local function get_gun_target()
            local aimPart = anemy:FindFirstChild("HumanoidRootPart") or anemy:FindFirstChild("UpperTorso") or anemy:FindFirstChild("Head")
            if not aimPart or not hrp then return nil, nil end

            local aimPosition = aimPart.Position + Vector3.new(0, 1, 0)

            if os.clock() - lastGunMoveAt >= 0.2 then
                gunXIndex += 1
                if gunXIndex > #gunXOffsets then
                    gunXIndex = 1
                end
                lastGunMoveAt = os.clock()
            end

            local shootPosition = aimPosition + Vector3.new(gunXOffsets[gunXIndex], 10, 0)
            local direction = aimPosition - shootPosition
            local targetPosition = aimPosition

            if direction.Magnitude > 0 then
                targetPosition = aimPosition + direction.Unit * 45
            end

            return aimPart, CFrame.new(targetPosition), CFrame.lookAt(shootPosition, aimPosition)
        end

        repeat task.wait()
            if anemy.Humanoid.Health <= target_health then
                useGun = true
            end

            if useGun then
                equipTool("Gun")
                local aimPart, aimCFrame, shootCFrame = get_gun_target()
                if aimPart and aimCFrame and shootCFrame then
                    tween(shootCFrame)
                    TargetPart = aimPart
                    TargetPos = aimCFrame
                end
                VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0)
                VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 0)
            else
                tween(CFrame.new(_anemyPos or anemy.HumanoidRootPart.Position) * CFrame.new(0,30,0))
                equipTool("Sword")
            end

            spawn(function()
                bringMob(anemy)
            end)
        until anemy.Humanoid.Health <= 0
    end)
end

local Points = game:GetService("Players").LocalPlayer.Data.Points

local function resetStats()
    game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("CommF_"):InvokeServer("BlackbeardReward", "Refund", "2")
end

local function getPlayerStats()
    local stats = game:GetService("Players").LocalPlayer.Data.Stats

    local statstable = {
        ["Defense"] = nil,
        ["Demon Fruit"] = nil,
        ["Gun"] = nil,
        ["Sword"] = nil,
        ["Melee"] = nil
    }
    
    for _, statsFolder in pairs(stats:GetChildren()) do
        if statsFolder then
            -- if not statstable[statsFolder.Name] then statstable[statsFolder.Name] = {} end
            statstable[statsFolder.Name] = statsFolder.Level.Value
        end
    end
    return statstable
end

local share = math.floor(Points.Value / 3)

local function smartAdd()
    local stats = getPlayerStats()
    if share < 2500 and (stats["Defense"] <= 2500 or stats["Gun"] <= 2500 or stats["Sword"] <= 2500) then
        resetStats()
        task.wait(0.5)
    end
    share = math.floor(Points.Value / 3)
    if share <= 0 then return end

    task.wait(1)

    if share > 0 then
        local targetStats = {"Defense", "Gun", "Sword"}
        for _, statName in ipairs(targetStats) do
            game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("CommF_"):InvokeServer("AddPoint", statName, share)
        end
    end
end

local function has_dojo_weapons()
    return select(2, checkItem({{id = 207}})) and select(2, checkItem({{id = 224}}))
end

task.wait(5)

while true do task.wait()
    if select(3, checkItem({{id = 207}})) >= 500 and select(3, checkItem({{id = 224}})) >= 500 then
        warn("Done")
        task.wait(6)
    elseif has_dojo_weapons() then
        smartAdd()
        if select(3, checkItem({{id = 207}})) < 500 then
            farm_sword_mastery()
        elseif select(3, checkItem({{id = 224}})) < 500 then
            farm_gun_mastery()
        end
    elseif checkItem({{id = 587}}) >= material_required["blaze ember"] and checkItem({{id = 584}}) >= material_required["dragon scale"] then
        buy_dojo_weapons()
    elseif checkItem({{id = 587}}) < material_required["blaze ember"] then
        get_blaze_embers()
    elseif checkItem({{id = 584}}) < material_required["dragon scale"] then
        get_dragon_scale()
    end

end
