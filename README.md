# tarunes

Verylで記述したNES互換機です。6502互換CPU、背景表示用PPU、メモリ、コントローラを含み、nestestの公式opcodeテストを実行できます。

VerilatorとSDL2によるシミュレーションに加え、Tang Nano 20Kへ合成してHDMIへ映像を出力できます。

## 使用するブランチ

- `book/vol1`: 『VerylでつくるFPGAファミコン』第1巻の完成時点
- `book/vol2`: 『VerylでつくるFPGAファミコン ～nestest実行編～』第2巻の完成時点

第2巻の章ごとの実装は、`book/vol2`のコミット履歴から確認できます。

## 必要な環境

シミュレーションには次のツールを使います。

- Veryl 0.23.0
- Verilator 5.0以降
- SDL2開発パッケージ
- GNU Make
- C++17対応のGCCまたはClang

Ubuntu／Debian系では、Veryl以外を次のようにインストールできます。

```bash
sudo apt install verilator libsdl2-dev make g++
```

Verylは`verylup`でインストールし、このディレクトリで使用するバージョンを指定します。

```bash
verylup install 0.23.0
verylup override set 0.23.0
veryl --version
```

## ROMの変換

iNES形式のROMを、内蔵ROMの初期化に使うHEXファイルへ変換します。ROMファイルはリポジトリへ含まれていないため、別途用意してください。

```bash
make rom ROM=nestest
```

`nestest.nes`から次のファイルが生成されます。

- `nestest_prg.hex`: CPUから読むPRG ROM
- `nestest_chr.hex`: PPUから読むCHR ROM

`nes2hex.py`は、16KiBのNROM-128では同じPRG ROMを二つ並べ、32KiBのHEXへ変換します。

## シミュレーション

変換済みのHEXファイルを指定してビルドし、SDL2ウィンドウで実行します。

```bash
make run ROM=nestest
```

Enterキーをスタートボタンとして使用します。シミュレーションは10フレーム実行され、波形を`wave.fst`へ保存します。

HDMIへ渡す720×480の映像をシミュレーションする場合は、次のオプションを指定します。

```bash
make run ROM=nestest ARGS=--capture-hdmi
```

生成物を削除する場合は、次を実行します。

```bash
make clean
```

## Tang Nano 20K

FPGA版はGOWIN EDAの`gw_sh`を使い、Verylの生成、ROM変換、合成、配置配線、ビットストリーム生成をまとめて実行します。

```bash
make tangnano20k ROM=nestest
```

生成されるビットストリームは次の場所にあります。

```text
tarunes_tangnano20k/build/tarunes_tangnano20k/impl/pnr/tarunes_tangnano20k.fs
```

Tang Nano 20KではS2ボタンをスタートボタンとして使用し、映像はGOWINのDVI TX IPからHDMIへ出力します。

## 主なディレクトリ

```text
tarunes/
├── src/                    # Veryl本体とシミュレーション用C++
├── tarunes_tangnano20k/   # Tang Nano 20K用wrapper、制約、Tcl
├── Makefile
├── Veryl.toml
└── nes2hex.py
```

`veryl build`が生成するSystemVerilogは`target/`へ、Verilatorの生成物は`obj_dir/`へ出力されます。ビルド対象のSystemVerilogは`tarunes.f`のファイルリストから読み込みます。

## 実装範囲

- 6502の公式opcode
- 2KiB WRAM
- 背景表示用PPU、VRAM、CHR ROM、パレット
- VBlank flagとNMI
- `$4016`の1Pコントローラ入力
- Verilator／SDL2シミュレーション
- Tang Nano 20KとHDMI出力

OAM DMA、スプライト表示、非公式opcode、mapperには対応していません。

## ライセンス

このプロジェクトはMIT Licenseの下で公開されています。
