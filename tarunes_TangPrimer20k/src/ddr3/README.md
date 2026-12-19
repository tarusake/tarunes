# DDR3 Memory Interface

Primer 20K uses Gowin's DDR3 Memory Interface IP from the [Sipeed official DDR3 test](https://github.com/sipeed/TangPrimer-20K-example/tree/e469df4c0c9c41824f405a8515decf24ef1e8e6f/DDR-test/LicheeTang20K_DDR_Test).
The encrypted IP is downloaded into the ignored `.build` directory on the first build, with its SHA-256 verified. Set `GOWIN_DDR3_IP` to a local compatible `ddr3_memory_interface.v` to use an existing generated IP file.

The DDR3 memory clock is 398.25 MHz and the 1:4 user clock is 99.5625 MHz, following the official test configuration. The Veryl burst adapter handles 32-bit word requests and byte masks within the IP's 128-bit interface.
