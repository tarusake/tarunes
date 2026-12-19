`default_nettype none

// SDRAMのコマンドとデータの設定・保持時間を確保するため、180度の位相差を作る。
module nano20k_sdram_clock (
    input  wire clk_in,
    output wire clk,
    output wire clk_sdram,
    output wire lock
);
    rPLL pll (
        .CLKIN(clk_in), .CLKFB(1'b0), .RESET(1'b0), .RESET_P(1'b0),
        .FBDSEL(6'b0), .IDSEL(6'b0), .ODSEL(6'b0),
        .PSDA(4'b0), .DUTYDA(4'b0), .FDLY(4'b0),
        .CLKOUT(clk), .CLKOUTP(clk_sdram), .LOCK(lock),
        .CLKOUTD(), .CLKOUTD3()
    );
    defparam pll.FCLKIN = "27";
    defparam pll.IDIV_SEL = 1;
    defparam pll.FBDIV_SEL = 1;
    defparam pll.ODIV_SEL = 32;
    defparam pll.DYN_IDIV_SEL = "false";
    defparam pll.DYN_FBDIV_SEL = "false";
    defparam pll.DYN_ODIV_SEL = "false";
    defparam pll.PSDA_SEL = "1000";
    defparam pll.DYN_DA_EN = "false";
    defparam pll.DUTYDA_SEL = "1000";
    defparam pll.CLKOUT_FT_DIR = 1'b1;
    defparam pll.CLKOUTP_FT_DIR = 1'b1;
    defparam pll.CLKOUT_DLY_STEP = 0;
    defparam pll.CLKOUTP_DLY_STEP = 0;
    defparam pll.CLKFB_SEL = "internal";
    defparam pll.CLKOUT_BYPASS = "false";
    defparam pll.CLKOUTP_BYPASS = "false";
    defparam pll.CLKOUTD_BYPASS = "false";
    defparam pll.DYN_SDIV_SEL = 2;
    defparam pll.CLKOUTD_SRC = "CLKOUT";
    defparam pll.CLKOUTD3_SRC = "CLKOUT";
    defparam pll.DEVICE = "GW2AR-18C";
endmodule
