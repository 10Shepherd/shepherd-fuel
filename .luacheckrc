-- luacheck configuration: https://luacheck.readthedocs.io
std = 'lua54'
max_line_length = 160

-- Tables this resource shares between its own files.
globals = { 'Config', 'Fuel', 'JerryCan', 'Ledger', 'Refuel', 'Sessions', 'Snapshot', 'StaffLog',
    'StaffLogSession', 'State', 'VehicleClasses' }

-- FiveM and ox_lib globals the resource uses. Add new ones here, so typos in native names are still caught.
read_globals = {
    'Citizen', 'GetPlayerIdentifierByType', 'GetPlayerName', 'GetVehicleNumberPlateText', 'PerformHttpRequest', 'promise',
    'AddBlipForCoord', 'AddEventHandler', 'AddExplosion', 'AddStateBagChangeHandler',
    'AddTextComponentSubstringPlayerName', 'BeginTextCommandSetBlipName', 'ClearPedTasks',
    'CreateObjectNoOffset', 'CreateThread', 'DeleteEntity', 'DeleteResourceKvp', 'DoesEntityExist',
    'DoesPlayerExist', 'EndTextCommandSetBlipName', 'Entity', 'FreezeEntityPosition', 'GetAmmoInPedWeapon',
    'GetConvar', 'GetEntityBoneIndexByName', 'GetEntityCoords', 'GetEntityFromStateBagName',
    'GetEntityHealth', 'GetEntityModel', 'GetEntityRoutingBucket', 'GetEntityType', 'GetEntityVelocity',
    'GetGamePool', 'GetGameTimer', 'GetIsVehicleEngineRunning', 'GetMaxAmmo', 'GetModelDimensions',
    'GetOffsetFromEntityGivenWorldCoords', 'GetOffsetFromEntityInWorldCoords', 'GetPedInVehicleSeat',
    'GetPlayerPed', 'GetPlayerRoutingBucket', 'GetPlayers', 'GetResourceKvpString', 'GetSelectedPedWeapon',
    'GetVehicleFuelLevel', 'GetVehiclePedIsIn', 'GetVehiclePetrolTankHealth', 'GetVehicleType',
    'GetWorldPositionOfEntityBone', 'GiveWeaponToPed', 'HasPedGotWeapon', 'IsEntityAVehicle', 'IsEntityDead',
    'NetworkGetEntityFromNetworkId', 'NetworkGetEntityIsNetworked', 'NetworkGetEntityOwner',
    'NetworkGetNetworkIdFromEntity', 'PlaceObjectOnGroundProperly', 'RegisterNetEvent', 'RemoveBlip',
    'SetAmmoInClip', 'SetBlipAsShortRange', 'SetBlipColour', 'SetBlipScale', 'SetBlipSprite', 'SetConvar',
    'SetEntityHeading', 'SetFuelConsumptionState', 'SetModelAsNoLongerNeeded', 'SetPedAmmo', 'SetResourceKvp',
    'SetTimeout', 'SetVehicleEngineOn', 'SetVehicleFuelLevel', 'TaskFollowNavMeshToCoord',
    'TaskTurnPedToFaceCoord', 'TriggerClientEvent', 'TriggerServerEvent', 'Wait', 'cache', 'exports', 'joaat',
    'json', 'lib', 'locale', 'source', 'vec2', 'vec3', 'vec4',
}

-- fxmanifest.lua is a declarative DSL, not normal Lua.
files['fxmanifest.lua'] = { allow_defined_top = true, ignore = { '1' } }
