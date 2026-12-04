# CraftSmart (WoW: Forever)

A profession leveling guide and crafting window for WoW: Forever. It shows the cheapest way to level each profession, crafts and queues recipes for you, and builds an Auction House shopping list for the reagents. It can replace the game's Professions window or sit beside it, and works alongside TradeSkillMaster.

Route data is adapted from the WoW: Forever guides at https://www.wow-professions.com/forever. The guides were first written on the Forever beta, and ranges past 225 are still marked as untested until the author verifies them on live.

**Languages:** English, Português, Español, Français, Deutsch, Italiano, Русский, 简体中文, 繁體中文 and 한국어 (follows the game language). Recipes and items are matched by in-game ID, so CraftSmart works on every client language. The leveling guide is translated, and recipe, item, zone, NPC and quest names appear the way your game shows them (NPC and quest names stay in English on Italian clients).

## Install
1. Unzip so the folder sits at `World of Warcraft/_forever_/Interface/AddOns/CraftSmart/CraftSmart.toc`. Don't nest it as `CraftSmart/CraftSmart/`.
2. `/reload` or restart, and enable **CraftSmart** in the AddOns list.
3. If the addon shows as *out of date*, run `/dump select(4, GetBuildInfo())` and put that number on the `## Interface:` line in `CraftSmart.toc`. 16001 was the 1.60.1 value.

## Professions covered
Leveling guides: Alchemy, Blacksmithing, Enchanting, Engineering, Leatherworking, Tailoring, Mining (smelting), Cooking and First Aid.

Herbalism, Skinning and Fishing have their own small crafting windows in Forever (camp items, Skinning's Tanning, Fishing's Bait and Tackle). They have no guide, so their **Guide** button is greyed out, but Have Mats, Learned and Profit work for them like for any other profession. Open each one once so CraftSmart learns its recipes.

## The window
When you open a profession, CraftSmart opens beside the Professions window. A **CraftSmart** tab (book icon) sits under the profession tabs on the window's right edge. It copies the size, frame art and selected glow of the game's own tabs, and it moves down by itself when you learn a new profession and the column grows.

- Click the tab, or type `/cs`, to show or hide the panel. If you close it, it stays closed the next time you open your profession, until you click the tab again.
- The panel closes with the Professions window, including when you press Esc.
- **TradeSkillMaster users:** when TSM shows its own crafting window instead of Blizzard's, CraftSmart docks to the right of TSM's window. If you click TSM's "WoW UI" button, it moves back next to Blizzard's window. If neither can be found, the panel floats and you can drag it anywhere.
- On a small screen, click **Shop/Queue <<** to drop the shopping column and make the panel narrower.

Other layouts are available through `/cs layout`:
- `side` (default): the side tab plus a docked panel, as described above.
- `window`: a free-floating window you can drag anywhere and open with `/cs` or the addon compartment button.
- `tab`: a tab in the Professions window's bottom tab bar. WoW: Forever's compact Professions window hides that bar, so this falls back to `side` there.

The profession icons at the top of the panel only show professions this character knows. Clicking one also opens that profession in the Professions window, so you can open the CraftSmart tab from the overview page and jump straight to a profession. This works out of combat only, because opening a profession is a protected action.

| Panel | What it does |
|---|---|
| **Route** (left) | The whole 1-300 path with trainer milestones. `>` marks the recommended recipe for your current skill. Once your profession window has been opened, names show your real skill-up color (orange, yellow, green, grey). Finished steps get a check mark. Grey `alt` rows are alternative recipes for the same range. |
| **Details** (middle) | Crafts left for your current skill, reagents with have/need counts, guide notes, and recipe or trainer sources. **Show Recipe** selects the recipe in the Blizzard window. **Craft xN** crafts the remaining amount you can make. **Use Option** switches to an alternative route. |
| **Shopping List** (right) | What to buy. Pick what it covers from the button at its top: **Current tier**, **Whole route**, **Selected recipe**, **Craft queue** or **Tracked items**; the line under it says what the list is showing. To shop for one recipe, select it and press **Shop** next to Queue: the list shows that recipe for the amount you set and follows the amount when you change it. Counts include your bags, bank and mailbox (remembered from your last visit), so it and the Auctionator list only buy what you are missing. |

In the Blizzard recipe list, a **gold star** marks the recipe to craft now and faded stars mark later recipes on your route.

## Moving the window
Drag the CraftSmart window anywhere, including by its top edge (the banner row), also in the default Replace WoW UI mode. When it's docked beside the game's or TSM's window it moves with that window instead.

By default CraftSmart opens at its default spot every time; a move lasts until you close it. Turn on **Remember window position** (Options > Windows) to have it open where you last left it. `/cs resetpos` puts it back in its default spot.

## Professions overview
While no profession is open (for example the first time you press the professions keybind after logging in or reloading), CraftSmart shows an overview of your professions with their rank and a skill bar. Click a profession to open it. CraftSmart then shows its recipes. Herbalism, Skinning and Fishing open their own crafting windows.

## Guide, Have Mats, Learned and Profit
Three buttons at the top of the list switch what it shows.

- **Guide:** the leveling route. Where the guide offers alternatives ("use whichever is cheaper"), a green **$** marks the cheapest option at your prices. Pick a different option with **Use Option** in the details panel.
- **Have Mats:** recipes you know that still give skill-ups and that you have every reagent for in your bags, cheapest per skill point first. The number on the right is how many you can make. Select one and press **Craft**.
- **Learned:** every recipe you know, whether or not it still gives skill, grouped into the same sections as the game's recipe list (for example Hands, Legs). Click a section to collapse it. The number on the right is how many you can make from your bags. Open your profession once so CraftSmart can see your recipes.
- **Profit:** every recipe you know and have the materials for, whether or not it gives skill-ups, sorted by money back per craft after the cost of mats. The right column shows what one crafted item sells for after the 5% AH cut. The left column shows the money you make, or lose, per craft. Both are exact amounts, for example +1s79c and 6s75c. Recipes with no AH price for the result are listed last.

The percentage in Have Mats is the skill-up chance, taken from the game's recipe colors or, if those aren't available, from the guides' yellow/grey skill levels. Select a recipe to see its cost, resale value and the reagents for the next ~5 points.

Costs use the cheapest price CraftSmart knows for each reagent: your last Auction House price, a vendor price recorded when you open a merchant, or an estimate for vendor goods. Crafted reagents like bolts are priced from their materials. Items with no price show "no $". Run **Scan Prices** at the Auction House to fill them in.

## All: recipes you don't know yet
The **All** tab lists every recipe you haven't learned yet that CraftSmart knows of: the ones your profession window shows, the leveling guide's recipes and every drop, vendor and quest recipe in Forever (from wowhead.com/forever, including Forever's new recipes). They're grouped by type, like the Learned tab (Cloaks, Leather Boots, Potions...), using the game's own categories from the recipes you know; the option **All: group by how you get them** groups them by Trainer, Vendor, Quest reward and Drop instead. Within a group they're sorted by the skill level you can learn them at; that number is shown on each row (green when you can learn it now). Click one to see where to get it: vendors with their zones, the mob or dungeon that drops it, or the quest with its quest giver, zone and the level the quest needs. Vendors and quest givers CraftSmart has a location for get a **Map Pin**. Recipes that need a reputation say which one and what standing (shown on the row, e.g. "(Honored)", and in the tooltip and details panel); recipes that need a specialization say that too. Recipes only the other faction can get are left out. Open your profession window once so CraftSmart knows what you already have.

## Recipe sources
When a recipe isn't taught by a trainer, the recipe details panel shows where to get it, for example "Vendor: Gikkix (Steamwheedle Port, Tanaris)", "Quest: Soothing Turtle Bisque (...)", "Zone Drop: Eastern Plaguelands", "Dungeon Drop: ... (Lower Blackrock Spire)" or "World Drop". Drop sources come from Classic data and may still change in Forever.

## Map pins and trainers
The recipe details panel has a **Map Pin** button whenever a recipe's vendor or quest giver, or a trainer row's trainers, have a known location. It pins the nearest one for your faction on the world map, and in TomTom if you use it. `/cs pin` pins the nearest trainer for the next rank you need to train.

## Tracking items
Alt-click an item in a shopping list to track it at that amount. Choose **Tracked items** as the shopping scope to see everything you track with have / need; item tooltips show it too, and CraftSmart tells you when you have enough. Alt-click again to stop tracking.

## Crafting from CraftSmart
Select any recipe in Guide, Have Mats or Profit. Then:
- **Amount:** set how many with **−**, **+**, typing a number, or **Max** (everything your bags allow). It starts at what the current guide step still needs.
- **Craft xN** crafts that many. CraftSmart uses the same crafting the Professions window and TradeSkillMaster use, so it works alongside TSM's window, and TSM's own tracking sees the crafts.
- While a batch is running, the button turns into **Stop (N)**, showing how many crafts are left.
- If the profession isn't open, the button says **Open**. Clicking it opens the profession, out of combat only, and then you can craft.
- Enchants need a target item, so craft those from the Professions window.

- The amount box is always editable (up to 999). Craft crafts that many, or as many as your reagents allow, and Queue adds exactly that many.
- If the profession isn't open yet, the first click on Craft opens it (hidden behind CraftSmart with Replace WoW UI) and the next click crafts. The game only lets a click start each craft batch, so this takes two clicks, and the queue needs one Craft Next click per entry, the same as TSM.
- Clicking a queue entry selects its recipe with the queued amount filled in.

## Crafting queue
Click **Queue** at the top of the right column to switch between the shopping list and the queue.

- **Add to the queue:** select a recipe and press **Queue** in the Amount row. It adds the amount shown, or what the step still needs if you can't craft it yet. Queuing a recipe that's already there adds to it. **Add Guide** queues the remaining crafts of your next 3 guide steps.
- **Craft Next** crafts the first queued recipe you have mats for in the profession that's open. If the next one needs a different profession, it changes to **Open**. While crafting, it changes to **Stop (N)**.
- Entries count down as crafts finish, whether you craft from CraftSmart, the Professions window or TSM. Finished entries drop off.
- **Shop** switches the shopping list to the **Craft queue** scope: every reagent the queue needs across all professions. Items the queue makes for itself, like Light Leather for pouches, are taken into account.
- Click an entry to show it in CraftSmart. Shift-click and Ctrl-click move it up and down, and right-click removes it. **Clear** empties the queue. The queue is saved per character.

### Running the queue
- **Start** crafts the next entry (everything left of it, or as many as your reagents allow) and greys out while crafting.
- **Stop** stops the queue. The game doesn't let addons cancel a craft that's in progress, so jump or move to end the current batch right away. Start then reads **Resume**, and greys out again once crafting resumes.
- If your bags fill up, crafting stops with a message. Free some space and press Start again.
- Progress is kept no matter how crafting stopped (pause, stop, jumping, full bags): 5 of 33 made resumes as 0/28.
- The game needs one click or key press per crafting batch, so when a recipe is done the button reads **Continue** for the next one. Bind a key under **Key Bindings > AddOns > CraftSmart**, or use the macro `/click CraftSmartQueueStart`.

## Auction House
When the AH opens, the **CraftSmart Shopping List** panel attaches to its right side. Use the **CraftSmart** tab along the bottom of the AH, after the Auctionator and TSM tabs, to toggle it (it shortens to **CS** when the row is too full to fit the full name).

- **Click an item** to open its buy page. The quantity is pre-filled with the amount you're missing.
- **Search Next** steps through everything you still need to buy.
- **Scan Prices** queries each item in turn and estimates the total cost. Prices are saved for later.
- **Full Scan** reads the whole Auction House in one go (once every 15 minutes) and saves the lowest price of every item. The panel shows when the last full scan finished.
- **Where prices come from:** a CraftSmart scan from the last 24 hours is used first, since it's live. Otherwise Auctionator, then TradeSkillMaster's AuctionDB, then your older scans. `/cs price` and `/cs tsm` change this.
- **Profession button** switches between all your professions combined and a single one.
- **Right-click** an item to ignore it, for example mats you'll gather yourself. **Shift-click** links it in chat.
- **Auctionator** exports the list as an Auctionator shopping list, if you have Auctionator installed.
- Vendor items (vials, thread, flux, spices, dyes) show their vendor cost in blue and are added up separately as the vendor total under the list. Prices are recorded whenever you open a vendor. Until then a "~" marks an estimate based on 4x the item's sell price.

### Craft intermediates
The guides have you make items that later steps use, like Bolts of Woolen Cloth, Grinding Stones, Fire Oil and Blasting Powder. CraftSmart tracks how many the earlier steps produce. With **Craft intermediates** checked, any shortfall becomes raw materials plus a grey "Craft +N" reminder. For example, Tailoring needs 108 more Woolen bolts than skilling alone produces. Uncheck it to shop for the intermediate itself, such as buying Bolts of Mageweave or Runecloth.

## Options
Click **Options** at the top right (left of Shop/Queue), or type `/cs options`. The options open as a panel beside the CraftSmart window (on the left if there's no room on the right).
- **View:** the **Minimalist view** shows a single narrow column: the recipe list plus a small craft bar under it. The bar has the selected recipe, your reagent counts, the amount, Craft, Queue, and Shop (which searches the AH for the first missing reagent). The details, shopping and queue panels are hidden. `/cs mini` also switches it.
- **Replace WoW UI** (on by default): when a profession opens, including with its keybind, the game's window stays open but hidden, and CraftSmart opens in its place, where the game's window normally sits. Esc or closing CraftSmart closes the profession. **WoW UI** at the top brings the game's window back with CraftSmart docked beside it (**Hide WoW UI** switches back). If TradeSkillMaster is installed, a **TSM** button switches to TSM's crafting window instead (**Hide TSM** switches back). CraftSmart remembers your choice.
- **Buttons:** turn the minimap button and the broker launcher on or off. A broker change takes effect after a reload, and a Reload UI button appears for it.
- **Windows:** open with the Professions window, the Auction House shopping panel, stars in the recipe list, and the item tooltip line.
- **Show in CraftSmart:** alternative recipes, trainer milestones, finished steps, the guide notes row, skill-up symbols, $ markers and prices in the shopping list.
- **Simple view** trims the Guide to only the recipes you're following from your current skill on. **Show everything** turns every display option back on.
Display options apply to all your characters.

## Minimap and broker buttons
CraftSmart has a minimap button (the CS icon) and a LibDataBroker launcher for broker displays such as Titan Panel, Bazooka, ChocolateBar or ElvUI datatexts. Both open CraftSmart as its own window, so you don't need a Professions window open.
- **Left-click:** open or close CraftSmart.
- **Right-click:** open CraftSmart on the craft queue.
- **Drag** the minimap button to move it around the minimap. `/cs minimap` hides or shows it.
- The broker text shows your selected profession, its skill, and the number of queued crafts. The tooltip also shows the next guide recipe.
- Left-clicking the minimap button while CraftSmart is closed also opens your selected profession, so you go straight to crafting. Broker displays and `/cs` can't open professions (the game only allows that from a secure button), so press **Craft** (it opens the profession first) or a profession icon in CraftSmart after opening it from those.

## Slash commands
`/cs` toggle · `/cs options` · `/cs mini` · `/cs showprof` · `/cs minimap` · `/cs layout side|window|tab` · `/cs autoshow` · `/cs marks` · `/cs ah` · `/cs tooltip` · `/cs reset` · `/cs resetpos` · `/cs pin` · `/cs price` · `/cs tsm` · `/cs prices` · `/cs help`

## Notes and limits
- The guide data is in English. Recipes are matched to the game by name, so non-English clients fall back to the guide's reagent amounts and may not get colors or stars.
- Reagent amounts start as the guide's numbers. After you open your profession window, CraftSmart reads the real recipes and uses the game's own amounts.
- Herbalism, Skinning and Fishing have no leveling guide, only their recipes. Mining's node ranges are in its trainer notes.
- WoW: Forever launched with these guides still marked "in progress". Treat counts as estimates, and update `Data/*.lua` if the site changes. Each step is `{ from, to, "Recipe", crafts, { {"Reagent", perCraft, v=1 for vendor} } }`.

## Files
```
CraftSmart/
  CraftSmart.toc      load order
  Bindings.xml        key binding (Start / resume / continue the queue)
  Core/               database, route logic, crafting, queue, shopping list, prices, cheapest/profit lists
  Data/               leveling guide data, one file per profession, plus RecipeSources.lua (where non-trainer recipes come from) and NPCs.lua (trainer and vendor locations)
  UI/                 CraftSmart's windows: widgets, main window, shopping panel, queue panel, options
  Integrations/       Auction House, Professions window and TSM, game hooks, minimap and broker buttons
  Media/              icons
```

