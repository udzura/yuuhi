module Yuuhi
  class Device
    BUS_VIRTUAL = 0x06
    TIMEOUT = 3

    def self.open(name:, descriptor:, bus: BUS_VIRTUAL, vendor: 0, product: 0,
                  version: 1, country: 0, phys: "")
      # The kernel registers devices asynchronously. A fresh uniq lets us
      # find this instance even when several identical devices start at once.
      uniq = File.read("/proc/sys/kernel/random/uuid").strip
      event = Protocol.create(name: name, descriptor: descriptor, uniq: uniq, bus: bus,
                              vendor: vendor, product: product, version: version, country: country, phys: phys)
      io = File.open("/dev/uhid", "r+b")
      device = nil
      begin
        raise IOError, "short UHID_CREATE2 write" unless io.syswrite(event) == event.bytesize
        device = new(io, uniq)
        unless IO.select([io], nil, nil, TIMEOUT)
          raise IOError, "timed out waiting for UHID_START"
        end
        unless io.sysread(Protocol::EVENT_SIZE).unpack1("L") == Protocol::START
          raise IOError, "expected UHID_START"
        end
        yield device
      ensure
        device ? device.close : io.close
      end
    end

    def initialize(io, uniq)
      @io = io
      @uniq = uniq
    end

    def input(report)
      raise IOError, "device is closed" if closed?
      event = Protocol.input(report)
      raise IOError, "short UHID_INPUT2 write" unless @io.syswrite(event) == event.bytesize
      report.bytesize
    end

    def closed?
      @io.closed?
    end

    def close
      return if closed?
      begin
        @io.syswrite(Protocol::DESTROY)
      ensure
        @io.close
      end
    end

    def hid_id
      File.basename(sysfs_path).split(".").last.to_i(16)
    end

    def hidraw_path
      root = sysfs_path
      wait_for("hidraw") do
        entry = Dir.glob("#{root}/hidraw/hidraw*").first
        if entry
          path = "/dev/#{File.basename(entry)}"
          path if File.exist?(path)
        end
      end
    end

    def sysfs_path
      raise IOError, "device is closed" if closed?
      wait_for("HID device in sysfs") do
        Dir.glob("/sys/bus/hid/devices/*").find do |path|
          begin
            info = File.read("#{path}/uevent")
            info.lines.include?("HID_UNIQ=#{@uniq}\n")
          rescue Errno::ENOENT
            # Another device was unplugged while walking sysfs.
            false
          end
        end
      end
    end

    private

    def wait_for(label)
      deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + TIMEOUT
      loop do
        value = yield
        return value if value
        if Process.clock_gettime(Process::CLOCK_MONOTONIC) >= deadline
          raise IOError, "timed out waiting for #{label}"
        end
        sleep 0.01
      end
    end
  end
end
