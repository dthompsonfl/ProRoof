# wizard_controller.rb - Main wizard coordinator for ProRoof
# Provides step-by-step guided workflow for creating roofs
require 'json'

module ProRoof
  module Wizard
    class WizardController

      ROOF_TYPES = {
        hip:     { name: 'Hip Roof',       icon: 'hip',     description: 'All four sides slope downward to meet at a central ridge point. Classic pyramid-style roof.' },
        gable:   { name: 'Gable Roof',     icon: 'gable',   description: 'Two sloping sides meet at a central ridge. Triangular gable ends on each side.' },
        mansard: { name: 'Mansard Roof',   icon: 'mansard', description: 'Two-stage roof with steep lower slopes and nearly flat upper section. French style.' },
        shed:    { name: 'Shed Roof',      icon: 'shed',    description: 'Single sloping surface. One side higher than the other. Simple and modern.' }
      }.freeze

      # Industry standard values
      DEFAULTS = {
        pitch_degrees: 30,
        pitch_ratio: '1:2',
        overhang_mm: 300,
        fascia_mm: 150,
        soffit_mm: 400,
        cap_mm: 100,
        # Common pitch presets
        pitch_presets: [
          { label: 'Low (15°)', value: 15 },
          { label: 'Medium (30°)', value: 30 },
          { label: 'Steep (45°)', value: 45 },
          { label: 'Very Steep (60°)', value: 60 }
        ]
      }.freeze

      def initialize
        @current_step = 0
        @roof_type = nil
        @selected_face = nil
        @pitch = DEFAULTS[:pitch_degrees]
        @overhang = DEFAULTS[:overhang_mm].to_l
        @fascia = DEFAULTS[:fascia_mm].to_l
        @soffit = DEFAULTS[:soffit_mm].to_l
        @cap = DEFAULTS[:cap_mm].to_l
        @ridge_auto = true
        @ridge_points = nil
        @zone_data = nil
        @mansard_lower_pitch = 60
        @mansard_upper_pitch = 30
        @mansard_break_height = 1200.to_l
      end

      # Start the wizard
      def run
        @current_step = 1
        show_step(@current_step)
      end

      # Process user input at each step
      def process_step(step, data)
        case step
        when 1 then process_face_selection(data)
        when 2 then process_roof_type(data)
        when 3 then process_ridge_placement(data)
        when 4 then process_pitch(data)
        when 5 then process_details(data)
        when 6 then process_generate
        end
      end

      private

      def process_face_selection(data)
        return show_step(1) unless data[:face]

        @selected_face = data[:face]

        # Validate face is horizontal
        unless ProRoof::FaceHelpers.horizontal?(@selected_face)
          UI.messagebox('The selected face is not horizontal. Please select a flat floor or footprint surface.')
          return show_step(1)
        end

        @current_step = 2
        show_step(2)
      end

      def process_roof_type(data)
        roof_type = data[:roof_type].to_sym if data[:roof_type]
        unless ROOF_TYPES.key?(roof_type)
          UI.messagebox('Please select a roof type.')
          return show_step(2)
        end

        @roof_type = roof_type
        @current_step = 3
        show_step(3)
      end

      def process_ridge_placement(data)
        @ridge_auto = data[:auto_ridge]
        @ridge_points = data[:ridge_points] if data[:ridge_points]

        @current_step = 4
        show_step(4)
      end

      def process_pitch(data)
        @pitch = data[:pitch].to_f if data[:pitch]
        @pitch = 30.0 if @pitch <= 0 || @pitch >= 90

        # Mansard-specific
        if @roof_type == :mansard
          @mansard_lower_pitch = data[:lower_pitch].to_f if data[:lower_pitch]
          @mansard_upper_pitch = data[:upper_pitch].to_f if data[:upper_pitch]
          @mansard_break_height = data[:break_height].to_l if data[:break_height]
        end

        @current_step = 5
        show_step(5)
      end

      def process_details(data)
        @overhang = data[:overhang].to_l if data[:overhang]
        @fascia = data[:fascia].to_l if data[:fascia]
        @soffit = data[:soffit].to_l if data[:soffit]
        @cap = data[:cap].to_l if data[:cap]

        @current_step = 6
        show_step(6)
      end

      def process_generate
        begin
          result = generate_roof
          if result
            UI.messagebox("Your #{ROOF_TYPES[@roof_type][:name]} has been created successfully!\\n\\nThe roof is grouped and ready to move or modify.")
          end
        rescue => e
          UI.messagebox("Error creating roof: #{e.message}")
        end
        nil  # End wizard
      end

      def show_step(step)
        case step
        when 1 then show_face_selection
        when 2 then show_roof_type_selection
        when 3 then show_ridge_placement
        when 4 then show_pitch_selection
        when 5 then show_details_selection
        when 6 then show_confirmation
        end
      end

      def show_face_selection
        result = ProRoof::Dialogs::FacePicker.show(
          'Step 1: Select Floor or Footprint',
          'Choose the flat surface where your roof will sit. This is usually a floor, slab, or building footprint.'
        )

        if result
          process_face_selection(result)
        else
          nil  # Cancelled
        end
      end

      def show_roof_type_selection
        dialog = create_dialog('Step 2: Choose Roof Type', 700, 550)
        html = build_roof_type_html
        dialog.set_html(html)

        setup_callbacks(dialog)
        dialog.show
      end

      def show_ridge_placement
        dialog = create_dialog('Step 3: Ridge Position', 600, 400)

        ridge_auto = @ridge_auto
        ridge_html = build_ridge_placement_html

        dialog.set_html(ridge_html)

        dialog.add_action_callback('selectOption') do |action_context, option|
          if option == 'auto'
            process_ridge_placement({ auto_ridge: true })
            dialog.close
          elsif option == 'manual'
            # Switch to manual ridge picking mode
            dialog.close
            enable_manual_ridge_picking
          elsif option == 'back'
            dialog.close
            @current_step = 2
            show_step(2)
          end
        end

        dialog.show
      end

      def enable_manual_ridge_picking
        UI.messagebox('Click two points in the viewport to define the ridge line, then press Enter.')
        Sketchup.active_model.select_tool(ProRoof::RidgePickTool.new { |points|
          @ridge_points = points
          @ridge_auto = false
          show_step(4)
        })
      end

      def show_pitch_selection
        dialog = create_dialog('Step 4: Set Roof Pitch', 600, 500)
        html = build_pitch_html
        dialog.set_html(html)

        dialog.add_action_callback('selectPitch') do |action_context, data|
          process_pitch_data(dialog, data)
        end

        dialog.add_action_callback('goBack') do |action_context|
          dialog.close
          @current_step = 3
          show_step(3)
        end

        dialog.show
      end

      def process_pitch_data(dialog, data)
        parsed = JSON.parse(data) rescue {}

        case parsed['type']
        when 'preset'
          @pitch = parsed['value'].to_f
        when 'degrees'
          @pitch = parsed['value'].to_f
        when 'ratio'
          @pitch = ProRoof::GeomHelpers.parse_pitch(parsed['value'])
        when 'height'
          @pitch = ProRoof::GeomHelpers.parse_pitch("^#{parsed['value']}", 3000)
        end

        @pitch = 30.0 if @pitch.nil? || @pitch <= 0 || @pitch >= 90
        dialog.close
        @current_step = 5
        show_step(5)
      end

      def show_details_selection
        dialog = create_dialog('Step 5: Eaves & Details', 600, 550)
        html = build_details_html
        dialog.set_html(html)

        dialog.add_action_callback('selectDetails') do |action_context, data|
          parsed = JSON.parse(data) rescue {}

          @overhang = parsed['overhang'].to_l
          @fascia = parsed['fascia'].to_l
          @soffit = parsed['soffit'].to_l
          @cap = parsed['cap'].to_l

          dialog.close
          @current_step = 6
          show_step(6)
        end

        dialog.add_action_callback('goBack') do |action_context|
          dialog.close
          @current_step = 4
          show_step(4)
        end

        dialog.show
      end

      def show_confirmation
        dialog = create_dialog('Step 6: Review & Generate', 650, 600)
        html = build_confirmation_html
        dialog.set_html(html)

        dialog.add_action_callback('generate') do |action_context|
          dialog.close
          process_generate
        end

        dialog.add_action_callback('goBack') do |action_context|
          dialog.close
          @current_step = 5
          show_step(5)
        end

        dialog.add_action_callback('startOver') do |action_context|
          dialog.close
          @current_step = 0
          run  # Restart wizard
        end

        dialog.show
      end

      def generate_roof
        model = Sketchup.active_model
        face = @selected_face
        boundary = ProRoof::FaceHelpers.boundary_points(face)

        # Auto-calculate ridge if needed
        if @ridge_auto
          @ridge_points = calculate_auto_ridge(boundary)
        end

        model.start_operation('ProRoof: Generate Roof', true)

        begin
          roof_group = model.active_entities.add_group
          roof_ents = roof_group.entities

          # Generate based on roof type
          case @roof_type
          when :hip
            data = ProRoof::Geometry::RidgeCalculator.hip(
              boundary, @ridge_points[0], @ridge_points[1],
              @pitch, @overhang
            )
            create_faces(roof_ents, data[:faces])

          when :gable
            data = ProRoof::Geometry::RidgeCalculator.gable(
              boundary, @ridge_points[0], @ridge_points[1],
              @pitch, @overhang
            )
            create_faces(roof_ents, data[:faces])

          when :shed
            high_edge = @ridge_points[0]
            data = ProRoof::Geometry::RidgeCalculator.shed(
              boundary, high_edge, high_edge,
              @pitch, @overhang
            )
            create_faces(roof_ents, data[:faces])

          when :mansard
            data = ProRoof::Geometry::RidgeCalculator.mansard(
              boundary, @ridge_points[0], @ridge_points[1],
              @mansard_lower_pitch, @mansard_upper_pitch, @mansard_break_height, @overhang
            )
            create_faces(roof_ents, data[:lower_faces])
            create_faces(roof_ents, data[:upper_faces])
          end

          # Add extrusions
          add_extrusions(roof_ents, data[:eave] || boundary)

          # Cleanup
          ProRoof::EntityHelpers.cleanup(roof_ents)

          model.commit_operation
          true

        rescue => e
          model.abort_operation
          raise e
        end
      end

      def create_faces(entities, faces)
        faces.each do |pts|
          next unless pts && pts.length >= 3
          entities.add_face(*pts)
        end
      end

      def add_extrusions(entities, eave_pts)
        if @fascia > 0
          ProRoof::Geometry::Extrusions.generate_fascia(entities, eave_pts, @fascia)
        end
        if @soffit > 0
          ProRoof::Geometry::Extrusions.generate_soffit(entities, eave_pts, @soffit)
        end
        if @cap > 0
          ridge_pts = @ridge_points || []
          ProRoof::Geometry::Extrusions.generate_ridge_cap(entities, ridge_pts, @pitch, @cap)
        end
      end

      def calculate_auto_ridge(boundary)
        min_x = boundary.map(&:x).min
        max_x = boundary.map(&:x).max
        min_y = boundary.map(&:y).min
        max_y = boundary.map(&:y).max
        z = boundary.first.z

        dx = max_x - min_x
        dy = max_y - min_y

        if dx > dy
          # Ridge runs along Y axis
          [
            Geom::Point3d.new(min_x + dx * 0.3, (min_y + max_y) / 2.0, z),
            Geom::Point3d.new(max_x - dx * 0.3, (min_y + max_y) / 2.0, z)
          ]
        else
          # Ridge runs along X axis
          [
            Geom::Point3d.new((min_x + max_x) / 2.0, min_y + dy * 0.3, z),
            Geom::Point3d.new((min_x + max_x) / 2.0, max_y - dy * 0.3, z)
          ]
        end
      end

      def create_dialog(title, width, height)
        UI::HtmlDialog.new(
          width: width,
          height: height,
          left: 150,
          top: 150,
          preferences_key: 'ProRoof_Wizard',
          scrollable: false,
          resizable: false
        ).tap do |d|
          d.title = title
          d.set_url('about:blank')
        end
      end

      def setup_callbacks(dialog)
        dialog.add_action_callback('selectRoofType') do |action_context, roof_type|
          process_roof_type({ roof_type: roof_type })
          dialog.close
        end

        dialog.add_action_callback('goBack') do |action_context|
          dialog.close
          @current_step = 1
          show_step(1)
        end

        dialog.add_action_callback('cancel') do |action_context|
          dialog.close
          nil
        end
      end

      # HTML Builders
      def build_roof_type_html
        <<~HTML
          <!DOCTYPE html>
          <html>
          <head>
            <style>
              * { box-sizing: border-box; margin: 0; padding: 0; }
              body {
                font-family: 'Segoe UI', Arial, sans-serif;
                background: linear-gradient(135deg, #f5f7fa 0%, #c3cfe2 100%);
                min-height: 100vh;
                padding: 20px;
              }
              .container { max-width: 650px; margin: 0 auto; }
              .header {
                background: linear-gradient(135deg, #2E86AB 0%, #1B4965 100%);
                color: white;
                padding: 20px 25px;
                border-radius: 12px 12px 0 0;
              }
              .header h1 { font-size: 20px; margin-bottom: 5px; }
              .header p { opacity: 0.9; font-size: 13px; }
              .step-indicator {
                background: white;
                padding: 15px 25px;
                border-bottom: 1px solid #eee;
                font-size: 12px;
                color: #888;
              }
              .step-indicator span { color: #2E86AB; font-weight: bold; }
              .roof-grid {
                display: grid;
                grid-template-columns: 1fr 1fr;
                gap: 15px;
                padding: 20px;
                background: white;
              }
              .roof-option {
                border: 3px solid #e0e0e0;
                border-radius: 12px;
                padding: 20px;
                cursor: pointer;
                transition: all 0.3s;
                text-align: center;
              }
              .roof-option:hover {
                border-color: #2E86AB;
                transform: translateY(-3px);
                box-shadow: 0 8px 25px rgba(46,134,171,0.2);
              }
              .roof-option.selected {
                border-color: #28a745;
                background: #f0fff4;
              }
              .roof-icon {
                width: 80px;
                height: 60px;
                margin: 0 auto 15px;
                display: flex;
                align-items: center;
                justify-content: center;
              }
              .roof-icon svg { width: 100%; height: 100%; }
              .roof-name {
                font-size: 16px;
                font-weight: 700;
                color: #333;
                margin-bottom: 8px;
              }
              .roof-desc {
                font-size: 12px;
                color: #777;
                line-height: 1.4;
              }
              .buttons {
                background: white;
                padding: 20px;
                border-radius: 0 0 12px 12px;
                display: flex;
                gap: 10px;
              }
              .btn {
                padding: 12px 24px;
                border: none;
                border-radius: 8px;
                font-size: 14px;
                font-weight: 600;
                cursor: pointer;
              }
              .btn-back {
                background: #f0f0f0;
                color: #666;
              }
              .btn-back:hover { background: #e0e0e0; }
            </style>
          </head>
          <body>
            <div class="container">
              <div class="header">
                <h1>Step 2: Choose Your Roof Type</h1>
                <p>Select the style of roof you want to create.</p>
              </div>
              <div class="step-indicator">
                Step <span>2</span> of 6: Roof Type Selection
              </div>
              <div class="roof-grid">
                <div class="roof-option" onclick="selectRoof('hip')">
                  <div class="roof-icon">
                    <svg viewBox="0 0 80 60">
                      <polygon points="40,5 75,30 40,45 5,30" fill="#2E86AB" stroke="#1B4965" stroke-width="2"/>
                      <polygon points="5,30 40,45 40,55 5,40" fill="#1B4965"/>
                      <polygon points="75,30 40,45 40,55 75,40" fill="#A9D6E5"/>
                    </svg>
                  </div>
                  <div class="roof-name">Hip Roof</div>
                  <div class="roof-desc">All four sides slope down to a central point. Very stable.</div>
                </div>
                <div class="roof-option" onclick="selectRoof('gable')">
                  <div class="roof-icon">
                    <svg viewBox="0 0 80 60">
                      <polygon points="5,30 75,30 40,5" fill="#E07A5F" stroke="#BC4749" stroke-width="2"/>
                      <rect x="5" y="30" width="70" height="25" fill="#F4D1AE" stroke="#BC4749" stroke-width="1"/>
                      <line x1="40" y1="5" x2="40" y2="55" stroke="#BC4749" stroke-width="2"/>
                    </svg>
                  </div>
                  <div class="roof-name">Gable Roof</div>
                  <div class="roof-desc">Two slopes meeting at a ridge. Classic house shape.</div>
                </div>
                <div class="roof-option" onclick="selectRoof('mansard')">
                  <div class="roof-icon">
                    <svg viewBox="0 0 80 60">
                      <rect x="5" y="15" width="70" height="12" fill="#7B2D8E" stroke="#5A189A" stroke-width="2"/>
                      <polygon points="5,27 75,27 40,5" fill="#5A189A" stroke="#5A189A" stroke-width="1"/>
                      <rect x="5" y="27" width="70" height="28" fill="#E0AAFF" stroke="#5A189A" stroke-width="1"/>
                    </svg>
                  </div>
                  <div class="roof-name">Mansard Roof</div>
                  <div class="roof-desc">Two-stage with steep lower slopes. Adds usable space.</div>
                </div>
                <div class="roof-option" onclick="selectRoof('shed')">
                  <div class="roof-icon">
                    <svg viewBox="0 0 80 60">
                      <polygon points="5,15 75,35 75,55 5,55" fill="#52B788" stroke="#2D6A4F" stroke-width="2"/>
                      <line x1="10" y1="50" x2="70" y2="38" stroke="#95D5B2" stroke-width="2" stroke-dasharray="4,2"/>
                    </svg>
                  </div>
                  <div class="roof-name">Shed Roof</div>
                  <div class="roof-desc">Single slope. Modern and simple design.</div>
                </div>
              </div>
              <div class="buttons">
                <button class="btn btn-back" onclick="goBack()">&#8592; Back</button>
              </div>
            </div>
            <script>
              function selectRoof(type) {
                if (window.sketchup && window.sketchup.selectRoofType) {
                  window.sketchup.selectRoofType(type);
                }
              }
              function goBack() {
                if (window.sketchup && window.sketchup.goBack) {
                  window.sketchup.goBack();
                }
              }
            </script>
          </body>
          </html>
        HTML
      end

      def build_ridge_placement_html
        <<~HTML
          <!DOCTYPE html>
          <html>
          <head>
            <style>
              * { box-sizing: border-box; margin: 0; padding: 0; }
              body {
                font-family: 'Segoe UI', Arial, sans-serif;
                background: #f5f5f5;
                padding: 25px;
              }
              .header {
                background: linear-gradient(135deg, #2E86AB 0%, #1B4965 100%);
                color: white;
                padding: 20px;
                border-radius: 12px 12px 0 0;
              }
              .header h1 { font-size: 18px; margin-bottom: 5px; }
              .header p { opacity: 0.9; font-size: 13px; }
              .options {
                background: white;
                padding: 20px;
              }
              .option {
                border: 2px solid #e0e0e0;
                border-radius: 10px;
                padding: 20px;
                margin-bottom: 15px;
                cursor: pointer;
                transition: all 0.2s;
              }
              .option:hover {
                border-color: #2E86AB;
                background: #f8f9fa;
              }
              .option h3 {
                font-size: 16px;
                color: #333;
                margin-bottom: 5px;
              }
              .option p {
                font-size: 13px;
                color: #777;
              }
              .option.recommended {
                border-color: #28a745;
                background: #f0fff4;
              }
              .option.recommended h3::after {
                content: ' RECOMMENDED';
                color: #28a745;
                font-size: 11px;
              }
              .buttons {
                background: white;
                padding: 20px;
                border-radius: 0 0 12px 12px;
                display: flex;
                gap: 10px;
              }
              .btn {
                padding: 12px 20px;
                border: none;
                border-radius: 8px;
                font-size: 14px;
                font-weight: 600;
                cursor: pointer;
              }
              .btn-primary {
                background: linear-gradient(135deg, #28a745 0%, #1e7e34 100%);
                color: white;
                flex: 1;
              }
              .btn-secondary {
                background: #f0f0f0;
                color: #666;
              }
            </style>
          </head>
          <body>
            <div class="header">
              <h1>Step 3: Ridge Position</h1>
              <p>Where should the roof ridge (highest point) be located?</p>
            </div>
            <div class="options">
              <div class="option recommended" onclick="selectOption('auto')">
                <h3>Automatic Placement</h3>
                <p>Let the plugin calculate the best ridge position automatically based on your building shape. Best for beginners.</p>
              </div>
              <div class="option" onclick="selectOption('manual')">
                <h3>Manual Placement</h3>
                <p>Click two points in the viewport to manually define where the ridge line should be. For advanced users.</p>
              </div>
            </div>
            <div class="buttons">
              <button class="btn btn-secondary" onclick="selectOption('back')">&#8592; Back</button>
            </div>
            <script>
              function selectOption(opt) {
                if (window.sketchup && window.sketchup.selectOption) {
                  window.sketchup.selectOption(opt);
                }
              }
            </script>
          </body>
          </html>
        HTML
      end

      def build_pitch_html
        presets = DEFAULTS[:pitch_presets].map { |p|
          %Q{<button class="preset-btn" onclick="selectPreset(this, #{p[:value]})">#{p[:label]}</button>}
        }.join

        <<~HTML
          <!DOCTYPE html>
          <html>
          <head>
            <style>
              * { box-sizing: border-box; margin: 0; padding: 0; }
              body {
                font-family: 'Segoe UI', Arial, sans-serif;
                background: #f5f5f5;
                padding: 25px;
              }
              .header {
                background: linear-gradient(135deg, #2E86AB 0%, #1B4965 100%);
                color: white;
                padding: 20px;
                border-radius: 12px 12px 0 0;
              }
              .header h1 { font-size: 18px; margin-bottom: 5px; }
              .content {
                background: white;
                padding: 25px;
              }
              .section {
                margin-bottom: 25px;
              }
              .section h3 {
                font-size: 14px;
                color: #333;
                margin-bottom: 10px;
              }
              .presets {
                display: flex;
                flex-wrap: wrap;
                gap: 10px;
              }
              .preset-btn {
                padding: 10px 16px;
                border: 2px solid #e0e0e0;
                border-radius: 8px;
                background: white;
                cursor: pointer;
                font-size: 13px;
                transition: all 0.2s;
              }
              .preset-btn:hover {
                border-color: #2E86AB;
                background: #f0f7fa;
              }
              .preset-btn.selected {
                border-color: #2E86AB;
                background: #2E86AB;
                color: white;
              }
              .input-group {
                display: flex;
                gap: 15px;
                align-items: center;
              }
              .input-group label {
                font-size: 13px;
                color: #666;
                white-space: nowrap;
              }
              .input-group input {
                padding: 10px 12px;
                border: 2px solid #e0e0e0;
                border-radius: 8px;
                font-size: 14px;
                width: 100px;
              }
              .input-group input:focus {
                outline: none;
                border-color: #2E86AB;
              }
              .preview-box {
                background: #f8f9fa;
                border-radius: 10px;
                padding: 20px;
                text-align: center;
              }
              .preview-angle {
                font-size: 48px;
                font-weight: bold;
                color: #2E86AB;
              }
              .preview-label {
                font-size: 12px;
                color: #888;
                margin-top: 5px;
              }
              .buttons {
                background: white;
                padding: 20px;
                border-radius: 0 0 12px 12px;
                display: flex;
                gap: 10px;
              }
              .btn {
                padding: 12px 20px;
                border: none;
                border-radius: 8px;
                font-size: 14px;
                font-weight: 600;
                cursor: pointer;
              }
              .btn-primary {
                background: linear-gradient(135deg, #28a745 0%, #1e7e34 100%);
                color: white;
                flex: 1;
              }
              .btn-secondary {
                background: #f0f0f0;
                color: #666;
              }
            </style>
          </head>
          <body>
            <div class="header">
              <h1>Step 4: Set Roof Pitch</h1>
              <p>Choose how steep you want your roof to be.</p>
            </div>
            <div class="content">
              <div class="section">
                <h3>Quick Presets</h3>
                <div class="presets">
                  #{presets}
                </div>
              </div>
              <div class="section">
                <h3>Or Enter Custom Value</h3>
                <div class="input-group">
                  <label>Degrees:</label>
                  <input type="number" id="degreesInput" min="1" max="89" value="30" placeholder="1-89">
                  <span>°</span>
                </div>
              </div>
              <div class="section">
                <h3>Preview</h3>
                <div class="preview-box">
                  <div class="preview-angle" id="previewAngle">30°</div>
                  <div class="preview-label">Slope Angle</div>
                </div>
              </div>
            </div>
            <div class="buttons">
              <button class="btn btn-secondary" onclick="goBack()">&#8592; Back</button>
              <button class="btn btn-primary" onclick="continueToNext()">Continue &#8594;</button>
            </div>
            <script>
              let currentPitch = 30;
              
              function selectPreset(button, value) {
                currentPitch = value;
                document.getElementById('degreesInput').value = value;
                document.getElementById('previewAngle').textContent = value + '°';
                document.querySelectorAll('.preset-btn').forEach(btn => btn.classList.remove('selected'));
                button.classList.add('selected');
              }
              
              function updatePreview() {
                const val = parseFloat(document.getElementById('degreesInput').value);
                if (val > 0 && val < 90) {
                  currentPitch = val;
                  document.getElementById('previewAngle').textContent = val + '°';
                }
              }
              
              document.getElementById('degreesInput').addEventListener('change', updatePreview);
              
              function continueToNext() {
                const data = JSON.stringify({ type: 'degrees', value: currentPitch });
                if (window.sketchup && window.sketchup.selectPitch) {
                  window.sketchup.selectPitch(data);
                }
              }
              
              function goBack() {
                if (window.sketchup && window.sketchup.goBack) {
                  window.sketchup.goBack();
                }
              }
            </script>
          </body>
          </html>
        HTML
      end

      def build_details_html
        <<~HTML
          <!DOCTYPE html>
          <html>
          <head>
            <style>
              * { box-sizing: border-box; margin: 0; padding: 0; }
              body {
                font-family: 'Segoe UI', Arial, sans-serif;
                background: #f5f5f5;
                padding: 25px;
              }
              .header {
                background: linear-gradient(135deg, #2E86AB 0%, #1B4965 100%);
                color: white;
                padding: 20px;
                border-radius: 12px 12px 0 0;
              }
              .header h1 { font-size: 18px; margin-bottom: 5px; }
              .header p { opacity: 0.9; font-size: 13px; }
              .content {
                background: white;
                padding: 25px;
              }
              .detail-row {
                display: flex;
                align-items: center;
                padding: 15px 0;
                border-bottom: 1px solid #eee;
              }
              .detail-row:last-child { border-bottom: none; }
              .detail-icon {
                width: 40px;
                height: 40px;
                background: #f0f7fa;
                border-radius: 8px;
                display: flex;
                align-items: center;
                justify-content: center;
                margin-right: 15px;
                font-size: 20px;
              }
              .detail-info { flex: 1; }
              .detail-name {
                font-weight: 600;
                font-size: 14px;
                color: #333;
              }
              .detail-desc {
                font-size: 12px;
                color: #888;
              }
              .detail-input {
                display: flex;
                align-items: center;
                gap: 5px;
              }
              .detail-input input {
                width: 80px;
                padding: 8px 10px;
                border: 2px solid #e0e0e0;
                border-radius: 6px;
                font-size: 14px;
                text-align: right;
              }
              .detail-input span {
                font-size: 13px;
                color: #666;
              }
              .toggle {
                width: 50px;
                height: 26px;
                background: #ddd;
                border-radius: 13px;
                position: relative;
                cursor: pointer;
                transition: background 0.2s;
              }
              .toggle.active { background: #28a745; }
              .toggle::after {
                content: '';
                width: 22px;
                height: 22px;
                background: white;
                border-radius: 50%;
                position: absolute;
                top: 2px;
                left: 2px;
                transition: left 0.2s;
              }
              .toggle.active::after { left: 26px; }
              .buttons {
                background: white;
                padding: 20px;
                border-radius: 0 0 12px 12px;
                display: flex;
                gap: 10px;
              }
              .btn {
                padding: 12px 20px;
                border: none;
                border-radius: 8px;
                font-size: 14px;
                font-weight: 600;
                cursor: pointer;
              }
              .btn-primary {
                background: linear-gradient(135deg, #28a745 0%, #1e7e34 100%);
                color: white;
                flex: 1;
              }
              .btn-secondary {
                background: #f0f0f0;
                color: #666;
              }
            </style>
          </head>
          <body>
            <div class="header">
              <h1>Step 5: Eaves & Details</h1>
              <p>Set the overhang, fascia, and soffit details for your roof.</p>
            </div>
            <div class="content">
              <div class="detail-row">
                <div class="detail-icon">&#8594;</div>
                <div class="detail-info">
                  <div class="detail-name">Eaves Overhang</div>
                  <div class="detail-desc">How far the roof extends past the wall</div>
                </div>
                <div class="detail-input">
                  <input type="number" id="overhang" value="300" min="0">
                  <span>mm</span>
                </div>
              </div>
              <div class="detail-row">
                <div class="detail-icon">&#9474;</div>
                <div class="detail-info">
                  <div class="detail-name">Fascia Board</div>
                  <div class="detail-desc">Vertical board along the eaves edge</div>
                </div>
                <div class="detail-input">
                  <input type="number" id="fascia" value="150" min="0">
                  <span>mm</span>
                </div>
              </div>
              <div class="detail-row">
                <div class="detail-icon">&#9532;</div>
                <div class="detail-info">
                  <div class="detail-name">Soffit</div>
                  <div class="detail-desc">Horizontal panel under the eaves</div>
                </div>
                <div class="detail-input">
                  <input type="number" id="soffit" value="400" min="0">
                  <span>mm</span>
                </div>
              </div>
              <div class="detail-row">
                <div class="detail-icon">&#9651;</div>
                <div class="detail-info">
                  <div class="detail-name">Ridge Cap</div>
                  <div class="detail-desc">Covering along the roof ridge line</div>
                </div>
                <div class="detail-input">
                  <input type="number" id="cap" value="100" min="0">
                  <span>mm</span>
                </div>
              </div>
            </div>
            <div class="buttons">
              <button class="btn btn-secondary" onclick="goBack()">&#8592; Back</button>
              <button class="btn btn-primary" onclick="continueToNext()">Continue &#8594;</button>
            </div>
            <script>
              function continueToNext() {
                const data = JSON.stringify({
                  overhang: parseFloat(document.getElementById('overhang').value) || 300,
                  fascia: parseFloat(document.getElementById('fascia').value) || 150,
                  soffit: parseFloat(document.getElementById('soffit').value) || 400,
                  cap: parseFloat(document.getElementById('cap').value) || 100
                });
                if (window.sketchup && window.sketchup.selectDetails) {
                  window.sketchup.selectDetails(data);
                }
              }
              function goBack() {
                if (window.sketchup && window.sketchup.goBack) {
                  window.sketchup.goBack();
                }
              }
            </script>
          </body>
          </html>
        HTML
      end

      def build_confirmation_html
        roof_name = ROOF_TYPES[@roof_type][:name]
        pitch_display = "#{@pitch.round(1)}°"
        overhang_display = format_length(@overhang)
        fascia_display = @fascia > 0 ? format_length(@fascia) : 'None'
        soffit_display = @soffit > 0 ? format_length(@soffit) : 'None'
        cap_display = @cap > 0 ? format_length(@cap) : 'None'

        <<~HTML
          <!DOCTYPE html>
          <html>
          <head>
            <style>
              * { box-sizing: border-box; margin: 0; padding: 0; }
              body {
                font-family: 'Segoe UI', Arial, sans-serif;
                background: linear-gradient(135deg, #f0fff4 0%, #e8f5e9 100%);
                padding: 25px;
              }
              .header {
                background: linear-gradient(135deg, #28a745 0%, #1e7e34 100%);
                color: white;
                padding: 25px;
                border-radius: 12px 12px 0 0;
                text-align: center;
              }
              .header h1 { font-size: 22px; margin-bottom: 5px; }
              .header p { opacity: 0.9; font-size: 14px; }
              .summary {
                background: white;
                padding: 25px;
              }
              .summary-title {
                font-size: 16px;
                font-weight: 600;
                color: #333;
                margin-bottom: 20px;
                padding-bottom: 10px;
                border-bottom: 2px solid #28a745;
              }
              .summary-row {
                display: flex;
                justify-content: space-between;
                padding: 12px 0;
                border-bottom: 1px solid #eee;
              }
              .summary-row:last-child { border-bottom: none; }
              .summary-label {
                font-size: 14px;
                color: #666;
              }
              .summary-value {
                font-size: 14px;
                font-weight: 600;
                color: #333;
              }
              .preview {
                background: #f8f9fa;
                border-radius: 10px;
                padding: 20px;
                text-align: center;
                margin: 20px 0;
              }
              .preview-text {
                font-size: 14px;
                color: #666;
              }
              .buttons {
                background: white;
                padding: 20px;
                border-radius: 0 0 12px 12px;
                display: flex;
                flex-direction: column;
                gap: 10px;
              }
              .btn {
                padding: 14px 24px;
                border: none;
                border-radius: 8px;
                font-size: 15px;
                font-weight: 600;
                cursor: pointer;
              }
              .btn-generate {
                background: linear-gradient(135deg, #28a745 0%, #1e7e34 100%);
                color: white;
              }
              .btn-generate:hover { background: linear-gradient(135deg, #218838 0%, #155724 100%); }
              .btn-secondary {
                background: #f0f0f0;
                color: #666;
              }
            </style>
          </head>
          <body>
            <div class="header">
              <h1>Step 6: Review & Generate</h1>
              <p>Review your settings and create your roof!</p>
            </div>
            <div class="summary">
              <div class="summary-title">&#128203; Your Roof Settings</div>
              <div class="summary-row">
                <span class="summary-label">Roof Type</span>
                <span class="summary-value">#{roof_name}</span>
              </div>
              <div class="summary-row">
                <span class="summary-label">Pitch Angle</span>
                <span class="summary-value">#{pitch_display}</span>
              </div>
              <div class="summary-row">
                <span class="summary-label">Eaves Overhang</span>
                <span class="summary-value">#{overhang_display}</span>
              </div>
              <div class="summary-row">
                <span class="summary-label">Fascia Board</span>
                <span class="summary-value">#{fascia_display}</span>
              </div>
              <div class="summary-row">
                <span class="summary-label">Soffit</span>
                <span class="summary-value">#{soffit_display}</span>
              </div>
              <div class="summary-row">
                <span class="summary-label">Ridge Cap</span>
                <span class="summary-value">#{cap_display}</span>
              </div>
              <div class="preview">
                <p class="preview-text">Ready to create your #{roof_name.downcase}!</p>
              </div>
            </div>
            <div class="buttons">
              <button class="btn btn-generate" onclick="generate()">&#127968; Generate Roof</button>
              <button class="btn btn-secondary" onclick="goBack()">&#8592; Back to Edit</button>
              <button class="btn btn-secondary" onclick="startOver()">&#8634; Start Over</button>
            </div>
            <script>
              function generate() {
                if (window.sketchup && window.sketchup.generate) {
                  window.sketchup.generate();
                }
              }
              function goBack() {
                if (window.sketchup && window.sketchup.goBack) {
                  window.sketchup.goBack();
                }
              }
              function startOver() {
                if (window.sketchup && window.sketchup.startOver) {
                  window.sketchup.startOver();
                }
              }
            </script>
          </body>
          </html>
        HTML
      end

      def format_length(length)
        return 'None' if length.nil? || length <= 0
        length_l = length.to_l
        unit = Sketchup.active_model.options['UnitsOptions']['LengthUnit']
        case unit
        when 0 then "#{length_l.round(1)} in"
        when 1 then "#{length_l.round(2)} ft"
        when 2 then "#{length_l.round(0)} mm"
        when 3 then "#{length_l.round(1)} cm"
        when 4 then "#{length_l.round(3)} m"
        else "#{length_l.round(1)}"
        end
      end

    end
  end
end
