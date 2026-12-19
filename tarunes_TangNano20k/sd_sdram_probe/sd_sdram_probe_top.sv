`default_nettype none

// SDカードからROMファイルをSDRAMへ転送し、読み戻し結果を照合する。
module sd_sdram_probe_top (
    input  wire        I_clk,
    input  wire        I_rst,
    input  wire        sd_dat0,
    output wire        sd_clk,
    output wire        sd_cmd,
    output wire        sd_dat1,
    output wire        sd_dat2,
    output wire        sd_dat3,
    output wire [5:0]  O_led,
    // Gowinの内蔵SDRAMに接続する専用ポート名を使用する。
    output wire        O_sdram_clk,
    output wire        O_sdram_cke,
    output wire        O_sdram_cs_n,
    output wire        O_sdram_ras_n,
    output wire        O_sdram_cas_n,
    output wire        O_sdram_wen_n,
    output wire [10:0] O_sdram_addr,
    output wire [1:0]  O_sdram_ba,
    output wire [3:0]  O_sdram_dqm,
    inout  wire [31:0] IO_sdram_dq
);
    wire clk, pll_lock;
    nano20k_shared_clock clocks (
        .clk_in(I_clk), .clk27(clk), .clk135(), .clk_sdram(O_sdram_clk), .lock(pll_lock)
    );
    logic [1:0] rst_n_sync = 2'b00;
    wire rst_n = rst_n_sync[1];

    // PLLのロック後にリセットを同期解除する。
    always_ff @(posedge clk) begin
        if (I_rst || !pll_lock) rst_n_sync <= 0;
        else rst_n_sync <= {rst_n_sync[0], 1'b1};
    end

    assign sd_dat1 = 1'b1;
    assign sd_dat2 = 1'b1;
    assign O_sdram_cke = 1'b1;
    assign O_sdram_cs_n = 1'b0;

    wire block_ready, block_req, block_data_valid, block_data_ready, block_done, block_error;
    wire [31:0] block_lba;
    wire [7:0] block_data;
    wire file_found, file_valid, file_done, file_error, file_ready;
    wire [31:0] file_size;
    wire [7:0] file_data;
    wire ram_ready, req_ready, req_valid, req_write, rsp_valid;
    wire [20:0] req_addr;
    wire [31:0] req_wdata, rsp_rdata, dq_out;
    wire [3:0] req_wmask;
    wire dq_oe, loaded, verified, load_error;
    logic sd_initialized;

    assign IO_sdram_dq = dq_oe ? dq_out : 32'bz;

    tarunes_sd_spi_reader card (
        .clk(clk), .rst(rst_n), .block_req(block_req), .block_lba(block_lba),
        .data_ready(block_data_ready), .sd_miso(sd_dat0), .sd_cs_n(sd_dat3),
        .sd_clk(sd_clk), .sd_mosi(sd_cmd), .ready(block_ready),
        .data_valid(block_data_valid), .data(block_data), .block_done(block_done), .error(block_error)
    );

    tarunes_fat32_reader filesystem (
        .clk(clk), .rst(rst_n), .block_ready(block_ready), .block_data_valid(block_data_valid),
        .block_data(block_data), .block_done(block_done), .block_error(block_error),
        .block_req(block_req), .block_lba(block_lba), .block_data_ready(block_data_ready),
        .file_ready(file_ready), .file_found(file_found), .file_size(file_size),
        .file_valid(file_valid), .file_data(file_data), .done(file_done), .error(file_error)
    );

    tarunes_rom_sdram_loader loader (
        .clk(clk), .rst(rst_n), .file_found(file_found), .file_size(file_size),
        .file_valid(file_valid), .file_data(file_data), .file_done(file_done), .file_error(file_error),
        .file_ready(file_ready), .initialized(ram_ready), .req_ready(req_ready),
        .req_valid(req_valid), .req_write(req_write), .req_addr(req_addr),
        .req_wdata(req_wdata), .req_wmask(req_wmask), .rsp_valid(rsp_valid), .rsp_rdata(rsp_rdata),
        .loaded(loaded), .verified(verified), .error(load_error)
    );

    tarunes_sdram_controller ram (
        .clk(clk), .rst(rst_n), .req_valid(req_valid), .req_ready(req_ready), .req_write(req_write),
        .req_addr(req_addr), .req_wdata(req_wdata), .req_wmask(req_wmask),
        .rsp_valid(rsp_valid), .rsp_rdata(rsp_rdata), .initialized(ram_ready),
        .sd_cmd({O_sdram_ras_n, O_sdram_cas_n, O_sdram_wen_n}),
        .sd_addr(O_sdram_addr), .sd_bank(O_sdram_ba), .sd_dqm(O_sdram_dqm),
        .sd_data_i(IO_sdram_dq), .sd_data_o(dq_out), .sd_data_oe(dq_oe)
    );

    // SDカードの初期化完了をラッチする。
    always_ff @(posedge clk) begin
        if (!rst_n) sd_initialized <= 0;
        else if (block_ready) sd_initialized <= 1;
    end

    // LED0: SD初期化、LED1: ファイル発見、LED2: SDRAM初期化、LED3: 転送、LED4: CRC一致、LED5: エラー。
    assign O_led = ~{block_error || file_error || load_error, verified, loaded, ram_ready, file_found, sd_initialized};
endmodule
