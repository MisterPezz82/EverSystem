# Building EverSystem

[Home](../README.md) · [Credits](../CREDITS.md)

You don't need any of this to play.

| Folder | Contents |
|---|---|
| `rtl` | The FPGA design. `top.sv` is the cartridge side, `sms_machine.sv` the Master System, `sms_vdp.sv` its video chip, `fm_sound.sv` the FM chip, `file_link.sv` the way to the SD card |
| `rtl/core` | Processor and ordinary sound chip |
| `host` | The Mega Drive launcher in C and 68000 assembly |
| `fpga` | Quartus project for the Mega EverDrive Pro's EP4CE15 |
| `tools`, `sim` | Build scripts, the script that draws the loading screen, and the simulation |
| `sd` | The rename scripts |

## Build

Use Linux or WSL with Python 3.12+, Pillow and the GNU m68k tools. The FPGA build uses Quartus II 13.1 with Cyclone IV E support. `tools/fit.sh` expects the same isolated Quartus setup as [EverBoy](https://github.com/MisterPezz82/EverBoy/blob/main/docs/BUILD.md). With Quartus on your own path, open `fpga/mega-pro.qpf` instead. Run these from the root.

```sh
sudo apt-get install proot gcc-m68k-linux-gnu binutils-m68k-linux-gnu python3-pil
bash tools/host.sh
bash tools/fit.sh
```

You get `build/app.md` and `build/quartus-se/mega-pro.rbf`, which goes on the card as `mapper.rbf`. `app.md` is a Mega Drive program, not a Markdown file. The two belong together, so copy both.

The simulation scripts need Verilator, GHDL and MAME, and your own games in `private/roms`. `tools/ref.sh` and `tools/fmref.sh` also need a Mark III BIOS that you supply. None of that is included.

| | |
|---|---|
| Logic elements | 13,953 of 15,408 (91%) |
| M9K memory blocks | 56 of 56 |
| Worst setup slack | 3.825 ns |
| Worst hold slack | 0.157 ns |
| Tool | Quartus II 13.1 |

The external pins have no timing constraints, so those figures cover the inside of the chip only.

## How the picture gets across

A finished 256x192 picture is 24,576 bytes and the console takes about 11.7 KB a refresh, so finished pictures would only
manage 30 Hz. EverSystem sends the game's own tiles, name table and sprites instead, and the Mega Drive's chip draws them.
Only what changed is sent. The FPGA plays the game about 70 lines ahead, records each line's scroll and any change of
colour partway down, and the launcher repeats them as the console draws. `host/main.c` has the line by line plan.

`rtl/sms_vdp.sv` was written for this from public documentation. None of the seven SMS_MiSTer video files that have no
licence is used. T80 (Z80) and jt89 (sound) keep their own licences, in their files. The board interface is Krikzz's.

## FM sound

`rtl/fm_sound.sv` is a YM2413 written for this. The YM2413 core MiSTer uses may not be used commercially, which clashes with this
project's GPL. The fixed instruments and the order of a note's start follow what die-shot researchers found (the set has the
checksum MAME expects, 6f582d01; IKAOPLL by Sehyeon Kim, BSD, documents both). It answers at ports f0-f2 as a Japanese Master System does.

## Menu

Held A and B plus Start stops the game's clock at a fixed line, so it comes back in step with the console. The menu is drawn in
the console's window plane, which leaves the game's own tiles alone. Restart also clears the game's memory.

## Remembered settings

`rtl/file_link.sv` gives the launcher a byte queue each way to the EverDrive's own controller, which reads and writes files on
the card. The commands are the ones in Krikzz's edio sample. Nothing but the queues answers the controller. The launcher
reads 16 bytes from `MEGA/edapp/smg/options.dat` before its first screen, and writes them as the options or the menu close,
if something changed. Every wait has a limit. Game saves aren't involved: the EverDrive's menu looks after those.
`tools/keep.sh` and `tools/keepbad.sh` test it with `sim/mcu.h` standing in for the controller.

## Screens

`tools/splash.py` draws the loading screen and packs it into `host/splash.h`. Its 309 tiles go into video memory the game
can't reach, with palette line 3, so the menu inside a game can use the same logo.

## Dots at the top, seen on a console with 0.3

Two weaknesses were found in the launcher. The second is the likelier cause: a short Sonic run with 0.3 sent its colours in time.
MAME draws neither kind of dot.

- Colours could be sent as late as about line 255 at 60 Hz, which is visible border, because the line counter goes back 6
  lines during the hidden ones. They now wait for lines 232-234 (257-259 at 50 Hz), before any copy that would run past them.
- The display was switched on at any point of a line. It now happens as a line begins, the cure used in EverGear 1.1.

## The top of the picture covered, seen on a console with 0.4

Changed tiles that don't fit in one blank period wait for the next. The launcher used to move the waiting ones to the front of
their list just before the picture, which took over 20 lines when there were many. The display came on late, and the border
colour covered the top. They now stay where they are, in a list that goes round, and the last copy ends 3 lines sooner.
MAME hid this, because it copies 222 words a line and a console 83. `XF=-DREAL_DMA bash tools/host.sh` builds a test launcher
that waits for the difference, and `tools/fast.sh` and `tools/late.sh` run Sonic flat out and list when the display came on.

## 50 Hz

The launcher reads the video chip's PAL flag each picture and passes it on. The game's picture then has 313 lines, its line
counter counts as a European console's does, and one clock in 106 is dropped, which gives the European CPU speed. The console
has 51 more blank lines, so more changed tiles fit in each picture.

## Sprite limit

The console's chip shows 16 sprites a line. For the original's 8, the FPGA works out before each picture which lines of which
sprites to drop. Up to 16 partly dropped sprites get their own copies of their tiles; any past that stay whole.

## Legacy video and tests

For Graphics I and II, the launcher now transfers a 768-word name table and reuses pattern tiles. The FPGA maps each Graphics II bank separately. To repeat the scrolling tests, build the core and co-simulation, supply marked Monaco.sms and CSO.sms fixtures under private/roms, and run `bash tools/road08.sh`.

`rtl/legacy.sv` reads the TMS9918A tables during vertical blank and caches patterns and colours. A changed group stays queued until the launcher copies it. The display can take several frames to catch up after a large update.

Run `bash tools/unit07.sh` with Icarus Verilog for graphics, sprite clipping, collision and overflow tests. No games are needed. The standalone bench accepts `PAL=1` for 313 lines or `PAL=0` for 262 lines. After `bash tools/core.sh`, run `bash tools/sgcheck.sh Exerion` with your own `private/roms/Exerion.sg` to capture a MAME reference and exercise both standards. Use a fresh tag for every co-simulation. The source includes an optional original test pattern generator, `python3 tools/bars07.py bars.smg`.

## Checks (simulation)

- `tools/batch.sh` runs 14 games beside MAME's Mark III. Where both reach the same scene the pictures match, often dot for dot.
- `tools/cosim.sh` runs the launcher and FPGA code together, with MAME's Mega Drive as the console.
- MAME doesn't show the masked left column of the Mega Drive's chip.
- FM: `tools/fmtest.py`, `fmref.sh` and `fmcmp.py` play the same register writes on MAME's FM unit. Levels and tone match closely.
  Note starts differ by a few samples, and two behaviours follow the real chip instead of MAME (see `FM_LIKE_MAME`).
- Sprite limit: `tools/sprtest.py` makes two crowded still pictures. Both match MAME's Mark III with 0 wrong dots.
