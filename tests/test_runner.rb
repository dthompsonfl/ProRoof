# test_runner.rb - Enterprise-grade test runner for ProRoof
# Comprehensive test suite covering all modules
#
# Usage in Ruby Console:
#   load 'C:/Users/leona/AppData/Roaming/SketchUp/SketchUp 2025/SketchUp/Plugins/ProRoof/tests/test_runner.rb'
#   ProRoof::Tests::Runner.run_all

require_relative 'test_geom_helpers'
require_relative 'test_face_helpers'
require_relative 'test_units_helpers'
require_relative 'test_geometry_generation'
require_relative 'test_wizard'
require_relative 'test_integration'

module ProRoof
  module Tests
    class Runner

      TEST_SUITES = [
        { name: 'Geometry Helpers', klass: GeomHelpersTests },
        { name: 'Face Helpers', klass: FaceHelpersTests },
        { name: 'Units Helpers', klass: UnitsHelpersTests },
        { name: 'Geometry Generation', klass: GeometryGenerationTests },
        { name: 'Wizard', klass: WizardTests },
        { name: 'Integration', klass: IntegrationTests }
      ].freeze

      def self.run_all
        puts
        puts '#' * 70
        puts '#  ProRoof Enterprise Test Suite'
        puts '#' * 70
        puts
        puts "Ruby Version: #{RUBY_VERSION}"
        puts "SketchUp Version: #{Sketchup.version}"
        puts "Model Units: #{ProRoof::UnitsHelpers.current_unit}"
        puts

        total_passed = 0
        total_failed = 0
        suite_results = []

        TEST_SUITES.each do |suite|
          print "Running #{suite[:name]}... "
          $stdout.flush

          begin
            result = suite[:klass].run
            passed = result[:passed]
            failed = result[:failed]
            total_passed += passed
            total_failed += failed
            suite_results << { name: suite[:name], passed: passed, failed: failed, success: failed == 0 }

            if failed == 0
              puts "\e[32m#{passed} tests passed\e[0m"
            else
              puts "\e[31m#{passed} passed, #{failed} failed\e[0m"
            end
          rescue => e
            puts "\e[31mERROR: #{e.message}\e[0m"
            suite_results << { name: suite[:name], error: e.message }
            total_failed += 1
          end
        end

        puts
        puts '#' * 70
        puts '#  Test Results Summary'
        puts '#' * 70
        puts
        puts format_summary_table(suite_results)
        puts
        puts '-' * 70
        puts "Total: #{total_passed} passed, #{total_failed} failed"
        puts '-' * 70

        if total_failed == 0
          puts "\e[32mAll available SketchUp test suites passed in this session; field validation remains required.\e[0m"
          true
        else
          puts "\e[31m✗ SOME TESTS FAILED - Review errors above\e[0m"
          false
        end
      end

      def self.run_suite(suite_name)
        suite = TEST_SUITES.find { |s| s[:name] == suite_name }
        return puts("Suite '#{suite_name}' not found") unless suite

        print "Running #{suite[:name]}... "
        result = suite[:klass].run
        puts "\n#{result[:passed]} passed, #{result[:failed]} failed"
        result[:failed] == 0
      end

      private

      def self.format_summary_table(results)
        lines = []
        lines << '+-' + '-' * 35 + '+--------+--------+'
        lines << '| ' + 'Test Suite'.ljust(35) + ' | Passed | Failed |'
        lines << '+-' + '-' * 35 + '+--------+--------+'

        results.each do |r|
          if r[:error]
            lines << '| ' + r[:name].ljust(35) + ' |   --   |  ERR   |'
          else
            status = r[:success] ? '✓' : '✗'
            lines << '| ' + r[:name].ljust(35) + " | #{r[:passed].to_s.rjust(6)} | #{r[:failed].to_s.rjust(6)} |"
          end
        end

        lines << '+-' + '-' * 35 + '+--------+--------+'
        lines.join("\n")
      end

    end
  end
end
