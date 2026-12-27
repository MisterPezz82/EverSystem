# Builds the core simulation in WSL (HOME/eversys08)
set -eu
src=$PWD; b=$HOME/eversys08; mkdir -p $b; cp -r rtl sim $b/; cd $b
if [ ! -s T80s.v ]; then
cp rtl/core/*.vhd .; python3 - <<'P'
s=open('T80.vhd').read()
assert s.count('ioq and x"7"')==1
open('T80.vhd','w').write(s.replace('ioq and x"7"','ioq and "000000111"').replace('alu : entity','alu_unit : entity').replace('Regs : entity','reg_unit : entity').replace('mcode : entity','mc_unit : entity'))
P
ghdl -a --std=08 -fsynopsys -frelaxed T80_ALU.vhd T80_MCode.vhd T80_Reg.vhd T80.vhd T80s.vhd
ghdl --synth --std=08 -fsynopsys -frelaxed -gMode=0 -gT2Write=0 -gIOWait=1 --out=verilog --no-formal T80s >T80s.v
sed -i -E 's/\bdo\b/do_o/g; s/\bpriority\b/prio/g; s/u0_\\reg /u0_regs /g' T80s.v
fi
sed 's/T80s #(\.[^;]*)) cpu(/T80s cpu(/' rtl/sms_machine.sv >sms_machine.sv
cp rtl/fm_tables.svh .
grep -n "output.*do_o\|output.*DO" T80s.v | head -2
for q in ${KINDS:-quick full}; do D=; [ $q = quick ] && D=-DQUICK
verilator -cc -O3 $D ${XD:-} --x-assign fast --noassert -CFLAGS "-O3 -march=native" -Wno-fatal -Wno-lint -Wno-style --top-module tbs sms_machine.sv rtl/gg_mapper.sv rtl/legacy.sv rtl/sms_vdp.sv rtl/fm_sound.sv rtl/core/jt89*.v T80s.v sim/tbs.sv --exe $b/sim/run.cpp --Mdir obj$q${SFX:-} --build -j 4 >v$q${SFX:-}.log 2>&1 || { grep -m12 -A3 -i "error" v$q${SFX:-}.log; exit 1; }; done
echo built
