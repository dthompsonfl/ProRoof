# hip_generator.rb - Hip roof generation wrapper
module ProRoof
  module Geometry
    module HipGenerator

      # Generate complete hip roof from face
      # @param face [Sketchup::Face] Building footprint
      # @param pitch_degrees [Float] Roof pitch
      # @param overhang [Length] Eaves overhang
      # @param fascia_depth [Length] Fascia board depth
      # @param soffit_width [Length] Soffit width
      # @param cap_width [Length] Ridge cap width
      # @return [Sketchup::Group] Group containing all roof geometry
      def self.generate(face, pitch_degrees, overhang = 0, fascia_depth = 0, soffit_width = 0, cap_width = 0)
        model = Sketchup.active_model
        entities = model.active_entities

        # Get boundary
        boundary = ProRoof::FaceHelpers.boundary_points(face)

        # Calculate center ridge line (center of bounding box)
        min_x = boundary.map(&:x).min
        max_x = boundary.map(&:x).max
        min_y = boundary.map(&:y).min
        max_y = boundary.map(&:y).max
        z = boundary.first.z

        # Ridge runs along the longer axis
        dx = max_x - min_x
        dy = max_y - min_y

        if dx > dy
          ridge_start = Geom::Point3d.new(min_x + dx * 0.25, (min_y + max_y) / 2.0, z)
          ridge_end = Geom::Point3d.new(max_x - dx * 0.25, (min_y + max_y) / 2.0, z)
        else
          ridge_start = Geom::Point3d.new((min_x + max_x) / 2.0, min_y + dy * 0.25, z)
          ridge_end = Geom::Point3d.new((min_x + max_x) / 2.0, max_y - dy * 0.25, z)
        end

        # Create roof group
        roof_group = entities.add_group
        roof_ents = roof_group.entities

        # Calculate roof geometry
        data = RidgeCalculator.hip(boundary, ridge_start, ridge_end, pitch_degrees, overhang)

        # Create roof faces
        data[:faces].each do |face_pts|
          next if face_pts.length < 3
          roof_ents.add_face(*face_pts)
        end

        # Generate fascia
        if fascia_depth > 0
          Extrusions.generate_fascia(roof_ents, data[:eave], fascia_depth)
        end

        # Generate soffit
        if soffit_width > 0
          Extrusions.generate_soffit(roof_ents, data[:eave], soffit_width)
        end

        # Generate ridge cap
        if cap_width > 0
          Extrusions.generate_ridge_cap(roof_ents, data[:ridge], pitch_degrees, cap_width)
        end

        # Cleanup
        ProRoof::EntityHelpers.cleanup(roof_ents)

        roof_group
      end

    end
  end
end
