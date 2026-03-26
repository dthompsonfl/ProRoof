# zone_dialog.rb - Zone pitch assignment dialog
module ProRoof
  module Dialogs
    module ZoneDialog

      # Show zone pitch assignment dialog
      # @param num_zones [Integer] Number of zones
      # @return [Array<Float>, nil] Array of pitch values per zone, or nil if cancelled
      def self.show(num_zones)
        return nil if num_zones < 1

        prompts = []
        values = []

        num_zones.times do |i|
          prompts << "Zone #{i + 1} Pitch (degrees): "
          values << '30'
        end

        results = UI.inputbox(prompts, values, '', 'Zone Pitch Assignment')
        return nil unless results

        results.map do |r|
          pitch = r.to_f
          pitch = 30.0 if pitch <= 0 || pitch >= 90
          pitch
        end
      end

    end
  end
end
