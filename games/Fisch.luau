-- AMR_BUILD: 20261219001
-- Abyssal Massive Recode: Fisch module (GameId 5750914919). Started by the AMR loader, which checks game.GameId first.

if shared.AMRFisch then return end
shared.AMRFisch = true
shared.AMRFischBuild = 20261219001

local Boot = { Root = "https://cdn.jsdelivr.net/gh/minescartop1/amr-components@main/",
    Hosts = { "cdn.jsdelivr.net", "gcore.jsdelivr.net", "testingcf.jsdelivr.net", "fastly.jsdelivr.net" } }
Boot.MirrorRoot = Boot.Root
function Boot.Print(Message) print("[AMR Fisch] " .. Message) end
-- jsDelivr is multi-CDN: walk the hosts until one answers with a real file
function Boot.Get(Url)
    local Path = Url:match("^https://[%w%-]+%.jsdelivr%.net(/.+)$")
    local Last = "no host answered"
    for _, Host in Boot.Hosts do
        local Ok, Body = pcall(game.HttpGet, game, Path and ("https://" .. Host .. Path) or Url)
        if Ok and type(Body) == "string" and #Body > 1000 then return Body end
        Last = tostring(Body)
        if not Path then break end
    end
    error("download failed: " .. Url .. " (" .. string.sub(Last, 1, 120) .. ")", 0)
end

local Abysall = { Legit = true }
getgenv().Abysall = Abysall
shared.AMRFischUnload = function() pcall(function() Abysall.Interface.Library:Unload() end) end

Abysall.Interface = (function()
    local function Load(Path)
        return loadstring(Boot.Get(Boot.MirrorRoot .. Path))()
    end
    local Library = Load("ext/Obsidian/Library.lua")
    local ThemeManager = Load("ext/Obsidian/addons/ThemeManager.lua")
    local SaveManager = Load("ext/Obsidian/addons/SaveManager.lua")
    local Interface = { Library = Library, ThemeManager = ThemeManager, SaveManager = SaveManager }

    -- the about box lives in the Settings tab, so nothing is needed at window creation
    function Interface.ApplyInfoTab(Window) end

    function Interface.ApplySettingsTab(Window)
        local Tab = Window:AddTab("Settings", "settings")
        local Menu = Tab:AddLeftGroupbox("Menu", "wrench")
        Menu:AddToggle("KeybindMenuOpen", {
            Text = "Keybind list", Default = false,
            Callback = function(Value) if Library.KeybindFrame then Library.KeybindFrame.Visible = Value end end,
        })
        Menu:AddToggle("ShowCustomCursor", {
            Text = "Custom cursor", Default = false,
            Callback = function(Value) Library.ShowCustomCursor = Value end,
        })
        Menu:AddDropdown("NotificationSide", {
            Text = "Notification side", Values = { "Left", "Right" }, Default = "Right",
            Callback = function(Value) Library:SetNotifySide(Value) end,
        })
        Menu:AddDropdown("DPIDropdown", {
            Text = "DPI scale", Values = { "50%", "75%", "100%", "125%", "150%", "175%", "200%" }, Default = "100%",
            Callback = function(Value) Library:SetDPIScale(tonumber(string.gsub(Value, "%%", "")) or 100) end,
        })
        Menu:AddDivider()
        Menu:AddLabel("Menu bind"):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu keybind" })
        Menu:AddButton({ Text = "Unload", Func = function() Library:Unload() end })
        Library.ToggleKeybind = Library.Options.MenuKeybind

        ThemeManager:SetLibrary(Library)
        SaveManager:SetLibrary(Library)
        SaveManager:IgnoreThemeSettings()
        SaveManager:SetIgnoreIndexes({ "MenuKeybind" })
        ThemeManager:SetFolder("Abysall")
        SaveManager:SetFolder(Abysall.SavePath or "Fisch/Game")
        SaveManager:BuildConfigSection(Tab)
        ThemeManager:ApplyToTab(Tab)

        local About = Tab:AddRightGroupbox("About", "info")
        About:AddLabel("Abyssal Massive Recode", true)
        About:AddLabel("Build " .. "Fisch " .. tostring(shared.AMRFischBuild or "?"), true)
        About:AddLabel("Credits: based on Abysall Hub Continued (coolcookiebusiness, bocaj111004). UI: Obsidian by deivid. Fisch features: Adapt. Locations and event zones: Speed Hub X.", true)
        pcall(function() SaveManager:LoadAutoloadConfig() end)
    end
    return Interface
end)()

local Library = Abysall.Interface.Library
local SaveManager = Abysall.Interface.SaveManager
pcall(function() Library:OnUnload(function() shared.AMRFisch = nil shared.AMRFischUnload = nil end) end)

local Ran, Why = pcall(function()
--==================== CONFIG ====================
local Cfg = {
    -- [path under HumanoidRootPart | Roblox 0.749.0.7491426 | sample_meter log 2026-12-02 | verified live]
    -- bar.Size.Y.Scale = level (fills upward, swings 0..1). green = top zone, Size.Y 0.04 on the tested rod.
    -- lead = release this much below the zone start; verified: casts released at 0.931-0.950 landed perfect.
    -- perfectPct: share of casts that aim for the green zone. The rest release at a random level between 0.3 and 0.8
    --   on purpose (my pick, 100 = always perfect). How the game scores an off-zone cast is unverified.
    -- afterCatchSecs: seconds between the reel bar closing and the next cast (my pick, unverified).
    --   Lower it for a faster loop, raise it if casts right after a catch are rejected by the server.
    -- pollSecs: how often the cast loop checks its conditions (my pick).
    Cast = { meter = "power.powerbar", holdSecs = 1.6, maxHoldSecs = 3.5, useMeter = true, lead = 0.03,
             perfectPct = 100, afterCatchSecs = 0.8, pollSecs = 0.1,
             instantPower = 100 },   -- instantPower: Instant Cast power, 1 to 100 (the game clamps the cast power to 0..100)

    -- [child name | watch_world log 2026-12-02 | seen on other players' rods, assumed same locally]
    Rod = { marker = "rodClient" },

    -- [GUI paths under PlayerGui | Roblox 0.749.0.7491426 | gui_watch log 2026-12-02 | verified live]
    Gui = {
        shake       = "shakeui",
        shakeButton = "safezone.default",
        reel        = "reel",
        reelBar     = "bar",
        reelFish    = "fish",
        reelPlayer  = "playerbar",
    },

    -- accel is in bar-widths/s^2, derived from sample_reel log 2026-12-02 (about 100 px/s^2 on a 775 px bar, same both ways).
    -- holdMovesRight = true confirmed from the same log. smooth, deadzone and debug are tuning knobs.
    Reel = { holdMovesRight = true, accel = 0.13, smooth = 0.5, deadzone = 0.03, debug = false },

    -- Instant reel.
    -- module / EndMinigame: [source ReplicatedStorage.client.legacyControllers.ReelController lines 887-932
    --   | reeldec3 decompile 2026-12-02 | read from source, verified live 2026-12-02 23:59: catch landed after the call]
    --   EndMinigame(session, p95) does, in order:
    --     v96 = (p95 == true) and 100 or ((p95 == false) and 0 or session.progress)
    --     v97 = session.BuildEndingData:InvokeAsync()
    --     restores hud / backpack / ProximityPrompt, clears the ReelActive attribute
    --     ReplicatedStorage.events.bindable_reel_finished:Fire(v96 >= 100)
    --     Net:RemoteEvent("Reel/Finish"):FireServer({ e = v96, p = session.perfect, l = {}, d = v97 })
    --   win = true is p95. perfect and d come from the live session, nothing is forged here.
    -- Session table fields used to find it in getgc: active, progress, BuildEndingData
    --   [derived from reeldec3 lines 887-899 and 108-114 | verified live 2026-12-02 23:59: "reel session found"
    --    | field names re-confirmed by session_dump.txt 2026-12-03].
    -- liveMovePx: [fisch log 2026-12-02 23:41] the reel bar is visible and static (e=0 ev=0) for up to ~40s before the
    --   fish bites, then the fish jumps by tens of pixels. The timer starts when the fish has moved more than this (my pick).
    -- minLiveSecs: seconds between "the fish moved" and the EndMinigame call. 0 = as soon as the session table is in hand. There is no
    --   slider for it. 2.0 is the value that was verified to land a catch (2026-12-02); 0 is NOT verified: the server may check time
    --   since Reel/Start, and if the finish is rejected (EndMinigame result=false in the notifications) raise this value.
    -- earlySearch: find the session table while the bar is still static (getgc takes about a second), so the finish does not wait for it.
    -- failPct: share of instant reels ended with win = false on purpose, which sets the result to 0 and loses the fish
    --   [win = false path read from the same decompile, not run]. My pick, 0 = never.
    -- waitSecs: how long to wait for the bar to close after the call before the controller takes over (my pick).
    Instant = {
        module     = "client.legacyControllers.ReelController",
        win        = true,
        liveMovePx = 0.05,  -- px, measured relative to the bar: the static fish and player bar do not change at all, so any change is a move
        settleSecs = 0.25,  -- right after the bar shows it may still slide in: the baseline is retaken during this time
        triggerOnPlayerBar = true,   -- the player's own bar moving counts as live too, like the fish
        minLiveSecs = 0,
        earlySearch = true,
        failPct    = 0,
        waitSecs   = 1.5,
    },

    -- Reel Snap: ends the reel with win = false when the fish is not wanted, so the cast loop rolls the next one.
    -- [session.fish.Name (string) and session.fish.Weight (number) | session_dump.txt 2026-12-03 | read live: "Snook", 3]
    -- wanted: comma separated name fragments, case-insensitive, plain match. Empty = any name.
    -- minWeight: fish lighter than this are snapped. 0 = off. Weight unit unknown (Snook read as 3).
    -- Rarity, mutation and trait are NOT in the session table, so there is no snap on them (data.ShowMutation is a UI flag only).
    -- The win = false path is the same unrun path as failPct. Whether the bait is spent on a snap is unverified.
    Snap = { wanted = "", minWeight = 0 },

    -- Auto Favourite: stars fish before a sale so Sell All keeps them (Sell All sells every fish that is not favourited).
    -- Call: Net:RemoteEvent("Backpack/Favourite"):FireServer(itemId, true)  [client.modules.ui.Backpack line 315, u5:FireServer(
    --   ItemIdFromHotbarKey, v51) with u5 = Net:RemoteEvent("Backpack/Favourite") on line 64 | callsites2.txt 2026-12-04 | read from source]
    -- Items: the game's backpack table maps itemId -> { name, sub = { Favourited, Mutation, Weight, Stack, Appraised } }
    --   [Backpack lines 312, 893-911 | callsites2.txt 2026-12-04 | read from source]. The script finds that table in the GC as the
    --   largest table whose values are all { name = string, sub = table }. NOT verified: that this finds it, that those ids are what
    --   the server accepts, and that the game's client table is updated after the call (favSent stops a repeat call in the meantime).
    -- mutation: favourite every fish whose sub.Mutation is set. wanted: comma separated name fragments, case-insensitive.
    -- minWeight: favourite fish at or above this weight (0 = off, weight unit unknown). stepSecs: pause between calls (my pick).
    -- rescanSecs: how long the found item table is reused before getgc runs again (getgc is the slow part; my pick).
    -- loopSecs: how often the Auto Favourite toggle sweeps on its own, besides the sweep before each sale (my pick).
    Fav = { mutation = true, wanted = "", minWeight = 0, stepSecs = 0.15, loopSecs = 8, rescanSecs = 60 },

    -- Session tweaks. All write plain fields on the live session table, once per reel (Freeze Fish and No Fail every frame).
    --   Freeze Fish: core.fish.MovementPaused  [boolean false | session_dump 2026-12-03 | field exists, effect NOT verified]
    --   No Fail:     core.minigame.NoFail      [boolean false | session_dump 2026-12-03 | field exists, effect NOT verified]
    --   Fill Bar:    session.progress = 100    [number 25.5 | session_dump 2026-12-03 | the game may overwrite it each step, NOT verified]
    --   Progress mod: core.minigame._progressModifier.Value [NumberValue "progress_add" | session_dump 2026-12-03 | exists]
    --     progMod unit: the game formats it as "%+.0f%% Progress Speed" (progspeed_format), so percent is assumed. NOT verified.
    Tweak = { progMod = 0 },

    -- Net: the game builds every remote through this module.
    -- module: [ReplicatedStorage.packages.Net | callsites.txt 2026-12-03, FishingRodController line 5 and others | read from source]
    -- API used: Net:RemoteFunction(name) and Net:RemoteEvent(name).
    --   [verified live: remote_locations.txt 2026-12-03, 34 of 34 names returned the real instance, e.g.
    --    ReplicatedStorage.packages.Net.RF/Reel/Start (RemoteFunction), ...Net.RE/Reel/Finish (RemoteEvent)]
    -- waitSecs: how long Locate Remotes waits for the Net calls to answer (my pick).
    Net = { module = "packages.Net", waitSecs = 5 },

    -- Server browser remotes, all RemoteFunction.
    -- Start gate: the browser only starts when FischUtils.IsTradePlaza() is true
    --   [ServerBrowserController line 412 | callsites.txt 2026-12-03 | read from source].
    -- GetServerList: called with no arguments  [line 305, u1:InvokeServer() | read from source].
    --   Live result: nil on both presses (fisch log 2026-12-03 01:40 and 01:43). Where you stood is not recorded;
    --   the plaza gate is the likely reason, NOT verified.
    -- List shape: { [region] = { server, ... } }  [lines 179-183, 204-215, 318 (u11 = result) | read from source].
    --   server fields read: jobId, placeId, region, playerCount, maxPlayers  [lines 181, 205, 342, 460 | read from source].
    -- TeleportToServer(placeId, jobId) returns ok, message  [lines 159 and 460 | read from source, not run].
    --   Join Random picks a server with jobId ~= game.JobId and playerCount < (maxPlayers or 0)  [lines 337-352],
    --   and the client text never calls ServerBrowser/TeleportToRandom, so the hop repeats that selection.
    Server = { listFile = "server_list.txt", printRows = 15, depth = 3 },

    -- Money.
    -- Sell: the Backpack Sell button  [client.modules.ui.Backpack lines 2305-2335 | callsites.txt 2026-12-03 | read from source, not run]
    --   checks gamepass 901839344, asks for confirmation, then calls ReplicatedStorage.events.selleverything:InvokeServer()
    --   with no arguments. The game treats a falsy return as "no sellable fish". It sells every fish that is not favourited.
    --   Gate verified live: fisch log 2026-12-03 01:41, "gamepass 901839344 is not owned".
    -- Merchant route (the one without the gamepass check on the client):
    --   [Dialog lines 656-657 and 887-888 | dialog_read.txt 2026-12-03 | read from source]
    --   a dialog choice that has a run field calls run:InvokeServer(u16). true = sold and the dialog goes to nextlinetrue,
    --   false = nothing to sell and it goes to nextlinefalse [lines 659-681].
    --   u16 is the dialog's NPC table: it holds .npc and .voice [Dialog lines 125 and 377 | callsites.txt 2026-12-03].
    --   [run instances and choice texts | dialog_probe.txt 2026-12-03 | read live from Marc Merchant's open dialog]
    --   node 1 choice 1 = ReplicatedStorage.events.Sell ("I'd like to sell this", the held fish),
    --   node 1 choice 2 = ReplicatedStorage.events.SellAll ("I'd like to sell my inventory").
    --   [verified live: fisch log 2026-12-03 02:21:10, "1 table(s) with npc == Marc Merchant, using one with keys: attr, idle, npc,
    --   tags, uid, voice" then "events.SellAll returned true (sold)", called with the dialog open]
    --   What the server checks (distance, gamepass, the table's contents) is unread.
    --   merchantLink: [ObjectValue on the character while a dialog is open | Dialog line 655 | read from source,
    --   verified live: dialog_probe.txt 2026-12-03 "present, ObjectValue, value Instance Model Workspace.world.npcs.Merchants.Marc Merchant"]
    -- Sell trip (walk to the merchant, open the dialog, sell, walk back):
    --   merchantModelPath: [path under Workspace | merchant_probe.txt 2026-12-03 | verified live, one child "Marc Merchant" (Model)]
    --   merchantStand: [runtime VA | build as of merchant_probe.txt 2026-12-03 | HumanoidRootPart position while standing 6 studs from
    --   the merchant, verified live; prompt_test.lua 2026-12-03 02:43:26 measured 6.0 studs to the prompt from a nearby spot]
    --   The prompt is ProximityPrompt under the model: ActionText "Talk", MaxActivationDistance 7, HoldDuration 0,
    --   RequiresLineOfSight false [merchant_probe.txt 2026-12-03, verified live].
    --   Opening the dialog: prompt:InputHoldBegin(), wait HoldDuration + 0.1 s, prompt:InputHoldEnd()
    --   [verified live: prompt_test.lua log 2026-12-03 02:43:26, "A (InputHoldBegin/End): the dialog OPENED" at 6.0 studs, standing at rest].
    --   Inside the trip it FAILED right after the teleport [verified live: fisch log 2026-12-03 02:49:45, "the dialog did not open
    --   within 5 s of the prompt input"]. fireproximityprompt also failed there (02:36:59). Both failures came right after the
    --   teleport, so my reading is that the server still had the old position: a CFrame change on an anchored part does not
    --   replicate. NOT verified. arriveSettleSecs and openTries below are the fix for that reading.
    --   Teleport out and back: verified live, fisch log 2026-12-03 02:36:54-02:37:00 ("ground confirmed" both ways, "dialog closed").
    --   The sell step after the open is verified by hand (02:21:10) but not yet inside a trip.
    --   tripWaitSecs: how long to wait for the model to stream in after arriving (my pick).
    --   arriveSettleSecs: seconds to stand unanchored at the stand before the first prompt input, so the new position replicates (my pick).
    --   openTries: prompt inputs tried before giving up (my pick).
    --   dialogWaitSecs: how long to wait for dialoglink after each prompt input (my pick).
    --   pollSecs: how often the trip re-checks for the model and for dialoglink (my pick; was a hard-coded 0.2).
    --   preSellSecs: wait between dialoglink appearing and the SellAll call (my pick; was a hard-coded 0.5, not verified that
    --     any wait is needed: the 02:21:10 hand sell ran with the dialog already open for a while). Raise it if SellAll inside the
    --     trip answers false or errors while a held-open dialog sells fine.
    --   returnSettleSecs: wait after landing back before the dialog-state log and before casting resumes (my pick; was a hard-coded 1).
    --   retryMaxSecs: cap on the back-off after a failed sell or trip, which grows 5 s per failure in a row (my pick).
    --     Before this change a trip that never opened the dialog counted as a sale and waited a full SellEverySecs.
    -- NPC table cache: the table found by getgc for the merchant is kept and reused while its npc field still matches, so
    --   getgc(true) (the slow part of every sell) runs once per session instead of once per sell. Reuse NOT verified live:
    --   the 02:21:10 match is one call. If the game rebuilds the table, the npc check misses and the scan runs again.
    -- Direct sell (State.DirectSell, off by default): SellAll:InvokeServer(npcTable) with no teleport and no dialog open.
    --   NOT verified. What is known: the client's own call takes the NPC table as its only argument (Dialog lines 656-657), and
    --   with the dialog open from 6 studs it answered true (02:21:10). What is unknown: whether the server checks distance to the
    --   merchant, an open dialog, or anything else (server code unread), and whether the NPC table exists in memory while the
    --   merchant model is streamed out. When the model is missing the cached table from an earlier sell, or a table whose npc
    --   Instance has the merchant's name, is used.
    --   Fallback: when the direct call does not answer true and Sell Trip is on, the trip runs as before. A direct call that
    --   answered not-true followed by a trip that sold, with no catch in between, marks direct sell rejected for the session.
    --   One direct answer of true marks it working; after that a false is read as "nothing to sell" and no trip is run.
    -- Appraise: [Backpack lines 2262-2290 | callsites.txt 2026-12-03 | read from source, not run]
    --   The game's Appraise button: checks gamepass 986882975, then
    --     cost = Net:RemoteFunction("AppraiseAnywhere/GetCost"):InvokeServer()   (only when an item is equipped)
    --     _, message = Net:RemoteFunction("AppraiseAnywhere/Fire"):InvokeServer()
    --   Both calls take no arguments: the server acts on the equipped item. Hold the fish you want appraised.
    --   Gate verified live: fisch log 2026-12-03 01:32, "gamepass 986882975 is not owned".
    -- appraiseSecs: seconds between appraise attempts (my pick).
    -- Bait purchase: BuyBaitController lines 65-80 (callsites.txt 2026-12-03): the buy buttons call
    --   Monetization.BuyProduct:FireServer(ProductId) for a Robux developer product. No coin purchase call exists to use.
    Money = {
        sellRemotePath     = "events.selleverything",
        sellGamepass       = 901839344,
        merchantSellRemote = "events.SellAll",
        merchantLink       = "dialoglink",
        merchantModelPath  = "world.npcs.Merchants.Marc Merchant",
        merchantStand      = Vector3.new(464.0, 150.6, 230.4),
        merchantFace       = Vector3.new(466.2, 151.0, 224.5),   -- Marc Merchant position [merchant_probe.txt]; the trip faces it on arrival
        tripWaitSecs       = 8,
        arriveSettleSecs   = 1.5,
        openTries          = 3,
        dialogWaitSecs     = 3,
        pollSecs           = 0.05,
        preSellSecs        = 0.25,
        returnSettleSecs   = 0.5,
        retryMaxSecs       = 60,
        appraiseRemote     = "AppraiseAnywhere/Fire",
        appraiseCostRemote = "AppraiseAnywhere/GetCost",
        appraiseGamepass   = 986882975,
        appraiseSecs       = 2.0,
    },

    -- Daily reward: [DailyRewardsController lines 134 and 140 | callsites.txt 2026-12-03 | read from source, not run]
    --   the game fires DailyReward/Claim with no arguments after its own reward UI is dismissed. Whether the server
    --   accepts the claim without the UI having been opened is unverified (fired live 2026-12-03 01:41, no reply to read).
    Daily = { remote = "DailyReward/Claim" },

    -- Appraiser trip (first version, a probe). Workspace.world.npcs.Appraiser @ (452.6, 150.5, 206.9)
    --   [fisch_scan.txt, read from a scan]. Not verified: that it has a Talk prompt, what its dialog choices call.
    -- stand: where the trip lands, about 5 studs from the NPC (my pick). holdSecs: how long the dialog stays open after the
    -- probe so you can click the appraise choice yourself with a fish in hand (my pick). file: where the probe writes.
    -- probe: write the dialog dump each trip (it worked on 2026-12-04, so off now). auto: press the appraise choices through
    -- DialogInteract(node, choice). askNode/askChoice and confirmNode/confirmChoice come from appraiser_dialog.txt 2026-12-04.
    Appraiser = { modelPath = "world.npcs.Appraiser", stand = Vector3.new(457.5, 152.5, 207.0), holdSecs = 3,
                  face = Vector3.new(452.6, 150.5, 206.9),   -- the trip faces the Appraiser on arrival
                  file = "appraiser_dialog.txt", printLines = 80, maxLines = 400,
                  probe = false, auto = true, stepSecs = 0.5,
                  askNode = 1, askChoice = 1, confirmNode = 3, confirmChoice = 1,
                  -- Re-appraise: after an appraise the dialog shows node 7, "Can you appraise it again?" (choice 1, callback)
                  --   [appraiser_dialog.txt 2026-12-04]. repeatMax = extra appraises per trip (0 = off, set by the slider).
                  --   NOT verified: that choice 1 of node 7 redoes the appraise in one step (its text carries the cost, so it
                  --   probably has no confirm node, my reading), or that a mutation shows up as sub.Mutation on the fish.
                  repeatMax = 0, againNode = 7, againChoice = 1 },

    -- Read-only scans behind the SCAN tab.
    -- roots: [ReplicatedStorage children | ReelController path client.legacyControllers.ReelController | verified live 2026-12-02]
    --   "shared" holds the library and config modules (remote_map_hits.txt 2026-12-03 hit lines in shared.*).
    -- remote pattern: [reeldec3 lines 927 and 1081: Net:RemoteEvent("Reel/Finish"), Net:RemoteFunction("Reel/Start", -1) | read from source]
    -- filter: the console shows only modules whose path or remote names contain one of these, case-insensitive.
    --   The words come from the video feature list (my pick). An empty list prints everything. The file always holds every module.
    -- textHits: lowercase fragments. Lines in any scanned script containing one are written to hitsFile (my pick).
    -- readTargets: [module paths | remote_map_hits.txt 2026-12-03]. Read Callsites decompiles each and prints the
    --   keyword lines with ctx lines either side (default contextLines). tree = also list the descendants (up to treeMax).
    -- dialogFile / dialogMaxLines: output of Dump Dialog Nodes and its line cap (my picks). That dump matches nodes whose
    --   choices carry a callback; the merchant's sell choices carry run instead (dialog_probe.txt 2026-12-03), so it finds none for them.
    -- dump match fields: active, progress, BuildEndingData [verified live 2026-12-02 23:59: "reel session found"].
    -- dumpWaitSecs: how long an armed dump waits for a live reel (my pick). settleSecs: second dump this long after the first,
    --   to show which fields change (my pick). maxDepth, maxEntries, printChanged, treeMax: my picks.
    Scan = {
        roots        = { "client", "shared" },
        filter       = { "sell", "apprais", "bait", "totem", "enchant", "favo", "nuke", "crab", "spear", "harpoon",
                         "quest", "angler", "shop", "buy", "bobber", "shake", "cast", "olympus", "otter", "event",
                         "zone", "pearl", "rod", "server", "teleport", "daily", "dialog", "merchant",
                         "interact", "prompt", "purchase", "item", "equipment" },
        mapFile      = "remote_map.txt",
        hitsFile     = "remote_map_hits2.txt",   -- remote_map_hits.txt is the 2026-12-03 run, kept
        -- 2026-12-04: the rods for sale are Workspace.world.interactables.<Rod>.PromptTemplate [prompts_near.txt]; the controller that handles
        --   their "View" prompt has not been found (Commerce/TryBuy is the Robux merch shop, not this), so the text hits now look for it.
        textHits     = { "prompttemplate", "interactables", "view [" },
        hitsPerScript = 12,
        stepEvery    = 5,
        dumpWaitSecs = 240,
        settleSecs   = 1.5,
        maxDepth     = 2,
        maxEntries   = 400,
        printChanged = 60,
        treeMax      = 200,
        dumpFile     = "session_dump.txt",
        locFile      = "remote_locations.txt",
        callsiteFile = "callsites9.txt",   -- callsites.txt to callsites8.txt are earlier reads, kept as they were
        dialogFile   = "dialog_nodes.txt",
        dialogMaxLines = 400,
        contextLines = 6,
        printLines   = 60,
        readTargets  = {
            -- 2026-12-04 read for buying rods, reading source only (no hooks: a remote spy got the account kicked, "Invalid Client Behavior").
            --   [remote_map.txt 2026-12-04: RemoteInstanceController names Event RemoteInstance/PromptTrigger and ConfirmationController names
            --   Event ShowPopup, which is the likely path of the rods' "View" prompt then a confirm popup]
            { path = "client.legacyControllers.RemoteInstanceController", kw = { "PromptTrigger", ":FireServer", ":InvokeServer", "Triggered" }, ctx = 14 },
            { path = "client.legacyControllers.ConfirmationController", kw = { "ShowPopup", ":FireServer", ":InvokeServer", "Callback", "Confirm" }, ctx = 14 },
        },
    },

    -- Remote names Locate Remotes asks Net for: { kind, name }.
    -- [kinds and names | remote_map.txt 2026-12-03 | read from source | all 34 resolved, remote_locations.txt 2026-12-03]
    Remotes = {
        { "Function", "Reel/Start" }, { "Event", "Reel/Finish" }, { "Event", "Reel/Abort" },
        { "Function", "FishingRod/Cast" },
        { "Function", "LureShake/Start" }, { "Event", "LureShake/Shake" }, { "Event", "LureShake/Stop" },
        { "Function", "AppraiseAnywhere/Fire" }, { "Function", "AppraiseAnywhere/GetCost" },
        { "Event", "Backpack/Favourite" }, { "Function", "EquipmentBag/SetFavorite" }, { "Event", "BuyBait/Show" },
        { "Function", "ServerBrowser/GetServerList" }, { "Function", "ServerBrowser/TeleportToServer" },
        { "Function", "ServerBrowser/TeleportToRandom" }, { "Function", "ServerBrowser/GetCurrentServer" },
        { "Event", "TeleportService/RequestTeleport" }, { "Function", "RequestTeleportCFrame" },
        { "Function", "CrabCage/Claim" }, { "Function", "CrabCage/Place" },
        { "Function", "Stab/Start" }, { "Event", "Stab/Finish" },
        { "Function", "HarpoonMinigame/Start" }, { "Event", "HarpoonMinigame/Finish" },
        { "Event", "TotemCrafting/StartCraft" }, { "Event", "TotemCrafting/ClaimCraft" },
        { "Function", "EnchantAltar/Interact" }, { "Function", "Enchant/ConfirmTarget" },
        { "Event", "DailyReward/Claim" }, { "Function", "TimeEvent/GetEventTime" }, { "Function", "Angler/GetNeeded" },
        { "Function", "DialogInteract" }, { "Function", "Rod/Equip" }, { "Event", "Bait/Equip" },
    },

    -- [UNSET] values that are not known. false gates the feature and prints one line.
    -- money / bagCount: PlayerGui or Player value paths for the currency and the bag count (not read yet).
    -- eventFolder: Workspace folder that spawned world things appear in. "active" is my pick: Workspace.active holds the island
    --   markers (OceanPOI's) and is where zones and markers are looked up elsewhere in this script [fisch_inspect.txt 2026-12-03].
    --   It was NOT read whether events spawn there. The alert lists what shows up, ignoring player boats, so the names tell us.
    Unset = {
        money          = false,
        bagCount       = false,
        eventFolder    = false,
    },

    -- Teleport tuning. Unverified: all my picks, adjust if landings misbehave.
    --   groundWaitSecs  = how long to hold the character anchored while terrain streams in (Drylands timed out at 8)
    --   markerLift      = how far above a marker's Y to start the downward ray
    --   rayLength       = downward ray length in studs
    --   settleSecs      = pause after the first ground hit, then re-cast so a half-streamed surface doesn't win
    --   waterSearchMax  = outer radius of the ring search for dry ground when the marker hit is water
    --   waterSearchStep = ring spacing for that search
    Teleport = { groundWaitSecs = 25, markerLift = 60, rayLength = 6000, settleSecs = 0.25, waterSearchMax = 400, waterSearchStep = 40 },

    -- Island order of precedence: saved spot (fisch_islands.json) > live part under Workspace.world (paths) > marker.
    -- paths: [folder paths under Workspace.world | Roslit verified live 2026-12-02 (teleported to -1510.4, 129.8, 615.4)]
    --        [spawns.TpSpots.* | find_tps log 2026-12-02 | loaded at that moment]. Mushgrove path is UNVERIFIED.
    -- marker: [runtime VA | build as of scan_islands 2026-12-02 | Workspace.active["OceanPOI's"].<island> part position]
    --         Only X and Z are used, Y is found by raycast. Markers sit up to ~115 studs from a true spawn
    --         (Roslit marker vs verified Roslit spawn), so a marker lands near the island, not on the dock.
    --         Desolate Deep marker is Workspace.zones.player["Desolate Deep Buoy"] instead, not an OceanPOI part.
    --         Teleport log 2026-12-02: Mushgrove, Ancient Isle, Lost Jungle hit Water (dryGround now searches outward),
    --         Sunstone landed at Y -42.4 and Desolate Deep at Y -335.9 (both below the ~126 water surface, unconfirmed).
    Islands = {
        { name = "Moosewood",         paths = { "spawns.Moosewood" },                                      marker = Vector3.new(484.9, 294.6, 274.8) },
        { name = "Roslit",            paths = { "spawns.Roslit", "spawns.TpSpots.roslit" },                marker = Vector3.new(-1496.6, 384.4, 500.7) },
        { name = "Roslit Sub",        paths = { "spawns.TpSpots.roslitsubmarine" } },
        { name = "Volcano",           paths = { "spawns.TpSpots.volcano" }, spot = Vector3.new(-1499.4, 141.0, 758.4) }, -- spot: the Volcano rod shop dock (Steady Rod prompt, scanned live), used when the spawn part has not streamed in
        { name = "Snowcap",           paths = { "spawns.Snowcap" },                                        marker = Vector3.new(2658.3, 492.8, 2550.5) },
        { name = "Sunstone",          paths = { "spawns.Sunstone" },                                       marker = Vector3.new(-1035.4, 427.6, -1144.1) },
        { name = "Mushgrove",         paths = { "spawns.Mushgrove Elevator", "boatspawns.Mushgrove Swamp" }, marker = Vector3.new(2662.1, 397.3, -728.8) },
        { name = "Terrapin",          paths = { "spawns.Terrapin" },                                       marker = Vector3.new(50.3, 298.0, 1992.4) },
        { name = "Forsaken",          paths = { "spawns.Forsaken Shores" },                                marker = Vector3.new(-2801.8, 345.6, 1533.5) },
        { name = "Ancient Isle",      paths = { "spawns.AncientIsle" },                                    marker = Vector3.new(5943.6, 498.5, 507.1) },
        { name = "Castaway",          paths = { "spawns.Castaway Cliffs" },                                marker = Vector3.new(540.5, 406.5, -1955.8) },
        { name = "Grand Reef",        paths = { "spawns.Atlantis" },                                       marker = Vector3.new(-3582.3, 345.6, 518.1) },
        { name = "Scoria Reach",      paths = { "spawns.Scoria Reach" },                                   marker = Vector3.new(-5221.9, 465.8, -1433.6) },
        { name = "Lost Jungle",       paths = { "spawns.Lost Jungle" },                                    marker = Vector3.new(-2775.9, 465.8, -2121.6) },
        -- [runtime VA | build as of teleport log 2026-12-02 | Workspace.world.spawns.Vertigo, verified live]
        -- The zone-volume marker (-45.3, -717.0, 1403.2) landed 350 studs lower, so the real spawn position replaces it.
        { name = "Vertigo",           paths = { "spawns.Vertigo" },                                        marker = Vector3.new(-78.5, -482.7, 1040.3) },
        { name = "Desolate Deep",     paths = { "spawns.DesolateDeep" },                                   marker = Vector3.new(-790.0, 60.0, -3102.0) },
        { name = "Everturn Forest",   paths = {},                                                          marker = Vector3.new(2474.4, 298.0, -2524.0) },
        { name = "Statue Of Sov.",    paths = { "spawns.Statue Elevator" },                                marker = Vector3.new(-13.0, 381.1, -1128.8) },
        { name = "Drylands",          paths = {},                                                          marker = Vector3.new(-6171.2, 644.6, -1155.0) },
        { name = "Northern Summit",   paths = {},                                                          marker = Vector3.new(19590.7, 341.4, 5280.5) },
        { name = "Boreal Pines",      paths = {},                                                          marker = Vector3.new(21572.7, 470.4, 4193.5) },
        { name = "Skycrest",          paths = {},                                                          marker = Vector3.new(3069.3, 1905.4, 942.0) },
    },
    -- Fishing zones: Workspace.zones.fishing holds one Part per zone volume, named for the zone ("Roslit Bay", "Deep Ocean", ...)
    --   [fisch_inspect.txt 2026-12-03: 27 parts, all near Roslit, because StreamingEnabled only loads nearby parts, so the list grows as
    --   you move and press Refresh Zones]. The teleport lands at the part's X and Z on whatever the downward ray hits (water or
    --   ground). A landing on water is moved to the nearest dry ground (dryGround, up to Teleport.waterSearchMax studs) the way island teleports do. rayLift = how far above the part the ray starts (my pick).
    --   NOT verified: that the part's X and Z is a good place to cast from.
    -- waterSearchMax / waterSearchStep: for a boat jump to a zone whose centre is not water, how far out (studs) and in what ring
    --   spacing the nearest water is looked for (my picks).
    -- autoSecs: how often the script adds the zone parts loaded around you to the remembered list on its own (my pick).
    -- Esp: maxDist = studs, events = comma separated words; a fishing zone whose name contains one of them is shown as an event
    Esp = { maxDist = 3000, events = "Hunt,Pool,Megalodon,Whale Shark,Hammerhead,Serpent,Scylla,Octophant,Leviathan,Dragon,Bloop,Storm,Isonade,Kraken,Blue Moon,Surge,Frenzy,Song of Light" },
    Zones = { path = "zones.fishing", file = "fisch_zones.json", autoSecs = 5, rayLift = 60, waterSearchMax = 300, waterSearchStep = 30, scanRing = 300, scanTimeout = 6, scanSettleSecs = 0.4, tourDwellSecs = 1.5 },
    IslandFile = "fisch_islands.json",

    BagLimit        = 40,      -- [assumption, not read from game] items at or above this trigger a sell
    -- Bag count: read from the backpack screen's top bar text, "<n> Items • <m> Stacks"
    --   [PlayerGui.backpack.inventory.Topbar.Label | fisch_visible.txt 2026-12-03 text="14 Items • 21 Stacks", and a screenshot
    --   2026-12-04 "21 Items • 20 Stacks" | read live]. NOT verified: that the label updates while the backpack is closed, and
    --   whether Items or Stacks is what the game's limit counts (Items is used). The count includes crates and relics, which Sell All
    --   does not sell, so after a sale the count can stay high: BagCooldownSecs = minimum gap between bag-triggered sales (my pick).
    -- Character: Speed sets Humanoid.WalkSpeed to speed while on (re-applied every frame, the game may reset it) and restores the
    -- old value when off. Fly sets the root part's velocity every frame from the camera direction and WASD, Space up, Left Ctrl down.
    -- Both are plain local changes [my picks, NOT verified against this game: it may reset them or have checks of its own].
    Char = { speed = 40, flySpeed = 60 },

    -- Boats: the game's own spawn path [client.legacyControllers.QuickAccessController.TargetHandlers.boat lines 33-44 |
    --   callsites3.txt 2026-12-04 | read from source]: if Player attribute LastDock is not "None", Boats/Close:FireServer() and wait for
    --   LastDock to change, then Boats/Spawn:InvokeServer(boatName). Owned boats = keys of require(shared.modules.vessels).library
    --   where vessels:Has(player, key) is true. The driver's seat is a part named "owner" [UtilityBoatController getBoatInfo, line 50].
    -- name: boat to spawn, empty = the first owned one alphabetically. NOT verified: that Spawn seats you (the script sits you
    --   itself when it does not), and that moving a spawned boat to a far zone by PivotTo replicates to the server (the seat owner
    --   usually owns its physics, but no log shows it). seatName, sitWaitSecs, spawnWaitSecs: my picks.
    -- dockNearStuds: closer than this to a dock part, you are not moved before the spawn (my pick).
    Boat = { name = "", seatName = "owner", sitWaitSecs = 4, spawnWaitSecs = 6, dockNearStuds = 40, clearPad = 12, clearStep = 20, clearSearchMax = 240 },
    Bag = { labelPath = "backpack.inventory.Topbar.Label" },
    BagCooldownSecs = 60,
    SellEverySecs   = 300,
    WantedMutation  = "",
    Webhook         = "",
    RareKeywords    = { "Legendary", "Mythical", "Secret", "Psycho" },
    ShakeMs         = 50,      -- milliseconds between shake-button checks (my pick, floor 30 in the loop)
    CastStepSecs    = 8,       -- fallback recast interval when no catch just ended (a cast that did not take)
    -- LineWaitSecs: after a cast the fallback recast stays off this long, so a line that is out waiting for a bite is not clicked
    --   at. Cause of the change: fisch log 2026-12-03 03:05:14-03:09:55, 40 fallback casts 8 s apart, each "level n/a", no shake and
    --   no reel in between. Whether those clicks were what kept the bite away is NOT verified. The value is my pick.
    LineWaitSecs    = 60,
    HistoryMax      = 30,
}

--==================== SERVICES ====================
local Players       = game:GetService("Players")
local RS            = game:GetService("ReplicatedStorage")
local VU            = game:GetService("VirtualUser")
local VIM           = game:GetService("VirtualInputManager")
local HttpService   = game:GetService("HttpService")
local UIS           = game:GetService("UserInputService")
local GuiService    = game:GetService("GuiService")
local RunService    = game:GetService("RunService")
local Workspace     = game:GetService("Workspace")
local Lighting      = game:GetService("Lighting")
local StarterGui    = game:GetService("StarterGui")
local MarketplaceService = game:GetService("MarketplaceService")
local LocalPlayer   = Players.LocalPlayer

-- files live in AMR/Fisch/ like the rest of the hub: the bare file names used below are relative to that folder
local writefile, readfile, isfile
do
    local Env = (getgenv and getgenv()) or {}
    local Dir = "AMR/Fisch/"
    local function Ensure()
        pcall(function()
            if Env.makefolder and Env.isfolder then
                if not Env.isfolder("AMR") then Env.makefolder("AMR") end
                if not Env.isfolder("AMR/Fisch") then Env.makefolder("AMR/Fisch") end
            end
        end)
    end
    if Env.writefile then writefile = function(Name, Data) Ensure() return Env.writefile(Dir .. Name, Data) end end
    if Env.readfile then readfile = function(Name) return Env.readfile(Dir .. Name) end end
    if Env.isfile then isfile = function(Name) return Env.isfile(Dir .. Name) end end
end

--==================== HELPERS ====================
local Extra = {}   -- later features live in this one table: the executor allows only 200 top-level locals in a script

-- Logs live in memory and are shown in the Dev tab (nothing is printed to the console unless Dev > "Also print to the console" is on).
-- A message goes to All and to the category its text belongs to; messages that look like failures also go to Errors.
Extra.logCats = { "All", "Instant", "Reel", "Move", "Money", "Errors" }
Extra.logs = {}
for _, c in ipairs(Extra.logCats) do Extra.logs[c] = {} end
Extra.logVersion = 0
Extra.logPrint = false
local function logPush(cat, line)
    local list = Extra.logs[cat]
    list[#list + 1] = line
    if #list > 300 then table.remove(list, 1) end
end
local function logHas(l, words)
    for _, w in ipairs(words) do if string.find(l, w, 1, true) then return true end end
    return false
end
local function log(msg, cat)
    msg = tostring(msg)
    local l = string.lower(msg)
    local line = os.date("%H:%M:%S") .. " " .. msg
    if not cat then
        if logHas(l, { "instant" }) then cat = "Instant"
        elseif logHas(l, { "teleport", "zone", "island", "landed", "boat", "spot", "ground", "[serverlist]" }) then cat = "Move"
        elseif logHas(l, { "buy", "sell", "appraise", "favourite", "rod", "bait", "daily", "shop", "merchant", "[appraiser]" }) then cat = "Money"
        elseif logHas(l, { "reel", "session", "snap", "fill bar", "progress", "shake", "cast", "fish", "[sessiondump]" }) then cat = "Reel" end
    end
    logPush("All", line)
    if cat and cat ~= "All" then logPush(cat, line) end
    if cat ~= "Errors" and logHas(l, { "failed", "error", "not found", "rejected", "no answer", "could not", "cannot" }) then logPush("Errors", line) end
    Extra.logVersion = Extra.logVersion + 1
    if Extra.logPrint then print("[AMR Fisch] " .. msg) end
end
-- trace: the Instant category (timings of every instant catch)
local function trace(msg) log(msg, "Instant") end

-- One live copy at a time: a new run retires the previous one (its loops stop, its panel is destroyed).
local Run = { alive = true, gui = nil }
do
    local env = (getgenv and getgenv()) or _G
    local prev = env.__AMRFisch
    if type(prev) == "table" then
        prev.alive = false
        if prev.gui then pcall(function() prev.gui:Destroy() end) end
        log("retired a previous copy of this script")
    end
    env.__AMRFisch = Run
end

local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

local function resolve(rootInst, path)
    if not rootInst or type(path) ~= "string" then return nil end
    local node = rootInst
    for part in string.gmatch(path, "[^%.]+") do
        node = node and node:FindFirstChild(part)
        if not node then return nil end
    end
    return node
end

local warned = {}
local function warnOnce(key, msg)
    if warned[key] then return end
    warned[key] = true
    log(msg)
end

-- Like warnOnce, but repeats every secs seconds, for loops whose reason to do nothing can change while the script runs.
-- warnOnce left Auto Appraise and the sell loop silent after their first message, which reads as "broken".
local noted = {}
local function noteEvery(key, secs, msg)
    local now = os.clock()
    if noted[key] and now - noted[key] < secs then return end
    noted[key] = now
    log(msg)
end

local function playerGui() return LocalPlayer:FindFirstChildOfClass("PlayerGui") end
local function character() return LocalPlayer.Character end
local function root()
    local c = character()
    return c and c:FindFirstChild("HumanoidRootPart")
end

-- [derived: rod names contain "Rod" in the log; or the tool carries rodClient]
local function isRod(t)
    return t:IsA("Tool") and (string.find(t.Name, "Rod", 1, true) ~= nil or t:FindFirstChild(Cfg.Rod.marker) ~= nil)
end

local function equippedRod()
    local c = character()
    if not c then return nil end
    for _, t in ipairs(c:GetChildren()) do
        if isRod(t) then return t end
    end
    return nil
end

local function backpackRod()
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    if not bp then return nil end
    for _, t in ipairs(bp:GetChildren()) do
        if isRod(t) then return t end
    end
    return nil
end

-- true when the object and its ScreenGui are actually showing
local function guiShowing(obj)
    if not (obj and obj:IsA("GuiObject") and obj.Visible) then return false end
    local sg = obj:FindFirstAncestorOfClass("ScreenGui")
    return sg ~= nil and sg.Enabled
end

-- screen-space centre of a GuiObject, inset-corrected for VirtualInputManager
local function guiCenter(obj)
    local p, s = obj.AbsolutePosition, obj.AbsoluteSize
    local sg = obj:FindFirstAncestorOfClass("ScreenGui")
    local inset = (sg and sg.IgnoreGuiInset) and 0 or GuiService:GetGuiInset().Y
    return p.X + s.X / 2, p.Y + s.Y / 2 + inset
end

local function guiCenterClick(obj)
    if not guiShowing(obj) then return false end
    local s = obj.AbsoluteSize
    if s.X <= 0 or s.Y <= 0 then return false end
    local x, y = guiCenter(obj)
    VIM:SendMouseButtonEvent(x, y, 0, true, game, 0)
    VIM:SendMouseButtonEvent(x, y, 0, false, game, 0)
    return true
end

local function readNumberValue(path)
    local inst = resolve(LocalPlayer, path)
    if not inst then return nil end
    local ok, v = pcall(function() return inst.Value end)
    if ok and type(v) == "number" and v == v and math.abs(v) < 1e15 then return v end
    return nil
end

local function sendWebhook(text)
    if Cfg.Webhook == "" then return end
    local req = (syn and syn.request) or request or http_request
    if not req then warnOnce("webhook", "no http request function in this executor, webhook off") return end
    pcall(req, {
        Url = Cfg.Webhook, Method = "POST",
        Headers = { ["Content-Type"] = "application/json" },
        Body = HttpService:JSONEncode({ content = text }),
    })
end

-- one-line description of any value, used by the dumps and the server list
local function summarize(v)
    local t = typeof(v)
    if t == "number" or t == "boolean" then return t .. " " .. tostring(v) end
    if t == "string" then return "string \"" .. string.sub(v, 1, 60) .. "\"" end
    if t == "function" then return "function" end
    if t == "table" then
        local n = 0
        for _ in pairs(v) do n += 1 end
        return "table n=" .. n
    end
    if t == "Instance" then
        local ok, full = pcall(function() return v:GetFullName() end)
        return "Instance " .. v.ClassName .. " " .. (ok and full or "?")
    end
    return t .. " " .. tostring(v)
end

--==================== STATE ====================
local State = {
    AutoCast = false, AutoShake = false, AutoReel = false, InstantReel = false,
    AutoEquip = false, AutoSell = false, AutoAppraise = false, AutoBuyBait = false,
    TripSell = true, DirectSell = false,   -- no toggles for these any more: Sell All / Auto Sell All use the trip when the gamepass is missing
    EventAlerts = false, AntiAFK = true,
    Speed = false, Fly = false, ZoneBoat = false,
    FreezeChar = false, NoClip = false, FPSBoost = false, CatchNotify = false,
    InfJump = false, WalkWater = false, Fullbright = false, NoFog = false, InstantCast = false, InstantBobber = false, AutoTreasure = false, AutoWorldChests = false, AutoHarpoonFinish = false, AutoHarpoonFire = false, AutoHarpoonApproach = false, AutoHarpoonHover = false, AppraiserLog = false, SafeMode = false, PlayerEsp = false, EspHealth = true, EventEsp = false,
    AutoFavourite = false,
    ReelSnap = false, FreezeFish = false, NoFail = false, FillBar = false, ProgMod = false,
}
local Stats = { caught = 0, startMoney = nil, bestCatch = "none", startTime = os.clock() }
local SavedSpot = nil
local IslandSaves = {}
local Teleporting = false
-- -math.huge = due at once. It was os.clock(), so with the bag count unread (Cfg.Unset.bagCount) the first Auto Sell
-- only fired SellEverySecs (300 s) after the script started, which looks like Auto Sell doing nothing.
local lastSell = -math.huge
local sellPending = false
local sellBusy = false
local reelHeld = false

-- cast pacing: the reel loop sets castPending when the bar closes, the cast loop consumes it
local lastCastAt = 0
local castPending = false
local reelEndedAt = 0
local lineOut = false     -- set by every cast, cleared when a reel ends
local lineOutAt = 0

-- status line inputs
local castingNow = false
local caughtUntil = 0
local reelIsLive = false

-- SCAN tab state: mapRunning while the remote scan decompiles, readRunning while callsites are read,
-- dialogRunning while dialog nodes are read, dumpArmedAt while waiting for a live reel,
-- dumpRunning while the session fields are being written
local Scan = { mapRunning = false, readRunning = false, dialogRunning = false, dumpArmedAt = nil, dumpRunning = false }

local History = {}

--==================== FEATURES ====================
local function reelGui()
    local pg = playerGui()
    return pg and resolve(pg, Cfg.Gui.reel)
end

local function reelBar()
    local g = reelGui()
    return g and resolve(g, Cfg.Gui.reelBar)
end

local function reelActive()
    return guiShowing(reelBar())
end

-- true while the shake button is on screen (a line is out and the shake phase is running)
local function shakeShowing()
    local pg = playerGui()
    local btn = pg and resolve(pg, Cfg.Gui.shake .. "." .. Cfg.Gui.shakeButton)
    return guiShowing(btn)
end

-- Ready / Casting / Shaking / Waiting (bar up, fish not moving yet) / Reeling / Caught
local function sessionStatus()
    if os.clock() < caughtUntil then return "Caught" end
    if castingNow then return "Casting" end
    if shakeShowing() then return "Shaking" end
    if reelActive() then return reelIsLive and "Reeling" or "Waiting" end
    return "Ready"
end

-- screen X of the fish marker centre, nil when the reel bar or fish is missing
local function reelFishX()
    local bar = reelBar()
    if not guiShowing(bar) then return nil end
    local fish = bar:FindFirstChild(Cfg.Gui.reelFish)
    if not (fish and fish:IsA("GuiObject")) then return nil end
    local x = fish.AbsolutePosition.X + fish.AbsoluteSize.X / 2
    if x ~= x then return nil end
    return x
end

local function mouseAtScreenMiddle(down)
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local vs = cam.ViewportSize
    VIM:SendMouseButtonEvent(vs.X / 2, vs.Y * 0.5, 0, down, game, 0)
end

-- A held mouse button is re-sent every 0.4 s while it should stay down, and a release is always sent: if the game or the executor ever
-- drops one event the state no longer sticks (that was "auto reel sometimes does nothing until the next catch").
local function setReelHold(down)
    local now = os.clock()
    if down == reelHeld and not (down and now - (Run.heldAt or 0) > 0.4) then return end
    mouseAtScreenMiddle(down)
    reelHeld = down
    Run.heldAt = now
end

local function powerMeter()
    local r = root()
    local pb = r and resolve(r, Cfg.Cast.meter)
    if not pb then return nil end
    return pb:FindFirstChild("bar"), pb:FindFirstChild("green")
end

local function meterLevel(bar)
    if not bar:IsA("GuiObject") then return nil end
    return bar.Size.Y.Scale
end

-- level at which the bar enters the green zone (bar fills from the bottom, zone measured from the top)
local function greenStartLevel(green)
    if not green:IsA("GuiObject") then return nil end
    local top = green.Position.Y.Scale - green.AnchorPoint.Y * green.Size.Y.Scale
    return 1 - (top + green.Size.Y.Scale)
end

local function doCast()
    if reelActive() or not equippedRod() then return end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    if State.InstantCast then return Extra.instantCast() end
    lastCastAt = os.clock()
    castingNow = true
    local missCast = (math.random() * 100) >= Cfg.Cast.perfectPct
    local missTarget = 0.3 + math.random() * 0.5
    local vs = cam.ViewportSize
    local x, y = vs.X / 2, vs.Y * 0.6
    VIM:SendMouseButtonEvent(x, y, 0, true, game, 0)
    local t0 = os.clock()
    local level, zone = nil, nil
    local armed = false
    local sawMeter = false
    while os.clock() - t0 < Cfg.Cast.maxHoldSecs do
        local bar, green = powerMeter()
        if Cfg.Cast.useMeter and bar and green then
            sawMeter = true
            local l, gs = meterLevel(bar), greenStartLevel(green)
            if l and gs and l == l and gs == gs then
                level, zone = l, gs
                local thr = missCast and missTarget or (gs - Cfg.Cast.lead)
                if l < math.min(0.5, thr - 0.05) then armed = true end
                if armed and l >= thr then break end
            end
        elseif os.clock() - t0 >= Cfg.Cast.holdSecs then
            warnOnce("meter2", "power meter not usable under HumanoidRootPart." .. Cfg.Cast.meter .. ", using timed hold.")
            break
        end
        RunService.Heartbeat:Wait()
    end
    VIM:SendMouseButtonEvent(x, y, 0, false, game, 0)
    castingNow = false
    log(string.format("cast released after %.2fs | level %s | zone starts %s%s",
        os.clock() - t0, level and string.format("%.3f", level) or "n/a", zone and string.format("%.3f", zone) or "n/a",
        missCast and " | off-zone on purpose" or ""))
    -- No power meter ever showed: the click did not start a cast (the rod was still busy, usually right after a catch). Try again in about a
    -- second instead of waiting out the whole line timeout; after two misses in a row assume the meter just is not readable and carry on.
    if Cfg.Cast.useMeter and not sawMeter and (Run.castMiss or 0) < 2 then
        Run.castMiss = (Run.castMiss or 0) + 1
        log("cast did not start (no power meter appeared), trying again shortly (" .. Run.castMiss .. ")")
        lineOut = false
        lastCastAt = os.clock() - Cfg.CastStepSecs + 1.0
        return
    end
    Run.castMiss = 0
    lineOut = true
    lineOutAt = os.clock()
end

local function doShake()
    local pg = playerGui()
    if not pg then return end
    local btn = resolve(pg, Cfg.Gui.shake .. "." .. Cfg.Gui.shakeButton)
    if not guiShowing(btn) then return end
    -- A mouse click at the button's centre misses: the button moves while it tweens in. So the button is activated without any position:
    -- 1) the button's own connected handlers are fired, 2) otherwise it is selected and Return is pressed, 3) last, the old click.
    -- NOT verified in game which of the three the executor supports.
    if btn:IsA("GuiButton") and getconnections then
        local fired = false
        for _, name in ipairs({ "MouseButton1Click", "Activated", "MouseButton1Down", "MouseButton1Up" }) do
            local okc, conns = pcall(function() return getconnections(btn[name]) end)
            if okc and type(conns) == "table" then
                for _, c in ipairs(conns) do
                    if pcall(function() c:Fire() end) then fired = true end
                end
            end
        end
        if fired then return end
    end
    local okSel = pcall(function()
        GuiService.SelectedObject = btn
        VIM:SendKeyEvent(true, Enum.KeyCode.Return, false, game)
        VIM:SendKeyEvent(false, Enum.KeyCode.Return, false, game)
    end)
    pcall(function() GuiService.SelectedObject = nil end)
    if not okSel then guiCenterClick(btn) end
end

-- After an instant finish or a snap the game's own cleanup is not trusted to give the controls back (the mobile thumbstick vanished).
-- NOT verified as the cause: this only re-enables the control module and the touch gui.
Extra.restoreControls = function()
    pcall(function()
        local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
        local pm = scripts and scripts:FindFirstChild("PlayerModule")
        if pm then require(pm):GetControls():Enable() end
    end)
    pcall(function()
        local pg = playerGui()
        local tg = pg and pg:FindFirstChild("TouchGui")
        if tg and tg:IsA("ScreenGui") then tg.Enabled = true end
    end)
    pcall(function() GuiService.SelectedObject = nil end)
end

local reelPrev = nil
local reelLogT = 0

local function doReelStep()
    local bar = reelBar()
    if not guiShowing(bar) then setReelHold(false) reelPrev = nil return false end
    local fish = bar:FindFirstChild(Cfg.Gui.reelFish)
    local ply  = bar:FindFirstChild(Cfg.Gui.reelPlayer)
    if not (fish and ply and fish:IsA("GuiObject") and ply:IsA("GuiObject")) then
        warnOnce("reel", "reel fish/playerbar not found under PlayerGui." .. Cfg.Gui.reel .. ", auto reel gated.")
        setReelHold(false)
        return false
    end
    local barW = bar.AbsoluteSize.X
    local fx = fish.AbsolutePosition.X + fish.AbsoluteSize.X / 2
    local px = ply.AbsolutePosition.X + ply.AbsoluteSize.X / 2
    if barW <= 0 or fx ~= fx or px ~= px then setReelHold(false) return false end

    local now = os.clock()
    local vf, vp = 0, 0
    if reelPrev then
        local dt = now - reelPrev.t
        if dt > 0.001 then
            local a = Cfg.Reel.smooth
            vf = reelPrev.vf * (1 - a) + ((fx - reelPrev.fx) / dt) * a
            vp = reelPrev.vp * (1 - a) + ((px - reelPrev.px) / dt) * a
        else
            vf, vp = reelPrev.vf, reelPrev.vp
        end
    end
    reelPrev = { t = now, fx = fx, px = px, vf = vf, vp = vp }

    -- double-integrator switching rule: hold when the predicted stopping point still falls short of the fish
    local A = Cfg.Reel.accel * barW
    local e = fx - px
    local ev = vf - vp
    local s = e + ev * math.abs(ev) / (2 * A)
    if not Cfg.Reel.holdMovesRight then s = -s end
    local dead = ply.AbsoluteSize.X * Cfg.Reel.deadzone
    if s > dead then
        setReelHold(true)
    elseif s < -dead then
        setReelHold(false)
    end

    if Cfg.Reel.debug and now - reelLogT > 0.5 then
        reelLogT = now
        log(string.format("reel e=%.0f ev=%.0f s=%.0f wantHold=%s gameSeesMouse=%s",
            e, ev, s, tostring(reelHeld), tostring(UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1))))
    end
    return true
end

-- Net-routed remote calls -----------------------------------------------------------
-- The game builds remotes with Net:RemoteFunction(name) / Net:RemoteEvent(name) from ReplicatedStorage.packages.Net.
-- These helpers make the same calls, so a remote is reached the way the game reaches it.
local netApiCache = nil
local function netApi()
    if netApiCache then return netApiCache end
    local mod = resolve(RS, Cfg.Net.module)
    if not (mod and mod:IsA("ModuleScript")) then
        warnOnce("net1", "Net module not found or not a ModuleScript: ReplicatedStorage." .. Cfg.Net.module)
        return nil
    end
    local ok, api = pcall(require, mod)
    if not ok then
        warnOnce("net2", "Net require failed: " .. tostring(api))
        return nil
    end
    if api == nil or (type(api) ~= "table" and type(api) ~= "userdata") then
        warnOnce("net3", "Net module returned " .. typeof(api) .. ", expected a table")
        return nil
    end
    netApiCache = api
    return api
end

-- kind is "Function" or "Event". Returns the object Net hands back, or nil and a reason.
local function netRemote(kind, name)
    local api = netApi()
    if not api then return nil, "Net module unavailable" end
    local ok, r = pcall(function()
        if kind == "Function" then return api:RemoteFunction(name) end
        return api:RemoteEvent(name)
    end)
    if not ok then return nil, tostring(r) end
    if r == nil then return nil, "Net returned nil" end
    return r
end

-- ok, result... A Function call yields until the server answers.
local function callRemote(kind, name, ...)
    local r, why = netRemote(kind, name)
    if not r then return false, why end
    if kind == "Function" then
        return pcall(function(...) return r:InvokeServer(...) end, ...)
    end
    return pcall(function(...) return r:FireServer(...) end, ...)
end

-- Finds the live reel session table in the GC: the object ReelController passes to EndMinigame.
-- Returns the table, or nil and a reason. getgc(true) is heavy, so this runs once per reel, never per frame.
local function findReelSession(exclude)
    if not getgc then return nil, "this executor has no getgc" end
    local ok, objs = pcall(getgc, true)
    if not ok or type(objs) ~= "table" then return nil, "getgc failed: " .. tostring(objs) end
    local found, count = nil, 0
    for _, t in ipairs(objs) do
        if type(t) == "table" and t ~= exclude
            and rawget(t, "active") == true
            and type(rawget(t, "progress")) == "number"
            and rawget(t, "BuildEndingData") ~= nil then
            count += 1
            if not found then found = t end
        end
    end
    if not found then return nil, "no table with active, progress and BuildEndingData" end
    if count > 1 then log("reel session scan: " .. count .. " candidates, using the first (the previous reel's table is skipped)") end
    return found
end

local reelApiCache = nil
local function reelApi()
    if reelApiCache then return reelApiCache end
    local mod = resolve(RS, Cfg.Instant.module)
    if not (mod and mod:IsA("ModuleScript")) then
        log("instant reel: not a ModuleScript or not found: " .. Cfg.Instant.module)
        return nil
    end
    local ok, api = pcall(require, mod)
    if not ok then
        log("instant reel: require failed: " .. tostring(api))
        return nil
    end
    if type(api) ~= "table" or type(api.EndMinigame) ~= "function" then
        log("instant reel: the module returned no EndMinigame function")
        return nil
    end
    reelApiCache = api
    return api
end

-- Ends the reel the way the game ends it: EndMinigame(session, win).
-- It yields (BuildEndingData:InvokeAsync), so callers run it in its own thread.
local function endReel(session, win, tag)
    if not session then
        log(tag .. ": no live session table, the controller reels this one")
        return false
    end
    if rawget(session, "active") ~= true then
        log(tag .. ": the session had already ended")
        return false
    end
    local api = reelApi()
    if not api then return false end
    local ok, err = pcall(api.EndMinigame, session, win)
    if ok then
        log(tag .. ": EndMinigame called on the live session, win=" .. tostring(win))
    else
        log(tag .. ": EndMinigame failed: " .. tostring(err))
    end
    return ok
end

local function doInstantReel(session)
    local win = Cfg.Instant.win
    if Cfg.Instant.failPct > 0 and (math.random() * 100) < Cfg.Instant.failPct then
        win = false
    end
    return endReel(session, win, "instant reel")
end

-- session field helpers -------------------------------------------------------------
local function sessionCore(session, key)
    local core = rawget(session, "core")
    if type(core) ~= "table" then return nil end
    local sub = rawget(core, key)
    if type(sub) ~= "table" then return nil end
    return sub
end

-- Every frame while a session is live: keep the pause and no-fail flags set.
local function applyReelTick(session)
    if rawget(session, "active") ~= true then return end
    if State.FreezeFish then
        local f = sessionCore(session, "fish")
        if f and rawget(f, "MovementPaused") ~= true then rawset(f, "MovementPaused", true) end
    end
    if State.NoFail then
        local m = sessionCore(session, "minigame")
        if m and rawget(m, "NoFail") ~= true then rawset(m, "NoFail", true) end
    end
end

-- Once per reel, right after the session is found.
local function applyReelOnce(session)
    if State.FillBar then
        local before = rawget(session, "progress")
        rawset(session, "progress", 100)
        log("fill bar: session.progress " .. tostring(before) .. " -> 100")
    end
    if State.ProgMod then
        local m = sessionCore(session, "minigame")
        local v = m and rawget(m, "_progressModifier")
        if typeof(v) == "Instance" and v:IsA("NumberValue") then
            local old = v.Value
            v.Value = Cfg.Tweak.progMod
            log(string.format("progress modifier: %s %s -> %s", v.Name, tostring(old), tostring(Cfg.Tweak.progMod)))
        else
            log("progress modifier: core.minigame._progressModifier is not a NumberValue on this session")
        end
    end
end

local function parseWanted()
    local tokens = {}
    for piece in string.gmatch(Cfg.Snap.wanted or "", "[^,]+") do
        local t = string.lower((string.gsub(piece, "^%s*(.-)%s*$", "%1")))
        if t ~= "" then tokens[#tokens + 1] = t end
    end
    return tokens
end

-- keep (true/false/nil), description. nil = the fish data could not be read, so nothing is snapped.
local function snapVerdict(session)
    local fish = rawget(session, "fish")
    if type(fish) ~= "table" then return nil, "no fish table on the session" end
    local name = rawget(fish, "Name")
    local weight = rawget(fish, "Weight")
    if type(name) ~= "string" then return nil, "no fish name on the session" end
    local tokens = parseWanted()
    local nameOk = #tokens == 0
    local lname = string.lower(name)
    for _, tok in ipairs(tokens) do
        if string.find(lname, tok, 1, true) then nameOk = true break end
    end
    local weightOk = (type(weight) ~= "number") or weight >= Cfg.Snap.minWeight
    return nameOk and weightOk, string.format("%s weight %s", name, tostring(weight))
end

local function doEquip()
    if equippedRod() then return end
    local hum = character() and character():FindFirstChildOfClass("Humanoid")
    local rod = backpackRod()
    if hum and rod then hum:EquipTool(rod) end
end

local function bagCount()
    if Cfg.Unset.bagCount then return readNumberValue(Cfg.Unset.bagCount) end
    local pg = playerGui()
    local lbl = pg and resolve(pg, Cfg.Bag.labelPath)
    if lbl and lbl:IsA("TextLabel") then
        local n = string.match(lbl.Text, "(%d+)%s*Items")
        if n then return tonumber(n) end
    end
    return nil
end

-- Gamepass check, cached per id. true / false, or nil when the lookup itself failed.
local passOwned = {}
local function ownsPass(id)
    if passOwned[id] ~= nil then return passOwned[id] end
    local ok, owns = pcall(function()
        return MarketplaceService:UserOwnsGamePassAsync(LocalPlayer.UserId, id)
    end)
    if ok then
        passOwned[id] = owns and true or false
        return passOwned[id]
    end
    return nil
end

-- Assigned in the teleport section below, after the ground-wait helpers it needs exist.
local merchantTrip = nil

-- Merchant sell: the dialog's own call, run:InvokeServer(u16) on events.SellAll, see Cfg.Money.
-- u16 is the NPC table of the open dialog. It is found in the GC as the table whose npc field is the merchant model
-- (verified live 2026-12-03 02:21: the match returned a table and SellAll answered true).
-- The table is cached after the first scan (see "NPC table cache" in Cfg.Money): getgc(true) is the slow part of a sell.
local npcCache = nil

local function merchantName()
    return string.match(Cfg.Money.merchantModelPath, "([^%.]+)$")
end

-- 4 = npc is the model and the table has a dialog field, 3 = npc is the model,
-- 2 = npc only has the merchant's name and a dialog field, 1 = name only, 0 = no match.
local function npcScore(t, model, name)
    local n = rawget(t, "npc")
    if typeof(n) ~= "Instance" then return 0 end
    local hasDialog = type(rawget(t, "dialog")) == "table"
    if model and n == model then return hasDialog and 4 or 3 end
    local okn, nm = pcall(function() return n.Name end)
    if okn and nm == name then return hasDialog and 2 or 1 end
    return 0
end

-- model may be nil (merchant streamed out): then only a name match is possible.
-- Returns the table, or nil and a reason.
local function findNpcTable(model, name)
    if npcCache then
        local s = npcScore(npcCache, model, name)
        -- with the model present, only an exact npc match is reused; without it, the name is all there is to check
        if (model and s >= 3) or (not model and s >= 1) then return npcCache end
    end
    if not getgc then return nil, "this executor has no getgc" end
    local ok, objs = pcall(getgc, true)
    if not ok or type(objs) ~= "table" then return nil, "getgc failed: " .. tostring(objs) end
    local pick, best, count = nil, 0, 0
    for _, t in ipairs(objs) do
        if type(t) == "table" then
            local s = npcScore(t, model, name)
            if s > 0 then
                count += 1
                if s > best then pick, best = t, s end
            end
        end
    end
    if not pick then
        return nil, "no table in memory has npc == " .. (model and summarize(model) or ("an Instance named " .. tostring(name)))
    end
    local keys = {}
    for k in pairs(pick) do keys[#keys + 1] = tostring(k) end
    table.sort(keys)
    log(string.format("merchant sell: %d table(s) with npc matching %s (%s match), cached one with keys: %s",
        count, tostring(name), best >= 3 and "exact" or "name-only", table.concat(keys, ", ")))
    npcCache = pick
    return pick
end

local function dialogNpcTable()
    local c = character()
    local link = c and c:FindFirstChild(Cfg.Money.merchantLink)
    if not link then
        return nil, "no " .. Cfg.Money.merchantLink .. " on the character: open the merchant dialog and leave it open"
    end
    local okv, model = pcall(function() return link.Value end)
    if not okv or typeof(model) ~= "Instance" then
        return nil, Cfg.Money.merchantLink .. " holds no Instance"
    end
    return findNpcTable(model, model.Name)
end

-- manual = true logs every time, false (the loop) logs a failure reason once.
-- Returns the server's answer (true = sold, false = nothing to sell), or nil when the call was not made or errored.
local function doMerchantSell(manual)
    local function fail(key, msg)
        if manual then log("merchant sell: " .. msg) else warnOnce(key, "merchant sell: " .. msg) end
        return nil
    end
    local npc, why = dialogNpcTable()
    if not npc then return fail("merchantnpc", why) end
    local rem = resolve(RS, Cfg.Money.merchantSellRemote)
    if not (rem and rem:IsA("RemoteFunction")) then
        return fail("merchantrem", "ReplicatedStorage." .. Cfg.Money.merchantSellRemote .. " is missing or not a RemoteFunction")
    end
    local ok, res = pcall(function() return rem:InvokeServer(npc) end)
    if not ok then return fail("merchantcall", "call to " .. Cfg.Money.merchantSellRemote .. " failed: " .. tostring(res)) end
    log("merchant sell: " .. Cfg.Money.merchantSellRemote .. " returned " .. tostring(res)
        .. (res == true and " (sold)" or (res == false and " (nothing to sell)" or "")))
    return res
end

-- Direct sell: the same SellAll call with no dialog open and no teleport. NOT verified, see "Direct sell" in Cfg.Money.
-- directState: nil = not known yet, "works" = answered true this session, "rejected" = a trip sold right after it did not.
local directState = nil
local directTriedFor = nil   -- the lastSell value of the round direct sell was last tried in (one try per round from the loop)

local function directEligible()
    return State.DirectSell and directState ~= "rejected" and directTriedFor ~= lastSell
end

-- Returns the server's answer, or nil when the call was not made or errored.
local function doDirectSell()
    local rem = resolve(RS, Cfg.Money.merchantSellRemote)
    if not (rem and rem:IsA("RemoteFunction")) then
        log("direct sell: ReplicatedStorage." .. Cfg.Money.merchantSellRemote .. " is missing or not a RemoteFunction")
        return nil
    end
    local name = merchantName()
    local model = resolve(Workspace, Cfg.Money.merchantModelPath)
    local npc, why = findNpcTable(model, name)
    if not npc then
        log("direct sell: " .. tostring(why) .. (model and "" or " (merchant model not streamed in; one Sell Trip fills the cache)"))
        return nil
    end
    local r = root()
    local dist = r and (r.Position - Cfg.Money.merchantStand).Magnitude or -1
    local ok, res = pcall(function() return rem:InvokeServer(npc) end)
    if not ok then
        log("direct sell: call to " .. Cfg.Money.merchantSellRemote .. " failed: " .. tostring(res))
        return nil
    end
    log(string.format("direct sell: %s returned %s (type %s) from %.0f studs off the merchant stand, model %s",
        Cfg.Money.merchantSellRemote, tostring(res), typeof(res), dist, model and "streamed in" or "NOT streamed in"))
    if res == true and directState ~= "works" then
        directState = "works"
        log("direct sell: answered true with no dialog open, marked working for this session")
    end
    return res
end

-- Auto Favourite ---------------------------------------------------------------------
local favSent = {}
local favBusy = false

-- The backpack's itemId -> { name, sub } table. Returns it, or nil and a reason.
local favCache, favCacheN, favCacheAt = nil, 0, 0
local function findBackpackItems()
    if favCache and os.clock() - favCacheAt < Cfg.Fav.rescanSecs then return favCache, favCacheN end
    if not getgc then return nil, "this executor has no getgc" end
    local ok, objs = pcall(getgc, true)
    if not ok or type(objs) ~= "table" then return nil, "getgc failed: " .. tostring(objs) end
    local best, bestN = nil, 0
    for _, t in ipairs(objs) do
        if type(t) == "table" then
            local n, allItems = 0, true
            for _, v in pairs(t) do
                if type(v) == "table" and type(rawget(v, "name")) == "string" and type(rawget(v, "sub")) == "table" then
                    n += 1
                else
                    allItems = false
                    break
                end
            end
            if allItems and n > bestN then best, bestN = t, n end
        end
    end
    if not best then return nil, "no table of { name, sub } items found in memory" end
    favCache, favCacheN, favCacheAt = best, bestN, os.clock()
    return best, bestN
end

local function parseFavNames()
    local tokens = {}
    for piece in string.gmatch(Cfg.Fav.wanted or "", "[^,]+") do
        local t = string.lower((string.gsub(piece, "^%s*(.-)%s*$", "%1")))
        if t ~= "" then tokens[#tokens + 1] = t end
    end
    return tokens
end

-- Yields (task.wait between calls). Returns how many items it newly favourited.
local function favouriteSweep(manual)
    if favBusy then return 0 end
    favBusy = true
    local okSweep, res = pcall(function()
    local items, n = findBackpackItems()
    if not items then
        warnOnce("favitems", "favourite: " .. tostring(n))
        return 0
    end
    local tokens = parseFavNames()
    local checked, sent = 0, 0
    for id, it in pairs(items) do
        checked += 1
        local sub = rawget(it, "sub")
        if not rawget(sub, "Favourited") and not favSent[id] then
            local name = rawget(it, "name")
            local lname = string.lower(name)
            local why = nil
            if Cfg.Fav.mutation and rawget(sub, "Mutation") ~= nil then
                why = "mutation " .. tostring(rawget(sub, "Mutation"))
            end
            if not why then
                for _, tok in ipairs(tokens) do
                    if string.find(lname, tok, 1, true) then why = "name matches " .. tok break end
                end
            end
            local w = rawget(sub, "Weight")
            if not why and Cfg.Fav.minWeight > 0 and type(w) == "number" and w >= Cfg.Fav.minWeight then
                why = "weight " .. tostring(w)
            end
            if why then
                favSent[id] = true
                local ok, err = callRemote("Event", "Backpack/Favourite", id, true)
                log(string.format("favourite: %s %s kg (id %s) %s -> %s", name, tostring(w), tostring(id), why,
                    ok and "sent" or ("failed: " .. tostring(err))))
                sent += 1
                task.wait(Cfg.Fav.stepSecs)
            end
        end
    end
    if sent > 0 or manual == true then
        log(string.format("favourite: %d items checked in a table of %s, %d newly favourited", checked, tostring(n), sent))
    end
    return sent
    end)
    favBusy = false
    if not okSweep then
        log("favourite failed: " .. tostring(res))
        return 0
    end
    return res
end

-- Sell: the game's own Sell button path. Gamepass check, then ReplicatedStorage.events.selleverything:InvokeServer().
-- It sells every fish that is not favourited. A falsy return means nothing sellable.
-- Without the gamepass the merchant route is used instead: with the dialog open it sells at once, otherwise
-- Direct Sell (when on) tries SellAll from where you stand, then Sell Trip (when on) walks to the merchant and opens it.
-- manual = the Sell Now button: direct sell is tried even if the loop already tried it this round, the trip runs even with
-- the Sell Trip toggle off (pressing Sell Now is the ask), and every failure is logged, not only the first.
-- Returns false when the sell should be retried soon (trip skipped or failed), true when this round is done.
local function doSell(manual)
    manual = manual == true
    local function say(key, msg)
        if manual then log(msg) else warnOnce(key, msg) end
    end
    if State.AutoFavourite then pcall(favouriteSweep) end
    if ownsPass(Cfg.Money.sellGamepass) == false then
        warnOnce("sellpass", "sell: gamepass " .. Cfg.Money.sellGamepass .. " is not owned, so the game's own Sell button is out. "
            .. "Using the merchant's SellAll instead. It needs the merchant dialog open; Sell Trip opens it for you.")
        local c = character()
        local dialogOpen = c ~= nil and c:FindFirstChild(Cfg.Money.merchantLink) ~= nil
        if dialogOpen then
            doMerchantSell(manual)
            return true
        end

        local directRan, directAnswer, caughtAtDirect = false, nil, Stats.caught
        if State.DirectSell and directState ~= "rejected" and (manual or directTriedFor ~= lastSell) then
            directTriedFor = lastSell
            directRan = true
            directAnswer = doDirectSell()
            if directAnswer == true then return true end
            if directAnswer == false and directState == "works" then return true end   -- known-good remote: nothing to sell
            if not State.TripSell and not manual then
                log("direct sell: no sale and Sell Trip is off, so there is no fallback this round")
                return true
            end
            log("direct sell: no sale, falling back to the Sell Trip")
        end

        if (State.TripSell or manual) and merchantTrip then
            local ran, tripAnswer = merchantTrip()
            -- false = the trip was skipped, nil answer = it never reached the sell step: both retry after the back-off
            if ran ~= true or tripAnswer == nil then return false end
            if directRan and directAnswer ~= true and tripAnswer == true and directState ~= "works" then
                if Stats.caught == caughtAtDirect then
                    directState = "rejected"
                    log("direct sell: the server answered " .. tostring(directAnswer) .. " with no dialog, then the trip sold. "
                        .. "Reading that as the server refusing direct sells; direct sell is off until the script is run again.")
                else
                    log("direct sell: inconclusive, a fish was caught between the direct call and the trip")
                end
            end
            return true
        end
        -- Before: doMerchantSell(false) here, which warned once about the missing dialog and then stayed silent every round.
        log("sell: nothing to sell with. The sell gamepass is not owned, the merchant dialog is not open, and Sell Trip and "
            .. "Direct Sell are off. Turn on Sell Trip (verified route) or Direct Sell (unverified), or press Sell Now.")
        return true
    end
    local rem = resolve(RS, Cfg.Money.sellRemotePath)
    if not (rem and rem:IsA("RemoteFunction")) then
        say("sellrem", "sell: ReplicatedStorage." .. Cfg.Money.sellRemotePath .. " is missing or not a RemoteFunction")
        return true
    end
    local ok, res = pcall(function() return rem:InvokeServer() end)
    if not ok then
        say("sellfail", "sell: call to " .. Cfg.Money.sellRemotePath .. " failed: " .. tostring(res))
        return true
    end
    log("sell: selleverything returned " .. tostring(res) .. (res and "" or " (no sellable fish)"))
    return true
end

-- Appraise Anywhere: the game's own button checks gamepass Cfg.Money.appraiseGamepass, asks GetCost, then calls Fire.
-- Both remotes take no arguments and act on the equipped item. Hold the fish you want appraised.
-- test = the Test Appraise button: one call that skips this script's gamepass check, to read what the server answers without
-- the pass. The game's own button checks the pass on the client; whether the server checks it too is NOT known (server code
-- unread). If the server does not check, each call costs in-game currency like the real button.
-- Before: holding the rod or nothing returned silently every 2 s, and the gamepass gate warned once, so the toggle looked dead.
local appraiseStatusSet = nil   -- set by the UI: shows the latest appraise message on the MONEY tab
local function appraiseNote(msg)
    if appraiseStatusSet then appraiseStatusSet(msg) end
end

local function doAppraise(test)
    test = test == true
    local function say(key, msg)
        appraiseNote(msg)
        if test then log(msg) else noteEvery(key, 30, msg) end
    end
    local rod = equippedRod()
    local c = character()
    local held = c and c:FindFirstChildOfClass("Tool")
    if not held or held == rod or isRod(held) then
        say("appraisehold", "appraise: hold the fish you want appraised (it acts on the equipped item; now holding "
            .. (held and held.Name or "nothing") .. ")")
        return
    end
    if Cfg.WantedMutation ~= "" and string.find(held.Name, Cfg.WantedMutation, 1, true) then
        State.AutoAppraise = false
        log("wanted mutation reached on " .. held.Name .. ", appraise stopped")
        return
    end
    if not test and ownsPass(Cfg.Money.appraiseGamepass) == false then
        say("appraisepass", "auto appraise gated: gamepass " .. Cfg.Money.appraiseGamepass
            .. " is not owned, and the game's own Appraise button checks it too. Test Appraise makes one call without the check.")
        return
    end
    local okc, cost = callRemote("Function", Cfg.Money.appraiseCostRemote)
    local ok, a, b = callRemote("Function", Cfg.Money.appraiseRemote)
    if not ok then
        say("appraisefail", "appraise: call to " .. Cfg.Money.appraiseRemote .. " failed: " .. tostring(a))
        return
    end
    log(string.format("appraise%s: %s | cost %s | Fire returned %s, %s", test and " (test, no gamepass check)" or "",
        held.Name, okc and tostring(cost) or "n/a", tostring(a), tostring(b)))
    if a == nil and b == nil then
        appraiseNote(string.format("%s: the server returned nothing, so it did NOT appraise (cost shown was %s). "
            .. "It most likely needs the Appraise gamepass.", held.Name, okc and tostring(cost) or "n/a"))
    else
        appraiseNote(string.format("Appraise pressed on %s (cost %s, server answered %s%s)", held.Name,
            okc and tostring(cost) or "n/a", tostring(a), b ~= nil and (", " .. tostring(b)) or ""))
    end
end

-- Bait: the buy buttons call Monetization.BuyProduct:FireServer(ProductId), a Robux developer product (BuyBaitController
-- lines 65-80). No coin purchase call exists, so this stays gated.
local function doBuyBait()
    warnOnce("bait", "auto buy bait gated: the game's bait buy buttons fire a Robux developer product "
        .. "(Monetization.BuyProduct), there is no coin purchase remote to call.")
end

local function claimDaily()
    task.spawn(function()
        local ok, res = callRemote("Event", Cfg.Daily.remote)
        log(ok and ("daily reward: " .. Cfg.Daily.remote .. " fired with no arguments, check your inventory for the reward")
            or ("daily reward failed: " .. tostring(res)))
    end)
end

-- SCAN: remote map ----------------------------------------------------------------
-- Read-only. Decompiles every script under each ReplicatedStorage.<Cfg.Scan.roots> entry, lists the remotes each one names
-- and the lines that contain Cfg.Scan.textHits. No hooks, no remote calls.

local function mapMatchesFilter(path, names)
    local filter = Cfg.Scan.filter
    if #filter == 0 then return true end
    local hay = { string.lower(path) }
    for _, n in ipairs(names) do
        hay[#hay + 1] = string.lower(n)
    end
    for _, text in ipairs(hay) do
        for _, kw in ipairs(filter) do
            if string.find(text, kw, 1, true) then return true end
        end
    end
    return false
end

local function runRemoteMap()
    if Scan.mapRunning then log("remote map: already running") return end
    if not decompile then log("remote map: this executor has no decompile function") return end

    local scripts = {}
    for _, rootName in ipairs(Cfg.Scan.roots) do
        local rootInst = RS:FindFirstChild(rootName)
        if rootInst then
            for _, d in ipairs(rootInst:GetDescendants()) do
                if d:IsA("LuaSourceContainer") then scripts[#scripts + 1] = d end
            end
        else
            log("remote map: ReplicatedStorage." .. rootName .. " not found")
        end
    end
    if #scripts == 0 then log("remote map: no scripts to read") return end

    Scan.mapRunning = true
    task.spawn(function()
        local ok, err = pcall(function()
            log("remote map: scripts under " .. table.concat(Cfg.Scan.roots, ", ") .. ": " .. #scripts)

            local fileLines, hitLines = {}, {}
            local failures, withRemotes, shown = 0, 0, 0
            for i, s in ipairs(scripts) do
                if not Run.alive then return end
                local dok, src = pcall(decompile, s)
                if dok and type(src) == "string" then
                    local names, seen = {}, {}
                    for kind, name in string.gmatch(src, "[%w_]+:Remote(%a+)%(\"([^\"]+)\"") do
                        local key = kind .. " " .. name
                        if not seen[key] then
                            seen[key] = true
                            names[#names + 1] = key
                        end
                    end
                    if #names > 0 then
                        withRemotes += 1
                        local line = s:GetFullName() .. ": " .. table.concat(names, "; ")
                        fileLines[#fileLines + 1] = line
                        if mapMatchesFilter(s:GetFullName(), names) then
                            shown += 1
                            log("[remotemap] " .. line)
                        end
                    end
                    local ln, perScript = 0, 0
                    for line in string.gmatch(src, "([^\n]*)\n?") do
                        ln += 1
                        if perScript < Cfg.Scan.hitsPerScript then
                            local low = string.lower(line)
                            for _, kw in ipairs(Cfg.Scan.textHits) do
                                if string.find(low, kw, 1, true) then
                                    perScript += 1
                                    hitLines[#hitLines + 1] = string.format("%s:%d: %s", s:GetFullName(), ln,
                                        string.sub((string.gsub(line, "^%s+", "")), 1, 160))
                                    break
                                end
                            end
                        end
                    end
                else
                    failures += 1
                end
                if i % Cfg.Scan.stepEvery == 0 then task.wait() end
            end

            log(string.format("remote map done: %d scripts, %d decompile failures, %d modules name remotes, %d shown, %d text hits",
                #scripts, failures, withRemotes, shown, #hitLines))
            if writefile then
                local wok, werr = pcall(writefile, Cfg.Scan.mapFile, table.concat(fileLines, "\n"))
                log(wok and ("remote map written to " .. Cfg.Scan.mapFile .. " in the executor workspace folder")
                    or ("remote map writefile failed: " .. tostring(werr)))
                local hok, herr = pcall(writefile, Cfg.Scan.hitsFile, table.concat(hitLines, "\n"))
                log(hok and ("text hits written to " .. Cfg.Scan.hitsFile) or ("text hits writefile failed: " .. tostring(herr)))
            else
                log("remote map: no writefile in this executor, the console output is all there is")
            end
        end)
        Scan.mapRunning = false
        if not ok then log("remote map failed: " .. tostring(err)) end
    end)
end

-- SCAN: callsite reader ------------------------------------------------------------
-- Read-only. For each Cfg.Scan.readTargets module: decompile, print the lines containing its keywords with context.
local function runCallsiteRead()
    if Scan.readRunning then log("callsites: already running") return end
    if not decompile then log("callsites: this executor has no decompile function") return end
    Scan.readRunning = true
    task.spawn(function()
        local ok, err = pcall(function()
            local fileLines = {}
            for _, tgt in ipairs(Cfg.Scan.readTargets) do
                if not Run.alive then return end
                local ctx = tgt.ctx or Cfg.Scan.contextLines
                local block = {}
                local mod = resolve(RS, tgt.path)
                if not mod then
                    block[1] = "== " .. tgt.path .. " == NOT FOUND"
                else
                    local dok, src = pcall(decompile, mod)
                    if dok and type(src) == "string" then
                        local lines = {}
                        for line in string.gmatch(src, "([^\n]*)\n?") do lines[#lines + 1] = line end
                        local keep, any = {}, false
                        for i, line in ipairs(lines) do
                            for _, kw in ipairs(tgt.kw) do
                                if string.find(line, kw, 1, true) then
                                    any = true
                                    for j = math.max(1, i - ctx), math.min(#lines, i + ctx) do keep[j] = true end
                                    break
                                end
                            end
                        end
                        block[1] = "== " .. tgt.path .. " == (" .. #lines .. " lines)"
                        local last = 0
                        for i = 1, #lines do
                            if keep[i] then
                                if last ~= 0 and i > last + 1 then block[#block + 1] = "   --" end
                                block[#block + 1] = string.format("%5d  %s", i, lines[i])
                                last = i
                            end
                        end
                        if not any then block[#block + 1] = "   no line contains: " .. table.concat(tgt.kw, ", ") end
                    else
                        block[1] = "== " .. tgt.path .. " == decompile failed: " .. tostring(src)
                    end
                    if tgt.tree then
                        block[#block + 1] = "   descendants of " .. tgt.path .. ":"
                        local n = 0
                        for _, d in ipairs(mod:GetDescendants()) do
                            n += 1
                            if n > Cfg.Scan.treeMax then block[#block + 1] = "   more than " .. Cfg.Scan.treeMax .. " descendants, list cut" break end
                            block[#block + 1] = "   " .. d.ClassName .. " " .. d:GetFullName()
                        end
                    end
                end
                for i, l in ipairs(block) do
                    fileLines[#fileLines + 1] = l
                    if i <= Cfg.Scan.printLines then log("[callsites] " .. l) end
                end
                task.wait()
            end
            log("callsites done: " .. #Cfg.Scan.readTargets .. " modules read")
            if writefile then
                local wok, werr = pcall(writefile, Cfg.Scan.callsiteFile, table.concat(fileLines, "\n"))
                log(wok and ("callsites written to " .. Cfg.Scan.callsiteFile .. " in the executor workspace folder")
                    or ("callsites writefile failed: " .. tostring(werr)))
            else
                log("callsites: no writefile in this executor, the console output is all there is")
            end
        end)
        Scan.readRunning = false
        if not ok then log("callsites failed: " .. tostring(err)) end
    end)
end

-- SCAN: dialog nodes ----------------------------------------------------------------
-- Read-only. Finds dialog node tables in the GC (they carry nodeIndex and choices) and writes every node that has a
-- choice with a callback: node number, line text, and per choice its index and text.
-- The merchant's sell choices carry run instead of callback (dialog_probe.txt 2026-12-03), so they do not show up here.
local function runDialogDump()
    if Scan.dialogRunning then log("dialog dump: already running") return end
    if not getgc then log("dialog dump: this executor has no getgc") return end
    Scan.dialogRunning = true
    task.spawn(function()
        local ok, err = pcall(function()
            local okg, objs = pcall(getgc, true)
            if not okg or type(objs) ~= "table" then
                log("dialog dump: getgc failed: " .. tostring(objs))
                return
            end
            local lines, nodes = {}, 0
            for _, t in ipairs(objs) do
                if #lines >= Cfg.Scan.dialogMaxLines then break end
                if type(t) == "table" then
                    local idx = rawget(t, "nodeIndex")
                    local choices = rawget(t, "choices")
                    if type(idx) == "number" and type(choices) == "table" then
                        local rows = {}
                        for i, c in pairs(choices) do
                            if type(c) == "table" and rawget(c, "callback") then
                                rows[#rows + 1] = { i = i, c = c }
                            end
                        end
                        if #rows > 0 then
                            nodes += 1
                            table.sort(rows, function(a, b) return tostring(a.i) < tostring(b.i) end)
                            local text = rawget(t, "text")
                            lines[#lines + 1] = string.format("node %s | line %s", tostring(idx),
                                type(text) == "string" and string.sub(text, 1, 80) or typeof(text))
                            for _, r in ipairs(rows) do
                                local ct = rawget(r.c, "text")
                                lines[#lines + 1] = string.format("   choice %s | %s | callback %s | nextlinetrue %s",
                                    tostring(r.i), type(ct) == "string" and string.sub(ct, 1, 60) or typeof(ct),
                                    tostring(rawget(r.c, "callback")), tostring(rawget(r.c, "nextlinetrue")))
                            end
                        end
                    end
                end
            end
            log(string.format("dialog dump: %d nodes with callback choices, %d lines", nodes, #lines))
            for i, l in ipairs(lines) do
                if i <= Cfg.Scan.printLines then log("[dialognodes] " .. l) end
            end
            if writefile then
                local wok, werr = pcall(writefile, Cfg.Scan.dialogFile, table.concat(lines, "\n"))
                log(wok and ("dialog nodes written to " .. Cfg.Scan.dialogFile .. " in the executor workspace folder")
                    or ("dialog nodes writefile failed: " .. tostring(werr)))
            else
                log("dialog dump: no writefile in this executor, the console output is all there is")
            end
        end)
        Scan.dialogRunning = false
        if not ok then log("dialog dump failed: " .. tostring(err)) end
    end)
end

-- SCAN: locate remotes ---------------------------------------------------------------
-- Asks Net for each Cfg.Remotes entry, the way the game does, and reports what comes back and where it lives.
-- Each lookup runs in its own thread so one that never answers cannot stall the rest.
local function runLocateRemotes()
    if not netApi() then log("locate remotes: Net module unavailable") return end
    task.spawn(function()
        local total = #Cfg.Remotes
        local results, done = {}, 0
        for i, rec in ipairs(Cfg.Remotes) do
            task.spawn(function()
                local kind, name = rec[1], rec[2]
                local r, why = netRemote(kind, name)
                if r == nil then
                    results[i] = string.format("%s %s -> FAILED: %s", kind, name, tostring(why))
                elseif typeof(r) == "Instance" then
                    results[i] = string.format("%s %s -> Instance %s (%s)", kind, name, r:GetFullName(), r.ClassName)
                else
                    results[i] = string.format("%s %s -> %s", kind, name, summarize(r))
                end
                done += 1
            end)
        end
        local t0 = os.clock()
        while done < total and os.clock() - t0 < Cfg.Net.waitSecs do task.wait(0.1) end
        local lines, answered = {}, 0
        for i, rec in ipairs(Cfg.Remotes) do
            local line = results[i] or string.format("%s %s -> NO ANSWER within %d s", rec[1], rec[2], Cfg.Net.waitSecs)
            if results[i] then answered += 1 end
            lines[#lines + 1] = line
            log("[remotes] " .. line)
        end
        log(string.format("locate remotes: %d of %d answered through Net", answered, total))
        if writefile then
            local ok, werr = pcall(writefile, Cfg.Scan.locFile, table.concat(lines, "\n"))
            log(ok and ("remote locations written to " .. Cfg.Scan.locFile) or ("remote locations writefile failed: " .. tostring(werr)))
        end
    end)
end

-- SCAN: reel session dump ---------------------------------------------------------
-- Read-only. Armed from the SCAN tab, it fires once at the next live reel, finds the session table and writes
-- its fields. It does not reel, click or call anything.

local function flattenTable(t, prefix, depth, out, seen, maxDepth)
    if seen[t] then return end
    seen[t] = true
    local limit = maxDepth or Cfg.Scan.maxDepth
    local keys = {}
    for k in pairs(t) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    for _, k in ipairs(keys) do
        if #out >= Cfg.Scan.maxEntries then return end
        local v = rawget(t, k)
        local name = prefix .. tostring(k)
        local ok, text = pcall(summarize, v)
        out[#out + 1] = { name = name, text = ok and text or "unreadable" }
        if type(v) == "table" and depth < limit then
            flattenTable(v, name .. ".", depth + 1, out, seen, limit)
        end
    end
end

local function dumpSession(session)
    local out = {}
    flattenTable(session, "", 0, out, {})
    local mt = getmetatable(session)
    if type(mt) == "table" then
        local idx = rawget(mt, "__index")
        if type(idx) == "table" then
            flattenTable(idx, "meta.", 1, out, {})
        end
    end
    return out
end

local function runSessionDump()
    if Scan.dumpRunning then return end
    Scan.dumpRunning = true
    task.spawn(function()
        local ok, err = pcall(function()
            local session, why = findReelSession()
            if not session then
                log("session dump: session NOT found: " .. tostring(why))
                return
            end
            local a = dumpSession(session)
            task.wait(Cfg.Scan.settleSecs)
            local b = dumpSession(session)

            local mapA = {}
            for _, e in ipairs(a) do mapA[e.name] = e.text end

            local lines = { "== dump A (" .. #a .. " entries) ==" }
            for _, e in ipairs(a) do
                lines[#lines + 1] = e.name .. " | " .. e.text
            end
            lines[#lines + 1] = "== changes after " .. Cfg.Scan.settleSecs .. " s =="
            local changed = 0
            for _, e in ipairs(b) do
                local before = mapA[e.name]
                if before ~= e.text then
                    changed += 1
                    lines[#lines + 1] = e.name .. " | " .. tostring(before) .. " -> " .. e.text
                    if changed <= Cfg.Scan.printChanged then
                        log("[sessiondump] changed " .. e.name .. ": " .. tostring(before) .. " -> " .. e.text)
                    end
                end
            end

            log(string.format("session dump: %d entries, %d changed", #a, changed))
            if writefile then
                local wok, werr = pcall(writefile, Cfg.Scan.dumpFile, table.concat(lines, "\n"))
                log(wok and ("session dump written to " .. Cfg.Scan.dumpFile .. " in the executor workspace folder")
                    or ("session dump writefile failed: " .. tostring(werr)))
            else
                log("session dump: no writefile in this executor, only the changed fields above were printed")
            end
        end)
        Scan.dumpRunning = false
        if not ok then log("session dump failed: " .. tostring(err)) end
    end)
end

local function toggleDumpArm()
    if Scan.dumpArmedAt then
        Scan.dumpArmedAt = nil
        log("session dump: disarmed")
        return
    end
    Scan.dumpArmedAt = os.clock()
    log(string.format("session dump: armed, it fires at the next live reel (waits %d s)", Cfg.Scan.dumpWaitSecs))
end

-- server browser ----------------------------------------------------------------------
-- GetServerList takes no arguments, TeleportToServer takes (placeId, jobId): both read from ServerBrowserController, see Cfg.Server.
-- The game starts its browser only in the trade plaza, see Cfg.Server.
local PLAZA_HINT = "the game only starts its server browser when FischUtils.IsTradePlaza() is true "
    .. "(ServerBrowserController line 412), so this is probably not the plaza. Unverified."

-- The list is { [region] = { server, ... } }. Entries are tables that carry a string jobId; a flat list of entries is accepted too.
local function serverEntries(res)
    local list = {}
    if type(res) ~= "table" then return list end
    for _, v in pairs(res) do
        if type(v) == "table" then
            if type(rawget(v, "jobId")) == "string" then
                list[#list + 1] = v
            else
                for _, e in pairs(v) do
                    if type(e) == "table" and type(rawget(e, "jobId")) == "string" then
                        list[#list + 1] = e
                    end
                end
            end
        end
    end
    return list
end

local function runServerList()
    task.spawn(function()
        local ok, res = callRemote("Function", "ServerBrowser/GetServerList")
        if not ok then log("server list: call failed: " .. tostring(res)) return end
        if res == nil then log("server list: returned nil, " .. PLAZA_HINT) return end
        if type(res) ~= "table" then log("server list: returned " .. summarize(res)) return end
        local out = {}
        flattenTable(res, "", 0, out, {}, Cfg.Server.depth)
        log("server list: " .. #out .. " fields returned, " .. #serverEntries(res) .. " entries with a jobId")
        local lines = {}
        for i, e in ipairs(out) do
            lines[#lines + 1] = e.name .. " | " .. e.text
            if i <= Cfg.Server.printRows then log("[serverlist] " .. e.name .. " | " .. e.text) end
        end
        if writefile then
            local wok, werr = pcall(writefile, Cfg.Server.listFile, table.concat(lines, "\n"))
            log(wok and ("server list written to " .. Cfg.Server.listFile) or ("server list writefile failed: " .. tostring(werr)))
        end
    end)
end

-- Same selection as the game's Join Random button (jobId differs from this server, playerCount < maxPlayers),
-- then TeleportToServer(placeId, jobId).
local function hopRandomServer()
    task.spawn(function()
        local ok, res = callRemote("Function", "ServerBrowser/GetServerList")
        if not ok then log("hop: server list call failed: " .. tostring(res)) return end
        if res == nil then log("hop: server list returned nil, " .. PLAZA_HINT) return end
        local cands = {}
        for _, e in ipairs(serverEntries(res)) do
            local pc, mp = rawget(e, "playerCount"), rawget(e, "maxPlayers")
            if rawget(e, "jobId") ~= game.JobId and type(pc) == "number" and pc < (type(mp) == "number" and mp or 0) then
                cands[#cands + 1] = e
            end
        end
        if #cands == 0 then
            log("hop: no other server with room in the list")
            return
        end
        local pick = cands[math.random(#cands)]
        local placeId = rawget(pick, "placeId")
        if type(placeId) ~= "number" then placeId = game.PlaceId end
        local jobId = rawget(pick, "jobId")
        log("hop: joining " .. tostring(placeId) .. " / " .. jobId)
        local jok, a, b = callRemote("Function", "ServerBrowser/TeleportToServer", placeId, jobId)
        if not jok then
            log("hop failed: " .. tostring(a))
        elseif a ~= true then
            log("hop: the server refused: " .. tostring(b))
        end
    end)
end

-- character toggles (all local, no game remote) --------------------------------

local frozenByUs = false
local function applyFreeze()
    local r = root()
    if State.FreezeChar and not Teleporting then
        if r and not r.Anchored then
            r.Anchored = true
            frozenByUs = true
        end
    elseif frozenByUs and not Teleporting then
        if r and r.Parent then r.Anchored = false end
        frozenByUs = false
    end
end

local noclipSaved = {}
local function applyNoClip()
    local c = character()
    if State.NoClip and c then
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") and p.CanCollide then
                noclipSaved[p] = true
                p.CanCollide = false
            end
        end
    elseif next(noclipSaved) ~= nil then
        for p in pairs(noclipSaved) do
            if p.Parent then p.CanCollide = true end
        end
        noclipSaved = {}
    end
end

-- An invisible collidable pad is kept at the water surface under the character.
-- Water is found by a downward ray with IgnoreWater = false: Material.Water hits are the same signal dryGround uses.
-- Speed: WalkSpeed override, restored when switched off.
local speedSaved = nil
local function applySpeed()
    local c = character()
    local hum = c and c:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    if State.Speed then
        if speedSaved == nil then speedSaved = hum.WalkSpeed end
        if hum.WalkSpeed ~= Cfg.Char.speed then hum.WalkSpeed = Cfg.Char.speed end
    elseif speedSaved ~= nil then
        hum.WalkSpeed = speedSaved
        speedSaved = nil
    end
end

-- Fly: velocity from the camera direction and keys, set every frame. Off while typing in a text box or during a teleport.
local function applyFly()
    if not State.Fly or Teleporting then return end
    local r = root()
    local cam = Workspace.CurrentCamera
    local c = character()
    local hum = c and c:FindFirstChildOfClass("Humanoid")
    if not (r and cam and hum) or r.Anchored then return end
    local dir = Vector3.zero
    -- MoveDirection carries the thumbstick, WASD and gamepad alike (the old version read WASD only, so on a phone nothing moved)
    local md = hum.MoveDirection
    if md.Magnitude > 0.05 then
        local rel = cam.CFrame:VectorToObjectSpace(md)
        dir += cam.CFrame.LookVector * (-rel.Z) + cam.CFrame.RightVector * rel.X
    end
    if not UIS:GetFocusedTextBox() then
        if UIS:IsKeyDown(Enum.KeyCode.Space) or hum.Jump then dir += Vector3.new(0, 1, 0) end
        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir -= Vector3.new(0, 1, 0) end
    end
    r.AssemblyLinearVelocity = dir.Magnitude > 0 and dir.Unit * Cfg.Char.flySpeed or Vector3.zero
end

-- Fullbright, No Fog, Walk On Water: local changes, re-applied every frame because the game may reset lighting, undone when switched off.
-- Walk On Water puts an invisible platform at the water surface found by a downward ray (IgnoreWater = false). NOT verified that the
-- ocean in this game is terrain water.
Extra.world = {}
function Extra.applyWorld()
    local W = Extra.world
    if State.Fullbright then
        if not W.light then
            W.light = { Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, GlobalShadows = Lighting.GlobalShadows,
                Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient }
        end
        Lighting.Brightness, Lighting.ClockTime, Lighting.GlobalShadows = 2, 14, false
        Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromRGB(190, 190, 190), Color3.fromRGB(190, 190, 190)
    elseif W.light then
        for k, v in pairs(W.light) do Lighting[k] = v end
        W.light = nil
    end
    if State.NoFog then
        if not W.fog then
            W.fog = { end_ = Lighting.FogEnd, start = Lighting.FogStart, atm = {} }
            for _, a in ipairs(Lighting:GetChildren()) do
                if a:IsA("Atmosphere") then W.fog.atm[a] = { Density = a.Density, Haze = a.Haze } end
            end
        end
        Lighting.FogEnd, Lighting.FogStart = 1e9, 1e9
        for _, a in ipairs(Lighting:GetChildren()) do
            if a:IsA("Atmosphere") then
                if not W.fog.atm[a] then W.fog.atm[a] = { Density = a.Density, Haze = a.Haze } end
                a.Density, a.Haze = 0, 0
            end
        end
    elseif W.fog then
        Lighting.FogEnd, Lighting.FogStart = W.fog.end_, W.fog.start
        for a, v in pairs(W.fog.atm) do
            if a.Parent then a.Density, a.Haze = v.Density, v.Haze end
        end
        W.fog = nil
    end
    local r = root()
    if State.WalkWater and r then
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = { character(), W.platform }
        rp.IgnoreWater = false
        -- from above the character: once you are in the water the surface is over your head, and a ray started at the root never sees it
        local hit = Workspace:Raycast(r.Position + Vector3.new(0, 10, 0), Vector3.new(0, -60, 0), rp)
        if hit and hit.Material == Enum.Material.Water then
            if not W.platform then
                local p = Instance.new("Part")
                p.Name, p.Size, p.Anchored, p.CanCollide, p.Transparency = "WaterWalk", Vector3.new(16, 1, 16), true, true, 1
                p.CanQuery, p.CanTouch = false, false
                W.platform = p
            end
            W.platform.CFrame = CFrame.new(r.Position.X, hit.Position.Y - 0.5, r.Position.Z)
            W.platform.Parent = Workspace
            if r.Position.Y < hit.Position.Y + 2.5 then
                -- already swimming: lift onto the pad
                r.CFrame = r.CFrame + Vector3.new(0, hit.Position.Y + 3 - r.Position.Y, 0)
                r.AssemblyLinearVelocity = Vector3.zero
            end
        elseif W.platform then
            W.platform.Parent = nil
        end
    elseif W.platform then
        W.platform:Destroy()
        W.platform = nil
    end
end

-- Potato mode flags, set with the executor's setfflag. The names and values are written FROM MEMORY and are NOT checked against this
-- client: Roblox ignores flags it does not know or does not allow, and some only take effect at startup. Each flag is set on its own
-- in a pcall and logged, so the log shows what the executor accepted. Old values are read back with getfflag when it exists.
Extra.potatoFlags = {
    { "DFFlagTextureQualityOverrideEnabled", "True" },
    { "DFIntTextureQualityOverride", "0" },
    { "FFlagDisablePostFx", "True" },
    { "FIntDebugForceMSAASamples", "0" },
    { "DFIntDebugFRMQualityLevelOverride", "1" },
    { "FIntRenderShadowIntensity", "0" },
}
function Extra.fflagsSet(on)
    if not setfflag then
        if on and not Extra.noFflag then Extra.noFflag = true log("fps: this executor has no setfflag, potato flags skipped") end
        return
    end
    if on then
        Extra.fflagOld = {}
        local okN = 0
        for _, f in ipairs(Extra.potatoFlags) do
            if getfflag then
                local okG, old = pcall(getfflag, f[1])
                if okG and old ~= nil and old ~= "" then Extra.fflagOld[f[1]] = tostring(old) end
            end
            if pcall(setfflag, f[1], f[2]) then okN += 1 end
        end
        log(string.format("fps: potato flags: setfflag accepted %d of %d (accepted is not the same as in effect; some apply after a rejoin)", okN, #Extra.potatoFlags))
    elseif Extra.fflagOld then
        local restored = 0
        for name, old in pairs(Extra.fflagOld) do
            if pcall(setfflag, name, old) then restored += 1 end
        end
        if not getfflag then log("fps: no getfflag, the potato flags stay until you rejoin") end
        Extra.fflagOld = nil
    end
end

local fpsSaved = nil
-- FPS Booster: everything it changes is written down first and put back when the toggle goes off.
--   lighting: shadows, post effects, atmosphere haze; terrain: decoration, water waves/reflection; render quality level 1;
--   world parts: material -> SmoothPlastic, reflectance 0, decals/textures hidden; particles, trails, beams, smoke, fire, sparkles off.
-- Streamed-in parts are picked up by a sweep every 8 s. Your own character is left alone.
local fpsPartClasses = { Part = true, MeshPart = true, UnionOperation = true, WedgePart = true, CornerWedgePart = true, TrussPart = true }
local fpsOffClasses = { ParticleEmitter = true, Trail = true, Beam = true, Smoke = true, Fire = true, Sparkles = true }
local function fpsSet(inst, prop, value)
    local ok, old = pcall(function() return inst[prop] end)
    if not ok or old == value then return end
    if pcall(function() inst[prop] = value end) then
        fpsSaved.records[#fpsSaved.records + 1] = { inst, prop, old }
    end
end
local function fpsSweep()
    if fpsSaved.sweeping then return end
    fpsSaved.sweeping = true
    task.spawn(function()
        local char = LocalPlayer.Character
        local n = 0
        for _, d in ipairs(Workspace:GetDescendants()) do
            if not (State.FPSBoost and fpsSaved) then return end
            if not fpsSaved.seen[d] and not (char and d:IsDescendantOf(char)) then
                fpsSaved.seen[d] = true
                local cls = d.ClassName
                if fpsPartClasses[cls] then
                    fpsSet(d, "Material", Enum.Material.SmoothPlastic)
                    fpsSet(d, "Reflectance", 0)
                    fpsSet(d, "CastShadow", false)
                elseif fpsOffClasses[cls] then
                    fpsSet(d, "Enabled", false)
                elseif cls == "Decal" or cls == "Texture" then
                    fpsSet(d, "Transparency", 1)
                end
            end
            n += 1
            if n % 1500 == 0 then task.wait() end
        end
        if fpsSaved then fpsSaved.sweeping = false fpsSaved.lastSweep = os.clock() end
    end)
end
local function applyFps()
    if State.FPSBoost and not fpsSaved then
        fpsSaved = { records = {}, seen = setmetatable({}, { __mode = "k" }), lastSweep = os.clock(), sweeping = false }
        fpsSet(Lighting, "GlobalShadows", false)
        pcall(Extra.fflagsSet, true)
        for _, e in ipairs(Lighting:GetChildren()) do
            if e:IsA("PostEffect") then fpsSet(e, "Enabled", false) end
            if e:IsA("Atmosphere") then fpsSet(e, "Density", 0) fpsSet(e, "Haze", 0) end
        end
        local terrain = Workspace:FindFirstChildOfClass("Terrain")
        if terrain then
            fpsSet(terrain, "Decoration", false)
            fpsSet(terrain, "WaterWaveSize", 0)
            fpsSet(terrain, "WaterWaveSpeed", 0)
            fpsSet(terrain, "WaterReflectance", 0)
        end
        pcall(function()
            local rendering = settings().Rendering
            fpsSaved.quality = rendering.QualityLevel
            rendering.QualityLevel = Enum.QualityLevel.Level01
        end)
        fpsSweep()
    elseif State.FPSBoost and fpsSaved then
        if not fpsSaved.sweeping and os.clock() - fpsSaved.lastSweep > 8 then fpsSweep() end
    elseif not State.FPSBoost and fpsSaved then
        local saved = fpsSaved
        fpsSaved = nil
        pcall(Extra.fflagsSet, false)
        for _, rec in ipairs(saved.records) do
            if rec[1].Parent or rec[1] == Lighting then pcall(function() rec[1][rec[2]] = rec[3] end) end
        end
        if saved.quality ~= nil then
            pcall(function() settings().Rendering.QualityLevel = saved.quality end)
        end
    end
end

-- teleports ---------------------------------------------------------------------

local function teleportTo(pos)
    local r = root()
    if not r then return end
    r.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
end

local function loadIslands()
    if not (isfile and readfile) then return end
    local ok, data = pcall(function()
        if isfile(Cfg.IslandFile) then return HttpService:JSONDecode(readfile(Cfg.IslandFile)) end
        return nil
    end)
    if ok and type(data) == "table" then
        IslandSaves = data
        log("loaded saved island spots from " .. Cfg.IslandFile)
    end
end

local function persistIslands()
    if not writefile then warnOnce("persist", "no writefile in this executor, island spots last this session only") return end
    pcall(writefile, Cfg.IslandFile, HttpService:JSONEncode(IslandSaves))
end

local function recordIsland(isl)
    local r = root()
    if not r then return end
    local p = r.Position
    IslandSaves[isl.name] = { p.X, p.Y, p.Z }
    persistIslands()
    log(string.format("saved %s at Vector3.new(%.1f, %.1f, %.1f)", isl.name, p.X, p.Y, p.Z))
end

-- Downward ray that skips the character and anything that cannot be stood on:
-- non-collidable parts and everything under Workspace.zones / Workspace.active (zone volumes, markers).
local function groundRay(x, topY, z, lowY, highY)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.IgnoreWater = false
    local skip = {}
    local c = character()
    if c then skip[#skip + 1] = c end
    params.FilterDescendantsInstances = skip
    local zonesF = Workspace:FindFirstChild("zones")
    local activeF = Workspace:FindFirstChild("active")
    local origin = Vector3.new(x, topY, z)
    local dir = Vector3.new(0, -Cfg.Teleport.rayLength, 0)
    -- With a height window (lowY, highY) the surface inside the window wins: the highest standable hit between the two heights, so a
    -- roof or overhang above the place is skipped and so is ground far below it. Without the window the first standable hit wins.
    local first, inWindow = nil, nil
    for _ = 1, 12 do
        local hit = Workspace:Raycast(origin, dir, params)
        if not hit then break end
        local inst = hit.Instance
        local ignorable = (not inst.CanCollide)
            or (zonesF ~= nil and inst:IsDescendantOf(zonesF))
            or (activeF ~= nil and inst:IsDescendantOf(activeF))
        if not ignorable then
            if not lowY then return hit end
            first = first or hit
            local y = hit.Position.Y
            if not inWindow and y >= lowY and y <= highY then inWindow = hit end
            if inWindow or y < lowY or inst:IsA("Terrain") then break end
        end
        skip[#skip + 1] = inst
        params.FilterDescendantsInstances = skip
    end
    return inWindow or first
end

local function waitForGround(x, topY, z, timeoutSecs, lowY, highY)
    local t0, lastStream = os.clock(), -10
    while os.clock() - t0 < timeoutSecs do
        local hit = groundRay(x, topY, z, lowY, highY)
        if hit then return hit end
        -- ask the engine to load the map around the destination again every couple of seconds: a far island does not stream in
        -- by itself quickly enough, which is when the teleport used to give up and send you back
        if os.clock() - lastStream > 1 then
            lastStream = os.clock()
            pcall(function() LocalPlayer:RequestStreamAroundAsync(Vector3.new(x, topY - 40, z), 2) end)
        end
        task.wait(0.05)
    end
    return nil
end

-- After a landing the server can pull the character back (it answers a big jump with its own position). Hold the landing point for a
-- moment: if the character is more than 25 studs away it is put back, up to the time given.
Extra.holdAt = function(r, pos, secs)
    local t0 = os.clock()
    while os.clock() - t0 < secs do
        if not r.Parent then return end
        if (r.Position - pos).Magnitude > 25 then
            r.AssemblyLinearVelocity = Vector3.zero
            r.CFrame = CFrame.new(pos)
            log("teleport: pulled back by the server, put you at the destination again")
        end
        task.wait(0.1)
    end
    local c = character()
    local hum = c and c:FindFirstChildOfClass("Humanoid")
    if r.Parent then
        log(string.format("teleport check: at Vector3.new(%.0f, %.0f, %.0f), %.0f studs from the target, floor %s", r.Position.X, r.Position.Y,
            r.Position.Z, (r.Position - pos).Magnitude, hum and hum.FloorMaterial.Name or "?"))
    end
end

-- Returns the given hit when it is not water, else the first non-water ground hit on expanding rings
-- around (x, z). nil when nothing dry turns up within Cfg.Teleport.waterSearchMax.
local function dryGround(x, topY, z, hit)
    if hit.Material ~= Enum.Material.Water then return hit end
    local step, maxR = Cfg.Teleport.waterSearchStep, Cfg.Teleport.waterSearchMax
    local r = step
    while r <= maxR do
        local n = math.max(8, math.floor(r / 10))
        for i = 0, n - 1 do
            local a = (i / n) * math.pi * 2
            local h = groundRay(x + math.cos(a) * r, topY, z + math.sin(a) * r)
            if h and h.Material ~= Enum.Material.Water then return h end
        end
        r += step
    end
    return nil
end

-- target, mode, source. Saved spot first, then a live part under Workspace.world, then the OceanPOI marker.
local function islandTarget(isl)
    local s = IslandSaves[isl.name]
    if type(s) == "table" and type(s[1]) == "number" and type(s[2]) == "number" and type(s[3]) == "number" then
        return Vector3.new(s[1], s[2], s[3]), "exact", "saved spot"
    end
    local world = Workspace:FindFirstChild("world")
    if world then
        for _, path in ipairs(isl.paths) do
            local node = resolve(world, path)
            if node then
                local part = node:IsA("BasePart") and node or node:FindFirstChildWhichIsA("BasePart", true)
                if part then return part.Position, "exact", "world." .. path end
            end
        end
    end
    if isl.spot then
        return isl.spot, "exact", "known shop spot"
    end
    if isl.marker then
        return isl.marker, "marker", "OceanPOI marker"
    end
    return nil
end

local function islandTeleport(isl)
    if Teleporting then log("a teleport is already running, wait for it to finish") return end
    local r = root()
    if not r then return end
    local target, mode, source = islandTarget(isl)
    if not target then
        log(isl.name .. ": no saved spot, no live spawn part and no marker. Stand there and right-click its button to save it.")
        return
    end
    Teleporting = true
    task.spawn(function()
        local origin = r.CFrame
        local finalPos = nil
        pcall(function() LocalPlayer:RequestStreamAroundAsync(target, 3) end)
        local ok, err = pcall(function()
            r.AssemblyLinearVelocity = Vector3.zero
            if mode == "exact" then
                local start = target + Vector3.new(0, 4, 0)
                r.CFrame = CFrame.new(start)
                r.Anchored = true
                local hit = waitForGround(start.X, start.Y + 40, start.Z, Cfg.Teleport.groundWaitSecs)
                finalPos = hit and (hit.Position + Vector3.new(0, 4, 0)) or start
                log(string.format("teleported to %s via %s at Vector3.new(%.1f, %.1f, %.1f), ground %s",
                    isl.name, source, target.X, target.Y, target.Z, hit and "confirmed" or "NOT confirmed"))
            else
                local topY = target.Y + Cfg.Teleport.markerLift
                r.CFrame = CFrame.new(target.X, topY, target.Z)
                r.Anchored = true
                local hit = waitForGround(target.X, topY, target.Z, Cfg.Teleport.groundWaitSecs)
                if hit then
                    task.wait(Cfg.Teleport.settleSecs)
                    hit = groundRay(target.X, topY, target.Z) or hit
                    local dry = dryGround(target.X, topY, target.Z, hit)
                    local use = dry or hit
                    local land = use.Position + Vector3.new(0, 4, 0)
                    r.CFrame = CFrame.new(land)
                    finalPos = land
                    if dry and dry ~= hit then
                        log(string.format("teleported to %s via %s, marker was water, moved %.0f studs to dry ground at Vector3.new(%.1f, %.1f, %.1f) on %s",
                            isl.name, source, (Vector3.new(land.X, 0, land.Z) - Vector3.new(target.X, 0, target.Z)).Magnitude,
                            land.X, land.Y, land.Z, use.Material.Name))
                    elseif dry then
                        log(string.format("teleported to %s via %s, landed at Vector3.new(%.1f, %.1f, %.1f) on %s",
                            isl.name, source, land.X, land.Y, land.Z, use.Material.Name))
                    else
                        log(string.format("teleported to %s via %s, NO dry ground within %d studs, landed on %s at Vector3.new(%.1f, %.1f, %.1f). Right-click the button at a good spot to save it.",
                            isl.name, source, Cfg.Teleport.waterSearchMax, use.Material.Name, land.X, land.Y, land.Z))
                    end
                else
                    r.CFrame = origin
                    log(string.format("%s: no ground streamed in within %ds at X %.1f Z %.1f, returned you to where you started",
                        isl.name, Cfg.Teleport.groundWaitSecs, target.X, target.Z))
                end
            end
            r.AssemblyLinearVelocity = Vector3.zero
        end)
        if r.Parent then r.Anchored = false end
        if ok and finalPos then pcall(Extra.holdAt, r, finalPos, 0.8) end
        Teleporting = false
        if not ok then log("teleport failed: " .. tostring(err)) end
    end)
end

-- Fishing zones. The game only keeps the parts near you loaded, so every zone part seen is remembered (and saved to
-- Cfg.Zones.file) and the list shows all remembered zones, not only the ones loaded right now. A remembered zone far away is
-- loaded again with RequestStreamAroundAsync when you jump to it.
local ZoneCache = {}   -- name -> { { x, y, z, sizeY }, ... }
local zoneListHook = nil   -- set by the UI: rebuilds the zone buttons when the auto-collect loop finds new zone spots
local zoneCacheDirty = false

local function saveZoneCache()
    if not writefile then return end
    local data = {}
    for name, list in pairs(ZoneCache) do
        local rows = {}
        for _, e in ipairs(list) do rows[#rows + 1] = { e.x, e.y, e.z, e.sy } end
        data[name] = rows
    end
    pcall(writefile, Cfg.Zones.file, HttpService:JSONEncode(data))
    zoneCacheDirty = false
end

local function loadZoneCache()
    if not (isfile and readfile) then return end
    local ok, data = pcall(function()
        if isfile(Cfg.Zones.file) then return HttpService:JSONDecode(readfile(Cfg.Zones.file)) end
        return nil
    end)
    if not (ok and type(data) == "table") then return end
    local n = 0
    for name, rows in pairs(data) do
        if type(name) == "string" and type(rows) == "table" then
            local list = {}
            for _, e in ipairs(rows) do
                if type(e) == "table" and type(e[1]) == "number" and type(e[2]) == "number" and type(e[3]) == "number" then
                    list[#list + 1] = { x = e[1], y = e[2], z = e[3], sy = type(e[4]) == "number" and e[4] or 0 }
                    n += 1
                end
            end
            if #list > 0 then ZoneCache[name] = list end
        end
    end
    log("loaded " .. n .. " remembered fishing zone spots from " .. Cfg.Zones.file)
end

-- Adds the zone parts that are loaded now to the cache, then returns every remembered zone as byName[name] = { parts = {...} } and
-- the sorted names. A remembered part is a table with Position, Size and Parent = true, which is all the teleports read.
local function collectZones()
    local folder = resolve(Workspace, Cfg.Zones.path)
    if folder then
        for _, p in ipairs(folder:GetChildren()) do
            if p:IsA("BasePart") then
                local list = ZoneCache[p.Name]
                if not list then
                    list = {}
                    ZoneCache[p.Name] = list
                end
                local pos, known = p.Position, false
                for _, e in ipairs(list) do
                    if math.abs(e.x - pos.X) < 1 and math.abs(e.y - pos.Y) < 1 and math.abs(e.z - pos.Z) < 1 then known = true break end
                end
                if not known then
                    list[#list + 1] = { x = pos.X, y = pos.Y, z = pos.Z, sy = p.Size.Y }
                    zoneCacheDirty = true
                end
            end
        end
    end
    if zoneCacheDirty then saveZoneCache() end
    if next(ZoneCache) == nil then return nil end
    local byName, names = {}, {}
    for name, list in pairs(ZoneCache) do
        local parts = {}
        for _, e in ipairs(list) do
            parts[#parts + 1] = { Position = Vector3.new(e.x, e.y, e.z), Size = Vector3.new(0, e.sy, 0), Parent = true }
        end
        byName[name] = { parts = parts }
        names[#names + 1] = name
    end
    table.sort(names)
    return byName, names
end
loadZoneCache()
do
-- Zones already seen in earlier scans, so the list is not empty on a fresh run. New ones are still added automatically.
local ZoneSeed = {
    ["Ancient Isle Ocean"] = { {5927.3, 98.4, 311.1, 56.7}, {5833.3, 99.1, 401.4, 55.7}, {5983.1, 98.6, 1007.9, 56.7} },
    ["Ancient Isle Pond"] = { {6013.7, 184.3, 328.3, 12.7}, {6014.1, 184.6, 338.6, 12.7} },
    ["Ancient Isle Waterfall"] = { {5938.3, 216.2, 515.6, 29.8}, {6043.2, 385.4, 634.2, 16.6} },
    ["Deep Ocean"] = { {5617.1, 26.4, 552.7, 200.7}, {5617.1, 26.4, -1495.3, 200.7}, {5617.1, 26.4, 2600.7, 200.7}, {-952.4, 26.4, 617.4, 0}, {-855.8, 37.4, 1278.4, 0} },
    ["Lava"] = { {-1966.2, 157.2, 274.8, 0} },
    ["Ocean"] = { {3569.1, 26.4, 842.7, 200.7}, {3295.9, 26.4, 44.5, 200.7}, {4392.9, 26.4, -179.9, 200.7}, {4068.9, 119.5, 8.8, 14.6}, {3370.2, 26.4, -241.8, 200.7}, {3752.1, 26.4, -1495.3, 200.7}, {5617.1, 26.4, 2600.7, 200.7}, {3844.6, 26.4, 2600.7, 200.7}, {-526.9, 26.2, 552.7, 0}, {-715, 55.9, -460, 0}, {-500, 53.9, -460, 0}, {-619.5, 56.9, -158.5, 0}, {-2574.9, 26.4, 552.7, 0} },
    ["Roslit Bay"] = { {-1505.3, 115.6, 443.9, 0}, {-1555.6, 99.9, 512.1, 0}, {-1469.1, 100.1, 525.3, 0}, {-1493.5, 100.1, 593.7, 0}, {-1521.1, 100.1, 518, 0}, {-1645.7, 110.6, 504.4, 0}, {-1716.8, 139.9, 385.4, 0}, {-1716.2, 140.3, 385.9, 0} },
    ["Roslit Bay Alien"] = { {-1464.6, 100.1, 242.9, 0}, {-1630.9, 113.6, 437.5, 0} },
    ["Roslit Bay Clam"] = { {-1917.8, 99, 707.8, 0}, {-1999.3, 87.5, 440.7, 0}, {-1993.8, 96.5, 586.8, 0} },
    ["Roslit Bay Ocean"] = { {-1825.4, 61.4, 946.6, 0}, {-1752.1, 56.4, 390.1, 0} },
    ["Roslit Pond"] = { {-1785.7, 134.5, 612.6, 0}, {-1761.4, 134.5, 596.4, 0}, {-1807.6, 135.8, 597, 0} },
    ["Roslit Pond Seaweed"] = { {-1800.7, 134.7, 621.3, 0} },
    ["Sei Whale Pool"] = { {4894, 56.5, 1856.3, 142}, {4914.7, 56.5, 1913.2, 142}, {4926.3, 56.5, 1944.9, 142}, {4937.9, 56.5, 1976.7, 142}, {4963, 56.5, 2045.8, 142}, {5037.8, 56.5, 2251.4, 142}, {5045.9, 56.5, 2273.7, 142} },
}
local function seedZoneCache()
    local added = 0
    for name, rows in pairs(ZoneSeed) do
        local list = ZoneCache[name]
        if not list then list = {} ZoneCache[name] = list end
        for _, r in ipairs(rows) do
            local known = false
            for _, e in ipairs(list) do
                if math.abs(e.x - r[1]) < 3 and math.abs(e.y - r[2]) < 3 and math.abs(e.z - r[3]) < 3 then known = true break end
            end
            if not known then list[#list + 1] = { x = r[1], y = r[2], z = r[3], sy = r[4] } added += 1 end
        end
    end
    if added > 0 then zoneCacheDirty = true log("added " .. added .. " built-in fishing zone spots") end
end
seedZoneCache()
end

-- Boats the player owns, sorted. Returns the list, or nil and a reason.
local function ownedBoats()
    local mod = resolve(RS, "shared.modules.vessels")
    if not (mod and mod:IsA("ModuleScript")) then return nil, "ReplicatedStorage.shared.modules.vessels not found" end
    local ok, v = pcall(require, mod)
    if not ok or type(v) ~= "table" then return nil, "vessels require failed: " .. tostring(v) end
    local names = {}
    for name, def in pairs(v.library or {}) do
        if typeof(def) == "table" then
            local okh, has = pcall(function() return v:Has(LocalPlayer, name) end)
            if okh and has then names[#names + 1] = tostring(name) end
        end
    end
    table.sort(names)
    return names
end

-- The seat the character is in, when it is the boat's driver seat.
local function driverSeat(hum)
    local seat = hum and hum.SeatPart
    if seat and seat.Name == Cfg.Boat.seatName then return seat end
    return nil
end

-- First water hit on expanding rings around (x, z), or nil. The mirror of dryGround.
local function nearestWaterHit(x, topY, z)
    local step, maxR = Cfg.Zones.waterSearchStep, Cfg.Zones.waterSearchMax
    local r = step
    while r <= maxR do
        local n = math.max(8, math.floor(r / 10))
        for i = 0, n - 1 do
            local a = (i / n) * math.pi * 2
            local h = groundRay(x + math.cos(a) * r, topY, z + math.sin(a) * r)
            if h and h.Material == Enum.Material.Water then return h end
        end
        r += step
    end
    return nil
end

-- Nearest loaded boat dock part under Workspace.world.boatspawns, or nil (StreamingEnabled: only nearby docks exist).
local function nearestBoatDock(pos)
    local world = Workspace:FindFirstChild("world")
    local folder = world and world:FindFirstChild("boatspawns")
    if not folder then return nil end
    local best, bd = nil, math.huge
    for _, d in ipairs(folder:GetDescendants()) do
        if d:IsA("BasePart") then
            local dist = (d.Position - pos).Magnitude
            if dist < bd then best, bd = d, dist end
        end
    end
    return best, bd
end

local boatZoneTeleport
do
-- True when a boat of the given radius fits at pos: no solid part (wall, cliff, rock, dock) within radius in 8 directions at deck height,
-- and open water under the ring around it. skip = instances to ignore (the character and the boat itself).
local function boatClear(pos, radius, topY, skip)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.IgnoreWater = true
    params.FilterDescendantsInstances = skip
    local zonesF = Workspace:FindFirstChild("zones")
    local activeF = Workspace:FindFirstChild("active")
    for i = 0, 7 do
        local a = (i / 8) * math.pi * 2
        local d = Vector3.new(math.cos(a), 0, math.sin(a))
        local origin = pos + Vector3.new(0, 7, 0)
        local h = Workspace:Raycast(origin, d * radius, params)
        if h and h.Instance.CanCollide and not (zonesF and h.Instance:IsDescendantOf(zonesF))
            and not (activeF and h.Instance:IsDescendantOf(activeF)) then
            return false
        end
        local rp = pos + d * radius * 0.9
        local g = groundRay(rp.X, topY, rp.Z)
        if not (g and g.Material == Enum.Material.Water) then return false end
    end
    return true
end

-- Water spot near startHit where the boat fits: tries the spot itself, then expanding rings. Returns a hit-like { Position }, or nil.
local function findBoatSpot(startHit, topY, model, seat)
    local ext = model:GetExtentsSize()
    local radius = math.max(ext.X, ext.Z) / 2 + Cfg.Boat.clearPad
    local skip = { model }
    local c = character()
    if c then skip[#skip + 1] = c end
    local sp = startHit.Position
    if boatClear(sp, radius, topY, skip) then return startHit, 0, radius end
    local step, maxR, tried = Cfg.Boat.clearStep, Cfg.Boat.clearSearchMax, 0
    local r = step
    while r <= maxR do
        local n = math.max(8, math.floor(r / 8))
        for i = 0, n - 1 do
            local a = (i / n) * math.pi * 2
            local x, z = sp.X + math.cos(a) * r, sp.Z + math.sin(a) * r
            local g = groundRay(x, topY, z)
            if g and g.Material == Enum.Material.Water and boatClear(g.Position, radius, topY, skip) then
                return g, r, radius
            end
            tried += 1
            if tried % 25 == 0 then task.wait() end
        end
        r += step
    end
    return nil, 0, radius
end

-- Zone teleport by boat: load the destination and check it is water. If you are already in your boat's driver seat the boat is
-- just moved. Otherwise you are taken to the nearest boat dock first and the boat is spawned there the way the game does it:
-- calling Boats/Spawn away from a dock is what put the "Spawn Boat Anywhere" Robux prompt on screen (the call answers false and the
-- game offers the pass, screenshot 2026-12-04). Then the script sits you in the driver seat if Spawn did not, and moves the boat.
boatZoneTeleport = function(zoneName, target, part)
    Teleporting = true
    task.spawn(function()
        local ok, err = pcall(function()
            local topY = target.Y + part.Size.Y / 2 + Cfg.Zones.rayLift
            pcall(function() LocalPlayer:RequestStreamAroundAsync(Vector3.new(target.X, target.Y, target.Z), 6) end)
            local hit = waitForGround(target.X, topY, target.Z, Cfg.Teleport.groundWaitSecs)
            if not hit then
                log(string.format("zone boat %s: nothing streamed in at X %.1f Z %.1f, nothing moved", zoneName, target.X, target.Z))
                return
            end
            if hit.Material ~= Enum.Material.Water then
                local wh = nearestWaterHit(target.X, topY, target.Z)
                if not wh then
                    log("zone boat " .. zoneName .. ": the zone centre is " .. hit.Material.Name .. " and no water within "
                        .. Cfg.Zones.waterSearchMax .. " studs, nothing moved. Use the dry teleport for this zone.")
                    return
                end
                local dx, dz = wh.Position.X - target.X, wh.Position.Z - target.Z
                log(string.format("zone boat %s: the zone centre is %s, using the nearest water %.0f studs away", zoneName,
                    hit.Material.Name, math.sqrt(dx * dx + dz * dz)))
                hit = wh
            end
            local hum = character() and character():FindFirstChildOfClass("Humanoid")
            local seat = driverSeat(hum)
            if seat then
                log("zone boat: already in your boat, moving it, no spawn needed")
            else
                local names, why = ownedBoats()
                if not names then log("zone boat: " .. tostring(why)) return end
                local boatName = Cfg.Boat.name ~= "" and Cfg.Boat.name or names[1]
                if not boatName then log("zone boat: you own no boat (the game's boat list for you is empty)") return end

                local r = root()
                local dockPart, dockDist = nearestBoatDock(r and r.Position or target)
                if dockPart and r and dockDist > Cfg.Boat.dockNearStuds then
                    log(string.format("zone boat: going to the nearest boat dock (%s, %.0f studs) to spawn %s there", dockPart:GetFullName(), dockDist, boatName))
                    r.AssemblyLinearVelocity = Vector3.zero
                    r.CFrame = CFrame.new(dockPart.Position + Vector3.new(0, 5, 0))
                    task.wait(Cfg.Money.arriveSettleSecs)
                elseif not dockPart then
                    log("zone boat: no boat dock is loaded near you, spawning where you stand (the game may refuse and show its Robux prompt)")
                end

                local dock = LocalPlayer:GetAttribute("LastDock")
                if dock ~= nil and dock ~= "None" then
                    callRemote("Event", "Boats/Close")
                    local t0 = os.clock()
                    while LocalPlayer:GetAttribute("LastDock") ~= "None" and os.clock() - t0 < Cfg.Boat.spawnWaitSecs do task.wait(0.1) end
                end
                local sok, sres = callRemote("Function", "Boats/Spawn", boatName)
                log("zone boat: Boats/Spawn(" .. boatName .. ") -> ok " .. tostring(sok) .. ", " .. tostring(sres))
                if not sok then return end

                hum = character() and character():FindFirstChildOfClass("Humanoid")
                local t1 = os.clock()
                while os.clock() - t1 < Cfg.Boat.sitWaitSecs do
                    seat = driverSeat(hum)
                    if seat then break end
                    task.wait(0.2)
                end
                if not seat then
                    local r2 = root()
                    if r2 and hum then
                        for _, p in ipairs(Workspace:GetPartBoundsInRadius(r2.Position, 150)) do
                            if p.Name == Cfg.Boat.seatName and p:IsA("Seat") then
                                pcall(function() p:Sit(hum) end)
                                task.wait(0.5)
                                seat = driverSeat(hum)
                                if seat then break end
                            end
                        end
                    end
                end
                if not seat then
                    log("zone boat: could not get into the driver seat (a part named " .. Cfg.Boat.seatName .. " within 150 studs), nothing moved")
                    return
                end
            end
            local model = seat:FindFirstAncestorOfClass("Model")
            if not model then log("zone boat: the seat is not inside a model, nothing moved") return end
            local topY2 = target.Y + part.Size.Y / 2 + Cfg.Zones.rayLift
            local spot, moved, radius = findBoatSpot(hit, topY2, model, seat)
            if spot then
                if moved > 0 then log(string.format("zone boat %s: moved %.0f studs to open water the boat fits in (clear radius %.0f)", zoneName, moved, radius)) end
                hit = spot
            else
                log(string.format("zone boat %s: no spot with %.0f studs of clear water within %d studs, using the zone spot anyway", zoneName, radius, Cfg.Boat.clearSearchMax))
            end
            local pivot = model:GetPivot()
            model:PivotTo(CFrame.new(hit.Position.X, hit.Position.Y + 3, hit.Position.Z) * (pivot - pivot.Position))
            seat.AssemblyLinearVelocity = Vector3.zero
            log(string.format("zone boat %s: moved %s to Vector3.new(%.1f, %.1f, %.1f)", zoneName, model.Name, hit.Position.X,
                hit.Position.Y + 3, hit.Position.Z))
        end)
        Teleporting = false
        if not ok then log("zone boat failed: " .. tostring(err)) end
    end)
end

end -- do (boat helpers)

do
-- Scan Islands: asks the game to stream in the map around every island (centre plus a ring of 8 spots) and adds the fishing zone parts
-- that show up to the remembered list. Nobody moves: RequestStreamAroundAsync only loads the area, it does not teleport you.
local islandScanRunning = false
function Extra.scanIslands()
    if islandScanRunning then log("scan islands: already running") return end
    islandScanRunning = true
    task.spawn(function()
        local ok, err = pcall(function()
            local function counts()
                local names, spots = 0, 0
                for _, list in pairs(ZoneCache) do names += 1 spots += #list end
                return names, spots
            end
            local n0, s0 = counts()
            local total, done = 0, 0
            for _, isl in ipairs(Cfg.Islands) do if islandTarget(isl) then total += 1 end end
            log("scan islands: " .. total .. " islands, " .. n0 .. " zone names / " .. s0 .. " spots known so far")
            local ring = Cfg.Zones.scanRing
            for _, isl in ipairs(Cfg.Islands) do
                local target = islandTarget(isl)
                if target then
                    done += 1
                    local spots = { Vector3.new(target.X, target.Y, target.Z) }
                    for i = 0, 7 do
                        local a = (i / 8) * math.pi * 2
                        spots[#spots + 1] = Vector3.new(target.X + math.cos(a) * ring, target.Y, target.Z + math.sin(a) * ring)
                    end
                    for _, sp in ipairs(spots) do
                        pcall(function() LocalPlayer:RequestStreamAroundAsync(sp, Cfg.Zones.scanTimeout) end)
                        task.wait(Cfg.Zones.scanSettleSecs)
                        collectZones()
                    end
                    local n1, s1 = counts()
                    log(string.format("scan islands: %d/%d %s done, %d zone names / %d spots", done, total, isl.name, n1, s1))
                    if zoneListHook then pcall(zoneListHook) end
                end
            end
            local n2, s2 = counts()
            log(string.format("scan islands finished: %d new zone names, %d new spots, %d names / %d spots total", n2 - n0, s2 - s0, n2, s2))
        end)
        islandScanRunning = false
        if not ok then log("scan islands failed: " .. tostring(err)) end
    end)
end

-- Scan Islands (tour): teleports to each island with the normal island teleport, waits there so the game loads the area, adds the
-- zone parts that appeared, and at the end puts you back where you started. Teleporting in person is what loads far zones.
function Extra.scanIslandsTour()
    if islandScanRunning then log("scan islands: already running") return end
    if Teleporting then log("a teleport is already running, wait for it to finish") return end
    local r0 = root()
    if not r0 then return end
    islandScanRunning = true
    task.spawn(function()
        local home = r0.CFrame
        local ok, err = pcall(function()
            local total, done = 0, 0
            for _, isl in ipairs(Cfg.Islands) do if islandTarget(isl) then total += 1 end end
            local n0 = 0
            for _ in pairs(ZoneCache) do n0 += 1 end
            log("scan tour: visiting " .. total .. " islands, you will be put back where you are now at the end")
            for _, isl in ipairs(Cfg.Islands) do
                if islandTarget(isl) then
                    done += 1
                    islandTeleport(isl)
                    local t0 = os.clock()
                    while Teleporting and os.clock() - t0 < 30 do task.wait(0.2) end
                    task.wait(Cfg.Zones.tourDwellSecs)
                    collectZones()
                    if zoneListHook then pcall(zoneListHook) end
                    log(string.format("scan tour: %d/%d %s done", done, total, isl.name))
                end
            end
            local n1, s1 = 0, 0
            for _, list in pairs(ZoneCache) do n1 += 1 s1 += #list end
            local r = root()
            if r then r.AssemblyLinearVelocity = Vector3.zero r.CFrame = home end
            log(string.format("scan tour finished, back at your start: %d new zone names, %d names / %d spots total", n1 - n0, n1, s1))
        end)
        islandScanRunning = false
        if not ok then log("scan tour failed: " .. tostring(err)) end
    end)
end

end -- do (island scans)

local function zoneTeleport(zoneName)
    if Teleporting then log("a teleport is already running, wait for it to finish") return end
    local r = root()
    if not r then return end
    local byName = collectZones()
    local rec = byName and byName[zoneName]
    if not rec then
        log("zone " .. zoneName .. " is not loaded right now, move closer and press Refresh Zones")
        return
    end
    local part, bestD = nil, math.huge
    for _, p in ipairs(rec.parts) do
        if p.Parent then
            local d = (p.Position - r.Position).Magnitude
            if d < bestD then part, bestD = p, d end
        end
    end
    if not part then return end
    local target = part.Position
    if State.ZoneBoat then
        boatZoneTeleport(zoneName, target, part)
        return
    end
    Teleporting = true
    task.spawn(function()
        local origin = r.CFrame
        local finalPos = nil
        local ok, err = pcall(function()
            r.AssemblyLinearVelocity = Vector3.zero
            local topY = target.Y + part.Size.Y / 2 + Cfg.Zones.rayLift
            pcall(function() LocalPlayer:RequestStreamAroundAsync(Vector3.new(target.X, target.Y, target.Z), 6) end)
            r.CFrame = CFrame.new(target.X, topY, target.Z)
            r.Anchored = true
            -- land inside the zone volume: a fishing zone only counts when you stand in it (above it or under it you are outside)
            local hit = waitForGround(target.X, topY, target.Z, Cfg.Teleport.groundWaitSecs,
                target.Y - part.Size.Y / 2 - 20, target.Y + part.Size.Y / 2 + 20)
            if hit then
                local use, note = hit, ""
                if hit.Material == Enum.Material.Water then
                    local dry = dryGround(target.X, topY, target.Z, hit)
                    if dry then
                        use = dry
                        local dx, dz = dry.Position.X - target.X, dry.Position.Z - target.Z
                        note = string.format(", the zone is water so you were moved %.0f studs to the nearest dry ground", math.sqrt(dx * dx + dz * dz))
                    else
                        note = string.format(", no dry ground within %d studs, so you are in the water", Cfg.Teleport.waterSearchMax)
                    end
                end
                local land = use.Position + Vector3.new(0, 3, 0)
                r.CFrame = CFrame.new(land)
                finalPos = land
                log(string.format("zone %s: landed at Vector3.new(%.1f, %.1f, %.1f) on %s%s", zoneName, land.X, land.Y, land.Z,
                    use.Material.Name, note))
            else
                r.CFrame = origin
                log(string.format("zone %s: no ground streamed in within %d s at X %.1f Z %.1f, returned you to where you started",
                    zoneName, Cfg.Teleport.groundWaitSecs, target.X, target.Z))
            end
            r.AssemblyLinearVelocity = Vector3.zero
        end)
        if r.Parent then r.Anchored = false end
        if ok and finalPos then pcall(Extra.holdAt, r, finalPos, 0.8) end
        Teleporting = false
        if not ok then log("zone teleport failed: " .. tostring(err)) end
    end)
end

-- Go to a zone by what it catches. [shared.modules.library.fish.zones | fisch_inspect.txt 2026-12-03 lines 640-790 | read live: each zone name
-- has .Pool = list of catch names ("Bait Crate", "Sea Raven", ...), .IsHunt for timed hunts]. The typed text is matched to pool names
-- (case-insensitive, partial), zones that are timed hunts are skipped, and the nearest matching zone you have a saved spot for is teleported to
-- with zoneTeleport (so the Go by boat toggle applies). Pool order or odds are not known, so this only says the item CAN be caught there.
do
    local function zonesFor(text)
        local want = string.lower((string.gsub(text, "^%s*(.-)%s*$", "%1")))
        if want == "" then return nil, "type an item or fish name first, for example Bait Crate" end
        local RS = game:GetService("ReplicatedStorage")
        local ok, zones = pcall(function() return require(RS.shared.modules.library.fish.zones) end)
        if not (ok and type(zones) == "table") then return nil, "could not read the game's zone list" end
        local found = {}
        for zname, z in pairs(zones) do
            if type(zname) == "string" and type(z) == "table" and not z.IsHunt and type(z.Pool) == "table" then
                for _, item in pairs(z.Pool) do
                    if type(item) == "string" and string.find(string.lower(item), want, 1, true) then
                        found[#found + 1] = zname
                        break
                    end
                end
            end
        end
        table.sort(found)
        return found
    end
    function Extra.goZoneFor(text)
        local found, why = zonesFor(text)
        if not found then log("zone for item: " .. tostring(why)) return end
        if #found == 0 then log("zone for item: no fishing zone lists \"" .. text .. "\" in its catches") return end
        local byName = collectZones()
        local r = root()
        local best, bd = nil, math.huge
        local usable = {}
        for _, zn in ipairs(found) do
            local rec = byName and byName[zn]
            if rec and r then
                usable[#usable + 1] = zn
                for _, p in ipairs(rec.parts) do
                    local d = (p.Position - r.Position).Magnitude
                    if d < bd then best, bd = zn, d end
                end
            end
        end
        log("zone for item: \"" .. text .. "\" can be caught in " .. #found .. " zones: " .. table.concat(found, ", "))
        if not best then
            log("zone for item: none of those zones has a saved spot yet. Run Scan Islands Tour, or visit one, then try again")
            return
        end
        log(string.format("zone for item: going to %s, the nearest with a saved spot (%.0f studs away)", best, bd))
        zoneTeleport(best)
    end
end

-- BUY tab helpers. Rod sellers found so far [fisch_scan.txt lines 261-262 and fisch_spots.txt lines 250-252 | positions read live]:
-- Workspace.world.npcs.Paul (Flimsy Rod, near 374.8, 134.5, 321.9) and Workspace.world.npcs.Phineas (Fast Rod, near 469.9, 150.7, 278.0).
-- How a purchase is made is NOT known yet: Probe Rod Shops writes what is under each rod seller (prompts, attributes) to rod_shops.txt.
do
    Extra.shopSpots = {
        { name = "Paul (Flimsy Rod)",   paths = {}, marker = Vector3.new(374.8, 134.5, 321.9) },
        { name = "Phineas (Fast Rod)",  paths = {}, marker = Vector3.new(469.9, 150.7, 278.0) },
    }
    function Extra.probeShops()
        local world = Workspace:FindFirstChild("world")
        local npcs = world and world:FindFirstChild("npcs")
        if not npcs then log("probe shops: Workspace.world.npcs not found, go near the shops first") return end
        local lines, found = {}, 0
        local function attrs(inst)
            local out = {}
            for k, v in pairs(inst:GetAttributes()) do out[#out + 1] = k .. "=" .. tostring(v) end
            table.sort(out)
            return table.concat(out, ", ")
        end
        for _, npc in ipairs(npcs:GetDescendants()) do
            if npc:IsA("ProximityPrompt") then
                found += 1
                local par = npc.Parent
                lines[#lines + 1] = string.format("%s | prompt action=%q object=%q hold=%s enabled=%s dist=%s | prompt attrs: %s | parent attrs: %s",
                    npc:GetFullName(), npc.ActionText, npc.ObjectText, tostring(npc.HoldDuration), tostring(npc.Enabled),
                    tostring(npc.MaxActivationDistance), attrs(npc), par and attrs(par) or "")
            end
        end
        for _, name in ipairs({ "Paul", "Phineas" }) do
            local m = npcs:FindFirstChild(name)
            if m then
                lines[#lines + 1] = "== " .. name .. " tree =="
                for _, d in ipairs(m:GetDescendants()) do
                    lines[#lines + 1] = "  " .. d:GetFullName() .. " [" .. d.ClassName .. "] " .. attrs(d)
                end
            else
                lines[#lines + 1] = "== " .. name .. " not loaded here, go near the shop first =="
            end
        end
        table.insert(lines, 1, "ProximityPrompts under Workspace.world.npcs: " .. found)
        if writefile then pcall(writefile, "rod_shops.txt", table.concat(lines, "\n")) end
        log("probe shops: " .. found .. " prompts under world.npcs, " .. #lines .. " lines written to rod_shops.txt in the workspace folder")
    end
end

-- Probe a seller's dialog. [rod_shops.txt 2026-12-04: Paul and Phineas have a "dialogprompt" ProximityPrompt (action "Talk") like the Appraiser
-- and the Merchant, so buying a rod is a dialog choice | read live]. Same method as the appraise trip: teleport 4 studs in front of the NPC,
-- hold its Talk prompt, wait for the dialog (the character gets a child named Cfg.Money.merchantLink), write every dialog node with its
-- choices to <name>_dialog.txt, then teleport back. Nothing is bought: no choice is pressed.
do
    function Extra.probeNpcDialog(npcName, markerIdx)
        if Teleporting then log("probe dialog: a teleport is already running") return end
        local r0 = root()
        if not r0 then return end
        Teleporting = true
        local origin = r0.CFrame
        local ok, err = pcall(function()
            local world = Workspace:FindFirstChild("world")
            local npcs = world and world:FindFirstChild("npcs")
            local model = npcs and npcs:FindFirstChild(npcName)
            if not model then
                local spot = Extra.shopSpots[markerIdx]
                if spot then
                    pcall(function() LocalPlayer:RequestStreamAroundAsync(spot.marker, 8) end)
                    r0.AssemblyLinearVelocity = Vector3.zero
                    r0.CFrame = CFrame.new(spot.marker + Vector3.new(0, 6, 0))
                    r0.Anchored = true
                    local t0 = os.clock()
                    while not model and os.clock() - t0 < 8 do
                        model = npcs and npcs:FindFirstChild(npcName)
                        task.wait(0.2)
                    end
                    r0.Anchored = false
                end
            end
            if not model and isfile and readfile and isfile("fisch_npcs.txt") then
                -- not one of the two Moosewood sellers: use the position the NPC scan saved in fisch_npcs.txt ("name | island | Vector3.new(x, y, z) | ...")
                local okf, txt = pcall(readfile, "fisch_npcs.txt")
                local lowered = string.lower(npcName)
                for ln in string.gmatch(okf and txt or "", "[^\n]+") do
                    local nm, x, y, z = string.match(ln, "^(.-) | .- | Vector3%.new%((%-?[%d%.]+), (%-?[%d%.]+), (%-?[%d%.]+)%)")
                    if nm and string.lower(nm) == lowered then
                        local m = Vector3.new(tonumber(x), tonumber(y), tonumber(z))
                        npcName = nm
                        pcall(function() LocalPlayer:RequestStreamAroundAsync(m, 8) end)
                        r0.AssemblyLinearVelocity = Vector3.zero
                        r0.CFrame = CFrame.new(m + Vector3.new(0, 6, 0))
                        r0.Anchored = true
                        local t0 = os.clock()
                        while not model and os.clock() - t0 < 8 do
                            npcs = (Workspace:FindFirstChild("world") or Workspace):FindFirstChild("npcs")
                            if npcs then
                                for _, d in ipairs(npcs:GetDescendants()) do
                                    if d:IsA("Model") and d.Name == nm then model = d break end
                                end
                            end
                            task.wait(0.3)
                        end
                        r0.Anchored = false
                        break
                    end
                end
            end
            if not model then log("probe dialog: " .. npcName .. " is not loaded or not in fisch_npcs.txt, run Scan NPCs first") return end
            local prompt = model:FindFirstChildWhichIsA("ProximityPrompt", true)
            local hrp = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
            if not (prompt and hrp) then log("probe dialog: no Talk prompt or root part under " .. npcName) return end
            local front = hrp.Position + hrp.CFrame.LookVector * 4
            local stand = Vector3.new(front.X, hrp.Position.Y, front.Z)
            local r = root()
            r.AssemblyLinearVelocity = Vector3.zero
            r.CFrame = CFrame.lookAt(stand, Vector3.new(hrp.Position.X, stand.Y, hrp.Position.Z))
            task.wait(Cfg.Money.arriveSettleSecs)
            local link = nil
            for attempt = 1, Cfg.Money.openTries do
                pcall(function()
                    prompt:InputHoldBegin()
                    task.wait(prompt.HoldDuration + 0.1)
                    prompt:InputHoldEnd()
                end)
                local t1 = os.clock()
                while os.clock() - t1 < Cfg.Money.dialogWaitSecs do
                    local c = character()
                    link = c and c:FindFirstChild(Cfg.Money.merchantLink)
                    if link then break end
                    task.wait(Cfg.Money.pollSecs)
                end
                if link then log("probe dialog: " .. npcName .. " dialog opened on try " .. attempt) break end
            end
            if not link then log("probe dialog: the dialog never opened for " .. npcName) return end
            task.wait(0.5)
            local lines = {}
            local okg, objs = false, nil
            if getgc then okg, objs = pcall(getgc, true) end
            if okg and type(objs) == "table" then
                for _, t in ipairs(objs) do
                    if #lines >= 400 then break end
                    -- the older NPCs (Phineas) have no nodeIndex: their choices carry a .run RemoteFunction instead
                    -- [Dialog lines 656-657, 887-888 in dialog_read.txt: choices[i].run:InvokeServer(...)], so match on a choices table with text
                    if type(t) == "table" and type(rawget(t, "choices")) == "table" and rawget(t, "text") ~= nil then
                        local text = rawget(t, "text")
                        lines[#lines + 1] = string.format("node %s | line %s", tostring(rawget(t, "nodeIndex")),
                            type(text) == "string" and string.sub(text, 1, 120) or typeof(text))
                        for i, c in pairs(rawget(t, "choices")) do
                            if type(c) == "table" then
                                local ct, run = rawget(c, "text"), rawget(c, "run")
                                lines[#lines + 1] = string.format("   choice %s | %s | run %s | callback %s | true %s | false %s", tostring(i),
                                    type(ct) == "string" and string.sub(ct, 1, 80) or typeof(ct),
                                    typeof(run) == "Instance" and (run.ClassName .. " " .. run:GetFullName()) or tostring(run),
                                    tostring(rawget(c, "callback")), tostring(rawget(c, "nextlinetrue")), tostring(rawget(c, "nextlinefalse")))
                            end
                        end
                    end
                end
            else
                lines[#lines + 1] = "getgc is not available: " .. tostring(objs)
            end
            local file = string.lower(string.gsub(npcName, "%W", "")) .. "_dialog.txt"
            if writefile then pcall(writefile, file, table.concat(lines, "\n")) end
            log("probe dialog: " .. #lines .. " lines written to " .. file .. " in the workspace folder")
            task.wait(0.5)
        end)
        local rb = root()
        if rb then
            rb.Anchored = false
            rb.AssemblyLinearVelocity = Vector3.zero
            rb.CFrame = origin
            task.wait(Cfg.Money.returnSettleSecs)
        end
        Teleporting = false
        if not ok then log("probe dialog failed: " .. tostring(err)) end
    end
end

-- Scan prompts near you. [merchant_probe/dialog_probe.txt: Marc Merchant says "I sell fishing equipment" and "To my right is a handful of
-- Moosewood rods" | read live], so the rods for sale are probably objects with their own ProximityPrompt next to him, not NPCs. This lists
-- every ProximityPrompt and ClickDetector within a radius of you (anywhere in Workspace) with its text, path and attributes, and writes
-- prompts_near.txt. Stand next to the merchant's rods and press it.
do
    function Extra.scanPromptsNear(radius)
        local r = root()
        if not r then return end
        local lines, n = {}, 0
        local function attrs(inst)
            local out = {}
            for k, v in pairs(inst:GetAttributes()) do out[#out + 1] = k .. "=" .. tostring(v) end
            table.sort(out)
            return table.concat(out, ", ")
        end
        for _, d in ipairs(Workspace:GetDescendants()) do
            local isP, isC = d:IsA("ProximityPrompt"), d:IsA("ClickDetector")
            if isP or isC then
                local par = d.Parent
                local pos = par and ((par:IsA("BasePart") and par.Position) or (par:IsA("Model") and par:GetPivot().Position))
                if pos and (pos - r.Position).Magnitude <= radius then
                    n += 1
                    if isP then
                        lines[#lines + 1] = string.format("%.0f studs | %s | prompt action=%q object=%q hold=%s | attrs: %s | parent attrs: %s",
                            (pos - r.Position).Magnitude, d:GetFullName(), d.ActionText, d.ObjectText, tostring(d.HoldDuration), attrs(d),
                            par and attrs(par) or "")
                    else
                        lines[#lines + 1] = string.format("%.0f studs | %s | ClickDetector | parent attrs: %s", (pos - r.Position).Magnitude,
                            d:GetFullName(), par and attrs(par) or "")
                    end
                end
            end
        end
        table.sort(lines)
        table.insert(lines, 1, string.format("%d prompts / click detectors within %d studs of Vector3.new(%.1f, %.1f, %.1f)", n, radius,
            r.Position.X, r.Position.Y, r.Position.Z))
        if writefile then pcall(writefile, "prompts_near.txt", table.concat(lines, "\n")) end
        log("scan prompts: " .. n .. " found within " .. radius .. " studs, written to prompts_near.txt in the workspace folder")
    end
end

-- View probe (no hooks, no purchase). [prompts_near.txt 2026-12-04: each rod is Workspace.world.interactables.<Rod>.PromptTemplate with action
-- "View [N C$]"; callsites9.txt 2026-12-04: the game's popups are server-driven (ConfirmationController ShowPopup), so what View opens is unknown.]
-- Goes next to the rod, holds its prompt the way a player does, waits, and writes every GUI text and button that APPEARED (compared with a
-- snapshot taken just before) to view_probe.txt, then goes back. It presses nothing in the window and buys nothing. Close the window by hand.
do
    local function guiSnapshot()
        local snap = {}
        local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if not pg then return snap end
        for _, g in ipairs(pg:GetChildren()) do
            if g:IsA("ScreenGui") and g.Enabled then
                for _, d in ipairs(g:GetDescendants()) do
                    if d:IsA("GuiObject") and d.Visible and d.AbsoluteSize.X > 0 and (d:IsA("TextButton") or d:IsA("TextLabel") or d:IsA("ImageButton")) then
                        local t = (d:IsA("TextButton") or d:IsA("TextLabel")) and d.Text or ""
                        snap[d:GetFullName() .. " [" .. d.ClassName .. "] " .. string.sub(t, 1, 80)] = true
                    end
                end
            end
        end
        return snap
    end
    function Extra.probeView(rodName)
        if Teleporting then log("probe view: a teleport is already running") return end
        local r0 = root()
        if not r0 then return end
        Teleporting = true
        local origin = r0.CFrame
        local ok, err = pcall(function()
            local world = Workspace:FindFirstChild("world")
            local inter = world and world:FindFirstChild("interactables")
            local item = inter and inter:FindFirstChild(rodName)
            local prompt = item and item:FindFirstChild("PromptTemplate", true)
            if not (prompt and prompt:IsA("ProximityPrompt")) then
                log("probe view: " .. rodName .. " prompt not loaded, stand in Moosewood near the rods first")
                return
            end
            local par = prompt.Parent
            local pos = (par:IsA("BasePart") and par.Position) or (par:IsA("Model") and par:GetPivot().Position)
            if not pos then log("probe view: could not find the rod's position") return end
            r0.AssemblyLinearVelocity = Vector3.zero
            r0.CFrame = CFrame.new(pos + Vector3.new(0, 3, 3.5))
            task.wait(Cfg.Money.arriveSettleSecs)
            local before = guiSnapshot()
            pcall(function()
                prompt:InputHoldBegin()
                task.wait(prompt.HoldDuration + 0.1)
                prompt:InputHoldEnd()
            end)
            task.wait(2)
            local after = guiSnapshot()
            local lines = {}
            for k in pairs(after) do if not before[k] then lines[#lines + 1] = k end end
            table.sort(lines)
            table.insert(lines, 1, string.format("%s prompt %q at distance %.1f studs; %d new visible GUI items after View:", rodName, prompt.ActionText,
                (root() and (root().Position - pos).Magnitude) or -1, #lines))
            if writefile then pcall(writefile, "view_probe.txt", table.concat(lines, "\n")) end
            log("probe view: " .. (#lines - 1) .. " new GUI items written to view_probe.txt in the workspace folder")
            task.wait(0.5)
        end)
        local rb = root()
        if rb then
            rb.AssemblyLinearVelocity = Vector3.zero
            rb.CFrame = origin
            task.wait(Cfg.Money.returnSettleSecs)
        end
        Teleporting = false
        if not ok then log("probe view failed: " .. tostring(err)) end
    end
end

-- Buy a rod by name. [prompts_near.txt 2026-12-04: rods are Workspace.world.interactables.<Rod>.PromptTemplate, action "View [N C$]";
-- screenshot 2026-12-04: pressing View opens a "Shop Purchase" window ("Are you sure you would like to purchase [Training Rod] for 300 C$?")
-- with [Yes] and [No]; ConfirmationController builds it in PlayerGui.PromptConfirmation (Frame.Body = the text, Frame.Options = the buttons)
-- | read from source + seen live]. Steps, all the ways a player does them, no hooks: stand next to the rod, hold its prompt, wait for that
-- window to show the rod's name, click [Yes] with a normal mouse click, check the rod now shows in your rods, go back. Whether the script's
-- own prompt press opens the window is NOT verified (the earlier View probe saw no window), so it tries up to 4 spots around the rod.
do
    local function ownsRod(name)
        local RS = game:GetService("ReplicatedStorage")
        local ok, owned = pcall(function()
            return require(RS.client.legacyControllers.DataController).PlayerDataReplicator:TryIndex({ "Rods" })
        end)
        return ok and type(owned) == "table" and owned[name] ~= nil
    end
    -- The "Shop Purchase" window (screenshot 2026-12-04). PlayerGui.PromptConfirmation exists but only holds "..." placeholders (log 08:40), so
    -- it is NOT this window. Every enabled ScreenGui in PlayerGui is searched for visible text that mentions the rod's name and "purchase".
    -- Returns that ScreenGui, or nil.
    local function purchaseWindow(name)
        local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if not pg then return nil end
        local want = string.lower(name)
        for _, g in ipairs(pg:GetChildren()) do
            if g:IsA("ScreenGui") and g.Enabled then
                for _, d in ipairs(g:GetDescendants()) do
                    if (d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox")) and d.Visible then
                        local t = string.lower(d.Text)
                        if string.find(t, want, 1, true) and string.find(t, "purchase", 1, true) then return g end
                    end
                end
            end
        end
        return nil
    end
    -- for the failure line: every enabled ScreenGui with visible text that mentions "purchase", "sure" or "shop", and one sample of it
    local function describeWindow()
        local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if not pg then return "no PlayerGui" end
        local found = {}
        for _, g in ipairs(pg:GetChildren()) do
            if g:IsA("ScreenGui") and g.Enabled then
                for _, d in ipairs(g:GetDescendants()) do
                    if (d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox")) and d.Visible then
                        local t = string.lower(d.Text)
                        if string.find(t, "purchase", 1, true) or string.find(t, "are you sure", 1, true) or string.find(t, "shop", 1, true) then
                            found[#found + 1] = string.format("%s>%s=%q", g.Name, d.Name, string.sub(d.Text, 1, 40))
                            break
                        end
                    end
                end
            end
            if #found >= 4 then break end
        end
        return #found > 0 and ("guis with purchase text: " .. table.concat(found, "; ")) or "no enabled gui shows purchase text"
    end
    -- Rod shops on every island: Extra.rodShops[name] = { price, island, x, y, z }, saved to fisch_rods.json. Filled by Extra.scanRodsTour,
    -- which visits each island like the zone tour and records every rod prompt under Workspace.world.interactables (same place Moosewood's rods are).
    -- Rod and item shops (name -> price, island, position), built in so buying needs no scanning.
    Extra.rodShops = {}
    do
        local okr, data = pcall(function() return HttpService:JSONDecode([==[{"Tempest Rod":{"y":-594.3648681640625,"island":"Zeus","z":1856.8355712890625,"price":100000,"x":-4927.7275390625},"Long Rod":{"y":171.6563262939453,"island":"Moosewood","z":145.74610900878906,"price":3000,"x":485.6950378417969},"Rapid Rod":{"y":139.27651977539062,"island":"Volcano","z":756.46435546875,"price":12000,"x":-1499.8773193359375},"Flimsy Rod":{"y":148.36170959472656,"island":"Moosewood","z":229.64244079589844,"price":0,"x":471.1076965332031},"Fortune Rod":{"y":141.2832794189453,"island":"Volcano","z":752.9774780273438,"price":11000,"x":-1513.819580078125},"Fast Rod":{"y":148.22573852539062,"island":"Moosewood","z":220.1874542236328,"price":4000,"x":447.1835632324219},"Abyssal Specter Rod":{"y":-565.9381103515625,"island":"Zeus","z":1870.353759765625,"price":300000,"x":-3804.219482421875},"Lost Rod":{"y":135.7919158935547,"island":"Snowcap","x":2879.876953125,"z":2727.4814453125},"Crew Rod":{"y":161.8316650390625,"island":"Moosewood","z":237.25244140625,"price":70000,"x":617.9848022460938},"Scurvy Rod":{"y":213.4571990966797,"island":"Forsaken","z":1512.2095947265625,"price":40000,"x":-2828.218505859375},"Decayed Rod":{"y":-314.3090515136719,"island":"Lost Jungle","z":-2182.43212890625,"price":2000,"x":-2687.1845703125},"Carbon Rod":{"y":150.59007263183594,"island":"Roslit","z":225.32882690429688,"price":2000,"x":454.0836181640625},"Champions Rod":{"y":-602.2548828125,"island":"Zeus","z":1873.1190185546875,"price":90000,"x":-4253.19384765625},"Training Rod":{"y":148.3575439453125,"island":"Moosewood","z":230.41429138183594,"price":300,"x":457.6938171386719},"Phoenix Rod":{"y":270.3774108886719,"island":"Ancient Isle","z":852.372314453125,"price":50000,"x":5971.03076171875},"Poseidon Rod":{"y":-556.944580078125,"island":"Poseidon","z":895.0437622070312,"price":450000,"x":-4086.17333984375},"Firefly Rod":{"y":198.4973602294922,"island":"Castaway","z":-1774.8797607421875,"price":9500,"x":377.6982727050781},"Trident Rod":{"y":-224.787841796875,"island":"Trident","z":-2194.624267578125,"price":150000,"x":-1482.9112548828125},"Zeus Rod":{"y":-625.9385986328125,"island":"Zeus","z":2664.466552734375,"price":500000,"x":-4270.884765625},"Avalanche Rod":{"y":413.3330383300781,"island":"Northern Summit","z":5418.70849609375,"price":35000,"x":19771.052734375},"Frog Rod":{"y":127.64615631103516,"island":"Mushgrove","z":-761.7570190429688,"price":12000,"x":2542.443359375},"Reinforced Rod":{"y":-245.47393798828125,"island":"Trident","z":-2689.79248046875,"price":20000,"x":-986.474365234375},"Kraken Rod":{"y":-995.1973876953125,"island":"Zeus","z":2054.630126953125,"price":950000,"x":-4415.2421875},"Boreal Rod":{"y":134.05014038085938,"island":"Boreal Pines","z":4153.615234375,"price":42000,"x":21586.603515625},"Nocturnal Rod":{"y":-515.3134765625,"island":"Vertigo","z":1139.0452880859375,"price":15000,"x":-141.87423706054688},"Steady Rod":{"y":139.2301025390625,"island":"Volcano","z":758.39990234375,"price":7000,"x":-1499.367431640625},"Arctic Rod":{"y":132.3370819091797,"island":"Boreal Pines","z":5305.9443359375,"price":25000,"x":19576.126953125},"Plastic Rod":{"y":148.16973876953125,"island":"Moosewood","z":229.17242431640625,"price":750,"x":454.4253845214844},"Magnet Rod":{"y":139.6016082763672,"island":"Terrapin","z":1958.3670654296875,"price":15000,"x":-242.58763122558594},"Depthseeker Rod":{"y":-596.1114501953125,"island":"Zeus","z":1875.0716552734375,"price":40000,"x":-4466.24609375},"Lucky Rod":{"y":148.2530059814453,"island":"Roslit","z":222.16000366210938,"price":4500,"x":446.08599853515625},"Blazebringer Rod":{"y":179.65301513671875,"island":"Snowcap","z":274.90814208984375,"price":70000,"x":-1967.5855712890625},"Verdant Shear Rod":{"y":254.5161590576172,"island":"Lost Jungle","z":-2061.7900390625,"price":50000,"x":-2856.089111328125}}]==]) end)
        if okr and type(data) == "table" then Extra.rodShops = data end
    end
    local function parsePrice(txt)
        local digits = string.gsub(string.match(tostring(txt), "%[([%d,]+)") or "", ",", "")
        return tonumber(digits)
    end
    local function recordRods(islandName)
        local world = Workspace:FindFirstChild("world")
        local inter = world and world:FindFirstChild("interactables")
        if not inter then return 0 end
        local found = 0
        for _, c in ipairs(inter:GetChildren()) do
            if string.find(c.Name, "Rod", 1, true) then
                local pr = c:FindFirstChild("PromptTemplate", true)
                if pr and pr:IsA("ProximityPrompt") then
                    local pos = (c:IsA("BasePart") and c.Position) or (c:IsA("Model") and c:GetPivot().Position)
                    if pos then
                        Extra.rodShops[c.Name] = { price = parsePrice(pr.ActionText), island = islandName, x = pos.X, y = pos.Y, z = pos.Z }
                        found += 1
                    end
                end
            end
        end
        return found
    end
    Extra.itemShops = {}
    do
        local oki, data = pcall(function() return HttpService:JSONDecode([==[{"Windset Totem":{"y":175.84530639648438,"island":"Snowcap","z":2702.68115234375,"price":2000,"x":2851.60205078125},"Splitbranch Twig":{"y":151.7634735107422,"island":"Everturn Forest","z":-2366.158447265625,"price":25000,"x":2448.408203125},"Frost Biter":{"y":234.9862060546875,"island":"Boreal Pines","z":3918.15185546875,"price":270000,"x":21455.046875},"Tempest Totem":{"y":133.031005859375,"island":"Forsaken","z":1946.1109619140625,"price":2000,"x":36.430999755859375},"Gas Mask":{"y":140.4145050048828,"island":"Lost Jungle","z":-2157.001220703125,"price":75000,"x":-2969.787109375},"Steady Harpoon Gun":{"y":130.808349609375,"island":"Volcano","z":796.7681884765625,"price":9000,"x":-1482.5928955078125},"Krill":{"y":158.2431182861328,"island":"Snowcap","z":2381.729736328125,"price":50,"x":2712.886962890625},"Flippers":{"y":-214.4133758544922,"island":"Trident","z":-2850.9501953125,"price":9000,"x":-1636.26708984375},"Crew-ser":{"y":135.8323974609375,"island":"Moosewood","z":130.7465057373047,"price":250000,"x":571.8651733398438},"Aurora Totem":{"y":-234.21629333496094,"island":"Trident","z":-2751.651123046875,"price":500000,"x":-950.4182739257812},"Basic Diving Gear":{"y":-214.17794799804688,"island":"Trident","z":-2823.57470703125,"price":3000,"x":-1653.10498046875},"Beginner Oxygen Tank":{"y":413.361572265625,"island":"Northern Summit","z":5384.38720703125,"price":3500,"x":19782.734375},"Crew Bobber":{"y":164.40638732910156,"island":"Moosewood","z":217.10267639160156,"price":500,"x":614.4536743164062},"Reinforced Crab Cage":{"y":135.08937072753906,"island":"Boreal Pines","z":4159.2333984375,"price":1000,"x":21906.658203125},"Cryolash":{"y":185.4525146484375,"island":"Boreal Pines","z":4055.087158203125,"price":3500000,"x":21482.38671875},"Smokescreen Totem":{"y":137.3509979248047,"island":"Mushgrove","z":-629.4520263671875,"price":2000,"x":2791.7119140625},"Glider":{"y":-213.4830780029297,"island":"Trident","z":-2859.398193359375,"price":900,"x":-1637.86181640625},"Zeus Storm Totem":{"y":-629.9769897460938,"island":"Zeus","z":2686.592041015625,"price":150000,"x":-4326.10888671875},"The Boom Ball":{"y":-900.1109619140625,"island":"Desolate Deep","z":-3479.20263671875,"price":50000,"x":-1295.8016357421875},"Fungal Harpoon Gun":{"y":128.60989379882812,"island":"Mushgrove","z":-840.7778930664062,"price":155000,"x":2653.22509765625},"Eclipse Totem":{"y":272.679931640625,"island":"Ancient Isle","z":837.3494873046875,"price":200000,"x":5967.84912109375},"Bait Crate":{"y":193.23851013183594,"island":"Ancient Isle","z":255.81781005859375,"price":120,"x":6078.37109375},"Coral Geode":{"y":-214.0647430419922,"island":"Trident","z":-2845.7822265625,"price":300,"x":-1643.625244140625},"Trident Striker":{"y":-399.98748779296875,"island":"Trident","z":-2162.68359375,"price":175000,"x":-1765.0380859375},"Tidebreaker":{"y":-213.5244598388672,"island":"Trident","z":-2847.380859375,"price":40000,"x":-1637.18505859375},"Poseidon Wrath Totem":{"y":-556.4769897460938,"island":"Poseidon","z":852.8519897460938,"price":150000,"x":-3953.212890625},"Clearcast Totem":{"y":251.2034454345703,"island":"Moosewood","z":304.0321960449219,"price":1000,"x":701.3943481445312},"GPS":{"y":159.2670440673828,"island":"Mushgrove","z":-891.2279052734375,"price":100,"x":2515.615478515625},"Advanced Diving Gear":{"y":-244.4271697998047,"island":"Trident","z":-2687.440185546875,"price":15000,"x":-978.9719848632812},"Quality Bait Crate":{"y":-607.4080200195312,"island":"Zeus","z":1871.162109375,"price":525,"x":-4467.2197265625},"Meteor Totem":{"y":272.9110107421875,"island":"Volcano","z":232.0780029296875,"price":75000,"x":-1946.22998046875},"Pickaxe":{"y":415.7436218261719,"island":"Northern Summit","z":5391.92041015625,"price":5000,"x":19783.19140625},"Sundial Totem":{"y":134.53199768066406,"island":"Sunstone","z":-1077.2750244140625,"price":2000,"x":-1149.4560546875},"Crab Cage":{"y":-606.505126953125,"island":"Atlantis","z":1866.065185546875,"price":45,"x":-4445.67822265625},"Crew Lantern":{"y":168.83920288085938,"island":"Moosewood","z":203.22874450683594,"price":8000,"x":609.2713623046875},"Fish Radar":{"y":137.0653533935547,"island":"Terrapin","z":1889.872314453125,"price":8000,"x":-229.527099609375},"Super Flippers":{"y":-245.55859375,"island":"Trident","z":-2694.46826171875,"price":30000,"x":-966.4942016601562},"Basic Oxygen Tank":{"y":130.6274871826172,"island":"Boreal Pines","z":5328.50634765625,"price":1000,"x":19523.20703125},"Conception Conch":{"y":-214.44056701660156,"island":"Trident","z":-2859.729248046875,"price":444,"x":-1630.50732421875}}]==]) end)
        if oki and type(data) == "table" then Extra.itemShops = data end
    end
    -- every other C$ item sold from a ground prompt (bait crates, GPS, radar, diving gear ...), same place and same View window as the rods
    local function recordItems(islandName)
        local world = Workspace:FindFirstChild("world")
        local inter = world and world:FindFirstChild("interactables")
        if not inter then return 0 end
        local found = 0
        for _, c in ipairs(inter:GetChildren()) do
            if not string.find(c.Name, "Rod", 1, true) then
                local pr = c:FindFirstChild("PromptTemplate", true)
                if pr and pr:IsA("ProximityPrompt") and string.find(pr.ActionText, "C$", 1, true) then
                    local pos = (c:IsA("BasePart") and c.Position) or (c:IsA("Model") and c:GetPivot().Position)
                    if pos then
                        Extra.itemShops[c.Name] = { price = parsePrice(pr.ActionText), island = islandName, x = pos.X, y = pos.Y, z = pos.Z }
                        found += 1
                    end
                end
            end
        end
        return found
    end
    local function saveRods()
        if writefile then
            pcall(writefile, "fisch_items.json", HttpService:JSONEncode(Extra.itemShops))
            pcall(writefile, "fisch_rods.json", HttpService:JSONEncode(Extra.rodShops))
        end
        if writefile then pcall(writefile, "fisch_rods.json", HttpService:JSONEncode(Extra.rodShops)) end
    end
    -- Scan Shops Here: for side areas the island tour never enters (temples, caves, Atlantis). Walk there yourself, press it, and every rod / item
    -- prompt that has loaded around you is added to fisch_rods.json / fisch_items.json under the area name you typed. It moves you nowhere.
    function Extra.scanShopsHere(areaName)
        local r = root()
        if not r then return end
        pcall(function() LocalPlayer:RequestStreamAroundAsync(r.Position, 4) end)
        task.wait(2)
        local label = (areaName and areaName ~= "") and areaName or "manual"
        local n, n2 = recordRods(label), recordItems(label)
        if n > 0 or n2 > 0 then saveRods() end
        local names = {}
        for nm, rec in pairs(Extra.rodShops) do if rec.island == label then names[#names + 1] = nm .. " (" .. tostring(rec.price) .. ")" end end
        for nm, rec in pairs(Extra.itemShops) do if rec.island == label then names[#names + 1] = nm .. " (" .. tostring(rec.price) .. ")" end end
        table.sort(names)
        log(string.format("scan shops here (%s): %d rod(s), %d item(s) loaded: %s", label, n, n2, table.concat(names, ", ")))
    end
    function Extra.scanRodsTour()
        if Extra.scanningRods then log("scan rods: already running") return end
        if Teleporting then log("a teleport is already running, wait for it to finish") return end
        local r0 = root()
        if not r0 then return end
        Extra.scanningRods = true
        task.spawn(function()
            local home = r0.CFrame
            local ok, err = pcall(function()
                local total, done = 0, 0
                for _, isl in ipairs(Cfg.Islands) do if islandTarget(isl) then total += 1 end end
                log("scan rods: visiting " .. total .. " islands and noting every rod for sale, you will be put back at the end")
                for _, isl in ipairs(Cfg.Islands) do
                    if islandTarget(isl) then
                        done += 1
                        islandTeleport(isl)
                        local t0 = os.clock()
                        while Teleporting and os.clock() - t0 < 30 do task.wait(0.2) end
                        task.wait(Cfg.Zones.tourDwellSecs)
                        local n = recordRods(isl.name)
                        local n2 = recordItems(isl.name)
                        if n > 0 or n2 > 0 then saveRods() end
                        log(string.format("scan shops: %d/%d %s, %d rod(s) and %d other item(s) seen here", done, total, isl.name, n, n2))
                    end
                end
                local r = root()
                if r then r.AssemblyLinearVelocity = Vector3.zero r.CFrame = home end
                local names = {}
                for nm, rec in pairs(Extra.rodShops) do names[#names + 1] = string.format("%s (%s C$, %s)", nm, tostring(rec.price), tostring(rec.island)) end
                table.sort(names)
                local inames = {}
                for nm, rec in pairs(Extra.itemShops) do inames[#inames + 1] = string.format("%s (%s C$, %s)", nm, tostring(rec.price), tostring(rec.island)) end
                table.sort(inames)
                log("scan shops finished: " .. #names .. " rods known; items: " .. table.concat(inames, "; "))
            end)
            Extra.scanningRods = false
            if not ok then log("scan rods failed: " .. tostring(err)) end
        end)
    end
    -- NPC list: every model under Workspace.world.npcs seen on each island (name, island, position, prompt text), saved to fisch_npcs.txt.
    -- Rods that are not ground prompts are probably sold by one of these; this only lists them, it talks to nobody.
    Extra.npcSeen = {}
    local function recordNpcs(islandName)
        local world = Workspace:FindFirstChild("world")
        local npcs = world and world:FindFirstChild("npcs")
        if not npcs then return 0 end
        local n = 0
        for _, d in ipairs(npcs:GetDescendants()) do
            if d:IsA("Model") and d:FindFirstChildWhichIsA("Humanoid") then
                local prompt = d:FindFirstChildWhichIsA("ProximityPrompt", true)
                local pos = d:GetPivot().Position
                Extra.npcSeen[d.Name] = string.format("%s | %s | Vector3.new(%.1f, %.1f, %.1f) | prompt: %s", d.Name, islandName,
                    pos.X, pos.Y, pos.Z, prompt and (prompt.ActionText .. " / " .. prompt.ObjectText) or "none")
                n += 1
            end
        end
        return n
    end
    function Extra.scanNpcsTour()
        if Extra.scanningRods then log("scan npcs: a scan is already running") return end
        if Teleporting then log("a teleport is already running, wait for it to finish") return end
        local r0 = root()
        if not r0 then return end
        Extra.scanningRods = true
        task.spawn(function()
            local home = r0.CFrame
            local ok, err = pcall(function()
                local total, done = 0, 0
                for _, isl in ipairs(Cfg.Islands) do if islandTarget(isl) then total += 1 end end
                log("scan npcs: visiting " .. total .. " islands and listing every NPC, you will be put back at the end")
                for _, isl in ipairs(Cfg.Islands) do
                    if islandTarget(isl) then
                        done += 1
                        islandTeleport(isl)
                        local t0 = os.clock()
                        while Teleporting and os.clock() - t0 < 30 do task.wait(0.2) end
                        task.wait(Cfg.Zones.tourDwellSecs)
                        local n = recordNpcs(isl.name)
                        local lines = {}
                        for _, ln in pairs(Extra.npcSeen) do lines[#lines + 1] = ln end
                        table.sort(lines)
                        if writefile then pcall(writefile, "fisch_npcs.txt", table.concat(lines, "\n")) end
                        log(string.format("scan npcs: %d/%d %s, %d npc(s) here", done, total, isl.name, n))
                    end
                end
                local r = root()
                if r then r.AssemblyLinearVelocity = Vector3.zero r.CFrame = home end
                local c = 0
                for _ in pairs(Extra.npcSeen) do c += 1 end
                log("scan npcs finished: " .. c .. " npcs written to fisch_npcs.txt in the workspace folder")
            end)
            Extra.scanningRods = false
            if not ok then log("scan npcs failed: " .. tostring(err)) end
        end)
    end
    -- any "Shop Purchase" window still on screen (a bought rod's window can linger a few seconds and then blocks the next prompt): press [No]
    local function shopWindowOpen()
        local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        for _, g in ipairs(pg and pg:GetChildren() or {}) do
            if g:IsA("ScreenGui") and g.Enabled then
                for _, d in ipairs(g:GetDescendants()) do
                    if d:IsA("TextLabel") and d.Visible and string.find(string.lower(d.Text), "shop purchase", 1, true) then return g end
                end
            end
        end
        return nil
    end
    local function closeShop()
        local closedAny = false
        for _ = 1, 4 do
            local g = shopWindowOpen()
            if not g then break end
            if getconnections then
                for _, d in ipairs(g:GetDescendants()) do
                    if d:IsA("TextButton") and d.Visible and string.lower(d.Text) == "no" then
                        pcall(function()
                            for _, sig in ipairs({ "MouseButton1Down", "MouseButton1Up", "MouseButton1Click", "Activated" }) do
                                for _, c in ipairs(getconnections(d[sig])) do c:Fire() end
                            end
                        end)
                        closedAny = true
                        break
                    end
                end
            end
            task.wait(0.8)
        end
        return closedAny
    end
    local lastBuy = 0
    function Extra.buyRod(typed)
        local bought = false
        local failText = ""
        local name = string.gsub(typed or "", "^%s*(.-)%s*$", "%1")
        if name == "" then log("buy rod: type a rod name first, for example Training Rod") return end
        if Extra.buying or Teleporting then log("buy rod: busy, wait for the current teleport or purchase to finish") return end
        if os.clock() - lastBuy < 3 then log("buy rod: one purchase at a time, wait a few seconds") return end
        local world = Workspace:FindFirstChild("world")
        local inter = world and world:FindFirstChild("interactables")
        local lowered = string.lower(name)
        local item = nil
        if inter then
            for _, c in ipairs(inter:GetChildren()) do
                if string.lower(c.Name) == lowered then item = c break end
            end
        end
        if item then name = item.Name end
        local shop = Extra.rodShops[name] or Extra.itemShops[name]
        if not shop then
            for nm, rec in pairs(Extra.rodShops) do if string.lower(nm) == lowered then name, shop = nm, rec break end end
        end
        if not shop then
            for nm, rec in pairs(Extra.itemShops) do if string.lower(nm) == lowered then name, shop = nm, rec break end end
        end
        local isRod = string.find(name, "Rod", 1, true) ~= nil
        if isRod and ownsRod(name) then log("buy rod: you already own " .. name) return end
        local r0 = root()
        if not r0 then return end
        Extra.buying, Teleporting = true, true
        lastBuy = os.clock()
        local origin = r0.CFrame
        local ok, err = pcall(function()
            if closeShop() then log("buy rod: closed a Shop Purchase window that was still open from before") end
            if not item then
                local m = shop and Vector3.new(shop.x, shop.y, shop.z) or Extra.shopSpots[1].marker
                pcall(function() LocalPlayer:RequestStreamAroundAsync(m, 8) end)
                r0.AssemblyLinearVelocity = Vector3.zero
                r0.CFrame = CFrame.new(m + (shop and Vector3.new(0, 40, 0) or Vector3.new(60, 8, -60)))
                r0.Anchored = true
                local t0 = os.clock()
                while not item and os.clock() - t0 < 8 do
                    inter = (Workspace:FindFirstChild("world") or Workspace):FindFirstChild("interactables")
                    item = inter and inter:FindFirstChild(name)
                    task.wait(0.3)
                end
                r0.Anchored = false
            end
            local prompt = item and item:FindFirstChild("PromptTemplate", true)
            if not (prompt and prompt:IsA("ProximityPrompt")) then
                log("buy rod: no rod called " .. name .. " is known or loaded. Moosewood sells Training, Plastic, Carbon, Long, Fast and Lucky Rod; for the others press Scan Rods On All Islands first")
                return
            end
            local par = prompt.Parent
            local pos = (par:IsA("BasePart") and par.Position) or (par:IsA("Model") and par:GetPivot().Position)
            if not pos then log("buy rod: could not find where " .. name .. " is") return end
            local offsets = { Vector3.new(0, 3, 2.5), Vector3.new(2.5, 3, 0), Vector3.new(-2.5, 3, 0), Vector3.new(0, 3, -2.5) }
            local win = nil
            for i, off in ipairs(offsets) do
                local r = root()
                if not r then return end
                r.AssemblyLinearVelocity = Vector3.zero
                r.CFrame = CFrame.lookAt(pos + off, Vector3.new(pos.X, pos.Y + off.Y, pos.Z))
                task.wait(Cfg.Money.arriveSettleSecs)
                -- first the prompt's own input, then, if no window, the E key like a player (a prompt only answers while it is the
                -- one showing, so stand close; the keyboard route is exactly what pressing E does)
                pcall(function()
                    prompt:InputHoldBegin()
                    task.wait(prompt.HoldDuration + 0.1)
                    prompt:InputHoldEnd()
                end)
                local t1 = os.clock()
                while os.clock() - t1 < 1.5 do
                    win = purchaseWindow(name)
                    if win then break end
                    task.wait(0.2)
                end
                if not win then
                    pcall(function()
                        VIM:SendKeyEvent(true, prompt.KeyboardKeyCode ~= Enum.KeyCode.Unknown and prompt.KeyboardKeyCode or Enum.KeyCode.E, false, game)
                        task.wait(prompt.HoldDuration + 0.15)
                        VIM:SendKeyEvent(false, prompt.KeyboardKeyCode ~= Enum.KeyCode.Unknown and prompt.KeyboardKeyCode or Enum.KeyCode.E, false, game)
                    end)
                    t1 = os.clock()
                    while os.clock() - t1 < 2.5 do
                        win = purchaseWindow(name)
                        if win then break end
                        task.wait(0.2)
                    end
                end
                if not win and fireproximityprompt then
                    -- last resort: the executor's own prompt trigger (the NPC trip logged it failing once, 2026-12-03 02:36)
                    pcall(fireproximityprompt, prompt)
                    t1 = os.clock()
                    while os.clock() - t1 < 2 do
                        win = purchaseWindow(name)
                        if win then break end
                        task.wait(0.2)
                    end
                end
                if win then log("buy rod: the purchase window for " .. name .. " opened on spot " .. i) break end
                do
                    local r2 = root()
                    log(string.format("buy rod: spot %d, no window. prompt enabled=%s, line of sight needed=%s, max distance=%s, you are %.1f studs from it, style=%s",
                        i, tostring(prompt.Enabled), tostring(prompt.RequiresLineOfSight), tostring(prompt.MaxActivationDistance),
                        r2 and (r2.Position - pos).Magnitude or -1, tostring(prompt.Style)) .. " | " .. describeWindow())
                end
            end
            if not win then
                -- the shop window itself says "You already own this rod" (the Rods data can miss a rod that is owned): count it as owned
                do
                    local pgo = LocalPlayer:FindFirstChildOfClass("PlayerGui")
                    local gw = shopWindowOpen()
                    local ownedMsg = false
                    if gw then
                        for _, d in ipairs(gw:GetDescendants()) do
                            if d:IsA("TextLabel") and d.Visible and string.find(string.lower(d.Text), "already own", 1, true) then ownedMsg = true break end
                        end
                    end
                    if gw and not ownedMsg then
                        -- what does the window say instead? (a level, bestiary or cash requirement, most likely)
                        local texts = {}
                        for _, d in ipairs(gw:GetDescendants()) do
                            if d:IsA("TextLabel") and d.Visible and d.Text ~= "" and d.Text ~= "..." then texts[#texts + 1] = string.sub(d.Text, 1, 90) end
                        end
                        failText = table.concat(texts, " / ")
                        log("buy rod: the shop window for " .. name .. " says: " .. failText)
                    end
                    if ownedMsg then
                        closeShop()
                        log("buy rod: the shop says you already own " .. name .. ", skipping it")
                        bought = true
                        return
                    end
                end
                -- a "Shop Purchase" window that does not mention the rod is the server refusing (most likely not enough C$): press [No] to close it
                local pg3 = LocalPlayer:FindFirstChildOfClass("PlayerGui")
                local closed = false
                for _, g in ipairs(pg3 and pg3:GetChildren() or {}) do
                    if g:IsA("ScreenGui") and g.Enabled then
                        local shop = false
                        for _, d in ipairs(g:GetDescendants()) do
                            if d:IsA("TextLabel") and d.Visible and string.find(string.lower(d.Text), "shop purchase", 1, true) then shop = true break end
                        end
                        if shop and getconnections then
                            for _, d in ipairs(g:GetDescendants()) do
                                if d:IsA("TextButton") and d.Visible and string.lower(d.Text) == "no" then
                                    pcall(function()
                                        for _, sig in ipairs({ "MouseButton1Down", "MouseButton1Up", "MouseButton1Click", "Activated" }) do
                                            for _, c in ipairs(getconnections(d[sig])) do c:Fire() end
                                        end
                                    end)
                                    closed = true
                                    break
                                end
                            end
                        end
                    end
                end
                log("buy rod: no purchase window for " .. name .. ((closed and ", a Shop Purchase window was open and I pressed No. Most likely you do not have enough C$ for it") or ". Nothing was bought") .. ".")
                return
            end
            local yes = nil
            for _, d in ipairs(win:GetDescendants()) do
                if d:IsA("GuiButton") and d.Visible then
                    local txt = d:IsA("TextButton") and d.Text or ""
                    if txt == "" then
                        for _, k in ipairs(d:GetDescendants()) do if k:IsA("TextLabel") then txt = k.Text break end end
                    end
                    if string.find(string.lower(txt), "yes", 1, true) then yes = d break end
                end
            end
            if not yes then log("buy rod: the window opened but no [Yes] button was found. Nothing was bought") return end
            task.wait(0.6)
            local clicked = false
            do
                -- like a real player: move the mouse onto the button, rest a moment, press, hold briefly, release
                if guiShowing(yes) then
                    local cx, cy = guiCenter(yes)
                    VIM:SendMouseMoveEvent(cx, cy, game)
                    task.wait(0.4)
                    VIM:SendMouseButtonEvent(cx, cy, 0, true, game, 0)
                    task.wait(0.1)
                    VIM:SendMouseButtonEvent(cx, cy, 0, false, game, 0)
                    clicked = true
                end
            end
            log("buy rod: clicked [Yes] for " .. name .. ": " .. tostring(clicked) .. " at " .. (function() local a, b = guiCenter(yes) return string.format("%.0f,%.0f", a, b) end)())
            task.wait(1.5)
            log("buy rod: purchase window still open after click: " .. tostring(purchaseWindow(name) ~= nil))
            do
                -- what is the Yes button, and what is actually on top at the spot that was clicked?
                local sgY = yes:FindFirstAncestorOfClass("ScreenGui")
                log(string.format("buy rod: Yes = %s (%s) in gui %s, pos %.0f,%.0f size %.0f,%.0f, active=%s, interactable=%s, zindex=%s, ignoreInset=%s",
                    yes:GetFullName(), yes.ClassName, sgY and sgY.Name or "?", yes.AbsolutePosition.X, yes.AbsolutePosition.Y,
                    yes.AbsoluteSize.X, yes.AbsoluteSize.Y, tostring(yes.Active), tostring(yes.Interactable), tostring(yes.ZIndex),
                    tostring(sgY and sgY.IgnoreGuiInset)))
                local pg2 = LocalPlayer:FindFirstChildOfClass("PlayerGui")
                local px, py = yes.AbsolutePosition.X + yes.AbsoluteSize.X / 2, yes.AbsolutePosition.Y + yes.AbsoluteSize.Y / 2
                local okA, objs = pcall(function() return pg2:GetGuiObjectsAtPosition(px, py) end)
                if okA then
                    local parts = {}
                    for k, o in ipairs(objs) do if k <= 5 then parts[#parts + 1] = o:GetFullName() .. "(" .. o.ClassName .. ")" end end
                    log("buy rod: on top at the Yes spot: " .. table.concat(parts, " | "))
                end
            end
            if purchaseWindow(name) and not (isRod and ownsRod(name)) and getconnections then
                -- second try: trigger the button's own click event (what the mouse click would do)
                local okc = pcall(function()
                    for _, sigName in ipairs({ "MouseButton1Down", "MouseButton1Up", "MouseButton1Click", "Activated" }) do
                        for _, c in ipairs(getconnections(yes[sigName])) do c:Fire() end
                    end
                end)
                log("buy rod: second try via the button's click event: " .. tostring(okc))
                task.wait(1.5)
            end
            if isRod then
                log("buy rod: " .. name .. (ownsRod(name) and " is now in your rods" or " does not show in your rods yet (not enough C$, or the window needs another click)"))
            else
                log("buy: " .. name .. (purchaseWindow(name) == nil and " window closed after Yes, check your bag or C$ to confirm" or " window is still open, it did not go through"))
            end
            bought = isRod and ownsRod(name) or (not isRod and purchaseWindow(name) == nil)
            closeShop()
            -- a window left open (not enough C$) would block the next purchase: press [No] like a player
            local w2 = purchaseWindow(name)
            if w2 then
                for _, d in ipairs(w2:GetDescendants()) do
                    if d:IsA("GuiButton") and d.Visible then
                        local tx = d:IsA("TextButton") and d.Text or ""
                        if string.lower(tx) == "no" and getconnections then
                            pcall(function() for _, c in ipairs(getconnections(d.Activated)) do c:Fire() end end)
                            pcall(function() for _, c in ipairs(getconnections(d.MouseButton1Click)) do c:Fire() end end)
                            break
                        end
                    end
                end
            end
        end)
        local rb = root()
        if rb then
            rb.AssemblyLinearVelocity = Vector3.zero
            rb.CFrame = origin
            task.wait(Cfg.Money.returnSettleSecs)
        end
        Extra.buying, Teleporting = false, false
        if not ok then log("buy rod failed: " .. tostring(err)) end
        return bought, failText
    end
    -- Buy every Moosewood rod you can afford, cheapest first, one at a time with a pause between. Stops at the first one that does not go through.
    local MOOSEWOOD_RODS = { { "Training Rod", 300 }, { "Plastic Rod", 750 }, { "Carbon Rod", 2000 }, { "Long Rod", 3000 }, { "Fast Rod", 4000 }, { "Lucky Rod", 4500 } }
    function Extra.buyAllRods()
        if Extra.buyingAll then log("buy all: already running") return end
        Extra.buyingAll = true
        local okAll, errAll = pcall(function()
        local n = 0
        -- every rod the island scan found (fisch_rods.json) with a price, cheapest first; the Moosewood list is the fallback before any scan
        local list = {}
        for nm, r in pairs(Extra.rodShops) do
            if type(r.price) == "number" and r.price > 0 then list[#list + 1] = { nm, r.price } end
        end
        if #list == 0 then list = MOOSEWOOD_RODS end
        table.sort(list, function(a, b) return a[2] < b[2] end)
        for _, rec in ipairs(list) do
            if not ownsRod(rec[1]) then
                local money = Extra.moneyNow and Extra.moneyNow() or nil
                if money and money < rec[2] then log(string.format("buy all: stopping, %s costs %d and you have %d", rec[1], rec[2], money)) break end
                task.wait(3.5)
                Extra.buyRod(rec[1])
                -- buyRod says true when the confirm was pressed, not when the server took the money: the rod data decides
                local got, t0 = false, os.clock()
                while os.clock() - t0 < 4 do
                    if ownsRod(rec[1]) then got = true break end
                    task.wait(0.4)
                end
                if got then
                    n = n + 1
                    log("buy all: bought " .. rec[1])
                else
                    log("buy all: " .. rec[1] .. " did not arrive, stopping (dearer rods will not go through either)")
                    break
                end
            end
        end
        log("buy all: done, bought " .. n .. " rod(s)")
        end)
        Extra.buyingAll = false
        if not okAll then log("buy all failed: " .. tostring(errAll)) end
    end
end

local function saveSpot()
    local r = root()
    if not r then return end
    SavedSpot = r.Position
    log(string.format("spot saved: Vector3.new(%.2f, %.2f, %.2f)", SavedSpot.X, SavedSpot.Y, SavedSpot.Z))
end

local function gotoSpot()
    if not SavedSpot then log("no saved spot") return end
    teleportTo(SavedSpot)
end

-- Sell trip: teleport to the merchant stand, wait for the model, stand unanchored for arriveSettleSecs, open the dialog through
-- the Talk prompt's real input path (InputHoldBegin / InputHoldEnd, up to openTries times), wait for dialoglink, sell through
-- SellAll, teleport back to where the trip started.
-- Yields for as long as the waits take, so callers run it in a thread.
-- Skipped while a cast, shake or reel is in progress. Teleporting stays true for the whole trip, which pauses the cast loop.
-- Verified live: the teleport out and back (2026-12-03 02:36:54-02:37:00) and the dialog opening by InputHoldBegin/End when standing
-- at rest (prompt_test, 02:43:26). The same input failed inside the trip right after the teleport (02:49:45); the settle wait and
-- the retries are the fix for the replication reading in Cfg.Money, not verified.
-- Not verified yet: the whole trip end to end with the sell step, and whether moving away always closes the dialog.
-- Returns false when skipped or when it could not start, otherwise true and the server's sell answer
-- (true = sold, false = nothing to sell, nil = the trip never reached the sell step).
-- Speed: polls at Cfg.Money.pollSecs, waits preSellSecs before the sell and returnSettleSecs after landing back (all were fixed
-- 0.2 / 0.5 / 1 s), and the NPC table comes from the cache after the first trip instead of a getgc(true) scan.
local tripRunning = false
merchantTrip = function()
    if tripRunning then return false end
    if Teleporting then log("sell trip: a teleport is already running") return false end
    if lineOut or reelActive() or shakeShowing() or castingNow then
        log("sell trip: skipped, a line, cast, shake or reel is in progress")
        return false
    end
    local r0 = root()
    local hum = character() and character():FindFirstChildOfClass("Humanoid")
    if not r0 or not hum or hum.Health <= 0 then return false end
    tripRunning = true
    Teleporting = true
    local origin = r0.CFrame
    local stand = Cfg.Money.merchantStand
    local answer = nil

    local ok, err = pcall(function()
        r0.AssemblyLinearVelocity = Vector3.zero
        r0.CFrame = CFrame.lookAt(stand, Vector3.new(Cfg.Money.merchantFace.X, stand.Y, Cfg.Money.merchantFace.Z))
        r0.Anchored = true
        local hit = waitForGround(stand.X, stand.Y + 40, stand.Z, Cfg.Teleport.groundWaitSecs)
        log("sell trip: at the merchant stand, ground " .. (hit and "confirmed" or "NOT confirmed"))

        local model, prompt = nil, nil
        local t0 = os.clock()
        while os.clock() - t0 < Cfg.Money.tripWaitSecs do
            model = resolve(Workspace, Cfg.Money.merchantModelPath)
            prompt = model and model:FindFirstChildWhichIsA("ProximityPrompt", true)
            if prompt then break end
            task.wait(Cfg.Money.pollSecs)
        end
        r0.Anchored = false
        if not prompt then
            log("sell trip: no ProximityPrompt under Workspace." .. Cfg.Money.merchantModelPath .. " within " .. Cfg.Money.tripWaitSecs .. " s")
            return
        end

        -- an anchored CFrame change is not replicated, so stand unanchored for a moment before the server is asked anything
        task.wait(Cfg.Money.arriveSettleSecs)

        local link = nil
        for attempt = 1, Cfg.Money.openTries do
            local rNow = root()
            if not rNow then
                log("sell trip: the character is gone")
                return
            end
            local par = prompt.Parent
            local ppos = (par and par:IsA("BasePart")) and par.Position or model:GetPivot().Position
            local dist = (ppos - rNow.Position).Magnitude
            -- verified live 2026-12-03 02:58:28-38: the character was 19.0, 62.6 and 111.5 studs from the prompt on three tries
            -- after landing on the stand (cause unknown), so a try that is out of range moves back to the stand first
            if dist > prompt.MaxActivationDistance - 0.5 then
                log(string.format("sell trip: try %d, %.1f studs from the prompt, out of range, moving back to the stand", attempt, dist))
                rNow.AssemblyLinearVelocity = Vector3.zero
                rNow.CFrame = CFrame.lookAt(stand, Vector3.new(Cfg.Money.merchantFace.X, stand.Y, Cfg.Money.merchantFace.Z))
                task.wait(Cfg.Money.arriveSettleSecs)
                rNow = root()
                if not rNow then
                    log("sell trip: the character is gone")
                    return
                end
                dist = (ppos - rNow.Position).Magnitude
            end
            log(string.format("sell trip: try %d, %.1f studs from the prompt (MaxActivationDistance %s, Enabled %s)",
                attempt, dist, tostring(prompt.MaxActivationDistance), tostring(prompt.Enabled)))
            local pok, perr = pcall(function()
                prompt:InputHoldBegin()
                task.wait(prompt.HoldDuration + 0.1)
                prompt:InputHoldEnd()
            end)
            if not pok then
                log("sell trip: the prompt input failed: " .. tostring(perr))
                return
            end
            t0 = os.clock()
            while os.clock() - t0 < Cfg.Money.dialogWaitSecs do
                local c = character()
                link = c and c:FindFirstChild(Cfg.Money.merchantLink)
                if link then break end
                task.wait(Cfg.Money.pollSecs)
            end
            if link then
                log("sell trip: the dialog opened on try " .. attempt)
                break
            end
            log("sell trip: no dialog within " .. Cfg.Money.dialogWaitSecs .. " s of try " .. attempt)
        end
        if not link then
            log("sell trip: the dialog never opened in " .. Cfg.Money.openTries .. " tries")
            return
        end
        task.wait(Cfg.Money.preSellSecs)
        answer = doMerchantSell(true)
    end)

    local r1 = root()
    if r1 then
        r1.Anchored = false
        r1.AssemblyLinearVelocity = Vector3.zero
        r1.CFrame = origin
        r1.Anchored = true
        local back = waitForGround(origin.Position.X, origin.Position.Y + 40, origin.Position.Z, Cfg.Teleport.groundWaitSecs)
        r1.Anchored = false
        r1.AssemblyLinearVelocity = Vector3.zero
        task.wait(Cfg.Money.returnSettleSecs)
        local c = character()
        log("sell trip: back at the start, ground " .. (back and "confirmed" or "NOT confirmed") .. ", dialog "
            .. ((c and c:FindFirstChild(Cfg.Money.merchantLink)) and "STILL OPEN" or "closed"))
    end
    Teleporting = false
    tripRunning = false
    if not ok then log("sell trip failed: " .. tostring(err)) end
    return true, answer
end

-- Appraise trip (first version, a probe): teleport next to the Appraiser, open his dialog through the Talk prompt exactly like
-- the sell trip does, write down what the dialog is made of (the NPC table and every dialog node's choices with their run /
-- callback), keep the dialog open for Cfg.Appraiser.holdSecs so you can click the appraise choice by hand with a fish held,
-- then teleport back. The point is to read which remote the appraise choice calls, so a later version can press it itself.
local function probeAppraiserDialog(model)
    local A = Cfg.Appraiser
    local lines = {}
    local npc, why = findNpcTable(model, model.Name)
    if npc then
        local out = {}
        flattenTable(npc, "", 0, out, {}, 4)
        lines[#lines + 1] = "== npc table, " .. #out .. " fields =="
        for _, e in ipairs(out) do lines[#lines + 1] = e.name .. " | " .. e.text end
    else
        lines[#lines + 1] = "== no npc table: " .. tostring(why) .. " =="
    end
    lines[#lines + 1] = "== dialog nodes with choices (text | run | callback | nextlinetrue | nextlinefalse) =="
    local okg, objs = false, nil
    if getgc then okg, objs = pcall(getgc, true) end
    if okg and type(objs) == "table" then
        for _, t in ipairs(objs) do
            if #lines >= A.maxLines then break end
            if type(t) == "table" and type(rawget(t, "nodeIndex")) == "number" and type(rawget(t, "choices")) == "table" then
                local text = rawget(t, "text")
                lines[#lines + 1] = string.format("node %s | line %s", tostring(rawget(t, "nodeIndex")),
                    type(text) == "string" and string.sub(text, 1, 80) or typeof(text))
                for i, c in pairs(rawget(t, "choices")) do
                    if type(c) == "table" then
                        local run = rawget(c, "run")
                        local ct = rawget(c, "text")
                        lines[#lines + 1] = string.format("   choice %s | %s | run %s | callback %s | true %s | false %s",
                            tostring(i), type(ct) == "string" and string.sub(ct, 1, 60) or typeof(ct),
                            typeof(run) == "Instance" and run:GetFullName() or tostring(run),
                            tostring(rawget(c, "callback")), tostring(rawget(c, "nextlinetrue")), tostring(rawget(c, "nextlinefalse")))
                    end
                end
            end
        end
    else
        lines[#lines + 1] = "getgc is not available: " .. tostring(objs)
    end
    for i, l in ipairs(lines) do
        if i <= A.printLines then log("[appraiser] " .. l) end
    end
    log("appraise trip: probe wrote " .. #lines .. " lines")
    if writefile then
        local wok, werr = pcall(writefile, A.file, table.concat(lines, "\n"))
        log(wok and ("appraise trip: probe written to " .. A.file .. " in the executor workspace folder")
            or ("appraise trip: probe writefile failed: " .. tostring(werr)))
    end
end

-- First value stored under a key whose lower-cased name is keyLower, looking up to depth levels into nested tables.
local function deepGet(t, keyLower, depth)
    if type(t) ~= "table" then return nil end
    for k, v in pairs(t) do
        if type(k) == "string" and string.lower(k) == keyLower then return v end
    end
    if depth > 0 then
        for _, v in pairs(t) do
            if type(v) == "table" then
                local r = deepGet(v, keyLower, depth - 1)
                if r ~= nil then return r end
            end
        end
    end
    return nil
end

-- The backpack entry for a fish by name: prefers one flagged Appraised, else the first. Returns its sub table, or nil.
local function fishSubByName(name)
    local items = findBackpackItems()
    if not items then return nil end
    local pick = nil
    for _, it in pairs(items) do
        if rawget(it, "name") == name then
            local sub = rawget(it, "sub")
            if rawget(sub, "Appraised") then return sub end
            pick = pick or sub
        end
    end
    return pick
end

-- Cfg.WantedMutation empty = any mutation counts.
local function mutationMatches(sub)
    local m = sub and rawget(sub, "Mutation")
    if m == nil then return false end
    local want = string.lower(Cfg.WantedMutation or "")
    if want == "" then return true end
    return string.find(string.lower(tostring(m)), want, 1, true) ~= nil
end

local appraiserTripRunning = false
local function appraiserTrip()
    if appraiserTripRunning or tripRunning then log("appraise trip: a trip is already running") return false end
    if Teleporting then log("appraise trip: a teleport is already running") return false end
    if lineOut or reelActive() or shakeShowing() or castingNow then
        log("appraise trip: skipped, a line, cast, shake or reel is in progress")
        return false
    end
    local r0 = root()
    local hum = character() and character():FindFirstChildOfClass("Humanoid")
    if not r0 or not hum or hum.Health <= 0 then return false end
    appraiserTripRunning = true
    Teleporting = true
    local origin = r0.CFrame
    local A = Cfg.Appraiser
    local stand = A.stand

    local ok, err = pcall(function()
        r0.AssemblyLinearVelocity = Vector3.zero
        r0.CFrame = CFrame.lookAt(stand, Vector3.new(A.face.X, stand.Y, A.face.Z))
        r0.Anchored = true
        local hit = waitForGround(stand.X, stand.Y + 40, stand.Z, Cfg.Teleport.groundWaitSecs)
        log("appraise trip: at the appraiser stand, ground " .. (hit and "confirmed" or "NOT confirmed"))

        local model, prompt = nil, nil
        local t0 = os.clock()
        while os.clock() - t0 < Cfg.Money.tripWaitSecs do
            model = resolve(Workspace, A.modelPath)
            prompt = model and model:FindFirstChildWhichIsA("ProximityPrompt", true)
            if prompt then break end
            task.wait(Cfg.Money.pollSecs)
        end
        r0.Anchored = false
        if not model then
            log("appraise trip: Workspace." .. A.modelPath .. " not found within " .. Cfg.Money.tripWaitSecs .. " s")
            return
        end
        if not prompt then
            log("appraise trip: no ProximityPrompt under Workspace." .. A.modelPath)
            return
        end

        task.wait(Cfg.Money.arriveSettleSecs)

        local link = nil
        for attempt = 1, Cfg.Money.openTries do
            local rNow = root()
            if not rNow then
                log("appraise trip: the character is gone")
                return
            end
            local par = prompt.Parent
            local ppos = (par and par:IsA("BasePart")) and par.Position or model:GetPivot().Position
            local dist = (ppos - rNow.Position).Magnitude
            if dist > prompt.MaxActivationDistance - 0.5 then
                log(string.format("appraise trip: try %d, %.1f studs from the prompt (max %s), moving back to the stand",
                    attempt, dist, tostring(prompt.MaxActivationDistance)))
                rNow.AssemblyLinearVelocity = Vector3.zero
                rNow.CFrame = CFrame.lookAt(stand, Vector3.new(A.face.X, stand.Y, A.face.Z))
                task.wait(Cfg.Money.arriveSettleSecs)
            end
            local pok, perr = pcall(function()
                prompt:InputHoldBegin()
                task.wait(prompt.HoldDuration + 0.1)
                prompt:InputHoldEnd()
            end)
            if not pok then
                log("appraise trip: the prompt input failed: " .. tostring(perr))
                return
            end
            t0 = os.clock()
            while os.clock() - t0 < Cfg.Money.dialogWaitSecs do
                local c = character()
                link = c and c:FindFirstChild(Cfg.Money.merchantLink)
                if link then break end
                task.wait(Cfg.Money.pollSecs)
            end
            if link then
                log("appraise trip: the dialog opened on try " .. attempt)
                break
            end
            log("appraise trip: no dialog within " .. Cfg.Money.dialogWaitSecs .. " s of try " .. attempt)
        end
        if not link then
            log("appraise trip: the dialog never opened in " .. Cfg.Money.openTries .. " tries")
            return
        end
        task.wait(Cfg.Money.preSellSecs)
        if A.probe then probeAppraiserDialog(model) end
        if A.auto then
            -- [appraiser_dialog.txt 2026-12-04 + Dialog lines 932-933 in dialog_read.txt: a choice with callback calls
            --  DialogInteract:InvokeServer(nodeIndex, choiceIndex). Node 1 choice 1 = "Can you appraise this fish?",
            --  node 3 choice 1 = "Yes!" after the quoted cost. Calling them in that order is my reading, NOT verified.]
            local c = character()
            local held = c and c:FindFirstChildOfClass("Tool")
            if not held or isRod(held) then
                local msg = "hold the fish you want appraised (not the rod) before pressing Appraise Trip"
                appraiseNote(msg)
                log("appraise trip: " .. msg)
            else
                local ok1, a1, b1 = callRemote("Function", "DialogInteract", A.askNode, A.askChoice)
                log(string.format("appraise trip: DialogInteract(%d, %d) ask -> ok %s, %s, %s", A.askNode, A.askChoice,
                    tostring(ok1), tostring(a1), tostring(b1)))
                task.wait(A.stepSecs)
                local ok2, a2, b2 = callRemote("Function", "DialogInteract", A.confirmNode, A.confirmChoice)
                log(string.format("appraise trip: DialogInteract(%d, %d) confirm -> ok %s, %s, %s", A.confirmNode, A.confirmChoice,
                    tostring(ok2), tostring(a2), tostring(b2)))
                appraiseNote(string.format("Appraise trip on %s: ask answered %s, confirm answered %s. Check the fish and your coins.",
                    held.Name, tostring(a1), tostring(a2)))
                local heldName = held.Name
                if A.repeatMax > 0 and ok1 and ok2 then
                    task.wait(A.stepSecs + 0.3)
                    local sub = fishSubByName(heldName)
                    if sub and mutationMatches(sub) then
                        log("appraise trip: " .. heldName .. " already has the wanted mutation (" .. tostring(rawget(sub, "Mutation")) .. ")")
                        appraiseNote(heldName .. " has the wanted mutation: " .. tostring(rawget(sub, "Mutation")))
                    else
                        for i = 1, A.repeatMax do
                            task.wait(A.stepSecs)
                            local okr, ra, rb = callRemote("Function", "DialogInteract", A.againNode, A.againChoice)
                            log(string.format("appraise trip: re-appraise %d/%d DialogInteract(%d, %d) -> ok %s, %s, %s", i, A.repeatMax,
                                A.againNode, A.againChoice, tostring(okr), tostring(ra), tostring(rb)))
                            if not okr or ra == nil or ra == false then
                                log("appraise trip: re-appraise stopped, the server did not accept it (out of coins, or that step is wrong)")
                                appraiseNote("Re-appraise stopped on try " .. i .. ": the server did not accept it.")
                                break
                            end
                            task.wait(A.stepSecs + 0.3)
                            -- the server's reply carries a table: print its fields, and use its Mutation / Weight when it has them
                            sub = nil
                            if type(rb) == "table" then
                                local out = {}
                                flattenTable(rb, "", 0, out, {}, 2)
                                for j, e in ipairs(out) do
                                    if j <= 14 then log("appraise trip:   reply " .. e.name .. " | " .. e.text) end
                                end
                                local m = deepGet(rb, "mutation", 2)
                                if m ~= nil then sub = { Mutation = m, Weight = deepGet(rb, "weight", 2) } end
                            end
                            if not sub then sub = fishSubByName(heldName) end
                            if not sub then
                                log("appraise trip: cannot read the fish's details to check its mutation, stopping")
                                appraiseNote("Re-appraised " .. i .. " time(s); cannot read the fish's mutation to know when to stop.")
                                break
                            end
                            log(string.format("appraise trip: after try %d the fish reads Mutation %s, Weight %s", i,
                                tostring(rawget(sub, "Mutation")), tostring(rawget(sub, "Weight"))))
                            if mutationMatches(sub) then
                                appraiseNote(heldName .. " got the wanted mutation: " .. tostring(rawget(sub, "Mutation")) .. " (try " .. i .. ")")
                                break
                            end
                        end
                    end
                end
            end
        end
        log("appraise trip: dialog is open. Returning in " .. A.holdSecs .. " s (click choices by hand now if you want)")
        task.wait(A.holdSecs)
    end)

    local r1 = root()
    if r1 then
        r1.Anchored = false
        r1.AssemblyLinearVelocity = Vector3.zero
        r1.CFrame = origin
        r1.Anchored = true
        local back = waitForGround(origin.Position.X, origin.Position.Y + 40, origin.Position.Z, Cfg.Teleport.groundWaitSecs)
        r1.Anchored = false
        r1.AssemblyLinearVelocity = Vector3.zero
        task.wait(Cfg.Money.returnSettleSecs)
        log("appraise trip: back at the start, ground " .. (back and "confirmed" or "NOT confirmed"))
    end
    Teleporting = false
    appraiserTripRunning = false
    if not ok then log("appraise trip failed: " .. tostring(err)) end
    return true
end

do
-- Event alerts. [BestiaryHeader lines 5-10, 48-52, 65-81 | callsites6.txt 2026-12-04 | read from source]
-- require(shared.modules.library.timeevents).Events is a table keyed by timed-event name, and
-- Net:RemoteFunction("TimeEvent/GetEventTime"):InvokeServer(name) answers start, end as DateTime values (read .UnixTimestamp).
-- An event is on when start <= workspace:GetServerTimeNow() < end. Alerts: when one turns on, and once when one is about 5 minutes away.
local eventTimes, eventWasOn, eventWarned, eventSeeded = {}, {}, {}, false
function Extra.eventScan()
    local RS = game:GetService("ReplicatedStorage")
    local te = require(RS.shared.modules.library.timeevents)
    if type(te) ~= "table" or type(te.Events) ~= "table" then
        warnOnce("events", "event alerts: the timeevents module has no Events table")
        return
    end
    local now = workspace:GetServerTimeNow()
    local onNow = {}
    for name in pairs(te.Events) do
        if type(name) == "string" then
            local rec = eventTimes[name]
            if not rec or now >= rec.e or os.clock() - rec.t > 600 then
                local ok, s, e = callRemote("Function", "TimeEvent/GetEventTime", name)
                local su, eu = ok and s and s.UnixTimestamp, ok and e and e.UnixTimestamp
                if type(su) == "number" and type(eu) == "number" then
                    rec = { s = su, e = eu, t = os.clock() }
                    eventTimes[name] = rec
                else
                    rec = eventTimes[name]
                end
            end
            if rec then
                local on = rec.s <= now and now < rec.e
                if on then onNow[#onNow + 1] = name end
                if eventSeeded then
                    local function alert(msg)
                        log("event alert: " .. msg)
                        pcall(function()
                            game:GetService("StarterGui"):SetCore("SendNotification", { Title = "Event", Text = msg, Duration = 10 })
                        end)
                        sendWebhook("Event: " .. msg)
                    end
                    if on and not eventWasOn[name] then
                        alert(name .. " is on now")
                    elseif not on and rec.s > now and rec.s - now <= 300 and not eventWarned[name .. rec.s] then
                        eventWarned[name .. rec.s] = true
                        alert(string.format("%s starts in %.0f min", name, (rec.s - now) / 60))
                    end
                end
                eventWasOn[name] = on
            end
        end
    end
    if not eventSeeded then
        eventSeeded = true
        local n = 0
        for _ in pairs(eventTimes) do n += 1 end
        table.sort(onNow)
        log("event alerts: watching " .. n .. " timed events. On right now: " .. (#onNow > 0 and table.concat(onNow, ", ") or "none"))
    end
end

-- Rod and bait switching. [RodsEquipment lines 40, 1933-1941; Baits lines 20, 254-262 | callsites6.txt 2026-12-04 | read from source]
-- Rod/Equip is a RemoteFunction called with the rod name. Bait/Equip is a RemoteEvent called with the bait name, or "None" to unequip.
-- The equipped ones are Stats.rod and Stats.bait StringValues in legacyLocalPlayerData.fetch(). Owned rods: DataController.PlayerDataReplicator
-- :TryIndex({ "Rods" }) (the game indexes { "Rods", <rodName>, "mode" }), assumed to be keyed by rod name.
Extra.GearSel = { rod = "", bait = "" }
local GearSel = Extra.GearSel
local function gearStats()
    local RS = game:GetService("ReplicatedStorage")
    local ok, stats = pcall(function() return require(RS.client.modules.legacyLocalPlayerData).fetch():FindFirstChild("Stats") end)
    return ok and stats or nil
end
function Extra.listGear()
    local RS = game:GetService("ReplicatedStorage")
    local stats = gearStats()
    local curRod = stats and stats:FindFirstChild("rod") and stats.rod.Value
    local curBait = stats and stats:FindFirstChild("bait") and stats.bait.Value
    log("gear: equipped rod = " .. tostring(curRod) .. ", equipped bait = " .. tostring(curBait))
    local ok, owned = pcall(function()
        return require(RS.client.legacyControllers.DataController).PlayerDataReplicator:TryIndex({ "Rods" })
    end)
    if ok and type(owned) == "table" then
        local names = {}
        for k in pairs(owned) do if type(k) == "string" then names[#names + 1] = k end end
        table.sort(names)
        log("gear: your rods (" .. #names .. "): " .. table.concat(names, ", "))
    else
        log("gear: could not read your owned rods (" .. tostring(owned) .. ")")
    end
    local ok2, lib = pcall(function() return require(RS.shared.modules.library.bait) end)
    if ok2 and type(lib) == "table" then
        local names = {}
        for k, v in pairs(lib) do if type(k) == "string" and type(v) == "table" then names[#names + 1] = k end end
        table.sort(names)
        log("gear: all bait names in the game (" .. #names .. "): " .. table.concat(names, ", "))
    end
end
-- Matches typed text to the real name ignoring case and extra spaces, so "fish head" finds "Fish Head". Returns the real name or the text.
local function exactName(text, list)
    local want = string.lower((string.gsub(text, "^%s*(.-)%s*$", "%1")))
    for _, n in ipairs(list) do if string.lower(n) == want then return n end end
    return text
end
local function ownedRodNames()
    local RS = game:GetService("ReplicatedStorage")
    local names = {}
    pcall(function()
        local owned = require(RS.client.legacyControllers.DataController).PlayerDataReplicator:TryIndex({ "Rods" })
        for k in pairs(owned) do if type(k) == "string" then names[#names + 1] = k end end
    end)
    return names
end
local function allBaitNames()
    local RS = game:GetService("ReplicatedStorage")
    local names = {}
    pcall(function()
        for k, v in pairs(require(RS.shared.modules.library.bait)) do if type(k) == "string" and type(v) == "table" then names[#names + 1] = k end end
    end)
    return names
end
function Extra.equipRod(name)
    name = exactName(name, ownedRodNames())
    if name == "" then log("gear: type a rod name first (press List Rod and Bait to see your rods)") return end
    local ok, res = callRemote("Function", "Rod/Equip", name)
    task.wait(0.5)
    local stats = gearStats()
    local cur = stats and stats:FindFirstChild("rod") and stats.rod.Value
    log("gear: Rod/Equip(" .. name .. ") -> " .. tostring(ok) .. ", " .. tostring(res) .. ", equipped rod is now " .. tostring(cur))
end
function Extra.equipBait(name)
    if string.lower(name) == "none" then name = "None" else name = exactName(name, allBaitNames()) end
    if name == "" then log("gear: type a bait name first (press List Rod and Bait to see the names)") return end
    local ok, res = callRemote("Event", "Bait/Equip", name)
    task.wait(0.5)
    local stats = gearStats()
    local cur = stats and stats:FindFirstChild("bait") and stats.bait.Value
    log("gear: Bait/Equip(" .. name .. ") -> " .. tostring(ok) .. ", equipped bait is now " .. tostring(cur)
        .. ((cur ~= name and name ~= "None") and ". It did not change: you probably do not own that bait, check the name with List Rod and Bait" or ""))
end

end -- do (events, gear)

local function moneyNow()
    if Cfg.Unset.money then return readNumberValue(Cfg.Unset.money) end
    -- best guess, NOT verified: a currency value under leaderstats
    local ls = LocalPlayer:FindFirstChild("leaderstats")
    for _, nm in ipairs({ "C$", "Money", "Coins", "Cash" }) do
        local v = ls and ls:FindFirstChild(nm)
        if v and (v:IsA("IntValue") or v:IsA("NumberValue")) then return v.Value end
    end
    return nil
end
Extra.moneyNow = moneyNow

local function trackerText()
    local mins = (os.clock() - Stats.startTime) / 60
    local perHour = mins > 0.1 and (Stats.caught / mins * 60) or 0
    local m = moneyNow()
    local earned = (m and Stats.startMoney) and (m - Stats.startMoney) or nil
    local money = earned and (" | +" .. tostring(earned)) or ""
    return string.format("%s | caught %d (%.0f/h)%s | best %s",
        sessionStatus(), Stats.caught, perHour, money, Stats.bestCatch)
end

local function historyText()
    if #History == 0 then return "no catches yet" end
    local lines = {}
    for i = 1, math.min(#History, 10) do
        lines[#lines + 1] = History[i].at .. "  " .. History[i].name
    end
    return table.concat(lines, "\n")
end

local function noteCatch(name)
    Stats.bestCatch = name
    Stats.caught += 1
    caughtUntil = os.clock() + 2
    table.insert(History, 1, { name = name, at = os.date("%H:%M:%S") })
    while #History > Cfg.HistoryMax do table.remove(History) end
    if State.CatchNotify then
        log("caught: " .. name)
        pcall(function()
            StarterGui:SetCore("SendNotification", { Title = "Caught", Text = name, Duration = 3 })
        end)
    end
    for _, kw in ipairs(Cfg.RareKeywords) do
        if string.find(name, kw, 1, true) then
            sendWebhook("Rare catch: " .. name)
            log("rare catch: " .. name)
            break
        end
    end
end

local function watchBackpackForCatches()
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    if not bp then return end
    bp.ChildAdded:Connect(function(item)
        if not Run.alive then return end
        if not item:IsA("Tool") or isRod(item) then return end
        noteCatch(item.Name)
    end)
end

--==================== GAME DUMP ====================
-- One button that reads what quests, rods and casting are built from and writes three text files to AMR/Fisch/:
--   game_dump_tree.txt     ReplicatedStorage tree, every remote object, every ProximityPrompt in Workspace (with position), the player's
--                          value objects and the top of PlayerGui
--   game_dump_hits.txt     every script line that mentions FishingRod/Cast, quest, Angler, Purchase, Rod/Equip or Daily, with context
--   game_dump_modules.txt  the full source of every module or script whose name says rod, quest, angler, shop, bait, item, npc or dialog
-- Read only: it decompiles and lists, nothing is fired or changed.
function Extra.dumpGame()
    if Extra.dumping then log("game dump: already running") return end
    if not (decompile and writefile) then log("game dump: this executor needs decompile and writefile") return end
    Extra.dumping = true
    log("game dump: started (decompile=" .. tostring(decompile ~= nil) .. ", writefile=" .. tostring(writefile ~= nil) .. ")")
    task.spawn(function()
        local ok, err = pcall(function()
            local function put(name, lines)
                if #lines == 0 then lines = { "-- nothing was collected for this file, see Dev > Logs" } end
                local text = table.concat(lines, "\n")
                if #text > 1800000 then text = string.sub(text, 1, 1800000) .. "\n-- cut at 1.8 MB" end
                local wok, werr = pcall(writefile, name, text)
                log("game dump: " .. name .. (wok and (" written, " .. #text .. " bytes") or (" write failed: " .. tostring(werr))))
            end
            local tree = {}
            local function add(s) tree[#tree + 1] = s end

            add("== ReplicatedStorage tree (depth 4) ==")
            local function walk(inst, depth, prefix)
                if depth > 4 or #tree > 8000 then return end
                for _, c in ipairs(inst:GetChildren()) do
                    add(prefix .. c.ClassName .. " " .. c.Name)
                    walk(c, depth + 1, prefix .. "  ")
                end
            end
            walk(RS, 1, "  ")

            add("")
            add("== remote objects in ReplicatedStorage ==")
            for i, d in ipairs(RS:GetDescendants()) do
                if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent") then
                    add(d.ClassName .. " " .. d:GetFullName())
                end
                if i % 3000 == 0 then task.wait() end
            end

            add("")
            add("== ProximityPrompts in Workspace: path | action | object | position ==")
            for i, d in ipairs(Workspace:GetDescendants()) do
                if d:IsA("ProximityPrompt") then
                    local pos = "?"
                    pcall(function()
                        local p = d.Parent
                        local v = p:IsA("BasePart") and p.Position or (p:IsA("Attachment") and p.WorldPosition) or nil
                        if not v and p:IsA("Model") then v = p:GetPivot().Position end
                        if v then pos = string.format("%.0f, %.0f, %.0f", v.X, v.Y, v.Z) end
                    end)
                    add(d:GetFullName() .. " | " .. d.ActionText .. " | " .. d.ObjectText .. " | " .. pos)
                end
                if i % 3000 == 0 then task.wait() end
            end

            add("")
            add("== value objects under the player ==")
            for _, d in ipairs(LocalPlayer:GetDescendants()) do
                if d:IsA("ValueBase") then add(d.ClassName .. " " .. d:GetFullName() .. " = " .. tostring(d.Value)) end
            end
            add("")
            add("== PlayerGui children ==")
            local pg = playerGui()
            if pg then for _, c in ipairs(pg:GetChildren()) do add(c.ClassName .. " " .. c.Name) end end
            put("game_dump_tree.txt", tree)

            local scripts = {}
            local function collect(root)
                if not root then return end
                for _, d in ipairs(root:GetDescendants()) do
                    if d:IsA("LocalScript") or d:IsA("ModuleScript") then scripts[#scripts + 1] = d end
                end
            end
            collect(RS)
            collect(LocalPlayer:FindFirstChild("PlayerScripts"))
            log("game dump: " .. #scripts .. " scripts to read, this takes a while")

            local kws = { "FishingRod/Cast", "Quest", "quest", "Angler", "Purchase", "Rod/Equip", "Daily" }
            local nameKeys = { "rod", "quest", "angler", "shop", "bait", "item", "npc", "dialog" }
            local hits, mods, modBytes = {}, {}, 0
            local okCount, failCount, firstFail = 0, 0, nil
            for i, s in ipairs(scripts) do
                if not Run.alive then return end
                local dok, src = pcall(decompile, s)
                if not (dok and type(src) == "string" and #src > 0) then
                    failCount += 1
                    firstFail = firstFail or (s:GetFullName() .. ": " .. tostring(src))
                else
                    okCount += 1
                end
                if dok and type(src) == "string" then
                    local lines = {}
                    for line in string.gmatch(src, "([^\n]*)\n?") do lines[#lines + 1] = line end
                    local keep, found = {}, 0
                    for li, line in ipairs(lines) do
                        for _, kw in ipairs(kws) do
                            if string.find(line, kw, 1, true) then
                                found += 1
                                if found <= 14 then
                                    for j = math.max(1, li - 10), math.min(#lines, li + 10) do keep[j] = true end
                                end
                                break
                            end
                        end
                    end
                    if found > 0 then
                        hits[#hits + 1] = "== " .. s:GetFullName() .. " == (" .. #lines .. " lines, " .. found .. " matching lines)"
                        local last = 0
                        for li = 1, #lines do
                            if keep[li] then
                                if last ~= 0 and li > last + 1 then hits[#hits + 1] = "   --" end
                                hits[#hits + 1] = string.format("%5d  %s", li, lines[li])
                                last = li
                            end
                        end
                        hits[#hits + 1] = ""
                    end
                    local lname = string.lower(s.Name)
                    for _, key in ipairs(nameKeys) do
                        if string.find(lname, key, 1, true) and modBytes < 1500000 then
                            modBytes += #src
                            mods[#mods + 1] = "==== " .. s:GetFullName() .. " ==== (" .. #lines .. " lines)"
                            mods[#mods + 1] = #src > 150000 and (string.sub(src, 1, 150000) .. "\n-- cut at 150 KB") or src
                            mods[#mods + 1] = ""
                            break
                        end
                    end
                end
                if i % 10 == 0 then
                    task.wait()
                    if i % 100 == 0 then log("game dump: read " .. i .. " of " .. #scripts .. " scripts") end
                end
            end
            log("game dump: decompile worked for " .. okCount .. " scripts, failed for " .. failCount
                .. (firstFail and (", first failure: " .. string.sub(firstFail, 1, 160)) or ""))
            table.insert(hits, 1, "-- decompiled " .. okCount .. " of " .. #scripts .. " scripts; " .. failCount .. " failed")
            table.insert(mods, 1, "-- decompiled " .. okCount .. " of " .. #scripts .. " scripts; " .. failCount .. " failed")
            put("game_dump_hits.txt", hits)
            put("game_dump_modules.txt", mods)
            log("game dump: done. Files are in AMR/Fisch/ in the executor workspace")
        end)
        Extra.dumping = false
        if not ok then log("game dump failed: " .. tostring(err)) end
    end)
end

-- Instant Cast: the game's own call, without the charge. [ReplicatedStorage.shared.modules.fishing.rodresources.rodClient, game_dump_cast.txt
-- line 28065: FishingRod/Cast:InvokeServer(math.clamp(power, 0, 100), perfect) with perfect = (96 - 2 * r <= power), r = random 1.5 .. 3.0, so
-- power 93 and up is perfect for every roll]. The client only starts a cast when the rod is not casted and its state is below Casting (4).
-- What the server checks beyond that is not known: a refusal shows in Dev > Instant as result=false/nil.
function Extra.instantCast()
    local rod = equippedRod()
    if not rod then return end
    local vals = rod:FindFirstChild("values")
    local st = vals and vals:FindFirstChild("state")
    local cst = vals and vals:FindFirstChild("casted")
    if (cst and cst.Value == true) or (st and type(st.Value) == "number" and st.Value >= 4) then
        trace("instant cast: the rod is busy (state " .. tostring(st and st.Value) .. "), waiting")
        lastCastAt = os.clock() - Cfg.CastStepSecs + 1.0
        return
    end
    local power = math.clamp(math.floor(Cfg.Cast.instantPower + 0.5), 1, 100)
    local perfect = power >= 93
    lastCastAt = os.clock()
    castingNow = true
    local ok, res = callRemote("Function", "FishingRod/Cast", power, perfect)
    castingNow = false
    trace(string.format("instant cast: power %d, perfect %s -> pcall=%s result=%s", power, tostring(perfect), tostring(ok), tostring(res)))
    if ok and res then
        Run.castMiss = 0
        lineOut = true
        lineOutAt = os.clock()
    else
        lineOut = false
        lastCastAt = os.clock() - Cfg.CastStepSecs + 1.0
    end
end

-- Names from the roulette pages (fisch-rods-roulette.html and fisch-roulette.html, the bestiary locations).
Extra.allRods = {
    "Abaia's Spite",
    "Abyssal Specter Rod",
    "Anchor & Chain",
    "Ancient Idol Rod",
    "Apollo's Sunshot",
    "Arctic Rod",
    "Auric Rod",
    "Aurora Rod",
    "Avalanche Rod",
    "Azure of Lagoon",
    "Bellona's Waraxe",
    "Blade of Glorp",
    "Blazebringer Rod",
    "Bloomspire: Blooming Splendor",
    "Bloomspire: Twisted Toxins",
    "Boreal Rod",
    "Breeze Caster",
    "Brine-Infused Rod",
    "Boom Ball",
    "Carbon Rod",
    "Carrot Rod",
    "Celestial Rod",
    "Cerulean Fang Rod",
    "Challengers Rod",
    "Champions Rod",
    "Chasm-Stalker",
    "Cinder Block Rod",
    "Coral Rod",
    "Cryolash Rod",
    "Crystalized Rod",
    "Cusk Purger",
    "Daybreaker Rod",
    "Dead Man's Rod",
    "Decayed Rod",
    "Depthseeker Rod",
    "Destiny Rod",
    "Dreambreaker",
    "Duskwire Rod",
    "Eidolon Rod",
    "Elder Mossripper",
    "Ethereal Prism Rod",
    "Evil Pitchfork",
    "Fabulous Rod",
    "Fallen Rod",
    "Fast Rod",
    "Firefly Rod",
    "Flimsy Rod",
    "Fortune Rod",
    "Free Spirit Rod",
    "Friendly Rod",
    "Frog Rod",
    "Fungal Rod",
    "Gardenkeeper Rod",
    "Great Dreamer Rod",
    "Great Rod of Oscar",
    "Hades' Soul-Scythe",
    "Heaven's Rod",
    "Ice Warpers Rod",
    "Igneous Rupturer",
    "Kings Rod",
    "Leviathan's Fang Rod",
    "Long Rod",
    "Lost Rod",
    "Lucid Rod",
    "Lucky Rod",
    "Luminescent Oath",
    "Luminous Rod",
    "Marrow Rod",
    "Magma Rod",
    "Magnet Rod",
    "Merlin Staff",
    "Meteoric Rod",
    "Midas Rod",
    "Mythical Rod",
    "Nico's Yarncaster Rod",
    "No-Life Rod",
    "Nocturnal Rod",
    "Olympian Godbreaker",
    "Onirifalx",
    "Phoenix Rod",
    "Pinion's Aria",
    "Plaguereaver",
    "Plastic Rod",
    "Poseidon Rod",
    "Poseidon's Lance",
    "Precision Rod",
    "Rainbow Cluster Rod",
    "Random Rod",
    "Rapid Rod",
    "Reinforced Rod",
    "Requiem Rod",
    "Resourceful Rod",
    "Riptide Rod",
    "Rod of the Depths",
    "Rod of the Eternal King",
    "Rod of the Exalted One",
    "Rod of the Forgotten Fang",
    "Rod of the Singularity",
    "Rod of the Zenith",
    "Ruinous Oath",
    "Scalding Hook",
    "Scarlet Spincaster",
    "Scavenger Rod",
    "Scurvy Rod",
    "Seasons Rod",
    "Seraphic Rod",
    "Spirit of the Forest",
    "Spiritbinder",
    "Splitbranch Twig",
    "Steady Rod",
    "Stellarwave Melody",
    "Stone Rod",
    "Summit Rod",
    "Sunken Rod",
    "Sweet-Stinger",
    "Tempest Rod",
    "Titanium Rod",
    "Thalassar Ruin",
    "Terrotrapper",
    "Tidemourner",
    "Toxic Spire Rod",
    "Toxinburst Rod",
    "Training Rod",
    "Tranquility Rod",
    "Treasure Rod",
    "Trident Rod",
    "Verdant Oath",
    "Verdant Shear Rod",
    "Vineweaver Rod",
    "Volcanic Rod",
    "Voyager Rod",
    "Wicked Fang Rod",
    "Wildflower Rod",
    "Wind Elemental",
    "Wisdom Rod",
    "Zeus Rod",
    "Zeus Thundermaul",
}
Extra.bestiary = {
    "Moosewood",
    "Roslit Bay",
    "Roslit Volcano",
    "Terrapin Island",
    "Snowcap Island",
    "Sunstone Island",
    "Mushgrove Swamp",
    "Carrot Garden",
    "Forsaken Shores",
    "Keeper's Altar",
    "Ancient Isle",
    "Ancient Archives",
    "Grand Reef",
    "Cursed Isle",
    "Treasure Island",
    "Castaway Cliffs",
    "The Arch",
    "Mineshaft",
    "The Ocean",
    "Blue Moon",
    "Atlantean Storm",
    "Atlantis",
    "Kraken Pool",
    "Ethereal Abyss",
    "Lost Jungle",
    "Living Garden",
    "Nectar Den",
    "Toxic Grove",
    "Snowburrow",
    "Boreal Pines",
    "Glacial Grotto",
    "Frigid Cavern",
    "Cryogenic Canal",
    "Overgrowth Caves",
    "Vertigo",
    "The Depths",
    "Crystal Cove",
    "Outer Deep",
    "Desolate Deep",
    "Brine Pool",
    "Luminescent Cavern",
    "Crimson Cavern",
    "Cultist Lair",
    "Volcanic Vents",
    "Challenger's Deep",
    "Abyssal Zenith",
    "Calm Zone",
    "Veil of the Forsaken",
    "Obsidian Trench",
    "Tidefall",
    "Coral Bastion",
    "Collapsed Ruins",
    "Crowned Ruins",
    "Sunken Reliquary",
    "Skycrest",
    "Above The Clouds",
    "Everturn Forest",
    "Drylands",
    "Scoria Reach",
    "Scoria Mines",
    "Astral Observatory",
    "Apollo's Song of Light",
    "Bellona's Frenzy of War",
    "Poseidon's Storm of Floods",
    "Zeus's Thunder of Chaos",
    "Hades' Underworld of Indefinite",
    "Olympian Fissure",
}

--==================== ESP, TAGS, UNSTUCK, NAMED DUMP ====================
-- Marianas Veil and other places that are not streamed in until you are near: the quests name them by CollectionService tags
-- (game_dump_hits.txt, QuestController / Quests.MarianasAwakening.Vaelor NavigationTargets). While the tagged object is loaded its position is saved
-- as the spot of the location with that name, so the teleport works from then on.
Extra.tagMap = {
    VolcanicVentsFishing = "Volcanic Vents", ChallengersDeepFishing = "Challenger's Deep", AbyssalZenithFishing = "Abyssal Zenith",
    CausticHallowFishing = "Caustic Hallow", TreasureIsland = "Treasure Island", IdolZone = "Idol Zone",
}
for _, nm in ipairs({ "Marianas Veil", "Caustic Hallow", "Idol Zone" }) do
    if not table.find(Extra.bestiary, nm) then Extra.bestiary[#Extra.bestiary + 1] = nm end
end
function Extra.scanTags()
    local CS = game:GetService("CollectionService")
    local added = 0
    for tag, name in pairs(Extra.tagMap) do
        local key = "   # " .. name
        if not Extra.spots[key] then
            local okT, list = pcall(function() return CS:GetTagged(tag) end)
            local inst = okT and type(list) == "table" and list[1] or nil
            local pos = nil
            if inst then
                pcall(function()
                    if inst:IsA("BasePart") then pos = inst.Position
                    elseif inst:IsA("Attachment") then pos = inst.WorldPosition
                    elseif inst:IsA("Model") then pos = inst:GetPivot().Position end
                end)
            end
            if pos then
                Extra.spots[key] = { pos.X, pos.Y, pos.Z }
                added += 1
                log(string.format("location %s found by tag %s at Vector3.new(%.0f, %.0f, %.0f), spot saved", name, tag, pos.X, pos.Y, pos.Z))
            end
        end
    end
    if added > 0 then Extra.persistSpots() end
    return added
end

-- Unstuck: a ray from high above the character finds the surface over it. From inside a texture that is the top of it, from under the map
-- it is the ground. Last safe spot: the last place the character stood on something.
function Extra.unstuck()
    local r = root()
    if not r or Teleporting then return end
    local hit = groundRay(r.Position.X, r.Position.Y + 500, r.Position.Z)
    if not hit then log("unstuck: no surface found above or under you") return end
    r.AssemblyLinearVelocity = Vector3.zero
    r.CFrame = CFrame.new(hit.Position + Vector3.new(0, 4, 0))
    log(string.format("unstuck: put you on %s at Y %.0f", hit.Material.Name, hit.Position.Y))
end
function Extra.trackSafe()
    local r, c = root(), character()
    local hum = c and c:FindFirstChildOfClass("Humanoid")
    if r and hum and not Teleporting and hum.FloorMaterial ~= Enum.Material.Air then Extra.lastSafe = r.CFrame end
end
function Extra.goLastSafe()
    local r = root()
    if not (r and Extra.lastSafe) or Teleporting then log("last safe spot: nothing recorded yet") return end
    r.AssemblyLinearVelocity = Vector3.zero
    r.CFrame = Extra.lastSafe
    log("went back to the last safe spot")
end

-- Player ESP and Event ESP: a highlight and a name tag per player, a tag over every fishing zone that looks like an event. NOT verified: that an
-- event zone is only present in the zones folder while the event runs (the zones file shows event names too, e.g. Megalodon Default).
Extra.esp = { players = {}, events = {} }
local function espDestroy(o)
    if not o then return end
    if o.hl then pcall(function() o.hl:Destroy() end) end
    if o.gui then pcall(function() o.gui:Destroy() end) end
end
local function espTag(adornee, parent, w, h, offsetY)
    local gui = Instance.new("BillboardGui")
    gui.AlwaysOnTop = true
    gui.Size = UDim2.fromOffset(w, h)
    gui.StudsOffset = Vector3.new(0, offsetY, 0)
    gui.Adornee = adornee
    gui.Parent = parent
    local lab = Instance.new("TextLabel")
    lab.Size = UDim2.new(1, 0, 1, 0)
    lab.BackgroundTransparency = 1
    lab.TextStrokeTransparency = 0.4
    lab.TextSize = 13
    lab.FontFace = Library.Scheme.Font
    lab.TextColor3 = Library.Scheme.FontColor
    lab.Parent = gui
    return gui, lab
end
function Extra.espClear()
    for p, o in pairs(Extra.esp.players) do espDestroy(o) Extra.esp.players[p] = nil end
    for k, o in pairs(Extra.esp.events) do espDestroy(o) Extra.esp.events[k] = nil end
end
function Extra.espTick()
    local E, parent = Extra.esp, Library.ScreenGui
    local myRoot = root()
    if not parent then return end
    if State.PlayerEsp and myRoot then
        local seen = {}
        for _, p in ipairs(Players:GetPlayers()) do
            local c = p ~= LocalPlayer and p.Character or nil
            local r = c and c:FindFirstChild("HumanoidRootPart")
            if r then
                local d = (r.Position - myRoot.Position).Magnitude
                if d <= Cfg.Esp.maxDist then
                    seen[p] = true
                    local o = E.players[p]
                    if not o or o.char ~= c or not o.gui.Parent then
                        espDestroy(o)
                        o = { char = c }
                        o.hl = Instance.new("Highlight")
                        o.hl.Adornee = c
                        o.hl.FillColor = Library.Scheme.AccentColor
                        o.hl.FillTransparency = 0.7
                        o.hl.OutlineColor = Library.Scheme.AccentColor
                        o.hl.Parent = parent
                        o.gui, o.label = espTag(r, parent, 170, 34, 3.6)
                        E.players[p] = o
                    end
                    local hum = c:FindFirstChildOfClass("Humanoid")
                    local text = p.DisplayName
                    if State.EspHealth and hum then text = text .. string.format("  %d/%d HP", hum.Health, hum.MaxHealth) end
                    o.label.Text = text .. string.format("\n%d studs", d)
                end
            end
        end
        for p, o in pairs(E.players) do
            if not seen[p] then espDestroy(o) E.players[p] = nil end
        end
    else
        for p, o in pairs(E.players) do espDestroy(o) E.players[p] = nil end
    end
    if State.EventEsp then
        local folder = resolve(Workspace, Cfg.Zones.path)
        local words = {}
        for w in string.gmatch(string.lower(Cfg.Esp.events), "[^,]+") do
            w = string.gsub(w, "^%s+", "")
            w = string.gsub(w, "%s+$", "")
            if w ~= "" then words[#words + 1] = w end
        end
        local seen = {}
        if folder then
            for _, z in ipairs(folder:GetChildren()) do
                if z:IsA("BasePart") then
                    local lname, hit = string.lower(z.Name), false
                    for _, w in ipairs(words) do
                        if string.find(lname, w, 1, true) then hit = true break end
                    end
                    if hit then
                        seen[z] = true
                        local o = E.events[z]
                        if not o or not o.gui.Parent then
                            espDestroy(o)
                            o = {}
                            o.gui, o.label = espTag(z, parent, 220, 40, 0)
                            o.label.TextColor3 = Library.Scheme.AccentColor
                            E.events[z] = o
                        end
                        local d = myRoot and (z.Position - myRoot.Position).Magnitude or 0
                        o.label.Text = string.format("[EVENT] %s\n%d studs", z.Name, d)
                    end
                end
            end
        end
        for z, o in pairs(E.events) do
            if not seen[z] then espDestroy(o) E.events[z] = nil end
        end
    else
        for z, o in pairs(E.events) do espDestroy(o) E.events[z] = nil end
    end
end

-- Dump scripts by name: the full source of every script or module whose full name contains one of the words (comma separated), written to
-- game_dump_named.txt. For code that the other dumps did not reach (treasure, chests, events ...).
function Extra.dumpNamed(words)
    if Extra.dumpingNamed then return end
    if not (decompile and writefile) then log("named dump: this executor needs decompile and writefile") return end
    local list = {}
    for w in string.gmatch(string.lower(tostring(words)), "[^,]+") do
        w = string.gsub(w, "^%s+", "")
        w = string.gsub(w, "%s+$", "")
        if w ~= "" then list[#list + 1] = w end
    end
    if #list == 0 then log("named dump: type at least one word") return end
    Extra.dumpingNamed = true
    log("named dump: started for " .. table.concat(list, ", "))
    task.spawn(function()
        local ok, err = pcall(function()
            local out, total, n = {}, 0, 0
            for _, rootInst in ipairs({ RS, LocalPlayer:FindFirstChild("PlayerScripts"), game:GetService("StarterPlayer") }) do
                for i, d in ipairs(rootInst:GetDescendants()) do
                    if d:IsA("LocalScript") or d:IsA("ModuleScript") or d:IsA("Script") then
                        local full = d:GetFullName()
                        local lfull = string.lower(full)
                        for _, w in ipairs(list) do
                            if string.find(lfull, w, 1, true) then
                                local dok, src = pcall(decompile, d)
                                if dok and type(src) == "string" and total < 3000000 then
                                    if #src > 300000 then src = string.sub(src, 1, 300000) .. "\n-- cut at 300 KB" end
                                    total += #src
                                    n += 1
                                    out[#out + 1] = "==== " .. full .. " ====\n" .. src .. "\n"
                                end
                                break
                            end
                        end
                    end
                    if i % 1500 == 0 then task.wait() end
                end
            end
            if #out == 0 then out[1] = "-- nothing matched or decompile failed" end
            writefile("game_dump_named.txt", table.concat(out, "\n"))
            log("named dump: " .. n .. " scripts, " .. total .. " bytes written to AMR/Fisch/game_dump_named.txt")
        end)
        Extra.dumpingNamed = false
        if not ok then log("named dump failed: " .. tostring(err)) end
    end)
end

--==================== WORLD SPOTS, EVENT ZONES, INSTANT BOBBER ====================
-- The game keeps its own list of teleport spots, NPCs and interactables in Workspace.world (spawns.TpSpots, npcs, interactables). Reading them
-- gives the position of every island spawn, NPC and interactable that the server has sent to this client. Every reading is saved to
-- fisch_world.json, so what has once been seen stays in the list. NOT verified: that these folders are sent in full from anywhere on the map
-- (with streaming they may only fill up as you travel); the idea comes from how another hub lists islands (Speed Hub X).
Extra.worldCache = { spawns = {}, npcs = {}, interactables = {} }
do
    local okr, raw = pcall(function() return isfile and isfile("fisch_world.json") and readfile("fisch_world.json") end)
    if okr and type(raw) == "string" then
        local okd, d = pcall(function() return HttpService:JSONDecode(raw) end)
        if okd and type(d) == "table" then
            for k in pairs(Extra.worldCache) do if type(d[k]) == "table" then Extra.worldCache[k] = d[k] end end
        end
    end
end
function Extra.readWorld()
    local world = Workspace:FindFirstChild("world")
    if not world then return 0 end
    local added = 0
    local function take(kind, folder)
        if not folder then return end
        local okc, kids = pcall(function() return folder:GetChildren() end)
        if not okc or type(kids) ~= "table" then return end
        for _, c in ipairs(kids) do
            local pos = nil
            pcall(function()
                if c:IsA("BasePart") then pos = c.Position
                elseif c:IsA("Model") then pos = c:GetPivot().Position end
            end)
            if pos then
                local old = Extra.worldCache[kind][c.Name]
                if not old then added += 1 end
                Extra.worldCache[kind][c.Name] = { pos.X, pos.Y, pos.Z }
            end
        end
    end
    local spawns = world:FindFirstChild("spawns")
    take("spawns", spawns and spawns:FindFirstChild("TpSpots"))
    take("npcs", world:FindFirstChild("npcs"))
    take("interactables", world:FindFirstChild("interactables"))
    if added > 0 then
        if writefile then pcall(writefile, "fisch_world.json", HttpService:JSONEncode(Extra.worldCache)) end
        log("world spots: " .. added .. " new locations read from Workspace.world")
    end
    return added
end

-- Zone event names (a fishing zone shows up under these names while the event is on); list from the Speed Hub X teleport menu.
Extra.eventZones = {
    "Whale Shark",
    "Great White Shark",
    "Great Hammerhead Shark",
    "Megalodon Default",
    "Megalodon Ancient",
    "The Depths - Serpent",
    "Orcas Pool",
    "Ancient Orcas Pool",
    "Forsaken Veil - Scylla",
    "Whales Pool",
    "Octophant Pool Without Elephant",
    "Octophant Pool With Elephant",
    "Animal Pool",
    "LEGO",
    "LEGO - Studolodon",
    "Sea Leviathan Pool",
    "Colossal Blue Dragon",
    "Colossal Ancient Dragon",
    "Colossal Ethereal Dragon",
    "Frostwyrm Hunt",
    "Cursed Isle",
    "Bloop Fish",
    "Baby Bloop Fish",
    "Plesiosaur Hunt",
    "Pliosaur Hunt",
    "Goldwraith Hunt",
    "Reef Titan Hunt",
    "Sunken Reliquary",
    "Omnithal Hunt",
    "Sweet Stream",
    "MossjawHunt",
    "Skeletal Leviathan Hunt",
    "Wyvern Hunt",
    "Rotbloom Hunt",
    "Flower Guardian Hunt",
    "Toxic Boil",
    "Dreadfin Hunt",
    "Atlantean Storm",
    "Tidecrasher Archon Hunt",
    "Helios Ray Hunt",
    "Styx Angler Hunt",
    "Legionnaire Lamprey Hunt",
    "Kerauno Wyrm Pool",
    "Olympian Devil Hunt",
    "Enchanted Crevice",
    "Megamouth Hunt",
    "Humpback Whale Pool",
}

-- Instant Bobber (EXPERIMENTAL, not verified in game): the bobber part is thrown in an arc after the cast. When it first appears, the landing
-- point is worked out from its position and velocity (gravity only, water found with a ray) and the bobber is put there at once, so the
-- fishing zone it lands in stays the same. If the server owns the bobber the move will not hold; Dev > Instant shows where it ended up.
function Extra.bobberTick()
    if not State.InstantBobber then return end
    local rod = equippedRod()
    local b = rod and rod:FindFirstChild("bobber")
    if not (b and b:IsA("BasePart")) then return end
    local v, p = b.AssemblyLinearVelocity, b.Position
    local speed = v.Magnitude
    -- the bobber part rests on the rod all the time (the log of the first version said "already still" at every look): a throw is when it
    -- speeds up, and one throw is handled once
    if Extra.bobHandled then
        if speed < 1 and os.clock() - (Extra.bobHandledAt or 0) > 2 then Extra.bobHandled = false end
        return
    end
    if speed < 8 then return end
    Extra.bobHandled, Extra.bobHandledAt = true, os.clock()
    local g = Workspace.Gravity
    local yw, t = p.Y - 15, 0
    for _ = 1, 4 do
        local disc = v.Y * v.Y - 2 * g * (yw - p.Y)
        if disc < 0 then trace("instant bobber: no landing point found") return end
        t = (v.Y + math.sqrt(disc)) / g
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = { character(), b.Parent }
        rp.IgnoreWater = false
        local hit = Workspace:Raycast(Vector3.new(p.X + v.X * t, p.Y + 300, p.Z + v.Z * t), Vector3.new(0, -900, 0), rp)
        if hit then yw = hit.Position.Y end
    end
    local lx, lz = p.X + v.X * t, p.Z + v.Z * t
    b.AssemblyLinearVelocity = Vector3.zero
    b.CFrame = CFrame.new(lx, yw + 0.4, lz)
    trace(string.format("instant bobber: thrown at %.0f studs/s, moved from Vector3.new(%.0f, %.0f, %.0f) to the landing point Vector3.new(%.0f, %.0f, %.0f), %.2f s of flight skipped",
        speed, p.X, p.Y, p.Z, lx, yw + 0.4, lz, t))
    task.delay(0.6, function()
        if b.Parent then
            trace(string.format("instant bobber: 0.6 s later the bobber is at Vector3.new(%.0f, %.0f, %.0f)", b.Position.X, b.Position.Y, b.Position.Z))
        end
    end)
end

--==================== WEB SPOTS, TREASURE, SAFE MODE ====================
-- Locations from public guides (beebom.com/all-fisch-locations, progameguides.com Mariana's Veil guide, destructoid, gameleap, droidgamers,
-- fischipedia.org; read in Dec 2026).
-- The Y values are rough, so the landing looks for ground within 150 studs of the given height and takes the highest. NOT verified in game.
Extra.webSpots = {
    { "Ancient Isle", 5833, 125, 401 },
    { "Atlantis", -4300, -580, 1800 },
    { "Boreal Pines", 21400, 135, 4123 },
    { "Castaway Cliffs", 690, 135, -1693 },
    { "Cursed Isle (fog nights only)", 1860, 135, 1210 },
    { "Desolate Deep", -790, 125, -3100 },
    { "Drylands", -6200, 180, -1500 },
    { "Everturn Forest", 2365, 130, -2330 },
    { "Forsaken Shores", -2425, 135, 1555 },
    { "Grand Reef", -3530, 130, 550 },
    { "Lost Jungle", -2680, 154, -2078 },
    { "Mariana's Veil", -1500, 125, 530 },
    { "Moosewood", 350, 135, 250 },
    { "Mushgrove Swamp", 2425, 130, -670 },
    { "Northern Expedition", 20000, 133, 5300 },
    { "Roslit Bay", -1450, 135, 750 },
    { "Scoria Reach", -4781, 138, -1378 },
    { "Snowcap Island", 2600, 150, 2400 },
    { "Statue of Sovereignty", 20, 160, -1040 },
    { "Sunstone Island", -935, 130, -1105 },
    { "Terrapin Island", -200, 130, 1925 },
    { "The Deep", -194, 130, -4669 },
    { "Tidefall", 3223, 130, 850 },
    { "Trade Plaza", 535, 82, 775 },
    { "Treasure Island", 8582, 175, -17304 },
    { "Vertigo", -110, -515, 1040 },
    { "Wrath of Olympus", -4265, -1117, 1825 },
    { "Dr. Glimmerfin platform (Roslit)", -1320, 130, 300 },
    { "Marianas: Volcanic Vents entrance", -2740, -2320, 860 },
    { "Marianas: Challenger's Deep entrance", -2630, -3830, 750 },
    { "Marianas: Calm Zone", -5370, -7390, 400 },
    { "Marianas: Veil of the Forsaken", -4360, -11170, 3710 },
    { "Marianas: Ice Fishing Cave", 740, -3350, -1530 },
    { "Marianas: Volcanic Rod spot", -3170, -2030, 4020 },
    { "Harvesters Spike", -1260, 135, 1550 },
    { "The Arch", 1100, 130, -1250 },
    { "Birch Cay", 1650, 130, -2350 },
    { "Haddock Rock", -500, 125, -505 },
    { "Earmark Island", 1200, 130, 530 },
    { "Above The Clouds", 1450, 2600, -1725 },
    { "Azure Lagoon", 1310, 80, 2113 },
    { "Underground Music Venue", 2015, -645, 2460 },
    { "Ancient Archives cave", 5870, 160, 415 },
    { "Ancient Isle merchant", 6077, 195, 306 },
    { "Phoenix Rod cave (Ancient Isle)", 5950, 270, 890 },
    { "Stone Rod (Ancient Isle)", 5500, 145, -315 },
    { "Snowburrow entrance", 2860, 41, 2556 },
    { "Carrot Garden entrance", 2675, 130, -642 },
    { "Jack Marrow and Sunken Rod (Mushgrove)", 2444, 130, -680 },
    { "Forsaken Shores dock", -2485, 133, 1562 },
    { "Moosewood dock", 360, 133, 264 },
    { "Snowcap Island docks", 2612, 135, 2397 },
    { "Shady Bazaar (event only)", 105, 125, 265 },
    { "Keepers Altar (Kings Rod)", 1375, -805, -300 },
    { "Moosewood Lantern Keeper", 655, 165, 260 },
    { "Moosewood leaderboards", 385, 135, 280 },
}

-- Treasure maps: [client/legacyControllers/TreasureController, game_dump_named.txt] Inventory items named "Treasure Map" carry sub = {x, y, z,
-- Repaired}. Once Repaired the game spawns a chest model at x, y, z in Workspace.world.chests, and the chest's prompt does
-- ReplicatedStorage.events.open_treasure:FireServer(id), where id is the inventory key of the map. That is the call made here.
-- How a map gets repaired is not known yet (nothing in the dumps), so unrepaired maps are only reported.
function Extra.inventory()
    local ok, inv = pcall(function()
        return require(RS.client.legacyControllers.DataController).InventoryReplicator:TryIndex({ "Inventory" })
    end)
    if ok and type(inv) == "table" then return inv end
    return nil
end
function Extra.waitTeleport(secs)
    local t0 = os.clock()
    task.wait(0.1)
    while Teleporting and os.clock() - t0 < secs do task.wait(0.05) end
end
function Extra.treasureRun()
    if Extra.treasureBusy then return end
    Extra.treasureBusy = true
    local ok, err = pcall(function()
        local inv = Extra.inventory()
        if not inv then
            if not Extra.invWarned then Extra.invWarned = true log("treasure: the inventory data could not be read") end
            return
        end
        local chestsFolder = Workspace:FindFirstChild("world") and Workspace.world:FindFirstChild("chests") or nil
        Extra.summarizeMaps(inv)
        local ev = RS:FindFirstChild("events")
        ev = ev and ev:FindFirstChild("open_treasure")
        Extra.reported = Extra.reported or {}
        if State.AutoTreasure then
            for id, item in pairs(inv) do
                if not Run.alive or not State.AutoTreasure then break end
                if type(item) == "table" and item.name == "Treasure Map" and type(item.sub) == "table" then
                    local sub = item.sub
                    Extra.openedAt = Extra.openedAt or {}
                    if sub.Repaired and type(sub.x) == "number" and os.clock() - (Extra.openedAt[id] or -1000) < 90 then
                        -- opened a moment ago: the map should be gone from the inventory soon, do not fire again
                    elseif sub.Repaired and type(sub.x) == "number" then
                        Extra.openedAt[id] = os.clock()
                        log(string.format("treasure: map %s is repaired, going to Vector3.new(%.0f, %.0f, %.0f)", tostring(id), sub.x, sub.y, sub.z))
                        Extra.landAt("Treasure chest", Vector3.new(sub.x, sub.y, sub.z), false, 80)
                        Extra.waitTeleport(40)
                        local seen, t0 = false, os.clock()
                        while os.clock() - t0 < 6 and not seen do
                            for _, c in ipairs(Extra.chestList()) do
                                if c:GetAttribute("id") == id then seen = true break end
                            end
                            if not seen then task.wait(0.3) end
                        end
                        if ev then
                            ev:FireServer(id)
                            log("treasure: open_treasure fired for map " .. tostring(id) .. (seen and " (chest was in the world)" or " (chest not seen in the world)"))
                        else
                            log("treasure: ReplicatedStorage.events.open_treasure was not found")
                        end
                        task.wait(2)
                    elseif not sub.Repaired and not Extra.reported[id] then
                        Extra.reported[id] = true
                        log("treasure: map " .. tostring(id) .. " is not repaired (Repaired=false), skipped. How a map gets repaired is not in the dumps yet: run Dump Scripts By Name with: map, marrow, jack, repair")
                    end
                end
            end
        end
        -- other chests lying in the world (sunken chests are expected to appear here: NOT verified): go to each and trigger its prompt
        if State.AutoWorldChests and not fireproximityprompt then
            if not Extra.noPromptWarned then Extra.noPromptWarned = true log("chests: this executor has no fireproximityprompt, world chests cannot be opened") end
        end
        if State.AutoWorldChests and fireproximityprompt then
            Extra.chestDone = Extra.chestDone or {}
            local chests = Extra.chestList()
            if #chests ~= Extra.lastChestCount then
                Extra.lastChestCount = #chests
                log("chests: " .. #chests .. " chest(s) in Workspace.world.chests / ActiveChestsFolder")
            end
            for _, c in ipairs(chests) do
                if not Run.alive or not State.AutoWorldChests then break end
                local mine = c:GetAttribute("id") ~= nil and inv[c:GetAttribute("id")] ~= nil
                local prompt = c:FindFirstChildWhichIsA("ProximityPrompt", true)
                if prompt and not prompt.Enabled and not Extra.chestDone[c] and not Extra.disabledLogged then
                    Extra.disabledLogged = true
                    log("chests: found chest prompts that are disabled (" .. c:GetFullName() .. "), they are skipped until the game enables them")
                end
                if prompt and prompt.Enabled and not mine and not Extra.chestDone[c] and c:GetAttribute("Opened") ~= true then
                    Extra.chestDone[c] = true
                    local pos = c:GetPivot().Position
                    log(string.format("chests: going to %s at Vector3.new(%.0f, %.0f, %.0f)", c.Name, pos.X, pos.Y, pos.Z))
                    Extra.landAt(c.Name, pos, false, 60)
                    Extra.waitTeleport(40)
                    pcall(fireproximityprompt, prompt)
                    log("chests: prompt fired for " .. c.Name)
                    task.wait(2)
                end
            end
        end
    end)
    Extra.treasureBusy = false
    if not ok then log("treasure run failed: " .. tostring(err)) end
end

-- Chest folders: the game keeps spawned chests in Workspace.world.chests, and the dump also shows Workspace.world.ActiveChestsFolder.
-- Which one holds sunken chests is NOT confirmed, so both are read (models, or parts, that carry a ProximityPrompt).
function Extra.chestList()
    local out, seen = {}, {}
    local world = Workspace:FindFirstChild("world")
    if not world then return out end
    local f = world:FindFirstChild("chests")
    if f then
        for _, c in ipairs(f:GetChildren()) do
            if not seen[c] and (c:IsA("Model") or c:IsA("BasePart")) then seen[c] = true out[#out + 1] = c end
        end
    end
    -- ActiveChestsFolder (chests_probe.txt): Pad > Chests > "Normal" models, each with a ProximityPrompt "Open" that was disabled when probed
    local af = world:FindFirstChild("ActiveChestsFolder")
    if af then
        for _, d in ipairs(af:GetDescendants()) do
            if d:IsA("ProximityPrompt") then
                local m = d:FindFirstAncestorOfClass("Model")
                if m and not seen[m] then seen[m] = true out[#out + 1] = m end
            end
        end
    end
    return out
end

-- one line in the log whenever the number of Treasure Maps or repaired ones changes (before, nothing was said when no map was found)
function Extra.summarizeMaps(inv)
    local total, repaired = 0, 0
    for _, item in pairs(inv) do
        if type(item) == "table" and type(item.name) == "string" and string.find(string.lower(item.name), "treasure map", 1, true) then
            total += 1
            if type(item.sub) == "table" and item.sub.Repaired then repaired += 1 end
        end
    end
    local key = total .. "/" .. repaired
    if key ~= Extra.mapKey then
        Extra.mapKey = key
        log(string.format("treasure: %d treasure map(s) in the inventory, %d repaired", total, repaired))
    end
end

-- Dump Chests: what the chest code can build on. Writes chests_probe.txt: the chest folders with every child, prompt and attribute,
-- the chest spawn points, every inventory entry that looks like a map, key or chest (all fields), and every remote or tagged object
-- with treasure/chest in its name. Run it with a map in the inventory (repaired or not) and, if you can, next to a sunken chest.
function Extra.dumpChests()
    if Extra.dumpingChests then return end
    if not writefile then log("chest dump: this executor has no writefile") return end
    Extra.dumpingChests = true
    task.spawn(function()
        local ok, err = pcall(function()
            local out = {}
            local function add(s) out[#out + 1] = s end
            local function fmt(v, depth)
                depth = depth or 0
                if type(v) == "table" then
                    if depth > 2 then return "{...}" end
                    local parts, n = {}, 0
                    for k, x in pairs(v) do
                        n += 1
                        if n > 25 then parts[#parts + 1] = "..." break end
                        parts[#parts + 1] = tostring(k) .. "=" .. fmt(x, depth + 1)
                    end
                    return "{" .. table.concat(parts, ", ") .. "}"
                end
                return tostring(v)
            end
            local function describe(i, indent)
                local pos = ""
                pcall(function()
                    if i:IsA("BasePart") then pos = tostring(i.Position) elseif i:IsA("Model") then pos = tostring(i:GetPivot().Position) end
                end)
                add(indent .. i.ClassName .. " " .. i.Name .. "  " .. pos)
                for k, v in pairs(i:GetAttributes()) do add(indent .. "    attr " .. tostring(k) .. " = " .. tostring(v)) end
                if i:IsA("ProximityPrompt") then add(indent .. "    prompt action=" .. i.ActionText .. " object=" .. i.ObjectText .. " enabled=" .. tostring(i.Enabled)) end
            end
            local world = Workspace:FindFirstChild("world")
            for _, name in ipairs({ "chests", "ActiveChestsFolder", "chestspawns", "interactables" }) do
                local f = world and world:FindFirstChild(name)
                add("== Workspace.world." .. name .. (f and "" or " (not found)") .. " ==")
                if f then
                    local n = 0
                    for _, c in ipairs(f:GetDescendants()) do
                        n += 1
                        if n > 400 then add("... cut at 400") break end
                        if name ~= "interactables" or string.find(string.lower(c.Name), "chest", 1, true) or c:IsA("ProximityPrompt") then describe(c, "  ") end
                    end
                end
                add("")
            end
            add("== inventory entries that look like maps, keys or chests ==")
            local inv = Extra.inventory()
            if inv then
                for id, item in pairs(inv) do
                    local name = type(item) == "table" and tostring(item.name or "") or ""
                    local l = string.lower(name)
                    if string.find(l, "map", 1, true) or string.find(l, "chest", 1, true) or string.find(l, "treasure", 1, true) or string.find(l, "key", 1, true) or string.find(l, "sunken", 1, true) then
                        add(tostring(id) .. " = " .. fmt(item))
                    end
                end
            else
                add("(inventory could not be read)")
            end
            add("")
            add("== remotes with treasure or chest in the name ==")
            for _, d in ipairs(RS:GetDescendants()) do
                if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
                    local l = string.lower(d.Name)
                    if string.find(l, "treasure", 1, true) or string.find(l, "chest", 1, true) or string.find(l, "sunken", 1, true) then add(d.ClassName .. " " .. d:GetFullName()) end
                end
            end
            add("")
            add("== scripts with treasure or chest in the name ==")
            for _, rootInst in ipairs({ RS, LocalPlayer:FindFirstChild("PlayerScripts") }) do
                for _, d in ipairs(rootInst:GetDescendants()) do
                    if d:IsA("LocalScript") or d:IsA("ModuleScript") then
                        local l = string.lower(d:GetFullName())
                        if string.find(l, "treasure", 1, true) or string.find(l, "chest", 1, true) then
                            add("==== " .. d:GetFullName() .. " ====")
                            if decompile then
                                local dok, src = pcall(decompile, d)
                                add(dok and type(src) == "string" and string.sub(src, 1, 120000) or "-- decompile failed")
                            end
                        end
                    end
                end
            end
            writefile("chests_probe.txt", table.concat(out, "\n"))
            log("chest dump: written to AMR/Fisch/chests_probe.txt")
        end)
        Extra.dumpingChests = false
        if not ok then log("chest dump failed: " .. tostring(err)) end
    end)
end

--==================== TREASURE APPRAISER MENU (EventAppraise) ====================
-- What the dumps show: the menu is ReplicatedStorage.client.modules.ui.EventAppraise (it uses PlayerGui.EventAppraise.EventAppraise) with
-- a shared module ReplicatedStorage.shared.modules.EventAppraise, and these remotes under ReplicatedStorage.packages.Net:
--   RE/EventAppraiseService/RequestAppraiseUI, StartAppraise, CancelAppraise, TakeNow (cash out), Complete, RF/EventAppraiseService/SelectIndex.
-- NOT in the dumps: the source of the menu, so it is NOT known whether the client ever receives the multipliers of the cells you have not
-- picked. If the server keeps them secret, no client code can show them. Dump Appraiser Menu writes the source and the GUI tree so this can be read.
function Extra.fmt(v, depth)
    depth = depth or 0
    local t = typeof(v)
    if t == "table" then
        if depth > 3 then return "{...}" end
        local parts, n = {}, 0
        for k, x in pairs(v) do
            n += 1
            if n > 60 then parts[#parts + 1] = "..." break end
            parts[#parts + 1] = tostring(k) .. "=" .. Extra.fmt(x, depth + 1)
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    elseif t == "string" then
        return string.format("%q", v)
    end
    return tostring(v)
end

Extra.appraiserEvents = { "Complete", "RequestAppraiseUI", "StartAppraise", "CancelAppraise", "TakeNow" }
function Extra.appraiserHook()
    if Extra.appraiserHooked then return end
    local pk = RS:FindFirstChild("packages")
    local net = pk and pk:FindFirstChild("Net")
    if not net then log("appraiser: ReplicatedStorage.packages.Net not found") return end
    local n = 0
    for _, name in ipairs(Extra.appraiserEvents) do
        local r = net:FindFirstChild("RE/EventAppraiseService/" .. name)
        if r and r:IsA("RemoteEvent") then
            n += 1
            r.OnClientEvent:Connect(function(...)
                if not State.AppraiserLog then return end
                local args = table.pack(...)
                local parts = {}
                for i = 1, args.n do parts[i] = Extra.fmt(args[i]) end
                log("appraiser server -> client " .. name .. "(" .. table.concat(parts, ", ") .. ")")
            end)
        end
    end
    Extra.appraiserHooked = true
    log("appraiser: listening to " .. n .. " of " .. #Extra.appraiserEvents .. " server events")
end

function Extra.dumpAppraiser()
    if Extra.dumpingAppraiser then return end
    if not writefile then log("appraiser dump: this executor has no writefile") return end
    Extra.dumpingAppraiser = true
    task.spawn(function()
        local ok, err = pcall(function()
            local out = {}
            local function add(s2) out[#out + 1] = s2 end
            -- 1. source of every script whose path mentions eventappraise
            add("== scripts with eventappraise in the path ==")
            local found = 0
            for _, rootInst in ipairs({ RS, LocalPlayer:FindFirstChild("PlayerScripts"), LocalPlayer:FindFirstChild("PlayerGui") }) do
                if rootInst then
                    for i, d in ipairs(rootInst:GetDescendants()) do
                        if (d:IsA("LocalScript") or d:IsA("ModuleScript") or d:IsA("Script")) and string.find(string.lower(d:GetFullName()), "eventappraise", 1, true) then
                            found += 1
                            add("==== " .. d:GetFullName() .. " (" .. d.ClassName .. ") ====")
                            if decompile then
                                local dok, src = pcall(decompile, d)
                                add(dok and type(src) == "string" and string.sub(src, 1, 300000) or ("-- decompile failed: " .. tostring(src)))
                            else
                                add("-- this executor has no decompile")
                            end
                        end
                        if i % 1500 == 0 then task.wait() end
                    end
                end
            end
            add("(" .. found .. " script(s))")
            add("")
            -- 2. the data of the shared module, if it can be required (keys, types, short values)
            add("== require(ReplicatedStorage.shared.modules.EventAppraise) ==")
            local okM, mod = pcall(function() return require(resolve(RS, "shared.modules.EventAppraise")) end)
            add(okM and Extra.fmt(mod) or ("-- require failed: " .. tostring(mod)))
            add("")
            -- 3. the GUI: every object under PlayerGui.EventAppraise, with text, visibility and attributes
            add("== PlayerGui.EventAppraise tree ==")
            local gui = LocalPlayer:FindFirstChild("PlayerGui") and LocalPlayer.PlayerGui:FindFirstChild("EventAppraise")
            if gui then
                add("Enabled = " .. tostring(gui.Enabled))
                for i, d in ipairs(gui:GetDescendants()) do
                    if i > 4000 then add("... cut at 4000") break end
                    local line = d.ClassName .. " " .. string.sub(d:GetFullName(), #gui:GetFullName() + 2)
                    pcall(function()
                        if d:IsA("GuiObject") then line ..= "  visible=" .. tostring(d.Visible) end
                        if d:IsA("TextLabel") or d:IsA("TextButton") then line ..= "  text=" .. string.format("%q", d.Text) end
                        if d:IsA("ImageLabel") or d:IsA("ImageButton") then line ..= "  image=" .. tostring(d.Image) end
                    end)
                    add(line)
                    for k, v in pairs(d:GetAttributes()) do add("    attr " .. tostring(k) .. " = " .. tostring(v)) end
                end
            else
                add("-- PlayerGui.EventAppraise does not exist right now")
            end
            writefile("appraiser_dump.txt", table.concat(out, "\n"))
            log("appraiser dump: written to AMR/Fisch/appraiser_dump.txt (" .. found .. " script(s))")
        end)
        Extra.dumpingAppraiser = false
        if not ok then log("appraiser dump failed: " .. tostring(err)) end
    end)
end

-- Safe Mode: keeps the movement features off (they are the ones a server can measure: speed, flight, noclip, walking on water, extra jumps)
Extra.safeKeys = { "Speed", "Fly", "NoClip", "WalkWater", "InfJump" }
function Extra.safeTick()
    if not State.SafeMode then return end
    for _, k in ipairs(Extra.safeKeys) do
        if State[k] then
            local tg = Library.Toggles and Library.Toggles["Fisch_" .. k]
            if tg then tg:SetValue(false) else State[k] = false end
        end
    end
end

--==================== HARPOON ====================
-- Sources: HarpoonMinigameController, HarpoonTargets, HarpoonFxController, RoamingFishController (game_dump_named.txt), tags and folders
-- from game_dump_world.txt. What the code shows:
--   * Roaming fish are parts tagged "RoamingFishHitbox" under Workspace.active.roamingFish.<Rarity>, with attributes UID and FishName.
--   * The server starts the minigame by invoking HarpoonMinigame/Start on the client; the client module sets Character attribute
--     HarpoonMinigameActive (0 while it runs, nil when it ends) and, when it ends, sends HarpoonMinigame/Finish {e = progress, p = perfect}.
--     The result is computed on the client (EndMinigame(true) sends e = 100).
--   * How the SHOT itself is requested is NOT in the dumps (the harpoon gun's own tool script is not under ReplicatedStorage).
--     Fire below is therefore an experiment: aim the camera at the fish, tool:Activate(), then a click on the fish as a fallback.
--     Dev > Harpoon: use "Dump Harpoon Tool" to write the tool's tree and code to harpoon_tool.txt, then the real call can replace it.
-- NOT verified in game: the server may reject a finish that comes too early or a perfect score; finishDelay is the knob.
Extra.harpoonCfg = { finishDelay = 2.5, range = 5000, fish = "", cooldown = 2.5, hoverHeight = 10 }

function Extra.harpoonMod()
    if Extra.hMod then return Extra.hMod end
    local ok, m = pcall(function() return require(RS.client.legacyControllers.HarpoonMinigameController) end)
    if ok and type(m) == "table" then Extra.hMod = m return m end
    return nil
end

-- finishes the running minigame once it is ready and finishDelay seconds have passed
function Extra.harpoonFinishTick()
    if not State.AutoHarpoonFinish then return end
    local m = Extra.harpoonMod()
    if not m then
        if not Extra.hModWarned then Extra.hModWarned = true log("harpoon: HarpoonMinigameController could not be required") end
        return
    end
    local mg = m.ActiveMinigame
    if type(mg) ~= "table" or not mg.active or not mg.ready or mg.AMRDone then return end
    if mg.AMRReadyAt == nil then
        mg.AMRReadyAt = os.clock()
        log(string.format("harpoon: minigame ready (%s), finishing in %.1f s", tostring(mg.fish and mg.fish.Name), Extra.harpoonCfg.finishDelay))
    end
    if os.clock() - mg.AMRReadyAt < Extra.harpoonCfg.finishDelay then return end
    mg.AMRDone = true
    task.spawn(function()
        local ok, err = pcall(mg.EndMinigame, mg, true)
        log("harpoon: EndMinigame(true) " .. (ok and "sent, Finish fired with e = 100" or ("failed: " .. tostring(err))))
    end)
end

function Extra.harpoonWords()
    local list = {}
    -- the live text of the input box wins: the callback only runs after Enter / focus loss, and typing then shooting must still filter
    local txt = Extra.harpoonCfg.fish
    local ok, live = pcall(function() return Library.Options.Fisch_HarpoonFish.Value end)
    if ok and type(live) == "string" then txt = live end
    for w in string.gmatch(string.lower(tostring(txt or "")), "[^,]+") do
        w = string.gsub(w, "^%s+", "")
        w = string.gsub(w, "%s+$", "")
        if w ~= "" then list[#list + 1] = w end
    end
    return list
end

-- roaming fish sorted by distance; the filter is a comma separated list of names. A name that is typed in full beats a word inside
-- another name ("Shark" alone matches every shark, "Barbed Shark" only that one). Empty = every fish.
function Extra.harpoonTargets()
    local r = root()
    local out = {}
    if not r then return out end
    local words = Extra.harpoonWords()
    for _, part in ipairs(game:GetService("CollectionService"):GetTagged("RoamingFishHitbox")) do
        if part:IsA("BasePart") and part:IsDescendantOf(Workspace) and part:GetAttribute("UID") ~= nil then
            local name = tostring(part:GetAttribute("FishName") or "?")
            local lname = string.lower(name)
            local rank = #words == 0 and 2 or 0
            for _, w in ipairs(words) do
                if lname == w then rank = 2 break end
                if string.find(lname, w, 1, true) then rank = math.max(rank, 1) end
            end
            if rank > 0 then out[#out + 1] = { part = part, name = name, dist = (part.Position - r.Position).Magnitude, rank = rank } end
        end
    end
    table.sort(out, function(x, y)
        if x.rank ~= y.rank then return x.rank > y.rank end
        return x.dist < y.dist
    end)
    return out
end

-- the equipped harpoon gun or spear (the game's own check: a Tool in the character whose name is in the harpoonGuns library; spears likewise)
function Extra.harpoonTool()
    local ch = LocalPlayer.Character
    if not ch then return nil end
    local function lib(path)
        local ok, m = pcall(function() return require(resolve(RS, path)) end)
        return ok and type(m) == "table" and m or {}
    end
    local guns, spears = lib("shared.modules.library.harpoonGuns"), lib("shared.modules.library.spears")
    for _, c in ipairs(ch:GetChildren()) do
        if c:IsA("Tool") and (guns[c.Name] or spears[c.Name]) then return c end
    end
    return nil
end

function Extra.harpoonMinigameLive()
    local ch = LocalPlayer.Character
    return ch ~= nil and ch:GetAttribute("HarpoonMinigameActive") ~= nil
end

function Extra.harpoonAim(part, frames)
    local cam = Workspace.CurrentCamera
    if not cam then return end
    for _ = 1, frames do
        if not part.Parent then return end
        cam.CFrame = CFrame.lookAt(cam.CFrame.Position, part.Position)
        RunService.RenderStepped:Wait()
    end
end

function Extra.harpoonWait(secs)
    local t0 = os.clock()
    while os.clock() - t0 < secs do
        if Extra.harpoonMinigameLive() then return true end
        task.wait(0.1)
    end
    return false
end

function Extra.harpoonFireRemote()
    if Extra.hFireRemote and Extra.hFireRemote.Parent then return Extra.hFireRemote end
    local net = RS:FindFirstChild("packages")
    net = net and net:FindFirstChild("Net")
    local r = net and net:FindFirstChild("RF/HarpoonGun/Fire")
    if r and r:IsA("RemoteFunction") then Extra.hFireRemote = r return r end
    return nil
end

-- The shot, copied from the tool's own LocalScript (harpoon_tool.txt, function fire):
--   RF/HarpoonGun/Fire:InvokeServer(muzzle.WorldPosition, direction, workspace:GetServerTimeNow(), distance, hitSomething, uid or nil)
-- The tool script reads the camera ray; here the direction goes from the muzzle straight at the chosen fish, so nothing else can be hit.
function Extra.harpoonFireOnce()
    local tool = Extra.harpoonTool()
    if not tool then
        if not Extra.hToolWarned then Extra.hToolWarned = true log("harpoon: hold a harpoon gun (it must be in your hands)") end
        return false
    end
    Extra.hToolWarned = nil
    local function lib(path)
        local ok, m = pcall(function() return require(resolve(RS, path)) end)
        return ok and type(m) == "table" and m or {}
    end
    local guns = lib("shared.modules.library.harpoonGuns")
    local gun = guns[tool.Name]
    if not gun then
        if not Extra.hSpearWarned then Extra.hSpearWarned = true log("harpoon: " .. tool.Name .. " is a spear, Auto Fire only handles harpoon guns (spears use another minigame)") end
        return false
    end
    local ch = LocalPlayer.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not ch or not hum or hum.Health <= 0 then return false end
    if ch:GetAttribute("HarpoonMinigame") or Extra.harpoonMinigameLive() or ch:GetAttribute("HarpoonHooked") then return false end
    local reload = ch:GetAttribute("HarpoonReloadUntil")
    if type(reload) == "number" and Workspace:GetServerTimeNow() < reload then return false end
    local handle = tool:FindFirstChild("handle")
    local muzzle = handle and handle:FindFirstChild("muzzle")
    if not (muzzle and muzzle:IsA("Attachment")) then log("harpoon: the gun has no handle.muzzle attachment") return false end
    local remote = Extra.harpoonFireRemote()
    if not remote then log("harpoon: RF/HarpoonGun/Fire was not found under ReplicatedStorage.packages.Net") return false end

    -- range of the gun (enchants can raise it, so this is the safe lower bound), capped by the slider
    local range = 100
    local okP, proj = pcall(function() return require(resolve(RS, "shared.modules.HarpoonProjectile")) end)
    if okP and type(proj) == "table" and type(proj.readStat) == "function" then
        local okR, v = pcall(proj.readStat, gun.Range, 100)
        if okR and type(v) == "number" then range = v end
    end
    range = math.min(range, Extra.harpoonCfg.range)

    local list = Extra.harpoonTargets()
    local t = list[1]
    if State.AutoHarpoonHover and Extra.hoverTarget then
        for _, e in ipairs(list) do if e.part == Extra.hoverTarget then t = e break end end
    end
    local filter = table.concat(Extra.harpoonWords(), ", ")
    if not t then
        if not Extra.hNoFish then Extra.hNoFish = true log(string.format("harpoon: no roaming fish match the filter \"%s\" (the fish is not loaded around you)", filter)) end
        return false
    end
    Extra.hNoFish = nil
    local origin = muzzle.WorldPosition
    local pos = t.part.Position
    local offset = pos - origin
    if offset.Magnitude > range then
        if State.AutoHarpoonApproach and root() and not Teleporting then
            log(string.format("harpoon: %s is %.0f studs away (range %.0f), moving next to it", t.name, offset.Magnitude, range))
            root().CFrame = CFrame.new(pos + Vector3.new(0, 10, 0))
            task.wait(1)
            origin = muzzle.WorldPosition
            offset = pos - origin
        else
            if Extra.hFar ~= t.part then
                Extra.hFar = t.part
                log(string.format("harpoon: nearest \"%s\" is %.0f studs away, range is %.0f", t.name, offset.Magnitude, range))
            end
            return false
        end
    end
    Extra.hFar = nil
    if offset.Magnitude < 1 then return false end
    local uid = t.part:GetAttribute("UID")
    local uidArg = typeof(uid) == "string" and uid or nil
    local dist = math.min(offset.Magnitude + 0.5, range)
    log(string.format("harpoon: firing at %s (%.0f studs, uid %s [%s], filter \"%s\") with %s", t.name, offset.Magnitude, tostring(uid), typeof(uid), filter, tool.Name))
    local ok, res = pcall(function()
        return remote:InvokeServer(origin, offset.Unit, Workspace:GetServerTimeNow(), dist, true, uidArg)
    end)
    if not ok then log("harpoon: Fire failed: " .. tostring(res)) return false end
    if not res then log("harpoon: the server answered false (rejected the shot or still reloading)") return false end
    if Extra.harpoonWait(5) then log("harpoon: hooked " .. t.name .. ", minigame started") return true end
    log("harpoon: shot accepted, no minigame yet (missed or the fish moved)")
    return true
end

function Extra.harpoonFireTick()
    if not State.AutoHarpoonFire or Extra.harpoonBusy then return end
    if os.clock() - (Extra.hLastFire or -1000) < Extra.harpoonCfg.cooldown then return end
    Extra.harpoonBusy = true
    Extra.hLastFire = os.clock()
    local ok, err = pcall(Extra.harpoonFireOnce)
    Extra.harpoonBusy = false
    if not ok then log("harpoon: fire failed: " .. tostring(err)) end
end

-- Hover v2: stay hoverHeight studs above one roaming fish, every frame, until it is gone or the filter stops matching it.
-- The fish stays the same one while it exists (no jumping between fish); Auto Fire shoots that one first.
-- Streaming limits this: only fish that are loaded around you exist as parts, nothing here can list the ones that are not.
Extra.hoverTarget = nil
function Extra.harpoonHoverTick()
    if not State.AutoHarpoonHover or Teleporting then
        if Extra.hoverTarget then Extra.hoverTarget = nil end
        return
    end
    local r = root()
    if not r then return end
    local now = os.clock()
    local t = Extra.hoverTarget
    if t and (not t.Parent or not t:IsDescendantOf(Workspace)) then t = nil end
    if t == nil or now - (Extra.hoverChecked or 0) > 1 then
        Extra.hoverChecked = now
        local list = Extra.harpoonTargets()
        local still = false
        if t then
            for _, e in ipairs(list) do if e.part == t then still = true break end end
        end
        if not still then
            local nxt = list[1] and list[1].part or nil
            if nxt ~= t then
                t = nxt
                if t then
                    log(string.format("harpoon hover: following %s (%.0f studs away)", tostring(t:GetAttribute("FishName")), (t.Position - r.Position).Magnitude))
                else
                    log("harpoon hover: no roaming fish match the filter")
                end
            end
        end
        Extra.hoverTarget = t
    end
    if not t then return end
    local rot = r.CFrame - r.CFrame.Position
    r.AssemblyLinearVelocity = Vector3.zero
    r.CFrame = CFrame.new(t.Position + Vector3.new(0, Extra.harpoonCfg.hoverHeight, 0)) * rot
end

function Extra.harpoonList()
    local list = Extra.harpoonTargets()
    log("harpoon: " .. #list .. " roaming fish match" .. (#list > 0 and ":" or ""))
    for i = 1, math.min(#list, 40) do
        local p = list[i].part.Position
        log(string.format("  %s  %.0f studs  Vector3.new(%.0f, %.0f, %.0f)", list[i].name, list[i].dist, p.X, p.Y, p.Z))
    end
end

-- Dump Harpoon Tool: the held tool's tree, attributes and code, plus every remote whose name mentions harpoon, spear or roaming.
-- Writes harpoon_tool.txt. Read only. This is what shows how the shot is really requested.
function Extra.dumpHarpoonTool()
    if Extra.dumpingTool then return end
    if not writefile then log("harpoon dump: this executor has no writefile") return end
    local tool = Extra.harpoonTool()
    if not tool then log("harpoon dump: hold a harpoon gun or spear first") return end
    Extra.dumpingTool = true
    task.spawn(function()
        local ok, err = pcall(function()
            local out = {}
            local function add(s) out[#out + 1] = s end
            add("== tool " .. tool:GetFullName() .. " (" .. tool.ClassName .. ") ==")
            for k, v in pairs(tool:GetAttributes()) do add("attr " .. tostring(k) .. " = " .. tostring(v)) end
            for i, d in ipairs(tool:GetDescendants()) do
                add(d.ClassName .. " " .. d:GetFullName())
                for k, v in pairs(d:GetAttributes()) do add("    attr " .. tostring(k) .. " = " .. tostring(v)) end
                if i % 500 == 0 then task.wait() end
            end
            add("")
            add("== remotes mentioning harpoon, spear or roaming ==")
            for _, d in ipairs(RS:GetDescendants()) do
                if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent") then
                    local l = string.lower(d.Name)
                    if string.find(l, "harpoon", 1, true) or string.find(l, "spear", 1, true) or string.find(l, "roaming", 1, true) then
                        add(d.ClassName .. " " .. d:GetFullName())
                    end
                end
            end
            add("")
            if decompile then
                for _, d in ipairs(tool:GetDescendants()) do
                    if d:IsA("LocalScript") or d:IsA("ModuleScript") or d:IsA("Script") then
                        local dok, src = pcall(decompile, d)
                        add("==== " .. d:GetFullName() .. " ====")
                        add(dok and type(src) == "string" and string.sub(src, 1, 200000) or ("-- decompile failed: " .. tostring(src)))
                    end
                end
            else
                add("-- this executor has no decompile, only the tree is written")
            end
            writefile("harpoon_tool.txt", table.concat(out, "\n"))
            log("harpoon dump: written to AMR/Fisch/harpoon_tool.txt")
        end)
        Extra.dumpingTool = false
        if not ok then log("harpoon dump failed: " .. tostring(err)) end
    end)
end

-- Dump Workspace And Tags: what the world is made of right now. Writes game_dump_world.txt: every CollectionService tag with the number of tagged
-- objects and up to 4 examples (full name and position), then the children of Workspace and of the main world folders with their class.
-- Read only. It shows where things like roaming fish, chests or event objects live and what they are tagged as.
function Extra.dumpWorld()
    if Extra.dumpingWorld then return end
    if not writefile then log("world dump: this executor has no writefile") return end
    Extra.dumpingWorld = true
    log("world dump: started")
    task.spawn(function()
        local ok, err = pcall(function()
            local out = {}
            local function add(s) out[#out + 1] = s end
            local CS = game:GetService("CollectionService")
            local function posOf(i)
                local v = nil
                pcall(function()
                    if i:IsA("BasePart") then v = i.Position
                    elseif i:IsA("Model") then v = i:GetPivot().Position
                    elseif i:IsA("Attachment") then v = i.WorldPosition end
                end)
                return v and string.format("Vector3.new(%.0f, %.0f, %.0f)", v.X, v.Y, v.Z) or "no position"
            end
            add("== tags (count, examples) ==")
            local tags = CS:GetAllTags()
            table.sort(tags)
            for _, tag in ipairs(tags) do
                local list = CS:GetTagged(tag)
                add(string.format("%s: %d", tag, #list))
                for i = 1, math.min(4, #list) do add("    " .. list[i]:GetFullName() .. "  " .. posOf(list[i])) end
            end
            add("")
            add("== Workspace children ==")
            for _, c in ipairs(Workspace:GetChildren()) do add(c.ClassName .. " " .. c.Name .. "  (" .. #c:GetChildren() .. " children)") end
            local function listFolder(path)
                local f = resolve(Workspace, path)
                add("")
                add("== Workspace." .. path .. (f and "" or " (not found)") .. " ==")
                if f then
                    local kids = f:GetChildren()
                    for i = 1, math.min(#kids, 250) do add(kids[i].ClassName .. " " .. kids[i].Name .. "  " .. posOf(kids[i])) end
                    if #kids > 250 then add("... " .. (#kids - 250) .. " more") end
                end
            end
            for _, p in ipairs({ "world", "world.chests", "world.spawns", "active", "zones", "zones.fishing", "world.interactables" }) do listFolder(p) end
            writefile("game_dump_world.txt", table.concat(out, "\n"))
            log("world dump: " .. #tags .. " tags, written to AMR/Fisch/game_dump_world.txt")
        end)
        Extra.dumpingWorld = false
        if not ok then log("world dump failed: " .. tostring(err)) end
    end)
end

--==================== SAVED SPOTS, PLACES, CAST DUMP ====================
-- Places: the NPCs found by game_dump_tree.txt (ProximityPrompts with action Talk, runtime positions, build of the dump). Almost all stand in
-- Moosewood; Spirit of Light and the second Lantern Keeper are far away.
Extra.places = {
    { "Tom Elf", 387, 135, 380 },
    { "Sprocket", 422, 133, 371 },
    { "Marc Merchant", 466, 151, 224 },
    { "Inn Keeper", 487, 151, 231 },
    { "Milo", 308, 132, 50 },
    { "Spirit of Light", 20096, 1226, 5395 },
    { "Moosewood Skin Merchant", 416, 132, 189 },
    { "Lucas", 449, 182, 181 },
    { "Crazy Stylist", 407, 135, 248 },
    { "Marlon Friend", 358, 132, 200 },
    { "Henry", 484, 152, 236 },
    { "Todd", 495, 159, 221 },
    { "Appraiser", 453, 151, 207 },
    { "Shipwright", 358, 134, 258 },
    { "Captain Ahab", 422, 140, 300 },
    { "Phineas", 470, 151, 278 },
    { "Moosewood Angler", 480, 151, 302 },
    { "Daisy", 562, 167, 208 },
    { "Synph", 566, 152, 354 },
    { "Callie", 378, 135, 378 },
    { "Trade Plaza Traveler", 354, 135, 330 },
    { "Daily Shopkeeper", 224, 139, 16 },
    { "Cole", 392, 135, 387 },
    { "Pierre [Guide]", 391, 135, 197 },
    { "Daily Challenger", 625, 161, 212 },
    { "Crew Architect", 622, 164, 240 },
    { "Weekly Challenger", 629, 161, 217 },
    { "Crew Overseer", 606, 161, 233 },
    { "Crew Herald", 604, 161, 212 },
    { "Fisher", 635, 166, 201 },
    { "..?", 695, 168, 302 },
    { "Bazaar Guard", 689, 135, 323 },
    { "Lantern Keeper", -39, -247, 196 },
    { "Lantern Keeper (2)", 658, 164, 260 },
    { "Travelling Merchant", 264, 131, 219 },
}

-- Saved spots for zones and places (islands keep IslandSaves). A saved spot is where you stood when you pressed Save: it is used exactly.
Extra.spots = {}
do
    local okr, raw = pcall(function() return isfile and isfile("fisch_spots.json") and readfile("fisch_spots.json") end)
    if okr and type(raw) == "string" then
        local okd, data = pcall(function() return HttpService:JSONDecode(raw) end)
        if okd and type(data) == "table" then Extra.spots = data end
    end
end
function Extra.persistSpots()
    if writefile then pcall(writefile, "fisch_spots.json", HttpService:JSONEncode(Extra.spots)) end
end

-- Teleport to a point and stand on the surface found inside a height window around it (lowY..highY), or exactly on it (exact = true,
-- used for saved spots). Same safeguards as the island and zone teleports: stream the map, wait for ground, hold the landing.
function Extra.landAt(label, pos, exact, half)
    local r = root()
    if not r or Teleporting then return end
    Teleporting = true
    task.spawn(function()
        local origin = r.CFrame
        local finalPos = nil
        local ok, err = pcall(function()
            r.AssemblyLinearVelocity = Vector3.zero
            pcall(function() LocalPlayer:RequestStreamAroundAsync(pos, 6) end)
            half = half or 30
            r.CFrame = CFrame.new(pos.X, pos.Y + half + 60, pos.Z)
            r.Anchored = true
            local hit = waitForGround(pos.X, pos.Y + half + 60, pos.Z, Cfg.Teleport.groundWaitSecs, pos.Y - half, pos.Y + half)
            if hit then
                finalPos = exact and pos or (hit.Position + Vector3.new(0, 3, 0))
                r.CFrame = CFrame.new(finalPos)
                log(string.format("teleport %s: landed at Vector3.new(%.1f, %.1f, %.1f) on %s%s", label, finalPos.X, finalPos.Y, finalPos.Z,
                    hit.Material.Name, exact and " (saved spot)" or ""))
            else
                r.CFrame = origin
                log(string.format("teleport %s: no ground streamed in within %d s, returned you to where you started", label, Cfg.Teleport.groundWaitSecs))
            end
            r.AssemblyLinearVelocity = Vector3.zero
        end)
        if r.Parent then r.Anchored = false end
        if ok and finalPos then pcall(Extra.holdAt, r, finalPos, 0.8) end
        Teleporting = false
        if not ok then log("teleport failed: " .. tostring(err)) end
    end)
end

-- Reads only the code the cast is made of and writes it whole to game_dump_cast.txt (the full dump runs out of room before it gets there).
function Extra.dumpCast()
    if Extra.dumpingCast then return end
    if not (decompile and writefile) then log("cast dump: this executor needs decompile and writefile") return end
    Extra.dumpingCast = true
    log("cast dump: started")
    task.spawn(function()
        local ok, err = pcall(function()
            local keys = { "shared.modules.fishing", "FishingRod", "ReelController", "LureShake", "ShakeController" }
            local out, total, n = {}, 0, 0
            for _, rootInst in ipairs({ RS, LocalPlayer:FindFirstChild("PlayerScripts") }) do
                for i, d in ipairs(rootInst:GetDescendants()) do
                    if d:IsA("LocalScript") or d:IsA("ModuleScript") then
                        local full = d:GetFullName()
                        for _, k in ipairs(keys) do
                            if string.find(full, k, 1, true) then
                                local dok, src = pcall(decompile, d)
                                if dok and type(src) == "string" and total < 2500000 then
                                    total += #src
                                    n += 1
                                    out[#out + 1] = "==== " .. full .. " ====\n" .. src .. "\n"
                                end
                                break
                            end
                        end
                    end
                    if i % 1500 == 0 then task.wait() end
                end
            end
            if #out == 0 then out[1] = "-- nothing matched or decompile failed" end
            writefile("game_dump_cast.txt", table.concat(out, "\n"))
            log("cast dump: " .. n .. " scripts, " .. total .. " bytes written to AMR/Fisch/game_dump_cast.txt")
        end)
        Extra.dumpingCast = false
        if not ok then log("cast dump failed: " .. tostring(err)) end
    end)
end

--==================== LOCATIONS (islands with their zones) ====================
-- Every island, each followed by its fishing zones: by name prefix first, otherwise the nearest (flat distance to the island's saved spot,
-- marker or dock). Zones with no island position to compare with go to the end. Returns labels, label -> entry, zone count, spot count.
function Extra.locations()
    local groups = {}
    for _, isl in ipairs(Cfg.Islands) do
        local p = nil
        local sv = IslandSaves[isl.name]
        if type(sv) == "table" and type(sv[1]) == "number" then p = Vector3.new(sv[1], sv[2], sv[3]) end
        groups[#groups + 1] = { isl = isl, pos = p or isl.marker or isl.spot, zones = {} }
    end
    local loose, nz, ns = {}, 0, 0
    local byName = collectZones()
    if byName then
        for zn, rec in pairs(byName) do
            nz += 1
            local sx, sz, n = 0, 0, 0
            for _, part in ipairs(rec.parts) do sx, sz, n = sx + part.Position.X, sz + part.Position.Z, n + 1 end
            ns += n
            local best, bestD = nil, math.huge
            -- the name decides first when it starts with an island's name ("Roslit Bay Ocean" belongs to Roslit); distance decides the rest
            do
                local lname, bestLen = string.lower(zn), 0
                for _, g in ipairs(groups) do
                    local gl = string.lower(g.isl.name)
                    if #gl > bestLen and string.sub(lname, 1, #gl) == gl then best, bestLen = g, #gl end
                end
            end
            if n > 0 and not best then
                local mx, mz = sx / n, sz / n
                for _, g in ipairs(groups) do
                    if g.pos then
                        local d = math.sqrt((mx - g.pos.X) ^ 2 + (mz - g.pos.Z) ^ 2)
                        if d < bestD then best, bestD = g, d end
                    end
                end
            end
            if best then best.zones[#best.zones + 1] = zn else loose[#loose + 1] = zn end
        end
    end
    local labels, map = {}, {}
    for _, g in ipairs(groups) do
        labels[#labels + 1] = g.isl.name
        map[g.isl.name] = { kind = "island", isl = g.isl }
        table.sort(g.zones)
        for _, zn in ipairs(g.zones) do
            local l = "   > " .. zn
            labels[#labels + 1] = l
            map[l] = { kind = "zone", name = zn, key = l }
        end
    end
    table.sort(loose)
    for _, zn in ipairs(loose) do
        local l = "   ? " .. zn
        labels[#labels + 1] = l
        map[l] = { kind = "zone", name = zn, key = l }
    end
    -- zone events that are not zones yet: they exist while the event runs, so the teleport looks the zone up when you press it
    do
        local have = {}
        if byName then for zn in pairs(byName) do have[string.lower(zn)] = true end end
        local evs = {}
        for _, en in ipairs(Extra.eventZones) do if not have[string.lower(en)] then evs[#evs + 1] = en end end
        table.sort(evs)
        for _, en in ipairs(evs) do
            local l = "   ! " .. en
            labels[#labels + 1] = l
            map[l] = { kind = "zone", name = en, key = l, event = true }
        end
    end
    pcall(Extra.readWorld)
    do
        -- island spawn spots from the game itself (exact: they are places meant to be stood on)
        local names = {}
        for nm in pairs(Extra.worldCache.spawns) do names[#names + 1] = nm end
        table.sort(names)
        for _, nm in ipairs(names) do
            local c = Extra.worldCache.spawns[nm]
            local l = "   ^ " .. nm
            labels[#labels + 1] = l
            map[l] = { kind = "place", name = nm, key = l, pos = Vector3.new(c[1], c[2], c[3]), exact = true, spawn = true }
        end
    end
    do
        -- NPCs: the game's own positions win over the dump's
        local npcs, order = {}, {}
        for _, pl in ipairs(Extra.places) do npcs[pl[1]] = { pl[2], pl[3], pl[4] } order[#order + 1] = pl[1] end
        for nm, c in pairs(Extra.worldCache.npcs) do
            if not npcs[nm] then order[#order + 1] = nm end
            npcs[nm] = c
        end
        table.sort(order)
        for _, nm in ipairs(order) do
            local c = npcs[nm]
            local l = "   @ " .. nm
            labels[#labels + 1] = l
            map[l] = { kind = "place", name = nm, key = l, pos = Vector3.new(c[1], c[2], c[3]) }
        end
        local inter = {}
        for nm in pairs(Extra.worldCache.interactables) do inter[#inter + 1] = nm end
        table.sort(inter)
        for _, nm in ipairs(inter) do
            local c = Extra.worldCache.interactables[nm]
            local l = "   * " .. nm
            labels[#labels + 1] = l
            map[l] = { kind = "place", name = nm, key = l, pos = Vector3.new(c[1], c[2], c[3]) }
        end
    end
    for _, w in ipairs(Extra.webSpots) do
        local l = "   $ " .. w[1]
        labels[#labels + 1] = l
        map[l] = { kind = "place", name = w[1], key = l, pos = Vector3.new(w[2], w[3], w[4]), half = 150, web = true }
    end
    -- Bestiary locations that no island or zone above stands for. They have no known position: go there once and press Save My Spot Here.
    local function norm(s)
        s = string.lower(s)
        s = string.gsub(s, "[^%w ]", "")
        s = string.gsub(s, "^the ", "")
        s = string.gsub(s, " island$", "")
        return s
    end
    local known = {}
    for _, g in ipairs(groups) do known[#known + 1] = norm(g.isl.name) end
    if byName then for zn in pairs(byName) do known[#known + 1] = norm(zn) end end
    for _, bn in ipairs(Extra.bestiary) do
        local nb, matched = norm(bn), false
        for _, k in ipairs(known) do
            if nb == k or string.sub(nb, 1, #k + 1) == k .. " " or string.sub(k, 1, #nb + 1) == nb .. " " then matched = true break end
        end
        if not matched then
            local l = "   # " .. bn
            labels[#labels + 1] = l
            map[l] = { kind = "place", name = bn, key = l, bestiary = true }
        end
    end
    return labels, map, nz, ns
end

--==================== UI (hub menu, Obsidian) ====================
local function buildUI()
    local Opt = Library.Options

    local Window = Library:CreateWindow({
        Title = "Abyssal Massive Recode",
        Footer = "Fisch",
        NotifySide = "Right",
        ShowCustomCursor = false,
        AutoShow = true,
        Center = true,
        TabPadding = 3,
        MenuFadeTime = 0,
        CornerRadius = 6,
    })

    local Tabs = {
        Fish  = Window:AddTab("Fish", "fish"),
        Reel  = Window:AddTab("Reel", "activity"),
        Money = Window:AddTab("Money", "coins"),
        Buy   = Window:AddTab("Buy", "shopping-cart"),
        Move  = Window:AddTab("Move", "map"),
        Char  = Window:AddTab("Character", "user"),
        Info  = Window:AddTab("Info", "info"),
        Scan  = Window:AddTab("Scan", "search"),
        Esp   = Window:AddTab("ESP", "eye"),
        Hotbar = Window:AddTab("Hotbar", "layout-grid"),
        Dev   = Window:AddTab("Dev", "terminal"),
    }

    -- widget helpers: every control writes straight into State / Cfg, and the hub's SaveManager (Settings > Configuration) saves and
    -- restores them, so the old Save Config / Load Config buttons are not needed
    local function addToggle(box, key, text, tip)
        box:AddToggle("Fisch_" .. key, {
            Text = text, Tooltip = tip, Default = State[key] and true or false,
            Callback = function(v) State[key] = v and true or false end,
        })
    end

    local function addSlider(box, key, text, lo, hi, rounding, suffix, get, set, tip)
        box:AddSlider("Fisch_" .. key, {
            Text = text, Tooltip = tip, Min = lo, Max = hi, Rounding = rounding, Suffix = suffix,
            Default = clamp(get(), lo, hi),
            Callback = function(v) set(v) end,
        })
    end

    local function addInput(box, key, text, placeholder, get, set, tip)
        box:AddInput("Fisch_" .. key, {
            Text = text, Tooltip = tip, Placeholder = placeholder, Default = get(),
            Finished = true, AllowEmpty = true, ClearTextOnFocus = false,
            Callback = function(v) set(tostring(v or "")) end,
        })
    end

    local function addButton(box, text, fn, tip, double)
        return box:AddButton({
            Text = text, Tooltip = tip, DoubleClick = double,
            Func = function()
                task.spawn(function()
                    local ok, err = pcall(fn)
                    if not ok then log("button \"" .. text .. "\" failed: " .. tostring(err)) end
                end)
            end,
        })
    end

    -- FISH ------------------------------------------------------------------------------
    local gear = Tabs.Fish:AddLeftGroupbox("Gear")
    addToggle(gear, "AutoEquip", "Auto Equip Rod")
    gear:AddLabel("Type the exact name and press Equip. List Rod and Bait prints your rods, the bait names and what is equipped now.", true)
    do
        local startIdx = table.find(Extra.allRods, Extra.GearSel.rod) or 1
        Extra.GearSel.rod = Extra.allRods[startIdx]
        gear:AddDropdown("Fisch_RodName", { Text = "Rod (every rod in the game)", Values = Extra.allRods, Default = startIdx, Searchable = true,
            Callback = function(v) Extra.GearSel.rod = tostring(v or "") end })
    end
    addButton(gear, "Equip Rod", function() Extra.equipRod(Extra.GearSel.rod) end)
    addInput(gear, "BaitName", "Bait name (None = no bait)", "e.g. Worm",
        function() return Extra.GearSel.bait end, function(v) Extra.GearSel.bait = string.sub(v, 1, 60) end)
    addButton(gear, "Equip Bait", function() Extra.equipBait(Extra.GearSel.bait) end)
    addButton(gear, "List Rod and Bait", function() Extra.listGear() end)

    local finder = Tabs.Fish:AddLeftGroupbox("Zone finder")
    finder:AddLabel("Type an item or fish name: the script goes to the nearest fishing zone that can catch it.", true)
    addInput(finder, "ZoneItem", "Item or fish", "e.g. Bait Crate",
        function() return Extra.zoneItem or "" end, function(v) Extra.zoneItem = string.sub(v, 1, 60) end)
    addButton(finder, "Go To Zone For This Item", function() Extra.goZoneFor(Extra.zoneItem or "") end)

    local auto = Tabs.Fish:AddRightGroupbox("Auto fishing")
    addToggle(auto, "AutoCast", "Auto Cast")
    addToggle(auto, "InstantBobber", "Instant Bobber (experimental)", "Puts the bobber at its landing point at once. Not verified: see Dev > Instant for where it ends up.")
    addToggle(auto, "InstantCast", "Instant Cast", "Auto Cast throws with the game's own cast call, without the charge. Needs Auto Cast on.")
    addToggle(auto, "AutoShake", "Auto Shake")
    addToggle(auto, "AutoReel", "Auto Reel")
    addToggle(auto, "InstantReel", "Instant Reel", "Calls the game's own EndMinigame on the live reel session after the delay below.")
    addSlider(auto, "FailPct", "Reel fail chance", 0, 100, 0, "%",
        function() return Cfg.Instant.failPct end, function(v) Cfg.Instant.failPct = v end,
        "Share of instant reels ended as a loss on purpose. 0 = never.")
    addSlider(auto, "InstantCastPower", "Instant cast power", 1, 100, 0, "",
        function() return Cfg.Cast.instantPower end, function(v) Cfg.Cast.instantPower = v end,
        "93 and up counts as a perfect cast.")
    addSlider(auto, "PerfectPct", "Perfect cast chance", 0, 100, 0, "%",
        function() return Cfg.Cast.perfectPct end, function(v) Cfg.Cast.perfectPct = v end)
    addSlider(auto, "CastDelay", "Cast delay after catch", 0, 5, 1, " s",
        function() return Cfg.Cast.afterCatchSecs end, function(v) Cfg.Cast.afterCatchSecs = v end)
    addSlider(auto, "ShakeMs", "Shake delay", 0, 1000, 0, " ms",
        function() return Cfg.ShakeMs end, function(v) Cfg.ShakeMs = v end)

    -- REEL ------------------------------------------------------------------------------
    local snap = Tabs.Reel:AddLeftGroupbox("Reel Snap")
    snap:AddLabel("Reel Snap reads the fish name and weight when the reel starts and ends the reel as a loss when the fish is not wanted.", true)
    addToggle(snap, "ReelSnap", "Reel Snap")
    addInput(snap, "SnapWanted", "Wanted fish names (comma separated, empty = any)", "e.g. Sockeye, Snook",
        function() return Cfg.Snap.wanted end, function(v) Cfg.Snap.wanted = string.sub(v, 1, 200) end)
    addSlider(snap, "SnapMinWeight", "Min weight", 0, 1000, 1, " kg",
        function() return Cfg.Snap.minWeight end, function(v) Cfg.Snap.minWeight = v end)

    local tweak = Tabs.Reel:AddRightGroupbox("Session tweaks")
    tweak:AddLabel("These write fields on the live reel session found with getgc. Their effect is not verified: check the log line after each reel.", true)
    addToggle(tweak, "FreezeFish", "Freeze Fish")
    addToggle(tweak, "NoFail", "No Fail")
    addToggle(tweak, "FillBar", "Fill Reel Bar")
    addToggle(tweak, "ProgMod", "Progress Modifier")
    addSlider(tweak, "ProgModValue", "Progress modifier", 0, 500, 0, "%",
        function() return Cfg.Tweak.progMod end, function(v) Cfg.Tweak.progMod = v end)

    -- MONEY -----------------------------------------------------------------------------
    local sell = Tabs.Money:AddLeftGroupbox("Sell")
    sell:AddLabel("Sell All sells every fish you have not favourited. Without the sell gamepass it teleports to the merchant and back.", true)
    addButton(sell, "Sell All", function() doSell(true) end)
    addToggle(sell, "AutoSell", "Auto Sell All")
    addSlider(sell, "BagLimit", "Also sell when bag items reach", 5, 200, 0, " items",
        function() return Cfg.BagLimit end, function(v) Cfg.BagLimit = v end)
    addSlider(sell, "SellEvery", "Sell interval", 5, 600, 0, " s",
        function() return Cfg.SellEverySecs end, function(v) Cfg.SellEverySecs = v end)
    addButton(sell, "Claim Daily Reward", function() claimDaily() end)

    local fav = Tabs.Money:AddLeftGroupbox("Favourite")
    addToggle(fav, "AutoFavourite", "Auto Favourite", "Keepers are starred on their own and before every sale.")
    addInput(fav, "FavWanted", "Also favourite fish named (fish with a mutation are always kept)", "e.g. Sockeye, Snook",
        function() return Cfg.Fav.wanted end, function(v) Cfg.Fav.wanted = string.sub(v, 1, 200) end)
    addSlider(fav, "FavMinWeight", "Favourite at or above weight (0 = off)", 0, 1000, 1, " kg",
        function() return Cfg.Fav.minWeight end, function(v) Cfg.Fav.minWeight = v end)
    addButton(fav, "Favourite Now", function() favouriteSweep(true) end)

    local tre = Tabs.Money:AddRightGroupbox("Treasure")
    tre:AddLabel("Auto Treasure goes to the chest of every REPAIRED Treasure Map in your inventory and opens it the way the chest does. Repairing a map is not automated yet.", true)
    addToggle(tre, "AutoTreasure", "Auto Treasure Chests")
    addToggle(tre, "AutoWorldChests", "Auto Open World Chests (experimental)", "Goes to chests lying in Workspace.world.chests (sunken chests are expected there, not verified) and triggers their prompt.")
    addButton(tre, "Open Treasure Chests Now", function()
        local keep = State.AutoTreasure
        State.AutoTreasure = true
        Extra.treasureRun()
        State.AutoTreasure = keep
    end)

    local har = Tabs.Fish:AddRightGroupbox("Harpoon")
    har:AddLabel("Auto Finish ends the harpoon minigame by itself (the game lets the client report the result). Auto Fire aims at the nearest roaming fish and tries to shoot; Auto Fire calls the gun's own Fire remote with the direction straight at the chosen fish. Hold a harpoon gun (spears are not supported).", true)
    addToggle(har, "AutoHarpoonFinish", "Auto Finish Harpoon Minigame")
    addToggle(har, "AutoHarpoonFire", "Auto Fire At Roaming Fish")
    addToggle(har, "AutoHarpoonApproach", "Move next to far fish (one jump)", "Teleports 10 studs above a fish that is out of range, once per shot. Off by default.")
    addToggle(har, "AutoHarpoonHover", "Hover Above Fish (v2)", "Keeps you above the nearest matching roaming fish all the time and follows it. Turn on with Auto Fire.")
    addInput(har, "HarpoonFish", "Fish name words (comma separated, empty = all)", "e.g. Halibut, Shark",
        function() return Extra.harpoonCfg.fish end, function(v) Extra.harpoonCfg.fish = string.sub(v, 1, 200) end)
    addSlider(har, "HarpoonDelay", "Finish delay", 0, 15, 1, " s",
        function() return Extra.harpoonCfg.finishDelay end, function(v) Extra.harpoonCfg.finishDelay = v end,
        "Seconds between the minigame being ready and the finish. Raise it if the server rejects early finishes.")
    addSlider(har, "HarpoonHeight", "Hover height", 3, 40, 0, " studs",
        function() return Extra.harpoonCfg.hoverHeight end, function(v) Extra.harpoonCfg.hoverHeight = v end)
    addSlider(har, "HarpoonRange", "Scan range", 30, 5000, 0, " studs",
        function() return Extra.harpoonCfg.range end, function(v) Extra.harpoonCfg.range = v end)
    addButton(har, "List Roaming Fish", function() Extra.harpoonList() end, "Writes the nearest matching roaming fish to the log (Dev tab).")

    local appr = Tabs.Money:AddRightGroupbox("Appraise")
    appr:AddLabel("Hold the fish you want appraised in your hand (not the rod), then press Appraise. It costs in-game currency each press.", true)
    local appraiseLabel = appr:AddLabel("Appraise: hold a fish, then press Appraise.", true)
    appraiseStatusSet = function(msg)
        pcall(function() appraiseLabel:SetText("Appraise: " .. tostring(msg)) end)
    end
    addButton(appr, "Appraise", function() doAppraise(true) end)
    addToggle(appr, "AutoAppraise", "Auto Appraise", "Repeats every few seconds.")
    appr:AddDivider()
    appr:AddLabel("Appraise Trip teleports you to the Appraiser, opens his dialog, picks the appraise choices (costs coins) and teleports you back. Not verified yet.", true)
    addSlider(appr, "AppraiseRepeat", "Re-appraise extra times per trip (0 = off)", 0, 20, 0, " more",
        function() return Cfg.Appraiser.repeatMax end, function(v) Cfg.Appraiser.repeatMax = v end,
        "Costs coins each time.")
    addInput(appr, "WantedMutation", "Stop re-appraising at mutation (empty = any)", "e.g. Abyssal",
        function() return Cfg.WantedMutation end, function(v) Cfg.WantedMutation = string.sub(v, 1, 60) end)
    addButton(appr, "Appraise Trip (teleports)", function() appraiserTrip() end)

    -- BUY -------------------------------------------------------------------------------
    local sellers = Tabs.Buy:AddLeftGroupbox("Rod sellers")
    sellers:AddLabel("Teleport to the rod sellers.", true)
    for _, spot in ipairs(Extra.shopSpots) do
        addButton(sellers, "TP: " .. spot.name, function() islandTeleport(spot) end)
    end

    local buy = Tabs.Buy:AddRightGroupbox("Buy")
    buy:AddLabel("Type a rod or item name and press Buy: it flies to the shop, buys, and comes back. Rods and items sold for C$ on the islands are built in (Training Rod, Carbon Rod, Bait Crate, GPS, Fish Radar, totems ...).", true)
    addInput(buy, "BuyName", "Rod or item to buy", "e.g. Training Rod",
        function() return Extra.buyName or "" end, function(v) Extra.buyName = string.sub(v, 1, 60) end)
    addButton(buy, "Buy (teleports, buys, returns)", function() Extra.buyRod(Extra.buyName or "") end)
    addButton(buy, "Buy ALL rods I can afford (cheapest first)", function() Extra.buyAllRods() end)

    -- MOVE ------------------------------------------------------------------------------
    local isl = Tabs.Move:AddLeftGroupbox("Locations")
    isl:AddLabel("Every island followed by its fishing zones (>), then the island spawn spots (^), NPCs (@), interactables (*), event zones (!), places from public guides ($) and bestiary locations with no position yet (#). Zones are remembered as you pass them; Refresh Zones adds new ones. If a landing is wrong, stand on a good spot and press Save My Spot Here: that location then lands exactly there.", true)
    local locMap = {}
    local islandNote, zoneNote = nil, nil
    local function refreshNote()
        local dd = Opt.Fisch_IslandSel
        local e = locMap[dd and dd.Value or ""]
        if not (islandNote and e) then return end
        local has = (e.kind == "island" and IslandSaves[e.isl.name]) or (e.key and Extra.spots[e.key])
        local text = (e.event and "Event zone, exists only while the event runs. " or e.kind == "zone" and "Fishing zone. " or e.spawn and "Island spawn spot. " or e.web and "Position from public guides, rough height. " or e.bestiary and "Bestiary location, no position known yet. " or e.kind == "place" and "NPC. " or "") .. (has and "Saved spot: yes" or "Saved spot: none")
        pcall(function() islandNote:SetText(text) end)
    end
    local function loadLocations()
        local labels, map, nz, ns = Extra.locations()
        locMap = map
        local dd = Opt.Fisch_IslandSel
        if dd then
            dd:SetValues(labels)
            if dd.Value == nil or map[dd.Value] == nil then dd:SetValue(labels[1]) end
        end
        if zoneNote then pcall(function() zoneNote:SetText(string.format("Remembered: %d zones, %d spots", nz, ns)) end) end
        refreshNote()
    end
    do
        local labels, map = Extra.locations()
        locMap = map
        isl:AddDropdown("Fisch_IslandSel", {
            Text = "Location", Values = labels, Default = 1, Searchable = true,
            Callback = function() refreshNote() end,
        })
    end
    islandNote = isl:AddLabel("Saved spot: none", true)
    refreshNote()
    addButton(isl, "Teleport", function()
        local e = locMap[Opt.Fisch_IslandSel.Value]
        if not e then return end
        if e.kind == "island" then
            islandTeleport(e.isl)
        elseif Extra.spots[e.key] then
            local sp = Extra.spots[e.key]
            Extra.landAt(e.name, Vector3.new(sp[1], sp[2], sp[3]), true)
        elseif e.event then
            local by = collectZones()
            if by and by[e.name] then zoneTeleport(e.name) else log("event zone " .. e.name .. " is not in the world right now") end
        elseif e.kind == "zone" then
            zoneTeleport(e.name)
        elseif e.pos then
            Extra.landAt(e.name, e.pos, e.exact, e.half)
        else
            log("teleport " .. e.name .. ": no position known yet. Go there once and press Save My Spot Here")
        end
    end)
    addButton(isl, "Save My Spot Here For This Location", function()
        local e = locMap[Opt.Fisch_IslandSel.Value]
        if not e then return end
        if e.kind == "island" then
            recordIsland(e.isl)
        else
            local r = root()
            if not r then return end
            Extra.spots[e.key] = { r.Position.X, r.Position.Y, r.Position.Z }
            Extra.persistSpots()
            log(string.format("saved spot for %s at Vector3.new(%.1f, %.1f, %.1f)", e.name, r.Position.X, r.Position.Y, r.Position.Z))
        end
        refreshNote()
    end, "Stand where you want to land, then press this: the teleport goes exactly there from now on.")
    addButton(isl, "Forget Saved Spot", function()
        local e = locMap[Opt.Fisch_IslandSel.Value]
        if not e then return end
        if e.kind == "island" then IslandSaves[e.isl.name] = nil persistIslands() else Extra.spots[e.key] = nil Extra.persistSpots() end
        log("forgot the saved spot for " .. e.name)
        refreshNote()
    end)
    isl:AddDivider()
    isl:AddLabel("Landed in a texture or under the map? Unstuck puts you on the surface over you. Back puts you on the last place you stood on something.", true)
    addButton(isl, "Unstuck", function() Extra.unstuck() end)
    addButton(isl, "Back To Last Safe Spot", function() Extra.goLastSafe() end)
    isl:AddDivider()
    isl:AddLabel("The server list and hop only answer in the trade plaza.", true)
    addButton(isl, "Server List (print + file)", function() runServerList() end)
    addButton(isl, "Hop To Random Server", function() hopRandomServer() end)

    local zones = Tabs.Move:AddRightGroupbox("Fishing zones")
    zones:AddLabel("Zones are teleport targets in the Locations list. These settings apply to them.", true)
    addToggle(zones, "ZoneBoat", "Go by boat", "Spawns your boat and drives it to the zone.")
    zoneNote = zones:AddLabel("Remembered: none yet", true)
    zoneListHook = loadLocations
    addButton(zones, "Refresh Zones", function() loadLocations() end)
    loadLocations()
    zones:AddDivider()
    addButton(zones, "Save Spot", function() saveSpot() end)
    addButton(zones, "Go To Saved Spot", function() gotoSpot() end)

    -- CHARACTER -------------------------------------------------------------------------
    local move = Tabs.Char:AddLeftGroupbox("Movement")
    addToggle(move, "Speed", "Speed")
    addSlider(move, "WalkSpeed", "Walk speed", 16, 150, 0, "",
        function() return Cfg.Char.speed end, function(v) Cfg.Char.speed = v end)
    addToggle(move, "Fly", "Fly", "WASD to move, Space up, Left Ctrl down.")
    addSlider(move, "FlySpeed", "Fly speed", 10, 200, 0, "",
        function() return Cfg.Char.flySpeed end, function(v) Cfg.Char.flySpeed = v end)

    local misc = Tabs.Char:AddRightGroupbox("Character")
    addToggle(misc, "AntiAFK", "Anti AFK")
    addToggle(misc, "FreezeChar", "Freeze Character")
    addToggle(misc, "NoClip", "NoClip")
    addToggle(misc, "FPSBoost", "FPS Booster")
    addToggle(misc, "InfJump", "Infinite Jump")
    addToggle(misc, "SafeMode", "Safe Mode", "Keeps Speed, Fly, NoClip, Walk On Water and Infinite Jump off. Teleports stay available.")
    addToggle(misc, "WalkWater", "Walk On Water", "An invisible platform at the water surface under your feet.")

    local vis = Tabs.Char:AddRightGroupbox("Visuals")
    addToggle(vis, "Fullbright", "Fullbright")
    addToggle(vis, "NoFog", "No Fog")

    -- INFO ------------------------------------------------------------------------------
    local status = Tabs.Info:AddLeftGroupbox("Status")
    local statusLabel = status:AddLabel("starting", true)
    addToggle(status, "EventAlerts", "Event Alerts")
    addToggle(status, "CatchNotify", "Caught Fish Notifications")

    local hist = Tabs.Info:AddRightGroupbox("Catch history")
    local histLabel = hist:AddLabel(historyText(), true)
    local histShown = true
    addButton(hist, "Show / Hide Catch History", function()
        histShown = not histShown
        histLabel:SetVisible(histShown)
    end)
    hist:AddDivider()
    hist:AddLabel("Credits: Fisch features by Adapt. The idea of reading island, NPC and event-zone data from the game, and the event zone names: Speed Hub X. Location coordinates: public guides (Beebom and others).", true)

    -- SCAN ------------------------------------------------------------------------------
    local probes = Tabs.Scan:AddLeftGroupbox("Remote and code probes")
    probes:AddLabel("Read-only probes: they decompile scripts or read the live session and write text files to AMR/Fisch/ in the executor workspace.", true)
    addButton(probes, "Dump Game (quests, rods, casting)", function() Extra.dumpGame() end,
        "Writes game_dump_tree.txt, game_dump_hits.txt and game_dump_modules.txt to AMR/Fisch/. Read only. Takes a minute or two.")
    addInput(probes, "DumpWords", "Script name contains (comma separated)", "e.g. Harpoon, Roaming, Treasure",
        function() return Extra.dumpWords or "Harpoon,Roaming,Spear" end, function(v) Extra.dumpWords = string.sub(v, 1, 200) end)
    addButton(probes, "Dump Scripts By Name", function() Extra.dumpNamed(Extra.dumpWords or "Harpoon,Roaming,Spear") end,
        "Writes game_dump_named.txt with the full code of every script whose name contains one of the words.")
    addButton(probes, "Dump Workspace And Tags", function() Extra.dumpWorld() end,
        "Writes game_dump_world.txt: every tag with examples and the main world folders. Shows where roaming fish and chests live.")
    addButton(probes, "Dump Harpoon Tool", function() Extra.dumpHarpoonTool() end,
        "Hold a harpoon gun or spear first. Writes harpoon_tool.txt: the tool's tree, attributes, code and the harpoon remotes. Shows how the shot is requested.")
    addButton(probes, "Dump Appraiser Menu", function() Extra.dumpAppraiser() end,
        "Talk to the Treasure Appraiser and open the lottery menu first, then press this. Writes appraiser_dump.txt: the menu code, its shared module and every button and label of the menu.")
    addToggle(probes, "AppraiserLog", "Log Appraiser Server Events", "Writes what the server sends to the menu (start, complete, cash out) into the log. Play a few rounds with it on.")
    addButton(probes, "Dump Chests And Maps", function() Extra.dumpChests() end,
        "Writes chests_probe.txt: chest folders, chest spawns, your map/key/chest inventory entries and the chest code. Run it with a Treasure Map in the inventory.")
    addButton(probes, "Dump Cast Code (fast)", function() Extra.dumpCast() end,
        "Writes game_dump_cast.txt: the full code of the fishing and reel modules, to read how the cast is called.")
    addButton(probes, "Remote Map", function() runRemoteMap() end, "Decompiles the game's scripts and lists every remote with its callers.")
    addButton(probes, "Read Callsites", function() runCallsiteRead() end)
    addButton(probes, "Dump Dialog Nodes", function() runDialogDump() end)
    addButton(probes, "Locate Remotes", function() runLocateRemotes() end)
    addButton(probes, "Arm / Disarm Session Dump", function() toggleDumpArm() end, "Writes the reel session fields at the next live reel.")

    local tours = Tabs.Scan:AddRightGroupbox("Map scans")
    tours:AddLabel("The tours teleport you around and bring you back at the end. Scan Islands only streams the map in and moves nobody.", true)
    addButton(tours, "Scan Islands (no teleport)", function() Extra.scanIslands() end)
    addButton(tours, "Scan Islands Tour (teleports)", function() Extra.scanIslandsTour() end)
    addButton(tours, "Scan Rods Tour (teleports)", function() Extra.scanRodsTour() end)
    addButton(tours, "Scan NPCs Tour (teleports)", function() Extra.scanNpcsTour() end)
    tours:AddDivider()
    addInput(tours, "ScanArea", "Area name for Scan Shops Here", "e.g. Ancient Temple",
        function() return Extra.scanArea or "" end, function(v) Extra.scanArea = string.sub(v, 1, 60) end)
    addButton(tours, "Scan Shops Here", function() Extra.scanShopsHere(Extra.scanArea or "") end,
        "Walk to a side area first: adds the rod and item prompts loaded around you under that area name.")
    addSlider(tours, "PromptRadius", "Prompt scan radius", 5, 200, 0, " studs",
        function() return Extra.promptRadius or 30 end, function(v) Extra.promptRadius = v end)
    addButton(tours, "Scan Prompts Near Me", function() Extra.scanPromptsNear(Extra.promptRadius or 30) end)

    local npcs = Tabs.Scan:AddLeftGroupbox("Shop and NPC probes")
    addButton(npcs, "Probe Shops", function() Extra.probeShops() end)
    addInput(npcs, "ProbeNpc", "NPC name for Probe Dialog", "e.g. Marc Merchant",
        function() return Extra.probeNpcName or "" end, function(v) Extra.probeNpcName = string.sub(v, 1, 60) end)
    addButton(npcs, "Probe NPC Dialog (teleports)", function() Extra.probeNpcDialog(Extra.probeNpcName or "") end,
        "Teleports next to the NPC, opens the dialog, writes every node to a file, comes back. Nothing is bought.")
    addInput(npcs, "ProbeRod", "Rod name for Probe View", "e.g. Steady Rod",
        function() return Extra.probeRodName or "" end, function(v) Extra.probeRodName = string.sub(v, 1, 60) end)
    addButton(npcs, "Probe View (teleports)", function() Extra.probeView(Extra.probeRodName or "") end)

    -- DEV -------------------------------------------------------------------------------
    local logBox = Tabs.Dev:AddLeftGroupbox("Logs")
    local logLabel = nil
    local shownVersion, shownCat = -1, ""
    local function selectedCat()
        local dd = Opt.Fisch_LogCat
        return dd and dd.Value or "All"
    end
    local function linesOf(cat, last)
        local list = Extra.logs[cat] or Extra.logs.All
        local from = math.max(1, #list - last + 1)
        local out = {}
        for i = from, #list do out[#out + 1] = list[i] end
        return table.concat(out, "\n")
    end
    local function clipboardFn()
        local Env = (getgenv and getgenv()) or {}
        return Env.setclipboard or Env.toclipboard
    end
    logBox:AddDropdown("Fisch_LogCat", { Text = "Category", Values = Extra.logCats, Default = 1,
        Callback = function() shownVersion = -1 end })
    logBox:AddToggle("Fisch_LogPrint", { Text = "Also print to the console", Default = false,
        Callback = function(v) Extra.logPrint = v and true or false end })
    addButton(logBox, "Copy This Category", function()
        local cat = selectedCat()
        local clip = clipboardFn()
        local text = table.concat(Extra.logs[cat] or {}, "\n")
        if clip then
            clip(text)
            log("dev: copied " .. #(Extra.logs[cat] or {}) .. " lines of " .. cat .. " to the clipboard")
        else
            log("dev: this executor has no clipboard function, use Save To File")
        end
    end)
    addButton(logBox, "Save To File", function()
        local cat = selectedCat()
        if writefile then
            writefile("dev_log_" .. string.lower(cat) .. ".txt", table.concat(Extra.logs[cat] or {}, "\n"))
            log("dev: saved " .. cat .. " to AMR/Fisch/dev_log_" .. string.lower(cat) .. ".txt")
        end
    end)
    addButton(logBox, "Clear All Logs", function()
        for _, c in ipairs(Extra.logCats) do Extra.logs[c] = {} end
        Extra.instTotal, Extra.instOk, Extra.istat = 0, 0, {}
        Extra.logVersion = Extra.logVersion + 1
    end)
    logLabel = logBox:AddLabel("no log lines yet", true)

    local instBox = Tabs.Dev:AddRightGroupbox("Instant catch")
    local instSummary = instBox:AddLabel("no reel yet", true)
    local instLog = instBox:AddLabel("no instant lines yet", true)
    addButton(instBox, "Copy Instant Log", function()
        local clip = clipboardFn()
        if clip then clip(table.concat(Extra.logs.Instant, "\n")) log("dev: copied the Instant log") end
    end)

    local function instantSummary()
        local s = Extra.istat or {}
        local function d(a, b) return (a and b) and string.format("%.2f s", b - a) or "-" end
        return string.format("Last reel: bar to move %s (%s), move to finish call %s, session %s\nFinish result: %s | Instant catches ok: %d of %d",
            d(s.barAt, s.moveAt), tostring(s.why or "-"), d(s.moveAt, s.fireAt),
            s.sessAt and ("ready " .. d(s.barAt, s.sessAt) .. " after the bar") or "not early",
            s.fireAt and (tostring(s.ok) .. " / " .. tostring(s.res)) or "-", Extra.instOk or 0, Extra.instTotal or 0)
    end

    -- ESP -------------------------------------------------------------------------------
    local pesp = Tabs.Esp:AddLeftGroupbox("Players")
    addToggle(pesp, "PlayerEsp", "Player ESP", "A highlight and a name tag with distance on every other player.")
    addToggle(pesp, "EspHealth", "Show health")
    addSlider(pesp, "EspMaxDist", "Max distance", 100, 10000, 0, " studs",
        function() return Cfg.Esp.maxDist end, function(v) Cfg.Esp.maxDist = v end)
    local eesp = Tabs.Esp:AddRightGroupbox("Events")
    eesp:AddLabel("Shows a tag over every fishing zone whose name contains one of the words below (Megalodon, Kraken, Isonade, hunts ...).", true)
    addToggle(eesp, "EventEsp", "Event ESP")
    addInput(eesp, "EspEvents", "Zone name words (comma separated)", "e.g. Megalodon, Kraken",
        function() return Cfg.Esp.events end, function(v) Cfg.Esp.events = string.sub(v, 1, 300) end)
    task.spawn(function()
        while Run.alive do
            pcall(Extra.bobberTick)
            task.wait()
        end
    end)
    task.spawn(function()
        while Run.alive do
            if (State.AutoTreasure or State.AutoWorldChests) and not Teleporting then pcall(Extra.treasureRun) end
            task.wait(3)
        end
    end)
    task.spawn(function()
        while Run.alive do
            pcall(Extra.harpoonFinishTick)
            if State.AppraiserLog and not Extra.appraiserHooked then pcall(Extra.appraiserHook) end
            task.wait(0.2)
        end
    end)
    task.spawn(function()
        while Run.alive do
            RunService.Heartbeat:Wait()
            pcall(Extra.harpoonHoverTick)
        end
    end)
    task.spawn(function()
        while Run.alive do
            if State.AutoHarpoonFire and not Teleporting then pcall(Extra.harpoonFireTick) end
            task.wait(1)
        end
    end)
    task.spawn(function()
        local n = 0
        while Run.alive do
            n += 1
            if n % 40 == 0 then pcall(Extra.readWorld) end
            pcall(Extra.espTick)
            pcall(Extra.safeTick)
            pcall(Extra.trackSafe)
            if n % 12 == 0 then pcall(Extra.scanTags) end
            task.wait(0.25)
        end
        pcall(Extra.espClear)
    end)

    -- HOTBAR ----------------------------------------------------------------------------
    -- A small panel on the screen, in the menu's colours, with the functions picked here: toggles switch, buttons run. Drag it by its title.
    Extra.hotbarCatalog = {
        { label = "Auto Cast", key = "AutoCast" }, { label = "Instant Cast", key = "InstantCast" }, { label = "Instant Bobber", key = "InstantBobber" }, { label = "Auto Shake", key = "AutoShake" },
        { label = "Auto Reel", key = "AutoReel" }, { label = "Instant Reel", key = "InstantReel" }, { label = "Reel Snap", key = "ReelSnap" },
        { label = "Auto Equip Rod", key = "AutoEquip" }, { label = "Auto Sell All", key = "AutoSell" },
        { label = "Auto Favourite", key = "AutoFavourite" }, { label = "Auto Appraise", key = "AutoAppraise" },
        { label = "Freeze Fish", key = "FreezeFish" }, { label = "No Fail", key = "NoFail" }, { label = "Fill Reel Bar", key = "FillBar" },
        { label = "Progress Modifier", key = "ProgMod" }, { label = "Speed", key = "Speed" }, { label = "Fly", key = "Fly" },
        { label = "NoClip", key = "NoClip" }, { label = "Infinite Jump", key = "InfJump" }, { label = "Walk On Water", key = "WalkWater" },
        { label = "Anti AFK", key = "AntiAFK" }, { label = "Freeze Character", key = "FreezeChar" }, { label = "FPS Booster", key = "FPSBoost" },
        { label = "Fullbright", key = "Fullbright" }, { label = "No Fog", key = "NoFog" }, { label = "Event Alerts", key = "EventAlerts" },
        { label = "Caught Fish Notifications", key = "CatchNotify" }, { label = "Go by boat", key = "ZoneBoat" },
        { label = "Auto Treasure Chests", key = "AutoTreasure" }, { label = "Auto Harpoon Finish", key = "AutoHarpoonFinish" }, { label = "Auto Harpoon Fire", key = "AutoHarpoonFire" }, { label = "Hover Above Fish", key = "AutoHarpoonHover" }, { label = "Safe Mode", key = "SafeMode" }, { label = "Player ESP", key = "PlayerEsp" }, { label = "Event ESP", key = "EventEsp" },
        { label = "[button] Unstuck", fn = function() Extra.unstuck() end },
        { label = "[button] Sell All", fn = function() doSell(true) end },
        { label = "[button] Favourite Now", fn = function() favouriteSweep(true) end },
        { label = "[button] Appraise", fn = function() doAppraise(true) end },
        { label = "[button] Claim Daily Reward", fn = function() claimDaily() end },
        { label = "[button] Equip Rod", fn = function() Extra.equipRod(Extra.GearSel.rod) end },
        { label = "[button] Hop To Random Server", fn = function() hopRandomServer() end },
    }
    local hotLabels = {}
    for _, it in ipairs(Extra.hotbarCatalog) do hotLabels[#hotLabels + 1] = it.label end
    Extra.hotbarPos = { 20, 220 }
    do
        local okr, raw = pcall(function() return isfile and isfile("fisch_hotbar.json") and readfile("fisch_hotbar.json") end)
        if okr and type(raw) == "string" then
            local okd, d = pcall(function() return HttpService:JSONDecode(raw) end)
            if okd and type(d) == "table" and type(d[1]) == "number" and type(d[2]) == "number" then Extra.hotbarPos = d end
        end
    end
    Extra.hotbarConns = {}
    function Extra.hotbarDestroy()
        if Extra.hotbar and Extra.hotbar.gui then pcall(function() Extra.hotbar.gui:Destroy() end) end
        Extra.hotbar = nil
        for _, c in ipairs(Extra.hotbarConns) do pcall(function() c:Disconnect() end) end
        Extra.hotbarConns = {}
    end
    function Extra.hotbarRefresh()
        local hb = Extra.hotbar
        if not hb then return end
        local S = Library.Scheme
        for _, row in ipairs(hb.rows) do
            if row.item.key then
                row.ind.BackgroundColor3 = State[row.item.key] and S.AccentColor or S.MainColor
            end
        end
    end
    function Extra.hotbarBuild()
        Extra.hotbarDestroy()
        local show = Opt.Fisch_HotbarShow and Opt.Fisch_HotbarShow.Value
        if show == false or not Library.ScreenGui then return end
        local picked = {}
        local v = Opt.Fisch_HotbarItems and Opt.Fisch_HotbarItems.Value or {}
        for k, val in pairs(v) do
            if val == true then picked[k] = true elseif type(k) == "number" and type(val) == "string" then picked[val] = true end
        end
        local items = {}
        for _, it in ipairs(Extra.hotbarCatalog) do if picked[it.label] then items[#items + 1] = it end end
        if #items == 0 then return end
        local S = Library.Scheme
        local W, ROW, TITLE = 184, 28, 26
        local gui = Instance.new("Frame")
        gui.Name = "FischHotbar"
        gui.Size = UDim2.fromOffset(W, TITLE + #items * ROW + 6)
        do
            -- a position saved off screen (dragged past the edge, or a smaller window) is pulled back inside
            local cam = Workspace.CurrentCamera
            local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
            Extra.hotbarPos[1] = math.clamp(Extra.hotbarPos[1], 0, math.max(0, vp.X - 80))
            Extra.hotbarPos[2] = math.clamp(Extra.hotbarPos[2], 0, math.max(0, vp.Y - 80))
        end
        gui.Position = UDim2.fromOffset(Extra.hotbarPos[1], Extra.hotbarPos[2])
        gui.BackgroundColor3 = S.BackgroundColor
        gui.BorderSizePixel = 0
        gui.ZIndex = 60
        gui.Parent = Library.ScreenGui
        Library:AddToRegistry(gui, { BackgroundColor3 = "BackgroundColor" })
        local gs = Instance.new("UIStroke")
        gs.Color = S.OutlineColor
        gs.Parent = gui
        Library:AddToRegistry(gs, { Color = "OutlineColor" })
        local gc = Instance.new("UICorner")
        gc.CornerRadius = UDim.new(0, 6)
        gc.Parent = gui

        local title = Instance.new("TextButton")
        title.AutoButtonColor = false
        title.Size = UDim2.new(1, 0, 0, TITLE)
        title.BackgroundColor3 = S.MainColor
        title.BorderSizePixel = 0
        title.Text = "Hotbar"
        title.TextColor3 = S.FontColor
        title.FontFace = S.Font
        title.TextSize = 14
        title.ZIndex = 61
        title.Parent = gui
        Library:AddToRegistry(title, { BackgroundColor3 = "MainColor", TextColor3 = "FontColor" })
        local tc = Instance.new("UICorner")
        tc.CornerRadius = UDim.new(0, 6)
        tc.Parent = title

        local rows = {}
        for i, it in ipairs(items) do
            local b = Instance.new("TextButton")
            b.AutoButtonColor = false
            b.Size = UDim2.new(1, -12, 0, ROW - 4)
            b.Position = UDim2.fromOffset(6, TITLE + 4 + (i - 1) * ROW)
            b.BackgroundColor3 = S.MainColor
            b.BorderSizePixel = 0
            b.Text = (string.gsub(it.label, "^%[button%] ", ""))
            b.TextXAlignment = Enum.TextXAlignment.Left
            b.TextColor3 = S.FontColor
            b.FontFace = S.Font
            b.TextSize = 13
            b.ZIndex = 61
            b.Parent = gui
            Library:AddToRegistry(b, { BackgroundColor3 = "MainColor", TextColor3 = "FontColor" })
            local pad = Instance.new("UIPadding")
            pad.PaddingLeft = UDim.new(0, 8)
            pad.Parent = b
            local bc = Instance.new("UICorner")
            bc.CornerRadius = UDim.new(0, 4)
            bc.Parent = b
            local ind = nil
            if it.key then
                ind = Instance.new("Frame")
                ind.Size = UDim2.fromOffset(14, 14)
                ind.AnchorPoint = Vector2.new(1, 0.5)
                ind.Position = UDim2.new(1, -6, 0.5, 0)
                ind.BackgroundColor3 = S.MainColor
                ind.BorderSizePixel = 0
                ind.ZIndex = 62
                ind.Parent = b
                local is = Instance.new("UIStroke")
                is.Color = S.OutlineColor
                is.Parent = ind
                Library:AddToRegistry(is, { Color = "OutlineColor" })
                local ic = Instance.new("UICorner")
                ic.CornerRadius = UDim.new(0, 3)
                ic.Parent = ind
            else
                b.TextColor3 = S.AccentColor
                Library:AddToRegistry(b, { TextColor3 = "AccentColor" })
            end
            b.MouseButton1Click:Connect(function()
                if it.key then
                    local nv = not State[it.key]
                    local tg = Library.Toggles and Library.Toggles["Fisch_" .. it.key]
                    if tg then tg:SetValue(nv) else State[it.key] = nv end
                    Extra.hotbarRefresh()
                else
                    task.spawn(function()
                        local ok, err = pcall(it.fn)
                        if not ok then log("hotbar button \"" .. it.label .. "\" failed: " .. tostring(err)) end
                    end)
                end
            end)
            rows[#rows + 1] = { item = it, ind = ind }
        end

        local dragging, dragStart, startPos = false, nil, nil
        title.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging, dragStart, startPos = true, input.Position, gui.Position
                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then
                        dragging = false
                        Extra.hotbarPos = { gui.Position.X.Offset, gui.Position.Y.Offset }
                        if writefile then pcall(writefile, "fisch_hotbar.json", HttpService:JSONEncode(Extra.hotbarPos)) end
                    end
                end)
            end
        end)
        Extra.hotbarConns[#Extra.hotbarConns + 1] = UIS.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                local d = input.Position - dragStart
                gui.Position = UDim2.fromOffset(startPos.X.Offset + d.X, startPos.Y.Offset + d.Y)
            end
        end)
        Extra.hotbar = { gui = gui, rows = rows }
        Extra.hotbarRefresh()
    end

    local hbox = Tabs.Hotbar:AddLeftGroupbox("Hotbar")
    hbox:AddLabel("Pick the functions you want on the screen. Toggles switch on a tap, buttons run. Drag the panel by its title; its place is remembered.", true)
    hbox:AddToggle("Fisch_HotbarShow", { Text = "Show hotbar", Default = true, Callback = function() Extra.hotbarBuild() end })
    hbox:AddDropdown("Fisch_HotbarItems", { Text = "Functions on the hotbar", Values = hotLabels, Multi = true, Searchable = true,
        Default = { "Auto Cast", "Auto Shake", "Auto Reel", "Instant Reel" }, Callback = function() Extra.hotbarBuild() end })
    addButton(hbox, "Reset Hotbar Position", function()
        Extra.hotbarPos = { 20, 220 }
        Extra.hotbarBuild()
    end)
    task.spawn(function()
        while Run.alive do
            pcall(Extra.hotbarRefresh)
            task.wait(0.2)
        end
    end)

    -- live status line + cleanup ---------------------------------------------------------
    task.spawn(function()
        while Run.alive do
            local text = trackerText()
            pcall(function()
                statusLabel:SetText(text)
                if histShown then histLabel:SetText(historyText()) end
            end)
            pcall(function()
                local cat = selectedCat()
                if shownVersion ~= Extra.logVersion or shownCat ~= cat then
                    shownVersion, shownCat = Extra.logVersion, cat
                    local body = linesOf(cat, 40)
                    logLabel:SetText(body ~= "" and body or "no log lines yet")
                    local ib = linesOf("Instant", 25)
                    instLog:SetText(ib ~= "" and ib or "no instant lines yet")
                end
                instSummary:SetText(instantSummary())
            end)
            task.wait(0.5)
        end
    end)

    pcall(function() Library:OnUnload(function() Run.alive = false Extra.hotbarDestroy() end) end)

    -- the hub's own Settings tab (menu keybind, theme, config manager); dropdown picks are not worth saving
    Abysall.SavePath = "Fisch/Game"
    SaveManager:SetIgnoreIndexes({ "Fisch_IslandSel", "Fisch_LogCat" })
    Abysall.Interface.ApplySettingsTab(Window)
    pcall(Extra.hotbarBuild)

    pcall(function()
        Library:Notify({ Title = "Fisch", Description = "Fisch module loaded.", Time = 4 })
    end)
    return Window
end

--==================== MAIN ====================
Stats.startMoney = moneyNow()
loadIslands()
watchBackpackForCatches()

UIS.JumpRequest:Connect(function()
    if not Run.alive or not State.InfJump then return end
    local c = character()
    local hum = c and c:FindFirstChildOfClass("Humanoid")
    if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

LocalPlayer.Idled:Connect(function()
    if not Run.alive or not State.AntiAFK then return end
    VU:CaptureController()
    VU:ClickButton2(Vector2.new(0, 0))
end)

task.spawn(function()
    while Run.alive do
        if State.AutoEquip then pcall(doEquip) end
        task.wait(1)
    end
end)

-- Evaluate the sale before each cast, rather than waiting for the five-second sell tick.
local function updateSellPending()
    local n = bagCount()
    local bagFull = n ~= nil and n >= Cfg.BagLimit and (os.clock() - lastSell) >= Cfg.BagCooldownSecs
    local due = bagFull or (os.clock() - lastSell) >= Cfg.SellEverySecs
    -- a round that direct sell has not tried yet does not hold the cast loop: no teleport is needed for it
    sellPending = State.AutoSell and State.TripSell and due and not directEligible()
    return due
end

-- cast loop. Two triggers: the reel bar closed Cfg.Cast.afterCatchSecs ago (castPending), or the fallback
-- Cfg.CastStepSecs has passed since the last cast. Neither fires while the reel bar or the shake button is showing.
task.spawn(function()
    while Run.alive do
        updateSellPending()
        if State.AutoCast and not Teleporting and not sellBusy and not sellPending then
            local now = os.clock()
            local afterCatch = castPending and (now - reelEndedAt) >= Cfg.Cast.afterCatchSecs
            local fallback = (now - lastCastAt) >= Cfg.CastStepSecs
                and (not lineOut or (now - lineOutAt) >= Cfg.LineWaitSecs)
            if (afterCatch or fallback) and not reelActive() and not shakeShowing() then
                castPending = false
                local okc, errc = pcall(doCast)
                castingNow = false
                if not okc then
                    -- a failed cast must not leave the mouse button held down
                    log("cast failed: " .. tostring(errc))
                    pcall(function()
                        local cam = Workspace.CurrentCamera
                        if cam then
                            local vs = cam.ViewportSize
                            VIM:SendMouseButtonEvent(vs.X / 2, vs.Y * 0.6, 0, false, game, 0)
                        end
                    end)
                    lastCastAt = os.clock()
                end
            end
        else
            castPending = false
        end
        task.wait(Cfg.Cast.pollSecs)
    end
end)

task.spawn(function()
    while Run.alive do
        if State.AutoShake then pcall(doShake) end
        task.wait(math.max(0.03, Cfg.ShakeMs / 1000))
    end
end)

-- character toggles loop. On retire it switches every toggle off once so nothing stays anchored, collidable-off or dimmed.
task.spawn(function()
    while Run.alive do
        pcall(applyFreeze)
        pcall(applyNoClip)
        pcall(applyFps)
        pcall(applySpeed)
        pcall(applyFly)
        local okW, errW = pcall(Extra.applyWorld)
        if not okW and not Extra.worldErr then Extra.worldErr = true log("world features failed: " .. tostring(errW)) end
        RunService.Stepped:Wait()
    end
    State.FreezeChar, State.NoClip, State.FPSBoost = false, false, false
    State.Speed, State.Fly = false, false
    State.Fullbright, State.NoFog, State.WalkWater = false, false, false
    pcall(Extra.applyWorld)
    pcall(applySpeed)
    pcall(applyFreeze)
    pcall(applyNoClip)
    pcall(applyFps)
end)

-- reel loop. The reel bar is visible and static for a while before the fish bites, so "live" means the fish has moved.
-- At the live moment the session table is found once (when Instant Reel, Reel Snap or a session tweak needs it, or a dump is armed).
-- Reel Snap decides keep or snap from the fish name and weight; a snap ends the reel with win = false.
-- Instant Reel = nothing is played; the moment the fish or the player bar moves (property-changed signals, checked again every frame) the
-- game's own EndMinigame(session, win) is called once, with the session table already found while the bar was static. If the bar is
-- still open Cfg.Instant.waitSecs after that (or the session is missing after 0.6 s), the controller takes over.
-- When the bar closes, castPending is set so the cast loop recasts after Cfg.Cast.afterCatchSecs.
local reelFirstX = nil   -- fish x relative to the bar (baseline), nil until the bar has settled
local reelFirstP = nil   -- player bar x relative to the bar (baseline)
local reelLiveAt = nil
local instantFiredAt = nil
local reelSession = nil
local reelWasActive = false
Extra.istat = {}
Extra.motionConns = {}

local function needSession()
    return State.InstantReel or State.ReelSnap or State.FreezeFish or State.NoFail or State.FillBar or State.ProgMod
end

-- fish and player bar x relative to the bar: a slide or resize of the whole bar does not change them
local function barSample()
    local bar = reelBar()
    if not guiShowing(bar) then return nil end
    local fish = bar:FindFirstChild(Cfg.Gui.reelFish)
    local ply = bar:FindFirstChild(Cfg.Gui.reelPlayer)
    if not (fish and ply and fish:IsA("GuiObject") and ply:IsA("GuiObject")) then return nil end
    local bx = bar.AbsolutePosition.X
    local fx = fish.AbsolutePosition.X + fish.AbsoluteSize.X / 2 - bx
    local px = ply.AbsolutePosition.X + ply.AbsoluteSize.X / 2 - bx
    if fx ~= fx or px ~= px then return nil end
    return fx, px
end

-- The finish. Called from the move detection, from the session search and from the loop, so whichever comes last fires it at once.
function Extra.tryFire()
    if not State.InstantReel or reelLiveAt == nil or instantFiredAt ~= nil then return end
    local now = os.clock()
    if now - reelLiveAt < Cfg.Instant.minLiveSecs then return end
    if State.ReelSnap and not Extra.snapDone then return end        -- Reel Snap decides keep or snap first
    if reelSession == nil and now - reelLiveAt <= 3 then return end   -- wait for the session table, 3 s at most
    instantFiredAt = now
    local s = reelSession
    local ist = Extra.istat
    ist.fireAt = now
    trace(string.format("finishing %.3f s after the move, session %s", now - reelLiveAt, s and "in hand" or "MISSING (3 s timeout)"))
    task.spawn(function()
        local ok, res = pcall(doInstantReel, s)
        ist.ok, ist.res = ok, res
        Extra.instTotal = (Extra.instTotal or 0) + 1
        if ok and res == true then Extra.instOk = (Extra.instOk or 0) + 1 end
        trace("EndMinigame call: pcall=" .. tostring(ok) .. " result=" .. tostring(res))
    end)
end

-- The reel just became live (the fish or the player bar moved).
local function goLive(why)
    if reelLiveAt ~= nil or not reelWasActive then return end
    reelLiveAt = os.clock()
    reelIsLive = true
    local ist = Extra.istat
    ist.moveAt, ist.why = reelLiveAt, why
    if State.InstantReel then
        trace(string.format("%s moved, reel live %.2f s after the bar showed, session %s", why, reelLiveAt - (Extra.barShownAt or reelLiveAt),
            reelSession and "ready" or "not yet"))
    end
    Extra.tryFire()
    if Scan.dumpArmedAt then
        Scan.dumpArmedAt = nil
        runSessionDump()
    end
    if needSession() then
        task.spawn(function()
            local s, why2 = reelSession, nil
            for attempt = 1, 4 do
                if s then break end
                -- the previous reel's table is skipped, except on the last try: if the game reuses one table for every reel it is the right one
                s, why2 = findReelSession(attempt < 4 and Extra.lastSession or nil)
                if not s and attempt < 4 then task.wait(0.4) end
                if not reelWasActive then return end
            end
            reelSession = s
            if not s then
                log("reel session NOT found: " .. tostring(why2))
                Extra.snapDone = true
                return
            end
            log("reel session found")
            pcall(applyReelOnce, s)
            if State.ReelSnap then
                local keep, desc = snapVerdict(s)
                if keep == nil then
                    log("reel snap: " .. desc .. ", nothing snapped")
                elseif keep then
                    log("reel snap: keep " .. desc)
                else
                    log("reel snap: snap " .. desc)
                    instantFiredAt = os.clock()
                    pcall(endReel, s, false, "reel snap")
                end
            end
            Extra.snapDone = true
            Extra.tryFire()
        end)
    end
end

-- Any change of the fish or player bar position is checked at once (the signals fire in the same frame as the change); the loop
-- checks again every frame as a backup. While the bar is settling the baseline just follows the current position.
function Extra.checkMotion()
    if reelLiveAt ~= nil or not reelWasActive then return end
    local fx, px = barSample()
    if not fx then return end
    if reelFirstX == nil or os.clock() < (Extra.settledAt or 0) then
        reelFirstX, reelFirstP = fx, px
        return
    end
    local eps = Cfg.Instant.liveMovePx
    if math.abs(fx - reelFirstX) > eps then
        goLive("fish")
    elseif Cfg.Instant.triggerOnPlayerBar and math.abs(px - reelFirstP) > eps then
        goLive("player bar")
    end
end

function Extra.disconnectMotion()
    for _, c in ipairs(Extra.motionConns) do pcall(function() c:Disconnect() end) end
    Extra.motionConns = {}
end

function Extra.connectMotion()
    Extra.disconnectMotion()
    local bar = reelBar()
    if not bar then return end
    for _, nm in ipairs({ Cfg.Gui.reelFish, Cfg.Gui.reelPlayer }) do
        local o = bar:FindFirstChild(nm)
        if o and o:IsA("GuiObject") then
            local okc, conn = pcall(function() return o:GetPropertyChangedSignal("AbsolutePosition"):Connect(Extra.checkMotion) end)
            if okc and conn then Extra.motionConns[#Extra.motionConns + 1] = conn end
        end
    end
end

task.spawn(function()
    while Run.alive do
        if Scan.dumpArmedAt and os.clock() - Scan.dumpArmedAt > Cfg.Scan.dumpWaitSecs then
            Scan.dumpArmedAt = nil
            log("session dump: no live reel within " .. Cfg.Scan.dumpWaitSecs .. " seconds, disarmed, nothing dumped")
        end
        if reelActive() then
            if not reelWasActive then
                reelWasActive = true
                Extra.barShownAt = os.clock()
                Extra.settledAt = Extra.barShownAt + Cfg.Instant.settleSecs
                Extra.noLiveWarned, Extra.snapDone = false, false
                Extra.sessTries, Extra.sessTry, Extra.sessSearching = 0, 0, false
                Extra.istat = { barAt = Extra.barShownAt }
                Extra.connectMotion()
                if State.InstantReel then trace("reel bar up, waiting for the fish or the bar to move") end
            end
            if State.InstantReel and reelLiveAt == nil and not Extra.noLiveWarned
                and os.clock() - (Extra.barShownAt or os.clock()) > 6 then
                Extra.noLiveWarned = true
                local fx, px = barSample()
                trace(string.format("bar up 6 s and nothing moved. fish=%s bar=%s baseline fish=%s bar=%s",
                    tostring(fx), tostring(px), tostring(reelFirstX), tostring(reelFirstP)))
            end
            if Cfg.Instant.earlySearch and needSession() and reelSession == nil and not Extra.sessSearching
                and (Extra.sessTries or 0) < 6 and os.clock() - (Extra.sessTry or 0) > 0.4 then
                Extra.sessSearching, Extra.sessTry = true, os.clock()
                Extra.sessTries = (Extra.sessTries or 0) + 1
                local myReel = Extra.reelId or 0
                task.spawn(function()
                    local s = findReelSession(Extra.lastSession)
                    if s and reelSession == nil and (Extra.reelId or 0) == myReel then
                        reelSession = s
                        Extra.istat.sessAt = os.clock()
                        if State.InstantReel then
                            trace(string.format("session ready %.2f s after the bar showed", os.clock() - (Extra.barShownAt or os.clock())))
                        end
                        Extra.tryFire()
                    end
                    Extra.sessSearching = false
                end)
            end
            Extra.checkMotion()
            reelIsLive = reelLiveAt ~= nil
            if reelSession then pcall(applyReelTick, reelSession) end
            if State.InstantReel then
                Extra.tryFire()
                local now = os.clock()
                local backup = (instantFiredAt ~= nil and now - instantFiredAt >= Cfg.Instant.waitSecs)
                    or (reelLiveAt ~= nil and reelSession == nil and now - reelLiveAt > 0.6)
                if backup then pcall(doReelStep) else pcall(setReelHold, false) end
            elseif State.AutoReel then
                pcall(doReelStep)
            else
                pcall(setReelHold, false)
                reelPrev = nil
            end
        else
            if reelWasActive then
                reelWasActive = false
                Extra.disconnectMotion()
                Extra.reelId = (Extra.reelId or 0) + 1
                Extra.sessSearching = false
                if instantFiredAt ~= nil then task.delay(0.6, Extra.restoreControls) end
                Extra.lastSession = reelSession or Extra.lastSession
                reelEndedAt = os.clock()
                castPending = true
                lineOut = false
            end
            reelIsLive = false
            reelFirstX, reelFirstP, reelLiveAt, instantFiredAt, reelSession = nil, nil, nil, nil, nil
            pcall(setReelHold, false)
            reelPrev = nil
        end
        RunService.Heartbeat:Wait()
    end
    pcall(setReelHold, false)
    Extra.disconnectMotion()
end)

-- A pending trip owns the gap after the reel and before the next cast.
task.spawn(function()
    local waitingLogged = false
    local retryAt = 0
    local fails = 0
    while Run.alive do
        local due = updateSellPending()
        if not sellPending then waitingLogged = false end
        if State.AutoSell and due and not sellBusy and os.clock() >= retryAt then
            local direct = directEligible() and ownsPass(Cfg.Money.sellGamepass) == false
            if direct and (shakeShowing() or reelActive()) then
                -- direct sell waits out a shake or reel only, not a line sitting in the water
            elseif not direct and State.TripSell and (lineOut or castingNow or shakeShowing() or reelActive()) then
                if not waitingLogged then
                    log("sell: due, waiting for the line to come in before the trip")
                    waitingLogged = true
                end
                -- Use the existing line timeout only when no fishing UI or cast is active.
                if lineOut and not castingNow and not shakeShowing() and not reelActive()
                    and os.clock() - lineOutAt >= Cfg.LineWaitSecs then
                    lineOut = false
                    log("sell: line wait timed out with no fishing UI; clearing stale line state")
                end
            elseif not Teleporting then
                sellBusy = true
                local sok, ran = pcall(doSell)
                sellBusy = false
                if sok and ran ~= false then
                    lastSell = os.clock()
                    sellPending = false
                    waitingLogged = false
                    fails = 0
                else
                    -- back-off: 5 s, 10 s, 15 s ... up to Cfg.Money.retryMaxSecs, so a trip that keeps failing does not teleport every 5 s
                    fails += 1
                    local wait = math.min(Cfg.Money.retryMaxSecs, 5 * fails)
                    retryAt = os.clock() + wait
                    if not sok then log("sell failed: " .. tostring(ran)) end
                    log(string.format("sell: no sale this try (%d in a row), next try in %d s", fails, wait))
                end
            end
        end
        task.wait(0.1)
    end
    sellPending = false
    sellBusy = false
end)

task.spawn(function()
    while Run.alive do
        if State.AutoFavourite then pcall(favouriteSweep) end
        task.wait(Cfg.Fav.loopSecs)
    end
end)

task.spawn(function()
    while Run.alive do
        if State.AutoAppraise then pcall(doAppraise) end
        task.wait(Cfg.Money.appraiseSecs)
    end
end)

task.spawn(function()
    while Run.alive do
        if State.AutoBuyBait then pcall(doBuyBait) end
        task.wait(10)
    end
end)

-- Zone collector: every Cfg.Zones.autoSecs the zone parts loaded around you are added to the remembered list, and the zone
-- buttons are rebuilt when a new spot turned up.
task.spawn(function()
    local knownSpots = -1
    while Run.alive do
        local ok, byName, names = pcall(collectZones)
        if ok and byName then
            local total = 0
            for _, rec in pairs(byName) do total += #rec.parts end
            if total ~= knownSpots then
                if knownSpots >= 0 and zoneListHook then pcall(zoneListHook) end
                knownSpots = total
            end
        end
        task.wait(Cfg.Zones.autoSecs)
    end
end)

task.spawn(function()
    while Run.alive do
        if State.EventAlerts then pcall(Extra.eventScan) end
        task.wait(15)
    end
end)

local uiOk, uiRes = pcall(buildUI)
if uiOk then
    Run.gui = uiRes
else
    log("the panel failed to build: " .. tostring(uiRes))
end
log("loaded")
end)
if not Ran then
    shared.AMRFisch = nil
    Boot.Print("Fisch module failed: " .. tostring(Why))
    error(tostring(Why), 0)
end
