# zone_picker.rb - Zone boundary drawing tool for multi-pitch roofs
module ProRoof
  class ZonePicker < BaseTool

    attr_reader :zone_lines, :zone_pitches

    def initialize
      super
      @zone_lines = []
      @current_line = []
      @zone_pitches = {}
    end

    def reset
      super
      @zone_lines.clear
      @current_line.clear
      @zone_pitches.clear
    end

    def prompt_for_state(state)
      case state
      when 0 then 'ProRoof Zone: Pick horizontal face for multi-pitch roof...'
      when 1 then 'ProRoof Zone: Draw zone divider lines. Click points, Enter to finish each line, double-click to finish all.'
      else 'ProRoof Zone: Ready'
      end
    end

    def handle_pick(view)
      case @state
      when 0
        if @ip.face && ProRoof::FaceHelpers.horizontal?(@ip.face)
          @face_ip = Sketchup::InputPoint.new(@ip)
          @state = 1
          Sketchup.set_status_text(prompt_for_state(1), SB_PROMPT)
        else
          UI.messagebox('Please select a HORIZONTAL face.')
        end
      when 1
        @current_line << Geom::Point3d.new(@ip.position)
        Sketchup.set_status_text("Zone line point #{@current_line.length} set. Enter to finish line.", SB_PROMPT)
      end
      view.invalidate
    end

    def onReturn(view)
      if @state == 1 && @current_line.length >= 2
        @zone_lines << @current_line.dup
        @current_line.clear
        Sketchup.set_status_text("Zone line #{@zone_lines.length} defined. Draw more or press Enter twice to generate.", SB_PROMPT)
      elsif @state == 1 && @zone_lines.length >= 1
        generate_multi_pitch
      end
    end

    def draw(view)
      super
      # Draw completed zone lines
      view.drawing_color = [0, 0, 255, 255]
      @zone_lines.each do |line|
        line.each_cons(2) { |p1, p2| view.draw(GL_LINES, p1, p2) }
      end
      # Draw current line being drawn
      unless @current_line.empty?
        view.drawing_color = [0, 100, 255, 255]
        @current_line.each_cons(2) { |p1, p2| view.draw(GL_LINES, p1, p2) }
        if @ip.valid?
          view.draw(GL_LINES, @current_line.last, @ip.position)
        end
      end
    end

    def generate_multi_pitch
      return unless @face_ip && @face_ip.face

      # Divide face into zones
      boundary = ProRoof::FaceHelpers.boundary_points(@face_ip.face)
      zones = ProRoof::Geometry::ZoneDivider.divide(boundary, @zone_lines)

      return UI.messagebox('No zones created.') if zones.empty?

      # Show pitch dialog for each zone
      pitches = ProRoof::Dialogs::ZoneDialog.show(zones.length)
      return unless pitches

      # Show overhang dialog
      details = ProRoof::Dialogs::OverhangDialog.show
      return unless details

      model = Sketchup.active_model
      model.start_operation('ProRoof: Generate Multi-Pitch Roof', true)

      begin
        roof_group = model.active_entities.add_group
        roof_ents = roof_group.entities

        zone_pitches = {}
        pitches.each_with_index { |p, i| zone_pitches[i] = p }

        result = ProRoof::Geometry::ZoneDivider.generate_multi_pitch(
          boundary, zone_pitches, zones, details[:overhang]
        )

        result[:faces].each do |face_pts|
          next if face_pts.length < 3
          roof_ents.add_face(*face_pts)
        end

        if details[:fascia] > 0
          ProRoof::Geometry::Extrusions.generate_fascia(roof_ents, boundary, details[:fascia])
        end

        ProRoof::EntityHelpers.cleanup(roof_ents)

        model.commit_operation
        Sketchup.set_status_text('ProRoof: Multi-pitch roof generated.', SB_PROMPT)

      rescue => e
        model.abort_operation
        UI.messagebox("Multi-pitch roof generation failed: #{e.message}\n#{e.backtrace.first}")
      end

      reset
    end

  end
end
