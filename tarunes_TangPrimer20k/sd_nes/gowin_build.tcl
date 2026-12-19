# SDカードからDDR3にROMをロードしてNESを起動する。
set script_dir [file dirname [file normalize [info script]]]
set repo_root [file normalize [file join $script_dir ../..]]
set source_dir [file normalize [file join $script_dir ../src]]
cd $script_dir

set_device -name GW2A-18C GW2A-LV18PG256C8/I7
foreach path [lsort [glob [file join $repo_root target *.sv]]] {
    add_file $path
}
add_file [file join $repo_root src sd_rom_boot.sv]
source [file join $source_dir ddr3 fetch_ip.tcl]
add_file [primer20k_ddr3_ip $source_dir]
foreach name {gowin_rpll/gowin_pll_27_to_135.v gowin_tmds_output.sv ddr3/primer20k_ddr3_clock.sv primer20k_sd_rom.sv tang_primer_20k_sd_top.sv} {
    add_file [file join $source_dir $name]
}
# 共通の基板ピンとDDR3・SDのピン制約を1つのファイルにまとめる。
file mkdir .build
set cst [open .build/primer20k_sd.cst w]
foreach name {tang_primer_20k.cst primer20k_sd.cst ddr3/primer20k_ddr3.cst} {
    set input [open [file join $source_dir $name] r]
    puts $cst [read $input]
    close $input
}
puts $cst {INS_LOC "rom/pll/rpll_inst" PLL_L[0];}
close $cst
add_file [file normalize .build/primer20k_sd.cst]
add_file [file join $script_dir nes.sdc]
set_option -top_module tang_primer_20k_sd_top
set_option -verilog_std sysv2017
set_option -use_sspi_as_gpio 1
set_option -use_done_as_gpio 1
set_option -use_ready_as_gpio 1
set_option -output_base_name tarunes_tangprimer20k_sd
set_option -looplimit 2000
set_option -global_freq 100.000
run all
