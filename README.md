# yuuhi

[日本語](README.ja.md)

yuuhi lets you create virtual HID devices in CRuby and Spinel using the Linux [UHID](https://docs.kernel.org/hid/uhid.html) interface. It destroys the device when the block exits, even if an exception occurs.

## Requirements

You need read and write access to `/dev/uhid`. If the device is missing and your kernel provides UHID as a module, load it with `sudo modprobe uhid`. The example also requires read access to the joystick's hidraw device.

Tested on Linux/aarch64 with CRuby 3.4.13 and Spinel 2026.11.29.

## Installation

### CRuby 3.1+

Once yuuhi is published on RubyGems.org, you can install it with `gem install yuuhi`. To try 0.1.0 from source, run these commands from the repository root.

```sh
gem build yuuhi.gemspec
gem install --local yuuhi-0.1.0.gem
```

### Spinel

Place your app and `yuuhi` in the same parent directory, then add a path dependency to your app's `spin.toml`.

```toml
[dependencies]
yuuhi = { path = "../yuuhi" }
```

## Usage

```ruby
require "yuuhi"

Yuuhi::Joystick.open do |stick|
  puts "hid_id=#{stick.hid_id}"
  stick.move(50, -30)
  stick.move(0, 0)
end
```

`Yuuhi::Joystick.open(name: "My Joystick")` creates a joystick with two absolute axes. Pass integers from -127 to 127 inclusive for both coordinates in `move(x, y)`.

To use a custom HID report descriptor, pass the descriptor bytes to `Yuuhi::Device.open` and the report bytes to `input`. This example uses the built-in joystick descriptor.

```ruby
require "yuuhi"

Yuuhi::Device.open(name: "My Controller", descriptor: Yuuhi::Joystick::DESCRIPTOR) do |device|
  device.input([12, -8].pack("cc"))
end
```

- `Device.open` sends `UHID_CREATE2` and waits for `UHID_START` before calling the block. The maximum length of `name` is 127 bytes. The `descriptor` must be 1 to 4096 bytes long. Optional keyword arguments are `bus` (defaults to `BUS_VIRTUAL`), `vendor`, `product`, `version`, `country`, and `phys`.
- `input(report)` sends a `String` of 1 to 4096 bytes as a single input report and returns the number of payload bytes sent. If the report has an ID, include it as the first byte. yuuhi supports input reports from the device to the host. It doesn't yet handle output or feature reports from the host.
- `hid_id` returns an integer you can use to attach a HID-BPF program. `sysfs_path` and `hidraw_path` return the device's paths. Each device gets a unique identifier, so you can use multiple devices with the same name at once.
- Call `close` to destroy the device early and `closed?` to check whether it's closed. Registration and device discovery each have a three-second timeout. A timeout raises `IOError`.

## Run the Spinel example

With a C compiler installed, run these commands from the repository root.

```sh
cd examples/joystick
spin build
sudo ./build/bin/joystick
```

The example opens the virtual joystick's hidraw device, reads the coordinates back from the kernel, and checks that they match the values it sent. Device numbers may vary between runs.

```text
hid_id=1 hidraw=/dev/hidraw0
sent=[3, -2] received=[3, -2]
sent=[50, -30] received=[50, -30]
sent=[0, 0] received=[0, 0]
```

## Tests

Run `ruby -I. test/protocol_test.rb` with CRuby or `spin test` with Spinel from the project root as a regular user to check UHID packet layout and input boundaries.

The integration test creates two devices with the same name, checks that reports sent to each device can be read back via hidraw, and verifies cleanup after an exception.

```sh
mkdir -p build
spinel -I . test/integration/joystick.rb -o build/check_joystick
sudo ./build/check_joystick
```

## License

[MIT License](LICENSE)
