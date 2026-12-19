# Tang Nano 20K bring-up

This directory contains a first FPGA bring-up shell for Tang Nano 20K.

## Files

- `tang_nano_20k_top.sv`: board-level wrapper around `tarunes_top`
- `tang_nano_20k.cst`: pin constraints for the Tang Nano 20K HDMI pins
- `tang_nano_20k.sdc`: timing constraints
- `gowin_build.tcl`: Gowin EDA batch build script

## Build

From the repository root:

```bash
make tangnano20k ROM=helloworld
```

If running `gowin_build.tcl` directly with `gw_sh`, generate the ROM hex files
first:

```bash
make rom ROM=helloworld
```

The Tcl script creates the Gowin build in batch mode, adds the generated Veryl
RTL and board files, and runs synthesis, place-and-route, and bitstream
generation. The result is written to
`tarunes_TangNano20k/impl/pnr/tarunes_tangnano20k.fs`.

The top module must be `tang_nano_20k_top`.

The wrapper writes the NES 256x240 palette-index pixel stream into a 6-bit
framebuffer and reads it as a centered 2x image inside 720x480p timing. The
generated `gowin_pll_27_to_135` rPLL IP converts the board's 27 MHz clock to a
135 MHz serial clock. `CLKDIV` then derives a phase-aligned 27 MHz pixel clock
for the NES core and `OSER10`.

`src/gowin_tmds_tx.veryl` implements TMDS encoding. The board bridge uses only
the `OSER10`, `CLKDIV`, and `TLVDS_OBUF` device primitives, so no encrypted DVI
IP is required.

The NES core also uses `I_clk` as its 27 MHz clock. The HDMI scanout sends a
frame-start pulse into the core. If the PPU reaches the end of its frame before
that pulse, the PPU waits internally and the rest of the NES core stalls with it.
This keeps the PPU frame boundary synchronized to the DVI/HDMI frame boundary.

Top-level board ports are `I_clk`, `I_rst`, `I_key`, `O_tmds_clk_p`,
`O_tmds_clk_n`, `O_tmds_data_p[2:0]`, `O_tmds_data_n[2:0]`, and
`O_i2s_bclk`, `O_i2s_lrck`, `O_i2s_din`, `O_pa_sd_en`, and `O_led[5:0]`.
`I_rst` is S1 and `I_key` is S2; both buttons are active-high on the board. S1
resets the core. S2 is reserved for a future controller input. `O_led[5]` and
`O_led[4]` show CPU and video-frame activity, and `O_led[3:0]` shows
`debug_cpu_pc[15:12]`.

Audio is output through the board I2S pins. The amplifier is enabled after the
synchronized reset is released.

The batch script adds these files automatically:

- `tarunes_TangNano20k/src/tang_nano_20k_top.sv`
- `tarunes_TangNano20k/src/gowin_tmds_output.sv`
- `tarunes_TangNano20k/src/gowin_rpll/gowin_pll_27_to_135.v`
- `target/gowin_tmds_tx.sv`
- `target/*.sv`

## SDカード読み出しの実機テスト

SDHC/SDXCカードを挿入し、リポジトリ直下で次のコマンドを実行する。

```bash
make tangnano20k-sd-probe
openFPGALoader -b tangnano20k tarunes_TangNano20k/sd_probe/impl/pnr/sd_probe.fs
```

SDカードのLBA 0を読み出す専用のテスト回路で、ROMファイルは不要。FPGAのSRAMに
書き込むため、電源を切るとテスト回路は消える。S1で再試行できる。

- LED0: SDカード初期化完了
- LED1: 512バイト読み出し完了
- LED2: セクタ末尾の `55 AA` 署名が一致
- LED3: 初期化または読み出しエラー

LED2は一般的なMBR/FATブートセクタの署名だけを確認する。SDカードのデータは書き換えない。
SDピンは[Sipeed公式のNano 20Kサンプル](https://github.com/sipeed/TangNano-20K-example/blob/main/nestang/src/nestang.cst)に合わせている。

## FAT32のROMファイル読み出し実機テスト

FAT32でフォーマット済みのSDHC/SDXCカードのルートに `mario3.nes` を配置する。
MBR上のFAT32パーティション、またはパーティションなしのFAT32に対応する。

```bash
make tangnano20k-sd-file-probe
openFPGALoader -b tangnano20k tarunes_TangNano20k/sd_file_probe/impl/pnr/sd_file_probe.fs
```

- LED0: SDカード初期化完了
- LED1: `MARIO3.NES` を発見
- LED2: iNESの先頭4バイト `4E 45 53 1A` が一致
- LED3: ファイル全バイト読み出し完了
- LED4: エラー

LED0～3の点灯で成功、LED4が点灯すると失敗。S1で再実行できる。
このテスト回路はROMデータを読み出すだけで、SDRAMへの格納は行わない。

## SDカードからSDRAMへのROM転送テスト

同じSDカードの `mario3.nes` をSDRAMに格納し、全バイトを読み戻してCRC32を比較する。

```bash
make tangnano20k-sd-sdram-probe
openFPGALoader -b tangnano20k tarunes_TangNano20k/sd_sdram_probe/impl/pnr/sd_sdram_probe.fs
```

- LED0: SDカード初期化完了
- LED1: ファイル発見
- LED2: SDRAM初期化完了
- LED3: ROM全バイト転送完了
- LED4: SDRAM読み戻しCRC32一致
- LED5: エラー

LED0～4が点灯し、LED5が消灯していれば転送と検証に成功。S1で再実行できる。
この回路ではiNESヘッダを含むファイル全体をSDRAMのアドレス0から格納する。

## SDカードからMario 3を起動する

FAT32のSDHC/SDXCカードのルートに `mario3.nes` を配置する。
対応するROMはiNES 1.0、Mapper 4、PRG 256 KiB、CHR 128 KiB、trainerなし。

```bash
make tangnano20k-sd
openFPGALoader -b tangnano20k tarunes_TangNano20k/sd_nes/impl/pnr/tarunes_tangnano20k_sd.fs
```

LEDの表示はSDRAM転送テストと同様で、LED4の点灯後にNESコアが起動する。
HDMIへ接続してタイトル画面を確認する。S1でROMの再ロード、S2でStart入力を行う。
SDカードは読み出し専用で使用する。方向キーやA/Bボタンの外部接続は未実装。

HDMIのピクセルクロック、NESコア、SDRAMコントローラは共通の27 MHzで動作する。
Clock EnableでPPUを5.4 MHz相当、CPUの内部ステートを2.7 MHz相当で進める。
CPUの内部ステート数が6502のバスサイクル数より多いため、CPUの動作許可周期は暫定調整している。
ROMキャッシュのアドレス保持、タグ照合、コアの実行許可を別クロックで処理する。
