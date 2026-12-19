`default_nettype none

// SDカードで初期化したSDRAMを、起動後はNESコアのROMとして提供する。
module nano20k_sd_rom (
    input wire clk, rst_n,
    input wire sd_dat0,
    output wire sd_clk, sd_cmd, sd_dat1, sd_dat2, sd_dat3,
    output wire sdram_ras_n, sdram_cas_n, sdram_wen_n,
    output wire [10:0] sdram_addr,
    output wire [1:0] sdram_ba,
    output wire [3:0] sdram_dqm,
    inout wire [31:0] sdram_dq,
    input wire rom_req_valid,
    output wire rom_req_ready,
    input wire [20:0] rom_req_addr,
    output wire rom_rsp_valid,
    output wire [31:0] rom_rsp_data,
    output logic sd_initialized,
    output wire file_found, ram_ready, loaded, boot_ready, error
);
    assign sd_dat1 = 1'b1;
    assign sd_dat2 = 1'b1;

    wire block_ready, block_req, block_data_valid, block_data_ready, block_done, block_error;
    wire [31:0] block_lba;
    wire [7:0] block_data;
    wire file_valid, file_done, file_error, file_ready;
    wire [31:0] file_size;
    wire [7:0] file_data;
    wire load_req_valid, load_req_write, req_ready, rsp_valid, verified, load_error;
    wire [20:0] load_req_addr;
    wire [31:0] load_req_wdata, rsp_rdata, dq_out;
    wire [3:0] load_req_wmask;
    wire dq_oe;
    logic [4:0] header_count;
    logic header_bad;
    wire invalid_file = header_bad || (file_found && file_size != 32'd393232);

    assign boot_ready = verified && !invalid_file && header_count == 16;
    assign error = block_error || file_error || load_error || invalid_file;
    assign rom_req_ready = boot_ready && req_ready;
    assign rom_rsp_valid = boot_ready && rsp_valid;
    assign rom_rsp_data = rsp_rdata;
    assign sdram_dq = dq_oe ? dq_out : 32'bz;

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
        .file_valid(file_valid), .file_data(file_data), .file_done(file_done), .file_error(file_error || invalid_file),
        .file_ready(file_ready), .initialized(ram_ready), .req_ready(!boot_ready && req_ready),
        .req_valid(load_req_valid), .req_write(load_req_write), .req_addr(load_req_addr),
        .req_wdata(load_req_wdata), .req_wmask(load_req_wmask), .rsp_valid(!boot_ready && rsp_valid), .rsp_rdata(rsp_rdata),
        .loaded(loaded), .verified(verified), .error(load_error)
    );

    // CRC検証後はSDRAMポートをローダーからコアの読出し要求へ切り替える。
    tarunes_sdram_controller ram (
        .clk(clk), .rst(rst_n), .req_valid(boot_ready ? rom_req_valid : load_req_valid),
        .req_ready(req_ready), .req_write(!boot_ready && load_req_write),
        .req_addr(boot_ready ? rom_req_addr : load_req_addr), .req_wdata(load_req_wdata), .req_wmask(load_req_wmask),
        .rsp_valid(rsp_valid), .rsp_rdata(rsp_rdata), .initialized(ram_ready),
        .sd_cmd({sdram_ras_n, sdram_cas_n, sdram_wen_n}),
        .sd_addr(sdram_addr), .sd_bank(sdram_ba), .sd_dqm(sdram_dqm),
        .sd_data_i(sdram_dq), .sd_data_o(dq_out), .sd_data_oe(dq_oe)
    );

    // 対応するiNES 1.0、Mapper 4、PRG 256 KiB、CHR 128 KiB、trainerなしを検証する。
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            sd_initialized <= 0;
            header_count <= 0;
            header_bad <= 0;
        end else begin
            if (block_ready) sd_initialized <= 1;
            if (file_valid && file_ready && header_count < 16) begin
                header_count <= header_count + 1'b1;
                case (header_count)
                    0: if (file_data != 8'h4E) header_bad <= 1;
                    1: if (file_data != 8'h45) header_bad <= 1;
                    2: if (file_data != 8'h53) header_bad <= 1;
                    3: if (file_data != 8'h1A) header_bad <= 1;
                    4, 5: if (file_data != 8'h10) header_bad <= 1;
                    6: if (file_data[7:4] != 4 || file_data[3:2] != 0) header_bad <= 1;
                    7: if (file_data[7:2] != 0) header_bad <= 1;
                    default: ;
                endcase
            end
        end
    end
endmodule
