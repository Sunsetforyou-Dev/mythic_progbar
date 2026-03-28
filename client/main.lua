local ESX = exports.es_extended:getSharedObject()

local mythic_action = {
    name = "",
    duration = 0,
    image = "",
    label = "",
    useWhileDead = false,
    canCancel = true,
    controlDisables = {
        disableMovement = false,
        disableCarMovement = false,
        disableMouse = false,
        disableCombat = false,
    },
    animation = nil,
    prop = nil,
}

local index = 0 -- เก็บ index ของหลอดโหลด
local loadData = {}

local function MergeActionTable(defaults, overrides)
    local merged = ESX.Table.Clone(defaults)

    if type(overrides) ~= "table" then
        return merged
    end

    for key, value in pairs(overrides) do
        if type(value) == "table" and type(merged[key]) == "table" then
            merged[key] = MergeActionTable(merged[key], value)
        else
            merged[key] = value
        end
    end

    return merged
end

local function FinalizeProgress(indexId)
    local state = loadData[indexId]
    if not state or state.finalized then
        return false
    end

    state.finalized = true
    state.finish = true

    ActionCleanup(indexId)

    SendNUIMessage({
        target = "hide",
        index = indexId
    })

    if state.finishCallback ~= nil then
        state.finishCallback(state.wasCancelled)
    end

    loadData[indexId] = nil
    return true
end

function Progress(action, finish)
    local data = MergeActionTable(mythic_action, action)
    local duration = tonumber(data.duration) or 0
    if duration < 0 then
        duration = 0
    end
    data.duration = duration

    if not IsEntityDead(PlayerPedId()) or data.useWhileDead then
        index = index + 1                             -- เมื่อมีการเรียกใช้ฟังชั่น มันจะมีการ + index เพิ่มขึ้นเรื่อยๆ
        local indexId = "loading_" .. tostring(index) -- สร้าง id ใหม่จาก index
        local image = data.image
        local startTime = GetGameTimer()

        loadData[indexId] = {
            finish = false,
            wasCancelled = false,
            finalized = false,
            isAnim = false,
            isProp = nil,
            startTime = startTime,
            endTime = startTime + duration,
            data = data,
            finishCallback = finish
        }

        if not image or image == "" then
            image = "nui://nc_inventory/html/img/assets/logo.png"
        else
            image = "nui://nc_inventory/html/img/items/" .. image .. ".png"
        end

        SendNUIMessage({
            target = "show",
            index = indexId,
            duration = duration / 1000,
            imageSrc = image,
        })

        CreateThread(function()
            while true do
                local state = loadData[indexId]
                if not state or state.finalized then
                    break
                end

                Wait(0)

                if IsControlJustPressed(0, 73) and state.data.canCancel then
                    state.wasCancelled = true
                    FinalizeProgress(indexId)
                    break
                end

                if state.wasCancelled then
                    FinalizeProgress(indexId)
                    break
                end

                if GetGameTimer() >= state.endTime then
                    state.finish = true
                    FinalizeProgress(indexId)
                    break
                end

                local playerPed = PlayerPedId()
                local stateData = state.data

                if not state.isAnim then
                    if stateData.animation ~= nil then
                        if stateData.animation.task ~= nil then
                            TaskStartScenarioInPlace(playerPed, stateData.animation.task, 0, true)
                        elseif stateData.animation.animDict ~= nil and stateData.animation.anim ~= nil then
                            if stateData.animation.flags == nil then
                                stateData.animation.flags = 1
                            end

                            if (DoesEntityExist(playerPed) and not IsEntityDead(playerPed)) then
                                LoadAnimDict(stateData.animation.animDict)
                                TaskPlayAnim(playerPed, stateData.animation.animDict, stateData.animation.anim,
                                    3.0, 1.0, -1, stateData.animation.flags, 0,
                                    false, false, false
                                )
                            end
                        end
                    end

                    state.isAnim = true
                end

                if not state.isProp and stateData.prop ~= nil and stateData.prop.model ~= nil then
                    local entityCoords = GetOffsetFromEntityInWorldCoords(playerPed, 0.0, 0.0, 0.0)
                    ESX.Game.SpawnLocalObject(stateData.prop.model, entityCoords, function(object)
                        local currentState = loadData[indexId]
                        if not currentState or currentState.finalized then
                            ESX.Game.DeleteObject(object)
                            return
                        end

                        if stateData.prop.bone == nil then
                            stateData.prop.bone = 60309
                        end

                        if stateData.prop.coords == nil then
                            stateData.prop.coords = { x = 0.0, y = 0.0, z = 0.0 }
                        end

                        if stateData.prop.rotation == nil then
                            stateData.prop.rotation = { x = 0.0, y = 0.0, z = 0.0 }
                        end

                        AttachEntityToEntity(object, playerPed,
                            GetPedBoneIndex(playerPed, stateData.prop.bone), stateData.prop.coords.x,
                            stateData.prop.coords.y, stateData.prop.coords.z, stateData.prop.rotation.x,
                            stateData.prop.rotation.y,
                            stateData.prop.rotation.z, true, true, false, true, 0, true
                        )

                        currentState.isProp = object
                    end)
                end

                DisableActions(stateData, playerPed)
            end
        end)

        return indexId
    end
end

exports("Progress", Progress)

RegisterNetEvent("mythic_progbar:client:progress")
AddEventHandler("mythic_progbar:client:progress", function(action, finish)
    Progress(action, finish)
end)

RegisterNetEvent("mythic_progbar:client:cancel")
AddEventHandler("mythic_progbar:client:cancel", function()
    local activeIndexes = {}

    for k, v in pairs(loadData) do
        if not v.finalized then
            activeIndexes[#activeIndexes + 1] = k
        end
    end

    for _, indexId in ipairs(activeIndexes) do
        local state = loadData[indexId]
        if state and not state.finalized then
            state.wasCancelled = true
            FinalizeProgress(indexId)
        end
    end
end)

function ActionCleanup(indexId)
    local state = loadData[indexId]
    if not state then
        return
    end

    local playerPed = PlayerPedId()
    ClearPedTasks(playerPed)
    local stateData = state.data or {}
    local animationData = stateData.animation

    if animationData and animationData.animDict and animationData.anim then
        StopAnimTask(playerPed, animationData.animDict, animationData.anim, 1.0)
    end

    if animationData and animationData.propTask then
        local playerCoords = GetEntityCoords(playerPed)
        local propTask = GetClosestObjectOfType(playerCoords.x, playerCoords.y, playerCoords.z,
            30.0,
            GetHashKey(animationData.propTask),
            false, false, false
        )
        ESX.Game.DeleteObject(propTask)
    end

    if state.isProp and DoesEntityExist(state.isProp) then
        DetachEntity(state.isProp, true, true)
        ESX.Game.DeleteObject(state.isProp)
        state.isProp = nil
    end
end

function LoadAnimDict(dict)
    while (not HasAnimDictLoaded(dict)) do
        RequestAnimDict(dict)
        Wait(5)
    end
end

function DisableActions(data, playerPed)
    local controlDisables = data.controlDisables or {}

    if controlDisables.disableMouse then
        DisableControlAction(0, 1, true)   -- LookLeftRight
        DisableControlAction(0, 2, true)   -- LookUpDown
        DisableControlAction(0, 106, true) -- VehicleMouseControlOverride
    end

    if controlDisables.disableMovement then
        DisableControlAction(0, 30, true) -- disable left/right
        DisableControlAction(0, 31, true) -- disable forward/back
        DisableControlAction(0, 36, true) -- INPUT_DUCK
        DisableControlAction(0, 21, true) -- disable sprint
    end

    if controlDisables.disableCarMovement then
        DisableControlAction(0, 63, true) -- veh turn left
        DisableControlAction(0, 64, true) -- veh turn right
        DisableControlAction(0, 71, true) -- veh forward
        DisableControlAction(0, 72, true) -- veh backwards
        DisableControlAction(0, 75, true) -- disable exit vehicle
    end

    if controlDisables.disableCombat then
        DisablePlayerFiring(playerPed, true) -- Disable weapon firing
        DisableControlAction(0, 24, true)    -- disable attack
        DisableControlAction(0, 25, true)    -- disable aim
        DisableControlAction(1, 37, true)    -- disable weapon select
        DisableControlAction(0, 47, true)    -- disable weapon
        DisableControlAction(0, 58, true)    -- disable weapon
        DisableControlAction(0, 140, true)   -- disable melee
        DisableControlAction(0, 141, true)   -- disable melee
        DisableControlAction(0, 142, true)   -- disable melee
        DisableControlAction(0, 143, true)   -- disable melee
        DisableControlAction(0, 263, true)   -- disable melee
        DisableControlAction(0, 264, true)   -- disable melee
        DisableControlAction(0, 257, true)   -- disable melee
    end
end
