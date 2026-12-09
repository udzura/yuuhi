require "yuuhi"

# Two devices with identical names and descriptors must still be distinguishable.
first_path = ""
second_path = ""
begin
  Yuuhi::Device.open(name: "Yuuhi Joystick", descriptor: Yuuhi::Joystick::DESCRIPTOR) do |first|
    first_path = first.sysfs_path
    Yuuhi::Joystick.open do |second|
      second_path = second.sysfs_path
      raise "duplicate HID ID" if first.hid_id == second.hid_id
      raise "duplicate hidraw path" if first.hidraw_path == second.hidraw_path
      begin
        second.move(-128, 0)
        raise "out-of-range axis accepted"
      rescue RangeError
      end
      File.open(second.hidraw_path, "rb") do |reader|
        second.move(-127, 127)
        raise "missing joystick report" unless IO.select([reader], nil, nil, 2)
        raise "wrong axes" unless reader.sysread(2).unpack("cc") == [-127, 127]
      end
      second.close
      second.close
      raise "device still open" unless second.closed?
      begin
        second.move(0, 0)
        raise "input accepted after close"
      rescue IOError
      end
    end
    raise "device still registered" if File.exist?(second_path)
    File.open(first.hidraw_path, "rb") do |reader|
      report = "\x00\xff".b
      raise "wrong byte count" unless first.input(report) == 2
      raise "missing raw report" unless IO.select([reader], nil, nil, 2)
      raise "wrong raw report" unless reader.sysread(2) == report
    end
    raise "leave block"
  end
rescue RuntimeError => error
  raise unless error.message == "leave block"
end
raise "missing device" if first_path.empty? || second_path.empty?
raise "exception leaked device" if File.exist?(first_path)
puts "independent devices, hidraw reports and cleanup OK"
