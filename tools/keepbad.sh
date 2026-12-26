# keepbad.sh : no answer from the controller at all, and a card that refuses
export LIMIT=1500; c() { bash tools/cosim.sh "$@" 2>&1 | grep -E "MCU|GAME|ERROR|CRASH|each sync"; }
(echo "no controller"; NOMCU=1 c keep4 sonic 260 4 20 "40+6:S,190+6:ABS,230+6:S") >build/kb1.log & (echo "card refuses"; NOCARD=1 c keep5 sonic 300 4 20 "40+6:S,190+6:ABS,205+4:U,215+4:U,225+4:U,235+4:B,250+6:S,275+6:ABS") >build/kb2.log & wait; cat build/kb1.log build/kb2.log
