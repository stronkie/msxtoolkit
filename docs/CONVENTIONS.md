# Rules for every MSX2 game

- Machine: **MSX2, 64K memory, 128K video memory**, joystick in port 1 or keyboard, 50 Hz. Also for MSX2+ and turbo R. Not for MSX1 (it shows a message).
- Every game as disk (`.dsk`) and cartridge (`.rom`). **A cartridge cannot save**: say so on the page and in the manual (`ONROM` is 1 in the program).
- Every disk starts with the Stronkie Soft intro, then a loading picture, then the title. `mkgame.py` does the first two.
- Credit on the title: "Created By Mark Stronks, Stronkie Soft". Version on the title, first version V0.1.
- Two versions per game: the full game and one free demo (`-DDEMO`).
- Dev mode: **CTRL + GRAPH + D** (or CTRL + SHIFT + D): DEV on the screen, no records are saved. M = music, ESC = back.
- The MSX2 version lives in the game's own repo in the folder `MSX2/`: files + README.md on top, source in `src/`, older builds in `previous versions/`.
- Never mention the GitHub address in a game, on itch or in a manual.
- Always look at the screens in the emulator (intro, loading picture, title, game, demo), disk and cartridge, before a game goes to Mark.
