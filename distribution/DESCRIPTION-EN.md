# Salon Addon

Salon Addon is a guild utility for **World of Warcraft Forever**, built for **Salon der Schwarzen Rose**. Its interface is currently in German.

Open the movable window with **/salon** or its minimap button. Eight tabs bring together a guild workshop, crafting orders, guild recipes, equipment enchantments, a monthly calendar, guild administration and settings. The supplied guild crest appears in the window. The minimap button marks unread order updates. Clicking the marker opens the orders tab. No visible guild-chat messages are sent.

## Features

- Browse expandable profession trees with native profession categories, or search for recipes by name or crafting spell ID.
- Find guild crafters, choose the desired product quantity and calculate the required materials from the crafter's captured recipe.
- Place crafting orders, accept or decline requests, confirm material shipment, crafting, return shipment and receipt. The players send items through regular in-game mail or trade.
- Publish unbound recipe items from bags or the personal bank and withdraw guild offers.
- Find guildmates who explicitly request specific materials and publish material shortages based on your own selected skill plan.
- Inspect item icons and native WoW tooltips for products and materials. Unknown bank counts remain marked until a bank visit.
- Share each character's captured recipe knowledge through invisible guild addon messages. See who knows a recipe, who explicitly lacks it, and whose data is missing or outdated.
- View equipped items and guild enchantments, with available enchanters, material requirements, and clearly marked slot-based suggestions when game validation is unavailable.
- Plan dungeons, raids and other events in a Monday-first monthly calendar with date, time and instance pickers, event icons, group limits and reserve slots. Create, edit or cancel your own events, and sign up as tank, healer or damage dealer.
- Configure read and write access by guild rank. Guild leaders and the two configured project administrators always retain access.
- View inactive guild characters using the game's roster information, with a configurable threshold initially set to more than 30 days offline.
- Adjust the window background and disable guild data sharing in settings.

There is **no guild-bank module** and **no separate Salon desktop updater**.

## Getting started

All participating guild members need Salon Addon. Each character must log in and open their own crafting professions to capture recipes. Request a refresh on the guild recipes tab when needed. Previously received information remains available while that character is offline, with its scan time shown.

An explicitly unlearned recipe is a possible recipient match, not a guarantee of eligibility. Reputation, specialization and other learning restrictions may still apply. Recipe items and crafting spell IDs are different: dragging a recipe item into the search field performs a name search and requires selecting the correct result. Recipes absent from all captured catalogs cannot be identified reliably without additional data.

Calendar times use each computer's local time while sharing the same absolute timestamp. Signups are voluntary; the addon does not automatically create groups. Permission rules govern the standard UI and accepted changes, and are not a confidentiality mechanism against modified clients. Inactivity applies to characters, not verified account-wide activity.

## Development status

Local development version 0.6.8 passes 54 automated model, protocol, permission and simulated UI checks, including a complete crafting order between two simulated characters. The new workshop is awaiting in-game verification. All participants need this version and overlapping online times to exchange their order data. Alternative reagent choices and automatic mailing or crafting are outside the current workflow.

Source and issue reports: [GitHub](https://github.com/Magickid81/SalonAddon).
