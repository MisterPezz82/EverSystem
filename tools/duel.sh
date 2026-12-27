# duel.sh name mask flags frames script every : ours and MAME's, pictures copied to build/
src=$PWD; n=$1; rm -rf $HOME/eversys08/out/$n-*.ppm $HOME/eversys08/ref/$n
bash tools/try.sh $n $2 $3 $4 "$5" "every/$6" &
bash tools/ref.sh $n $(($4+15)) "$5" "every/1" | grep -v SHOT &
wait; mkdir -p build/o build/ref; rm -rf build/ref/$n build/o/$n-*; cp $HOME/eversys08/out/$n-*.ppm build/o/; cp -r $HOME/eversys08/ref/$n build/ref/
