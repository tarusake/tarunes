# Tang Nano 20K用Gowinプロジェクトを生成し、DVI TX IPとともにビルドする。
# スクリプトの位置を基準に、リポジトリと出力先のパスを作る。
set script_dir [file dirname [file normalize [info script]]]
set repo_root [file normalize [file join $script_dir ..]]
set project_name tarunes_tangnano20k
set project_dir [file join $script_dir build]
set project_work_dir [file join $project_dir $project_name]

# Makefileから渡されたROM名を使う。指定がなければnestestにする。
set rom nestest
if {[info exists ::env(ROM)] && $::env(ROM) ne ""} {
  set rom $::env(ROM)
}

# 入力不足を合成開始前に見つける。
proc require_file {path} {
  if {![file exists $path]} {
    error "Missing build input: $path"
  }
}

set prom_hex [file join $repo_root "${rom}_prg.hex"]
set crom_hex [file join $repo_root "${rom}_chr.hex"]
require_file $prom_hex
require_file $crom_hex

# 前回の生成物を消し、Tang Nano 20K用projectを作り直す。
# Gowinは$readmemhの相対パスをプロジェクトディレクトリから解決する。
# ROMをプロジェクト内へ置いてから合成し、初期値付きpROMとして推定させる。
file delete -force $project_dir
create_project -name $project_name -dir $project_dir \
  -pn GW2AR-LV18QN88C8/I7 -device_version C
file copy -force $prom_hex \
  [file join $project_work_dir rom_prg.hex]
file copy -force $crom_hex \
  [file join $project_work_dir rom_chr.hex]

# FPGA固有のIPを置いたディレクトリ。
set dvi_dir [file join $script_dir src dvi_tx]
set pll_dir [file join $script_dir src gowin_rpll]

# 第1巻の固定したファイル一覧に代わり、Verylが生成した
# tarunes.fから合成対象のSystemVerilogを読み込む。
set filelist [file join $repo_root tarunes.f]
require_file $filelist
set filelist_handle [open $filelist r]
set rtl_files [split [read $filelist_handle] "\n"]
close $filelist_handle

# ファイルリストの各行を絶対パスへ直してprojectへ追加する。
foreach path $rtl_files {
  set path [string trim $path]
  if {$path eq ""} { continue }
  if {[file pathtype $path] eq "relative"} {
    set path [file normalize [file join $repo_root $path]]
  }
  require_file $path
  add_file $path
}
# board wrapper、IP、pin制約、clock制約を追加する。
foreach path [list \
  [file join $dvi_dir dvi_tx.v] \
  [file join $pll_dir gowin_rpll.v] \
  [file join $script_dir src tang_nano_20k_top.sv] \
  [file join $script_dir src tarunes_tangnano20k.cst] \
  [file join $script_dir src tarunes_tangnano20k.sdc] \
] {
  require_file $path
  add_file $path
}

# 合成するトップmoduleとSystemVerilogの規格を指定する。
set_option -top_module tang_nano_20k_top
set_option -verilog_std sysv2017
set_option -use_sspi_as_gpio 1
set_option -output_base_name tarunes_tangnano20k
set_option -looplimit 2000

# 合成、配置配線、ビットストリーム生成をまとめて実行する。
puts "Building Tang Nano 20K bitstream with ROM: $rom"
cd $project_work_dir
run all
puts "Bitstream: [file join $project_work_dir \
  impl pnr tarunes_tangnano20k.fs]"
