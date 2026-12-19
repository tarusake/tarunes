# SDカードからDDR3へのROM転送を検証する。
set script_dir [file dirname [file normalize [info script]]]
set repo_root [file normalize [file join $script_dir ../..]]
set source_dir [file normalize [file join $script_dir ../src]]
cd $script_dir

set_device -name GW2A-18C GW2A-LV18PG256C8/I7
foreach name {sd_spi fat32_reader rom_sdram_loader ddr3_burst_adapter rom_read_cdc} {
    add_file [file join $repo_root target ${name}.sv]
}
add_file [file join $repo_root src sd_rom_boot.sv]
source [file join $source_dir ddr3 fetch_ip.tcl]
add_file [primer20k_ddr3_ip $source_dir]
foreach name {ddr3/primer20k_ddr3_clock.sv primer20k_sd_rom.sv} {
    add_file [file join $source_dir $name]
}
add_file [file join $script_dir sd_ddr3_probe_top.sv]
file mkdir .build
set cst [open .build/probe.cst w]
foreach path [list [file join $script_dir probe.cst] [file join $source_dir primer20k_sd.cst] [file join $source_dir ddr3/primer20k_ddr3.cst]] {
    set input [open $path r]
    puts $cst [read $input]
    close $input
}
puts $cst {INS_LOC "rom/pll/rpll_inst" PLL_L[0];}
close $cst
add_file [file normalize .build/probe.cst]
add_file [file join $script_dir probe.sdc]
set_option -top_module sd_ddr3_probe_top
set_option -verilog_std sysv2017
set_option -use_sspi_as_gpio 1
set_option -use_done_as_gpio 1
set_option -use_ready_as_gpio 1
set_option -output_base_name sd_ddr3_probe
set_option -global_freq 100.000
run all
