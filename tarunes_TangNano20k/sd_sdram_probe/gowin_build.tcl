# SDカードからSDRAMへのROM転送を検証するビットストリームを生成する。
set script_dir [file dirname [file normalize [info script]]]
set repo_root [file normalize [file join $script_dir ../..]]
cd $script_dir

set_device -name GW2AR-18C GW2AR-LV18QN88C8/I7
foreach name {sd_spi fat32_reader rom_sdram_loader sdram_controller} {
    add_file [file join $repo_root target ${name}.sv]
}
add_file [file join $script_dir ../src/gowin_rpll/gowin_pll_27_to_135.v]
add_file [file join $script_dir ../src/nano20k_shared_clock.sv]
add_file [file join $script_dir sd_sdram_probe_top.sv]
add_file [file join $script_dir ../sd_probe/sd_probe.cst]
add_file [file join $script_dir ../src/tang_nano_20k.sdc]
set_option -top_module sd_sdram_probe_top
set_option -verilog_std sysv2017
set_option -use_sspi_as_gpio 1
set_option -output_base_name sd_sdram_probe
set_option -global_freq 27.000
run all
