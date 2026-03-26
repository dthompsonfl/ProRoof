# gable_generator.rb - Gable roof generation wrapper
module ProRoof
  module Geometry
    module GableGenerator

      # Generate complete gable roof from face
      def self.generate(face, pitch_degrees, overhang = 0, fascia_depth = 0, soffit_width = 0, cap_width = 0)
        model = Sketchup.active_model
        entities = model.active_entities

        boundary = ProRoof::FaceHelpers.boundary_points(face)

        # Find longest edge pair to determine gable orientation
        # Ridge runs parallel to the shorter edges
        n = boundary.length
        edge_lengths = []
        n.times do |i|
          p1 = boundary[i]
          p2 = boundary[(i + 1) % n]
          edge_lengths << { idx: i, length: ProRoof::GeomHelpers.flat_length(p1, p2) }
        end

        # Sort by length, pick two shortest edges as gable ends
        sorted = edge_lengths.sort_by { |e| e[:length] }
        gable_edge = sorted.first
        gable_idx = gable_edge[:idx]

        # Ridge runs between the midpoints of the two gable-end edges
        # Opposite edge is the other short edge
        opp_idx = (gable_idx + n / 2) % n

        gable_mid = ProRoof::GeomHelpers.midpoint(boundary[gable_idx], boundary[(gable_idx + 1) % n])
        opp_mid = ProRoof::GeomHelpers.midpoint(boundary[opp_idx], boundary[(opp_idx + 1) % n])

        ridge_start = gable_mid
        ridge_end = opp_mid
        z = boundary.first.z

        # Create roof group
        roof_group = entities.add_group
        roof_ents = roof_group.entities

        data = RidgeCalculator.gable(boundary, ridge_start, ridge_end, pitch_degrees, overhang)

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

        if cap_width > 0
          Extrusions.generate_ridge_cap(roof_ents, data[:ridge], pitch_degrees, cap_width)
        end

        ProRoof::EntityHelpers.cleanup(roof_ents)
        roof_group
      end

    end
  end
end
