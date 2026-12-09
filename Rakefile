require "bundler/gem_tasks"

desc "Check UHID packet layout and input boundaries"
task :test do
  ruby "-I.", "test/protocol_test.rb"
end

task default: :test
task build: :test
