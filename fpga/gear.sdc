create_clock -name CLK -period 20.000 [get_ports CLK]
derive_pll_clocks
derive_clock_uncertainty
set_false_path -from [get_ports {MD_SRSTFn BTN}]
# Board reset enters pc only through this three-stage synchronizer.
set_false_path -to [get_registers {rst[0]}]
# The EverDrive's controller talks to rtl/file_link.sv on its own clock, as in Krikzz's constraints.
create_clock -name FCI_SCK -period 20.000 [get_ports FCI_SCK]
set_false_path -from [get_clocks FCI_SCK] -to [get_clocks CLK]
set_false_path -from [get_clocks CLK] -to [get_clocks FCI_SCK]
