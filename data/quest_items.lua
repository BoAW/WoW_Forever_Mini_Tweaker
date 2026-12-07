local _, ns = ...

-- Quest items and the quest they are for, used by the quest item tooltip when no quest in the
-- quest log names the item. By item ID, with the quest ID and its English name as Wowhead lists
-- them for classic or Forever; the game's own quest title is used when it knows it. currencyAt and
-- droppedBy are extra lines in the tooltip: the vendor that takes the item as payment, and
-- what drops it. leftOver marks an item a quest leaves behind that is used for nothing.
-- madeInto is the item it is combined into, which is the one used for the quest.
-- usedFor is the whole "Used for" text, for items that belong to no single quest.
ns.QUEST_ITEMS = {
    -- Handed in for an Argent Dawn Valor Token
    [12840] = { usedFor = "Argent Dawn reputation" }, -- Minion's Scourgestone
    [12841] = { usedFor = "Argent Dawn reputation" }, -- Invader's Scourgestone
    -- Used on the corrupted Songflower, Night Dragon, Whipper Root and Windblossom (Felwood quests)
    [11516] = { usedFor = "Corrupted plants (Felwood)" }, -- Cenarion Plant Salve
    -- The Twilight Lexicon (Hermit Ortell, Silithus)
    [20394] = { quest = 8279, name = "The Twilight Lexicon" }, -- Twilight Lexicon - Chapter 1
    [20395] = { quest = 8279, name = "The Twilight Lexicon" }, -- Twilight Lexicon - Chapter 2
    [20396] = { quest = 8279, name = "The Twilight Lexicon" }, -- Twilight Lexicon - Chapter 3
    -- Barkskin furbolgs, Mount Hyjal
    [263439] = {
        quest = 93925, name = "Beads for Brerufa",
        currencyAt = "Dala Fairmaw (Mount Hyjal)",
        droppedBy = "Deadwood mobs (Mount Hyjal)",
    }, -- Deadwood Tribal Beads
    -- Left over from Marauders of Darrowshire (Eastern Plaguelands); used for nothing
    [13159] = { quest = 5206, name = "Marauders of Darrowshire", leftOver = true }, -- Bone Dust
    -- The eight cards are combined into the Elementals Deck, which is for Darkmoon Elementals Deck
    [19268] = { quest = 7929, name = "Darkmoon Elementals Deck", madeInto = "Elementals Deck" }, -- Ace of Elementals
    [19269] = { quest = 7929, name = "Darkmoon Elementals Deck", madeInto = "Elementals Deck" }, -- Two of Elementals
    [19270] = { quest = 7929, name = "Darkmoon Elementals Deck", madeInto = "Elementals Deck" }, -- Three of Elementals
    [19271] = { quest = 7929, name = "Darkmoon Elementals Deck", madeInto = "Elementals Deck" }, -- Four of Elementals
    [19272] = { quest = 7929, name = "Darkmoon Elementals Deck", madeInto = "Elementals Deck" }, -- Five of Elementals
    [19273] = { quest = 7929, name = "Darkmoon Elementals Deck", madeInto = "Elementals Deck" }, -- Six of Elementals
    [19274] = { quest = 7929, name = "Darkmoon Elementals Deck", madeInto = "Elementals Deck" }, -- Seven of Elementals
    [19275] = { quest = 7929, name = "Darkmoon Elementals Deck", madeInto = "Elementals Deck" }, -- Eight of Elementals
}
