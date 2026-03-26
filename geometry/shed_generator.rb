# shed_generator.rb - Shed roof generation wrapper
module ProRoof
  module Geometry
    module ShedGenerator

      # Generate complete shed roof from face
      # @param face [Sketchup::Face] Building footprint
      # @param pitch_degrees [Float] Roof pitch
      # @param high_edge_idx [Integer] Index of the high edge (0-based)
      # @param overhang [Length] Eaves overhang
      # @param fascia_depth [Length] Fascia board depth
      # @param soffit_width [Length] Soffit width
      def self.generate(face, pitch_degrees, high_edge_idx = 0, overhang = 0, fascia_depth = 0, soffit_width = 0)
        model = Sketchup.active_model
        entities = model.active_entities

        boundary = ProRoof::FaceHelpers.boundary_points(face)
        n = boundary.length

        # High edge
        high_start = boundary[high_edge_idx % n]
        high_end = boundary[(high_edge_idx + 1) % n]

        roof_group = entities.add_group
        roof_ents = roof_group.entities

        data = RidgeCalculator.shed(boundary, high_start, high_end, pitch_degrees, overhang)

        data[:faces].each do |face_pts|
          next if face_pts.length < 3
          roof_ents.add_face(*face_pts)
        end

        if fascia_depth > 0
          Extrusions.generate_fascia(roof_ents, data[:eave], fascia_depth)
        end

        if soffit_width > 0
          Extrusions.generate_soffit(roof_ents, data[:eave], soffit_width)
        end

        ProRoof::EntityHelpers.cleanup(roof_ents)
        roof_group
      end

    end
  end
end
