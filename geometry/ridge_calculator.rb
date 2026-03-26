# ridge_calculator.rb - Core roof geometry calculator
# Calculates roof surfaces from building footprint + ridge line + pitch
module ProRoof
  module Geometry
    module RidgeCalculator

      # Calculate hip roof geometry from face boundary + center ridge
      # @param boundary [Array<Geom::Point3d>] Face boundary points (CCW)
      # @param ridge_start [Geom::Point3d] Start of ridge line
      # @param ridge_end [Geom::Point3d] End of ridge line
      # @param pitch_degrees [Float] Roof pitch in degrees
      # @param overhang [Length] Eaves overhang distance
      # @return [Hash] { ridge:, eave:, faces: Array<Array<Point3d>>, height: Float }
      def self.hip(boundary, ridge_start, ridge_end, pitch_degrees, overhang = 0)
        pitch_rad = pitch_degrees.degrees
        tan_pitch = Math.tan(pitch_rad)

        # Apply overhang offset to boundary
        eave = if overhang > 0
                 ProRoof::GeomHelpers.offset_polygon(boundary, overhang)
               else
                 boundary.dup
               end
        eave = ProRoof::GeomHelpers.ensure_ccw(eave)

        # Calculate ridge elevation based on distance to eave
        # For each ridge point, height = min_dist_to_eave * tan(pitch)
        ridge_flat = [ridge_start, ridge_end]
        ridge_elevated = ridge_flat.map do |pt|
          min_dist = ProRoof::GeomHelpers.min_distance_to_boundary(pt, eave)
          height = min_dist * tan_pitch
          Geom::Point3d.new(pt.x, pt.y, pt.z + height)
        end

        # Generate roof faces: triangle fan from each eave edge to ridge
        faces = generate_hip_faces(eave, ridge_elevated)

        { ridge: ridge_elevated, eave: eave, faces: faces, height: ridge_elevated.first.z }
      end

      # Generate face vertex arrays for hip roof
      # Walks the entire eave and creates faces connecting each edge to the ridge
      def self.generate_hip_faces(eave, ridge)
        faces = []
        n = eave.length

        # For each eave edge, determine which ridge point it connects to
        # and create a face
        n.times do |i|
          p1 = eave[i]
          p2 = eave[(i + 1) % n]

          # Find closest ridge point for each eave vertex
          r1 = ridge_point_for_eave_vertex(p1, eave, ridge)
          r2 = ridge_point_for_eave_vertex(p2, eave, ridge)

          if r1 == r2
            # Triangle face (at hip ends where both vertices connect to same ridge point)
            face_pts = [p1, p2, r1]
          else
            # Quad face (main slope area)
            face_pts = [p1, p2, r2, r1]
          end

          faces << face_pts if valid_face_points?(face_pts)
        end

        faces
      end

      # Find which ridge point is closest to an eave vertex
      def self.ridge_point_for_eave_vertex(eave_pt, eave, ridge)
        d1 = ProRoof::GeomHelpers.flat_length(eave_pt, ridge[0])
        d2 = ProRoof::GeomHelpers.flat_length(eave_pt, ridge[1])
        d1 <= d2 ? ridge[0] : ridge[1]
      end

      # Find index of closest vertex to a point
      def self.closest_vertex_index(point, vertices)
        best_idx = 0
        best_dist = Float::INFINITY
        vertices.each_with_index do |v, i|
          dist = ProRoof::GeomHelpers.flat_length(point, v)
          if dist < best_dist
            best_dist = dist
            best_idx = i
          end
        end
        best_idx
      end

      # Check if face points are valid (not collinear, enough points)
      def self.valid_face_points?(points)
        return false if points.length < 3
        # Check for duplicate adjacent points
        points.each_cons(2) do |p1, p2|
          return false if p1.distance(p2) < 1.0e-6
        end
        true
      end

      # Calculate gable roof geometry
      # Gable has two sloping sides and two triangular/gable ends
      def self.gable(boundary, ridge_start, ridge_end, pitch_degrees, overhang = 0)
        pitch_rad = pitch_degrees.degrees
        tan_pitch = Math.tan(pitch_rad)

        eave = if overhang > 0
                 ProRoof::GeomHelpers.offset_polygon(boundary, overhang)
               else
                 boundary.dup
               end
        eave = ProRoof::GeomHelpers.ensure_ccw(eave)

        # For gable: ridge runs parallel to two opposing edges
        # Find the two edges closest to the ridge line
        ridge_vec = ridge_end - ridge_start
        ridge_flat_vec = Geom::Vector3d.new(ridge_vec.x, ridge_vec.y, 0)

        # Height = distance from ridge to closest parallel edge * tan(pitch)
        # Find parallel edges to ridge
        n = eave.length
        parallel_edges = []
        perpendicular_edges = []

        n.times do |i|
          p1 = eave[i]
          p2 = eave[(i + 1) % n]
          edge_vec = p2 - p1
          edge_flat = Geom::Vector3d.new(edge_vec.x, edge_vec.y, 0)

          if edge_flat.length > 1.0e-6 && ridge_flat_vec.length > 1.0e-6
            cos_angle = edge_flat.normalize.dot(ridge_flat_vec.normalize).abs
            if cos_angle > 0.7
              parallel_edges << { idx: i, p1: p1, p2: p2, mid: ProRoof::GeomHelpers.midpoint(p1, p2) }
            else
              perpendicular_edges << { idx: i, p1: p1, p2: p2, mid: ProRoof::GeomHelpers.midpoint(p1, p2) }
            end
          end
        end

        # Calculate height from parallel edges
        heights = parallel_edges.map do |edge|
          mid = edge[:mid]
          dist = ProRoof::GeomHelpers.point_to_segment_distance(mid, ridge_start, ridge_end)
          dist * tan_pitch
        end
        ridge_height = heights.min || 0

        ridge_elevated = [
          Geom::Point3d.new(ridge_start.x, ridge_start.y, ridge_start.z + ridge_height),
          Geom::Point3d.new(ridge_end.x, ridge_end.y, ridge_end.z + ridge_height)
        ]

        faces = generate_gable_faces(eave, ridge_elevated, parallel_edges)

        { ridge: ridge_elevated, eave: eave, faces: faces, height: ridge_height }
      end

      # Generate face arrays for gable roof
      # Sloping sides connect eave edges to ridge
      # Gable ends are triangular faces from eave vertices to ridge endpoints
      def self.generate_gable_faces(eave, ridge, parallel_edges)
        faces = []
        n = eave.length

        # Build a set of parallel edge indices for quick lookup
        parallel_indices = parallel_edges.map { |e| e[:idx] }

        n.times do |i|
          p1 = eave[i]
          p2 = eave[(i + 1) % n]

          if parallel_indices.include?(i)
            # Sloping side: connect eave edge to ridge
            r1 = closest_ridge_point(p1, ridge)
            r2 = closest_ridge_point(p2, ridge)

            if r1 == r2
              face_pts = [p1, p2, r1]
            else
              face_pts = [p1, p2, r2, r1]
            end
          else
            # Gable end: triangle connecting eave edge to ridge line
            face_pts = [p1, p2, ridge[1], ridge[0]]
          end

          faces << face_pts if valid_face_points?(face_pts)
        end

        faces
      end

      # Find closest ridge point to an eave vertex
      def self.closest_ridge_point(pt, ridge)
        d1 = ProRoof::GeomHelpers.flat_length(pt, ridge[0])
        d2 = ProRoof::GeomHelpers.flat_length(pt, ridge[1])
        d1 <= d2 ? ridge[0] : ridge[1]
      end

      # Calculate shed roof geometry (single slope)
      def self.shed(boundary, high_edge_start, high_edge_end, pitch_degrees, overhang = 0)
        pitch_rad = pitch_degrees.degrees
        tan_pitch = Math.tan(pitch_rad)

        eave = if overhang > 0
                 ProRoof::GeomHelpers.offset_polygon(boundary, overhang)
               else
                 boundary.dup
               end
        eave = ProRoof::GeomHelpers.ensure_ccw(eave)

        # Shed roof: one edge is higher than the opposite
        # Height = distance between high and low edges * tan(pitch)
        # Find the edge opposite to the high edge
        n = eave.length

        # Find which eave edge matches the high edge (closest)
        high_idx = find_closest_edge(high_edge_start, high_edge_end, eave)

        # The opposite edge is low
        low_idx = (high_idx + n / 2) % n

        # Distance between high and low edges
        high_mid = ProRoof::GeomHelpers.midpoint(eave[high_idx], eave[(high_idx + 1) % n])
        low_mid = ProRoof::GeomHelpers.midpoint(eave[low_idx], eave[(low_idx + 1) % n])
        span = ProRoof::GeomHelpers.flat_length(high_mid, low_mid)
        shed_height = span * tan_pitch

        # High edge stays at 0, low edge goes to -height (or high edge goes up)
        # We'll make high edge at shed_height, low edge at 0
        faces = generate_shed_faces(eave, high_idx, shed_height)

        { eave: eave, faces: faces, height: shed_height, high_idx: high_idx }
      end

      # Find edge index in polygon closest to given segment
      def self.find_closest_edge(seg_start, seg_end, polygon)
        best_idx = 0
        best_dist = Float::INFINITY
        n = polygon.length
        n.times do |i|
          p1 = polygon[i]
          p2 = polygon[(i + 1) % n]
          # Distance between midpoints
          mid1 = ProRoof::GeomHelpers.midpoint(seg_start, seg_end)
          mid2 = ProRoof::GeomHelpers.midpoint(p1, p2)
          dist = ProRoof::GeomHelpers.flat_length(mid1, mid2)
          if dist < best_dist
            best_dist = dist
            best_idx = i
          end
        end
        best_idx
      end

      # Generate shed face arrays
      def self.generate_shed_faces(eave, high_idx, height)
        faces = []
        n = eave.length

        # Create one large face: eave polygon with high edge elevated
        elevated_pts = []
        n.times do |i|
          pt = eave[i]
          if i == high_idx || i == (high_idx + 1) % n
            elevated_pts << Geom::Point3d.new(pt.x, pt.y, pt.z + height)
          else
            elevated_pts << pt
          end
        end

        faces << elevated_pts if valid_face_points?(elevated_pts)
        faces
      end

      # Calculate mansard roof geometry (two-stage pitch)
      def self.mansard(boundary, ridge_start, ridge_end, lower_pitch, upper_pitch, break_height, overhang = 0)
        lower_rad = lower_pitch.degrees
        upper_rad = upper_pitch.degrees
        tan_lower = Math.tan(lower_rad)
        tan_upper = Math.tan(upper_rad)

        eave = if overhang > 0
                 ProRoof::GeomHelpers.offset_polygon(boundary, overhang)
               else
                 boundary.dup
               end
        eave = ProRoof::GeomHelpers.ensure_ccw(eave)

        # Calculate lower slope: each vertex moves inward and up
        # Distance inward = break_height / tan(lower_pitch)
        inset_dist = break_height / tan_lower
        break_level = ProRoof::GeomHelpers.offset_polygon(eave, -inset_dist)

        # Elevate break level points
        break_elevated = break_level.map do |pt|
          Geom::Point3d.new(pt.x, pt.y, pt.z + break_height)
        end

        # Calculate upper slope from break to ridge
        ridge_flat = [ridge_start, ridge_end]
        ridge_elevated = ridge_flat.map do |pt|
          min_dist = ProRoof::GeomHelpers.min_distance_to_boundary(pt, break_level)
          upper_height = min_dist * tan_upper
          Geom::Point3d.new(pt.x, pt.y, pt.z + break_height + upper_height)
        end

        # Generate faces
        lower_faces = generate_lower_mansard_faces(eave, break_elevated)
        upper_faces = generate_hip_faces(break_elevated, ridge_elevated)

        {
          ridge: ridge_elevated,
          eave: eave,
          break_level: break_elevated,
          lower_faces: lower_faces,
          upper_faces: upper_faces,
          height: ridge_elevated.first.z
        }
      end

      # Generate lower mansard faces (eave to break level)
      def self.generate_lower_mansard_faces(eave, break_pts)
        faces = []
        n = eave.length
        m = break_pts.length

        n.times do |i|
          p1 = eave[i]
          p2 = eave[(i + 1) % n]

          # Find closest break points
          b1 = break_pts.min_by { |b| ProRoof::GeomHelpers.flat_length(p1, b) }
          b2 = break_pts.min_by { |b| ProRoof::GeomHelpers.flat_length(p2, b) }

          if b1 == b2
            faces << [p1, p2, b1] if valid_face_points?([p1, p2, b1])
          else
            faces << [p1, p2, b2, b1] if valid_face_points?([p1, p2, b2, b1])
          end
        end

        faces
      end

    end
  end
end
