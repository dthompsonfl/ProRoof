# ProRoof.rb - Enterprise Roof Generation Plugin for SketchUp
# Copyright 2026. All rights reserved.
#
# This software is provided "as is" without express or implied warranties.
#
# ProRoof generates roof geometry from building footprints using
# ridge-line driven and zone-based multi-pitch approaches.

require 'sketchup.rb'
require 'extensions.rb'

module ProRoof

  VERSION = '1.0.0'.freeze
  PLUGIN_NAME = 'ProRoof'.freeze

  unless file_loaded?(__FILE__)
    loader = File.join('ProRoof', 'core.rb')
    ext = SketchupExtension.new(PLUGIN_NAME, loader)
    ext.description = 'Enterprise roof generation with ridge-line control, zone multi-pitch, and architectural details.'
    ext.version     = VERSION
    ext.creator     = 'ProRoof Studio'
    ext.copyright   = '2026, ProRoof Studio. All rights reserved.'
    Sketchup.register_extension(ext, true)
    file_loaded(__FILE__)
  end

end
