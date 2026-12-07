# Tang Nano 20K

GowinのDVI TX IPを使って、nestestをTang Nano 20KのHDMI端子へ出力します。
S1はリセット、S2はコントローラ1のスタートボタンです。
DVI TXとrPLLは生成済みのVerilogを使用するため、バッチ実行時にIPを再生成しません。

Gowin EDAの`gw_sh`へPATHを通し、リポジトリのルートで実行します。

```console
make tangnano20k ROM=nestest
```

ビットストリームは次の場所へ生成されます。

```text
tarunes_TangNano20k/build/tarunes_tangnano20k/impl/pnr/tarunes_tangnano20k.fs
```
