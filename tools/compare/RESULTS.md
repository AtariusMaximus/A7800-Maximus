# PROPack v8.17 comparison: this build vs A7800 5.2

All 1309 ROMs in Trebor's PROPack v8.17 (Retail v7.0 and UPHHD 2026-01-01), run in both emulators with the same
inputs at the same frames, four screenshots each (frame 420 title, then 1300, 1900 and 2500 in play), compared pixel by
pixel. No BIOS; XM games with `-cart1 xm`. Per-ROM numbers: `propack-8.17-results.csv` (the fraction of pixels that
differ in each shot).

| | ROMs | all 4 shots identical | title identical, later play drifts | title < 0.5% different | title different |
|---|---|---|---|---|---|
| Retail | 115 | 75 | 33 | 4 | 3 |
| Homebrews | 258 | 212 | 34 | 8 | 4 |
| Hacks | 342 | 221 | 108 | 9 | 4 |
| Demos | 454 | 379 | 21 | 39 | 15 |
| Prototypes | 68 | 33 | 21 | 7 | 7 |
| Utilities | 72 | 60 | 4 | 7 | 1 |
| **All** | **1309** | **980** | **221** | **74** | **34** |

What the differences are:

- **Later play drifts**: the title screen matches exactly, then the game goes its own way (enemy positions, random
  numbers). A one-cycle timing difference is enough to change a game's random numbers, and from then on the random
  joystick input plays a different game. The screens are equally correct.
- **Title < 0.5%**: a few pixels at a mid-line colour or mode change, from one-cycle differences in when a
  display-list interrupt lands. Current MAME's 6502 samples interrupts one cycle before the end of an instruction, as
  the real chip does; MAME 0.188's core checked at the very end.
- **Title different**: animated demos caught at a different point in their animation, and ROMs that don't run in either
  emulator (Double Dragon and Rampage "OM" alternates, standalone High Score Cartridge, Test Cartridge, Star Typer bad
  dumps and other prototypes that show the same "no game" stripes in both). Current MAME's 6502 also takes five more
  cycles to reset than MAME 0.188's, as the real chip does, so code that never waits for the beam runs 5 cycles later.
- **Better than 5.2**: Rampart (prototype) and both Impossible Mission C64 hacks run here and show a blank or striped
  screen in 5.2.

No ROM that runs in 5.2 fails to run here.

Fixed on the way: WSYNC released the CPU one cycle late on current MAME, so writes after WSYNC landed two pixels late
(`mame/patches/0005`). Ace of Aces, the 7800 Kernel Demo and the WSYNC gradient demos now match 5.2 pixel for pixel.
