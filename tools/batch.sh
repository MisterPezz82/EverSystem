# three at a time: name mask flags script
src=$PWD; export LIMIT=1500; F=${F:-720}; E=${E:-24}
play="100+6:1,160+6:1,220+6:1,280+6:1,340+6:1,400+6:1,420+400:R,460+20:1,520+20:1,580+20:1,640+20:1,700+20:1"
run(){ bash tools/duel.sh $1 $2 $3 ${4:-$F} "$play" $E; }
printf '%s\n' ${GAMES:-"sonic 15 0" "alex 7 0" "wb3 15 0" "outrun 15 0" "rtype 31 0" "calif 15 0" "castle 15 0" "fz2 15 0" "smb 15 0" "chaos 31 0" "sh 15 0" "ps 31 0"} >/dev/null
export -f run; export src play F E
printf '%s\n' "sonic 15 0" "alex 7 0" "wb3 15 0" "outrun 15 0" "rtype 31 0" "calif 15 0" "castle 15 0" "fz2 15 0" "smb 15 0" "chaos 31 0" "sh 15 0" "ps 31 0" "golv 15 0" "gaunt 7 0" | xargs -P 3 -I{} bash -c 'run {}'
echo BATCH DONE
