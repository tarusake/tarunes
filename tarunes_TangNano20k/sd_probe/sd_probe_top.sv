`default_nettype none

// SDカードを初期化し、LBA 0の読み出し結果をLEDで表示する。
module sd_probe_top (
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

    // 基板のS1はactive-high。リセット解除を27 MHzクロックに同期させる。
    always_ff @(posedge I_clk) begin
        if (I_rst) begin
            rst_n_sync <= 0;
        end else begin
            rst_n_sync <= {rst_n_sync[0], 1'b1};
        end
    end

    wire ready, data_valid, block_done, error;
    wire [7:0] data;
    logic requested, completed, signature_ok;
    logic [9:0] byte_count;
    logic [7:0] signature_low, signature_high;

    // SPIモードで未使用のDAT1/2はHighに保つ。
    assign sd_dat1 = 1'b1;
    assign sd_dat2 = 1'b1;

    tarunes_sd_spi_reader reader (
        .clk(I_clk), .rst(rst_n), .block_req(ready && !requested),
        .block_lba(32'd0), .data_ready(1'b1), .sd_miso(sd_dat0),
        .sd_cs_n(sd_dat3), .sd_clk(sd_clk), .sd_mosi(sd_cmd),
        .ready(ready), .data_valid(data_valid), .data(data),
        .block_done(block_done), .error(error)
    );

    // 読み出したバイト数と末尾のMBR/FATブートセクタ署名を記録する。
    always_ff @(posedge I_clk) begin
        if (!rst_n) begin
            requested <= 0;
            completed <= 0;
            signature_ok <= 0;
            byte_count <= 0;
            signature_low <= 0;
            signature_high <= 0;
        end else begin
            if (ready) requested <= 1;
            if (data_valid) begin
                byte_count <= byte_count + 1'b1;
                if (byte_count == 510) signature_low <= data;
                if (byte_count == 511) signature_high <= data;
            end
            if (block_done) begin
                completed <= byte_count == 512;
                signature_ok <= signature_low == 8'h55 && signature_high == 8'hAA;
            end
        end
    end

    // LED0: 初期化完了、LED1: 読み出し完了、LED2: 署名一致、LED3: エラー。
    assign O_led = ~{2'b00, error, signature_ok, completed, requested};
endmodule
