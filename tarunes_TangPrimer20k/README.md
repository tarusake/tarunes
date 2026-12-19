# Tang Primer 20K

Tang Primer 20K Dock向けのGowin Tclビルドです。暗号化されたDVI TX IPは使わず、
Veryl製TMDSエンコーダーとGowinの `CLKDIV`、`OSER10`、`TLVDS_OBUF` で
720x480映像を出力します。

## ビルド

リポジトリ直下で実行します。

```bash
make tangprimer20k ROM=mario
```

bitstreamは次に生成されます。

```text
tarunes_TangPrimer20k/impl/pnr/tarunes_tangprimer20k.fs
```

デバイスは `GW2A-LV18PG256C8/I7`、入力クロックは27 MHzです。PLLで135 MHzを
生成し、`CLKDIV`で位相の揃った27 MHzピクセルクロックを作ります。

DockのS0（FPGA T10）はactive-lowリセットです。T10はSSPI兼用ピンのため、Tcl
ビルドでは `use_sspi_as_gpio` を有効にしています。

ピン情報は[Sipeed公式TangPrimer-20K-example](https://github.com/sipeed/TangPrimer-20K-example)
と、以前のGowin配置配線レポートを照合しています。

APU音声はDockのI2S端子へ出力します。アンプは同期リセット解除後に有効になります。

## SDカードからDDR3へのROM転送テスト

コアボード裏面のmicroSDスロットに、FAT32のSDHC/SDXCカードを挿入します。
ルートに `mario3.nes`（iNES 1.0、Mapper 4、PRG 256 KiB、CHR 128 KiB、trainerなし）を配置してください。

```bash
make tangprimer20k-sd-ddr3-probe
openFPGALoader -b tangprimer20k tarunes_TangPrimer20k/sd_ddr3_probe/impl/pnr/sd_ddr3_probe.fs
```

LEDの状態は次のとおりです。論理上のLED番号とFPGAピンを併記しています。

| LED | FPGAピン | 点灯条件 |
| --- | --- | --- |
| 0 | C13 | SDカード初期化完了 |
| 1 | A13 | ROMファイル発見 |
| 2 | N16 | DDR3キャリブレーション完了 |
| 3 | N14 | ROM全データ転送完了 |
| 4 | L14 | DDR3読み戻しCRC32一致 |
| 5 | L16 | エラー |

LED0〜4が点灯し、LED5が消灯していれば成功です。S0（T10）で再試行できます。

## SDカードからMario 3を起動する

同じSDカードを使用します。

```bash
make tangprimer20k-sd
openFPGALoader -b tangprimer20k tarunes_TangPrimer20k/sd_nes/impl/pnr/tarunes_tangprimer20k_sd.fs
```

LED4の点灯後にNESコアが起動します。HDMI、I2S、外部SFCコントローラは既存のDockのピン配置を使用します。
T3のキーをStart入力にも割り当てています。S0でROMを再ロードします。

SDカードとNESコアは27 MHz、DDR3は398.25 MHz（データレート796.5 MT/s）、DDR3のユーザー回路は99.5625 MHzで動作します。
DDR3には[Sipeed公式DDR3テスト](https://github.com/sipeed/TangPrimer-20K-example/tree/e469df4c0c9c41824f405a8515decf24ef1e8e6f/DDR-test/LicheeTang20K_DDR_Test)と同じGowin DDR3 Memory Interface IPを使用します。
初回ビルドでIPを取得し、32bitメモリ要求を128bitバーストへ変換するVerylアダプタを通してアクセスします。
SDカードには書き込みません。
