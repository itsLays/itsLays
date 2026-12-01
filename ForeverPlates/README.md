# ForeverPlates

Plater-style enemy nameplates for **WoW: Forever** (interface 16001), with a **threat %** shown above the health bar.

![Mockup](preview.png)

## Features
- Flat health bar with 1px black border, name on the left and `3.7K 68.4%` health text on the right
- Current target: white border with chevron arrows on both sides
- Threat % above the health bar on the left, coloured by threat status (grey → yellow → orange → red)
- Health bar tinted by threat, like Plater (tank mode is picked from your group role or your spec, or set it yourself):
  - **DPS/healer:** orange = you're above the tank, purple = you have aggro
  - **Tank:** blue = you have solid aggro, orange = you're about to lose it, pink = someone else has it
- Buffs and debuffs, Plater style: the game's own icons with countdowns, debuffs above the bar on the right and buffs on the left (each side can be changed), on enemies and allies. The game's friendly nameplates don't show buffs, so on allies ForeverPlates draws its own buff icons (all buffs or only the ones you cast; can be switched off separately)
- Cast bar under the health bar (grey when the cast can't be interrupted)
- Mobs tagged by someone outside your group turn grey, so you don't waste time on a mob you won't get credit for (works even when Forever hides the tag)
- Ore nodes, herbs, chairs and other objects keep the game's own label, with no health bar
- Raid target markers (the game's own marker is moved onto the bar when Forever hides which marker a unit has)
- Shows nameplates on every enemy in range, not just your target (turns on the game's "Always Show Nameplates")
- Optionally hide nameplates on enemy players, so only mobs get them
- Full character names (first and last name, as the game shows them)
- Unit level before the name in bold ("12+" for elites, a red "??" for bosses), in white, gold or brightened difficulty colours, on enemies (optional on allies); can be turned off
- Friendly nameplates too (on everyone, or full nameplates only for your party/raid with everyone else shown as just their name): allied players in their class colour, friendly NPCs in green, no threat % (handy for healers). In dungeons and raids the game keeps its own friendly nameplates, since addons can't change those there.
- Empty action bar slots are hidden on Action Bars 2–8 (Action Bar 1 keeps its slots showing). They come back while you drag a spell so you can drop it in. Each bar can be switched in the menu.

## Install
Copy the `ForeverPlates` folder into `World of Warcraft/_forever_/Interface/AddOns/`. (The folder name depends on your install. It's the one that already holds your other Forever addons.)

## Settings menu
Type `/fp` to open the settings window (it's also under Esc > Options > AddOns). Changes save and apply instantly, and a preview nameplate at the top shows the result.

![Settings menu](menu-preview.png)

| Tab | What you can change |
|---|---|
| General | Scale, width, height, bar texture, nameplate font, text outline, font size, always show enemy nameplates, nameplates on enemy players |
| Health | Show name, show level, level colour, last names (follow game / always / never), health text format, hostile/neutral/friendly/tapped colours, grey when someone else has the tag, totem colour for totems and mob wards (on/off). In dungeons the game can hide a mob's name, so any ward ForeverPlates has spotted once is remembered; mobs with very low max health (30 or less by default, can be changed) also count as totems; `/fp totem` marks one by hand |
| Target | Border, arrows, border colour, target size boost, fade other nameplates |
| Threat | Show threat %, position (left/centre/right), text size, threat colours on/off, colour mode, all threat colours |
| Buffs & debuffs | Show debuffs, which icons (the game's own, or ForeverPlates' own), debuff side, how many, icon size (separate sizes for the game's own icons and ForeverPlates' own), countdown size, stack count; show buffs on enemies, show buffs on allies, buff side, ally buffs: all or only yours |
| Cast bar | Show, height, spell icon, spell name, interruptible/uninterruptible colours |
| Damage numbers | Damage number font (separate from the nameplate font), with a sample |
| Action bars | Hide empty action bar slots on or off, and choose which bars (1–8) it applies to |
| Friendly | ForeverPlates bars on allies on/off, show friendly nameplates, include friendly NPCs, friendly nameplates on everyone or only your party/raid (others keep their name), show level on allies, friendly nameplate size |
| Raid marker | Show, size |

## Damage numbers
The damage numbers that float up from mobs use a bolder, easier-to-read font, Montserrat Bold by default. Change it in the Damage numbers tab (it's separate from the nameplate font), or pick "WoW default" to turn it off. **Log out and back in** after changing it, because the game only reads this font while the world loads.

![Damage numbers](damage-font-preview.png)

## Fonts
The nameplate text (General > Nameplate font) and the damage numbers (Damage numbers tab) each have their own font setting. Both can use the game's own fonts (Arial Narrow, Friz Quadrata, Morpheus, Skurri) or one of these bundled free fonts. The menu shows each font's name written in that font.

![Font options](font-options.png)

The bundled fonts are in `media/fonts` and are all licensed under the SIL Open Font License 1.1 (see `media/fonts/licenses`).

**Reset all settings** (click twice) puts everything back to the default look.

Shortcuts: `/fp scale 1.2`, `/fp role auto|tank|dps`, `/fp threat`, `/fp colors`, `/fp reset`, `/fp totem` (target a mob to make it use, or stop using, the totem colour), `/fp help`, `/fp debug` (prints what happens to each nameplate), `/fp report` (one-shot diagnostics, also saved to `WTF/Account/<account>/SavedVariables/ForeverPlates.lua` after a `/reload`).

## Note on Forever's API
Forever uses Midnight's restricted addon API, so enemy health, threat, aura and cast values can come back to addons as *secret values*. ForeverPlates passes those straight to the game's widgets, which can still display them. The addon code never does math or comparisons on them. Forever also blocks addons from reading enemy debuffs in combat, so by default ForeverPlates moves the game's own debuff icons onto its bar (Debuffs > Debuff icons: "Game's own"). The width, height and count settings only apply to ForeverPlates' own icons; the game's own icons have their own size slider. Forever hides the threat status too, so ForeverPlates hands it to the game's own colour curves, which turn a hidden value into a colour; if those aren't available it falls back to an "I have aggro / I don't" colour. `/fp report` shows which values are hidden and which colour helpers exist.
