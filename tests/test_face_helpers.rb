# test_face_helpers.rb - Enterprise tests for face helpers
module ProRoof
  module Tests
    class FaceHelpersTests

      def self.run
        tests = [
          { name: 'horizontal_true_up', method: :test_horizontal_true_up },
          { name: 'horizontal_true_down', method: :test_horizontal_true_down },
          { name: 'horizontal_false', method: :test_horizontal_false },
          { name: 'boundary_points_rectangle', method: :test_boundary_points_rectangle },
          { name: 'boundary_points_triangle', method: :test_boundary_points_triangle },
          { name: 'point_on_face_inside', method: :test_point_on_face_inside },
          { name: 'point_on_face_outside', method: :test_point_on_face_outside },
          { name: 'centroid_rectangle', method: :test_centroid_rectangle }
        ]

        passed = 0
        failed = 0
        failures = []

        tests.each do |test|
          begin
            result = send(test[:method])
            if result
              passed += 1
              puts "\n  \e[32m✓ #{test[:name]}\e[0m"
            else
              failed += 1
              failures << test[:name]
              puts "\n  \e[31m✗ #{test[:name]}\e[0m"
            end
          rescue => e
            failed += 1
            failures << "#{test[:name]}: #{e.message}"
            puts "\n  \e[31m✗ #{test[:name]}: #{e.message}\e[0m"
          end
        end

        { passed: passed, failed: failed, failures: failures }
      end

      def self.test_horizontal_true_up
        model = Sketchup.active_model
        face = model.entities.add_face(
          Geom::Point3d.new(0, 0, 0),
          Geom::Point3d.new(100, 0, 0),
          Geom::Point3d.new(100, 100, 0)
        )
        result = ProRoof::FaceHelpers.horizontal?(face)
        model.entities.erase_entities(face) if face.valid?
        result
      end

      def self.test_horizontal_true_down
        model = Sketchup.active_model
        face = model.entities.add_face(
          Geom::Point3d.new(0, 0, 0),
          Geom::Point3d.new(100, 0, 0),
          Geom::Point3d.new(0, 100, 0)
        )
        result = ProRoof::FaceHelpers.horizontal?(face)
        model.entities.erase_entities(face) if face.valid?
        result
      end

      def self.test_horizontal_false
        model = Sketchup.active_model
        face = model.entities.add_face(
          Geom::Point3d.new(0, 0, 0),
          Geom::Point3d.new(0, 0, 100),
          Geom::Point3d.new(100, 0, 50)
        )
        result = ProRoof::FaceHelpers.horizontal?(face)
        model.entities.erase_entities(face) if face.valid?
        !result
      end

      def self.test_boundary_points_rectangle
        model = Sketchup.active_model
        face = model.entities.add_face(
          Geom::Point3d.new(0, 0, 0),
          Geom::Point3d.new(100, 0, 0),
          Geom::Point3d.new(100, 100, 0),
          Geom::Point3d.new(0, 100, 0)
        )
        pts = ProRoof::FaceHelpers.boundary_points(face)
        model.entities.erase_entities(face) if face.valid?
        pts.length == 4
      end

      def self.test_boundary_points_triangle
        model = Sketchup.active_model
        face = model.entities.add_face(
          Geom::Point3d.new(0, 0, 0),
          Geom::Point3d.new(100, 0, 0),
          Geom::Point3d.new(50, 100, 0)
        )
        pts = ProRoof::FaceHelpers.boundary_points(face)
        model.entities.erase_entities(face) if face.valid?
        pts.length == 3
      end

      def self.test_point_on_face_inside
        model = Sketchup.active_model
        face = model.entities.add_face(
          Geom::Point3d.new(0, 0, 0),
          Geom::Point3d.new(100, 0, 0),
          Geom::Point3d.new(100, 100, 0),
          Geom::Point3d.new(0, 100, 0)
        )
        center = Geom::Point3d.new(50, 50, 0)
        pts = ProRoof::FaceHelpers.boundary_points(face)
        result = ProRoof::FaceHelpers.point_on_polygon?(center, pts)
        model.entities.erase_entities(face) if face.valid?
        result
      end

      def self.test_point_on_face_outside
        model = Sketchup.active_model
        face = model.entities.add_face(
          Geom::Point3d.new(0, 0, 0),
          Geom::Point3d.new(100, 0, 0),
          Geom::Point3d.new(100, 100, 0),
          Geom::Point3d.new(0, 100, 0)
        )
        outside = Geom::Point3d.new(200, 200, 0)
        pts = ProRoof::FaceHelpers.boundary_points(face)
        result = ProRoof::FaceHelpers.point_on_polygon?(outside, pts)
        model.entities.erase_entities(face) if face.valid?
        !result
      end

      def self.test_centroid_rectangle
        model = Sketchup.active_model
        face = model.entities.add_face(
          Geom::Point3d.new(0, 0, 0),
          Geom::Point3d.new(100, 0, 0),
          Geom::Point3d.new(100, 100, 0),
          Geom::Point3d.new(0, 100, 0)
        )
        centroid = ProRoof::FaceHelpers.centroid_xy(face)
        model.entities.erase_entities(face) if face.valid?
        (centroid.x - 50).abs < 1 && (centroid.y - 50).abs < 1
      end

    end
  end
end
