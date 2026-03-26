# geom_helpers.rb - Geometry math utilities
module ProRoof
  module GeomHelpers

    # Parse pitch string to degrees
    # Accepts: "30" (degrees), "1:2" (ratio), "^500" (height in current units)
    def self.parse_pitch(text, half_span = nil)
      text = text.to_s.strip
      return nil if text.empty?

      if text.start_with?('^')
        # Height-based: ^500 means 500 units height
        height_str = text[1..-1]
        height = height_str.to_f
        return nil if height <= 0 || half_span.nil? || half_span <= 0
        angle_rad = Math.atan2(height, half_span)
        return angle_rad * 180.0 / Math::PI
      end

      if text.include?(':')
        # Ratio format: "1:2" means rise:run
        parts = text.split(':')
        rise = parts[0].to_f
        run = parts[1].to_f
        return nil if run <= 0
        angle_rad = Math.atan2(rise, run)
        return angle_rad * 180.0 / Math::PI
      end

      # Plain degrees
      angle = text.to_f
      return nil if angle <= 0 || angle >= 90
      angle
    end

    # Project a point onto a plane defined by origin + normal
    def self.project_to_plane(point, plane_origin, plane_normal)
      v = point - plane_origin
      dist = v.dot(plane_normal)
      point - plane_normal * dist
    end

    # Distance from point to line segment (not infinite line)
    def self.point_to_segment_distance(point, seg_start, seg_end)
      seg_vec = seg_end - seg_start
      seg_len = seg_vec.length
      return point.distance(seg_start) if seg_len < 1.0e-10

      seg_dir = seg_vec.normalize
      pt_vec = point - seg_start
      t = pt_vec.dot(seg_dir) / seg_len
      t = [[0.0, t].max, 1.0].min

      closest = Geom::Point3d.new(
        seg_start.x + seg_vec.x * t,
        seg_start.y + seg_vec.y * t,
        seg_start.z + seg_vec.z * t
      )
      point.distance(closest)
    end

    # Minimum distance from point to any edge of a polygon boundary
    def self.min_distance_to_boundary(point, boundary_pts)
      min_dist = Float::INFINITY
      n = boundary_pts.length
      n.times do |i|
        p1 = boundary_pts[i]
        p2 = boundary_pts[(i + 1) % n]
        dist = point_to_segment_distance(point, p1, p2)
        min_dist = dist if dist < min_dist
      end
      min_dist
    end

    # Get midpoint of two points
    def self.midpoint(p1, p2)
      Geom::Point3d.new(
        (p1.x + p2.x) / 2.0,
        (p1.y + p2.y) / 2.0,
        (p1.z + p2.z) / 2.0
      )
    end

    # Offset a polygon outward (positive) or inward (negative)
    # Returns array of points
    def self.offset_polygon(points, distance)
      n = points.length
      return points if n < 3 || distance == 0

      result = []
      n.times do |i|
        prev_pt = points[(i - 1) % n]
        curr_pt = points[i]
        next_pt = points[(i + 1) % n]

        # Edge vectors
        e1 = (curr_pt - prev_pt).normalize
        e2 = (next_pt - curr_pt).normalize

        # Perpendiculars (2D, in XY plane)
        perp1 = Geom::Vector3d.new(-e1.y, e1.x, 0)
        perp2 = Geom::Vector3d.new(-e2.y, e2.x, 0)

        # Bisector
        bisector = Geom::Vector3d.new(
          perp1.x + perp2.x,
          perp1.y + perp2.y,
          0
        )

        if bisector.length < 1.0e-10
          # Collinear edges
          result << Geom::Point3d.new(
            curr_pt.x + perp1.x * distance,
            curr_pt.y + perp1.y * distance,
            curr_pt.z
          )
        else
          bisector.normalize!
          # Scale factor for miter
          cos_half = perp1.dot(bisector)
          cos_half = 0.1 if cos_half.abs < 0.1  # clamp to prevent extreme offsets
          offset_len = distance / cos_half
          offset_len = [offset_len.abs, distance * 4].min * (offset_len <=> 0)

          result << Geom::Point3d.new(
            curr_pt.x + bisector.x * offset_len,
            curr_pt.y + bisector.y * offset_len,
            curr_pt.z
          )
        end
      end
      result
    end

    # Check if points form a valid polygon (no collinear, area > 0)
    def self.valid_polygon?(points)
      return false if points.length < 3
      area = polygon_area_xy(points)
      area.abs > 1.0e-6
    end

    # Signed area of polygon in XY plane
    def self.polygon_area_xy(points)
      n = points.length
      area = 0.0
      n.times do |i|
        p1 = points[i]
        p2 = points[(i + 1) % n]
        area += (p1.x * p2.y) - (p2.x * p1.y)
      end
      area / 2.0
    end

    # Get flat (XY) angle of vector from +X axis, 0..2PI
    def self.flat_angle(vector)
      Math.atan2(vector.y, vector.x)
    end

    # Get flat (XY) length of a vector
    def self.flat_length(p1, p2)
      dx = p2.x - p1.x
      dy = p2.y - p1.y
      Math.sqrt(dx * dx + dy * dy)
    end

    # Find intersection of two 2D line segments in XY plane
    # Returns [point, t1, t2] or nil
    def self.segment_intersection_2d(a1, a2, b1, b2)
      dx1 = a2.x - a1.x
      dy1 = a2.y - a1.y
      dx2 = b2.x - b1.x
      dy2 = b2.y - b1.y

      denom = dx1 * dy2 - dy1 * dx2
      return nil if denom.abs < 1.0e-10

      dx3 = b1.x - a1.x
      dy3 = b1.y - a1.y

      t1 = (dx3 * dy2 - dy3 * dx2) / denom
      t2 = (dx3 * dy1 - dy3 * dx1) / denom

      pt = Geom::Point3d.new(
        a1.x + t1 * dx1,
        a1.y + t1 * dy1,
        a1.z
      )

      [pt, t1, t2]
    end

    # Ensure points are counter-clockwise in XY plane
    def self.ensure_ccw(points)
      if polygon_area_xy(points) < 0
        points.reverse
      else
        points.dup
      end
    end

    # Ensure points are clockwise in XY plane
    def self.ensure_cw(points)
      if polygon_area_xy(points) > 0
        points.reverse
      else
        points.dup
      end
    end

  end
end
