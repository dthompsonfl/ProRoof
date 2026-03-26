# mansard_generator.rb - Mansard roof generation wrapper
module ProRoof
  module Geometry
    module MansardGenerator

      # Generate complete mansard roof from face
      def self.generate(face, lower_pitch, upper_pitch, break_height, overhang = 0, fascia_depth = 0, soffit_width = 0, cap_width = 0)
        model = Sketchup.active_model
        entities = model.active_entities

        boundary = ProRoof::FaceHelpers.boundary_points(face)

        # Ridge line (same logic as hip)
        min_x = boundary.map(&:x).min
        max_x = boundary.map(&:x).max
        min_y = boundary.map(&:y).min
        max_y = boundary.map(&:y).max
        z = boundary.first.z

        dx = max_x - min_x
        dy = max_y - min_y

        if dx > dy
          ridge_start = Geom::Point3d.new(min_x + dx * 0.25, (min_y + max_y) / 2.0, z)
          ridge_end = Geom::Point3d.new(max_x - dx * 0.25, (min_y + max_y) / 2.0, z)
        else
          ridge_start = Geom::Point3d.new((min_x + max_x) / 2.0, min_y + dy * 0.25, z)
          ridge_end = Geom::Point3d.new((min_x + max_x) / 2.0, max_y - dy * 0.25, z)
        end

        roof_group = entities.add_group
        roof_ents = roof_group.entities

        data = RidgeCalculator.mansard(boundary, ridge_start, ridge_end, lower_pitch, upper_pitch, break_height, overhang)

        # Lower slope faces
        data[:lower_faces].each do |face_pts|
          next if face_pts.length < 3
          roof_ents.add_face(*face_pts)
        end

        # Upper slope faces
        data[:upper_faces].each do |face_pts|
          next if face_pts.length < 3
          roof_ents.add_face(*face_pts)
        end

        if fascia_depth > 0
          Extrusions.generate_fascia(roof_ents, data[:eave], fascia_depth)
        end

        if soffit_width > 0
          Extrusions.generate_soffit(roof_ents, data[:eave], soffit_width)
        end

        if cap_width > 0
          Extrusions.generate_ridge_cap(roof_ents, data[:ridge], upper_pitch, cap_width)
        end

        ProRoof::EntityHelpers.cleanup(roof_ents)
        roof_group
      end

    end
  end
end
