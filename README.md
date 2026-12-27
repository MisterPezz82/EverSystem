# EverSystem 0.8

**Play Master System and SG-1000 games from the Mega EverDrive Pro menu on your Mega Drive or Genesis, with a speed boost, less flicker and a menu inside the game.** Use the rename script for Master System games and the included converter for SG-1000 games. No BIOS needed.

**[Download EverSystem 0.8 for SD card](https://github.com/MisterPezz82/EverSystem/releases/download/v0.8/EverSystem-0.8.zip)** · [Setup & controls](docs/PLAY.md) · [Build guide](docs/BUILD.md) · [Credits](CREDITS.md)

A Mega Drive can already play Master System games. It has most of one inside, and the EverDrive knows how to switch it on. So the fair question is why anyone would build another one in the cartridge. Here's the excuse:

- **Speed Boost.** Runs the game's processor one and a half times as fast, for games that slow down when it all kicks off.
- **Less flicker.** Up to 16 sprites on a line instead of 8. Prefer the flicker? There's a switch for that too.
- **A menu inside the game.** Hold **A** and **B**, press **Start**.
- **It remembers.** Your settings stay on the SD card, the same for every game.
- **The console stays in Mega Drive mode.** The 32X gets in the way of Master System mode. EverSystem doesn't use that mode, so it's designed to play with one fitted.

**FM sound is still here.** The EverDrive Pro's own Master System mode already plays the Japanese FM soundtracks, and EverSystem keeps that. You can switch it on or off in the menu.

![The EverSystem loading screen. A smiling console with two pads, and an egg rolling along the loading bar](docs/screens/loading.gif)

| Sonic the Hedgehog | OutRun |
|:--:|:--:|
| ![Sonic running through Green Hill](docs/screens/sonic.png) | ![The OutRun start line](docs/screens/outrun.png) |
| **Fantasy Zone II** | **Golvellius** |
| ![Fantasy Zone II](docs/screens/fz2.png) | ![Golvellius](docs/screens/golvellius.png) |
| **The menu, inside a game** | **Options, before a game** |
| ![The EverSystem menu with Border set to Black](docs/screens/menu.png) | ![The EverSystem options screen with FM sound off](docs/screens/options.png) |

These are **simulation screenshots**: the real launcher and FPGA design running together on a PC, not photos of a telly. No games included.

## What's new in 0.8 - SG-1000 improvements

Monaco GP's road now holds together through bends that broke up in 0.7. The two hardware captures below show separate runs. The right side uses the 0.8 development build shipped here.

![Monaco GP on hardware. A broken road edge in 0.7 and a continuous bend in 0.8](docs/screens/monaco-gp.png)

- Graphics I and II now reuse tile patterns so scrolling needs fewer transfers.
- Sprite graphics get priority over background patterns. C-SO! has been tested in simulation and still needs a hardware check.
- Seven colours are closer to the SG-1000 reference palette.

Upgrade both `app.md` and `mapper.rbf` together. Keep your existing `.smg` games and `options.dat`. See the [SG-1000 setup guide](docs/PLAY.md#sg-1000) for new games. Standard linear cartridges up to 48 KiB are supported. Large screen changes can still take several refreshes.

Check your saves before trusting a long playthrough.

## From download to sofa

1. Back up your SD card, especially `MEGA/gamedata`.
2. Extract **EverSystem-0.8.zip**. Merge its `MEGA` folder into the root of the SD card and keep what's already there. You should end up with `MEGA/edapp/smg/app.md`, `mapper.rbf` and `config.txt` side by side.
3. For Master System, copy unzipped `.sms` games to a normal games folder. Drag that folder onto **Rename sms to smg.bat**. It goes through every subfolder, tells you how many it found and asks before touching anything.
4. For SG-1000, run `python sg.py "game.sg"` in the extracted folder and copy the new `.smg` file to the card. Keep these separate from the SMS rename scripts.
5. Open the **game** in the EverDrive menu, not `app.md`. **B** is button 1, **C** is button 2, **Start** is Pause.

[The player's guide](docs/PLAY.md) has the menu, the options and what to do when it goes wrong.

## Why .smg?

The EverDrive keeps `.sms` for its own Master System mode, so EverSystem answers to `.smg` instead. For Master System games the file inside is exactly the same, and **Rename smg to sms.bat** puts every name back. [EverGear](https://github.com/MisterPezz82/EverGear) does the same trick with `.egg`.

## Not in yet

Light gun, paddle, 3-D glasses, full Master System Mode 4 sprite magnification, special SG-1000 expansion RAM and SC-3000 keyboard support.

[Report a problem](https://github.com/MisterPezz82/EverSystem/issues) with the console model, region, 50 or 60 Hz, firmware, game name and what you did. Please leave ROMs, saves and personal paths out of reports.

## A word about the AI slop

Yes, again. The code, FPGA logic, artwork, tests and this page were made with AI, Claude and Codex, on top of parts from EverGear and EverBoy. I supplied the idea, the console and the complaints about dots. Please judge it by what it does on your telly, and have a look at the source.

**Daniel Wallner and the T80 contributors, Jose Tejada, Krikzz and the people who photographed the FM chip under a microscope** did the hard part long before I turned up. [Full credits](CREDITS.md).

Unofficial hobby project by **Pezz 82**. No affiliation with or endorsement by Sega, the hardware makers, game publishers or upstream projects. Code is GPL-3.0-or-later, apart from the parts listed in the [credits](CREDITS.md#sources-and-terms). Game screenshots belong to their owners and are excluded.
