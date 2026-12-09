require "yuuhi"

Yuuhi::Joystick.open do |stick|
  path = stick.hidraw_path
  puts "hid_id=#{stick.hid_id} hidraw=#{path}"
  File.open(path, "rb") do |reader|
    [[3, -2], [50, -30], [0, 0]].each do |point|
      stick.move(point[0], point[1])
      raise "timed out waiting for input" unless IO.select([reader], nil, nil, 2)
      received = reader.sysread(2).unpack("cc")
      puts "sent=#{point.inspect} received=#{received.inspect}"
      raise "report mismatch" unless received == point
    end
  end
end
