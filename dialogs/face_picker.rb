# face_picker.rb - Face selection dialog with highlighting
# Allows user to select a horizontal face from list or by clicking in viewport
module ProRoof
  module Dialogs
    module FacePicker

      # Configuration
      HIGHLIGHT_COLOR = [255, 200, 0, 180].freeze  # Yellow highlight
      HIGHLIGHT_EDGE_COLOR = [255, 150, 0, 255].freeze

      # Show face picker dialog
      # @param title [String] Dialog title
      # @param instruction [String] Instruction text
      # @return [Hash, nil] { face: Sketchup::Face, entity_id: Integer } or nil if cancelled
      def self.show(title = 'Select a Face', instruction = 'Select the floor or footprint face for your roof:')
        dialog = create_dialog(title, instruction)
        selected_face = nil
        selected_entity_id = nil
        highlighted_face = nil

        # Collect all horizontal faces
        faces = collect_horizontal_faces

        if faces.empty?
          UI.messagebox('No horizontal faces found in the model. Please draw a floor or footprint first.')
          return nil
        end

        # Build face list HTML
        selected_face = faces.first
        selected_entity_id = selected_face.entityID
        highlighted_face = selected_face
        face_list_html = build_face_list(faces, selected_entity_id)

        # Set initial HTML
        dialog.set_html(build_html(face_list_html, instruction, selected_entity_id))

        # Setup callback
        dialog.add_action_callback('selectFace') do |action_context, entity_id|
          entity_id = entity_id.to_i
          face = find_face_by_entity_id(faces, entity_id)

          if face
            selected_entity_id = entity_id
            # Highlight the selected face
            highlight_face(face)
            highlighted_face = face
            dialog.execute_script("highlightFace(#{entity_id});")
          end
        end

        dialog.add_action_callback('confirmSelection') do |action_context|
          if highlighted_face
            selected_face = highlighted_face
          end
          dialog.close
        end

        dialog.add_action_callback('cancelSelection') do |action_context|
          selected_face = nil
          dialog.close
        end

        dialog.add_action_callback('enableViewportSelection') do |action_context|
          # Enable viewport picking mode
          enable_viewport_picking(dialog, faces)
        end

        dialog.add_action_callback('refreshFaces') do |action_context|
          # Re-scan for faces
          faces = collect_horizontal_faces
          selected_face = faces.first
          selected_entity_id = selected_face ? selected_face.entityID : nil
          highlighted_face = selected_face
          face_list_html = build_face_list(faces, selected_entity_id)
          dialog.execute_script("updateFaceList(#{face_list_html.dump}, #{selected_entity_id || 'null'});")
        end

        dialog.show_modal

        # Cleanup highlight
        Sketchup.active_model.active_view.invalidate if highlighted_face

        return nil unless selected_face

        { face: selected_face, entity_id: selected_entity_id }
      end

      private

      def self.create_dialog(title, instruction)
        UI::HtmlDialog.new(
          width: 500,
          height: 600,
          left: 100,
          top: 100,
          preferences_key: 'ProRoof_FacePicker',
          scrollable: true,
          resizable: true
        ).tap do |dialog|
          dialog.title = title
          dialog.set_url('about:blank')
        end
      end

      def self.collect_horizontal_faces
        model = Sketchup.active_model
        faces = []

        # Collect from the current editing context only so coordinates match generation.
        collect_faces_from_entities(model.active_entities, faces)
        faces.uniq(&:entityID).sort_by { |f| f.area }.reverse
      end

      def self.collect_faces_from_entities(entities, faces)
        entities.each do |entity|
          if entity.is_a?(Sketchup::Face)
            faces << entity if is_horizontal?(entity)
          end
        end
      end

      def self.is_horizontal?(face)
        face.normal.z.abs > 0.95  # Normal is nearly vertical (face is horizontal)
      end

      def self.find_face_by_entity_id(faces, entity_id)
        faces.find { |f| f.entityID == entity_id }
      end

      def self.highlight_face(face)
        Sketchup.active_model.selection.clear
        Sketchup.active_model.selection.add(face) if face && face.valid?
        Sketchup.active_model.active_view.invalidate
      end

      def self.enable_viewport_picking(dialog, faces)
        # This would enable a temporary tool for viewport picking
        # For now, we rely on the face list
      end

      def self.build_face_list(faces, selected_entity_id = nil)
        html = '<ul class="face-list">'
        faces.each_with_index do |face, index|
          entity_id = face.entityID
          area = format_area(face.area)
          bounds = face.bounds
          dimensions = "#{bounds.width.to_l.round(0)} x #{bounds.depth.to_l.round(0)}"
          face_type = detect_face_type(face)
          css = entity_id == selected_entity_id ? 'face-item selected' : 'face-item'

          html << %Q{<li class="#{css}" data-entity-id="#{entity_id}" onclick="selectFace(#{entity_id})">}
          html << %Q{<div class="face-icon">#{get_face_icon(face_type)}</div>}
          html << %Q{<div class="face-info">}
          html << %Q{<div class="face-name">#{face_type}</div>}
          html << %Q{<div class="face-dims">#{dimensions} (#{area})</div>}
          html << %Q{</div>}
          html << %Q{<div class="face-check">&#10003;</div>}
          html << %Q{</li>}
        end
        html << '</ul>'
        html
      end

      def self.get_face_icon(type)
        case type
        when 'Rectangle' then '&#9632;'  # Square
        when 'L-Shape' then '&#10754;'  # L
        when 'T-Shape' then '&#10753;'  # T
        when 'Complex' then '&#11041;'   # Polygon
        else '&#9679;'  # Circle
        end
      end

      def self.detect_face_type(face)
        vertices = face.outer_loop.vertices
        case vertices.length
        when 3 then 'Triangle'
        when 4 then 'Rectangle'
        when 5 then 'Pentagon'
        when 6 then 'Hexagon'
        else 'Polygon'
        end
      end

      def self.format_area(area)
        area_l = area.to_l
        unit = Sketchup.active_model.options['UnitsOptions']['LengthUnit']
        case unit
        when 0 then "#{area_l.round(2)} sq in"
        when 1 then "#{area_l.round(2)} sq ft"
        when 2 then "#{area_l.round(0)} sq mm"
        when 3 then "#{area_l.round(1)} sq cm"
        when 4 then "#{area_l.round(3)} sq m"
        else "#{area_l.round(2)}"
        end
      end

      def self.build_html(face_list_html, instruction, selected_entity_id)
        <<~HTML
          <!DOCTYPE html>
          <html>
          <head>
            <style>
              * { box-sizing: border-box; margin: 0; padding: 0; }
              body {
                font-family: 'Segoe UI', Arial, sans-serif;
                background: #f5f5f5;
                padding: 20px;
                color: #333;
              }
              .header {
                background: linear-gradient(135deg, #2E86AB 0%, #1B4965 100%);
                color: white;
                padding: 20px;
                border-radius: 8px;
                margin-bottom: 20px;
              }
              .header h1 {
                font-size: 18px;
                margin-bottom: 8px;
              }
              .header p {
                font-size: 13px;
                opacity: 0.9;
                line-height: 1.4;
              }
              .instruction {
                background: #fff;
                padding: 15px;
                border-radius: 8px;
                margin-bottom: 15px;
                border-left: 4px solid #2E86AB;
                font-size: 14px;
              }
              .face-list {
                list-style: none;
                max-height: 280px;
                overflow-y: auto;
                background: white;
                border-radius: 8px;
                box-shadow: 0 2px 8px rgba(0,0,0,0.1);
              }
              .face-item {
                display: flex;
                align-items: center;
                padding: 12px 15px;
                border-bottom: 1px solid #eee;
                cursor: pointer;
                transition: background 0.2s;
              }
              .face-item:hover {
                background: #e8f4f8;
              }
              .face-item.selected {
                background: #d4edda;
                border-left: 4px solid #28a745;
              }
              .face-item.selected .face-check {
                opacity: 1;
                color: #28a745;
              }
              .face-icon {
                width: 40px;
                height: 40px;
                background: #f0f0f0;
                border-radius: 8px;
                display: flex;
                align-items: center;
                justify-content: center;
                font-size: 20px;
                margin-right: 12px;
                color: #666;
              }
              .face-info {
                flex: 1;
              }
              .face-name {
                font-weight: 600;
                font-size: 14px;
                color: #333;
              }
              .face-dims {
                font-size: 12px;
                color: #888;
                margin-top: 2px;
              }
              .face-check {
                opacity: 0;
                font-size: 18px;
                font-weight: bold;
                transition: opacity 0.2s;
              }
              .buttons {
                display: flex;
                gap: 10px;
                margin-top: 20px;
              }
              .btn {
                flex: 1;
                padding: 14px 20px;
                border: none;
                border-radius: 8px;
                font-size: 14px;
                font-weight: 600;
                cursor: pointer;
                transition: all 0.2s;
              }
              .btn-primary {
                background: linear-gradient(135deg, #28a745 0%, #1e7e34 100%);
                color: white;
              }
              .btn-primary:hover {
                background: linear-gradient(135deg, #218838 0%, #155724 100%);
                transform: translateY(-1px);
              }
              .btn-secondary {
                background: white;
                color: #666;
                border: 2px solid #ddd;
              }
              .btn-secondary:hover {
                background: #f8f9fa;
                border-color: #bbb;
              }
              .help-text {
                font-size: 11px;
                color: #888;
                text-align: center;
                margin-top: 15px;
              }
            </style>
          </head>
          <body>
            <div class="header">
              <h1>&#127968; Face Selection</h1>
              <p>Choose the flat surface where your roof will sit. The list below uses the current editing context.</p>
            </div>
            
            <div class="instruction">
              &#128204; <strong>Tip:</strong> #{instruction}
            </div>
            
            <div id="faceListContainer">
              #{face_list_html}
            </div>
            
            <div class="buttons">
              <button class="btn btn-secondary" onclick="cancelSelection()">Cancel</button>
              <button class="btn btn-primary" id="confirmBtn" onclick="confirmSelection()">Continue</button>
            </div>
            
             <p class="help-text">Can't find your face? Open the group you want to edit first, then run the wizard again.</p>
            
            <script>
              let selectedEntityId = #{selected_entity_id || 'null'};
              
              function applySelectedFace(entityId) {
                document.querySelectorAll('.face-item').forEach(item => {
                  item.classList.remove('selected');
                });

                const item = document.querySelector(`[data-entity-id="${entityId}"]`);
                if (item) {
                  item.classList.add('selected');
                  selectedEntityId = entityId;
                  document.getElementById('confirmBtn').disabled = false;
                }
              }

              function selectFace(entityId) {
                applySelectedFace(entityId);
                if (selectedEntityId !== null) {
                  if (window.sketchup && window.sketchup.selectFace) {
                    window.sketchup.selectFace(String(entityId));
                  }
                }
              }
              
              function confirmSelection() {
                if (selectedEntityId) {
                  if (window.sketchup && window.sketchup.confirmSelection) {
                    window.sketchup.confirmSelection(String(selectedEntityId));
                  }
                }
              }
              
              function cancelSelection() {
                if (window.sketchup && window.sketchup.cancelSelection) {
                  window.sketchup.cancelSelection();
                }
              }
              
              function updateFaceList(html, selectedId) {
                document.getElementById('faceListContainer').innerHTML = html;
                selectedEntityId = selectedId;
                document.getElementById('confirmBtn').disabled = selectedEntityId === null;
              }
              
              function highlightFace(entityId) {
                applySelectedFace(entityId);
              }
            </script>
          </body>
          </html>
        HTML
      end

    end
  end
end
