# Tang Nano 20K用Gowinプロジェクトを生成し、DVI TX IPとともにビルドする。
set script_dir [file dirname [file normalize [info script]]]
set repo_root [file normalize [file join $script_dir ..]]
set project_name tarunes_tangnano20k
set project_dir [file join $script_dir build]
set project_work_dir [file join $project_dir $project_name]

set rom nestest
if {[info exists ::env(ROM)] && $::env(ROM) ne ""} { set rom $::env(ROM) }

proc require_file {path} {
  if {![file exists $path]} { error "Missing build input: $path" }
}

set prom_hex [file join $repo_root "${rom}_prg.hex"]
set crom_hex [file join $repo_root "${rom}_chr.hex"]
require_file $prom_hex
require_file $crom_hex

# Gowinは$readmemhの相対パスをプロジェクトディレクトリから解決する。
# ROMをプロジェクト内へ置いてから合成し、初期値付きpROMとして推定させる。
file delete -force $project_dir
create_project -name $project_name -dir $project_dir \
  -pn GW2AR-LV18QN88C8/I7 -device_version C
file copy -force $prom_hex [file join $project_work_dir rom_prg.hex]
file copy -force $crom_hex [file join $project_work_dir rom_chr.hex]

set dvi_dir [file join $script_dir src dvi_tx]
set pll_dir [file join $script_dir src gowin_rpll]

foreach path [lsort [glob -nocomplain [file join $repo_root target *.sv]]] { add_file $path }
foreach path [list \
  [file join $dvi_dir dvi_tx.v] \
  [file join $pll_dir gowin_pll_27_to_135.v] \
  [file join $script_dir src tang_nano_20k_top.sv] \
  [file join $script_dir src tang_nano_20k.cst] \
  [file join $script_dir src tang_nano_20k.sdc] \
] {
  require_file $path
  add_file $path
}

set_option -top_module tang_nano_20k_top
set_option -verilog_std sysv2017
set_option -use_sspi_as_gpio 1
set_option -output_base_name tarunes_tangnano20k
set_option -looplimit 2000

puts "Building Tang Nano 20K bitstream with ROM: $rom"
cd $project_work_dir
run all
puts "Bitstream: [file join $project_work_dir impl pnr tarunes_tangnano20k.fs]"
