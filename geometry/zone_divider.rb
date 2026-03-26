# zone_divider.rb - Zone-based multi-pitch division
module ProRoof
  module Geometry
    module ZoneDivider

      # Divide a face boundary into zones using divider lines
      # @param boundary [Array<Geom::Point3d>] Original face boundary
      # @param divider_lines [Array<Array<Geom::Point3d>>] Lines that divide zones
      # @return [Array<Array<Geom::Point3d>>] Zone boundaries (polygons)
      def self.divide(boundary, divider_lines)
        return [boundary] if divider_lines.empty?

        zones = [boundary]

        divider_lines.each do |line|
          new_zones = []
          zones.each do |zone|
            split_zones = split_polygon_by_line(zone, line[0], line[1])
            new_zones.concat(split_zones)
          end
          zones = new_zones
        end

        zones
      end

      # Split a polygon by a line segment
      # Returns 0, 1, or 2 resulting polygons
      def self.split_polygon_by_line(polygon, line_start, line_end)
        return [polygon] if polygon.length < 3

        # Find intersections between polygon edges and line
        intersections = []
        n = polygon.length

        n.times do |i|
          p1 = polygon[i]
          p2 = polygon[(i + 1) % n]

          result = ProRoof::GeomHelpers.segment_intersection_2d(p1, p2, line_start, line_end)
          next unless result

          pt, t1, t2 = result
          next unless t1 > 1.0e-6 && t1 < 1.0 - 1.0e-6
          next unless t2 > 1.0e-6 && t2 < 1.0 - 1.0e-6

          intersections << { point: pt, edge_idx: i, t: t1 }
        end

        return [polygon] if intersections.length < 2

        # Sort intersections by edge index then by t
        intersections.sort_by! { |i| [i[:edge_idx], i[:t]] }

        # Use first two intersections
        int1 = intersections[0]
        int2 = intersections[1]

        # Build two polygons
        poly1 = []
        poly2 = []

        # Polygon 1: from int1 along polygon to int2, then back to int1
        idx = int1[:edge_idx]
        poly1 << int1[:point]
        loop do
          idx = (idx + 1) % n
          poly1 << polygon[idx]
          break if idx == int2[:edge_idx]
        end
        poly1 << int2[:point]

        # Polygon 2: from int2 along polygon to int1, then back to int2
        idx = int2[:edge_idx]
        poly2 << int2[:point]
        loop do
          idx = (idx + 1) % n
          poly2 << polygon[idx]
          break if idx == int1[:edge_idx]
        end
        poly2 << int1[:point]

        # Remove consecutive duplicate points
        poly1 = remove_consecutive_duplicates(poly1)
        poly2 = remove_consecutive_duplicates(poly2)

        result = []
        result << poly1 if poly1.length >= 3 && ProRoof::GeomHelpers.valid_polygon?(poly1)
        result << poly2 if poly2.length >= 3 && ProRoof::GeomHelpers.valid_polygon?(poly2)

        result.empty? ? [polygon] : result
      end

      # Remove consecutive duplicate points from a polygon
      def self.remove_consecutive_duplicates(points)
        return points if points.length < 2
        result = [points.first]
        points.each_cons(2) do |p1, p2|
          result << p2 if p1.distance(p2) > 1.0e-6
        end
        # Check first and last
        if result.length > 2 && result.first.distance(result.last) < 1.0e-6
          result.pop
        end
        result
      end

      # Generate multi-pitch roof from zones
      # @param boundary [Array<Geom::Point3d>] Face boundary
      # @param zone_pitches [Hash] { zone_index => pitch_degrees }
      # @param zones [Array<Array<Geom::Point3d>>] Zone polygons
      # @param overhang [Length] Eaves overhang
      # @return [Hash] { zones: Array, faces: Array }
      def self.generate_multi_pitch(boundary, zone_pitches, zones, overhang = 0)
        all_faces = []
        zone_data = []

        zones.each_with_index do |zone, idx|
          pitch = zone_pitches[idx] || 30.0
          pitch_rad = pitch.degrees
          tan_pitch = Math.tan(pitch_rad)

          # Apply overhang
          eave = if overhang > 0
                   ProRoof::GeomHelpers.offset_polygon(zone, overhang)
                 else
                   zone.dup
                 end

          # Calculate zone centroid as ridge point
          centroid = calculate_centroid(eave)

          # Height = min distance from centroid to eave * tan(pitch)
          min_dist = ProRoof::GeomHelpers.min_distance_to_boundary(centroid, eave)
          height = min_dist * tan_pitch

          # Create pyramid-like roof for this zone
          elevated_centroid = Geom::Point3d.new(centroid.x, centroid.y, centroid.z + height)

          # Generate faces from eave edges to centroid
          n = eave.length
          n.times do |i|
            p1 = eave[i]
            p2 = eave[(i + 1) % n]
            face_pts = [p1, p2, elevated_centroid]
            all_faces << face_pts if face_pts.length >= 3
          end

          zone_data << {
            polygon: eave,
            centroid: elevated_centroid,
            pitch: pitch,
            height: height
          }
        end

        # Intersect zones at boundaries to clean up overlaps
        # For now, return individual zone faces

        { zones: zone_data, faces: all_faces }
      end

      # Calculate 2D centroid of polygon
      def self.calculate_centroid(points)
        cx = 0.0
        cy = 0.0
        points.each do |pt|
          cx += pt.x
          cy += pt.y
        end
        Geom::Point3d.new(cx / points.length, cy / points.length, points.first.z)
      end

    end
  end
end
