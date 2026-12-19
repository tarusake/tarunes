# Sipeed公式DDR3テストで配布されているGowin生成済みIPを、初回ビルド時に取得する。
proc primer20k_ddr3_ip {source_dir} {
    if {[info exists ::env(GOWIN_DDR3_IP)] && $::env(GOWIN_DDR3_IP) ne ""} {
        return [file normalize $::env(GOWIN_DDR3_IP)]
    }
    set cache_dir [file join $source_dir ddr3 .build]
    file mkdir $cache_dir
    set ip [file join $cache_dir ddr3_memory_interface.v]
    set sha 04ef287b2caf7779b8464c28f4e2176b35f24b181aab9c7509d8b3d9f734bed2
    if {![file exists $ip]} {
        set url https://raw.githubusercontent.com/sipeed/TangPrimer-20K-example/e469df4c0c9c41824f405a8515decf24ef1e8e6f/DDR-test/LicheeTang20K_DDR_Test/src/ddr3_memory_interface/ddr3_memory_interface.v
        exec curl --fail --silent --show-error --location --output ${ip}.tmp $url
        if {[lindex [exec sha256sum ${ip}.tmp] 0] ne $sha} {
            file delete ${ip}.tmp
            error "DDR3 IP checksum mismatch"
        }
        file rename -force ${ip}.tmp $ip
    }
    if {[lindex [exec sha256sum $ip] 0] ne $sha} {
        error "DDR3 IP checksum mismatch: $ip"
    }
    return $ip
}
