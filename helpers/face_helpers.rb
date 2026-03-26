# face_helpers.rb - Face geometry utilities
module ProRoof
  module FaceHelpers

    # Check if face is horizontal (normal points up or down)
    def self.horizontal?(face)
      face.normal.z.abs > 0.999
    end

    # Ensure face normal points up (z > 0), reverse if needed
    def self.ensure_upward(face)
      face.reverse! if face.normal.z < 0
    end

    # Get ordered boundary points of a face (counter-clockwise when viewed from above)
    def self.boundary_points(face)
      verts = face.outer_loop.vertices
      pts = verts.map(&:position)

      # Ensure CCW in XY plane
      area = 0.0
      n = pts.length
      n.times do |i|
        p1 = pts[i]
        p2 = pts[(i + 1) % n]
        area += (p1.x * p2.y) - (p2.x * p1.y)
      end

      pts = pts.reverse if area < 0
      pts
    end

    # Get boundary edges as arrays of [start_point, end_point]
    def self.boundary_edges(face)
      pts = boundary_points(face)
      edges = []
      n = pts.length
      n.times do |i|
        edges << [pts[i], pts[(i + 1) % n]]
      end
      edges
    end

    # Calculate face area in model units
    def self.area(face)
      face.area
    end

    # Get centroid of face (2D in XY plane)
    def self.centroid_xy(face)
      pts = boundary_points(face)
      cx = 0.0
      cy = 0.0
      pts.each do |pt|
        cx += pt.x
        cy += pt.y
      end
      Geom::Point3d.new(cx / pts.length, cy / pts.length, pts.first.z)
    end

    # Check if point is inside face polygon (XY plane, ray casting)
    def self.point_on_face?(point, face)
      face.class == Sketchup::Face && point_on_polygon?(point, boundary_points(face))
    end

    # Ray casting point-in-polygon test (XY plane)
    def self.point_on_polygon?(point, polygon_pts)
      n = polygon_pts.length
      inside = false
      j = n - 1
      n.times do |i|
        yi = polygon_pts[i].y
        yj = polygon_pts[j].y
        xi = polygon_pts[i].x
        xj = polygon_pts[j].x

        if ((yi > point.y) != (yj > point.y)) &&
           (point.x < (xj - xi) * (point.y - yi) / (yj - yi) + xi)
          inside = !inside
        end
        j = i
      end
      inside
    end

  end
end
