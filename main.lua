local UEHelpers = require("UEHelpers")

-- ===== SETTINGS =====
local TIME_STEPS = { 1, 5, 20, 100, 1000, 10000, 100000, 1000000 }
local ROLL_STEPS = { 12, 25, 50, 100, 200, 400, 800, 1600 }
local ALLOW_MENU_MOVE = false

local PUMPKIN_RADIUS = 120.0
local RAD_TO_DEG = 180.0 / math.pi
local JUMP_VELOCITY = 22.0
local GRAVITY_NORMAL = 2.4
local GRAVITY_LOW = 0.8
local MAX_FALL_NORMAL = -60.0
local MAX_FALL_LOW = -20.0
local KEY_GRACE = 12

local CORNERS = {
    { name = "top-left",     X = 20.0,   Y = 20.0 },
    { name = "top-right",    X = 1440.0, Y = 20.0 },
    { name = "bottom-left",  X = 20.0,   Y = 720.0 },
    { name = "bottom-right", X = 1440.0, Y = 720.0 },
}

-- Menu layout (taller rows, wider panel, values on the same line)
local MENU_W = 520.0
local TITLE_H = 56.0
local ROW_H = 44.0
local C_FRAME   = { 0.08, 0.08, 0.10, 0.92 }
local C_TEXT    = { 0.92, 0.92, 0.92 }
local C_MUTED   = { 0.55, 0.55, 0.60 }
local C_ACCENT  = { 1.00, 0.78, 0.30 }

-- ===== STATE =====
local levelToken = 0
local foundPumpkin = nil
local verticalVel = 0.0
local isGrounded = true
local cameraFollow = true
local lowGravity = false
local timeIndex = 1
local rollIndex = 2
local clones = {}
local ownedNames = {}
local solidSet = {}
local keyTimers = { W = 0, A = 0, S = 0, D = 0 }
local findCooldown = 0
local cachedPc = nil
local UIC = {}
local menu = {
    widget = nil,
    open = false,
    corner = 1,
    labels = {},
    lastValue = {},
}

local function GetPC()
    if cachedPc and cachedPc:IsValid() then return cachedPc end
    cachedPc = FindFirstOf("PlayerController")
    return cachedPc
end

local function SafeKeyBind(keyEnum, callback)
    if keyEnum ~= nil then
        RegisterKeyBind(keyEnum, callback)
    end
end

local function ApplyTime()
    local ws = FindFirstOf("WorldSettings")
    if ws and ws:IsValid() then
        pcall(function() ws.TimeDilation = TIME_STEPS[timeIndex] end)
    end
end

-- ===== ROCKS AND PUMPKIN =====
local function IsPumpkinActor(fullName)
    return string.find(fullName, "StaticMeshActor_1$") ~= nil
        or string.find(fullName, "Pumpkin") ~= nil
end

local function EnableRockCollisions(actors)
    if not actors then return end
    local count = 0
    for _, actor in ipairs(actors) do
        if actor:IsValid() then
            local fullName = actor:GetFullName()
            if not IsPumpkinActor(fullName)
                and not ownedNames[fullName]
                and not solidSet[fullName] then
                local comp = actor.StaticMeshComponent or actor.RootComponent
                if comp and comp:IsValid() then
                    solidSet[fullName] = true
                    pcall(function() comp:SetCollisionEnabled(3) end)
                    pcall(function() comp:SetCollisionResponseToAllChannels(2) end)
                    count = count + 1
                end
            end
        end
    end
    if count > 0 then
        print("[PumpkinPatch] Solidified " .. tostring(count) .. " new static meshes\n")
    end
end

local function AutoFindPumpkin()
    local pc = GetPC()
    if not pc or not pc:IsValid() or not pc.Pawn or not pc.Pawn:IsValid() then return false end

    local camLoc = pc.Pawn:K2_GetActorLocation()
    local actors = FindAllOf("StaticMeshActor")
    if not actors then return false end

    EnableRockCollisions(actors)

    local closestDist = 999999.0
    local closestActor = nil
    for _, actor in ipairs(actors) do
        if actor:IsValid() then
            local fullName = actor:GetFullName()
            if string.find(fullName, "StaticMeshActor_1$") then
                closestActor = actor
                break
            end
            local ok, loc = pcall(function() return actor:K2_GetActorLocation() end)
            if ok and loc then
                local dx = loc.X - camLoc.X
                local dy = loc.Y - camLoc.Y
                local dz = loc.Z - camLoc.Z
                local dist = math.sqrt(dx*dx + dy*dy + dz*dz)
                if dist > 1.0 and dist < 600.0 and dist < closestDist then
                    closestDist = dist
                    closestActor = actor
                end
            end
        end
    end

    if closestActor then
        foundPumpkin = closestActor
        local root = foundPumpkin.RootComponent
        if root and root:IsValid() then
            pcall(function() root:SetMobility(2) end)
            pcall(function() root:SetCollisionEnabled(1) end)
            pcall(function() root:SetCollisionResponseToAllChannels(2) end)
        end
        verticalVel = 0.0
        isGrounded = true
        ApplyTime()
        print("[PumpkinPatch] Ready\n")
        return true
    end
    return false
end

-- ===== LEVEL LOAD =====
RegisterHook("/Script/Engine.PlayerController:ClientRestart", function(Context)
    levelToken = levelToken + 1
    local myToken = levelToken
    foundPumpkin = nil
    solidSet = {}
    ownedNames = {}
    clones = {}
    cachedPc = nil
    menu.widget = nil
    menu.open = false
    menu.labels = {}
    menu.lastValue = {}
    ExecuteWithDelay(500, function()
        ExecuteInGameThread(function()
            if myToken ~= levelToken then return end
            AutoFindPumpkin()
        end)
    end)
end)

-- ===== KEYS =====
local function BindMoveKey(keyEnum, name)
    SafeKeyBind(keyEnum, function()
        keyTimers[name] = KEY_GRACE
    end)
end
BindMoveKey(Key.W, "W")
BindMoveKey(Key.A, "A")
BindMoveKey(Key.S, "S")
BindMoveKey(Key.D, "D")

local function IsHeld(name)
    if keyTimers[name] > 0 then
        keyTimers[name] = keyTimers[name] - 1
        return true
    end
    return false
end

-- F1 / F9: time speed up / back
SafeKeyBind(Key.F1, function()
    ExecuteInGameThread(function()
        if timeIndex < #TIME_STEPS then timeIndex = timeIndex + 1 end
        ApplyTime()
    end)
end)
SafeKeyBind(Key.F9, function()
    ExecuteInGameThread(function()
        if timeIndex > 1 then timeIndex = timeIndex - 1 end
        ApplyTime()
    end)
end)

-- F4 / F7: roll speed up / back
SafeKeyBind(Key.F4, function()
    if rollIndex < #ROLL_STEPS then rollIndex = rollIndex + 1 end
end)
SafeKeyBind(Key.F7, function()
    if rollIndex > 1 then rollIndex = rollIndex - 1 end
end)

-- F2: camera follow
SafeKeyBind(Key.F2, function()
    cameraFollow = not cameraFollow
end)

-- F8: low gravity
SafeKeyBind(Key.F8, function()
    lowGravity = not lowGravity
end)

-- F5: spawn a clone pumpkin in front of you (no limit)
SafeKeyBind(Key.F5, function()
    ExecuteInGameThread(function()
        local pc = GetPC()
        if not pc or not pc:IsValid() or not foundPumpkin or not foundPumpkin:IsValid() then return end

        local world = pc:GetWorld()
        if not world then return end
        local meshAsset = nil
        pcall(function() meshAsset = foundPumpkin.StaticMeshComponent.StaticMesh end)
        if not meshAsset then return end

        local rot = pc:GetControlRotation()
        local yawRad = math.rad(rot.Yaw)
        local pLoc = foundPumpkin:K2_GetActorLocation()
        local spawnLoc = {
            X = pLoc.X + (math.cos(yawRad) * 140.0),
            Y = pLoc.Y + (math.sin(yawRad) * 140.0),
            Z = pLoc.Z + 60.0
        }

        local smaClass = StaticFindObject("/Script/Engine.StaticMeshActor")
        local okS, newActor = pcall(function()
            return world:SpawnActor(smaClass, spawnLoc, { Pitch = 0, Yaw = rot.Yaw, Roll = 0 })
        end)
        if not okS then
            print("[PumpkinPatch] Clone spawn failed: " .. tostring(newActor) .. "\n")
            return
        end
        if newActor and newActor:IsValid() then
            local comp = newActor.StaticMeshComponent
            if comp and comp:IsValid() then
                pcall(function() comp:SetMobility(2) end)
                pcall(function() comp:SetStaticMesh(meshAsset) end)
                pcall(function() comp:SetCollisionEnabled(3) end)
                pcall(function() comp:SetCollisionResponseToAllChannels(2) end)
                pcall(function() comp:SetSimulatePhysics(true) end)
            end
            ownedNames[newActor:GetFullName()] = true
            table.insert(clones, newActor)
        end
    end)
end)

-- Space / F3: jump
local function DoJump()
    if foundPumpkin and foundPumpkin:IsValid() and isGrounded then
        verticalVel = JUMP_VELOCITY
        isGrounded = false
    end
end
SafeKeyBind(Key.SPACE, DoJump)
SafeKeyBind(Key.F3, DoJump)

-- ===== MENU =====
-- Each row is one line of text: label on the left, current value after it.
local ROWS = {
    { section = "MOVEMENT" },
    { text = function() return "WASD: roll (hold)" end },
    { text = function() return "Space / F3: jump   " .. tostring(JUMP_VELOCITY) end },
    { text = function() return "F8: low gravity   " .. (lowGravity and "on" or "off") end },
    { section = "SPEED" },
    { text = function() return "F4 / F7: roll speed   " .. tostring(ROLL_STEPS[rollIndex]) end },
    { text = function() return "F1 / F9: time speed   " .. tostring(TIME_STEPS[timeIndex]) .. "x" end },
    { section = "OBJECTS" },
    { text = function() return "F5: clones   " .. tostring(#clones) end },
    { text = function() return "F2: camera follow   " .. (cameraFollow and "on" or "off") end },
    { section = "MENU" },
    { text = function() return "F6: show / hide" end },
    { text = function()
        return "F10: move menu   " .. (ALLOW_MENU_MOVE and CORNERS[menu.corner].name or "off")
    end },
    { section = "STATUS" },
    { text = function()
        return "Pumpkin: " .. ((foundPumpkin and foundPumpkin:IsValid()) and "ready" or "searching")
    end },
}

local function MakeText(tree, canvas, name, x, y, str, color)
    if not UIC.text or not tree or not canvas then return nil end
    local okL, label = pcall(function()
        return StaticConstructObject(UIC.text, tree, FName(name))
    end)
    if not okL or not label then return nil end
    pcall(function() label:SetText(FText(str or "")) end)
    pcall(function()
        label:SetColorAndOpacity({
            SpecifiedColor = { R = color[1], G = color[2], B = color[3], A = 1.0 },
            ColorUseRule = 0,
        })
    end)
    local okA, slot = pcall(function() return canvas:AddChild(label) end)
    if okA and slot then
        pcall(function() slot:SetPosition({ X = x, Y = y }) end)
    end
    return label
end

local function MakeBox(tree, canvas, name, x, y, w, h, rgba)
    if not UIC.border or not tree or not canvas then return nil end
    local okB, box = pcall(function()
        return StaticConstructObject(UIC.border, tree, FName(name))
    end)
    if not okB or not box then return nil end
    pcall(function()
        box:SetBrushColor({ R = rgba[1], G = rgba[2], B = rgba[3], A = rgba[4] or 1.0 })
    end)
    local okA, slot = pcall(function() return canvas:AddChild(box) end)
    if okA and slot then
        pcall(function() slot:SetPosition({ X = x, Y = y }) end)
        pcall(function() slot:SetSize({ X = w, Y = h }) end)
    end
    return box
end

local function RefreshMenu()
    if not menu.widget then return end
    for i, row in ipairs(ROWS) do
        local label = menu.labels[i]
        if row.text and label then
            local okT, t = pcall(row.text)
            if okT and t and menu.lastValue[i] ~= t then
                menu.lastValue[i] = t
                pcall(function() label:SetText(FText(t)) end)
            end
        end
    end
end

local function BuildMenu()
    local world = UEHelpers.GetWorld()
    local pc = GetPC()
    local lib = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
    UIC.user = StaticFindObject("/Script/UMG.UserWidget")
    UIC.canvas = StaticFindObject("/Script/UMG.CanvasPanel")
    UIC.text = StaticFindObject("/Script/UMG.TextBlock")
    UIC.border = StaticFindObject("/Script/UMG.Border")
    if not world or not pc or not pc:IsValid() or not lib
        or not UIC.user or not UIC.canvas or not UIC.text or not UIC.border then
        print("[PumpkinPatch] UI not ready yet, press F6 again\n")
        return false
    end

    local okC, widget = pcall(function() return lib:Create(world, UIC.user, pc) end)
    if not okC or not widget or not widget:IsValid() then
        print("[PumpkinPatch] widget create failed\n")
        return false
    end
    local okT, tree = pcall(function() return widget.WidgetTree end)
    if not okT or not tree then return false end
    local okP, canvas = pcall(function()
        return StaticConstructObject(UIC.canvas, tree, FName("PPCanvas"))
    end)
    if not okP or not canvas then return false end

    local totalH = TITLE_H + (#ROWS * ROW_H) + 16

    MakeBox(tree, canvas, "PPFrame", 0, 0, MENU_W, totalH, C_FRAME)
    MakeText(tree, canvas, "PPTitle", 20, 16, "Pumpkin Patch Mod Menu", C_ACCENT)

    menu.labels = {}
    menu.lastValue = {}
    for i, row in ipairs(ROWS) do
        local y = TITLE_H + (i - 1) * ROW_H + 8
        if row.section then
            MakeText(tree, canvas, "PPSec" .. i, 20, y, row.section, C_MUTED)
        else
            local okS, startText = pcall(row.text)
            menu.labels[i] = MakeText(tree, canvas, "PPLbl" .. i, 20, y,
                (okS and startText) or "", C_TEXT)
            if okS then menu.lastValue[i] = startText end
        end
    end

    pcall(function() tree.RootWidget = canvas end)
    pcall(function() widget:AddToViewport(10) end)
    pcall(function() widget:SetVisibility(2) end)
    menu.widget = widget
    menu.open = false
    return true
end

local function ApplyCorner()
    if not ALLOW_MENU_MOVE or not menu.widget then return end
    local c = CORNERS[menu.corner]
    local ok, err = pcall(function()
        menu.widget:SetPositionInViewport({ X = c.X, Y = c.Y }, true)
    end)
    if not ok then
        print("[PumpkinPatch] move failed: " .. tostring(err) .. "\n")
    end
end

local function ToggleMenu()
    ExecuteInGameThread(function()
        if menu.widget then
            local okV, valid = pcall(function() return menu.widget:IsValid() end)
            if not okV or not valid then
                menu.widget = nil
            end
        end
        if not menu.widget then
            if not BuildMenu() then return end
            ApplyCorner()
        end
        menu.open = not menu.open
        pcall(function() menu.widget:SetVisibility(menu.open and 0 or 2) end)
        RefreshMenu()
    end)
end
SafeKeyBind(Key.F6, ToggleMenu)

SafeKeyBind(Key.F10, function()
    if not ALLOW_MENU_MOVE then return end
    ExecuteInGameThread(function()
        menu.corner = (menu.corner % #CORNERS) + 1
        ApplyCorner()
    end)
end)

-- Menu values refresh once a second, only while open
LoopAsync(1000, function()
    if menu.open then
        ExecuteInGameThread(RefreshMenu)
    end
    return false
end)

-- Rocks: re-check streamed-in meshes once a minute, only while a pumpkin exists
LoopAsync(60000, function()
    ExecuteInGameThread(function()
        if foundPumpkin and foundPumpkin:IsValid() then
            EnableRockCollisions(FindAllOf("StaticMeshActor"))
        end
    end)
    return false
end)

-- ===== MAIN LOOP (16 ms) =====
LoopAsync(16, function()
    ExecuteInGameThread(function()
        if not foundPumpkin or not foundPumpkin:IsValid() then
            findCooldown = findCooldown - 1
            if findCooldown <= 0 then
                findCooldown = 30
                AutoFindPumpkin()
            end
            return
        end

        local pc = GetPC()
        if not pc or not pc:IsValid() or not pc.Pawn or not pc.Pawn:IsValid() then return end

        local pawn = pc.Pawn
        local rot = pc:GetControlRotation()
        local yawRad = math.rad(rot.Yaw)
        local fwdX = math.cos(yawRad)
        local fwdY = math.sin(yawRad)
        local rightX = -math.sin(yawRad)
        local rightY = math.cos(yawRad)

        local moveX = 0.0
        local moveY = 0.0
        if IsHeld("W") then moveX = moveX + fwdX; moveY = moveY + fwdY end
        if IsHeld("S") then moveX = moveX - fwdX; moveY = moveY - fwdY end
        if IsHeld("D") then moveX = moveX + rightX; moveY = moveY + rightY end
        if IsHeld("A") then moveX = moveX - rightX; moveY = moveY - rightY end

        local len = math.sqrt(moveX * moveX + moveY * moveY)
        if len > 0.0 then
            moveX = moveX / len
            moveY = moveY / len
        end

        local speed = ROLL_STEPS[rollIndex]

        -- 1. Horizontal move with slope step-up
        if moveX ~= 0.0 or moveY ~= 0.0 then
            local curLoc = foundPumpkin:K2_GetActorLocation()
            foundPumpkin:K2_SetActorLocation({ X = curLoc.X, Y = curLoc.Y, Z = curLoc.Z + 25.0 }, true, {}, false)

            local stepLoc = foundPumpkin:K2_GetActorLocation()
            foundPumpkin:K2_SetActorLocation({
                X = stepLoc.X + (moveX * speed),
                Y = stepLoc.Y + (moveY * speed),
                Z = stepLoc.Z
            }, true, {}, false)

            local spinDeg = (speed / PUMPKIN_RADIUS) * RAD_TO_DEG
            pcall(function()
                foundPumpkin:K2_AddActorWorldRotation({
                    Pitch = -moveX * spinDeg,
                    Yaw = 0.0,
                    Roll = moveY * spinDeg
                }, false, {}, false)
            end)
        end

        -- 2. Gravity and terrain snap
        local gravity = lowGravity and GRAVITY_LOW or GRAVITY_NORMAL
        local maxFall = lowGravity and MAX_FALL_LOW or MAX_FALL_NORMAL
        local preDropLoc = foundPumpkin:K2_GetActorLocation()
        local dropStep = isGrounded and -35.0 or verticalVel
        if not isGrounded then
            verticalVel = math.max(verticalVel - gravity, maxFall)
        end

        foundPumpkin:K2_SetActorLocation({
            X = preDropLoc.X,
            Y = preDropLoc.Y,
            Z = preDropLoc.Z + dropStep
        }, true, {}, false)

        local postDropLoc = foundPumpkin:K2_GetActorLocation()
        if dropStep < 0 and (postDropLoc.Z - (preDropLoc.Z + dropStep)) > 1.0 then
            verticalVel = 0.0
            isGrounded = true
        end

        -- 3. Camera follow
        if cameraFollow then
            local finalLoc = foundPumpkin:K2_GetActorLocation()
            pawn:K2_SetActorLocation({
                X = finalLoc.X - (fwdX * 260.0),
                Y = finalLoc.Y - (fwdY * 260.0),
                Z = finalLoc.Z + 100.0
            }, false, {}, false)
        end
    end)
    return false
end)
