create_clock -name I_clk -period 37.037 [get_ports {I_clk}]
create_generated_clock -name hdmi_serial -source [get_ports {I_clk}] -multiply_by 5 [get_pins {hdmi_pll/rpll_inst/CLKOUT}]
create_generated_clock -name pixel -source [get_pins {hdmi_pll/rpll_inst/CLKOUT}] -divide_by 5 [get_pins {pixel_clock_divider/CLKOUT}]
create_clock -name ddr_user -period 10.044 [get_nets {rom/ram_clk}]
create_clock -name ddr_fast -period 2.511 [get_pins {rom/pll/rpll_inst/CLKOUT}]
# DDR3 PHYの高速クロックとの境界はリファレンス設計と同様に制約する。
# HDMI/コアとDDR3のPLLは独立し、メモリ要求と応答はCDCを通る。
set_clock_groups -asynchronous -group [get_clocks {I_clk pixel hdmi_serial}] -group [get_clocks {ddr_user}] -group [get_clocks {ddr_fast}]
