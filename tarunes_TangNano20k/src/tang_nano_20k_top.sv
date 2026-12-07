`default_nettype none

module tang_nano_20k_top #(
  parameter string PROM_PATH = "rom_prg.hex",
  parameter string CROM_PATH = "rom_chr.hex"
) (
  input  wire       I_clk,
  input  wire       I_rst,
  input  wire       I_key,
  output wire       O_tmds_clk_p,
  output wire       O_tmds_clk_n,
  output wire [2:0] O_tmds_data_p,
  output wire [2:0] O_tmds_data_n,
  output wire [5:0] O_led
);
  wire clk27;
  wire clk135;
  wire pll_lock;

  gowin_pll_27_to_135 hdmi_pll (
    .clkin(I_clk),
    .clkout(clk135),
    .lock(pll_lock)
  );

  // DVI_TXのPCLKをシリアルクロックと同じPLL出力から5分周し、位相を揃える。
  CLKDIV pixel_clock_divider (
    .RESETN(pll_lock && !I_rst),
    .HCLKIN(clk135),
    .CLKOUT(clk27),
    .CALIB(1'b1)
  );
  defparam pixel_clock_divider.DIV_MODE = "5";
  defparam pixel_clock_divider.GSREN = "false";

  wire rst_n_async = !I_rst && pll_lock;
  logic [1:0] rst_n_sync = 2'b00;

  always_ff @(posedge clk27 or negedge rst_n_async) begin
    if (!rst_n_async) begin
      rst_n_sync <= 2'b00;
    end else begin
      rst_n_sync <= {rst_n_sync[0], 1'b1};
    end
  end

  wire rst_n = rst_n_sync[1];
  wire [7:0] controller1_btns = {4'b0000, I_key, 3'b000};
  wire [7:0] core_hdmi_r;
  wire [7:0] core_hdmi_g;
  wire [7:0] core_hdmi_b;
  wire hdmi_hsync;
  wire hdmi_vsync;
  wire hdmi_de;
  wire [9:0] hdmi_video_x;
  wire [9:0] hdmi_video_y;
  wire [8:0] core_scanline;
  wire [8:0] core_cycle;
  wire [5:0] core_pixel_index;

  tarunes_top #(
    .PROM_PATH(PROM_PATH),
    .CROM_PATH(CROM_PATH)
  ) core (
    .clk(clk27),
    .rst(rst_n),
    .scanline(core_scanline),
    .cycle(core_cycle),
    .pixel_r(),
    .pixel_g(),
    .pixel_b(),
    .pixel_index(core_pixel_index),
    .hdmi_r(core_hdmi_r),
    .hdmi_g(core_hdmi_g),
    .hdmi_b(core_hdmi_b),
    .hdmi_hsync(hdmi_hsync),
    .hdmi_vsync(hdmi_vsync),
    .hdmi_de(hdmi_de),
    .hdmi_video_x(hdmi_video_x),
    .hdmi_video_y(hdmi_video_y),
    .controller1_btns(controller1_btns)
  );

  DVI_TX_Top hdmi_out (
    .I_rst_n(rst_n),
    .I_serial_clk(clk135),
    .I_rgb_clk(clk27),
    .I_rgb_vs(hdmi_vsync),
    .I_rgb_hs(hdmi_hsync),
    .I_rgb_de(hdmi_de),
    .I_rgb_r(core_hdmi_r),
    .I_rgb_g(core_hdmi_g),
    .I_rgb_b(core_hdmi_b),
    .O_tmds_clk_p(O_tmds_clk_p),
    .O_tmds_clk_n(O_tmds_clk_n),
    .O_tmds_data_p(O_tmds_data_p),
    .O_tmds_data_n(O_tmds_data_n)
  );

  logic [7:0] ppu_frame_count;
  logic seen_palette_color;

  always_ff @(posedge clk27) begin
    if (!rst_n) begin
      ppu_frame_count <= 8'd0;
      seen_palette_color <= 1'b0;
    end else begin
      if (core_scanline == 9'd261 && core_cycle == 9'd340) begin
        ppu_frame_count <= ppu_frame_count + 1'b1;
      end
      if (core_scanline < 9'd240 && core_cycle < 9'd256 && core_pixel_index != 6'd0) begin
        seen_palette_color <= 1'b1;
      end
    end
  end

  // Tang Nano 20KのLEDはactive-low。
  assign O_led[0] = ~pll_lock;
  assign O_led[1] = ~rst_n;
  assign O_led[2] = ~seen_palette_color;
  assign O_led[3] = ~ppu_frame_count[7];
  assign O_led[4] = ~I_key;
  assign O_led[5] = ~I_rst;
endmodule

`default_nettype wire
