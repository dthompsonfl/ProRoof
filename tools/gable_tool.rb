# gable_tool.rb - Interactive gable roof tool
module ProRoof
  class GableTool < BaseTool

    def prompt_for_state(state)
      case state
      when 0 then 'ProRoof Gable: Pick horizontal face for roof base...'
      when 1 then 'ProRoof Gable: Pick ridge start and end points. Press Enter to generate.'
      else 'ProRoof Gable: Ready'
      end
    end

    def can_generate?
      @state >= 1 && @face_ip && @ridge_ips.length >= 2
    end

    def generate_roof
      return unless @face_ip && @face_ip.face

      details = ProRoof::Dialogs::OverhangDialog.show
      return unless details

      @overhang = details[:overhang]
      @fascia = details[:fascia]
      @soffit = details[:soffit]
      @cap = details[:cap]

      model = Sketchup.active_model
      model.start_operation('ProRoof: Generate Gable Roof', true)

      begin
        face = @face_ip.face
        boundary = ProRoof::FaceHelpers.boundary_points(face)
        ridge_pts = get_ridge_points

        if ridge_pts.length < 2
          ridge_pts = auto_gable_ridge(boundary)
        end

        roof_group = model.active_entities.add_group
        roof_ents = roof_group.entities

        data = ProRoof::Geometry::RidgeCalculator.gable(
          boundary, ridge_pts[0], ridge_pts[1], @pitch, @overhang
        )

        data[:faces].each do |face_pts|
          next if face_pts.length < 3
          roof_ents.add_face(*face_pts)
        end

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
        Sketchup.set_status_text('ProRoof: Gable roof generated.', SB_PROMPT)

      rescue => e
        model.abort_operation
        UI.messagebox("Gable roof generation failed: #{e.message}\n#{e.backtrace.first}")
      end

      reset
    end

    private

    def auto_gable_ridge(boundary)
      # Find shortest edges - these are the gable ends
      n = boundary.length
      edge_lengths = []
      n.times do |i|
        p1 = boundary[i]
        p2 = boundary[(i + 1) % n]
        edge_lengths << { idx: i, length: ProRoof::GeomHelpers.flat_length(p1, p2) }
      end

      sorted = edge_lengths.sort_by { |e| e[:length] }
      gable_idx = sorted.first[:idx]
      opp_idx = (gable_idx + n / 2) % n

      gable_mid = ProRoof::GeomHelpers.midpoint(boundary[gable_idx], boundary[(gable_idx + 1) % n])
      opp_mid = ProRoof::GeomHelpers.midpoint(boundary[opp_idx], boundary[(opp_idx + 1) % n])

      [gable_mid, opp_mid]
    end

  end
end
