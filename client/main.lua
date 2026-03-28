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
    animation = {
        animDict = nil,
        anim = nil,
        flags = 0,
        task = nil,
        propTask = nil,
    },
    prop = {
        model = nil,
        bone = nil,
        coords = { x = 0.0, y = 0.0, z = 0.0 },
        rotation = { x = 0.0, y = 0.0, z = 0.0 },
    },
}

local index = 0 -- เก็บ index ของหลอดโหลด
local loadData = {}

function Progress(action, finish)
    local data = ESX.Table.Clone(mythic_action)
    data = action

    if not IsEntityDead(PlayerPedId()) or data.useWhileDead then
        index = index + 1                             -- เมื่อมีการเรียกใช้ฟังชั่น มันจะมีการ + index เพิ่มขึ้นเรื่อยๆ
        local indexId = "loading_" .. tostring(index) -- สร้าง id ใหม่จาก index
        local image = data.image
        loadData[indexId] = { finish = false, wasCancelled = false, isAnim = false, isProp = nil, data = data }

        if not image then
            image = "nui://nc_inventory/html/img/assets/logo.png"
        else
            image = "nui://nc_inventory/html/img/items/" .. image .. ".png"
        end

        SendNUIMessage({
            target = "show",
            index = indexId,
            duration = data.duration / 1000,
            imageSrc = image,
        })

        CreateThread(function()
            while not loadData[indexId].finish do
                Wait(0)

                if IsControlJustPressed(0, 73) and data.canCancel then
                    TriggerEvent("mythic_progbar:client:cancel", indexId)
                end

                if loadData[indexId].wasCancelled then
                    break
                end

                local playerPed = PlayerPedId()

                if not loadData[indexId].isAnim then
                    if data.animation ~= nil then
                        if data.animation.task ~= nil then
                            TaskStartScenarioInPlace(playerPed, data.animation.task, 0, true)
                        elseif data.animation.animDict ~= nil and data.animation.anim ~= nil then
                            if data.animation.flags == nil then
                                data.animation.flags = 1
                            end

                            if (DoesEntityExist(playerPed) and not IsEntityDead(playerPed)) then
                                LoadAnimDict(data.animation.animDict)
                                TaskPlayAnim(playerPed, data.animation.animDict, data.animation.anim,
                                    3.0, 1.0, -1, data.animation.flags, 0,
                                    false, false, false
                                )
                            end
                        else
                            TaskStartScenarioInPlace(playerPed, 'PROP_HUMAN_BUM_BIN', 0, true)
                        end
                    end

                    loadData[indexId].isAnim = true
                end
                if not loadData[indexId].isProp and data.prop ~= nil and data.prop.model ~= nil then
                    local entityCoords = GetOffsetFromEntityInWorldCoords(playerPed, 0.0, 0.0, 0.0)
                    ESX.Game.SpawnLocalObject(data.prop.model, entityCoords, function(object)
                        if data.prop.bone == nil then
                            data.prop.bone = 60309
                        end

                        if data.prop.coords == nil then
                            data.prop.coords = { x = 0.0, y = 0.0, z = 0.0 }
                        end

                        if data.prop.rotation == nil then
                            data.prop.rotation = { x = 0.0, y = 0.0, z = 0.0 }
                        end

                        AttachEntityToEntity(object, playerPed,
                            GetPedBoneIndex(playerPed, data.prop.bone), data.prop.coords.x,
                            data.prop.coords.y, data.prop.coords.z, data.prop.rotation.x, data.prop.rotation.y,
                            data.prop.rotation.z, true, true, false, true, 0, true
                        )

                        loadData[indexId].isProp = object
                    end)
                end

                DisableActions(data, playerPed)
            end
            if finish ~= nil then
                finish(loadData[indexId].wasCancelled)
            end
            loadData[indexId] = nil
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
    for k, v in pairs(loadData) do
        if v.finish == false then
            loadData[k].wasCancelled = true

            ActionCleanup(k)

            SendNUIMessage({
                target = "hide",
                index = k
            })
        end
    end
end)

function ActionCleanup(indexId)
    local playerPed = PlayerPedId()
    ClearPedTasks(playerPed)
    StopAnimTask(playerPed, loadData[indexId].data.animDict, loadData[indexId].data.anim, 1.0)

    if loadData[indexId].data.animation and loadData[indexId].data.animation.propTask then
        local playerCoords = GetEntityCoords(playerPed)
        local propTask = GetClosestObjectOfType(playerCoords.x, playerCoords.y, playerCoords.z,
            30.0,
            GetHashKey(loadData[indexId].data.animation.propTask),
            false, false, false
        )
        ESX.Game.DeleteObject(propTask)
    end
    if loadData[indexId].isProp then
        DetachEntity(loadData[indexId].isProp, true, true)
        ESX.Game.DeleteObject(loadData[indexId].isProp)
    end
end

function LoadAnimDict(dict)
    while (not HasAnimDictLoaded(dict)) do
        RequestAnimDict(dict)
        Wait(5)
    end
end

function DisableActions(data, playerPed)
    if data.controlDisables.disableMouse then
        DisableControlAction(0, 1, true)   -- LookLeftRight
        DisableControlAction(0, 2, true)   -- LookUpDown
        DisableControlAction(0, 106, true) -- VehicleMouseControlOverride
    end

    if data.controlDisables.disableMovement then
        DisableControlAction(0, 30, true) -- disable left/right
        DisableControlAction(0, 31, true) -- disable forward/back
        DisableControlAction(0, 36, true) -- INPUT_DUCK
        DisableControlAction(0, 21, true) -- disable sprint
    end

    if data.controlDisables.disableCarMovement then
        DisableControlAction(0, 63, true) -- veh turn left
        DisableControlAction(0, 64, true) -- veh turn right
        DisableControlAction(0, 71, true) -- veh forward
        DisableControlAction(0, 72, true) -- veh backwards
        DisableControlAction(0, 75, true) -- disable exit vehicle
    end

    if data.controlDisables.disableCombat then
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

RegisterNUICallback("actionFinish", function(data, cb)
    loadData[data.index].finish = true
    ActionCleanup(data.index)
end)
