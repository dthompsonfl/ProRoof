# pitch_dialog.rb - Native SketchUp pitch input dialog
module ProRoof
  module Dialogs
    module PitchDialog

      # Show pitch input dialog
      # @param default_pitch [String] Default pitch value
      # @param half_span [Length] Half span (for ^height calculation)
      # @return [Float, nil] Pitch in degrees, or nil if cancelled
      def self.show(default_pitch = '30', half_span = nil)
        unit_name = ProRoof::UnitsHelpers.unit_name

        prompts = ["Roof Pitch (degrees, A:B, or ^#{unit_name}): "]
        values = [default_pitch.to_s]
        enums = ['']
        title = 'Set Roof Pitch'

        results = UI.inputbox(prompts, values, enums, title)
        return nil unless results

        pitch_str = results[0].to_s.strip
        pitch = ProRoof::GeomHelpers.parse_pitch(pitch_str, half_span)

        if pitch.nil? || pitch <= 0 || pitch >= 90
          UI.messagebox("Invalid pitch: '#{pitch_str}'.\nUse degrees (30), ratio (1:2), or height (^500).\nPitch must be between 1 and 89 degrees.")
          return show(default_pitch, half_span)
        end

        pitch
      end

    end
  end
end
