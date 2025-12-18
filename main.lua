local AttractAnything = RegisterMod("AttractAnything", 1)
AttractAnything.VERSION = '1.0.3'
Isaac.ConsoleOutput("AttractAnything v" .. AttractAnything.VERSION .. " - Keye3Tuido\n")
AttractAnything.AttractList = {}

AttractAnything.PickupBlacklist = {
    {v=PickupVariant.PICKUP_THROWABLEBOMB},
    {v=PickupVariant.PICKUP_MEGACHEST},
    {v=PickupVariant.PICKUP_HAUNTEDCHEST},
    {v=PickupVariant.PICKUP_COLLECTIBLE},
    {v=PickupVariant.PICKUP_BROKEN_SHOVEL},
    {v=PickupVariant.PICKUP_SHOPITEM},
    {v=PickupVariant.PICKUP_BIGCHEST},
    {v=PickupVariant.PICKUP_TRINKET},
    {v=PickupVariant.PICKUP_TROPHY},
    {v=PickupVariant.PICKUP_BED},
    {v=PickupVariant.PICKUP_MOMSCHEST},
    {v=PickupVariant.PICKUP_COIN, s=CoinSubType.COIN_STICKYNICKEL},
    {v=PickupVariant.PICKUP_CHEST, s=ChestSubType.CHEST_OPENED},
    {v=PickupVariant.PICKUP_BOMBCHEST, s=ChestSubType.CHEST_OPENED},
    {v=PickupVariant.PICKUP_SPIKEDCHEST, s=ChestSubType.CHEST_OPENED},
    {v=PickupVariant.PICKUP_ETERNALCHEST, s=ChestSubType.CHEST_OPENED},
    {v=PickupVariant.PICKUP_MIMICCHEST, s=ChestSubType.CHEST_OPENED},
    {v=PickupVariant.PICKUP_OLDCHEST, s=ChestSubType.CHEST_OPENED},
    {v=PickupVariant.PICKUP_WOODENCHEST, s=ChestSubType.CHEST_OPENED},
    {v=PickupVariant.PICKUP_LOCKEDCHEST, s=ChestSubType.CHEST_OPENED}
}
function AttractAnything:IsBlacklistItem(pickup)
    local variant, subType = pickup.Variant, pickup.SubType
    for _, item in ipairs(self.PickupBlacklist) do
        if (not item.v or item.v == variant) and (not item.s or item.s == subType) then
            return true
        end
    end
    return false
end
function AttractAnything:IsInList(pickup)
    local variant, subType = pickup.Variant, pickup.SubType
    local timeout = pickup.Timeout >= 0
    return self.AttractList[variant] and self.AttractList[variant][subType] and self.AttractList[variant][subType][timeout]
end
function AttractAnything:AddList(pickup)
    if self:IsInList(pickup) then
        return 'Exists'
    end
    local variant, subType = pickup.Variant, pickup.SubType
    local timeout = pickup.Timeout >= 0
    self.AttractList[variant] = self.AttractList[variant] or {}
    self.AttractList[variant][subType] = self.AttractList[variant][subType] or {}
    local sprite = pickup:GetSprite()
    self.AttractList[variant][subType][timeout] = true
    return 'Added'
end
function AttractAnything:RemoveList(pickup)
    local variant, subType = pickup.Variant, pickup.SubType
    local timeout = pickup.Timeout >= 0
    if self:IsInList(pickup) then
        self.AttractList[variant][subType][timeout] = nil
        return 'Removed'
    end
    return 'NotFound'
end
AttractAnything.PickupSprites = {}
function AttractAnything:GetPickupSprite(pickup)
    local variant, subType = pickup.Variant, pickup.SubType
    self.PickupSprites[variant] = self.PickupSprites[variant] or {}
    if not self.PickupSprites[variant][subType] then
        local sprite = pickup:GetSprite()
        local newSprite = Sprite()
        newSprite:Load(sprite:GetFilename(), true)
        newSprite:Play(sprite:GetDefaultAnimationName(), true)
        self.PickupSprites[variant][subType] = newSprite
    end
    return self.PickupSprites[variant][subType]
end
AttractAnything:AddCallback(ModCallbacks.MC_POST_RENDER, function(self)
    if Isaac.GetFrameCount()&1==0 then return end
    for variant, subTypes in pairs(self.PickupSprites) do
        for subType, sprite in pairs(subTypes) do
            sprite:Update()
        end
    end
end)
AttractAnything:AddCallback(ModCallbacks.MC_POST_GAME_STARTED, function(self, isContinued)
    self.AttractList = {}
end)

local mousePosition = Vector.Zero
local mouseLeftPressed = false
local mouseLeftPressing = false
local mouseMiddlePressed = false
local mouseMiddlePressing = false
local mouseRightPressed = false
local mouseRightPressing = false
AttractAnything:AddCallback(ModCallbacks.MC_POST_RENDER, function(self)
    mousePosition = Isaac.WorldToRenderPosition(Input.GetMousePosition(true))+Game():GetRoom():GetRenderScrollOffset()
    if Game():GetRoom():IsMirrorWorld() then
        mousePosition.X = Isaac.GetScreenWidth() - mousePosition.X
    end
    mouseLeftPressed = mouseLeftPressing
    mouseLeftPressing = Input.IsMouseBtnPressed(Mouse.MOUSE_BUTTON_LEFT)
    mouseMiddlePressed = mouseMiddlePressing
    mouseMiddlePressing = Input.IsMouseBtnPressed(Mouse.MOUSE_BUTTON_MIDDLE)
    mouseRightPressed = mouseRightPressing
    mouseRightPressing = Input.IsMouseBtnPressed(Mouse.MOUSE_BUTTON_RIGHT)
end)

local function IsMouseOverPickup(pickup, renderOffset)
    local renderPos = Isaac.WorldToRenderPosition(pickup.Position+pickup.PositionOffset) + renderOffset
    local sprite = pickup:GetSprite()
    local range = pickup.Size * sprite.Scale:Length()/2
    return renderPos:Distance(mousePosition) <= range
end

local mouseOverAnyPickup = false
local lastLeftClickedPickupInitSeed = nil
local lastMiddleClickedPickupInitSeed = nil
local lastRightClickedPickupInitSeed = nil
AttractAnything:AddCallback(ModCallbacks.MC_POST_PICKUP_RENDER, function(self, pickup, renderOffset)
    local mouseOverPickup = IsMouseOverPickup(pickup, renderOffset)
    if mouseOverPickup and not self:IsBlacklistItem(pickup) then
        mouseOverAnyPickup = true
        local tmpsprite = self:GetPickupSprite(pickup)
        local ori_scale = Vector(tmpsprite.Scale.X, tmpsprite.Scale.Y)
        tmpsprite.Scale = ori_scale * 1.2
        tmpsprite:Render(Isaac.WorldToRenderPosition(pickup.Position+pickup.PositionOffset) + renderOffset)
        tmpsprite.Scale = ori_scale
        if not mouseMiddlePressed and mouseMiddlePressing then
            lastMiddleClickedPickupInitSeed = pickup.InitSeed
        elseif mouseMiddlePressed and not mouseMiddlePressing and lastMiddleClickedPickupInitSeed == pickup.InitSeed then
            self:RemoveList(pickup)
        end
        if not mouseRightPressed and mouseRightPressing then
            lastRightClickedPickupInitSeed = pickup.InitSeed
        elseif mouseRightPressed and not mouseRightPressing and lastRightClickedPickupInitSeed == pickup.InitSeed then
            self:AddList(pickup)
        end
    end
end)
AttractAnything:AddCallback(ModCallbacks.MC_POST_RENDER, function(self)
    if not mouseOverAnyPickup then
        lastLeftClickedPickupInitSeed = nil
        lastMiddleClickedPickupInitSeed = nil
        lastRightClickedPickupInitSeed = nil
    end
    mouseOverAnyPickup = false
end)

local function FindNearestPlayer(position)
    local nearestPlayer = Isaac.GetPlayer()
    local nearestDistance = math.huge
    for i = 1, Game():GetNumPlayers() do
        local player = Isaac.GetPlayer(i-1)
        if not player.Parent then
            local distance = (player.Position+player.PositionOffset):Distance(position)
            if distance < nearestDistance then
                nearestDistance = distance
                nearestPlayer = player
            end
        end
    end
    return nearestPlayer
end
local isButtonSlashPressed = false
AttractAnything:AddCallback(ModCallbacks.MC_POST_RENDER, function(self)
    isButtonSlashPressed = false
    for i = 1, Game():GetNumPlayers() do
        local player = Isaac.GetPlayer(i-1)
        if Input.IsButtonPressed(Keyboard.KEY_SLASH, player.ControllerIndex) then
            isButtonSlashPressed = true
            break
        end
    end
end)
local PlayerHash2LastPosition = {}
AttractAnything:AddCallback(ModCallbacks.MC_POST_PLAYER_UPDATE, function(self, player)
    local hash = GetPtrHash(player)
    if isButtonSlashPressed and PlayerHash2LastPosition[hash] then
        player.Position = PlayerHash2LastPosition[hash].Position
        player.PositionOffset = PlayerHash2LastPosition[hash].PositionOffset
    end
    PlayerHash2LastPosition[hash] = {Position=player.Position, PositionOffset=player.PositionOffset}
end)
AttractAnything:AddCallback(ModCallbacks.MC_POST_PICKUP_UPDATE, function(self, pickup)
    if isButtonSlashPressed and self:IsInList(pickup) then
        local pickupPos = pickup.Position + pickup.PositionOffset
        local player = FindNearestPlayer(pickupPos)
        local playerPos = player.Position + player.PositionOffset
        pickup.EntityCollisionClass = EntityCollisionClass.ENTCOLL_PLAYERONLY
        pickup.GridCollisionClass = EntityGridCollisionClass.GRIDCOLL_NONE
        if pickupPos:Distance(playerPos) > player.Size then
            local vec = (playerPos - pickupPos)
            pickup.Velocity = 40*vec:Normalized()
        end
    end
end)
AttractAnything:AddCallback(ModCallbacks.MC_POST_GAME_STARTED, function(self)
    PlayerHash2LastPosition = {}
end)

local watch = Sprite()
watch:Load('gfx/005.100_collectible.anm2', false)
watch:ReplaceSpritesheet(1, Isaac.GetItemConfig():GetCollectible(CollectibleType.COLLECTIBLE_STOP_WATCH).GfxFileName)
watch:LoadGraphics()
watch.Scale = 0.3 * Vector.One
watch:Play('Idle', true)
AttractAnything.SmallSpritesVariants = {
    [PickupVariant.PICKUP_HEART] = true,
    [PickupVariant.PICKUP_COIN] = true,
    [PickupVariant.PICKUP_KEY] = true,
    [PickupVariant.PICKUP_BOMB] = true,
    [PickupVariant.PICKUP_POOP] = true,
    [PickupVariant.PICKUP_GRAB_BAG] = true,
    [PickupVariant.PICKUP_PILL] = true,
    [PickupVariant.PICKUP_LIL_BATTERY] = true,
    [PickupVariant.PICKUP_TAROTCARD] = true
}
local lastLeftClickedSprite = nil
local mouseOverAnySprite = false
function AttractAnything:RenderAttractList()
    local screenWidth, screenHeight = Isaac.GetScreenWidth(), Isaac.GetScreenHeight()
    local left, right, top, bottom = screenWidth/8, screenWidth*7/8, screenHeight/8, screenHeight*7/8
    local x, y = left, top
    for variant, subTypes in pairs(self.AttractList) do
        for subType, timeouts in pairs(subTypes) do
            for timeout, val in pairs(timeouts) do
                if val then
                    local sprite = self:GetPickupSprite({Variant=variant, SubType=subType})
                    local ori_scale = Vector(sprite.Scale.X, sprite.Scale.Y)
                    local isSmallSprite = self.SmallSpritesVariants[variant] or false
                    if not isSmallSprite then
                        sprite.Scale = ori_scale * 0.7
                    end
                    sprite:Render(Vector(x, y))
                    sprite.Scale = ori_scale
                    if timeout then
                        watch:Render(Vector(x + 4, y + 4))
                    end
                    local text = tostring(variant)..'.'..tostring(subType)
                    Isaac.RenderScaledText(text, x - Isaac.GetTextWidth(text)/4, y, .5, .5, 1, 1, 1, 1)
                    if mousePosition:Distance(Vector(x,y))<=10 then
                        mouseOverAnySprite = true
                        if not mouseLeftPressed and mouseLeftPressing then
                            lastLeftClickedSprite = {Variant=variant, SubType=subType, Timeout=timeout and 1 or -1}
                        elseif mouseLeftPressed and not mouseLeftPressing and lastLeftClickedSprite and lastLeftClickedSprite.Variant == variant and lastLeftClickedSprite.SubType == subType and lastLeftClickedSprite.Timeout == (timeout and 1 or -1) then
                            self:RemoveList(lastLeftClickedSprite)
                        end
                    end
                    x = x + 20
                    if x > right then
                        x = left
                        y = y + 20
                    end
                end
            end
        end
    end
end

AttractAnything:AddCallback(ModCallbacks.MC_POST_RENDER, function(self)
    if not Game():IsPaused() then return end
    local IsMapPressed = false
    for i = 1, Game():GetNumPlayers() do
        local player = Isaac.GetPlayer(i-1)
        if Input.IsActionPressed(ButtonAction.ACTION_MAP, player.ControllerIndex) then
            IsMapPressed = true
            break
        end
    end
    if not IsMapPressed then return end
    self:RenderAttractList()
end)

AttractAnything:AddCallback(ModCallbacks.MC_POST_RENDER, function(self)
    if not mouseOverAnySprite then
        lastLeftClickedSprite = nil
    end
    mouseOverAnySprite = false
end)