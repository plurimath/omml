# frozen_string_literal: true

require "bundler/gem_tasks"
require "rubygems/package_task"
require "rspec/core/rake_task"

RSpec::Core::RakeTask.new(:spec)

require "rubocop/rake_task"

RuboCop::RakeTask.new

# The native engine's extension builds on demand into lib/omml
# (rakelib/compile.rake); the pure-Ruby lutaml model serves every
# Omml.parse when it is absent. The default task stays pure Ruby because
# the shared rake CI runs it on platforms whose Rust toolchain does not
# carry the Ruby target; test.yml compiles the extension before the specs.
task default: %i[spec rubocop]

namespace :gem do
  desc "Build source gem (compile on install)"
  task "native:any" do
    sh "rake gem:platform:any gem"
  end

  desc "Define the gem task to build on any platform (compile on install)"
  task "platform:any" do
    spec = Gem::Specification.load("omml.gemspec").dup
    task = Gem::PackageTask.new(spec)
    task.define
  end
end
