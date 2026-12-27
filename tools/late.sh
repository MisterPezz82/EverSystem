# late.sh tag from : how far down the display came on in each picture, in lines (0 or 1 is right, up to 15 stays hidden behind the top border)
f=$HOME/eversys08/co-$1/mame.log; echo "$1 pictures so far $(grep -c '^F' $f)"
grep SWITCH $f | awk -v a=$2 '$3>a{print $5,$6}' | sort -n | uniq -c | awk '{printf "%s x%s %s | ",$2,$1,$3}'; echo
