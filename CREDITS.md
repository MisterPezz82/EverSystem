# Credit where it's due

## The Master System

- **Daniel Wallner**, MikeJ, **Sorgelig** and the T80 contributors for the Z80 processor, taken from [SMS_MiSTer](https://github.com/MiSTer-devel/SMS_MiSTer).
- **Jose Tejada (jotego)** for [JT89](https://github.com/jotego/jt89), the ordinary sound chip.
- **The YM2413 researchers** who read the FM chip's fixed instruments and behaviour from the silicon, and **Sehyeon Kim** for documenting it in [IKAOPLL](https://github.com/ika-musume/IKAOPLL). EverSystem's FM chip is its own code, written from that kind of documentation.
- Everyone who wrote up how the Master System's video chip behaves. EverSystem's was written from public documentation. It uses **none** of the SMS_MiSTer video files that [EverGear](https://github.com/MisterPezz82/EverGear) does.

## The cartridge

- **Krikzz**, creator of the EverDrive, for the hardware, the [SE mapper example](https://github.com/krikzz/mega-ed-pub/tree/80708bec1c89813458ec02b6b364363addb8269d/fpga/fpga_pro/SE) the board connections come from, and [EDAPP](https://github.com/krikzz/mega-ed-pub/tree/master/edapp), which lets the menu open a game with somebody else's add-on.
- **[EverGear](https://github.com/MisterPezz82/EverGear)** and **[EverBoy](https://github.com/MisterPezz82/EverBoy)**, my other two, for the start-up code, cartridge banking and sound output.
- Thanks to the people behind **Verilator, GHDL, MAME, GCC, binutils, Pillow** and [Raetro's FPGA tool environment](https://github.com/raetro/sdk-docker-fpga).

## The bit with my name on it

**MisterPezz82 / Pezz 82** had the idea, made the decisions and tested on a real console. **Anthropic's Claude** wrote most of the FPGA logic, launcher, art scripts, tests and documentation. **OpenAI's ChatGPT and Codex** helped with the EverBoy parts it reuses. Codex developed the 0.7 SG-1000 support and expanded the PAL and NTSC tests. The upstream developers didn't sign off on this, so please bring EverSystem bugs here, not to them.

## Sources and terms

| Part | Files | Terms |
|---|---|---|
| EverSystem's own code | `host`, `sim`, `tools`, `rtl/*.sv`, `rtl/fm_tables.svh` | [GPL-3.0-or-later](LICENSE) |
| Board interface | `rtl/top.sv`, `fpga/mega-pro.qsf`, from Krikzz's example | MIT for his part, GPL-3.0-or-later for ours |
| SD card link | `rtl/file_link.sv`, modelled on Krikzz's pi.sv and base_io.sv | MIT for his part, GPL-3.0-or-later for ours |
| Ordinary sound chip | `rtl/core/jt89*.v` | GPL-3.0-or-later |
| Processor | `rtl/core/T80*.vhd` | T80's own permissive licence, in each file |

The full notices are in [NOTICES.txt](NOTICES.txt) and in the SD package. The EverDrive OS and Quartus are not included. No games, saves or BIOS files are distributed. Product names are used to say what works with what.
