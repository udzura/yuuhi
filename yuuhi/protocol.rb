module Yuuhi
  # linux/uhid.h uses packed, native-endian fields. Linux zero-fills the
  # unused tail of each event, so each write ends at the last payload byte.
  module Protocol
    DESTROY = [1].pack("L").freeze
    START = 2
    CREATE2 = 11
    INPUT2 = 12
    MAX_SIZE = 4096
    # Enough for a complete uhid_event, including union alignment on 64-bit Linux.
    EVENT_SIZE = 4380

    def self.create(name:, descriptor:, uniq:, bus:, vendor:, product:, version:, country:, phys:)
      check_bytes("descriptor", descriptor)
      header = [CREATE2].pack("L")
      header << field("name", name, 128)
      raise ArgumentError, "name must not be empty" if name.empty?
      header << field("phys", phys, 64)
      header << field("uniq", uniq, 64)
      header << [descriptor.bytesize, unsigned("bus", bus, 16)].pack("SS")
      header << [
        unsigned("vendor", vendor, 32), unsigned("product", product, 32),
        unsigned("version", version, 32), unsigned("country", country, 32)
      ].pack("L4")
      header << descriptor.b
    end

    def self.input(report)
      check_bytes("report", report)
      [INPUT2, report.bytesize].pack("LS") << report.b
    end

    def self.check_bytes(label, bytes)
      raise TypeError, "#{label} must be a String" unless bytes.is_a?(String)
      unless bytes.bytesize.between?(1, MAX_SIZE)
        raise ArgumentError, "#{label} must contain 1..#{MAX_SIZE} bytes"
      end
    end

    def self.field(label, value, size)
      raise TypeError, "#{label} must be a String" unless value.is_a?(String)
      if value.include?("\0") || value.bytesize >= size
        raise ArgumentError, "#{label} must fit in #{size - 1} bytes without NUL"
      end
      value.b.ljust(size, "\0")
    end

    def self.unsigned(label, value, bits)
      unless value.is_a?(Integer) && value >= 0 && value < (1 << bits)
        raise RangeError, "#{label} must be an unsigned #{bits}-bit integer"
      end
      value
    end
  end
end
