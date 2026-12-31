open_project tarunes_tangnano20k.gprj
set_option -verilog_std sysv2017
set_option -top_module tang_nano_20k_top
set_option -use_sspi_as_gpio 1
set_option -place_option 1
set_option -route_option 1
run all
exit
