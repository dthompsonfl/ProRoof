# core.rb - ProRoof core module initialization
# Loads all submodules and sets up menus/toolbars

require 'sketchup.rb'
require 'langhandler.rb'
require_relative 'version'

# Icon library
require_relative 'icon_library'

# Helpers
require_relative 'helpers/geom_helpers'
require_relative 'helpers/face_helpers'
require_relative 'helpers/units_helpers'
require_relative 'helpers/entity_helpers'

# Geometry
require_relative 'geometry/ridge_calculator'
require_relative 'geometry/extrusions'
require_relative 'geometry/zone_divider'
require_relative 'geometry/hip_generator'
require_relative 'geometry/gable_generator'
require_relative 'geometry/mansard_generator'
require_relative 'geometry/shed_generator'

# Dialogs
require_relative 'dialogs/face_picker'
require_relative 'dialogs/wizard_controller'
require_relative 'dialogs/pitch_dialog'
require_relative 'dialogs/overhang_dialog'
require_relative 'dialogs/fascia_dialog'
require_relative 'dialogs/cap_dialog'
require_relative 'dialogs/zone_dialog'

# Tools
require_relative 'tools/base_tool'
require_relative 'tools/hip_tool'
require_relative 'tools/gable_tool'
require_relative 'tools/mansard_tool'
require_relative 'tools/shed_tool'
require_relative 'tools/ridge_picker'
require_relative 'tools/zone_picker'
require_relative 'tools/slope_inspector'
require_relative 'tools/ridge_pick_tool'

module ProRoof

  ICONS_DIR = File.join(File.dirname(__FILE__), 'icons').freeze

  unless defined?(ProRoof::LOADED)
    ProRoof::LOADED = true

    unless file_loaded?(__FILE__)

      # =========================================================================
      # MENU SETUP
      # =========================================================================
      proroof_menu = UI.menu('Extensions').add_submenu('ProRoof')

      # Main wizard entry point
      proroof_menu.add_item('Create Roof (Wizard)...') { ProRoof.launch_wizard }
      proroof_menu.add_separator

      # Individual roof types (for advanced users)
      proroof_menu.add_item('Hip Roof')      { ProRoof.activate_hip }
      proroof_menu.add_item('Gable Roof')    { ProRoof.activate_gable }
      proroof_menu.add_item('Mansard Roof')  { ProRoof.activate_mansard }
      proroof_menu.add_item('Shed Roof')     { ProRoof.activate_shed }
      proroof_menu.add_separator
      proroof_menu.add_item('Zone Multi-Pitch') { ProRoof.activate_zone }
      proroof_menu.add_separator
      proroof_menu.add_item('Slope Inspector') { ProRoof.activate_slope }
      proroof_menu.add_separator

      # Help submenu
      help_menu = proroof_menu.add_submenu('Help')
      help_menu.add_item('Getting Started') { ProRoof.show_help }
      help_menu.add_item('About ProRoof') { ProRoof.show_about }

      # =========================================================================
      # TOOLBAR SETUP
      # =========================================================================
      toolbar = UI::Toolbar.new('ProRoof')

      # Create Roof Wizard
      cmd_wizard = UI::Command.new('Create Roof') { ProRoof.launch_wizard }
      cmd_wizard.tooltip = 'Create Roof (Step-by-Step Wizard)'
      cmd_wizard.status_bar_text = 'Start the roof creation wizard for guided step-by-step roof generation'
      wizard_icon = File.join(ICONS_DIR, 'wizard_24.svg')
      if File.exist?(wizard_icon)
        cmd_wizard.small_icon = wizard_icon
        cmd_wizard.large_icon = wizard_icon
      end
      toolbar.add_item(cmd_wizard)

      toolbar.add_separator

      # Hip Roof
      cmd_hip = UI::Command.new('Hip Roof') { ProRoof.activate_hip }
      cmd_hip.tooltip = 'Hip Roof (Advanced)'
      cmd_hip.status_bar_text = 'Create a hip roof from a selected face'
      hip_icon = File.join(ICONS_DIR, 'hip_24.svg')
      if File.exist?(hip_icon)
        cmd_hip.small_icon = hip_icon
        cmd_hip.large_icon = hip_icon
      end
      toolbar.add_item(cmd_hip)

      # Gable Roof
      cmd_gable = UI::Command.new('Gable Roof') { ProRoof.activate_gable }
      cmd_gable.tooltip = 'Gable Roof (Advanced)'
      cmd_gable.status_bar_text = 'Create a gable roof from a selected face'
      gable_icon = File.join(ICONS_DIR, 'gable_24.svg')
      if File.exist?(gable_icon)
        cmd_gable.small_icon = gable_icon
        cmd_gable.large_icon = gable_icon
      end
      toolbar.add_item(cmd_gable)

      # Shed Roof
      cmd_shed = UI::Command.new('Shed Roof') { ProRoof.activate_shed }
      cmd_shed.tooltip = 'Shed Roof (Advanced)'
      cmd_shed.status_bar_text = 'Create a single-slope shed roof'
      shed_icon = File.join(ICONS_DIR, 'shed_24.svg')
      if File.exist?(shed_icon)
        cmd_shed.small_icon = shed_icon
        cmd_shed.large_icon = shed_icon
      end
      toolbar.add_item(cmd_shed)

      # Mansard Roof
      cmd_mansard = UI::Command.new('Mansard Roof') { ProRoof.activate_mansard }
      cmd_mansard.tooltip = 'Mansard Roof (Advanced)'
      cmd_mansard.status_bar_text = 'Create a mansard roof with two-stage pitch'
      mansard_icon = File.join(ICONS_DIR, 'mansard_24.svg')
      if File.exist?(mansard_icon)
        cmd_mansard.small_icon = mansard_icon
        cmd_mansard.large_icon = mansard_icon
      end
      toolbar.add_item(cmd_mansard)

      toolbar.add_separator

      # Slope Inspector
      cmd_slope = UI::Command.new('Slope Inspector') { ProRoof.activate_slope }
      cmd_slope.tooltip = 'Slope Inspector'
      cmd_slope.status_bar_text = 'Click any face to read its slope angle'
      slope_icon = File.join(ICONS_DIR, 'slope_24.svg')
      if File.exist?(slope_icon)
        cmd_slope.small_icon = slope_icon
        cmd_slope.large_icon = slope_icon
      end
      toolbar.add_item(cmd_slope)

      toolbar.restore

      # =========================================================================
      # Generate icons if they don't exist
      # =========================================================================
      missing_icons = %w[hip_24 gable_24 shed_24 mansard_24 slope_24 zone_24 wizard_24 help_24].reject { |name|
        File.exist?(File.join(ICONS_DIR, "#{name}.svg"))
      }
      puts "[ProRoof] Missing icons: #{missing_icons.join(', ')}" unless missing_icons.empty?

      # =========================================================================
      # DEBUG: Report load status
      # =========================================================================
      puts '[ProRoof] Plugin loaded successfully v' + VERSION_STRING
      puts '[ProRoof] Menu: Extensions > ProRoof'
      puts '[ProRoof] Toolbar: ProRoof'
      puts '[ProRoof] Type ProRoof.launch_wizard to start the wizard'
      puts '[ProRoof] Type ProRoof.reload to reload after editing'

      file_loaded(__FILE__)
    end

  end # unless defined?

  # =========================================================================
  # WIZARD LAUNCHER
  # =========================================================================

  def self.launch_wizard
    wizard = ProRoof::Wizard::WizardController.new
    wizard.run
  end

  # =========================================================================
  # TOOL ACTIVATION METHODS
  # =========================================================================

  def self.activate_hip
    Sketchup.active_model.select_tool(HipTool.new)
  end

  def self.activate_gable
    Sketchup.active_model.select_tool(GableTool.new)
  end

  def self.activate_mansard
    Sketchup.active_model.select_tool(MansardTool.new)
  end

  def self.activate_shed
    Sketchup.active_model.select_tool(ShedTool.new)
  end

  def self.activate_zone
    Sketchup.active_model.select_tool(ZonePicker.new)
  end

  def self.activate_slope
    Sketchup.active_model.select_tool(SlopeInspector.new)
  end

  # =========================================================================
  # HELP METHODS
  # =========================================================================

  def self.show_help
    help_text = <<~HELP
      ProRoof - Roof Creation Wizard

      QUICK START:
      1. Draw or select a floor/footprint face
      2. Click Extensions > ProRoof > Create Roof (Wizard)
      3. Follow the step-by-step instructions

      ROOF TYPES:
      - Hip Roof: All sides slope down to center
      - Gable Roof: Two slopes meeting at a ridge
      - Shed Roof: Single slope (modern style)
      - Mansard Roof: Two-stage French style

      PITCH OPTIONS:
      - Low (15°): Flat roofs, modern buildings
      - Medium (30°): Standard residential
      - Steep (45°): Snowy areas, traditional
      - Very Steep (60°): Architectural accent

      TIPS:
      - Use Auto-ridge for best results
      - Increase overhang for traditional look
      - Add fascia for clean edges
    HELP
    UI.messagebox(help_text, MB_MULTILINE, 'ProRoof Help')
  end

  def self.show_about
    about_text = <<~ABOUT
      ProRoof v#{VERSION_STRING}

      Enterprise Roof Generation Plugin for SketchUp

      Features:
      - Step-by-step wizard for beginners
      - Hip, Gable, Shed, and Mansard roofs
      - Automatic ridge calculation
      - Zone-based multi-pitch support
      - Fascia, soffit, and ridge caps

      Copyright 2026
    ABOUT
    UI.messagebox(about_text, MB_MULTILINE, 'About ProRoof')
  end

  # =========================================================================
  # RELOAD HELPER
  # =========================================================================

  def self.reload
    $loaded_files.reject! { |f| f.downcase.include?('proroof') }
    if defined?(ProRoof::LOADED)
      ProRoof.send(:remove_const, :LOADED) rescue nil
    end
    plugins_path = File.dirname(File.dirname(__FILE__))
    Sketchup.require(File.join(plugins_path, 'ProRoof.rb'))
    puts '[ProRoof] Reloaded successfully.'
  end

end
