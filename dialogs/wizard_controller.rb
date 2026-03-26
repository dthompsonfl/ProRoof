# wizard_controller.rb - Guided wizard for ProRoof
require 'json'

module ProRoof
  module Wizard
    class WizardController

      ROOF_TYPES = {
        hip: {
          name: 'Hip Roof',
          description: 'Balanced roof with slopes on all sides. Best for simple house footprints.',
          automation: 'Best when you want a fully automatic roof with no manual setup.'
        },
        gable: {
          name: 'Gable Roof',
          description: 'Two main roof planes with gable ends. Common for homes, garages, and barns.',
          automation: 'Automatic mode places the ridge along the longer building direction.'
        },
        shed: {
          name: 'Shed Roof',
          description: 'Single-slope roof. Great for modern additions, porches, and utility buildings.',
          automation: 'Automatic mode picks a high edge and slopes across the shorter span.'
        },
        mansard: {
          name: 'Mansard Roof',
          description: 'Two-stage roof with a steeper lower section and a softer upper section.',
          automation: 'Automatic mode places a centered top ridge and uses common lower and upper pitches.'
        }
      }.freeze

      DEFAULTS = {
        pitch_degrees: 30,
        pitch_ratio: '1:2',
        overhang_mm: 300,
        fascia_mm: 150,
        soffit_mm: 400,
        cap_mm: 100,
        pitch_presets: [
          { label: 'Low (15 deg)', value: 15 },
          { label: 'Light Slope (22.5 deg)', value: 22.5 },
          { label: 'Standard (30 deg)', value: 30 },
          { label: 'Steep (35 deg)', value: 35 },
          { label: 'Snow (45 deg)', value: 45 },
          { label: 'Feature Roof (60 deg)', value: 60 }
        ]
      }.freeze

      PRESETS = {
        standard_residential: {
          name: 'Standard Residential',
          description: 'The safest default for most house roofs.',
          pitch: 30,
          lower_pitch: 60,
          upper_pitch: 30,
          overhang_factor: 1.0,
          fascia_factor: 1.0,
          soffit_factor: 1.0,
          cap_factor: 1.0,
          break_height_factor: 1.0
        },
        modern_minimal: {
          name: 'Modern Minimal',
          description: 'Lower pitch and tighter eaves for a clean modern look.',
          pitch_by_type: { hip: 22, gable: 18, shed: 12, mansard: 20 },
          lower_pitch: 65,
          upper_pitch: 20,
          overhang_factor: 0.5,
          fascia_factor: 0.8,
          soffit_factor: 0.6,
          cap_factor: 0.8,
          break_height_factor: 0.9
        },
        snow_rain_ready: {
          name: 'Snow and Rain Ready',
          description: 'Steeper roof and larger protective details for wetter climates.',
          pitch_by_type: { hip: 40, gable: 45, shed: 20, mansard: 35 },
          lower_pitch: 70,
          upper_pitch: 35,
          overhang_factor: 1.5,
          fascia_factor: 1.3,
          soffit_factor: 1.2,
          cap_factor: 1.2,
          break_height_factor: 1.15
        },
        deep_eaves: {
          name: 'Deep Eaves',
          description: 'Traditional overhangs with extra shade and edge protection.',
          pitch: 30,
          lower_pitch: 60,
          upper_pitch: 28,
          overhang_factor: 2.0,
          fascia_factor: 1.15,
          soffit_factor: 1.5,
          cap_factor: 1.0,
          break_height_factor: 1.0
        },
        compact_utility: {
          name: 'Compact Utility',
          description: 'Efficient defaults for small outbuildings, sheds, and garages.',
          pitch_by_type: { hip: 25, gable: 20, shed: 10, mansard: 24 },
          lower_pitch: 55,
          upper_pitch: 24,
          overhang_factor: 0.5,
          fascia_factor: 0.75,
          soffit_factor: 0.5,
          cap_factor: 0.75,
          break_height_factor: 0.8
        }
      }.freeze

      def initialize
        reset_state
      end

      def run
        @current_step = 1
        show_step(@current_step)
      end

      private

      def reset_state
        unit_defaults = ProRoof::UnitsHelpers.defaults
        @current_step = 0
        @roof_type = :hip
        @selected_face = nil
        @preset_key = :standard_residential
        @ridge_auto = true
        @ridge_points = nil
        @pitch = DEFAULTS[:pitch_degrees].to_f
        @overhang = unit_defaults[:overhang]
        @fascia = unit_defaults[:fascia]
        @soffit = unit_defaults[:soffit]
        @cap = unit_defaults[:cap]
        @mansard_lower_pitch = 60.0
        @mansard_upper_pitch = 30.0
        @mansard_break_height = unit_defaults[:break_height]
      end

      def show_step(step)
        case step
        when 1 then show_face_selection
        when 2 then show_roof_type_selection
        when 3 then show_control_selection
        when 4 then show_preset_selection
        when 5 then show_details_selection
        when 6 then show_confirmation
        end
      end

      def show_face_selection
        result = ProRoof::Dialogs::FacePicker.show(
          'Step 1: Select Building Footprint',
          'Choose the flat face where the roof should be generated. The largest floor face is usually the right one.'
        )
        return nil unless result

        face = result[:face]
        unless face && ProRoof::FaceHelpers.horizontal?(face)
          UI.messagebox('Please choose a flat horizontal face.')
          return show_face_selection
        end

        @selected_face = face
        @current_step = 2
        show_step(2)
      end

      def show_roof_type_selection
        dialog = create_dialog('Step 2: Roof Type', 760, 560)
        dialog.set_html(build_roof_type_html)

        dialog.add_action_callback('selectRoofType') do |_ctx, roof_type|
          next unless roof_type
          key = roof_type.to_sym
          next unless ROOF_TYPES.key?(key)

          @roof_type = key
          apply_preset(@preset_key)
          dialog.close
          @current_step = 3
          show_step(3)
        end

        dialog.add_action_callback('goBack') do |_ctx|
          dialog.close
          @current_step = 1
          show_step(1)
        end

        dialog.show
      end

      def show_control_selection
        dialog = create_dialog('Step 3: Roof Control', 640, 420)
        dialog.set_html(build_control_html)

        dialog.add_action_callback('chooseMode') do |_ctx, mode|
          case mode
          when 'auto'
            @ridge_auto = true
            @ridge_points = nil
            dialog.close
            @current_step = 4
            show_step(4)
          when 'manual'
            @ridge_auto = false
            dialog.close
            start_manual_control_pick
          when 'back'
            dialog.close
            @current_step = 2
            show_step(2)
          end
        end

        dialog.show
      end

      def start_manual_control_pick
        noun = @roof_type == :shed ? 'high edge' : 'ridge line'
        UI.messagebox("Click two points in the model to define the #{noun}.")
        Sketchup.active_model.select_tool(ProRoof::RidgePickTool.new do |points|
          if points && points.length >= 2
            @ridge_points = points
            @ridge_auto = false
            @current_step = 4
            show_step(4)
          else
            show_step(3)
          end
        end)
      end

      def show_preset_selection
        dialog = create_dialog('Step 4: Preset and Pitch', 760, 620)
        dialog.set_html(build_preset_html)

        dialog.add_action_callback('applyPreset') do |_ctx, preset_key|
          key = preset_key.to_sym rescue @preset_key
          if PRESETS.key?(key)
            @preset_key = key
            apply_preset(key)
            dialog.set_html(build_preset_html)
          end
        end

        dialog.add_action_callback('savePresetAndContinue') do |_ctx, data|
          parsed = parse_json(data)
          key = (parsed['preset'] || @preset_key).to_sym rescue @preset_key
          @preset_key = key if PRESETS.key?(key)
          apply_preset(@preset_key)

          if @roof_type == :mansard
            @mansard_lower_pitch = valid_pitch(parsed['lower_pitch'], @mansard_lower_pitch)
            @mansard_upper_pitch = valid_pitch(parsed['upper_pitch'], @mansard_upper_pitch)
            @mansard_break_height = parse_length(parsed['break_height'], @mansard_break_height)
            @pitch = @mansard_upper_pitch
          else
            @pitch = valid_pitch(parsed['pitch'], @pitch)
          end

          dialog.close
          @current_step = 5
          show_step(5)
        end

        dialog.add_action_callback('goBack') do |_ctx|
          dialog.close
          @current_step = 3
          show_step(3)
        end

        dialog.show
      end

      def show_details_selection
        dialog = create_dialog('Step 5: Eaves and Details', 700, 560)
        dialog.set_html(build_details_html)

        dialog.add_action_callback('applyDetailPack') do |_ctx, pack|
          apply_detail_pack(pack)
          dialog.set_html(build_details_html)
        end

        dialog.add_action_callback('saveDetails') do |_ctx, data|
          parsed = parse_json(data)
          @overhang = parse_length(parsed['overhang'], @overhang)
          @fascia = parse_length(parsed['fascia'], @fascia)
          @soffit = parse_length(parsed['soffit'], @soffit)
          @cap = parse_length(parsed['cap'], @cap)

          dialog.close
          @current_step = 6
          show_step(6)
        end

        dialog.add_action_callback('goBack') do |_ctx|
          dialog.close
          @current_step = 4
          show_step(4)
        end

        dialog.show
      end

      def show_confirmation
        dialog = create_dialog('Step 6: Review and Generate', 700, 620)
        dialog.set_html(build_confirmation_html)

        dialog.add_action_callback('generateRoof') do |_ctx|
          dialog.close
          begin
            if generate_roof
              UI.messagebox("Your #{ROOF_TYPES[@roof_type][:name]} has been created successfully.")
            end
          rescue => e
            UI.messagebox("Error creating roof: #{e.message}")
          end
        end

        dialog.add_action_callback('goBack') do |_ctx|
          dialog.close
          @current_step = 5
          show_step(5)
        end

        dialog.add_action_callback('startOver') do |_ctx|
          dialog.close
          reset_state
          run
        end

        dialog.show
      end

      def create_dialog(title, width, height)
        UI::HtmlDialog.new(
          width: width,
          height: height,
          left: 140,
          top: 120,
          preferences_key: 'ProRoof_Wizard',
          scrollable: true,
          resizable: true,
          style: UI::HtmlDialog::STYLE_DIALOG
        ).tap do |dialog|
          dialog.title = title
          dialog.set_url('about:blank')
        end
      end

      def apply_preset(key)
        preset = PRESETS[key] || PRESETS[:standard_residential]
        @pitch = pitch_for_preset(preset)
        @mansard_lower_pitch = preset[:lower_pitch].to_f
        @mansard_upper_pitch = preset[:upper_pitch].to_f
        apply_preset_lengths(preset)
      end

      def apply_preset_lengths(preset)
        base = ProRoof::UnitsHelpers.defaults
        @mansard_break_height = base[:break_height] * preset[:break_height_factor]
        @overhang = base[:overhang] * preset[:overhang_factor]
        @fascia = base[:fascia] * preset[:fascia_factor]
        @soffit = base[:soffit] * preset[:soffit_factor]
        @cap = base[:cap] * preset[:cap_factor]
      end

      def pitch_for_preset(preset)
        return preset[:pitch_by_type][@roof_type].to_f if preset[:pitch_by_type] && preset[:pitch_by_type][@roof_type]
        preset[:pitch].to_f
      end

      def apply_detail_pack(pack)
        apply_preset_lengths(PRESETS[@preset_key] || PRESETS[:standard_residential])

        case pack
        when 'balanced'
          nil
        when 'deep_eaves'
          @overhang = @overhang * 1.35
          @soffit = @soffit * 1.25
        when 'minimal_trim'
          @overhang = @overhang * 0.65
          @fascia = @fascia * 0.75
          @soffit = @soffit * 0.6
          @cap = @cap * 0.8
        when 'no_trim'
          @fascia = 0.to_l
          @soffit = 0.to_l
          @cap = 0.to_l
        end
      end

      def parse_json(data)
        JSON.parse(data.to_s)
      rescue
        {}
      end

      def parse_length(value, fallback)
        return fallback if value.nil? || value.to_s.strip.empty?
        value.to_l
      rescue
        fallback
      end

      def valid_pitch(value, fallback)
        pitch = value.to_f
        return fallback if pitch <= 0 || pitch >= 89.9
        pitch
      end

      def boundary
        ProRoof::FaceHelpers.boundary_points(@selected_face)
      end

      def auto_control_points(boundary_pts)
        case @roof_type
        when :shed
          auto_shed_edge(boundary_pts)
        else
          auto_center_ridge(boundary_pts)
        end
      end

      def auto_center_ridge(boundary_pts)
        min_x = boundary_pts.map(&:x).min
        max_x = boundary_pts.map(&:x).max
        min_y = boundary_pts.map(&:y).min
        max_y = boundary_pts.map(&:y).max
        z = boundary_pts.first.z
        dx = max_x - min_x
        dy = max_y - min_y

        if dx >= dy
          [
            Geom::Point3d.new(min_x + dx * 0.25, (min_y + max_y) / 2.0, z),
            Geom::Point3d.new(max_x - dx * 0.25, (min_y + max_y) / 2.0, z)
          ]
        else
          [
            Geom::Point3d.new((min_x + max_x) / 2.0, min_y + dy * 0.25, z),
            Geom::Point3d.new((min_x + max_x) / 2.0, max_y - dy * 0.25, z)
          ]
        end
      end

      def auto_shed_edge(boundary_pts)
        min_x = boundary_pts.map(&:x).min
        max_x = boundary_pts.map(&:x).max
        min_y = boundary_pts.map(&:y).min
        max_y = boundary_pts.map(&:y).max
        z = boundary_pts.first.z
        dx = max_x - min_x
        dy = max_y - min_y

        if dx >= dy
          [
            Geom::Point3d.new(min_x, max_y, z),
            Geom::Point3d.new(max_x, max_y, z)
          ]
        else
          [
            Geom::Point3d.new(max_x, min_y, z),
            Geom::Point3d.new(max_x, max_y, z)
          ]
        end
      end

      def roof_control_points(boundary_pts)
        @ridge_auto || @ridge_points.nil? || @ridge_points.length < 2 ? auto_control_points(boundary_pts) : @ridge_points
      end

      def generate_roof
        raise 'Please select a face first.' unless @selected_face && @selected_face.valid?

        model = Sketchup.active_model
        boundary_pts = boundary
        control_points = roof_control_points(boundary_pts)

        model.start_operation('ProRoof: Generate Roof', true)
        begin
          roof_group = model.active_entities.add_group
          roof_group.name = "ProRoof #{@roof_type.to_s.capitalize}"
          roof_ents = roof_group.entities

          data = case @roof_type
                 when :hip
                   ProRoof::Geometry::RidgeCalculator.hip(boundary_pts, control_points[0], control_points[1], @pitch, @overhang)
                 when :gable
                   ProRoof::Geometry::RidgeCalculator.gable(boundary_pts, control_points[0], control_points[1], @pitch, @overhang)
                 when :shed
                   ProRoof::Geometry::RidgeCalculator.shed(boundary_pts, control_points[0], control_points[1], @pitch, @overhang)
                 when :mansard
                   ProRoof::Geometry::RidgeCalculator.mansard(boundary_pts, control_points[0], control_points[1], @mansard_lower_pitch, @mansard_upper_pitch, @mansard_break_height, @overhang)
                 else
                   raise 'Unsupported roof type.'
                 end

          create_faces(roof_ents, data)
          add_extrusions(roof_ents, data, boundary_pts)
          ProRoof::EntityHelpers.cleanup(roof_ents)
          model.commit_operation
          true
        rescue => e
          model.abort_operation
          raise e
        end
      end

      def create_faces(entities, data)
        face_sets = []
        if data[:faces]
          face_sets.concat(data[:faces])
        else
          face_sets.concat(data[:lower_faces] || [])
          face_sets.concat(data[:upper_faces] || [])
        end

        face_sets.each do |pts|
          next unless pts && pts.length >= 3
          entities.add_face(*pts)
        end
      end

      def add_extrusions(entities, data, boundary_pts)
        eave_pts = data[:eave] || boundary_pts
        ridge_pts = data[:ridge] || []
        pitch_for_cap = @roof_type == :mansard ? @mansard_upper_pitch : @pitch

        ProRoof::Geometry::Extrusions.generate_fascia(entities, eave_pts, @fascia) if @fascia > 0
        ProRoof::Geometry::Extrusions.generate_soffit(entities, eave_pts, @soffit) if @soffit > 0
        ProRoof::Geometry::Extrusions.generate_ridge_cap(entities, ridge_pts, pitch_for_cap, @cap) if @cap > 0 && ridge_pts.length >= 2
      end

      def roof_name
        ROOF_TYPES[@roof_type][:name]
      end

      def control_label
        @roof_type == :shed ? 'High Edge' : 'Ridge Control'
      end

      def control_value
        @ridge_auto ? 'Automatic' : 'Manual'
      end

      def unit_name
        ProRoof::UnitsHelpers.unit_name
      end

      def format_length(length)
        return '0' if length.nil?
        case ProRoof::UnitsHelpers.current_unit
        when :inches then "#{length.to_f.round(2)} in"
        when :feet then "#{length.to_f.round(2)} ft"
        when :mm then "#{length.to_f.round(0)} mm"
        when :cm then "#{length.to_f.round(1)} cm"
        when :m then "#{length.to_f.round(3)} m"
        else length.to_s
        end
      end

      def mansard_fields_html
        return '' unless @roof_type == :mansard

        <<~HTML
          <div class="field-row">
            <label>Lower pitch</label>
            <input id="lowerPitch" type="number" min="1" max="89" step="0.1" value="#{@mansard_lower_pitch.round(1)}">
            <span>deg</span>
          </div>
          <div class="field-row">
            <label>Upper pitch</label>
            <input id="upperPitch" type="number" min="1" max="89" step="0.1" value="#{@mansard_upper_pitch.round(1)}">
            <span>deg</span>
          </div>
          <div class="field-row">
            <label>Break height</label>
            <input id="breakHeight" type="number" min="1" step="1" value="#{@mansard_break_height.to_f.round(0)}">
            <span>#{unit_name}</span>
          </div>
        HTML
      end

      def base_shell(title, subtitle, body, script, step_label)
        <<~HTML
          <!DOCTYPE html>
          <html>
          <head>
            <meta charset="utf-8">
            <style>
              * { box-sizing: border-box; }
              body { font-family: 'Segoe UI', Arial, sans-serif; margin: 0; background: #f3f4f6; color: #1f2937; }
              .header { padding: 22px 24px; background: linear-gradient(135deg, #1b4965 0%, #2e86ab 100%); color: white; }
              .header h1 { margin: 0 0 6px 0; font-size: 22px; }
              .header p { margin: 0; font-size: 14px; opacity: 0.95; }
              .step { padding: 10px 24px; background: #eaf4f9; font-size: 12px; font-weight: 600; color: #1b4965; }
              .content { padding: 22px 24px; }
              .cards { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 14px; }
              .card { background: white; border: 2px solid #d9e2ec; border-radius: 12px; padding: 18px; cursor: pointer; box-shadow: 0 4px 14px rgba(27, 73, 101, 0.06); }
              .card:hover { border-color: #2e86ab; transform: translateY(-1px); }
              .card.selected { border-color: #2e86ab; background: #f2fbff; }
              .card h3 { margin: 0 0 8px 0; font-size: 16px; }
              .card p { margin: 0; color: #52606d; font-size: 13px; line-height: 1.45; }
              .hint { background: white; border-left: 4px solid #2e86ab; border-radius: 10px; padding: 14px 16px; margin-bottom: 16px; color: #52606d; font-size: 13px; }
              .field-list { background: white; border-radius: 12px; padding: 18px; box-shadow: 0 4px 14px rgba(27, 73, 101, 0.06); }
              .field-row { display: flex; align-items: center; gap: 10px; margin-bottom: 14px; }
              .field-row:last-child { margin-bottom: 0; }
              .field-row label { width: 140px; font-weight: 600; font-size: 13px; }
              .field-row input { flex: 1; padding: 10px 12px; border: 2px solid #d9e2ec; border-radius: 8px; font-size: 14px; }
              .field-row span { font-size: 13px; color: #52606d; min-width: 48px; }
              .preset-row { display: flex; flex-wrap: wrap; gap: 10px; margin-bottom: 16px; }
              .preset-btn { padding: 10px 12px; border: 2px solid #d9e2ec; border-radius: 999px; background: white; cursor: pointer; font-size: 13px; }
              .preset-btn.selected, .preset-btn:hover { border-color: #2e86ab; background: #f2fbff; }
              .summary { background: white; border-radius: 12px; padding: 18px; box-shadow: 0 4px 14px rgba(27, 73, 101, 0.06); }
              .summary-row { display: flex; justify-content: space-between; padding: 10px 0; border-bottom: 1px solid #e5e7eb; gap: 20px; }
              .summary-row:last-child { border-bottom: none; }
              .summary-row strong { color: #52606d; }
              .buttons { display: flex; gap: 10px; margin-top: 18px; }
              .btn { border: none; border-radius: 10px; padding: 12px 18px; font-size: 14px; font-weight: 700; cursor: pointer; }
              .btn-primary { background: linear-gradient(135deg, #2d936c 0%, #1f7a59 100%); color: white; flex: 1; }
              .btn-secondary { background: #e5e7eb; color: #374151; }
              .btn-danger { background: #f3f4f6; color: #7c2d12; }
              @media (max-width: 700px) { .cards { grid-template-columns: 1fr; } .field-row { flex-direction: column; align-items: stretch; } .field-row label, .field-row span { width: auto; } .buttons { flex-direction: column; } }
            </style>
          </head>
          <body>
            <div class="header">
              <h1>#{title}</h1>
              <p>#{subtitle}</p>
            </div>
            <div class="step">#{step_label}</div>
            <div class="content">#{body}</div>
            <script>
              #{script}
            </script>
          </body>
          </html>
        HTML
      end

      def build_roof_type_html
        cards = ROOF_TYPES.map do |key, info|
          css = key == @roof_type ? 'card selected' : 'card'
          <<~HTML
            <div class="#{css}" onclick="selectRoofType('#{key}')">
              <h3>#{info[:name]}</h3>
              <p>#{info[:description]}</p>
              <p style="margin-top:8px;"><strong>Automation:</strong> #{info[:automation]}</p>
            </div>
          HTML
        end.join

        body = <<~HTML
          <div class="hint">Choose the roof form first. The wizard will then suggest common pitch and trim settings automatically.</div>
          <div class="cards">#{cards}</div>
          <div class="buttons">
            <button class="btn btn-secondary" onclick="goBack()">Back</button>
          </div>
        HTML

        script = <<~JS
          function selectRoofType(value) {
            if (window.sketchup && window.sketchup.selectRoofType) window.sketchup.selectRoofType(value);
          }
          function goBack() {
            if (window.sketchup && window.sketchup.goBack) window.sketchup.goBack();
          }
        JS

        base_shell('Step 2: Choose Roof Type', 'Pick the roof structure you want ProRoof to build.', body, script, 'Step 2 of 6')
      end

      def build_control_html
        noun = @roof_type == :shed ? 'high edge' : 'ridge line'
        body = <<~HTML
          <div class="hint">Automatic mode is recommended. It creates the #{noun} for you based on the footprint shape.</div>
          <div class="cards">
            <div class="card selected" onclick="chooseMode('auto')">
              <h3>Automatic</h3>
              <p>Fastest workflow. Best for most footprints.</p>
            </div>
            <div class="card" onclick="chooseMode('manual')">
              <h3>Manual</h3>
              <p>Click two points yourself if you want custom control over the #{noun}.</p>
            </div>
          </div>
          <div class="buttons">
            <button class="btn btn-secondary" onclick="chooseMode('back')">Back</button>
          </div>
        HTML

        script = <<~JS
          function chooseMode(value) {
            if (window.sketchup && window.sketchup.chooseMode) window.sketchup.chooseMode(value);
          }
        JS

        base_shell('Step 3: Control Placement', 'Choose how the roof control line should be created.', body, script, 'Step 3 of 6')
      end

      def build_preset_html
        preset_buttons = PRESETS.map do |key, preset|
          css = key == @preset_key ? 'preset-btn selected' : 'preset-btn'
          %Q{<button class="#{css}" onclick="applyPreset('#{key}')">#{preset[:name]}</button>}
        end.join

        preset = PRESETS[@preset_key]
        pitch_fields = if @roof_type == :mansard
                         mansard_fields_html
                       else
                         <<~HTML
                           <div class="field-row">
                             <label>Main pitch</label>
                             <input id="pitch" type="number" min="1" max="89" step="0.1" value="#{@pitch.round(1)}">
                             <span>deg</span>
                           </div>
                         HTML
                       end

        quick_pitches = DEFAULTS[:pitch_presets].map do |entry|
          %Q{<button class="preset-btn" onclick="setPitch(#{entry[:value]})">#{entry[:label]}</button>}
        end.join

        body = <<~HTML
          <div class="hint">Preset: <strong>#{preset[:name]}</strong> - #{preset[:description]}</div>
          <div class="preset-row">#{preset_buttons}</div>
          <div class="field-list">
            #{pitch_fields}
          </div>
          <div class="hint" style="margin-top:16px;">Quick pitch presets</div>
          <div class="preset-row">#{quick_pitches}</div>
          <div class="buttons">
            <button class="btn btn-secondary" onclick="goBack()">Back</button>
            <button class="btn btn-primary" onclick="continueWizard()">Continue</button>
          </div>
        HTML

        script = <<~JS
          let selectedPreset = #{@preset_key.to_s.dump};
          function applyPreset(value) {
            selectedPreset = value;
            if (window.sketchup && window.sketchup.applyPreset) window.sketchup.applyPreset(value);
          }
          function setPitch(value) {
            const field = document.getElementById('pitch');
            if (field) field.value = value;
            const upper = document.getElementById('upperPitch');
            if (upper) upper.value = value;
          }
          function continueWizard() {
            const payload = {
              preset: selectedPreset,
              pitch: document.getElementById('pitch') ? document.getElementById('pitch').value : null,
              lower_pitch: document.getElementById('lowerPitch') ? document.getElementById('lowerPitch').value : null,
              upper_pitch: document.getElementById('upperPitch') ? document.getElementById('upperPitch').value : null,
              break_height: document.getElementById('breakHeight') ? document.getElementById('breakHeight').value : null
            };
            if (window.sketchup && window.sketchup.savePresetAndContinue) {
              window.sketchup.savePresetAndContinue(JSON.stringify(payload));
            }
          }
          function goBack() {
            if (window.sketchup && window.sketchup.goBack) window.sketchup.goBack();
          }
        JS

        base_shell('Step 4: Preset and Pitch', 'Pick a common use-case preset, then fine tune the pitch if needed.', body, script, 'Step 4 of 6')
      end

      def build_details_html
        body = <<~HTML
          <div class="hint">These are the common trim settings for the selected preset. Adjust them only if you want a custom result.</div>
          <div class="preset-row">
            <button class="preset-btn" onclick="applyDetailPack('balanced')">Balanced</button>
            <button class="preset-btn" onclick="applyDetailPack('deep_eaves')">Deep Eaves</button>
            <button class="preset-btn" onclick="applyDetailPack('minimal_trim')">Minimal Trim</button>
            <button class="preset-btn" onclick="applyDetailPack('no_trim')">No Trim</button>
          </div>
          <div class="field-list">
            <div class="field-row">
              <label>Overhang</label>
              <input id="overhang" type="number" min="0" step="1" value="#{@overhang.to_f.round(1)}">
              <span>#{unit_name}</span>
            </div>
            <div class="field-row">
              <label>Fascia</label>
              <input id="fascia" type="number" min="0" step="1" value="#{@fascia.to_f.round(1)}">
              <span>#{unit_name}</span>
            </div>
            <div class="field-row">
              <label>Soffit</label>
              <input id="soffit" type="number" min="0" step="1" value="#{@soffit.to_f.round(1)}">
              <span>#{unit_name}</span>
            </div>
            <div class="field-row">
              <label>Ridge cap</label>
              <input id="cap" type="number" min="0" step="1" value="#{@cap.to_f.round(1)}">
              <span>#{unit_name}</span>
            </div>
          </div>
          <div class="buttons">
            <button class="btn btn-secondary" onclick="goBack()">Back</button>
            <button class="btn btn-primary" onclick="continueWizard()">Continue</button>
          </div>
        HTML

        script = <<~JS
          function applyDetailPack(value) {
            if (window.sketchup && window.sketchup.applyDetailPack) window.sketchup.applyDetailPack(value);
          }
          function continueWizard() {
            const payload = {
              overhang: document.getElementById('overhang').value,
              fascia: document.getElementById('fascia').value,
              soffit: document.getElementById('soffit').value,
              cap: document.getElementById('cap').value
            };
            if (window.sketchup && window.sketchup.saveDetails) {
              window.sketchup.saveDetails(JSON.stringify(payload));
            }
          }
          function goBack() {
            if (window.sketchup && window.sketchup.goBack) window.sketchup.goBack();
          }
        JS

        base_shell('Step 5: Eaves and Details', 'Set the trim package for the finished roof.', body, script, 'Step 5 of 6')
      end

      def build_confirmation_html
        pitch_value = if @roof_type == :mansard
                        "Lower #{@mansard_lower_pitch.round(1)} deg / Upper #{@mansard_upper_pitch.round(1)} deg"
                      else
                        "#{@pitch.round(1)} deg"
                      end

        break_row = ''
        if @roof_type == :mansard
          break_row = %Q{<div class="summary-row"><strong>Break height</strong><span>#{format_length(@mansard_break_height)}</span></div>}
        end

        body = <<~HTML
          <div class="summary">
            <div class="summary-row"><strong>Roof type</strong><span>#{roof_name}</span></div>
            <div class="summary-row"><strong>Preset</strong><span>#{PRESETS[@preset_key][:name]}</span></div>
            <div class="summary-row"><strong>#{control_label}</strong><span>#{control_value}</span></div>
            <div class="summary-row"><strong>Pitch</strong><span>#{pitch_value}</span></div>
            #{break_row}
            <div class="summary-row"><strong>Overhang</strong><span>#{format_length(@overhang)}</span></div>
            <div class="summary-row"><strong>Fascia</strong><span>#{format_length(@fascia)}</span></div>
            <div class="summary-row"><strong>Soffit</strong><span>#{format_length(@soffit)}</span></div>
            <div class="summary-row"><strong>Ridge cap</strong><span>#{format_length(@cap)}</span></div>
          </div>
          <div class="buttons">
            <button class="btn btn-secondary" onclick="goBack()">Back</button>
            <button class="btn btn-danger" onclick="startOver()">Start Over</button>
            <button class="btn btn-primary" onclick="generateRoof()">Generate Roof</button>
          </div>
        HTML

        script = <<~JS
          function goBack() {
            if (window.sketchup && window.sketchup.goBack) window.sketchup.goBack();
          }
          function startOver() {
            if (window.sketchup && window.sketchup.startOver) window.sketchup.startOver();
          }
          function generateRoof() {
            if (window.sketchup && window.sketchup.generateRoof) window.sketchup.generateRoof();
          }
        JS

        base_shell('Step 6: Review and Generate', 'Check the final settings, then let ProRoof build the roof.', body, script, 'Step 6 of 6')
      end

    end
  end
end
