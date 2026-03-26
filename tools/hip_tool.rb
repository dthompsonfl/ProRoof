# hip_tool.rb - Interactive hip roof tool
module ProRoof
  class HipTool < BaseTool

    def prompt_for_state(state)
      case state
      when 0 then 'ProRoof Hip: Pick horizontal face for roof base...'
      when 1 then 'ProRoof Hip: Pick ridge start and end points. Press Enter to generate.'
      else 'ProRoof Hip: Ready'
      end
    end

    def can_generate?
      @state >= 1 && @face_ip && @ridge_ips.length >= 2
    end

    def generate_roof
      return unless @face_ip && @face_ip.face

      # Show details dialog
      details = ProRoof::Dialogs::OverhangDialog.show
      return unless details

      @overhang = details[:overhang]
      @fascia = details[:fascia]
      @soffit = details[:soffit]
      @cap = details[:cap]

      model = Sketchup.active_model
      model.start_operation('ProRoof: Generate Hip Roof', true)

      begin
        face = @face_ip.face
        boundary = ProRoof::FaceHelpers.boundary_points(face)
        ridge_pts = get_ridge_points

        # Auto-calculate ridge if user only picked one point
        if ridge_pts.length < 2
          ridge_pts = auto_ridge(boundary)
        end

        # Create roof group
        roof_group = model.active_entities.add_group
        roof_ents = roof_group.entities

        # Calculate geometry
        data = ProRoof::Geometry::RidgeCalculator.hip(
          boundary, ridge_pts[0], ridge_pts[1], @pitch, @overhang
        )

        # Create faces
        data[:faces].each do |face_pts|
          next if face_pts.length < 3
          roof_ents.add_face(*face_pts)
        end

        # Extrusions
        if @fascia > 0
          ProRoof::Geometry::Extrusions.generate_fascia(roof_ents, data[:eave], @fascia)
        end
        if @soffit > 0
          ProRoof::Geometry::Extrusions.generate_soffit(roof_ents, data[:eave], @soffit)
        end
        if @cap > 0
          ProRoof::Geometry::Extrusions.generate_ridge_cap(roof_ents, data[:ridge], @pitch, @cap)
        end

        ProRoof::EntityHelpers.cleanup(roof_ents)

        model.commit_operation
        Sketchup.set_status_text('ProRoof: Hip roof generated.', SB_PROMPT)

      rescue => e
        model.abort_operation
        UI.messagebox("Hip roof generation failed: #{e.message}\n#{e.backtrace.first}")
      end

      reset
    end

    private

    def auto_ridge(boundary)
      min_x = boundary.map(&:x).min
      max_x = boundary.map(&:x).max
      min_y = boundary.map(&:y).min
      max_y = boundary.map(&:y).max
      z = boundary.first.z

      dx = max_x - min_x
      dy = max_y - min_y

      if dx > dy
        [Geom::Point3d.new(min_x + dx * 0.25, (min_y + max_y) / 2.0, z),
         Geom::Point3d.new(max_x - dx * 0.25, (min_y + max_y) / 2.0, z)]
      else
        [Geom::Point3d.new((min_x + max_x) / 2.0, min_y + dy * 0.25, z),
         Geom::Point3d.new((min_x + max_x) / 2.0, max_y - dy * 0.25, z)]
      end
    end

  end
end
