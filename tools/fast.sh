# fast.sh app tag machine : Sonic flat out through Green Hill, black border chosen in the menu first
export LIMIT=3400 NOMCU=1 APP=$1; [ -n "$3" ] && export MD=$3
bash tools/cosim.sh $2 sonic ${F:-1300} 10 390 "40+6:S,152+6:B,212+6:B,272+6:B,332+6:B,392+1500:R,522+30:B,652+30:B,782+30:B,912+30:B,1042+30:B,1172+30:B" > build/$2.log 2>&1
