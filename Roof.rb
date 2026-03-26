# Roof.rb - compatibility shim that redirects legacy Roof entry points to ProRoof
require 'sketchup.rb'

begin
  require File.join(__dir__, 'ProRoof.rb')
rescue LoadError
  # ProRoof is expected to exist beside this file.
end

module Roof

  def self.launch
    return unless defined?(ProRoof)
    ProRoof.launch_wizard
  end

  def self.hip
    return unless defined?(ProRoof)
    ProRoof.activate_hip
  end

  def self.gable
    return unless defined?(ProRoof)
    ProRoof.activate_gable
  end

  def self.shed
    return unless defined?(ProRoof)
    ProRoof.activate_shed
  end

  def self.mansard
    return unless defined?(ProRoof)
    ProRoof.activate_mansard
  end

  def self.help
    return unless defined?(ProRoof)
    ProRoof.show_help
  end

end

unless file_loaded?(__FILE__)
  puts '[Roof] Legacy Roof plugin redirected to ProRoof.'
  file_loaded(__FILE__)
end
