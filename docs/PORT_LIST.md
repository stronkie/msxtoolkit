# Games to port to MSX2

Tested on 30 December 2026: the CPC 6128 source of 17 games was built with this toolkit, almost without changes. **15 start and show their title and first screens**
(cartridge, openMSX). That is a trial only: the art still has CPC sizes, nothing was played through and no trial build is kept.
Repo folder for a port: `MSX2/`.

| # | Game | CPC source in | Trial | What is left | State |
|---|---|---|---|---|---|
| 1 | Stronkie Soft Dev Tycoon | Stronkie-Soft-Dev-Tycoon/6128 | - | - | **V0.1 (2026-12-30)**, in `MSX2/`; look at its make_data.py for new art from the Amiga pictures |
| 2 | Stronkie's Darts | darts/6128 | runs, board right | score digits, wall pattern | - |
| 3 | Stronkie's Superpipes | superpipes/6128 | runs, level right | menu cursor, 1 colour effect, speed check | - |
| 4 | Stronkie's Tabletop Games | tabletop/CPC6128 | runs, menu + Four in a Row right | check the pieces of all 11 games | - |
| 5 | Stronkie's Soccer Manager | soccormanager/CPC6128 | runs | check the match, two program parts, saving | - |
| 6 | Stronkie's Opoly | stronkieopoly/6128 | runs | tile buffer at &9A00 must move, board art | - |
| 7 | Stronkie's Blocks | blocks/CPC6128 | runs and plays | blocks and background, 1 colour effect | - |
| 8 | Stronkie's Snake | c64-snake-game/CPC6128 | runs and plays | tiles, 1 colour effect, only 2K memory free | - |
| 9 | Stronkie's Clover Snake | shakeit/CPC6128 | runs and plays | tiles | - |
| 10 | Stronkie's Battleships | battleships/CPC6128 | runs and plays | sea and ship tiles, text on the title picture says CPC | - |
| 11 | Stronkie's Pipe Panic | Stronkies-Pipedream/CPC6128 | runs and plays | tiles, title picture missing | - |
| 12 | Stronkie's Robot | mrrobotclone/6128 | title runs, level not seen yet | menu cursor, tiles, sprite speed, 1 colour effect | - |
| 13 | Stronkie Station Tycoon | amigaidle/6128 | runs | station art, colours per band, 1 colour effect | - |
| 14 | Stronkie's Rummy Tiles | rumicub/CPC6128 | menu runs | title picture missing, table not seen yet | - |
| 15 | Stronkie's Slot Machine | Stronkie-slotmachine-amiga-500/6128 | runs | reels stay empty: they write straight into CPC screen memory, use vcmd() | - |
| 16 | Ghost Zappers | ghostzappers/6128 | does not build yet | picture data too big for the banks: use sheets, sprites with vcmd() | - |
| 17 | Ghost Zappers: Tycoon | GhostZapperTycoonAmiga/6128 | does not build yet | program part 3 is 9.5K, the limit is 8K: split it | - |

Not from the CPC, a job of its own: The World of Stronkie (C64 text adventure; no CPC version in C to start from).
Better not: Pinball, RC Cup, Stronkie Soccer, StoneAge, Stronkie RTS, Lemmings, Space Trader, Spook City (scrolling, speed or size: more a new game than a port).
