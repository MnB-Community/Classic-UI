# Classic UI

The menus of Mud and Blood 1.0 in the look of 0.5.3b: black, panel grey and red, Impact lettering, and frames that turn red under the mouse. No gradients and no yellow. The parts of 1.0's pages that worked better are kept, such as all six men on the Squad page and the enemy's deck on Trench's first page.

It changes how the menus look, not how the game plays. Battles are untouched, and nothing is added to your saves.

Needs [QuarterMaster](https://github.com/Gamiseus/QuarterMaster) 3.2.0 or newer and Mud and Blood 1.0.

![The main menu](images/main-menu.jpg)

## What is different

| Page | What you get |
|---|---|
| Main menu | 0.5.3b's arrangement with 1.0's four modes. The arrow keys work as before. |
| Campaign | The order beside its photo, Intel and battle conditions in one panel, the conditions without the red filter. |
| Career | Room for every ribbon at its real size, round ability slots, 0.5.3b's grades. |
| Command abilities | 0.5.3b's skill cards. |
| Squad | Everyone at once. The weapon and the specialty explain themselves under the mouse. |
| Classic | The mode pictures in color again. Classic stats without scrolling. |
| Mazocore | The same page as the Campaign's. |
| Trench | All twelve cards of the deck at once, and twelve per page of the card book with the deck beside it in small. The cards are the game's own. |
| After a battle | Mission Successful shows who fell. War Lost has a real page in place of the placeholder. |
| Options, pause | 0.5.3b's two pages of bars and tick squares, with its names, the same from the menu and in battle. What a setting does shows beside it. |
| Memorial | The letters home are typed. A man killed within two minutes of his first patrol, with nothing to his name, gets a War Department telegram instead. |
| Mods | A list of your mods, their settings as switches and scales, and a strip that explains the one under the mouse. Changed settings are marked, and **Defaults** takes a mod's back. |

Words in red are buttons. Under the mouse they get a red box and turn white.

**Reset Profiles** asks before it resets anything. The game itself resets at the first click.

## Options

In the game under **Mods > Settings**, or in QuarterMaster. All are off at first.

| Option | On |
|---|---|
| Red Photos | The photos on the main menu are red, as in 0.5.3b, and turn bright grey under the mouse. The special event's photo too. |
| Orders on Paper | The Campaign's and Mazocore's orders are typed on a sheet of paper, with the date, and stamped from the second attempt. |
| True Classic | 0.5.3b's own pages in place of this mod's. See below. |

## True Classic

For those who want 0.5.3b back as it was: the big wordmark, the red photos, the Community box, the Career and Squad panels, one line of small text beside the mouse. **Mods > Settings > Classic UI > True Classic** turns it on for everything, and then each page can be switched by itself.

| Under | What can be switched |
|---|---|
| True Classic | Plain Hover Text, Old Menu Sounds, Links to 1.0's Pages, and a button that ticks all pages or none |
| Menu Pages | Main Menu (with Light Up under the Mouse), Career, Ability Cards, Squad, Briefing, Classic, Options, Pause, Training Panel, Reset Profiles, Credits, Start-up |
| After a Battle | Mission Successful, Squad Lost, Classic Debrief, Trench Debrief, Memorial, End of the War, End of the Demo |
| In Battle | Landing Title, Trench Battle (with Keep the Coin Goals) |

- Mazocore, Trench and Mods did not exist on 0.5.3b's main menu, so they are words at its foot. Their own pages, Classic Stats and the letters home keep this mod's look.
- Buttons do what they do in 1.0. The Trench Debrief still lets you compare and swap units, and Reset Profiles still asks first.
- With more ribbons than 0.5.3b had room for, they stand closer together.

![True Classic's main menu](images/true-classic.jpg)

![The briefing](images/briefing.jpg)
![Career](images/career.jpg)
![Classic](images/classic.jpg)
![Trench](images/trench.jpg)
![The Mods page](images/mods.jpg)
![The short letter home](images/telegram.jpg)

## With other mods

- Pages use the game's own data and buttons, so new ribbons, weapons, abilities and factions show up in them.
- With a faction on, the briefing shows the day without a date, and letters home stay in their long form.
- Other mods can add to these pages, replace some of them or draw their own letter home through QuarterMaster's [`QM.UI`](https://gamiseus.github.io/wiki/settings-keybinds-and-menus/#the-games-menu-pages-qmui). Of two that replace the same page, the one loaded last shows. Pages other mods make with its helpers take this mod's look.
- Buttons other mods add to the main menu stand beside Quit. Other changes to the game's own drawing of a page, made without `QM.UI`, don't show here.
- With a QuarterMaster language pack, most texts are translated. The few that are new in this mod stay in English.
- If a page ever fails, the next mod's or the game's own takes its place and the log says why.

## Making changes

`lua/kit.lua` has the colors, fonts, boxes and buttons, and the measures every page keeps: where boxes start and end, the gaps between them, the lines the header's and footer's words stand on. The pages are in `lua/headquarters.lua` (main menu, Career, Squad, Options, pause), `lua/mods.lua` (the Mods page), `lua/modes.lua` (briefing, Classic, Mazocore), `lua/aftermath.lua` (after a battle, memorial, letters) `lua/trench.lua`, and `lua/true_classic.lua` (0.5.3b's own pages). The sheets of paper are in `assets/ui/`, to be redrawn at the same size. The game writes the text on them.

The typewriter font is [Courier Prime](https://github.com/quoteunquoteapps/CourierPrime), under the SIL Open Font License (`fonts/OFL.txt`).

The photo on the Mods button is Pfc James L. Tinsley checking tally sheets in a US Army store in Britain, 1943: Jack Bryson for the Ministry of Information, [Imperial War Museum D 17016](https://commons.wikimedia.org/wiki/File:Britain_Supplies_US_Army_Store-_Americans_in_Britain,_1943_D17016.jpg), public domain. The Squad photo of True Classic is the game's own, from 0.5.3b.
