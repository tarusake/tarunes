create_clock -name I_clk -period 37.037 [get_ports {I_clk}]
create_clock -name ddr_user -period 12.346 [get_pins {rom/pll/rpll_inst/CLKOUTD}]
create_clock -name ddr_fast -period 3.086 [get_pins {rom/pll/rpll_inst/CLKOUT}]
create_clock -name ddr_phase -period 3.086 -waveform {0.772 2.315} [get_pins {rom/pll/rpll_inst/CLKOUTP}]
# DDR3 PHYの高速クロックとの境界はリファレンス設計と同様に制約する。
# DDR3ユーザークロックと27MHzローダーの間は要求・応答CDCを通る。
set_clock_groups -asynchronous -group [get_clocks {I_clk}] -group [get_clocks {ddr_user}] -group [get_clocks {ddr_fast ddr_phase}]
