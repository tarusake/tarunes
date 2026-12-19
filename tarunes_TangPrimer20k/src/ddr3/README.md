# DDR3 controller

`ddr3_controller.v` is imported without modification from [nand2mario/ddr3-tang-primer-20k](https://github.com/nand2mario/ddr3-tang-primer-20k) at commit `a6d866d2369eb27e99cedee6c0cb8a09f311fa57` (Apache License 2.0, included in LICENSE).

The PLL and DDR3 pin constraints follow the reference configuration, with the memory clock reduced to 324 MHz and the user clock to 81 MHz for timing margin. The ROM loader uses the separate Veryl 32-bit word adapter and schedules refreshes.
