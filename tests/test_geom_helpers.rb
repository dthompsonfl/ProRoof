# test_geom_helpers.rb - Enterprise tests for geometry helpers
module ProRoof
  module Tests
    class GeomHelpersTests

      def self.run
        tests = [
          # Pitch parsing tests
          { name: 'parse_pitch_degrees', method: :test_parse_pitch_degrees },
          { name: 'parse_pitch_ratio_1_2', method: :test_parse_pitch_ratio_1_2 },
          { name: 'parse_pitch_ratio_1_3', method: :test_parse_pitch_ratio_1_3 },
          { name: 'parse_pitch_height', method: :test_parse_pitch_height },
          { name: 'parse_pitch_invalid', method: :test_parse_pitch_invalid },
          { name: 'parse_pitch_zero', method: :test_parse_pitch_zero },
          { name: 'parse_pitch_90', method: :test_parse_pitch_90 },

          # Polygon tests
          { name: 'offset_polygon_positive', method: :test_offset_polygon_positive },
          { name: 'offset_polygon_negative', method: :test_offset_polygon_negative },
          { name: 'offset_polygon_zero', method: :test_offset_polygon_zero },
          { name: 'valid_polygon_rectangle', method: :test_valid_polygon_rectangle },
          { name: 'valid_polygon_triangle', method: :test_valid_polygon_triangle },
          { name: 'valid_polygon_invalid', method: :test_valid_polygon_invalid },

          # CCW/CW ordering
          { name: 'ensure_ccw', method: :test_ensure_ccw },
          { name: 'ensure_cw', method: :test_ensure_cw },

          # Distance tests
          { name: 'point_to_segment_middle', method: :test_point_to_segment_middle },
          { name: 'point_to_segment_endpoint', method: :test_point_to_segment_endpoint },
          { name: 'point_to_segment_outside', method: :test_point_to_segment_outside },
          { name: 'min_distance_to_boundary', method: :test_min_distance_to_boundary },

          # Intersection tests
          { name: 'segment_intersection_crossing', method: :test_segment_intersection_crossing },
          { name: 'segment_intersection_parallel', method: :test_segment_intersection_parallel },
          { name: 'segment_intersection_no_intersect', method: :test_segment_intersection_no_intersect },

          # Utility tests
          { name: 'midpoint', method: :test_midpoint },
          { name: 'flat_length', method: :test_flat_length },
          { name: 'polygon_area_positive', method: :test_polygon_area_positive },
          { name: 'polygon_area_negative', method: :test_polygon_area_negative }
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

      # ========== Pitch Parsing Tests ==========

      def self.test_parse_pitch_degrees
        result = ProRoof::GeomHelpers.parse_pitch('30')
        assert_in_delta(result, 30.0, 0.001)
      end

      def self.test_parse_pitch_ratio_1_2
        result = ProRoof::GeomHelpers.parse_pitch('1:2')
        expected = Math.atan2(1, 2) * 180.0 / Math::PI
        assert_in_delta(result, expected, 0.001)
      end

      def self.test_parse_pitch_ratio_1_3
        result = ProRoof::GeomHelpers.parse_pitch('1:3')
        expected = Math.atan2(1, 3) * 180.0 / Math::PI
        assert_in_delta(result, expected, 0.001)
      end

      def self.test_parse_pitch_height
        result = ProRoof::GeomHelpers.parse_pitch('^500', 1000)
        expected = Math.atan2(500, 1000) * 180.0 / Math::PI
        assert_in_delta(result, expected, 0.001)
      end

      def self.test_parse_pitch_invalid
        result = ProRoof::GeomHelpers.parse_pitch('invalid')
        assert_nil(result)
      end

      def self.test_parse_pitch_zero
        result = ProRoof::GeomHelpers.parse_pitch('0')
        assert_nil(result)
      end

      def self.test_parse_pitch_90
        result = ProRoof::GeomHelpers.parse_pitch('90')
        assert_nil(result)  # 90 degrees is not valid
      end

      # ========== Polygon Tests ==========

      def self.test_offset_polygon_positive
        pts = square_polygon(100)
        offset = ProRoof::GeomHelpers.offset_polygon(pts, 10)
        assert_equal(offset.length, 4)

        # Check that offset points are further from center
        center = Geom::Point3d.new(50, 50, 0)
        orig_dist = pts[0].distance(center)
        offset_dist = offset[0].distance(center)
        offset_dist > orig_dist
      end

      def self.test_offset_polygon_negative
        pts = square_polygon(100)
        offset = ProRoof::GeomHelpers.offset_polygon(pts, -10)
        assert_equal(offset.length, 4)
        true
      end

      def self.test_offset_polygon_zero
        pts = square_polygon(100)
        offset = ProRoof::GeomHelpers.offset_polygon(pts, 0)
        assert_equal(offset.length, 4)
        true
      end

      def self.test_valid_polygon_rectangle
        pts = square_polygon(100)
        ProRoof::GeomHelpers.valid_polygon?(pts)
      end

      def self.test_valid_polygon_triangle
        pts = [
          Geom::Point3d.new(0, 0, 0),
          Geom::Point3d.new(100, 0, 0),
          Geom::Point3d.new(50, 100, 0)
        ]
        ProRoof::GeomHelpers.valid_polygon?(pts)
      end

      def self.test_valid_polygon_invalid
        pts = [
          Geom::Point3d.new(0, 0, 0),
          Geom::Point3d.new(100, 0, 0)
        ]
        !ProRoof::GeomHelpers.valid_polygon?(pts)
      end

      # ========== Ordering Tests ==========

      def self.test_ensure_ccw
        # CW points should be reversed
        pts = [
          Geom::Point3d.new(0, 0, 0),
          Geom::Point3d.new(0, 100, 0),
          Geom::Point3d.new(100, 100, 0),
          Geom::Point3d.new(100, 0, 0)
        ]
        ccw = ProRoof::GeomHelpers.ensure_ccw(pts)
        area = ProRoof::GeomHelpers.polygon_area_xy(ccw)
        area > 0
      end

      def self.test_ensure_cw
        # CCW points should be reversed
        pts = [
          Geom::Point3d.new(0, 0, 0),
          Geom::Point3d.new(100, 0, 0),
          Geom::Point3d.new(100, 100, 0),
          Geom::Point3d.new(0, 100, 0)
        ]
        cw = ProRoof::GeomHelpers.ensure_cw(pts)
        area = ProRoof::GeomHelpers.polygon_area_xy(cw)
        area < 0
      end

      # ========== Distance Tests ==========

      def self.test_point_to_segment_middle
        pt = Geom::Point3d.new(5, 0, 0)
        seg_start = Geom::Point3d.new(0, 0, 0)
        seg_end = Geom::Point3d.new(10, 0, 0)
        dist = ProRoof::GeomHelpers.point_to_segment_distance(pt, seg_start, seg_end)
        assert_in_delta(dist, 0.0, 0.001)
      end

      def self.test_point_to_segment_endpoint
        pt = Geom::Point3d.new(0, 0, 0)
        seg_start = Geom::Point3d.new(0, 0, 0)
        seg_end = Geom::Point3d.new(10, 0, 0)
        dist = ProRoof::GeomHelpers.point_to_segment_distance(pt, seg_start, seg_end)
        assert_in_delta(dist, 0.0, 0.001)
      end

      def self.test_point_to_segment_outside
        pt = Geom::Point3d.new(5, 5, 0)
        seg_start = Geom::Point3d.new(0, 0, 0)
        seg_end = Geom::Point3d.new(10, 0, 0)
        dist = ProRoof::GeomHelpers.point_to_segment_distance(pt, seg_start, seg_end)
        assert_in_delta(dist, 5.0, 0.001)
      end

      def self.test_min_distance_to_boundary
        pts = square_polygon(100)
        center = Geom::Point3d.new(50, 50, 0)
        dist = ProRoof::GeomHelpers.min_distance_to_boundary(center, pts)
        assert_in_delta(dist, 50.0, 0.001)
      end

      # ========== Intersection Tests ==========

      def self.test_segment_intersection_crossing
        a1 = Geom::Point3d.new(0, 0, 0)
        a2 = Geom::Point3d.new(10, 10, 0)
        b1 = Geom::Point3d.new(0, 10, 0)
        b2 = Geom::Point3d.new(10, 0, 0)
        result = ProRoof::GeomHelpers.segment_intersection_2d(a1, a2, b1, b2)
        return false unless result

        pt, t1, t2 = result
        dist = pt.distance(Geom::Point3d.new(5, 5, 0))
        dist < 0.001 && t1 > 0 && t1 < 1 && t2 > 0 && t2 < 1
      end

      def self.test_segment_intersection_parallel
        a1 = Geom::Point3d.new(0, 0, 0)
        a2 = Geom::Point3d.new(10, 0, 0)
        b1 = Geom::Point3d.new(0, 10, 0)
        b2 = Geom::Point3d.new(10, 10, 0)
        result = ProRoof::GeomHelpers.segment_intersection_2d(a1, a2, b1, b2)
        result.nil?  # Parallel lines don't intersect
      end

      def self.test_segment_intersection_no_intersect
        a1 = Geom::Point3d.new(0, 0, 0)
        a2 = Geom::Point3d.new(5, 5, 0)
        b1 = Geom::Point3d.new(10, 0, 0)
        b2 = Geom::Point3d.new(10, 10, 0)
        result = ProRoof::GeomHelpers.segment_intersection_2d(a1, a2, b1, b2)
        result.nil?  # Non-intersecting segments
      end

      # ========== Utility Tests ==========

      def self.test_midpoint
        p1 = Geom::Point3d.new(0, 0, 0)
        p2 = Geom::Point3d.new(10, 10, 10)
        mid = ProRoof::GeomHelpers.midpoint(p1, p2)
        mid.x == 5 && mid.y == 5 && mid.z == 5
      end

      def self.test_flat_length
        p1 = Geom::Point3d.new(0, 0, 0)
        p2 = Geom::Point3d.new(3, 4, 0)
        len = ProRoof::GeomHelpers.flat_length(p1, p2)
        assert_in_delta(len, 5.0, 0.001)
      end

      def self.test_polygon_area_positive
        pts = [
          Geom::Point3d.new(0, 0, 0),
          Geom::Point3d.new(100, 0, 0),
          Geom::Point3d.new(100, 100, 0)
        ]
        area = ProRoof::GeomHelpers.polygon_area_xy(pts)
        area > 0
      end

      def self.test_polygon_area_negative
        pts = [
          Geom::Point3d.new(0, 0, 0),
          Geom::Point3d.new(100, 100, 0),
          Geom::Point3d.new(100, 0, 0)
        ]
        area = ProRoof::GeomHelpers.polygon_area_xy(pts)
        area < 0
      end

      # ========== Test Helpers ==========

      def self.square_polygon(size)
        [
          Geom::Point3d.new(0, 0, 0),
          Geom::Point3d.new(size, 0, 0),
          Geom::Point3d.new(size, size, 0),
          Geom::Point3d.new(0, size, 0)
        ]
      end

      def self.assert_equal(actual, expected, msg = nil)
        msg ||= "Expected #{expected.inspect}, got #{actual.inspect}"
        actual == expected || raise(AssertionError.new(msg))
      end

      def self.assert_in_delta(actual, expected, delta, msg = nil)
        msg ||= "Expected #{expected} ± #{delta}, got #{actual}"
        (actual - expected).abs <= delta || raise(AssertionError.new(msg))
      end

      def self.assert_true(value, msg = nil)
        msg ||= "Expected true, got #{value.inspect}"
        value || raise(AssertionError.new(msg))
      end

      def self.assert_nil(value, msg = nil)
        msg ||= "Expected nil, got #{value.inspect}"
        value.nil? || raise(AssertionError.new(msg))
      end

      class AssertionError < StandardError; end
    end
  end
end
