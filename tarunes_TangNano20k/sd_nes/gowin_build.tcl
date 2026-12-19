# SDカードのROMでNESコアを起動するビットストリームを生成する。
set script_dir [file dirname [file normalize [info script]]]
set repo_root [file normalize [file join $script_dir ../..]]
set source_dir [file normalize [file join $script_dir ../src]]
cd $script_dir

set_device -name GW2AR-18C GW2AR-LV18QN88C8/I7
foreach path [lsort [glob [file join $repo_root target *.sv]]] {
    add_file $path
}
add_file [file join $repo_root src sd_rom_boot.sv]
foreach name {gowin_rpll/gowin_pll_27_to_135.v gowin_tmds_output.sv nano20k_shared_clock.sv nano20k_sd_rom.sv tang_nano_20k_sd_top.sv tang_nano_20k_sd.cst tang_nano_20k.sdc} {
    add_file [file join $source_dir $name]
}
set_option -top_module tang_nano_20k_sd_top
set_option -verilog_std sysv2017
set_option -use_sspi_as_gpio 1
set_option -output_base_name tarunes_tangnano20k_sd
set_option -looplimit 2000
set_option -global_freq 100.000
run all
