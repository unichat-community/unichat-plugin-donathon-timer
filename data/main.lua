--[[
 * Copyright (c) 2025 Voguh
 *
 * This program and the accompanying materials are made
 * available under the terms of the Eclipse Public License 2.0
 * which is available at https://www.eclipse.org/legal/epl-2.0/
 *
 * SPDX-License-Identifier: EPL-2.0
]]

---@type UniChatLogger
local logger = require("unichat:logger");
---@type UniChatStrings
local strings = require("unichat:strings");
---@type UniChatTime
local time = require("unichat:time");

local STATUS_KEY = "status";
local POINTS_KEY = "points";
local SECONDS_KEY = "seconds";
local STARTED_AT_KEY = "started_at";
local PAUSE_KEY = "pause_timestamp";
local RUNNING_STATUS = "RUNNING";
local PAUSED_STATUS = "PAUSED";
local STOPPED_STATUS = "STOPPED";

local IS_DOUBLE_MODE_KEY = "is_double_mode";

--[[ ====================================================================== ]]--

local PARAMS = {
    sponsorship_points_threshold = { default = 1, min = 1 },
    sponsorship_points_to_add = { default = 1, min = 0 },
    twitch_bits_points_threshold = { default = 100, min = 1 },
    twitch_bits_points_to_add = { default = 1, min = 0 },
    donate_points_threshold = { default = 7, min = 1 },
    donate_points_to_add = { default = 1, min = 0 },

    sponsorship_minutes_threshold = { default = 1, min = 1 },
    sponsorship_minutes_to_add = { default = 5, min = 0 },
    twitch_bits_minutes_threshold = { default = 100, min = 1 },
    twitch_bits_minutes_to_add = { default = 7, min = 0 },
    donate_minutes_threshold = { default = 1, min = 1 },
    donate_minutes_to_add = { default = 1, min = 0 },
};

local ALIASES = {
    spt = "sponsorship_points_threshold",
    spta = "sponsorship_points_to_add",
    tbpt = "twitch_bits_points_threshold",
    tbpta = "twitch_bits_points_to_add",
    dpt = "donate_points_threshold",
    dpta = "donate_points_to_add",
    smt = "sponsorship_minutes_threshold",
    smta = "sponsorship_minutes_to_add",
    tbmt = "twitch_bits_minutes_threshold",
    tbmta = "twitch_bits_minutes_to_add",
    dmt = "donate_minutes_threshold",
    dmta = "donate_minutes_to_add",
};

local values = {};
for key, param in pairs(PARAMS) do
    values[key] = param.default;
end

local is_double_mode = false;

--[[ ====================================================================== ]]--

local total_points = 0;
local total_seconds = 0;

local SETTING_PREFIX = __PLUGIN_NAME .. ":";

--[[ ====================================================================== ]]--

---@param event UniChatEvent
local function on_event(event)
    local seconds = 0;
    local points = 0;
    local is_manual_add = false;
    local minutes_factor = is_double_mode and 2 or 1;

    if UniChatAPI:get_userstore_item(STATUS_KEY) == RUNNING_STATUS then
        local started_at = math.tointeger(UniChatAPI:get_userstore_item(STARTED_AT_KEY));
        if started_at ~= nil and time:now() >= started_at + total_seconds * 1000 then
            UniChatAPI:set_userstore_item(STATUS_KEY, STOPPED_STATUS);
        end
    end

    local is_active = UniChatAPI:get_userstore_item(STATUS_KEY) ~= STOPPED_STATUS;

    if event.type == "unichat:userstore_update" then
        ---@type UniChatUserstoreUpdateEventPayload
        local data = event.data;

        if data.value == nil or data.key:sub(1, #SETTING_PREFIX) ~= SETTING_PREFIX then
            return;
        end

        local key = data.key:sub(#SETTING_PREFIX + 1);
        local param = PARAMS[key];
        local value = math.tointeger(data.value);
        if param ~= nil and value ~= nil and value >= param.min then
            values[key] = value;
        end
    elseif event.type == "unichat:donate" and is_active then
        ---@type UniChatDonateEventPayload
        local data = event.data;

        if data.platform == "youtube" then
            points = math.floor(data.value / values.donate_points_threshold) * values.donate_points_to_add;
            seconds = math.floor(data.value / values.donate_minutes_threshold) * values.donate_minutes_to_add * minutes_factor * 60;
        end
    elseif event.type == "unichat:cheer" and is_active then
        ---@type UniChatCheerEventPayload
        local data = event.data;

        if data.platform == "twitch" then
            points = math.floor(data.value / values.twitch_bits_points_threshold) * values.twitch_bits_points_to_add;
            seconds = math.floor(data.value / values.twitch_bits_minutes_threshold) * values.twitch_bits_minutes_to_add * minutes_factor * 60;
        end
    elseif event.type == "unichat:sponsor" and is_active then
        ---@type UniChatSponsorEventPayload
        local data = event.data;

        points = math.floor(1 / values.sponsorship_points_threshold) * values.sponsorship_points_to_add;
        seconds = math.floor(1 / values.sponsorship_minutes_threshold) * values.sponsorship_minutes_to_add * minutes_factor * 60;
    elseif event.type == "unichat:sponsor_gift" and is_active then
        ---@type UniChatSponsorGiftEventPayload
        local data = event.data;

        points = math.floor(data.count / values.sponsorship_points_threshold) * values.sponsorship_points_to_add;
        seconds = math.floor(data.count / values.sponsorship_minutes_threshold) * values.sponsorship_minutes_to_add * minutes_factor * 60;
    elseif event.type == "unichat:message" then
        ---@type UniChatMessageEventPayload
        local data = event.data;

        if data.authorType == "MODERATOR" or data.authorType == "BROADCASTER" then
            local args = strings:split(data.messageText, " ");

            if args[1] == "!donathon" then
                local cmd = args[2];

                if cmd == "begin" and data.authorType == "BROADCASTER" then
                    if UniChatAPI:get_userstore_item(STATUS_KEY) ~= STOPPED_STATUS then
                        UniChatAPI:notify("Donathon timer is already running. Please reset it before starting a new one.");
                        return;
                    end

                    total_points = 0;
                    total_seconds = 3 * 60 * 60;
                    UniChatAPI:set_userstore_item(POINTS_KEY, tostring(total_points));
                    UniChatAPI:set_userstore_item(SECONDS_KEY, tostring(total_seconds));
                    UniChatAPI:set_userstore_item(STARTED_AT_KEY, tostring(time:now()));
                    UniChatAPI:set_userstore_item(STATUS_KEY, RUNNING_STATUS);
                    UniChatAPI:notify("Donathon timer started with 3 hours!");
                    return;
                elseif cmd == "reset" and data.authorType == "BROADCASTER" then
                    UniChatAPI:set_userstore_item(POINTS_KEY, nil);
                    UniChatAPI:set_userstore_item(SECONDS_KEY, nil);
                    UniChatAPI:set_userstore_item(STARTED_AT_KEY, nil);
                    UniChatAPI:set_userstore_item(PAUSE_KEY, nil);
                    UniChatAPI:set_userstore_item(STATUS_KEY, STOPPED_STATUS);
                    total_points = 0;
                    total_seconds = 0;
                    UniChatAPI:notify("Donathon timer reset.");
                    return;
                elseif cmd == "pause" then
                    if UniChatAPI:get_userstore_item(STATUS_KEY) ~= RUNNING_STATUS then
                        UniChatAPI:notify("Donathon timer is not running.");
                        return;
                    end

                    UniChatAPI:set_userstore_item(PAUSE_KEY, tostring(time:now()));
                    UniChatAPI:set_userstore_item(STATUS_KEY, PAUSED_STATUS);
                    UniChatAPI:notify("Donathon timer paused.");
                    return;
                elseif cmd == "resume" then
                    if UniChatAPI:get_userstore_item(STATUS_KEY) ~= PAUSED_STATUS then
                        UniChatAPI:notify("Donathon timer is not paused.");
                        return;
                    end

                    local pause_timestamp = math.tointeger(UniChatAPI:get_userstore_item(PAUSE_KEY));
                    if pause_timestamp == nil then
                        UniChatAPI:notify("Donathon timer is not paused.");
                        return;
                    end

                    seconds = math.floor((time:now() - pause_timestamp) / 1000);

                    UniChatAPI:set_userstore_item(PAUSE_KEY, nil);
                    UniChatAPI:set_userstore_item(STATUS_KEY, RUNNING_STATUS);
                    UniChatAPI:notify("Donathon timer resumed.");
                elseif cmd == "double" then
                    is_double_mode = not is_double_mode;
                    UniChatAPI:set_userstore_item(IS_DOUBLE_MODE_KEY, tostring(is_double_mode));
                    UniChatAPI:notify("Donathon timer double mode " .. (is_double_mode and "enabled." or "disabled."));
                    return;
                elseif cmd == "set" then
                    local sub_cmd = args[3];
                    if sub_cmd == nil or strings:is_empty(sub_cmd) then
                        UniChatAPI:notify("Invalid set command. Usage: !donathon set <element> <value>");
                        return;
                    end

                    local key = ALIASES[sub_cmd] or sub_cmd;
                    local param = PARAMS[key];
                    if param == nil then
                        UniChatAPI:notify("Unknown set command. Usage: !donathon set <element> <value>");
                        return;
                    end

                    local value = math.tointeger(args[4]);
                    if value == nil or value < param.min then
                        UniChatAPI:notify("Invalid value. Usage: !donathon set <element> <value>");
                        return;
                    end

                    values[key] = value;
                    UniChatAPI:set_userstore_item(key, tostring(value));
                    local label = key:gsub("_", " ");
                    UniChatAPI:notify(label:sub(1, 1):upper() .. label:sub(2) .. " set to " .. tostring(value) .. ".");
                    return;
                elseif cmd == "addpoints" then
                    local additional_points = math.tointeger(args[3]);
                    if additional_points == nil or additional_points <= 0 then
                        UniChatAPI:notify("Invalid points amount. Usage: !donathon addpoints <points>");
                        return;
                    end

                    points = additional_points;
                elseif cmd == "addseconds" then
                    local additional_seconds = math.tointeger(args[3]);
                    if additional_seconds == nil or additional_seconds <= 0 then
                        UniChatAPI:notify("Invalid seconds amount. Usage: !donathon addseconds <seconds>");
                        return;
                    end

                    seconds = additional_seconds;
                    is_manual_add = true;
                elseif cmd == "addminutes" then
                    local additional_minutes = math.tointeger(args[3]);
                    if additional_minutes == nil or additional_minutes <= 0 then
                        UniChatAPI:notify("Invalid minutes amount. Usage: !donathon addminutes <minutes>");
                        return;
                    end

                    seconds = additional_minutes * 60;
                    is_manual_add = true;
                else
                    UniChatAPI:notify("Unknown donathon command.");
                    return;
                end
            end
        end
    end

    if points > 0 then
        total_points = total_points + points;
        UniChatAPI:set_userstore_item(POINTS_KEY, tostring(total_points));
        logger:info("Added {} points to donathon timer. Total points: {}", points, total_points);
    end

    if seconds > 0 then
        local started_at = math.tointeger(UniChatAPI:get_userstore_item(STARTED_AT_KEY));
        local is_restart = is_manual_add and started_at ~= nil and UniChatAPI:get_userstore_item(STATUS_KEY) == STOPPED_STATUS;
        if is_restart then
            total_seconds = math.floor((time:now() - started_at) / 1000);
        end

        total_seconds = total_seconds + seconds;
        UniChatAPI:set_userstore_item(SECONDS_KEY, tostring(total_seconds));
        if is_restart then
            UniChatAPI:set_userstore_item(STATUS_KEY, RUNNING_STATUS);
        end
        logger:info("Added {} seconds to donathon timer. Total seconds: {}", seconds, total_seconds);
    end
end

--[[ ====================================================================== ]]--

for key, param in pairs(PARAMS) do
    local stored = math.tointeger(UniChatAPI:get_userstore_item(key));
    if stored ~= nil and stored >= param.min then
        values[key] = stored;
    end
end

--[[ ====================================================================== ]]--

is_double_mode = UniChatAPI:get_userstore_item(IS_DOUBLE_MODE_KEY) == "true";

local stored_points = UniChatAPI:get_userstore_item(POINTS_KEY);
if stored_points ~= nil then
    total_points = math.tointeger(stored_points) or 0;
end

local stored_seconds = UniChatAPI:get_userstore_item(SECONDS_KEY);
if stored_seconds ~= nil then
    total_seconds = math.tointeger(stored_seconds) or 0;
end

local stored_status = UniChatAPI:get_userstore_item(STATUS_KEY);
if stored_status ~= RUNNING_STATUS and stored_status ~= PAUSED_STATUS and stored_status ~= STOPPED_STATUS then
    UniChatAPI:set_userstore_item(STATUS_KEY, STOPPED_STATUS);
end
UniChatAPI:add_event_listener(on_event);
