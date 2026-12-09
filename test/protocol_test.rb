require "yuuhi"

def create_packet(descriptor, name: "Test", bus: 6)
  Yuuhi::Protocol.create(name: name, descriptor: descriptor, uniq: "test-id", phys: "virtual",
                         bus: bus, vendor: 0x1234, product: 0x5678, version: 1, country: 0)
end

descriptor = Yuuhi::Joystick::DESCRIPTOR
packet = create_packet(descriptor, name: "夕日")
raise "event type" unless packet.unpack1("L") == 11
raise "name" unless packet.byteslice(4, 128) == "夕日".b.ljust(128, "\0")
raise "phys" unless packet.byteslice(132, 64) == "virtual".ljust(64, "\0")
raise "uniq" unless packet.byteslice(196, 64) == "test-id".ljust(64, "\0")
fields = packet.byteslice(260, 20).unpack("SSL4")
raise "metadata" unless fields == [descriptor.bytesize, 6, 0x1234, 0x5678, 1, 0]
raise "descriptor" unless packet.byteslice(280..) == descriptor
raise "destroy" unless Yuuhi::Protocol::DESTROY == [1].pack("L")

report = "\x00\xff".b * 2048
raise "input" unless Yuuhi::Protocol.input(report) == [12, 4096].pack("LS") + report
raise "maximum descriptor" unless create_packet(report).bytesize == 4376

["", "x" * 4097].each do |invalid|
  begin
    create_packet(invalid)
    raise "invalid descriptor accepted"
  rescue ArgumentError
  end
  begin
    Yuuhi::Protocol.input(invalid)
    raise "invalid report accepted"
  rescue ArgumentError
  end
end

["", "a\0b", "x" * 128, "夕" * 43].each do |invalid|
  begin
    create_packet(descriptor, name: invalid)
    raise "invalid name accepted"
  rescue ArgumentError
  end
end

begin
  create_packet(descriptor, bus: 65536)
  raise "bus overflow accepted"
rescue RangeError
end
puts "UHID event layout and bounds OK"
