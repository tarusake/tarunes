create_clock -name I_clk -period 37.037 [get_ports {I_clk}]
create_clock -name ddr_user -period 10.044 [get_nets {rom/ram_clk}]
create_clock -name ddr_fast -period 2.511 [get_pins {rom/pll/rpll_inst/CLKOUT}]
# DDR3 PHYの高速クロックとの境界はリファレンス設計と同様に制約する。
# DDR3ユーザークロックと27MHzローダーの間は要求・応答CDCを通る。
set_clock_groups -asynchronous -group [get_clocks {I_clk}] -group [get_clocks {ddr_user}] -group [get_clocks {ddr_fast}]
