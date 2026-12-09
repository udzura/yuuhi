module Yuuhi
  class Joystick < Device
    DESCRIPTOR = [
      0x05, 0x01, # Generic Desktop
      0x09, 0x04, # Joystick
      0xa1, 0x01, # Application collection
      0x15, 0x81, # Logical minimum -127
      0x25, 0x7f, # Logical maximum 127
      0x75, 0x08, # Eight bits per axis
      0x95, 0x02, # Two axes
      0x09, 0x30, # X
      0x09, 0x31, # Y
      0x81, 0x02, # Data, variable, absolute
      0xc0        # End collection
    ].pack("C*").freeze

    def self.open(name: "Yuuhi Joystick")
      super(name: name, descriptor: DESCRIPTOR) { |stick| yield stick }
    end

    def move(x, y)
      unless x.is_a?(Integer) && y.is_a?(Integer) && x.between?(-127, 127) && y.between?(-127, 127)
        raise RangeError, "x and y must be integers in -127..127"
      end
      input([x, y].pack("cc"))
    end
  end
end
