---@diagnostic disable: lowercase-global
---@diagnostic disable: undefined-global
---@diagnostic disable: undefined-field


require "ItemManager"
require "StaticObjectGetters"
require "DatabaseInfo"
require "ArchipelagoLists"

local UEHelpers = require("UEHelpers")
local pc = UEHelpers:GetPlayerController() -- required for getting world context
local AP = require "lua-apclientpp"
ItemIndexFNAME = FName("APItemIndex")
-- global to this mod
local game_name = "Octopath Traveler 2"
local items_handling = 7  -- full remote
local client_version = {0, 5, 1}  -- optional, defaults to lib version
local message_format = AP.RenderFormat.TEXT
---@type APClient
local ap = nil
local checked_locations = {}
ScoutedLocations = {}
local inventory = {} -- dict of index to item sent from the server
local CurrentIndexFromServer = 0

ChapterUnlocks = {
        ["Hikari Chapter1 Unlock"]                          = false, --"Hikari1",
		["Hikari Chapter2 Unlock"]                          = false, --"Hikari2",
		["Hikari Chapter3 Unlock"]                          = false, --"Hikari3",
		["Hikari Chapter4 Unlock"]                          = false, --"Hikari4",
		["Hikari Chapter5 Unlock"]                          = false, --"Hikari5",
		["Ochette Chapter1 Unlock"]                         = false, --"Ochette1",
		["Ochette Chapter2 Acta Unlock"]                    = false, --"Ochette2A",
		["Ochette Chapter2 Tera Unlock"]                    = false, --"Ochette2T",
		["Ochette Chapter2 Glacis Unlock"]                  = false, --"Ochette2G",
		["Ochette Chapter3 Unlock"]                         = false, --"Ochette3",
		["Castti Chapter1 Unlock"]                          = false, --"Castti1",
		["Castti Chapter2 Sai Unlock"]                      = false, --"Castti2S",
		["Castti Chapter2 Winterbloom Unlock"]              = false, --"Castti2W",
		["Castti Chapter3 Unlock"]                          = false, --"Castti3",
		["Castti Chapter4 Unlock"]                          = false, --"Castti4",
		["Partitio Chapter1 Unlock"]                        = false, --"Partitio1",
		["Partitio Chapter2 Unlock"]                        = false, --"Partitio2",
		["Partitio Chapter3 Unlock"]                        = false, --"Partitio3",
		["Partitio Toto'haha Grand Terry Quest Unlock"]     = false, --"PartitioTGT",
		["Partitio Winterbloom Gramophone Quest Unlock"]    = false, --"PartitioWBG",
		["Partitio Sai Archives Quest Unlock"]              = false, --"PartitioSAQ",
		["Temenos Chapter1 Unlock"]                         = false, --"Temenos1",
		["Temenos Chapter2 Unlock"]                         = false, --"Temenos2",
		["Temenos Chapter3 Stormhail Unlock"]               = false, --"Temenos3S",
		["Temenos Chapter3 Crackridge Unlock"]              = false, --"Temenos3C",
		["Temenos Chapter4 Unlock"]                         = false, --"Temenos4",
		["Osvald Chapter1 Unlock"]                          = false, --"Osvald1",
		["Osvald Chapter3 Unlock"]                          = false, --"Osvald3",
		["Osvald Chapter4 Unlock"]                          = false, --"Osvald4",
		["Osvald Chapter5 Unlock"]                          = false, --"Osvald5",
		["Throne Chapter1 Unlock"]                          = false, --"Throne1",
		["Throne Chapter2 Mother Unlock"]                   = false, --"Throne2M",
		["Throne Chapter2 Father Unlock"]                   = false, --"Throne2F",
		["Throne Chapter3 Mother Unlock"]                   = false, --"Throne3M",
		["Throne Chapter3 Father Unlock"]                   = false, --"Throne3F",
		["Throne Chapter4 Unlock"]                          = false, --"Throne4",
		["Agnea Chapter1 Unlock"]                           = false, --"Agnea1",
		["Agnea Chapter2 Unlock"]                           = false, --"Agnea2",
		["Agnea Chapter3 Unlock"]                           = false, --"Agnea3",
		["Agnea Chapter4 Unlock"]                           = false, --"Agnea4",
		["Agnea Chapter5 Unlock"]                           = false, --"Agnea5",
		["Osvald and Partitio Chapter 1 Unlock"]            = false, --"OsvaldPartitio1",
		["Osvald and Partitio Chapter 2 Unlock"]            = false, --"OsvaldPartitio2",
		["Castti and Ochette Chapter 1 Unlock"]             = false, --"CasttiOchette1",
		["Castti and Ochette Chapter 2 Unlock"]             = false, --"CasttiOchette2",
		["Hikari and Agnea Chapter 1 Unlock"]               = false, --"HikariAgnea1",
		["Hikari and Agnea Chapter 2 Unlock"]               = false, --"HikariAgnea2",
		["Temenos and Throne Chapter 1 Unlock"]             = false, --"TemenosThrone1",
		["Temenos and Throne Chapter 2 Unlock"]             = false, --"TemenosThrone2",
		["Vide"]                                            = false, -- Finale
        ["Galdera"]                                         = false  -- Gate of finis
}
Characters = {
    ["Hikari"]   = false, --eFENCER
    ["Ochette"]  = false, --eHunter
    ["Castti"]   = false, --eALCHEMIST
    ["Partitio"] = false, --eMERCHANT
    ["Temenos"]  = false, --ePRIEST
    ["Osvald"]   = false, --ePROFESSOR
    ["Throne"]   = false, --eTHIEF
    ["Agnea"]    = false, --eDANCER
}
StartingCharacter = nil
StartingChapter = nil
FinshsedStartingChapter = false
ChangeStartingCharIcon = false
CharNameToMap = {
    ["Agnea"] =     "eMAP_Twn_Fst_1_1",
    ["Throne"] =    "eMAP_Twn_Cty_1_1",
    ["Ochette"] =   "eMAP_Twn_Isd_1_1",
    ["Hikari"] =    "eMAP_Twn_Dst_3_1",
    ["Temenos"] =   "eMAP_Twn_Mnt_1_1",
    ["Osvald"] =    "eMAP_Twn_Snw_1_1",
    ["Castti"] =    "eMAP_Twn_Sea_1_1",
    ["Partitio"] =  "eMAP_Twn_Wld_1_1",
}
-- list 1:osvald 2:castti etc, used for slot data 
local StartingCharacterToName = {
    "Osvald","Castti","Temenos","Ochette","Partitio","Agnea","Throne","Hikari"
}

local BitFlagDict = {
    --["RELEASE_MERCHANT_SHIP "] = {["Recieved"]=false, ["Index"]=7, ["Bitflag"]=256},
    ["The Grand Terry"]        = {["Recieved"] =false, ["Index"]=7,    ["Bitflag"]=256,   ["Operation"]="BitOr"}, -- 6400    Unlock the grand terry
    ["Hikari Chapter5 Unlock"] = {["Recieved"] =false, ["Index"]=1065, ["Bitflag"]=262144,["Operation"]="BitOr"}, -- OBJ_ONOFF_0660
    ["Temenos Chapter2 Unlock"] ={["Recieved"] =false, ["Index"]=796,  ["Bitflag"]=64,    ["Operation"]="BitNot"} -- MF_SHO_30_1100???

}

local IndexFNames = {
    [0] = FName("APItemIndex"),   -- 21110 (0 - 99)
    [1] = FName("APItemIndex1"),  -- 21111 (100 - 198)
    [2] = FName("APItemIndex2"),  -- 21112 (199 - 297)
    [3] = FName("APItemIndex3"),  -- 21113 (298 - 396)
    [4] = FName("APItemIndex4"),  -- 21114 (397 - 495)
    [5] = FName("APItemIndex5"),  -- 21115 (496 - 594)
    [6] = FName("APItemIndex6"),  -- 21116 (595 - 693)
    [7] = FName("APItemIndex7"),  -- 21117 (694 - 792)
    [8] = FName("APItemIndex8"),  -- 21118 (793 - 891)
    [9] = FName("APItemIndex9"),  -- 21119 (892 - 991)
    [10]= FName("APItemIndex10"), -- 21120 (992 - 1091)
}
local base_index = 21110

Goal = nil
APNameToChestID = {}
print("filling APName to Chest")
for ChestID, APName in pairs(ChestIDToName) do
    if APNameToChestID[APName]~=nil then
        print(APName)
    else
        APNameToChestID[APName] = ChestID
    end
end
-- TODO: user input
local host = "localhost"
local slot = "Player1"
local password = ""
local VictoryReached = false

function connect(server, slot, password)
    print("we are calling archipelago.lua connect")
    function on_socket_connected()
        print("Socket connected")
    end

    function on_socket_error(msg)
        print("Socket error: " .. msg)
    end

    function on_socket_disconnected()
        print("Socket disconnected")
    end

    function on_room_info()
        print("Room info")
        ap:ConnectSlot(slot, password, items_handling, {"Lua-APClientPP"}, client_version)
    end

    function on_slot_connected(slot_data)
        print("Slot connected")
        ap:ConnectUpdate(nil, {"Lua-APClientPP"})
        OpenDefaultChest("Your are now connected "..slot)
        PopupLoopHandle                 = LoopInGameThreadWithDelay(1500,PopupLoop)

        StartingCharacter = StartingCharacterToName[slot_data["StartingCharacter"]]
        StartingChapter   = StartingCharacter.." Chapter1 Unlock"
        Goal              = slot_data["Goal"] -- 0:Chapters, 1:Embers(McGuffins)
        FinalBoss         = slot_data["FinalBoss"] -- 0:None, 1:Vide, 2:Galdera
        RequiredChapters  = slot_data["RequiredChapters"] --amount of required chapters for go mode
        RequiredEmbers    = slot_data["SacredEmbersHuntRequired"]-- amount of mcguffins required for go mode

        if CharacterChapterToStoryID[StartingChapter]["index"]~=1 then -- if list isnt already correct
            for ChapterName,Info in pairs(CharacterChapterToStoryID) do
                Info["index"] = Info["index"]+1 -- make room to move the starting chapter to the beginning of the list
                print(ChapterName.." "..Info["index"].."\n")
            end
            CharacterChapterToStoryID[StartingChapter]["index"]=1 -- move the beginning chapter to the start of the list so it doesnt break/duplicate story flags
        end

        Characters[StartingCharacter] = true -- give player the starting character
        local locations_to_scout = {}
        for locationName, locationID in pairs(LocationNameToAPId) do
            table.insert(locations_to_scout,locationID)
        end
        ap:LocationScouts(locations_to_scout, false)

        SetStartingCharacterIcons()
    end


    function on_slot_refused(reasons)
        print("Slot refused: " .. table.concat(reasons, ", "))
        OpenDefaultChest("Slot refused: " .. table.concat(reasons, ", "))
        ---@diagnostic disable-next-line: cast-local-type
        ap = nil
        collectgarbage("collect")
        ClearAllDelayedActions()
    end

    function on_items_received(items)
        print("Items received:")
        
        for i, item in ipairs(items) do
            local itemName = APItemIdToName[item.item]
            local playerName = ap:get_player_alias(item.player)
            local index = item.index
        
            print("index " .. i .. " for item " .. item.item)
        
            -- store in inventory if new
            if inventory[index] == nil then 
                inventory[index] = itemName
                CurrentIndexFromServer = index
            end
        
            -- handle item type
            if ChapterUnlocks[itemName] == false then
                ChapterUnlocks[itemName] = true
            
            elseif Characters[itemName] == false then
                Characters[itemName] = true
            
            elseif BitFlagDict[itemName] ~= nil then
                print("setting bitflag item as received")
                BitFlagDict[itemName]["Recieved"] = true --look into this not working if reconnecting
            end
            if GetIndex() < index then 
                OnItemRecieve(itemName, playerName)
            end
        end
        VerifyStoryFlags()
        VerifyCharacters()
    end

    function on_location_info(items)
        print("Locations scouted:")
        for _, item in ipairs(items) do
            if ScoutedLocations[item.location]==nil then
               -- print("placing item "..ap:get_item_name(item.item,ap:get_player_game(item.player)).." in location"..item.location)
               -- print("apnamelength "..#APNameToChestID)
                local APLocationName = APLocationIdToName[item.location]
                if APLocationName == nil then
                    print("we sajdklajskl")
                end
                local chestID = APNameToChestID[APLocationName]
                if chestID==nil then
                    print("we have messed up")
                    break
                end
                ScoutedLocations[chestID] = {["ItemName"] = ap:get_item_name(item.item,ap:get_player_game(item.player)),["PlayerName"] = ap:get_player_alias(item.player)}
            end
        end
    end
    
    function on_location_checked(locations)
        print("calling location checked")
        print("Locations checked:" .. table.concat(locations, ", "))
        print("Checked locations: " .. table.concat(ap.checked_locations, ", "))
        for _, LocationID in ipairs(locations) do
            checked_locations[LocationID] = true
        end
    end

    function on_data_package_changed(data_package)
        print("Data package changed:")
        print(data_package)
    end

    function on_print(msg)
        print(msg)
    end

    function on_print_json(msg, extra)
        print(ap:render_json(msg, message_format))
        for key, value in pairs(extra) do
            -- print("  " .. key .. ": " .. tostring(value))
        end
    end

    function on_bounced(bounce)
        print("Bounced:")
        print(bounce)
    end

    function on_retrieved(map, keys, extra)
        print("Retrieved:")
        -- since lua tables won't contain nil values, we can use keys array
        for _, key in ipairs(keys) do
           print("  " .. key .. ": " .. tostring(map[key]))
           --print(tostring(map[key])=="30")
           -- this is probably not going to be good for other get stuff but it works for rn
            if VictoryReached==false and tostring(map[key])=="30" then
                print("making victoryreaced true")
                VictoryReached = true
                CancelDelayedAction(WinconHandle)
            end
        end
        -- extra will include extra fields from Get
        print("Extra:")
        for key, value in pairs(extra) do
            print("  " .. key .. ": " .. tostring(value))
        end
        -- both keys and extra are optional
    end

    function on_set_reply(message)
        print("Set Reply:")
        for key, value in pairs(message) do
            print("  " .. key .. ": " .. tostring(value))
            if key == "value" and type(value) == "table" then
                for subkey, subvalue in pairs(value) do
                    print("    " .. subkey .. ": " .. tostring(subvalue))
                end
            end
        end
    end

    local uuid = ""
    ap = AP(uuid, game_name, server);
    print("Connecting to " .. server .. " ...")
    ap:set_socket_connected_handler(on_socket_connected)
    ap:set_socket_error_handler(on_socket_error)
    ap:set_socket_disconnected_handler(on_socket_disconnected)
    ap:set_room_info_handler(on_room_info)
    ap:set_slot_connected_handler(on_slot_connected)
    ap:set_slot_refused_handler(on_slot_refused)
    ap:set_items_received_handler(on_items_received)
    ap:set_location_info_handler(on_location_info)
    ap:set_location_checked_handler(on_location_checked)
    ap:set_data_package_changed_handler(on_data_package_changed)
    ap:set_print_handler(on_print)
    ap:set_print_json_handler(on_print_json)
    ap:set_bounced_handler(on_bounced)
    ap:set_retrieved_handler(on_retrieved)
    ap:set_set_reply_handler(on_set_reply)
end

local GameOverTimer = 0
local VerifyStuffCounter = 0
local VerifyTitleScreen = 0
local MerchantPopupTimer = 0
local APPollHandle                    = nil
local WinconHandle                    = nil
local VerifyInventoryHandle           = nil
local VerifyCharactersHandle          = nil
local VerifyStoryFlagsHandle          = nil
local VerifyBitflagsHandle            = nil
local SetStartingCharacterIconsHandle = nil
local CheckLocationsHandle            = nil
local FillScoutedLocationsHandle      = nil
PopupLoopHandle                 = nil
function connectToAp(host, slot, password)
    connect(host, slot, password)
    APPollHandle                    = LoopInGameThreadWithDelay(1000,APPoll)
    WinconHandle                    = LoopInGameThreadWithDelay(1000,WinconPoll)
    VerifyInventoryHandle           = LoopInGameThreadWithDelay(1000,VerifyInventory)     
    VerifyCharactersHandle          = LoopInGameThreadWithDelay(1000,VerifyCharacters)   
    VerifyStoryFlagsHandle          = LoopInGameThreadWithDelay(1000,VerifyStoryFlags)   
    VerifyBitflagsHandle            = LoopInGameThreadWithDelay(1000,VerifyBitflags)
    SetStartingCharacterIconsHandle = LoopInGameThreadWithDelay(1000,SetStartingCharacterIcons)
    CheckLocationsHandle            = LoopInGameThreadWithDelay(1000,CheckLocations)
    FillScoutedLocationsHandle      = LoopInGameThreadWithDelay(1000,FillScoutedLocations)
    
end

function APPoll()
    if ap then
        ap:poll()
    end
end

function WinconPoll()
   if CheckGoal() == true and VictoryReached==false then
            ap:StatusUpdate(30) -- send wincon to server
            ap:Get({"_read_client_status_"..ap:get_team_number().."_"..ap:get_player_number()})   
    end
end

function CheckLocations()
    --status,CheckedLocations = pcall(CheckChests)
    CheckedLocations = CheckChests()
    if #CheckedLocations>0 then
        ap:LocationChecks(CheckedLocations)
        for _, APID in ipairs(CheckedLocations) do
            checked_locations[APID] = true
        end
    end
end


function connectToA(host, slot, password)
    MerchantPopup("Trying to connect") -- this has to be here or it will crash the game for some reason
    ExecuteAsync(function ()
    connect(host, slot, password)

    PopupQueue = {}
    
    while ap and false do
        ap:poll()
        -- could optimize some of this to be the chest the player is looking at with the player controller
        status,CheckedLocations = pcall(CheckChests)
        if #CheckedLocations>0 then
            ap:LocationChecks(CheckedLocations)
            for _, APID in ipairs(CheckedLocations) do
                checked_locations[APID] = true
            end
        end

        VerifyStuffCounter = VerifyStuffCounter+1
        VerifyTitleScreen = VerifyTitleScreen+1
        MerchantPopupTimer = MerchantPopupTimer+1
        
        pcall(FillScoutedLocations)
        if MerchantPopupTimer==2000 then
            print("calling popup loop")
            if allowPopups then
                PopupLoop()
            end
            MerchantPopupTimer=0
        end

        -- run every 30 frames
        if VerifyStuffCounter==30 then
           -- print("verifying stuff")
            VerifyInventory()
            VerifyCharacters()
            VerifyStoryFlags()
            VerifyBitflags()
            -- if goal is chapter count
            
            
            VerifyStuffCounter = 0
            --print("verifying stuff2")
        end

        -- runs every 120 frames, 
        if VerifyTitleScreen==120 then
            --print("verifying titlescreen")
            SetStartingCharacterIcons()
            VerifyTitleScreen=0
        end
    end
    end)
end

function disconnect()
---@diagnostic disable-next-line: cast-local-type
    checked_locations = {}
---@diagnostic disable-next-line: cast-local-type
    ap = nil
    collectgarbage("collect")
    ClearAllDelayedActions()
end



function SetGoModeVide()
    local SaveGame = GetSaveGame()
    local LevelManagerUtil = GetLevelManagerUtil()
    local EventManager = GetEventManager()
    ChapterUnlocks["Vide"] = true
    local VideStoryInfo = CharacterChapterToStoryID["Vide"]
    -- if Vide is in  the main story data and they are in vidania
    if SaveGame.MainStoryData[VideStoryInfo["index"]].State == 1 and LevelManagerUtil:GetNowLevelName()==FName("Dng_Atl_3_1") then
        print("Playing Event")
        EventManager:PlayEvent(FString("MS_END_30_0500"),nil) --play event to start the fight against vide
        print("Played Event")
    end
end

function CheckGoal()
    if VictoryReached == true then
        return True
    end
    local GoalReached = false


    if Goal == 0 and CheckChapterGoal() then -- chapters
        GoalReached=true
    elseif Goal == 1 and CheckMcguffin()then -- Mcguffin
        GoalReached=true
    end
    if GoalReached then  -- no boss is required so return true
        if FinalBoss==0 then
            return True
        elseif FinalBoss==1 then --if goal is to beat vide
            SetGoModeVide()
            return CheckVide()
        elseif FinalBoss==2 and CheckGaldera() then
            return True
        end
    end
    return False
end

function CheckChapterGoal()
    --print(FinishedChapterCount() >= RequiredChapters)
    return FinishedChapterCount() >= RequiredChapters 
end

function CheckMcguffin()
    -- to do make get from inventory
    return GetfromInventory("Sacred Embers") >= RequiredEmbers
end

function CheckVide()
    local SaveGame = GetSaveGame()
    return SaveGame.MainStoryData[CharacterChapterToStoryID["Vide"]["index"]].State == 5
end

function CheckGaldera()

end

function FillScoutedLocations()
    local AllLodadedChests = GetAllChests()
    local TextDB = GetGameTextDB()
    if AllLodadedChests==nil or TextDB==nil then
        return
    end

    for _, Chest in ipairs(AllLodadedChests) do
        if ScoutedLocations[Chest.ObjectData.ID] ~= nil and Chest.ObjectData.HaveItemLabel:ToString() ~= "APItem".._ and Chest.IsOpenFlag == false then
            if Chest.ObjectData.IsMoney == true then
            ---@diagnostic disable-next-line: inject-field
                Chest.ObjectData.IsMoney = false
            end
            local ScoutedLocationV = ScoutedLocations[Chest.ObjectData.ID]
            print(ScoutedLocationV["ItemName"].." for "..ScoutedLocationV["PlayerName"])
            
            Chest.ObjectData.HaveItemLabel = FName("APItem".._)
            TextDB:FindRow("APItemText".._).Text = FText(ScoutedLocationV["ItemName"].." for "..ScoutedLocationV["PlayerName"])

        end
    end
end
function GetSlotCount(slot)
    local SaveManager = GetSaveManager()
    local itemID = base_index + slot
    if SaveManager.m_TemporaryBackpackItemList:Contains(itemID) == false then
        return 0
    end
    return SaveManager.m_TemporaryBackpackItemList:Find(itemID):get()
end

function GetIndex()
    local total = 0
    for slot = 0, #IndexFNames do
        total = total + GetSlotCount(slot)
    end
    return total
end

function SetIndex(newIndex)
    local ItemFunction = GetItemFunction()
    local __WorldContext = pc:GetWorld() -- required for some functions.
    print("Setting Index: "..newIndex)
    if ItemFunction==nil then
        print("Itemfunction is nil in increment index")
        return
    end
    if __WorldContext == nil then
        print("world context is nil in Increment Index")
        return
    end
    local index = GetIndex(0)
    if index==nil then
        print("GetIndex is nil in SetIndex")
        return
    end
    ItemFunction:SubBackpackItem(ItemIndexFNAME,index, __WorldContext)
    ItemFunction:AddBackpackItem(ItemIndexFNAME,newIndex, __WorldContext, {true})
end

function IncrementIndex(currentTotal)
    local ItemFunction = GetItemFunction()
    if ItemFunction == nil then
        print("Itemfunction is nil in IncrementIndex")
        return
    end
    local __WorldContext = pc:GetWorld()
    if __WorldContext == nil then
        print("world context is nil in IncrementIndex")
        return
    end

    currentTotal = currentTotal or GetIndex()
    local targetSlot = math.floor(currentTotal / 99)
    local targetFName = IndexFNames[targetSlot]

    if targetFName == nil then
        print("Exceeded max APItemIndex slots at index " .. currentTotal)
        return
    end

    ItemFunction:AddBackpackItem(targetFName, 1, __WorldContext, {true})
    print("incremented slot " .. targetSlot .. " (new total: " .. (currentTotal + 1) .. ")")
end

function SetStartingCharacterIcons()
    if StartingCharacter~=nil then
        local CharacterIcons = FindAllOf("WBP_3DPlayerSelectIcon_C")
        if CharacterIcons==nil or GetLevelManagerUtil():GetNowLevelName():ToString()~="None"then
            print("caneling Starting Character")
            local success = CancelDelayedAction(SetStartingCharacterIconsHandle)
            return
        end
        for _, CharacterIcon in ipairs(CharacterIcons) do
            if CharacterIcon.m_WorldMapDataLabel:ToString() ~= CharNameToMap[StartingCharacter] then
                CharacterIcon:SetWorldMapData(FName(CharNameToMap[StartingCharacter]))
            end
        end
    end
end

function HasCharacter(CharacterName)
    --print_debug("calling HasCharacter")
    --print("charactername: " ..CharacterName)
    local CharacterID = EPlayableCharacterID[CharacterName] - 1
    local SaveGame = GetSaveGame()
    if SaveGame==nil then
        return nil
    end
    local PlayerParty = SaveGame.PlayerParty
    if PlayerParty==nil then
        --print("player party is nil")
        return nil
    end
    --local SubPlayerParty = SaveGame.SubMemberID
    for i = 1,4 do
        --print("has character i "..tostring(i))
        if PlayerParty.MainMemberID[i] == CharacterID then
            return true
        end
    end
    for i = 1,8 do
        if PlayerParty.SubMemberID[i] == CharacterID then
            return true
        end
    end
    --print("has character returning false")
    return false
end

function VerifyCharacters()
    if StartingCharacter==nil then
        return
    end
    if GameOverTimer>0 then
        return
    end
    local ReminiscenceUtil = GetReminiscenceUtility()
    if ReminiscenceUtil:IsPlayingReminiscence() then
        return
    end
    for CharName, CharBool in pairs(Characters) do
        if CharBool then
            local HasCharReturn = HasCharacter(CharName)
            if HasCharReturn==nil then
                return
            end
            if HasCharReturn == false then
                GiveCharacter(CharName)
            end
        end
    end
end

local isVerifyingInventory = false

function VerifyInventory()
    if isVerifyingInventory then
        return
    end

    local LevelManagerUtil = GetLevelManagerUtil()
    if LevelManagerUtil == nil or LevelManagerUtil:GetNowLevelName():ToString() == "None" then
        return
    end

    local index = GetIndex()
    if index == nil then
        return
    end

    isVerifyingInventory = true

    while index < CurrentIndexFromServer do
        local ItemName = inventory[index + 1]
        if ItemName == nil then
            print("APItemname is nil in verify invo at index " .. index)
            break
        end

        if ChapterUnlocks[ItemName] == false then
            -- handled by VerifyStoryFlags
        elseif Characters[ItemName] ~= nil and ItemName ~= StartingCharacter then
            -- handled by VerifyCharacters
        else
            print("giving " .. ItemName .. " (index " .. index .. ")")
            GiveItem(ItemName)
        end

        IncrementIndex(index)
        index = index + 1
    end

    isVerifyingInventory = false
end

function VerifyStoryFlags()
    --print_debug("calling Verify Story Flags")
    if StartingCharacter==nil then
        print_debug("StartingCharacter is nil in Verify Story Flags")
        return
    end
    local SaveGame = GetSaveGame()
    if SaveGame==nil then
        print_debug("SaveGame is nil in Verify Story Flags")
        return
    end
    if IsStartingChapterFinished() == false then
        print_debug("starting chapter is not done yet")
        return
    end
    
    for ChapterName, StoryInfo in pairs(CharacterChapterToStoryID) do
        if StoryInfo["index"]==1 then
            goto continue
        end

        if SaveGame.MainStoryData[StoryInfo["index"]].StoryID ~= StoryInfo["storyID"] then
            print(ChapterName.." is being state 7")
            SaveGame.MainStoryData[StoryInfo["index"]].StoryID = StoryInfo["storyID"]
            SaveGame.MainStoryData[StoryInfo["index"]].CurrentTaskID = 0
            SaveGame.MainStoryData[StoryInfo["index"]].State = 7
            SaveGame.MainStoryData[StoryInfo["index"]].ConfirmedFlag = false
        elseif SaveGame.MainStoryData[StoryInfo["index"]].StoryID==100 and StoryInfo["index"]==2 and SaveGame.MainStoryData[StoryInfo["index"]].CurrentTaskID == 0 and ChapterUnlocks[ChapterName] == false then
            SaveGame.MainStoryData[StoryInfo["index"]].State = 7 --interupt hikari's chapter 1
        end

        if ChapterUnlocks[ChapterName] == true and ChapterName ~= StartingChapter then
            if SaveGame.MainStoryData[StoryInfo["index"]].StoryID == StoryInfo["storyID"] and SaveGame.MainStoryData[StoryInfo["index"]].State == 7 then
                print("setting "..ChapterName.."to be first state")
                SaveGame.MainStoryData[StoryInfo["index"]].StoryID = StoryInfo["storyID"]
                SaveGame.MainStoryData[StoryInfo["index"]].CurrentTaskID = 0
                SaveGame.MainStoryData[StoryInfo["index"]].State = 1
                SaveGame.MainStoryData[StoryInfo["index"]].ConfirmedFlag = false
            end  
        end
        ::continue::
    end
end 




function IsChapterFinshed(index)
    local SaveGame = GetSaveGame()
    if SaveGame==nil then
        return 0
    end
    if SaveGame.MainStoryData[index].State == 5 then
        -- finished first chapter update all story flags and remove/give characters
        return true
    end
        return false

end

function FinishedChapterCount()
    ChapterCount = 0
    -- will have to check here because of some lua index stuff
    for i=1,51 do
        if IsChapterFinshed(i) then
            ChapterCount=ChapterCount+1
        end
    end
    return ChapterCount
end

function IsStartingChapterFinished()
    if FinshsedStartingChapter==false then
        local SaveGame = GetSaveGame()
        if SaveGame==nil then
            print("save game is nil in starting chapter")
            return false
        end

        if SaveGame.MainStoryData[1].State == 5 or SaveGame.PlayerMember[35].RawMP == 1 then
            FinshsedStartingChapter = true
            SaveGame.PlayerMember[35].RawMP = 1
        end
    end
    return FinshsedStartingChapter
end

function IsGameOverPlaying()
    local LevelManager = GetLevelManager()
    if LevelManager == nil then
        print("game over is playing")
        return nil
    end
    return LevelManager.m_IsGameOverPlaying
end

function VerifyBitflags()
    local SaveGame = GetSaveGame()
    local BitFlags = SaveGame.Bitflag

    for name, Flag in pairs(BitFlagDict) do
        local index = Flag["Index"]
        local bitflag = Flag["Bitflag"]
        local value = BitFlags[index]
        local operation = Flag["Operation"]
        local HasFlag = HasFlag(value,bitflag)

        if Flag["Recieved"] then
            if operation=="BitOr" and HasFlag == false then
                print(name .. " missing bitflag")
                BitFlags[index] = SetFlag(value, bitflag)
            end
            if operation=="BitNot" and HasFlag == True then
                print(name .. " has bitflag")
                BitFlags[index] = ClearFlag(value, bitflag)
            end
        else -- if not recieved and has the flag remove
            if HasFlag == true then
                print(name .. " should not have bitflag")
                BitFlags[index] = ClearFlag(value, bitflag)
            end
        end
    end
end

function HasFlag(value, bitflag)
    return (value & bitflag) ~= 0
end

function SetFlag(value, bitflag)
    return value | bitflag
end

function ClearFlag(value, bitflag)
    return value & (~bitflag)
end

function SendLocation(locationID)
    if ap == nil then
        print("AP client not connected, cannot send location")
        return
    end
    print("Sending location ID: "..locationID)
    ap:LocationChecks({tonumber(locationID)})
end

function IsLocationChecked(locationID)
    if checked_locations==nil then
        return nil
    end
    return checked_locations[locationID] ~= nil
end

function SendLocationFromName(locationName)
    local locationID = GetAPLocationIDfromName(locationName)
    if ap == nil then
        print("AP client not connected, cannot send location")
        return
    end

    if locationID == nil then
        print("Location name:"..locationName.."Is not valid.")
        return
    end
    print("Sending location name: "..locationName)

    ap:LocationChecks({tonumber(locationID)})
end


function GetAPLocationIDfromName(locationName)
    return LocationNameToAPId[locationName]
end

function GetAPNamefromLocationID(locationID)
    return APLocationIdToName[locationID]
end

function GetAPItemIDfromName(itemName)
    return ItemNameToAPId[itemName]
end

function GetItemNamefromAPItemID(itemID)
    return APItemIdToName[itemID]
end

function ChestNamefromID(ChestID)
    return ChestIDToName[ChestID]
end

function ChestFilenameFromChestID(ChestID)
    return ChestIDToFilename[ChestID]
end

function GetAPCheckedLocations()
    return ap.checked_locations
end

function GetAPMissingLocations()
    return ap.missing_locations
end

function ScoutLocations(ScoutLocations)
    if #ScoutLocations>0 then
        ap:LocationScouts(ScoutLocations,0)
    end
end