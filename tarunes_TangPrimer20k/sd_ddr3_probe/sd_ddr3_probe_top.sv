`default_nettype none

// SDカードからDDR3へのROM転送とCRC検証を行う専用回路。
module sd_ddr3_probe_top (
    input wire I_clk, I_rst_n,
    input wire sd_dat0,
    output wire sd_clk, sd_cmd, sd_dat1, sd_dat2, sd_dat3,
    output wire [5:0] O_led,
    inout wire [15:0] DDR3_DQ,
    inout wire [1:0] DDR3_DQS, DDR3_DQS_n,
    output wire [13:0] DDR3_A,
    output wire [2:0] DDR3_BA,
    output wire DDR3_nRAS, DDR3_nCAS, DDR3_nWE, DDR3_nCS,
    output wire DDR3_CK, DDR3_CK_n, DDR3_CKE, DDR3_nRESET, DDR3_ODT,
    output wire [1:0] DDR3_DM
);
    wire ram_clk;
    wire sd_initialized, file_found, ram_ready, loaded, boot_ready, error;
    primer20k_sd_rom rom (
        .clk_in(I_clk), .core_clk(I_clk), .reset_n(I_rst_n), .ram_clk(ram_clk), .ram_rst_n(),
        .sd_dat0(sd_dat0), .sd_clk(sd_clk), .sd_cmd(sd_cmd),
        .sd_dat1(sd_dat1), .sd_dat2(sd_dat2), .sd_dat3(sd_dat3),
        .DDR3_DQ(DDR3_DQ), .DDR3_DQS(DDR3_DQS), .DDR3_DQS_n(DDR3_DQS_n), .DDR3_A(DDR3_A), .DDR3_BA(DDR3_BA),
        .DDR3_nRAS(DDR3_nRAS), .DDR3_nCAS(DDR3_nCAS), .DDR3_nWE(DDR3_nWE),
        .DDR3_nCS(DDR3_nCS), .DDR3_CK(DDR3_CK), .DDR3_CK_n(DDR3_CK_n), .DDR3_CKE(DDR3_CKE),
        .DDR3_nRESET(DDR3_nRESET), .DDR3_ODT(DDR3_ODT), .DDR3_DM(DDR3_DM),
        .rom_req_valid(1'b0), .rom_req_ready(), .rom_req_addr(21'b0),
        .rom_rsp_valid(), .rom_rsp_data(),
        .sd_initialized(sd_initialized), .file_found(file_found), .ram_ready(ram_ready),
        .loaded(loaded), .boot_ready(boot_ready), .error(error)
    );
    assign O_led = ~{error, boot_ready, loaded, ram_ready, file_found, sd_initialized};
endmodule
