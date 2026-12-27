# Playing EverSystem 0.8

[Home](../README.md) · [Download the SD package](https://github.com/MisterPezz82/EverSystem/releases/download/v0.8/EverSystem-0.8.zip)

## First run

1. You need a Mega Drive or Genesis, a **Mega EverDrive Pro** and a controller. [Krikzz documents EDAPP support from OS 4.08](https://github.com/krikzz/mega-ed-pub/tree/master/edapp).
2. Back up the card, especially `MEGA/gamedata`. Extract the ZIP and merge its `MEGA` folder into the root of the card. If your file manager wants to replace the whole folder, copy just `smg` into the existing `MEGA/edapp`. Leave `egg`, `gb`, `gbc` and any others alone.
3. Put your own unzipped games in a normal folder outside `MEGA`, then follow the instructions for the game system below.
4. Eject safely, insert the card with the power off and open the game from the EverDrive menu. Open the game, not `app.md`.

**Upgrading?** Replace `app.md` and `mapper.rbf` together. A wrong mix stops on a red screen.

## Turning .sms into .smg

- **Rename sms to smg.bat** gets your games ready. **Rename smg to sms.bat** undoes it.
- Drag a games folder onto the script, or put the script in the folder and double-click it.
- It searches **every subfolder**, tells you how many it found and changes nothing until you say so.
- It renames, it doesn't copy. If the new name already exists, that file is left alone and listed.

On a Mac or Linux, any bulk renamer will do. Only the extension changes.

## SG-1000

Put a copy of your own uncompressed `.sg` file beside `sg.py` in the extracted ZIP folder. With Python 3 installed, open a terminal there and run `python sg.py "game.sg"`. On Windows you can also use `py sg.py "game.sg"`.

Copy the resulting `.smg` file to a separate games folder on the card. The converter leaves your original alone, adds a cartridge marker to the new copy and refuses to overwrite existing files. The launcher should show **SG-1000**. Keep the original for use with other systems. The SMS rename scripts cannot undo this conversion.

The converter accepts linear cartridges up to 48 KiB. Special cartridge hardware and keyboard software are outside the current scope. Master System games using older video modes still use the regular SMS rename procedure.

## Pad

| Mega Drive | Effect |
|---|---|
| D-pad | Move |
| B or A / C | Button 1 / Button 2 |
| Start | Pause |
| Hold A and B, press Start | The menu |

## While a game loads

You get about two seconds. Press **B** to switch Speed Boost, or do nothing and the game starts by itself. Press **C** and it waits for you, with more options:

| Button | Setting |
|---|---|
| B | Speed Boost |
| Left, Right | Game size |
| Down | Cartridge type |
| A | Region |
| Up | FM sound |
| Start | Play |

![The options screen](screens/options.png)

## The menu inside a game

Hold **A** and **B**, then press **Start**. To a game, A and B are the same button, so none of them needs both. **Up** and **Down** choose, **B** changes, **Start** goes back.

| Setting | Choices |
|---|---|
| Speed Boost | Off or On. The processor runs 1.5 times as fast. Some games may misbehave |
| Sprites a line | Up to 16, or 8 as on the original. 8 flickers more, but some games hide things that way |
| FM sound | On or Off. Games look for it as they start, so restart after changing it |
| Region | Auto, Japan or Export. Restart after changing it |
| Left edge | Hidden when the game asks for it, as on the original, or always shown |
| Border | The game's colour, or black |
| Swap pads | Off or On |

![The menu, with Border set to Black](screens/menu.png)

Settings are saved as you leave the menu or the options, in `MEGA/edapp/smg/options.dat` on the SD card, and are the same for every game. Delete that file to go back to the usual ones. Size and cartridge type are worked out afresh for each game. If the menu says NOT SAVED TO THE SD CARD, everything still works until you switch off.

## 50 Hz

EverSystem follows the console. Set to 50 Hz, games run slower with normal pitch and taller borders, as on a European Master System. A few games made only for 60 Hz may misbehave, as they did back then.

## Trouble?

- **Solid red:** `app.md` and `mapper.rbf` don't match. Copy both again.
- **Solid magenta:** the cartridge didn't answer. Copy the `smg` folder again.
- **Garbled graphics in one game:** press **C** while it loads and try another size or cartridge type.
- **A game from the list of [things not in yet](../README.md#not-in-yet):** sorry.

## Taking it off

Delete `MEGA/edapp/smg` and run **Rename smg to sms.bat** only on your Master System games. Keep the original SG-1000 files.
