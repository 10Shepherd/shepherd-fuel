-- Posts to a staff-only Discord channel. The URL is a secret: it is only read from the convar and never logged.

local CONVAR = 'shepherd_fuel_log_webhook'
local SEND_INTERVAL_MS = 3000
local POST_TIMEOUT_MS = 15000
local MAX_BACKLOG = 200
local MAX_EMBEDS = 10 -- Discord's limit per message
local MAX_MESSAGE = 5500 -- Discord allows 6000 characters over all embeds of a message
local MAX_TRIES = 3

local COLORS = { green = 5763719, red = 15548997, orange = 15105570, blue = 3447003 }

local backlog = {} -- embeds, already encoded
local running = false
local url = GetConvar(CONVAR, '')

if url ~= '' and not url:match('^https://discord%.com/api/webhooks/%d+/[%w_%-]+$')
    and not url:match('^https://discordapp%.com/api/webhooks/%d+/[%w_%-]+$') then
    url = ''
    print(('^1[error]^7 %s is not a Discord webhook URL: nothing is posted to Discord'):format(CONVAR))
end

-- Players choose their names and texts: no colour codes, control characters or markdown.
local function escape(value, maxLength)
    local text = tostring(value):gsub('%^%d', ''):gsub('%c', ' ')
    if not utf8.len(text) then
        text = text:gsub('[\128-\255]', '?') -- Discord refuses the whole message otherwise
    end
    maxLength = maxLength or 200
    if utf8.len(text) > maxLength then
        text = text:sub(1, utf8.offset(text, maxLength + 1) - 1) .. '...'
    end
    return (text:gsub('([\\`*_~|>#%[%]()@<])', '\\%1'))
end

local function post(embeds)
    local pending, settled = promise.new(), false

    local function settle(status, wait)
        if not settled then
            settled = true
            pending:resolve({ status = status, wait = wait })
        end
    end

    -- allowed_mentions: names and mentions in a post ping nobody
    local body = ('{"username":%s,"allowed_mentions":{"parse":[]},"embeds":[%s]}'):format(
        json.encode(Config.StaffLog.username),
        table.concat(embeds, ',')
    )
    PerformHttpRequest(url, function(status, _, headers)
        local wait = 0
        for name, value in pairs(type(headers) == 'table' and headers or {}) do
            if tostring(name):lower() == 'retry-after' then
                wait = tonumber(value) or 0
            end
        end
        settle(tonumber(status) or 0, math.min(wait, 60))
    end, 'POST', body, { ['Content-Type'] = 'application/json' })
    SetTimeout(POST_TIMEOUT_MS, function()
        settle(0, 0)
    end)

    local result = Citizen.Await(pending)
    return result.status, result.wait
end

local function send()
    while #backlog > 0 do
        local embeds, size = {}, 0
        while backlog[1] and #embeds < MAX_EMBEDS and (#embeds == 0 or size + #backlog[1] <= MAX_MESSAGE) do
            size = size + #backlog[1]
            embeds[#embeds + 1] = table.remove(backlog, 1)
        end

        for try = 1, MAX_TRIES do
            local status, wait = post(embeds)
            if status >= 200 and status < 300 then
                break
            end
            local retry = status == 429 or status == 0 or status >= 500
            if not retry or try == MAX_TRIES then
                print(('^3[warn]^7 the staff log could not be posted to Discord (HTTP %d)'):format(status))
                break
            end
            Wait(math.ceil(math.max(wait, 2 * try) * 1000))
        end
        Wait(SEND_INTERVAL_MS)
    end
end

-- fields: { name, value } pairs, with values already escaped. Doesn't yield.
local function enqueue(title, color, fields)
    local list = {}
    for i, field in ipairs(fields) do
        list[i] = { name = field[1], value = field[2], inline = true }
    end
    if #backlog >= MAX_BACKLOG then
        table.remove(backlog, 1)
    end
    backlog[#backlog + 1] = json.encode({
        title = title,
        color = color,
        fields = #list > 0 and list or nil,
        timestamp = os.date('!%Y-%m-%dT%H:%M:%SZ'),
    })
    if not running then
        running = true
        CreateThread(function()
            Wait(500)
            local ok, err = pcall(send)
            running = false
            if not ok then
                print(('^1[error]^7 the staff log failed: %s'):format(tostring(err)))
            end
        end)
    end
end

local function playerLabel(src, name)
    local discord = GetPlayerIdentifierByType(src, 'discord')
    local id = discord and discord:match('^discord:(%d+)$')
    return ('%s (#%s)%s'):format(escape(name or GetPlayerName(src) or '?', 64), src, id and (' <@%s>'):format(id) or '')
end

local TITLES = {
    refuelled = { 'Vehicle refuelled', COLORS.green },
    jerryCanFilled = { 'Jerry can filled', COLORS.blue },
    jerryCanPoured = { 'Jerry can poured into a vehicle', COLORS.blue },
    siphoned = { 'Fuel siphoned', COLORS.orange },
    engineFire = { 'Fire while refuelling', COLORS.red },
    setFuel = { 'Fuel set by staff', COLORS.orange },
}

local MODES = { pump = 'refuelled', can = 'jerryCanPoured', siphon = 'siphoned' }

local function add(fields, name, value)
    if value then fields[#fields + 1] = { name, value } end
end

local function log(kind, source, info)
    local fields = { { 'Player', playerLabel(source) } }
    local vehicle = info.vehicle

    if vehicle and DoesEntityExist(vehicle) then
        local plate = tostring(GetVehicleNumberPlateText(vehicle) or ''):match('^%s*(.-)%s*$')
        local record = Ledger.track(vehicle)

        add(fields, 'Plate', plate ~= '' and escape(plate, 16))
        add(fields, 'Level now', record and ('%d%%'):format(math.floor(record.fuel + 0.5)))
    end

    add(fields, 'Amount', info.amount and escape(info.amount))
    add(fields, 'Station', info.station and escape(info.station.label))

    enqueue(TITLES[kind][1], TITLES[kind][2], fields)
end

-- kind is a key of Config.StaffLog.events. info = { vehicle, station, amount }, all optional.
-- Never throws: a problem in here mustn't stop the refuelling loop.
function StaffLog(kind, source, info)
    if url == '' or not Config.StaffLog.events[kind] then return end

    local ok, err = pcall(log, kind, source, info)
    if not ok then print(('^1[error]^7 the staff log failed: %s'):format(tostring(err))) end
end

-- A refuel, pour or siphon that ended, whether it was finished or stopped early
function StaffLogSession(session, reason)
    local isFire = reason == 'fire'
    if session.delivered < 0.05 and not isFire then return end

    local request = session.request

    StaffLog(isFire and 'engineFire' or MODES[request.mode], session.source, {
        vehicle = session.vehicle,
        station = request.mode == 'pump' and Fuel.stations[request.station] or nil,
        amount = ('%.1f %s %s'):format(session.delivered, session.profile.fuel.unit, session.profile.fuel.label),
    })
end
