# icon_library.rb - SVG icon generation for ProRoof toolbar
# Generates icons as SVG files for use in toolbar
module ProRoof
  module IconLibrary

    ICON_SIZE = 48
    ICONS_DIR = File.join(File.dirname(__FILE__), 'icons')

    COLORS = {
      hip:     { primary: '#2E86AB', secondary: '#1B4965', accent: '#A9D6E5' },
      gable:   { primary: '#E07A5F', secondary: '#BC4749', accent: '#F4D1AE' },
      mansard: { primary: '#7B2D8E', secondary: '#5A189A', accent: '#E0AAFF' },
      shed:    { primary: '#52B788', secondary: '#2D6A4F', accent: '#95D5B2' },
      zone:    { primary: '#F77F00', secondary: '#D62828', accent: '#FCBF49' },
      slope:   { primary: '#6C757D', secondary: '#495057', accent: '#ADB5BD' },
      wizard:  { primary: '#4A90D9', secondary: '#2E5A8A', accent: '#A8D4F0' },
      help:    { primary: '#5B9BD5', secondary: '#3A6B9A', accent: '#C8E0F4' }
    }.freeze

    def self.generate_all
      Dir.mkdir(ICONS_DIR) unless File.exist?(ICONS_DIR)
      generate_hip_icons
      generate_gable_icons
      generate_mansard_icons
      generate_shed_icons
      generate_zone_icons
      generate_slope_icons
      generate_wizard_icons
      generate_help_icons
      puts '[ProRoof] Generated all toolbar icons'
    end

    def self.generate_hip_icons
      [24, 32, 48].each do |size|
        svg = build_svg(size) do |s|
          s << %Q{<polygon points="#{scale(24,size)},#{scale(8,size)} #{scale(44,size)},#{scale(28,size)} #{scale(24,size)},#{scale(36,size)} #{scale(4,size)},#{scale(28,size)}" fill="#{COLORS[:hip][:primary]}" stroke="#{COLORS[:hip][:secondary]}" stroke-width="#{scale(1.5,size)}"/>}
          s << %Q{<polygon points="#{scale(4,size)},#{scale(28,size)} #{scale(24,size)},#{scale(36,size)} #{scale(24,size)},#{scale(44,size)} #{scale(4,size)},#{scale(36,size)}" fill="#{COLORS[:hip][:secondary]}" stroke="#{COLORS[:hip][:secondary]}" stroke-width="#{scale(1,size)}"/>}
          s << %Q{<polygon points="#{scale(44,size)},#{scale(28,size)} #{scale(24,size)},#{scale(36,size)} #{scale(24,size)},#{scale(44,size)} #{scale(44,size)},#{scale(36,size)}" fill="#{COLORS[:hip][:accent]}" stroke="#{COLORS[:hip][:secondary]}" stroke-width="#{scale(1,size)}"/>}
          s << %Q{<line x1="#{scale(24,size)}" y1="#{scale(8,size)}" x2="#{scale(24,size)}" y2="#{scale(44,size)}" stroke="#{COLORS[:hip][:secondary]}" stroke-width="#{scale(1.5,size)}"/>}
          s << %Q{<rect x="#{scale(2,size)}" y="#{scale(44,size)}" width="#{scale(44,size)}" height="#{scale(2,size)}" fill="#{COLORS[:hip][:secondary]}"/>}
        end
        write_svg("hip_#{size}.svg", svg)
      end
    end

    def self.generate_gable_icons
      [24, 32, 48].each do |size|
        svg = build_svg(size) do |s|
          s << %Q{<polygon points="#{scale(4,size)},#{scale(20,size)} #{scale(44,size)},#{scale(20,size)} #{scale(24,size)},#{scale(6,size)}" fill="#{COLORS[:gable][:primary]}" stroke="#{COLORS[:gable][:secondary]}" stroke-width="#{scale(1.5,size)}"/>}
          s << %Q{<rect x="#{scale(4,size)}" y="#{scale(20,size)}" width="#{scale(40,size)}" height="#{scale(24,size)}" fill="#{COLORS[:gable][:accent]}" stroke="#{COLORS[:gable][:secondary]}" stroke-width="#{scale(1,size)}"/>}
          s << %Q{<line x1="#{scale(24,size)}" y1="#{scale(6,size)}" x2="#{scale(24,size)}" y2="#{scale(44,size)}" stroke="#{COLORS[:gable][:secondary]}" stroke-width="#{scale(1.5,size)}"/>}
          s << %Q{<line x1="#{scale(4,size)}" y1="#{scale(20,size)}" x2="#{scale(44,size)}" y2="#{scale(20,size)}" stroke="#{COLORS[:gable][:secondary]}" stroke-width="#{scale(1.5,size)}"/>}
        end
        write_svg("gable_#{size}.svg", svg)
      end
    end

    def self.generate_mansard_icons
      [24, 32, 48].each do |size|
        svg = build_svg(size) do |s|
          s << %Q{<rect x="#{scale(4,size)}" y="#{scale(12,size)}" width="#{scale(40,size)}" height="#{scale(8,size)}" fill="#{COLORS[:mansard][:primary]}" stroke="#{COLORS[:mansard][:secondary]}" stroke-width="#{scale(1.5,size)}"/>}
          s << %Q{<polygon points="#{scale(4,size)},#{scale(20,size)} #{scale(44,size)},#{scale(20,size)} #{scale(24,size)},#{scale(6,size)}" fill="#{COLORS[:mansard][:secondary]}" stroke="#{COLORS[:mansard][:secondary]}" stroke-width="#{scale(1,size)}"/>}
          s << %Q{<rect x="#{scale(4,size)}" y="#{scale(20,size)}" width="#{scale(40,size)}" height="#{scale(24,size)}" fill="#{COLORS[:mansard][:accent]}" stroke="#{COLORS[:mansard][:secondary]}" stroke-width="#{scale(1,size)}"/>}
          s << %Q{<line x1="#{scale(4,size)}" y1="#{scale(20,size)}" x2="#{scale(44,size)}" y2="#{scale(20,size)}" stroke="#{COLORS[:mansard][:secondary]}" stroke-width="#{scale(2,size)}"/>}
        end
        write_svg("mansard_#{size}.svg", svg)
      end
    end

    def self.generate_shed_icons
      [24, 32, 48].each do |size|
        svg = build_svg(size) do |s|
          s << %Q{<polygon points="#{scale(4,size)},#{scale(12,size)} #{scale(44,size)},#{scale(24,size)} #{scale(44,size)},#{scale(44,size)} #{scale(4,size)},#{scale(44,size)}" fill="#{COLORS[:shed][:primary]}" stroke="#{COLORS[:shed][:secondary]}" stroke-width="#{scale(1.5,size)}"/>}
          s << %Q{<line x1="#{scale(8,size)}" y1="#{scale(42,size)}" x2="#{scale(40,size)}" y2="#{scale(28,size)}" stroke="#{COLORS[:shed][:accent]}" stroke-width="#{scale(2,size)}" stroke-dasharray="#{scale(3,size)},#{scale(2,size)}"/>}
          s << %Q{<polygon points="#{scale(38,size)},#{scale(26,size)} #{scale(42,size)},#{scale(30,size)} #{scale(36,size)},#{scale(30,size)}" fill="#{COLORS[:shed][:accent]}"/>}
        end
        write_svg("shed_#{size}.svg", svg)
      end
    end

    def self.generate_zone_icons
      [24, 32, 48].each do |size|
        svg = build_svg(size) do |s|
          s << %Q{<rect x="#{scale(4,size)}" y="#{scale(4,size)}" width="#{scale(19,size)}" height="#{scale(19,size)}" fill="#{COLORS[:zone][:primary]}" stroke="#{COLORS[:zone][:secondary]}" stroke-width="#{scale(1,size)}"/>}
          s << %Q{<rect x="#{scale(25,size)}" y="#{scale(4,size)}" width="#{scale(19,size)}" height="#{scale(19,size)}" fill="#{COLORS[:zone][:secondary]}" stroke="#{COLORS[:zone][:secondary]}" stroke-width="#{scale(1,size)}"/>}
          s << %Q{<rect x="#{scale(4,size)}" y="#{scale(25,size)}" width="#{scale(19,size)}" height="#{scale(19,size)}" fill="#{COLORS[:zone][:accent]}" stroke="#{COLORS[:zone][:secondary]}" stroke-width="#{scale(1,size)}"/>}
          s << %Q{<rect x="#{scale(25,size)}" y="#{scale(25,size)}" width="#{scale(19,size)}" height="#{scale(19,size)}" fill="#{COLORS[:zone][:primary]}" stroke="#{COLORS[:zone][:secondary]}" stroke-width="#{scale(1,size)}"/>}
          s << %Q{<line x1="#{scale(24,size)}" y1="#{scale(4,size)}" x2="#{scale(24,size)}" y2="#{scale(44,size)}" stroke="#333" stroke-width="#{scale(1.5,size)}"/>}
          s << %Q{<line x1="#{scale(4,size)}" y1="#{scale(24,size)}" x2="#{scale(44,size)}" y2="#{scale(24,size)}" stroke="#333" stroke-width="#{scale(1.5,size)}"/>}
        end
        write_svg("zone_#{size}.svg", svg)
      end
    end

    def self.generate_slope_icons
      [24, 32, 48].each do |size|
        svg = build_svg(size) do |s|
          s << %Q{<path d="M #{scale(12,size)},#{scale(36,size)} Q #{scale(12,size)},#{scale(20,size)} #{scale(24,size)},#{scale(20,size)} Q #{scale(36,size)},#{scale(20,size)} #{scale(36,size)},#{scale(36,size)}" fill="none" stroke="#{COLORS[:slope][:primary]}" stroke-width="#{scale(2.5,size)}"/>}
          s << %Q{<line x1="#{scale(24,size)}" y1="#{scale(36,size)}" x2="#{scale(12,size)}" y2="#{scale(36,size)}" stroke="#{COLORS[:slope][:secondary]}" stroke-width="#{scale(2,size)}"/>}
          s << %Q{<line x1="#{scale(24,size)}" y1="#{scale(36,size)}" x2="#{scale(36,size)}" y2="#{scale(20,size)}" stroke="#{COLORS[:slope][:secondary]}" stroke-width="#{scale(2,size)}"/>}
          s << %Q{<circle cx="#{scale(24,size)}" cy="#{scale(36,size)}" r="#{scale(3,size)}" fill="#{COLORS[:slope][:primary]}"/>}
          s << %Q{<text x="#{scale(16,size)}" y="#{scale(30,size)}" font-size="#{scale(8,size)}" fill="#{COLORS[:slope][:accent]}" font-family="Arial">30</text>}
        end
        write_svg("slope_#{size}.svg", svg)
      end
    end

    def self.generate_wizard_icons
      [24, 32, 48].each do |size|
        svg = build_svg(size) do |s|
          s << %Q{<rect x="#{scale(8,size)}" y="#{scale(6,size)}" width="#{scale(32,size)}" height="#{scale(36,size)}" rx="#{scale(3,size)}" fill="#{COLORS[:wizard][:primary]}" stroke="#{COLORS[:wizard][:secondary]}" stroke-width="#{scale(1.5,size)}"/>}
          s << %Q{<line x1="#{scale(12,size)}" y1="#{scale(14,size)}" x2="#{scale(36,size)}" y2="#{scale(14,size)}" stroke="white" stroke-width="#{scale(2,size)}"/>}
          s << %Q{<line x1="#{scale(12,size)}" y1="#{scale(22,size)}" x2="#{scale(30,size)}" y2="#{scale(22,size)}" stroke="white" stroke-width="#{scale(2,size)}"/>}
          s << %Q{<line x1="#{scale(12,size)}" y1="#{scale(30,size)}" x2="#{scale(32,size)}" y2="#{scale(30,size)}" stroke="white" stroke-width="#{scale(2,size)}"/>}
          s << %Q{<circle cx="#{scale(36,size)}" cy="#{scale(36,size)}" r="#{scale(8,size)}" fill="#{COLORS[:wizard][:accent]}"/>}
          s << %Q{<text x="#{scale(33,size)}" y="#{scale(39,size)}" font-size="#{scale(10,size)}" fill="#{COLORS[:wizard][:secondary]}" font-weight="bold" font-family="Arial">W</text>}
        end
        write_svg("wizard_#{size}.svg", svg)
      end
    end

    def self.generate_help_icons
      [24, 32, 48].each do |size|
        svg = build_svg(size) do |s|
          s << %Q{<circle cx="#{scale(24,size)}" cy="#{scale(24,size)}" r="#{scale(20,size)}" fill="#{COLORS[:help][:primary]}" stroke="#{COLORS[:help][:secondary]}" stroke-width="#{scale(1.5,size)}"/>}
          s << %Q{<text x="#{scale(17,size)}" y="#{scale(32,size)}" font-size="#{scale(24,size)}" fill="white" font-weight="bold" font-family="Arial">?</text>}
        end
        write_svg("help_#{size}.svg", svg)
      end
    end

    def self.scale(val, size)
      (val.to_f * size / 48).round(1)
    end

    def self.build_svg(size)
      parts = []
      parts << %Q{<svg xmlns="http://www.w3.org/2000/svg" width="#{size}" height="#{size}" viewBox="0 0 48 48">}
      parts << %Q{<rect width="48" height="48" fill="white" rx="4"/>}
      yield parts
      parts << '</svg>'
      parts.join("\n")
    end

    def self.write_svg(filename, content)
      path = File.join(ICONS_DIR, filename)
      File.write(path, content)
      puts "[ProRoof] Created: #{filename}"
    end

  end
end

ProRoof::IconLibrary.generate_all if __FILE__ == $0
