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
    -- The Dungeon Set 2 quest chain (as in the Dungeon Set Tracker addon)
    [21928] = { usedFor = "An Earnest Proposition" }, -- Winterspring Blood Sample (one quest per class)
    [22381] = { usedFor = "An Earnest Proposition" }, -- Silithus Venom Sample (one quest per class)
    [21935] = { quest = 8924, name = "Hunting for Ectoplasm" }, -- Stable Ectoplasm
    [21936] = { quest = 8924, name = "Hunting for Ectoplasm" }, -- Frozen Ectoplasm
    [21937] = { quest = 8924, name = "Hunting for Ectoplasm" }, -- Scorched Ectoplasm
    [22338] = { quest = 8921, name = "The Ectoplasmic Distiller" }, -- Volcanic Ash
    [21938] = { quest = 8925, name = "A Portable Power Source" }, -- Magma Core
    [21939] = { quest = 8928, name = "A Shifty Merchant" }, -- Fel Elemental Rod
    [21982] = { quest = 8949, name = "Falrin's Vendetta" }, -- Ogre Warbeads
    [22224] = { quest = 8950, name = "The Instigator's Enchantment" }, -- Jeering Spectre's Essence
    [21987] = { quest = 8961, name = "Three Kings of Flame" }, -- Incendicite of Incendius
    [21988] = { quest = 8961, name = "Three Kings of Flame" }, -- Ember of Emberseer
    [22014] = { quest = 8961, name = "Three Kings of Flame" }, -- Hallowed Brazier
    [22094] = { quest = 8970, name = "I See Alcaz Island In Your Future..." }, -- Bloodkelp
    [22138] = { quest = 8994, name = "Final Preparations" }, -- Blackrock Bracer
    [22047] = { quest = 9015, name = "The Challenge" }, -- Top Piece of Lord Valthalak's Amulet
    -- Bodley asks for one of the four at random, in two quests
    [22226] = { usedFor = "Components of Importance, More Components of Importance" }, -- Druidical Remains
    [22227] = { usedFor = "Components of Importance, More Components of Importance" }, -- Starbreeze Village Relic
    [22228] = { usedFor = "Components of Importance, More Components of Importance" }, -- Brilliant Sword of Zealotry
    [22229] = { usedFor = "Components of Importance, More Components of Importance" }, -- Soul Ashes of the Banished
}
