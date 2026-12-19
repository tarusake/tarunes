`default_nettype none

// FAT32のルートにあるmario3.nesを読み出し、iNESヘッダと完了状態を表示する。
module sd_file_probe_top (
    input  wire       I_clk,
    input  wire       I_rst,
    input  wire       sd_dat0,
    output wire       sd_clk,
    output wire       sd_cmd,
    output wire       sd_dat1,
    output wire       sd_dat2,
    output wire       sd_dat3,
    output wire [5:0] O_led
);
    logic [1:0] rst_n_sync = 2'b00;
    wire rst_n = rst_n_sync[1];

    // S1のリセット解除を27 MHzクロックに同期させる。
    always_ff @(posedge I_clk) begin
        if (I_rst) rst_n_sync <= 0;
        else rst_n_sync <= {rst_n_sync[0], 1'b1};
    end

    assign sd_dat1 = 1'b1;
    assign sd_dat2 = 1'b1;

    wire block_ready, block_req, block_data_valid, block_data_ready, block_done, block_error;
    wire [31:0] block_lba;
    wire [7:0] block_data;
    wire file_found, file_valid, file_done, file_error;
    wire [31:0] file_size;
    wire [7:0] file_data;
    logic initialized, magic_ok;
    logic [2:0] header_count;
    logic [23:0] header_prefix;

    tarunes_sd_spi_reader card (
        .clk(I_clk), .rst(rst_n), .block_req(block_req), .block_lba(block_lba),
        .data_ready(block_data_ready), .sd_miso(sd_dat0), .sd_cs_n(sd_dat3),
        .sd_clk(sd_clk), .sd_mosi(sd_cmd), .ready(block_ready),
        .data_valid(block_data_valid), .data(block_data), .block_done(block_done), .error(block_error)
    );

    tarunes_fat32_reader filesystem (
        .clk(I_clk), .rst(rst_n), .block_ready(block_ready), .block_data_valid(block_data_valid),
        .block_data(block_data), .block_done(block_done), .block_error(block_error),
        .block_req(block_req), .block_lba(block_lba), .block_data_ready(block_data_ready),
        .file_ready(1'b1), .file_found(file_found), .file_size(file_size),
        .file_valid(file_valid), .file_data(file_data), .done(file_done), .error(file_error)
    );

    // 先頭4バイトを確認し、残りのファイルも最後まで読み出す。
    always_ff @(posedge I_clk) begin
        if (!rst_n) begin
            initialized <= 0;
            magic_ok <= 0;
            header_count <= 0;
            header_prefix <= 0;
        end else begin
            if (block_ready) initialized <= 1;
            if (file_valid && header_count < 4) begin
                header_prefix <= {header_prefix[15:0], file_data};
                header_count <= header_count + 1'b1;
                if (header_count == 3) magic_ok <= {header_prefix, file_data} == 32'h4E45531A;
            end
        end
    end

    // LED0: 初期化、LED1: ファイル発見、LED2: iNESヘッダ、LED3: 全バイト読み出し、LED4: エラー。
    assign O_led = ~{1'b0, block_error || file_error, file_done, magic_ok, file_found, initialized};
endmodule
