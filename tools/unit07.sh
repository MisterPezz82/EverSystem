#!/bin/bash
set -eu
b=$HOME/eversys07
mkdir -p "$b"
for n in legacy status; do
  iverilog -g2012 -s "${n}_tb" -o "$b/$n-test" rtl/legacy.sv rtl/sms_vdp.sv "sim/${n}_tb.sv"
  vvp "$b/$n-test"
done
