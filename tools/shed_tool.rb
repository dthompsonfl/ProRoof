# shed_tool.rb - Interactive shed roof tool
module ProRoof
  class ShedTool < BaseTool

    def initialize
      super
      @high_edge_ip = nil
    end

    def prompt_for_state(state)
      case state
      when 0 then 'ProRoof Shed: Pick horizontal face for roof base...'
      when 1 then 'ProRoof Shed: Pick the HIGH edge (top of slope).'
      else 'ProRoof Shed: Ready'
      end
    end

    def can_generate?
      @state >= 2 && @face_ip && @high_edge_ip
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
        # Pick high edge - any point on the face perimeter
        if @ip.edge || @ip.vertex
          @high_edge_ip = Sketchup::InputPoint.new(@ip)
          @state = 2
          Sketchup.set_status_text('ProRoof Shed: Press Enter to generate.', SB_PROMPT)
        else
          Sketchup.set_status_text('ProRoof Shed: Pick an edge or vertex on the perimeter.', SB_PROMPT)
        end
      end
      view.invalidate
    end

    def generate_roof
      return unless @face_ip && @face_ip.face

      details = ProRoof::Dialogs::OverhangDialog.show
      return unless details

      @overhang = details[:overhang]
      @fascia = details[:fascia]
      @soffit = details[:soffit]

      model = Sketchup.active_model
      model.start_operation('ProRoof: Generate Shed Roof', true)

      begin
        face = @face_ip.face
        boundary = ProRoof::FaceHelpers.boundary_points(face)

        # Find which edge the user picked
        high_edge_idx = find_high_edge_idx(boundary)

        roof_group = model.active_entities.add_group
        roof_ents = roof_group.entities

        data = ProRoof::Geometry::RidgeCalculator.shed(
          boundary, boundary[high_edge_idx], boundary[(high_edge_idx + 1) % boundary.length],
          @pitch, @overhang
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

        ProRoof::EntityHelpers.cleanup(roof_ents)

        model.commit_operation
        Sketchup.set_status_text('ProRoof: Shed roof generated.', SB_PROMPT)

      rescue => e
        model.abort_operation
        UI.messagebox("Shed roof generation failed: #{e.message}\n#{e.backtrace.first}")
      end

      reset
    end

    private

    def find_high_edge_idx(boundary)
      return 0 unless @high_edge_ip

      pick_pos = @high_edge_ip.position
      n = boundary.length
      best_idx = 0
      best_dist = Float::INFINITY

      n.times do |i|
        p1 = boundary[i]
        p2 = boundary[(i + 1) % n]
        mid = ProRoof::GeomHelpers.midpoint(p1, p2)
        dist = pick_pos.distance(mid)
        if dist < best_dist
          best_dist = dist
          best_idx = i
        end
      end

      best_idx
    end

  end
end
