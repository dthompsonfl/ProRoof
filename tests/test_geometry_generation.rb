# test_geometry_generation.rb - Enterprise tests for roof geometry generation
module ProRoof
  module Tests
    class GeometryGenerationTests

      def self.run
        tests = [
          { name: 'hip_calculator_returns_hash', method: :test_hip_calculator_returns_hash },
          { name: 'hip_calculator_has_faces', method: :test_hip_calculator_has_faces },
          { name: 'gable_calculator_returns_hash', method: :test_gable_calculator_returns_hash },
          { name: 'shed_calculator_returns_hash', method: :test_shed_calculator_returns_hash },
          { name: 'mansard_calculator_returns_hash', method: :test_mansard_calculator_returns_hash },
          { name: 'zone_divider_single_zone', method: :test_zone_divider_single_zone },
          { name: 'zone_divider_two_zones', method: :test_zone_divider_two_zones }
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

      def self.square_boundary(size = 5000)
        z = 0
        [
          Geom::Point3d.new(0, 0, z),
          Geom::Point3d.new(size, 0, z),
          Geom::Point3d.new(size, size, z),
          Geom::Point3d.new(0, size, z)
        ]
      end

      def self.test_hip_calculator_returns_hash
        boundary = square_boundary
        ridge_start = Geom::Point3d.new(1000, 2500, 0)
        ridge_end = Geom::Point3d.new(4000, 2500, 0)
        result = ProRoof::Geometry::RidgeCalculator.hip(boundary, ridge_start, ridge_end, 30, 300)
        result.is_a?(Hash) && result.key?(:faces) && result.key?(:eave) && result.key?(:ridge)
      end

      def self.test_hip_calculator_has_faces
        boundary = square_boundary
        ridge_start = Geom::Point3d.new(1000, 2500, 0)
        ridge_end = Geom::Point3d.new(4000, 2500, 0)
        result = ProRoof::Geometry::RidgeCalculator.hip(boundary, ridge_start, ridge_end, 30, 300)
        result[:faces].is_a?(Array) && result[:faces].length >= 4
      end

      def self.test_gable_calculator_returns_hash
        boundary = square_boundary
        ridge_start = Geom::Point3d.new(2500, 0, 0)
        ridge_end = Geom::Point3d.new(2500, 5000, 0)
        result = ProRoof::Geometry::RidgeCalculator.gable(boundary, ridge_start, ridge_end, 30, 300)
        result.is_a?(Hash) && result.key?(:faces)
      end

      def self.test_shed_calculator_returns_hash
        boundary = square_boundary
        high_edge_start = Geom::Point3d.new(0, 0, 0)
        high_edge_end = Geom::Point3d.new(5000, 0, 0)
        result = ProRoof::Geometry::RidgeCalculator.shed(boundary, high_edge_start, high_edge_end, 15, 300)
        result.is_a?(Hash) && result.key?(:faces)
      end

      def self.test_mansard_calculator_returns_hash
        boundary = square_boundary
        ridge_start = Geom::Point3d.new(1000, 2500, 0)
        ridge_end = Geom::Point3d.new(4000, 2500, 0)
        result = ProRoof::Geometry::RidgeCalculator.mansard(
          boundary, ridge_start, ridge_end, 60, 30, 1200.to_l, 300
        )
        result.is_a?(Hash) && result.key?(:lower_faces) && result.key?(:upper_faces)
      end

      def self.test_zone_divider_single_zone
        boundary = square_boundary(10000)
        zones = ProRoof::Geometry::ZoneDivider.divide(boundary, [])
        zones.length == 1
      end

      def self.test_zone_divider_two_zones
        boundary = [
          Geom::Point3d.new(0, 0, 0),
          Geom::Point3d.new(10000, 0, 0),
          Geom::Point3d.new(10000, 6000, 0),
          Geom::Point3d.new(0, 6000, 0)
        ]

        divider = [
          Geom::Point3d.new(5000, 0, 0),
          Geom::Point3d.new(5000, 6000, 0)
        ]

        zones = ProRoof::Geometry::ZoneDivider.divide(boundary, [divider])
        zones.length >= 2
      end

    end
  end
end
