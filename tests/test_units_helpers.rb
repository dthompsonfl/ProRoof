# test_units_helpers.rb - Enterprise tests for units helpers
module ProRoof
  module Tests
    class UnitsHelpersTests

      def self.run
        tests = [
          { name: 'current_unit', method: :test_current_unit },
          { name: 'unit_name', method: :test_unit_name },
          { name: 'defaults_returns_hash', method: :test_defaults_returns_hash },
          { name: 'defaults_contains_required_keys', method: :test_defaults_contains_required_keys },
          { name: 'to_length_from_length', method: :test_to_length_from_length },
          { name: 'to_length_from_string', method: :test_to_length_from_string },
          { name: 'to_length_from_numeric', method: :test_to_length_from_numeric }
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

      def self.test_current_unit
        unit = ProRoof::UnitsHelpers.current_unit
        [:inches, :feet, :mm, :cm, :m].include?(unit)
      end

      def self.test_unit_name
        name = ProRoof::UnitsHelpers.unit_name
        !name.nil? && name.length > 0
      end

      def self.test_defaults_returns_hash
        defaults = ProRoof::UnitsHelpers.defaults
        defaults.is_a?(Hash)
      end

      def self.test_defaults_contains_required_keys
        defaults = ProRoof::UnitsHelpers.defaults
        required_keys = [:overhang, :fascia, :soffit, :cap, :gable, :break_height]
        required_keys.all? { |k| defaults.key?(k) }
      end

      def self.test_to_length_from_length
        len = 100.to_l
        result = ProRoof::UnitsHelpers.to_length(len)
        result.is_a?(Length) && result == len
      end

      def self.test_to_length_from_string
        result = ProRoof::UnitsHelpers.to_length('100')
        result.is_a?(Length)
      end

      def self.test_to_length_from_numeric
        result = ProRoof::UnitsHelpers.to_length(100)
        result.is_a?(Length)
      end

    end
  end
end
