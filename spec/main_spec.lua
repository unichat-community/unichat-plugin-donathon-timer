local PLUGIN = "plugin-donathon-timer";
local PREFIX = PLUGIN .. ":";
local START = 1000000;

local store, notices, listener;
local clock = { now = START };

package.loaded["unichat:logger"] = {
    info = function() end,
};

package.loaded["unichat:time"] = {
    now = function() return clock.now; end,
};

package.loaded["unichat:strings"] = {
    is_empty = function(_, s) return s == ""; end,
    split = function(_, s, delimiter)
        local parts, from = {}, 1;
        while true do
            local i, j = s:find(delimiter, from, true);
            if i == nil then
                parts[#parts + 1] = s:sub(from);
                return parts;
            end
            parts[#parts + 1] = s:sub(from, i - 1);
            from = j + 1;
        end
    end,
};

local api = {};

function api:add_event_listener(callback)
    listener = callback;
end

function api:get_userstore_item(key)
    return store[PREFIX .. key];
end

function api:set_userstore_item(key, value)
    if value ~= nil and type(value) ~= "string" then
        error("Value must be a string or nil");
    end
    store[PREFIX .. key] = value;
end

function api:notify(message)
    notices[#notices + 1] = message;
end

local function load_plugin(initial)
    store = {};
    for key, value in pairs(initial or {}) do
        store[PREFIX .. key] = value;
    end
    notices = {};
    listener = nil;
    clock.now = START;
    _G.__PLUGIN_NAME = PLUGIN;
    _G.UniChatAPI = api;
    dofile("data/main.lua");
end

local function get(key)
    return store[PREFIX .. key];
end

local function last_notice()
    return notices[#notices];
end

local function emit(name, data)
    listener({ type = "unichat:" .. name, data = data });
end

local function say(author_type, text)
    emit("message", { authorType = author_type, messageText = text });
end

local function broadcaster(text)
    say("BROADCASTER", text);
end

local function moderator(text)
    say("MODERATOR", text);
end

local function donate(platform, value)
    emit("donate", { platform = platform, value = value });
end

local function cheer(platform, value)
    emit("cheer", { platform = platform, value = value });
end

local function update(key, value)
    emit("userstore_update", { key = key, value = value });
end

describe("main.lua", function()
    before_each(function()
        load_plugin();
    end);

    describe("load", function()
        it("registers a listener", function()
            assert.is_function(listener);
        end);

        it("sets status to STOPPED when the store has none", function()
            assert.are.equal("STOPPED", get("status"));
        end);

        it("sets status to STOPPED when the stored status is invalid", function()
            load_plugin({ status = "FOO" });
            assert.are.equal("STOPPED", get("status"));
        end);

        it("keeps stored RUNNING status", function()
            load_plugin({ status = "RUNNING" });
            assert.are.equal("RUNNING", get("status"));
        end);

        it("keeps stored PAUSED status", function()
            load_plugin({ status = "PAUSED" });
            assert.are.equal("PAUSED", get("status"));
        end);

        it("restores totals", function()
            load_plugin({ status = "RUNNING", points = "5", seconds = "100" });
            emit("sponsor", {});
            assert.are.equal("6", get("points"));
            assert.are.equal("400", get("seconds"));
        end);

        it("treats invalid stored totals as zero", function()
            load_plugin({ status = "RUNNING", points = "abc", seconds = "abc" });
            emit("sponsor", {});
            assert.are.equal("1", get("points"));
            assert.are.equal("300", get("seconds"));
        end);

        it("restores stored parameters", function()
            load_plugin({ status = "RUNNING", donate_points_threshold = "10" });
            donate("youtube", 20);
            assert.are.equal("2", get("points"));
            load_plugin({ status = "RUNNING", donate_points_threshold = "1" });
            donate("youtube", 20);
            assert.are.equal("20", get("points"));
        end);

        it("ignores stored parameters below the minimum", function()
            load_plugin({ status = "RUNNING", donate_points_threshold = "0" });
            donate("youtube", 14);
            assert.are.equal("2", get("points"));
        end);

        it("restores double mode", function()
            load_plugin({ status = "RUNNING", is_double_mode = "true" });
            emit("sponsor", {});
            assert.are.equal("600", get("seconds"));
        end);

        it("does not enable double mode for other stored values", function()
            load_plugin({ status = "RUNNING", is_double_mode = "false" });
            emit("sponsor", {});
            assert.are.equal("300", get("seconds"));
        end);
    end);

    describe("events", function()
        before_each(function()
            load_plugin({ status = "RUNNING" });
        end);

        it("adds points and seconds for twitch cheer", function()
            cheer("twitch", 250);
            assert.are.equal("2", get("points"));
            assert.are.equal("840", get("seconds"));
        end);

        it("ignores twitch donate", function()
            donate("twitch", 250);
            assert.is_nil(get("points"));
            assert.is_nil(get("seconds"));
        end);

        it("ignores cheer from other platforms", function()
            cheer("youtube", 250);
            assert.is_nil(get("points"));
            assert.is_nil(get("seconds"));
        end);

        it("adds points and seconds for youtube donate", function()
            donate("youtube", 15);
            assert.are.equal("2", get("points"));
            assert.are.equal("900", get("seconds"));
        end);

        it("ignores cheer below the threshold", function()
            cheer("twitch", 50);
            assert.is_nil(get("points"));
            assert.is_nil(get("seconds"));
        end);

        it("ignores donate from other platforms", function()
            donate("kick", 1000);
            assert.is_nil(get("points"));
            assert.is_nil(get("seconds"));
        end);

        it("adds points and seconds for sponsor", function()
            emit("sponsor", {});
            assert.are.equal("1", get("points"));
            assert.are.equal("300", get("seconds"));
        end);

        it("adds points and seconds for sponsor gift", function()
            emit("sponsor_gift", { count = 3 });
            assert.are.equal("3", get("points"));
            assert.are.equal("900", get("seconds"));
        end);

        it("accumulates across events", function()
            emit("sponsor", {});
            emit("sponsor", {});
            assert.are.equal("2", get("points"));
            assert.are.equal("600", get("seconds"));
        end);

        it("doubles seconds but not points in double mode", function()
            broadcaster("!donathon double");
            cheer("twitch", 250);
            assert.are.equal("2", get("points"));
            assert.are.equal("1680", get("seconds"));
            donate("youtube", 15);
            assert.are.equal("4", get("points"));
            assert.are.equal("3480", get("seconds"));
            emit("sponsor", {});
            assert.are.equal("5", get("points"));
            assert.are.equal("4080", get("seconds"));
            emit("sponsor_gift", { count = 3 });
            assert.are.equal("8", get("points"));
            assert.are.equal("5880", get("seconds"));
        end);

        it("ignores events that are not handled", function()
            emit("raid", { viewerCount = 10 });
            assert.is_nil(get("points"));
            assert.is_nil(get("seconds"));
        end);

        it("ignores donations while stopped", function()
            load_plugin();
            donate("youtube", 15);
            cheer("twitch", 250);
            emit("sponsor", {});
            emit("sponsor_gift", { count = 3 });
            assert.is_nil(get("points"));
            assert.is_nil(get("seconds"));
        end);
    end);

    describe("expiration", function()
        before_each(function()
            load_plugin({ status = "RUNNING", started_at = tostring(START), seconds = "100" });
        end);

        it("stops and ignores an event after the end", function()
            clock.now = START + 100000;
            emit("sponsor", {});
            assert.are.equal("STOPPED", get("status"));
            assert.is_nil(get("points"));
            assert.are.equal("100", get("seconds"));
        end);

        it("adds an event before the end", function()
            clock.now = START + 99999;
            emit("sponsor", {});
            assert.are.equal("RUNNING", get("status"));
            assert.are.equal("1", get("points"));
            assert.are.equal("400", get("seconds"));
        end);

        it("allows begin after the end", function()
            clock.now = START + 100000;
            broadcaster("!donathon begin");
            assert.are.equal("RUNNING", get("status"));
            assert.are.equal("10800", get("seconds"));
            assert.are.equal(tostring(START + 100000), get("started_at"));
            assert.are.equal("Donathon timer started with 3 hours!", last_notice());
        end);

        it("restarts with addminutes after the end", function()
            clock.now = START + 150000;
            moderator("!donathon addminutes 2");
            assert.are.equal("RUNNING", get("status"));
            assert.are.equal("270", get("seconds"));
            assert.are.equal(tostring(START), get("started_at"));
            clock.now = START + 269999;
            emit("sponsor", {});
            assert.are.equal("1", get("points"));
            assert.are.equal("570", get("seconds"));
        end);

        it("restarts with addseconds after the end", function()
            clock.now = START + 150000;
            moderator("!donathon addseconds 30");
            assert.are.equal("RUNNING", get("status"));
            assert.are.equal("180", get("seconds"));
            assert.are.equal(tostring(START), get("started_at"));
            clock.now = START + 180000;
            emit("sponsor", {});
            assert.are.equal("STOPPED", get("status"));
            assert.is_nil(get("points"));
        end);

        it("does not restart with addpoints after the end", function()
            clock.now = START + 150000;
            moderator("!donathon addpoints 5");
            assert.are.equal("STOPPED", get("status"));
            assert.are.equal("5", get("points"));
            assert.are.equal("100", get("seconds"));
        end);

        it("does not restart with addminutes when stopped without started_at", function()
            load_plugin();
            moderator("!donathon addminutes 2");
            assert.are.equal("STOPPED", get("status"));
            assert.are.equal("120", get("seconds"));
            assert.is_nil(get("started_at"));
        end);

        it("does not restart with addseconds after reset", function()
            broadcaster("!donathon reset");
            moderator("!donathon addseconds 30");
            assert.are.equal("STOPPED", get("status"));
            assert.are.equal("30", get("seconds"));
            assert.is_nil(get("started_at"));
        end);
    end);

    describe("commands", function()
        it("ignores messages from viewers", function()
            say("VIEWER", "!donathon begin");
            assert.are.equal("STOPPED", get("status"));
            assert.are.equal(0, #notices);
        end);

        it("ignores messages that are not commands", function()
            broadcaster("hello");
            assert.are.equal(0, #notices);
        end);

        it("reports unknown commands", function()
            broadcaster("!donathon foo");
            assert.are.equal("Unknown donathon command.", last_notice());
        end);

        describe("begin", function()
            it("starts the timer with 3 hours", function()
                broadcaster("!donathon begin");
                assert.are.equal("0", get("points"));
                assert.are.equal("10800", get("seconds"));
                assert.are.equal(tostring(START), get("started_at"));
                assert.are.equal("RUNNING", get("status"));
                assert.are.equal("Donathon timer started with 3 hours!", last_notice());
            end);

            it("refuses to start when not stopped", function()
                broadcaster("!donathon begin");
                broadcaster("!donathon begin");
                assert.are.equal("10800", get("seconds"));
                assert.are.equal(
                    "Donathon timer is already running. Please reset it before starting a new one.",
                    last_notice()
                );
            end);

            it("is not available to moderators", function()
                moderator("!donathon begin");
                assert.are.equal("STOPPED", get("status"));
                assert.is_nil(get("seconds"));
            end);
        end);

        describe("pause", function()
            it("pauses a running timer", function()
                broadcaster("!donathon begin");
                clock.now = START + 5000;
                moderator("!donathon pause");
                assert.are.equal("PAUSED", get("status"));
                assert.are.equal(tostring(START + 5000), get("pause_timestamp"));
                assert.are.equal("Donathon timer paused.", last_notice());
            end);

            it("refuses when not running", function()
                broadcaster("!donathon pause");
                assert.are.equal("STOPPED", get("status"));
                assert.is_nil(get("pause_timestamp"));
                assert.are.equal("Donathon timer is not running.", last_notice());
            end);
        end);

        describe("resume", function()
            it("adds the paused time and resumes", function()
                load_plugin({ status = "PAUSED", pause_timestamp = tostring(START), seconds = "100" });
                clock.now = START + 90500;
                moderator("!donathon resume");
                assert.are.equal("190", get("seconds"));
                assert.are.equal("RUNNING", get("status"));
                assert.is_nil(get("pause_timestamp"));
                assert.are.equal("Donathon timer resumed.", notices[1]);
            end);

            it("refuses when not paused", function()
                load_plugin({ status = "RUNNING" });
                broadcaster("!donathon resume");
                assert.are.equal("RUNNING", get("status"));
                assert.are.equal("Donathon timer is not paused.", last_notice());
            end);

            it("refuses when the pause timestamp is missing", function()
                load_plugin({ status = "PAUSED" });
                broadcaster("!donathon resume");
                assert.are.equal("PAUSED", get("status"));
                assert.are.equal("Donathon timer is not paused.", last_notice());
            end);
        end);

        describe("reset", function()
            before_each(function()
                load_plugin({
                    status = "PAUSED",
                    points = "5",
                    seconds = "100",
                    started_at = tostring(START),
                    pause_timestamp = tostring(START),
                });
                broadcaster("!donathon reset");
            end);

            it("clears the timer state", function()
                assert.is_nil(get("points"));
                assert.is_nil(get("seconds"));
                assert.is_nil(get("started_at"));
                assert.is_nil(get("pause_timestamp"));
                assert.are.equal("STOPPED", get("status"));
                assert.are.equal("Donathon timer reset.", last_notice());
            end);

            it("restarts totals from zero", function()
                moderator("!donathon addpoints 1");
                moderator("!donathon addseconds 30");
                assert.are.equal("1", get("points"));
                assert.are.equal("30", get("seconds"));
            end);

            it("is not available to moderators", function()
                moderator("!donathon reset");
                assert.are.equal("Unknown donathon command.", last_notice());
                assert.are.equal("STOPPED", get("status"));
            end);
        end);

        describe("double", function()
            it("toggles double mode", function()
                moderator("!donathon double");
                assert.are.equal("true", get("is_double_mode"));
                assert.are.equal("Donathon timer double mode enabled.", last_notice());
                moderator("!donathon double");
                assert.are.equal("false", get("is_double_mode"));
                assert.are.equal("Donathon timer double mode disabled.", last_notice());
            end);
        end);

        describe("addpoints", function()
            it("adds points", function()
                moderator("!donathon addpoints 5");
                assert.are.equal("5", get("points"));
            end);

            it("rejects invalid amounts", function()
                for _, text in ipairs({ "0", "-1", "abc", "1.5", "" }) do
                    moderator("!donathon addpoints " .. text);
                    assert.are.equal("Invalid points amount. Usage: !donathon addpoints <points>", last_notice());
                end
                moderator("!donathon addpoints");
                assert.are.equal("Invalid points amount. Usage: !donathon addpoints <points>", last_notice());
                assert.is_nil(get("points"));
            end);
        end);

        describe("addseconds", function()
            it("adds seconds", function()
                moderator("!donathon addseconds 30");
                assert.are.equal("30", get("seconds"));
            end);

            it("rejects invalid amounts", function()
                moderator("!donathon addseconds 0");
                assert.are.equal("Invalid seconds amount. Usage: !donathon addseconds <seconds>", last_notice());
                moderator("!donathon addseconds abc");
                assert.are.equal("Invalid seconds amount. Usage: !donathon addseconds <seconds>", last_notice());
                assert.is_nil(get("seconds"));
            end);
        end);

        describe("addminutes", function()
            it("adds minutes as seconds", function()
                moderator("!donathon addminutes 2");
                assert.are.equal("120", get("seconds"));
            end);

            it("is not affected by double mode", function()
                moderator("!donathon double");
                moderator("!donathon addminutes 2");
                assert.are.equal("120", get("seconds"));
            end);

            it("rejects invalid amounts", function()
                moderator("!donathon addminutes -3");
                assert.are.equal("Invalid minutes amount. Usage: !donathon addminutes <minutes>", last_notice());
                moderator("!donathon addminutes abc");
                assert.are.equal("Invalid minutes amount. Usage: !donathon addminutes <minutes>", last_notice());
                assert.is_nil(get("seconds"));
            end);
        end);

        describe("set", function()
            before_each(function()
                load_plugin({ status = "RUNNING" });
            end);

            it("sets a parameter by alias", function()
                moderator("!donathon set dpt 10");
                assert.are.equal("10", get("donate_points_threshold"));
                assert.are.equal("Donate points threshold set to 10.", last_notice());
                donate("youtube", 20);
                assert.are.equal("2", get("points"));
            end);

            it("sets a parameter by full key", function()
                moderator("!donathon set twitch_bits_minutes_to_add 10");
                assert.are.equal("10", get("twitch_bits_minutes_to_add"));
                assert.are.equal("Twitch bits minutes to add set to 10.", last_notice());
                cheer("twitch", 100);
                assert.are.equal("600", get("seconds"));
            end);

            it("accepts zero when the minimum is zero", function()
                moderator("!donathon set dpta 0");
                assert.are.equal("0", get("donate_points_to_add"));
                donate("youtube", 14);
                assert.is_nil(get("points"));
            end);

            it("rejects a missing key", function()
                moderator("!donathon set");
                assert.are.equal("Invalid set command. Usage: !donathon set <element> <value>", last_notice());
                moderator("!donathon set ");
                assert.are.equal("Invalid set command. Usage: !donathon set <element> <value>", last_notice());
            end);

            it("rejects an unknown key", function()
                moderator("!donathon set foo 1");
                assert.are.equal("Unknown set command. Usage: !donathon set <element> <value>", last_notice());
            end);

            it("rejects invalid values", function()
                for _, text in ipairs({ "abc", "1.5" }) do
                    moderator("!donathon set dpt " .. text);
                    assert.are.equal("Invalid value. Usage: !donathon set <element> <value>", last_notice());
                end
                moderator("!donathon set dpt");
                assert.are.equal("Invalid value. Usage: !donathon set <element> <value>", last_notice());
                assert.is_nil(get("donate_points_threshold"));
            end);

            it("rejects values below the minimum", function()
                moderator("!donathon set dpt 0");
                assert.are.equal("Invalid value. Usage: !donathon set <element> <value>", last_notice());
                assert.is_nil(get("donate_points_threshold"));
                donate("youtube", 14);
                assert.are.equal("2", get("points"));
            end);
        end);
    end);

    describe("userstore_update", function()
        local KEY = PREFIX .. "donate_points_threshold";

        before_each(function()
            load_plugin({ status = "RUNNING" });
        end);

        it("applies a valid prefixed key", function()
            update(KEY, "1");
            donate("youtube", 14);
            assert.are.equal("14", get("points"));
        end);

        it("ignores a nil value", function()
            update(KEY, nil);
            donate("youtube", 14);
            assert.are.equal("2", get("points"));
        end);

        it("ignores a non-integer value", function()
            update(KEY, "abc");
            donate("youtube", 14);
            assert.are.equal("2", get("points"));
        end);

        it("ignores a value below the minimum", function()
            update(KEY, "0");
            donate("youtube", 14);
            assert.are.equal("2", get("points"));
        end);

        it("ignores a key from another plugin", function()
            update("other-plugin:donate_points_threshold", "1");
            donate("youtube", 14);
            assert.are.equal("2", get("points"));
        end);

        it("ignores an unprefixed key", function()
            update("donate_points_threshold", "1");
            donate("youtube", 14);
            assert.are.equal("2", get("points"));
        end);

        it("ignores an unknown key", function()
            update(PREFIX .. "foo", "1");
            donate("youtube", 14);
            assert.are.equal("2", get("points"));
        end);
    end);
end);
