# Mini Tweaker

A World of Warcraft addon that makes small changes to the default interface.

It can hide art you do not need, show the bag slots as circles, mark the mobs you still need for a quest, sell junk without asking, and show zone levels, dungeon entrances, boats and zeppelins on the world map. It also has a list of the vendors in each zone, with what each of them sells.

## Features

- **Micro menu** - hide the background behind the micro menu buttons, and the markers on the ? button and the shop button.
- **Bag bar** - hide the background behind the bag slots, and show the bag slots as circles.
- **Bags** - show the quest a quest item is used for in its tooltip.
- **Chat** - hide the chat channel button and the social (Quick Join) button. Quest links sent as plain text by other addons can be clicked. The chat names the addon behind "Interface action failed".
- **Target frame** - show your threat as a percentage.
- **Nameplates** - a quest icon beside the nameplates of mobs you still need for a quest.
- **Merchant** - sell all junk items without the Yes/No question.
- **Professions** - headers you collapse in the profession window stay collapsed.
- **Quest log** - previous and next quest buttons in the quest details of the world map's quest log, through every quest in the log, also under collapsed zones; after the last quest comes the first. "n of x" between them shows which quest you are on, and an arrow button lists all your quests by zone, the shown one marked; click one to show it. A box at each quest shows whether it is tracked, and tracks or untracks it when clicked.
- **NPC dialogue** - open the bank directly when the banker has no other option, and choose the only option in a dialogue at once.
- **World map** - suggested zone levels on the continent map, dungeon entrances on the zone maps, and boat, ferry, zeppelin, skyship and tram stops. Point at a stop to see where it goes, how long the trip takes and who it is for. The boat and zeppelin routes can be shown as lines on the world and continent maps, for the Alliance, the Horde or both.
- **Vendors** - a Vendors window beside the map with the vendors in the zone, by kind. Point at a vendor to see where it stands and what it sells, and click it to keep its pin. A vendor who walks a route gets one pin and small dots along the route. A money bag on each vendor in the list shows everything it sells, with prices. Search for an item to find the vendors in every zone that sell it. Vendors missing from the list are added when you open them, and selected vendors can also be shown on the minimap. The Vendors windows fade while you move, as the world map does.
- **World refresh** - move the World refresh bar with Shift and drag.
- **Minimap** - a minimap button that opens the options, and the day and night icon hidden or moved around the minimap or freely.
- **Menu on the world map** - a button in the top right corner of the world map opens a menu with the World map options. Hold down Shift and drag it to move it.
- **Routes checkbox on the map** - a Routes checkbox in the bottom left corner of the map turns the routes on and off. The box can be folded up, so it is not in the way, and moved with Shift and drag anywhere on the screen, also beside the map.
- **Log window** - `/mtw log` opens a window with the chat text, ready to copy.
- **Error log** - collects the Lua errors of every addon, Mini Tweaker's own included, and the interface actions the game blocked. A new error is written once in the chat, and `/mtw errors` opens a window with all of them, with the stack, ready to copy. They are also saved in the game's files on /reload and logout. Collect errors in the options turns it off.
- **Options pages** - the Mini Tweaker page in the game's options has a description, About and the changelog, and a page under it for each part of the screen. Each option is explained under it.
- **Languages** - English, German, French, Korean, Brazilian Portuguese, Russian and Chinese (simplified and traditional).

## Installation

1. Download the latest release zip.
2. Unpack it into the game's `Interface\AddOns` folder, so the addon ends up in `Interface\AddOns\mini_tweaker`.
3. Start the game, or type `/reload` if it is already running.

## How to use

1. Type `/mtw`, or click the minimap button, to open the options.
2. Choose a page under Mini Tweaker and tick the changes you want.
3. Open the world map and click the button in the top right corner for the World map options and the Vendors window.

## Commands

| Command | What it does |
| --- | --- |
| `/minitweaker` or `/mtw` | Opens the options, on the last page you chose. |
| `/mtw log` | Opens and closes the log window. |
| `/mtw errors` | Opens and closes the error log window. |
| `/mtw errors clear` | Empties the error log. |
| `/mtw vendor add` | Adds the vendor you have targeted to the vendor list, where you stand. |
| `/mtw vendor remove` | Takes the vendor you have targeted off the vendor list again. |

## With Pet Map or Flight Hub

Mini Tweaker works on its own. With Pet Map or Flight Hub installed as well, the addons share one button on the world map, with a submenu for each of them. Mini Tweaker and Flight Hub also share the box of checkboxes on the map.

## Files

| File | What it does |
| --- | --- |
| `mini_tweaker.toc` | The addon's name, version and the files it loads. |
| `locales/` | The texts in each language. `enUS.lua` holds the English texts in groups, such as `L.Options.ShowMinimapButton`; the file for the game's language replaces the ones it translates, and a text without a translation is shown in English. |
| `zone_names.lua` | The English zone names from the map IDs, so the data is found in any game language. Shared with Flight Hub and Pet Map. |
| `map_button.lua` | The button on the world map, shared with Pet Map and Flight Hub. |
| `map_toggles.lua` | The box with the Routes checkbox on the world map, shared with Flight Hub. |
| `core.lua` | Small helpers for the other files. |
| `movable.lua` | Moving a frame with Shift and drag, freely or around the minimap's edge. |
| `bag_bar.lua` | The bag bar background and the round bag slots. |
| `micro_menu.lua` | The micro menu background and the markers on its buttons. |
| `chat.lua` | Hiding the chat channel button and the social button. |
| `chat_quest_links.lua` | Quest links sent as plain text turned into links that can be clicked. |
| `quest_markers.lua` | The quest icon beside the nameplates of quest mobs. |
| `world_map.lua` | The zone levels, dungeon entrances, boat and zeppelin stops and routes on the world map. |
| `vendor_list.lua` | The Vendors window, what each vendor sells, the item search, and the vendors on the minimap. |
| `minimap_button.lua` | The button on the edge of the minimap that opens the options. |
| `minimap_day_cycle.lua` | Hiding and moving the day and night icon on the minimap. |
| `merchant.lua` | Selling junk without the Yes/No question. |
| `gossip.lua` | Opening the bank directly and choosing the only option in a dialogue. |
| `trade_skills.lua` | Keeping the headers you collapse in the profession window collapsed. |
| `quest_items.lua` | The quest a quest item is used for, in its tooltip. |
| `quest_nav.lua` | The previous and next quest buttons, "n of x" and the list of quests in the quest log. |
| `world_refresh.lua` | The World refresh bar that can be moved. |
| `action_blocked.lua` | Naming the addon behind "Interface action failed" in the chat. |
| `log.lua` | The log window. |
| `error_capture.lua` | Collecting the Lua errors and blocked actions, and writing a new error in the chat. Loaded right after the texts. |
| `error_log.lua` | The error log window and `/mtw errors clear`. |
| `options.lua` | The options pages, the changelog, the menu of the button on the world map and the `/mtw` command. |
| `templates.xml` | The dungeon, stop and vendor pins on the maps, and lines of text and the About section on the options page. |
| `data/zone_levels.lua` | The suggested levels of each zone. |
| `data/dungeons.lua` | The dungeon entrances on the zone maps. |
| `data/quest_mobs.lua` | Quest mobs the game does not name for their quest. |
| `data/transports.lua` | The boat, ferry, zeppelin, skyship and tram stops. |
| `data/vendors.lua` | The vendors and where they stand. |
| `data/vendor_items.lua` | What each vendor sells, with prices. |
| `data/quest_items.lua` | Quest items and the quest they are for. |

## Changelog

See [CHANGELOG.md](CHANGELOG.md). The changelog is also on the Mini Tweaker page in the game's options.
