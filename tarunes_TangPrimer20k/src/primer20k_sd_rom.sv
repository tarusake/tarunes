`default_nettype none

// 27MHzでSDカードからROMを読み込み、DDR3との要求・応答をクロック間で転送する。
module primer20k_sd_rom (
    input wire clk_in, core_clk, reset_n,
    output wire ram_clk, ram_rst_n,
    input wire sd_dat0,
    output wire sd_clk, sd_cmd, sd_dat1, sd_dat2, sd_dat3,
    inout wire [15:0] DDR3_DQ,
    inout wire [1:0] DDR3_DQS, DDR3_DQS_n,
    output wire [13:0] DDR3_A,
    output wire [2:0] DDR3_BA,
    output wire DDR3_nRAS, DDR3_nCAS, DDR3_nWE, DDR3_nCS,
    output wire DDR3_CK, DDR3_CK_n, DDR3_CKE, DDR3_nRESET, DDR3_ODT,
    output wire [1:0] DDR3_DM,
    input wire rom_req_valid,
    output wire rom_req_ready,
    input wire [20:0] rom_req_addr,
    output wire rom_rsp_valid,
    output wire [31:0] rom_rsp_data,
    output wire sd_initialized, file_found, ram_ready, loaded, boot_ready, error
);
    wire fast_clk, pll_lock;
    primer20k_ddr3_clock pll (
        .clkin(clk_in), .clkout(fast_clk), .lock(pll_lock), .reset(!reset_n)
    );
    wire system_reset_n = reset_n && pll_lock;
    logic [1:0] reset_sync = 0;
    assign ram_rst_n = reset_sync[1];

    // DDR3ロジックのリセット解除をユーザークロックに同期する。
    always_ff @(posedge ram_clk or negedge system_reset_n) begin
        if (!system_reset_n) reset_sync <= 0;
        else reset_sync <= {reset_sync[0], 1'b1};
    end

    logic [1:0] boot_reset_sync = 0;
    logic [1:0] ram_ready_sync = 0;
    wire boot_rst_n = boot_reset_sync[1];
    wire ddr_ready;

    // SDローダーのリセット解除とDDR3初期化完了を27MHzへ同期する。
    always_ff @(posedge core_clk or negedge system_reset_n) begin
        if (!system_reset_n) begin
            boot_reset_sync <= 0;
            ram_ready_sync <= 0;
        end else begin
            boot_reset_sync <= {boot_reset_sync[0], 1'b1};
            ram_ready_sync <= {ram_ready_sync[0], ddr_ready};
        end
    end
    assign ram_ready = ram_ready_sync[1];

    wire boot_req_valid, boot_req_ready, boot_req_write, boot_rsp_valid;
    wire [20:0] boot_req_addr;
    wire [31:0] boot_req_wdata, boot_rsp_data;
    wire [3:0] boot_req_wmask;
    wire req_valid, req_ready, req_write, rsp_valid;
    wire [20:0] req_addr;
    wire [31:0] req_wdata, rsp_data;
    wire [3:0] req_wmask;
    sd_rom_boot boot (
        .clk(core_clk), .rst_n(boot_rst_n), .sd_dat0(sd_dat0), .sd_clk(sd_clk),
        .sd_cmd(sd_cmd), .sd_dat1(sd_dat1), .sd_dat2(sd_dat2), .sd_dat3(sd_dat3),
        .mem_req_valid(boot_req_valid), .mem_req_ready(boot_req_ready), .mem_req_write(boot_req_write),
        .mem_req_addr(boot_req_addr), .mem_req_wdata(boot_req_wdata), .mem_req_wmask(boot_req_wmask),
        .mem_rsp_valid(boot_rsp_valid), .mem_rsp_data(boot_rsp_data), .ram_ready(ram_ready),
        .rom_req_valid(rom_req_valid), .rom_req_ready(rom_req_ready), .rom_req_addr(rom_req_addr),
        .rom_rsp_valid(rom_rsp_valid), .rom_rsp_data(rom_rsp_data),
        .sd_initialized(sd_initialized), .file_found(file_found), .loaded(loaded),
        .boot_ready(boot_ready), .error(error)
    );

    // ROMの転送書き込みと起動後の読み出しを、同じ要求・応答CDCで扱う。
    tarunes_rom_read_cdc bridge (
        .core_clk(core_clk), .core_rst(boot_rst_n),
        .core_req_valid(boot_req_valid), .core_req_ready(boot_req_ready),
        .core_req_addr(boot_req_addr), .core_req_write(boot_req_write),
        .core_req_wdata(boot_req_wdata), .core_req_wmask(boot_req_wmask),
        .core_rsp_valid(boot_rsp_valid), .core_rsp_data(boot_rsp_data),
        .ram_clk(ram_clk), .ram_rst(ram_rst_n),
        .ram_req_valid(req_valid), .ram_req_ready(req_ready), .ram_req_addr(req_addr),
        .ram_req_write(req_write), .ram_req_wdata(req_wdata), .ram_req_wmask(req_wmask),
        .ram_rsp_valid(rsp_valid), .ram_rsp_data(rsp_data)
    );

    wire init_calib_complete;
    wire cmd_ready, cmd_en, wr_data_rdy, wr_data_en, rd_data_valid;
    wire [2:0] cmd;
    wire [27:0] addr;
    wire [127:0] wr_data, rd_data;
    wire [15:0] wr_data_mask;

    assign ddr_ready = init_calib_complete;
    tarunes_ddr3_burst_adapter adapter (
        .clk(ram_clk), .rst(ram_rst_n), .initialized(ddr_ready),
        .req_valid(req_valid), .req_ready(req_ready), .req_write(req_write),
        .req_addr(req_addr), .req_wdata(req_wdata), .req_wmask(req_wmask),
        .rsp_valid(rsp_valid), .rsp_rdata(rsp_data),
        .cmd_ready(cmd_ready), .cmd_en(cmd_en), .cmd(cmd), .addr(addr),
        .wr_data_rdy(wr_data_rdy), .wr_data_en(wr_data_en),
        .wr_data(wr_data), .wr_data_mask(wr_data_mask),
        .rd_data_valid(rd_data_valid), .rd_data(rd_data)
    );

    // 公式DDR3テストと同じ1:4クロック比、BL8のIPを使用する。
    // 1回のコマンドで128bitを転送し、リフレッシュとキャリブレーションはIPが管理する。
    assign DDR3_nCS = 1'b0;
    DDR3_Memory_Interface_Top phy (
        .clk(clk_in), .memory_clk(fast_clk), .pll_lock(pll_lock), .rst_n(reset_n),
        .app_burst_number(6'd0), .cmd_ready(cmd_ready), .cmd(cmd), .cmd_en(cmd_en), .addr(addr),
        .wr_data_rdy(wr_data_rdy), .wr_data(wr_data), .wr_data_en(wr_data_en),
        .wr_data_end(wr_data_en), .wr_data_mask(wr_data_mask),
        .rd_data(rd_data), .rd_data_valid(rd_data_valid), .rd_data_end(),
        .sr_req(1'b0), .ref_req(1'b0), .sr_ack(), .ref_ack(),
        .init_calib_complete(init_calib_complete), .clk_out(ram_clk), .burst(1'b1), .ddr_rst(),
        .O_ddr_addr(DDR3_A), .O_ddr_ba(DDR3_BA), .O_ddr_cs_n(),
        .O_ddr_ras_n(DDR3_nRAS), .O_ddr_cas_n(DDR3_nCAS), .O_ddr_we_n(DDR3_nWE),
        .O_ddr_clk(DDR3_CK), .O_ddr_clk_n(DDR3_CK_n), .O_ddr_cke(DDR3_CKE),
        .O_ddr_odt(DDR3_ODT), .O_ddr_reset_n(DDR3_nRESET), .O_ddr_dqm(DDR3_DM),
        .IO_ddr_dq(DDR3_DQ), .IO_ddr_dqs(DDR3_DQS), .IO_ddr_dqs_n(DDR3_DQS_n)
    );
endmodule
