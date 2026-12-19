`default_nettype none

// HDMI、NESコア、SDRAMコントローラへ共通の27 MHzを供給する。
module nano20k_shared_clock (
    input wire clk_in,
    output wire clk27,
    output wire clk135,
    output wire clk_sdram,
    output wire lock
);
    gowin_pll_27_to_135 pll (.clkin(clk_in), .clkout(clk135), .lock(lock));
    CLKDIV divider (.RESETN(lock), .HCLKIN(clk135), .CLKOUT(clk27), .CALIB(1'b1));
    defparam divider.DIV_MODE = "5";
    defparam divider.GSREN = "false";

    // SDRAM本体だけ半周期ずらし、コマンドとデータの設定時間を確保する。
    assign clk_sdram = ~clk27;
endmodule
