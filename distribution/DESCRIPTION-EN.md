# Salon Addon

Salon Addon is a guild utility for **World of Warcraft Forever**, built for **Salon der Schwarzen Rose**. Its interface is currently in German.

Open the movable window with **/salon** or its minimap button. Eight tabs bring together professions, materials, equipment comparisons, guild recipes, dungeon signups, a monthly calendar, guild administration and settings. The supplied guild crest appears in the window. All addon notifications stay inside the UI: no visible guild-chat messages are posted.

## Features

- Search captured recipes by name or crafting spell ID and filter by profession.
- Plan multiple crafts and compare required materials with personal bags and bank counts. Unknown bank counts remain marked until a bank visit.
- Compare a crafted item's basic attributes and levels with currently equipped items, including both ring, trinket and weapon slots where applicable.
- Share each character's captured recipe knowledge through invisible guild addon messages. See who knows a recipe, who explicitly lacks it, and whose data is missing or outdated.
- Plan dungeons, raids and other events in a Monday-first monthly calendar. Create, edit or cancel your own events, and sign up as tank, healer or damage dealer.
- Configure read and write access by guild rank. Guild leaders and the two configured project administrators always retain access.
- View inactive guild characters using the game's roster information, with a configurable threshold initially set to more than 30 days offline.
- Adjust the window background and disable guild data sharing in settings.

There is **no guild-bank module** and **no separate Salon desktop updater**.

## Getting started

All participating guild members need Salon Addon. Each character must log in and open their own crafting professions to capture recipes. Request a refresh on the guild recipes tab when needed. Previously received information remains available while that character is offline, with its scan time shown.

An explicitly unlearned recipe is a possible recipient match, not a guarantee of eligibility. Reputation, specialization and other learning restrictions may still apply. Recipe items and crafting spell IDs are different: dragging a recipe item into the search field performs a name search and requires selecting the correct result. Recipes absent from all captured catalogs cannot be identified reliably without additional data.

Calendar times use each computer's local time while sharing the same absolute timestamp. Signups are voluntary; the addon does not automatically create groups. Permission rules govern the standard UI and accepted changes, and are not a confidentiality mechanism against modified clients. Inactivity applies to characters, not verified account-wide activity.

## Development status

This initial version passes 25 automated model, protocol, permission and simulated UI checks. **It has not yet been validated in a real WoW Forever game session.** Alternative material choices, class-specific gear scoring, set effects and a combined two-handed/offhand comparison are not included.

Source and issue reports: [GitHub](https://github.com/Magickid81/SalonAddon).
