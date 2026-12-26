# EverSystem 0.6

**Play Master System games from the Mega EverDrive Pro menu on your Mega Drive or Genesis, with FM sound, a speed boost and a menu inside the game.** Copy your own games onto the SD card, let a small script rename them, and open one from the menu. No BIOS needed.

**[Download EverSystem 0.6 for SD card](https://github.com/MisterPezz82/EverSystem/releases/download/v0.6/EverSystem-0.6.zip)** · [Setup & controls](docs/PLAY.md) · [Build guide](docs/BUILD.md) · [Credits](CREDITS.md)

A Mega Drive can already play Master System games. It has most of one inside, and the EverDrive knows how to switch it on. So the fair question is why anyone would build another one in the cartridge. Here's the excuse:

- **FM sound.** The Japanese Master System had an extra sound chip, and a good few games have a second soundtrack for it. A Mega Drive hasn't got that chip. EverSystem brings its own.
- **Speed Boost.** Runs the game's processor one and a half times as fast, for games that slow down when it all kicks off.
- **Less flicker.** Up to 16 sprites on a line instead of 8. Prefer the flicker? There's a switch for that too.
- **A menu inside the game.** Hold **A** and **B**, press **Start**.
- **It remembers.** Your settings stay on the SD card, the same for every game.
- **The console stays in Mega Drive mode.** The 32X gets in the way of Master System mode, so in theory this plays with one fitted. I haven't confirmed that on mine yet.

![The EverSystem loading screen. A smiling console with two pads, and an egg rolling along the loading bar](docs/screens/loading.gif)

| Sonic the Hedgehog | OutRun |
|:--:|:--:|
| ![Sonic running through Green Hill](docs/screens/sonic.png) | ![The OutRun start line](docs/screens/outrun.png) |
| **Fantasy Zone II** | **Golvellius** |
| ![Fantasy Zone II](docs/screens/fz2.png) | ![Golvellius](docs/screens/golvellius.png) |
| **The menu, inside a game** | **Options, before a game** |
| ![The EverSystem menu with Border set to Black](docs/screens/menu.png) | ![The EverSystem options screen with FM sound off](docs/screens/options.png) |

These are **simulation screenshots**: the real launcher and FPGA design running together on a PC, not photos of a telly. No games included.

## What actually ran on the telly?

| On a real Mega Drive and Mega EverDrive Pro | Result |
|---|---|
| EverSystem 0.3, never released | It works. With a black border, stray dots showed in the top few lines |
| EverSystem 0.4, never released | The top of the picture got covered when Sonic ran very fast |
| EverSystem 0.6, this one | **Not tried on a console yet.** Both faults above are fixed in simulation, and remembering your settings has only run there too |

Everything else on this page is simulation until I say otherwise. That includes 50 Hz, how the FM sound compares with the real chip, the 32X and in-game saving. Check your saves before trusting a long playthrough.

## From download to sofa

1. Back up your SD card, especially `MEGA/gamedata`.
2. Extract **EverSystem-0.6.zip**. Merge its `MEGA` folder into the root of the SD card and keep what's already there. You should end up with `MEGA/edapp/smg/app.md`, `mapper.rbf` and `config.txt` side by side.
3. Copy unzipped `.sms` games to a normal games folder. Drag that folder onto **Rename sms to smg.bat**. It goes through every subfolder, tells you how many it found and asks before touching anything.
4. Open the **game** in the EverDrive menu, not `app.md`. **B** is button 1, **C** is button 2, **Start** is Pause.

[The player's guide](docs/PLAY.md) has the menu, the options and what to do when it goes wrong.

## Why .smg?

The EverDrive keeps `.sms` for its own Master System mode, so EverSystem answers to `.smg` instead. The file inside is exactly the same, and **Rename smg to sms.bat** puts every name back. [EverGear](https://github.com/MisterPezz82/EverGear) does the same trick with `.egg`.

## Not in yet

Light gun, paddle, 3-D glasses, double-size sprites (a few games), SG-1000 games, and older games that use the SG-1000's picture modes, such as F-16 Fighting Falcon.

[Report a problem](https://github.com/MisterPezz82/EverSystem/issues) with the console model, region, 50 or 60 Hz, firmware, game name and what you did. Please leave ROMs, saves and personal paths out of reports.

## A word about the AI slop

Yes, again. The code, FPGA logic, artwork, tests and this page were made with AI, Claude in this case, on top of parts from EverGear and EverBoy. I supplied the idea, the console and the complaints about dots. Please judge it by what it does on your telly, and have a look at the source.

**Daniel Wallner and the T80 contributors, Jose Tejada, Krikzz and the people who photographed the FM chip under a microscope** did the hard part long before I turned up. [Full credits](CREDITS.md).

Unofficial hobby project by **Pezz 82**. No affiliation with or endorsement by Sega, the hardware makers, game publishers or upstream projects. Code is GPL-3.0-or-later, apart from the parts listed in the [credits](CREDITS.md#sources-and-terms). Game screenshots belong to their owners and are excluded.
