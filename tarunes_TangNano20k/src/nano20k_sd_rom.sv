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
    wire req_valid, req_write, req_ready, rsp_valid;
    wire [20:0] req_addr;
    wire [31:0] req_wdata, rsp_data, dq_out;
    wire [3:0] req_wmask;
    wire dq_oe;
    assign sdram_dq = dq_oe ? dq_out : 32'bz;

    sd_rom_boot boot (
        .clk(clk), .rst_n(rst_n), .sd_dat0(sd_dat0), .sd_clk(sd_clk),
        .sd_cmd(sd_cmd), .sd_dat1(sd_dat1), .sd_dat2(sd_dat2), .sd_dat3(sd_dat3),
        .mem_req_valid(req_valid), .mem_req_ready(req_ready), .mem_req_write(req_write),
        .mem_req_addr(req_addr), .mem_req_wdata(req_wdata), .mem_req_wmask(req_wmask),
        .mem_rsp_valid(rsp_valid), .mem_rsp_data(rsp_data), .ram_ready(ram_ready),
        .rom_req_valid(rom_req_valid), .rom_req_ready(rom_req_ready), .rom_req_addr(rom_req_addr),
        .rom_rsp_valid(rom_rsp_valid), .rom_rsp_data(rom_rsp_data),
        .sd_initialized(sd_initialized), .file_found(file_found), .loaded(loaded),
        .boot_ready(boot_ready), .error(error)
    );

    tarunes_sdram_controller ram (
        .clk(clk), .rst(rst_n), .req_valid(req_valid), .req_ready(req_ready),
        .req_write(req_write), .req_addr(req_addr), .req_wdata(req_wdata), .req_wmask(req_wmask),
        .rsp_valid(rsp_valid), .rsp_rdata(rsp_data), .initialized(ram_ready),
        .sd_cmd({sdram_ras_n, sdram_cas_n, sdram_wen_n}),
        .sd_addr(sdram_addr), .sd_bank(sdram_ba), .sd_dqm(sdram_dqm),
        .sd_data_i(sdram_dq), .sd_data_o(dq_out), .sd_data_oe(dq_oe)
    );
endmodule
