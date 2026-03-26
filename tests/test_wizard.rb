# test_wizard.rb - Enterprise tests for wizard functionality
module ProRoof
  module Tests
    class WizardTests

      def self.run
        tests = [
          { name: 'wizard_controller_init', method: :test_wizard_controller_init },
          { name: 'wizard_defaults', method: :test_wizard_defaults },
          { name: 'roof_types_available', method: :test_roof_types_available },
          { name: 'pitch_presets_available', method: :test_pitch_presets_available },
          { name: 'industry_standard_defaults', method: :test_industry_standard_defaults }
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

      def self.test_wizard_controller_init
        wizard = ProRoof::Wizard::WizardController.new
        !wizard.nil?
      end

      def self.test_wizard_defaults
        wizard = ProRoof::Wizard::WizardController.new
        wizard.instance_variable_get(:@pitch) == ProRoof::Wizard::WizardController::DEFAULTS[:pitch_degrees]
      end

      def self.test_roof_types_available
        types = ProRoof::Wizard::WizardController::ROOF_TYPES
        types.key?(:hip) && types.key?(:gable) && types.key?(:mansard) && types.key?(:shed)
      end

      def self.test_pitch_presets_available
        presets = ProRoof::Wizard::WizardController::DEFAULTS[:pitch_presets]
        presets.length >= 4
      end

      def self.test_industry_standard_defaults
        defaults = ProRoof::Wizard::WizardController::DEFAULTS

        # Industry standard pitch is typically 30° for residential
        assert_in_delta(defaults[:pitch_degrees], 30.0, 0.1)

        # Standard overhang is typically 300-600mm
        assert_in_range(defaults[:overhang_mm], 200, 600)

        # Fascia depth typically 150-200mm
        assert_in_range(defaults[:fascia_mm], 100, 250)

        # Soffit width typically 400-600mm
        assert_in_range(defaults[:soffit_mm], 300, 700)

        true
      end

      def self.assert_in_delta(actual, expected, delta, msg = nil)
        msg ||= "Expected #{expected} ± #{delta}, got #{actual}"
        (actual - expected).abs <= delta || raise(AssertionError.new(msg))
      end

      def self.assert_in_range(value, min, max, msg = nil)
        msg ||= "Expected #{value} to be between #{min} and #{max}"
        (value >= min && value <= max) || raise(AssertionError.new(msg))
      end

      class AssertionError < StandardError; end
    end
  end
end
