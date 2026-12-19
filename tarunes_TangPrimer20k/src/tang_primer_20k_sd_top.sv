`default_nettype none

module tang_primer_20k_sd_top (
    input wire I_clk, I_rst_n,
    input wire [3:0] I_key_n,
    input wire sfc_data,
    output wire sfc_latch, sfc_clk,
    input wire sd_dat0,
    output wire sd_clk, sd_cmd, sd_dat1, sd_dat2, sd_dat3,
    output wire O_tmds_clk_p, O_tmds_clk_n,
    output wire [2:0] O_tmds_data_p, O_tmds_data_n,
    output wire O_i2s_bclk, O_i2s_lrck, O_i2s_din, O_pa_en,
    output wire [5:0] O_led,
    inout wire [15:0] DDR3_DQ,
    inout wire [1:0] DDR3_DQS, DDR3_DQS_n,
    output wire [13:0] DDR3_A,
    output wire [2:0] DDR3_BA,
    output wire DDR3_nRAS, DDR3_nCAS, DDR3_nWE, DDR3_nCS,
    output wire DDR3_CK, DDR3_CK_n, DDR3_CKE, DDR3_nRESET, DDR3_ODT,
    output wire [1:0] DDR3_DM
);
    wire clk27, clk135, video_lock;
    gowin_pll_27_to_135 hdmi_pll (.clkin(I_clk), .clkout(clk135), .lock(video_lock));
    CLKDIV pixel_clock_divider (
        .RESETN(video_lock), .HCLKIN(clk135), .CLKOUT(clk27), .CALIB(1'b1)
    );
    defparam pixel_clock_divider.DIV_MODE = "5";
    defparam pixel_clock_divider.GSREN = "false";

    wire system_reset_n = I_rst_n && video_lock;
    wire ram_clk, ram_rst_n;
    wire boot_ready, sd_initialized, file_found, ram_ready, loaded, boot_error;
    wire core_system_reset_n = system_reset_n && ram_rst_n;
    logic [1:0] core_reset_sync = 0;
    wire core_rst_n = core_reset_sync[1];

    // DDR3側のROM検証完了を同期してからNESコアを起動する。
    always_ff @(posedge clk27 or negedge core_system_reset_n) begin
        if (!core_system_reset_n) core_reset_sync <= 0;
        else core_reset_sync <= {core_reset_sync[0], boot_ready};
    end

    wire core_req_valid, core_req_ready, core_rsp_valid;
    wire [20:0] core_req_addr;
    wire [31:0] core_rsp_data;
    primer20k_sd_rom rom (
        .clk_in(I_clk), .core_clk(clk27), .reset_n(system_reset_n), .ram_clk(ram_clk), .ram_rst_n(ram_rst_n),
        .sd_dat0(sd_dat0), .sd_clk(sd_clk), .sd_cmd(sd_cmd),
        .sd_dat1(sd_dat1), .sd_dat2(sd_dat2), .sd_dat3(sd_dat3),
        .DDR3_DQ(DDR3_DQ), .DDR3_DQS(DDR3_DQS), .DDR3_DQS_n(DDR3_DQS_n), .DDR3_A(DDR3_A), .DDR3_BA(DDR3_BA),
        .DDR3_nRAS(DDR3_nRAS), .DDR3_nCAS(DDR3_nCAS), .DDR3_nWE(DDR3_nWE),
        .DDR3_nCS(DDR3_nCS), .DDR3_CK(DDR3_CK), .DDR3_CK_n(DDR3_CK_n), .DDR3_CKE(DDR3_CKE),
        .DDR3_nRESET(DDR3_nRESET), .DDR3_ODT(DDR3_ODT), .DDR3_DM(DDR3_DM),
        .rom_req_valid(core_req_valid && core_rst_n), .rom_req_ready(core_req_ready), .rom_req_addr(core_req_addr),
        .rom_rsp_valid(core_rsp_valid), .rom_rsp_data(core_rsp_data),
        .sd_initialized(sd_initialized), .file_found(file_found), .ram_ready(ram_ready),
        .loaded(loaded), .boot_ready(boot_ready), .error(boot_error)
    );

    logic [1:0] key_sync;
    logic sfc_clk_d;
    logic [3:0] sfc_index;
    wire sfc_data_combined = sfc_data && !(sfc_index == 3 && key_sync[1]);

    // DockのT3のキーをStartに割り当て、外部SFCコントローラの入力と合成する。
    always_ff @(posedge clk27) begin
        if (!core_rst_n) begin
            key_sync <= 0;
            sfc_clk_d <= 1;
            sfc_index <= 0;
        end else begin
            key_sync <= {key_sync[0], !I_key_n[0]};
            sfc_clk_d <= sfc_clk;
            if (sfc_latch) sfc_index <= 0;
            else if (sfc_clk_d && !sfc_clk && sfc_index != 15) sfc_index <= sfc_index + 1'b1;
        end
    end

    wire [7:0] hdmi_r, hdmi_g, hdmi_b;
    wire hdmi_hsync, hdmi_vsync, hdmi_de;
    wire [9:0] hdmi_video_y;
    logic hdmi_de_d;
    wire hdmi_frame_start = hdmi_de && !hdmi_de_d && hdmi_video_y == 0;

    // HDMIフレーム先頭でコアへ同期パルスを渡す。
    always_ff @(posedge clk27) begin
        if (!core_rst_n) hdmi_de_d <= 0;
        else hdmi_de_d <= hdmi_de;
    end

    // CPUの内部ステート数が6502のバスサイクル数より多いため、2 PPUドットで1回進める。
    tarunes_top #(.ENABLE_APU(1'b1), .MAPPER_MMC3(1'b1), .USE_EXTERNAL_ROM(1'b1), .NTSC_TIMING(1'b1), .CPU_STEP_DOTS(2)) core (
        .clk(clk27), .rst(core_rst_n), .frame_sync(hdmi_frame_start),
        .rom_req_valid(core_req_valid), .rom_req_ready(core_req_ready), .rom_req_addr(core_req_addr),
        .rom_rsp_valid(core_rsp_valid), .rom_rsp_data(core_rsp_data),
        .sfc_data(sfc_data_combined), .sfc_latch(sfc_latch), .sfc_clk(sfc_clk),
        .scanline(), .cycle(), .pixel_index(), .hdmi_r(hdmi_r), .hdmi_g(hdmi_g), .hdmi_b(hdmi_b),
        .hdmi_hsync(hdmi_hsync), .hdmi_vsync(hdmi_vsync), .hdmi_de(hdmi_de),
        .hdmi_video_x(), .hdmi_video_y(hdmi_video_y), .audio_sample(),
        .i2s_bclk(O_i2s_bclk), .i2s_lrck(O_i2s_lrck), .i2s_dout(O_i2s_din),
        .debug_cpu_pc(), .logic_analizer(),
        .cart_cpu_addr(), .cart_cpu_data_i(8'h00), .cart_cpu_data_o(), .cart_cpu_data_oe(),
        .cart_cpu_rnw(), .cart_cpu_romsel_n(), .cart_cpu_m2(),
        .cart_ppu_addr(), .cart_ppu_data_i(8'h00), .cart_ppu_data_o(), .cart_ppu_data_oe(),
        .cart_ppu_rd_n(), .cart_ppu_wr_n(), .debug_palette0(), .debug_palette1(),
        .debug_palette2(), .debug_palette3(), .debug_bg_palette_addr(), .debug_bg_palette_data(),
        .debug_palette_write(), .debug_palette_write_addr(), .debug_palette_write_data()
    );

    gowin_tmds_output hdmi_out (
        .reset_n(core_rst_n), .serial_clk(clk135), .pixel_clk(clk27),
        .vsync(hdmi_vsync), .hsync(hdmi_hsync), .data_enable(hdmi_de),
        .red(hdmi_r), .green(hdmi_g), .blue(hdmi_b),
        .tmds_clk_p(O_tmds_clk_p), .tmds_clk_n(O_tmds_clk_n),
        .tmds_data_p(O_tmds_data_p), .tmds_data_n(O_tmds_data_n)
    );
    assign O_pa_en = core_rst_n;
    assign O_led = ~{boot_error, boot_ready, loaded, ram_ready, file_found, sd_initialized};
endmodule
