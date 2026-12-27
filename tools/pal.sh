# pal.sh which : runs on a 50 Hz console (s, m, o) and one at 60 Hz (n)
export LIMIT=1500; mkdir -p build
S="60+10:S,180+10:B,260+10:B,330+10:B,400+300:R,420+6:ABS,430+4:D,440+4:D,450+4:B,460+6:S"
case $1 in
 s) MD=megadriv bash tools/cosim.sh p50s sonic 500 4 340 "$S";;
 m) MD=megadriv bash tools/cosim.sh p50m mm 380 10 100 "60+10:S,180+8:B,240+8:B,300+8:B,350+8:B";;
 o) MD=megadriv bash tools/cosim.sh p50o outrun 420 6 300 "60+10:S,175+8:B,235+8:B,295+8:B,340+200:B";;
 k) bash tools/cosim.sh n60m mm 380 10 100 "60+10:S,180+8:B,240+8:B,300+8:B,350+8:B";;
 n) bash tools/cosim.sh n60s sonic 480 6 380 "$S";;
esac > build/pal-$1.log 2>&1
