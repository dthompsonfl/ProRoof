# test_integration.rb - Enterprise integration tests for ProRoof
# Tests the full workflow: create face, generate roof, verify geometry
#
# Usage:
#   load 'C:/Users/leona/AppData/Roaming/SketchUp/SketchUp 2025/SketchUp/Plugins/ProRoof/tests/test_integration.rb'
#   ProRoof::Tests::IntegrationTests.run

module ProRoof
  module Tests
    class IntegrationTests

      def self.run
        tests = [
          { name: 'hip_roof_rectangle', method: :test_hip_roof_rectangle },
          { name: 'gable_roof_rectangle', method: :test_gable_roof_rectangle },
          { name: 'shed_roof_rectangle', method: :test_shed_roof_rectangle },
          { name: 'mansard_roof_rectangle', method: :test_mansard_roof_rectangle },
          { name: 'zone_division', method: :test_zone_division },
          { name: 'roof_cleanup', method: :test_roof_cleanup }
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

      # Test 1: Create a rectangle face and generate a hip roof
      def self.test_hip_roof_rectangle
        model = Sketchup.active_model
        model.start_operation('Test: Hip Roof', true)

        begin
          # Create a 5000x3000mm rectangle face
          face = model.active_entities.add_face(
            [0, 0, 0], [5000, 0, 0], [5000, 3000, 0], [0, 3000, 0]
          )

          return abort_test('could not create face') unless face

          # Generate hip roof
          roof = ProRoof::Geometry::HipGenerator.generate(face, 30, 300, 150, 400, 100)

          return abort_test('roof group invalid') unless roof && roof.valid?

          entities = roof.entities.to_a
          faces = entities.select { |e| e.is_a?(Sketchup::Face) && e.valid? }

          return abort_test("only #{faces.length} faces") unless faces.length >= 4

          model.abort_operation  # Clean up test
          true
        rescue => e
          model.abort_operation
          raise e
        end
      end

      # Test 2: Create a rectangle face and generate a gable roof
      def self.test_gable_roof_rectangle
        model = Sketchup.active_model
        model.start_operation('Test: Gable Roof', true)

        begin
          face = model.active_entities.add_face(
            [0, 0, 0], [6000, 0, 0], [6000, 4000, 0], [0, 4000, 0]
          )

          return abort_test('could not create face') unless face

          roof = ProRoof::Geometry::GableGenerator.generate(face, 25, 300, 150, 400, 100)

          return abort_test('roof group invalid') unless roof && roof.valid?

          entities = roof.entities.to_a
          faces = entities.select { |e| e.is_a?(Sketchup::Face) && e.valid? }

          return abort_test("only #{faces.length} faces") unless faces.length >= 3

          model.abort_operation
          true
        rescue => e
          model.abort_operation
          raise e
        end
      end

      # Test 3: Shed roof
      def self.test_shed_roof_rectangle
        model = Sketchup.active_model
        model.start_operation('Test: Shed Roof', true)

        begin
          face = model.active_entities.add_face(
            [0, 0, 0], [4000, 0, 0], [4000, 3000, 0], [0, 3000, 0]
          )

          return abort_test('could not create face') unless face

          roof = ProRoof::Geometry::ShedGenerator.generate(face, 15, 0, 300, 150, 400)

          return abort_test('roof group invalid') unless roof && roof.valid?

          entities = roof.entities.to_a
          faces = entities.select { |e| e.is_a?(Sketchup::Face) && e.valid? }

          return abort_test('no faces') if faces.empty?

          model.abort_operation
          true
        rescue => e
          model.abort_operation
          raise e
        end
      end

      # Test 4: Mansard roof
      def self.test_mansard_roof_rectangle
        model = Sketchup.active_model
        model.start_operation('Test: Mansard Roof', true)

        begin
          face = model.active_entities.add_face(
            [0, 0, 0], [5000, 0, 0], [5000, 5000, 0], [0, 5000, 0]
          )

          return abort_test('could not create face') unless face

          roof = ProRoof::Geometry::MansardGenerator.generate(
            face, 60, 30, 1200.to_l, 300, 150, 400, 100
          )

          return abort_test('roof group invalid') unless roof && roof.valid?

          entities = roof.entities.to_a
          faces = entities.select { |e| e.is_a?(Sketchup::Face) && e.valid? }

          return abort_test("only #{faces.length} faces") unless faces.length >= 4

          model.abort_operation
          true
        rescue => e
          model.abort_operation
          raise e
        end
      end

      # Test 5: Zone division
      def self.test_zone_division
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

      # Test 6: Roof cleanup produces valid geometry
      def self.test_roof_cleanup
        model = Sketchup.active_model
        model.start_operation('Test: Roof Cleanup', true)

        begin
          face = model.active_entities.add_face(
            [0, 0, 0], [3000, 0, 0], [3000, 3000, 0], [0, 3000, 0]
          )

          return abort_test('could not create face') unless face

          roof = ProRoof::Geometry::HipGenerator.generate(face, 30, 0, 0, 0, 0)

          return abort_test('roof group invalid') unless roof && roof.valid?

          # Verify all faces have upward normals
          entities = roof.entities.to_a
          faces = entities.select { |e| e.is_a?(Sketchup::Face) && e.valid? }

          return abort_test('no faces created') if faces.empty?

          # Check that faces point upward
          all_upward = faces.all? { |f| f.normal.z > 0 }

          return abort_test('some faces do not point upward') unless all_upward

          model.abort_operation
          true
        rescue => e
          model.abort_operation
          raise e
        end
      end

      private

      def self.abort_test(msg)
        puts " - #{msg}"
        false
      end

    end
  end
end
