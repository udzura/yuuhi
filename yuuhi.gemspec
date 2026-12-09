Gem::Specification.new do |spec|
  spec.name = "yuuhi"
  spec.version = "0.1.0"
  spec.authors = ["Uchio Kondo"]
  spec.summary = "Create virtual HID devices in Ruby using Linux UHID"
  spec.homepage = "https://github.com/udzura/yuuhi"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.1"

  spec.files = %w[LICENSE README.md README.ja.md spin.toml yuuhi.rb] + Dir["yuuhi/**/*.rb"]
  spec.require_paths = ["."]
end
