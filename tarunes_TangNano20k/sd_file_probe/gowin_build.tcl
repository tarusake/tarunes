# FAT32とiNESファイルの読み出し検証用ビットストリームを生成する。
set script_dir [file dirname [file normalize [info script]]]
set repo_root [file normalize [file join $script_dir ../..]]
cd $script_dir

set_device -name GW2AR-18C GW2AR-LV18QN88C8/I7
add_file [file join $repo_root target sd_spi.sv]
add_file [file join $repo_root target fat32_reader.sv]
add_file [file join $script_dir sd_file_probe_top.sv]
add_file [file join $script_dir ../sd_probe/sd_probe.cst]
add_file [file join $script_dir ../src/tang_nano_20k.sdc]
set_option -top_module sd_file_probe_top
set_option -verilog_std sysv2017
set_option -use_sspi_as_gpio 1
set_option -output_base_name sd_file_probe
set_option -global_freq 27.000
run all
