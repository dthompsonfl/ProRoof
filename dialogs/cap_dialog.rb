# cap_dialog.rb - Ridge/hip cap details dialog
module ProRoof
  module Dialogs
    module CapDialog

      # Show cap details dialog
      # @return [Length, nil] Cap width or nil if cancelled
      def self.show
        d = ProRoof::UnitsHelpers.defaults
        unit_name = ProRoof::UnitsHelpers.unit_name

        prompts = ["Ridge/Hip Cap Width (#{unit_name}): "]
        values = [d[:cap].to_s.sub(/ in$/, '').sub(/ mm$/, '').sub(/ cm$/, '').sub(/ m$/, '').sub(/'$/, '').to_i.to_s]

        results = UI.inputbox(prompts, values, '', 'Ridge/Hip Cap')
        return nil unless results

        results[0].to_f.to_l
      end

    end
  end
end
