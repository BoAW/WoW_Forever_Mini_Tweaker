local _, ns = ...

-- Quests whose mobs the game does not name in the mob's tooltip, so the quest markers on
-- nameplates cannot find them there. By ID numbers, so it works in every game language:
-- quests are quest IDs, mobs are creature (NPC) IDs, both as Wowhead lists them for WoW
-- Forever. A mob is marked while one of the quests is in the log and not complete; with
-- objective = n, only while objective number n of the quest is not finished.
ns.QUEST_MOBS = {
    -- Troll Necklace Bounty: the trolls in The Hinterlands that drop Troll Tribal Necklace.
    {
        quests = { 2880, 2881 },
        mobs = {
            2639, -- Vilebranch Axe Thrower
            2640, -- Vilebranch Witch Doctor
            2641, -- Vilebranch Headhunter
            2642, -- Vilebranch Shadowcaster
            2643, -- Vilebranch Berserker
            2644, -- Vilebranch Hideskinner
            2645, -- Vilebranch Shadow Hunter
            2646, -- Vilebranch Blood Drinker
            2647, -- Vilebranch Soul Eater
            2648, -- Vilebranch Aman'zasi Guard
            4465, -- Vilebranch Warrior
            4466, -- Vilebranch Scalper
            4467, -- Vilebranch Soothsayer
            7809, -- Vilebranch Ambusher
            2649, -- Witherbark Scalper
            2650, -- Witherbark Zealot
            2651, -- Witherbark Hideskinner
            2652, -- Witherbark Venomblood
            2653, -- Witherbark Sadist
            2654, -- Witherbark Caller
            7995, -- Vile Priestess Hexx
            7996, -- Qiaga the Keeper
            8216, -- Retherokk the Berserker
            8217, -- Mith'rethis the Enchanter
            8218, -- Witherheart the Stalker
            8219, -- Zul'arek Hatefowler
            8636, -- Morta'gya the Keeper
            10802, -- Hitah'ya the Keeper
        },
    },
    -- Defenders of Darrowshire: the Scourge in Eastern Plaguelands that free a Darrowshire
    -- Spirit when killed.
    {
        quests = { 5211 },
        mobs = {
            8530, -- Cannibal Ghoul
            8531, -- Gibbering Ghoul
            8532, -- Diseased Flayer
        },
    },
    -- Marauders of Darrowshire: the Scourge Champions in Eastern Plaguelands that drop
    -- Resonating Skull (objective 1; objective 2 is the Mystic Crystal the quest gives).
    { quests = { 5206 }, objective = 1, mobs = { 8529 } }, -- Scourge Champion
    -- Secret Communication, True Believers and the repeatables Encrypted Twilight Texts and
    -- Still Believing: the Twilight's Hammer in Silithus that drop Encrypted Twilight Text.
    {
        quests = { 8318, 8319, 8323, 8324 },
        mobs = {
            11880, -- Twilight Avenger
            11881, -- Twilight Geolord
            11882, -- Twilight Stonecaller
            11883, -- Twilight Master
            14479, -- Twilight Lord Everun
            15201, -- Twilight Flamereaver
            15213, -- Twilight Overlord
            15308, -- Twilight Prophet
            15541, -- Twilight Marauder Morna
            15542, -- Twilight Marauder
        },
    },
    -- The Twilight Lexicon: each Twilight Keeper in Silithus drops one chapter, so each is
    -- marked only while its own chapter (objective) is missing.
    { quests = { 8279 }, objective = 1, mobs = { 15200 } }, -- Twilight Keeper Mayna
    { quests = { 8279 }, objective = 2, mobs = { 11803 } }, -- Twilight Keeper Exeter
    { quests = { 8279 }, objective = 3, mobs = { 11804 } }, -- Twilight Keeper Havunth
}
