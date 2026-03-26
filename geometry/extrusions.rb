# extrusions.rb - Generate fascia, soffit, ridge caps
module ProRoof
  module Geometry
    module Extrusions

      # Generate fascia (vertical board below eaves)
      # @param entities [Sketchup::Entities] Target entities collection
      # @param eave_pts [Array<Geom::Point3d>] Eave boundary points (top of fascia)
      # @param fascia_depth [Length] How far down the fascia extends
      # @return [Array<Sketchup::Face>] Created faces
      def self.generate_fascia(entities, eave_pts, fascia_depth)
        return [] if fascia_depth <= 0
        faces = []
        n = eave_pts.length
        bottom_pts = eave_pts.map do |pt|
          Geom::Point3d.new(pt.x, pt.y, pt.z - fascia_depth)
        end

        n.times do |i|
          top1 = eave_pts[i]
          top2 = eave_pts[(i + 1) % n]
          bot1 = bottom_pts[i]
          bot2 = bottom_pts[(i + 1) % n]

          face = entities.add_face(top1, top2, bot2, bot1)
          face.reverse! if face && face.normal.z > 0  # face should point outward
          faces << face if face
        end

        faces
      end

      # Generate soffit (horizontal board under eaves)
      # @param entities [Sketchup::Entities] Target entities collection
      # @param eave_pts [Array<Geom::Point3d>] Eave boundary points (outer edge)
      # @param soffit_width [Length] Width of soffit (inward from eave)
      # @param soffit_drop [Length] How far below eave the soffit sits
      # @return [Array<Sketchup::Face>] Created faces
      def self.generate_soffit(entities, eave_pts, soffit_width, soffit_drop = 0)
        return [] if soffit_width <= 0

        faces = []

        # Inner edge of soffit (offset inward from eave)
        inner_pts = ProRoof::GeomHelpers.offset_polygon(eave_pts, -soffit_width)

        # Drop soffit below eave
        eave_dropped = eave_pts.map do |pt|
          Geom::Point3d.new(pt.x, pt.y, pt.z - soffit_drop)
        end
        inner_dropped = inner_pts.map do |pt|
          Geom::Point3d.new(pt.x, pt.y, pt.z - soffit_drop)
        end

        # Create soffit face (between eave and inner edge)
        n = eave_dropped.length
        m = inner_dropped.length

        n.times do |i|
          outer1 = eave_dropped[i]
          outer2 = eave_dropped[(i + 1) % n]

          # Find closest inner points
          inner1 = inner_dropped.min_by { |ip| ProRoof::GeomHelpers.flat_length(outer1, ip) }
          inner2 = inner_dropped.min_by { |ip| ProRoof::GeomHelpers.flat_length(outer2, ip) }

          if inner1 == inner2
            face = entities.add_face(outer1, outer2, inner1)
          else
            face = entities.add_face(outer1, outer2, inner2, inner1)
          end

          face.reverse! if face && face.normal.z > 0
          faces << face if face
        end

        faces
      end

      # Generate ridge cap (small triangular strip along ridge)
      # @param entities [Sketchup::Entities] Target entities collection
      # @param ridge_pts [Array<Geom::Point3d>] Ridge line points
      # @param pitch_degrees [Float] Roof pitch in degrees
      # @param cap_width [Length] Width of cap on each side of ridge
      # @return [Array<Sketchup::Face>] Created faces
      def self.generate_ridge_cap(entities, ridge_pts, pitch_degrees, cap_width)
        return [] if ridge_pts.length < 2 || cap_width <= 0

        faces = []
        pitch_rad = pitch_degrees.degrees

        ridge_pts.each_cons(2) do |p1, p2|
          # Create cap profile: small triangle sitting on ridge
          ridge_vec = p2 - p1
          ridge_dir = Geom::Vector3d.new(ridge_vec.x, ridge_vec.y, 0).normalize

          # Perpendicular in XY
          perp = Geom::Vector3d.new(-ridge_dir.y, ridge_dir.x, 0)

          # Cap flares out on each side at the roof pitch angle
          flare_height = cap_width * Math.tan(pitch_rad / 2.0)

          # Left side of cap
          left1 = Geom::Point3d.new(
            p1.x - perp.x * cap_width,
            p1.y - perp.y * cap_width,
            p1.z - flare_height
          )
          left2 = Geom::Point3d.new(
            p2.x - perp.x * cap_width,
            p2.y - perp.y * cap_width,
            p2.z - flare_height
          )

          # Right side of cap
          right1 = Geom::Point3d.new(
            p1.x + perp.x * cap_width,
            p1.y + perp.y * cap_width,
            p1.z - flare_height
          )
          right2 = Geom::Point3d.new(
            p2.x + perp.x * cap_width,
            p2.y + perp.y * cap_width,
            p2.z - flare_height
          )

          # Top face of cap
          face = entities.add_face(p1, p2, right2, left2)
          faces << face if face

          # Left slope
          face = entities.add_face(left1, left2, p1)
          faces << face if face

          # Right slope
          face = entities.add_face(p1, right2, right1)
          faces << face if face
        end

        faces
      end

      # Generate hip cap (along hip lines where two slopes meet)
      # @param entities [Sketchup::Entities] Target entities collection
      # @param hip_start [Geom::Point3d] Start of hip line
      # @param hip_end [Geom::Point3d] End of hip line (ridge or eave)
      # @param pitch_degrees [Float] Roof pitch
      # @param cap_width [Length] Width of cap
      # @return [Array<Sketchup::Face>] Created faces
      def self.generate_hip_cap(entities, hip_start, hip_end, pitch_degrees, cap_width)
        return [] if cap_width <= 0

        faces = []
        pitch_rad = pitch_degrees.degrees

        hip_vec = hip_end - hip_start
        hip_dir = Geom::Vector3d.new(hip_vec.x, hip_vec.y, 0).normalize
        perp = Geom::Vector3d.new(-hip_dir.y, hip_dir.x, 0)

        flare = cap_width * Math.tan(pitch_rad / 2.0)

        # Create cap strip along hip
        left_start = Geom::Point3d.new(
          hip_start.x - perp.x * cap_width,
          hip_start.y - perp.y * cap_width,
          hip_start.z - flare
        )
        left_end = Geom::Point3d.new(
          hip_end.x - perp.x * cap_width,
          hip_end.y - perp.y * cap_width,
          hip_end.z - flare
        )
        right_start = Geom::Point3d.new(
          hip_start.x + perp.x * cap_width,
          hip_start.y + perp.y * cap_width,
          hip_start.z - flare
        )
        right_end = Geom::Point3d.new(
          hip_end.x + perp.x * cap_width,
          hip_end.y + perp.y * cap_width,
          hip_end.z - flare
        )

        # Top face
        face = entities.add_face(hip_start, hip_end, left_end, left_start)
        faces << face if face

        # Side faces
        face = entities.add_face(left_start, left_end, hip_start)
        faces << face if face

        face = entities.add_face(hip_start, right_end, right_start)
        faces << face if face

        faces
      end

    end
  end
end
