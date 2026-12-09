# yuuhi

[English](README.md)

Linux の [UHID](https://docs.kernel.org/hid/uhid.html) を使って、Spinel の Ruby プログラムから仮想 HID デバイスを作るライブラリです。ブロックを抜けると、例外が発生した場合もデバイスを破棄します。

```ruby
require "yuuhi"

Yuuhi::Joystick.open do |stick|
  puts "hid_id=#{stick.hid_id}"
  stick.move(50, -30)
  stick.move(0, 0)
end
```

## サンプルを試す

Linux の UHID と hidraw、Spinel、C コンパイラを使います。開発環境は Linux/aarch64、Spinel 2026.11.29 です。`/dev/uhid` が見つからない場合、UHID がモジュールなら `sudo modprobe uhid` で読み込めます。

```sh
cd examples/joystick
spin build
sudo ./build/bin/joystick
```

サンプルは作成したジョイスティックの hidraw を開き、送信した座標をカーネルから読み戻して照合します。デバイス番号は実行ごとに変わります。

```text
hid_id=1 hidraw=/dev/hidraw0
sent=[3, -2] received=[3, -2]
sent=[50, -30] received=[50, -30]
sent=[0, 0] received=[0, 0]
```

## 自分のアプリで使う

アプリと `yuuhi` を同じ親ディレクトリに置き、アプリの `spin.toml` にパス依存を追加します。

```toml
[dependencies]
yuuhi = { path = "../yuuhi" }
```

`Yuuhi::Joystick.open(name: "My Joystick")` は 2 軸の絶対座標を扱います。`move(x, y)` には各軸とも -127 から 127 までの整数を渡します。任意のレポートディスクリプタを使う場合は、次のように `Yuuhi::Device.open` と `input` でバイト列を指定します。

```ruby
require "yuuhi"

Yuuhi::Device.open(name: "My Controller", descriptor: Yuuhi::Joystick::DESCRIPTOR) do |device|
  device.input([12, -8].pack("cc"))
end
```

- `Device.open` は `UHID_CREATE2` を送り、`UHID_START` を待ってからブロックを呼びます。`name` は最大 127 バイト、`descriptor` は 1〜4096 バイトです。任意のキーワードは `bus`（既定値は `BUS_VIRTUAL`）、`vendor`、`product`、`version`、`country`、`phys` です。
- `input(report)` は 1〜4096 バイトの String を 1 件の入力レポートとして送り、送信したペイロードのバイト数を返します。レポート ID がある場合、先頭に ID を含めます。デバイスからホストへの入力送信に対応しています。ホストからの出力や Feature レポートの処理は未実装です。
- `hid_id` は HID-BPF のアタッチに使える整数です。`sysfs_path` と `hidraw_path` は作成したデバイスのパスを返します。各デバイスに固有の識別子を割り当てているため、同名の機器を同時に使えます。
- `close` で早めに破棄でき、`closed?` で状態を確認できます。登録やデバイス検出の待ち時間は各 3 秒で、タイムアウト時は `IOError` になります。

## テスト

ルートで `spin test` を実行すると、一般ユーザーで UHID パケットの配置と入力値の境界を検証できます。実機テストは同名のデバイスを 2 台作り、hidraw 経由の送受信と例外時の後片付けを確認します。

```sh
mkdir -p build
spinel -I . test/integration/joystick.rb -o build/check_joystick
sudo ./build/check_joystick
```
