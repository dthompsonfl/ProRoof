# mansard_tool.rb - Interactive mansard roof tool
module ProRoof
  class MansardTool < BaseTool

    attr_reader :lower_pitch, :upper_pitch, :break_height

    def initialize
      super
      @lower_pitch = 60.0
      @upper_pitch = 30.0
      @break_height = 0.to_l
    end

    def prompt_for_state(state)
      case state
      when 0 then 'ProRoof Mansard: Pick horizontal face for roof base...'
      when 1 then 'ProRoof Mansard: Pick ridge start and end points. Press Enter to generate.'
      else 'ProRoof Mansard: Ready'
      end
    end

    def can_generate?
      @state >= 1 && @face_ip && @ridge_ips.length >= 2
    end

    def generate_roof
      return unless @face_ip && @face_ip.face

      # Show mansard-specific dialog
      result = show_mansard_dialog
      return unless result

      @lower_pitch = result[:lower]
      @upper_pitch = result[:upper]
      @break_height = result[:break_height]
      @overhang = result[:overhang]
      @fascia = result[:fascia]
      @soffit = result[:soffit]
      @cap = result[:cap]

      model = Sketchup.active_model
      model.start_operation('ProRoof: Generate Mansard Roof', true)

      begin
        face = @face_ip.face
        boundary = ProRoof::FaceHelpers.boundary_points(face)
        ridge_pts = get_ridge_points

        if ridge_pts.length < 2
          ridge_pts = auto_ridge(boundary)
        end

        roof_group = model.active_entities.add_group
        roof_ents = roof_group.entities

        data = ProRoof::Geometry::RidgeCalculator.mansard(
          boundary, ridge_pts[0], ridge_pts[1],
          @lower_pitch, @upper_pitch, @break_height, @overhang
        )

        data[:lower_faces].each do |face_pts|
          next if face_pts.length < 3
          roof_ents.add_face(*face_pts)
        end

        data[:upper_faces].each do |face_pts|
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
          ProRoof::Geometry::Extrusions.generate_ridge_cap(roof_ents, data[:ridge], @upper_pitch, @cap)
        end

        ProRoof::EntityHelpers.cleanup(roof_ents)

        model.commit_operation
        Sketchup.set_status_text('ProRoof: Mansard roof generated.', SB_PROMPT)

      rescue => e
        model.abort_operation
        UI.messagebox("Mansard roof generation failed: #{e.message}\n#{e.backtrace.first}")
      end

      reset
    end

    private

    def show_mansard_dialog
      d = ProRoof::UnitsHelpers.defaults
      unit_name = ProRoof::UnitsHelpers.unit_name

      prompts = [
        "Lower Slope Pitch (degrees): ",
        "Upper Slope Pitch (degrees): ",
        "Break Height (#{unit_name}): ",
        "Eaves Overhang (#{unit_name}): ",
        "Fascia Depth (#{unit_name}): ",
        "Soffit Width (#{unit_name}): ",
        "Ridge Cap Width (#{unit_name}): "
      ]

      values = [
        '60', '30',
        d[:break_height].to_s.sub(/ in$/, '').sub(/ mm$/, '').sub(/ cm$/, '').sub(/ m$/, '').sub(/'$/, '').to_i.to_s,
        d[:overhang].to_s.sub(/ in$/, '').sub(/ mm$/, '').sub(/ cm$/, '').sub(/ m$/, '').sub(/'$/, '').to_i.to_s,
        d[:fascia].to_s.sub(/ in$/, '').sub(/ mm$/, '').sub(/ cm$/, '').sub(/ m$/, '').sub(/'$/, '').to_i.to_s,
        d[:soffit].to_s.sub(/ in$/, '').sub(/ mm$/, '').sub(/ cm$/, '').sub(/ m$/, '').sub(/'$/, '').to_i.to_s,
        d[:cap].to_s.sub(/ in$/, '').sub(/ mm$/, '').sub(/ cm$/, '').sub(/ m$/, '').sub(/'$/, '').to_i.to_s
      ]

      results = UI.inputbox(prompts, values, '', 'Mansard Roof Settings')
      return nil unless results

      {
        lower: results[0].to_f,
        upper: results[1].to_f,
        break_height: results[2].to_f.to_l,
        overhang: results[3].to_f.to_l,
        fascia: results[4].to_f.to_l,
        soffit: results[5].to_f.to_l,
        cap: results[6].to_f.to_l
      }
    end

    def auto_ridge(boundary)
      min_x = boundary.map(&:x).min
      max_x = boundary.map(&:x).max
      min_y = boundary.map(&:y).min
      max_y = boundary.map(&:y).max
      z = boundary.first.z

      dx = max_x - min_x
      dy = max_y - min_y

      if dx > dy
        [Geom::Point3d.new(min_x + dx * 0.3, (min_y + max_y) / 2.0, z),
         Geom::Point3d.new(max_x - dx * 0.3, (min_y + max_y) / 2.0, z)]
      else
        [Geom::Point3d.new((min_x + max_x) / 2.0, min_y + dy * 0.3, z),
         Geom::Point3d.new((min_x + max_x) / 2.0, max_y - dy * 0.3, z)]
      end
    end

  end
end
