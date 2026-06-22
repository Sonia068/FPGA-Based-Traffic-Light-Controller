## =====================================================================
## nexys_a7.xdc — Example pin constraints for a Digilent Nexys A7
## (Xilinx Artix-7). Adjust PACKAGE_PIN values to match your actual
## board's master XDC / reference manual before running implementation.
## =====================================================================

# 100 MHz onboard oscillator (set CLK_HZ=100_000_000 in top.v if used)
set_property PACKAGE_PIN E3  [get_ports clk_50m]
set_property IOSTANDARD LVCMOS33 [get_ports clk_50m]
create_clock -period 10.000 -name sys_clk [get_ports clk_50m]

# Reset pushbutton (active high)
set_property PACKAGE_PIN C12 [get_ports rst_btn]
set_property IOSTANDARD LVCMOS33 [get_ports rst_btn]

# Inputs: vehicle sensors / pedestrian / emergency / night switches
set_property PACKAGE_PIN N17 [get_ports veh_ns_raw]
set_property PACKAGE_PIN M18 [get_ports veh_ew_raw]
set_property PACKAGE_PIN P17 [get_ports ped_btn_raw]
set_property PACKAGE_PIN M17 [get_ports emergency_raw]
set_property PACKAGE_PIN P18 [get_ports night_raw]
set_property IOSTANDARD LVCMOS33 [get_ports {veh_ns_raw veh_ew_raw ped_btn_raw emergency_raw night_raw}]

# North-South lamps
set_property PACKAGE_PIN U16 [get_ports NS_G]
set_property PACKAGE_PIN E19 [get_ports NS_Y]
set_property PACKAGE_PIN U19 [get_ports NS_R]

# East-West lamps
set_property PACKAGE_PIN V19 [get_ports EW_G]
set_property PACKAGE_PIN W18 [get_ports EW_Y]
set_property PACKAGE_PIN U15 [get_ports EW_R]

# Pedestrian signal
set_property PACKAGE_PIN V14 [get_ports PED_WALK]
set_property PACKAGE_PIN V13 [get_ports PED_DONT]

set_property IOSTANDARD LVCMOS33 [get_ports {NS_G NS_Y NS_R EW_G EW_Y EW_R PED_WALK PED_DONT}]

# Optional 4-bit state debug header (route to extra LEDs/PMOD as available)
set_property PACKAGE_PIN T0  [get_ports {STATE_ID[0]}]
set_property PACKAGE_PIN T1  [get_ports {STATE_ID[1]}]
set_property PACKAGE_PIN T2  [get_ports {STATE_ID[2]}]
set_property PACKAGE_PIN T3  [get_ports {STATE_ID[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {STATE_ID[*]}]
