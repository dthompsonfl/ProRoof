# fascia_dialog.rb - Fascia and soffit details dialog
module ProRoof
  module Dialogs
    module FasciaDialog

      # Show fascia/soffit details dialog
      # @return [Hash, nil] { fascia:, soffit: } or nil if cancelled
      def self.show
        d = ProRoof::UnitsHelpers.defaults
        unit_name = ProRoof::UnitsHelpers.unit_name

        prompts = [
          "Fascia Board Depth (#{unit_name}): ",
          "Soffit Width (#{unit_name}): "
        ]

        values = [
          d[:fascia].to_s.sub(/ in$/, '').sub(/ mm$/, '').sub(/ cm$/, '').sub(/ m$/, '').sub(/'$/, '').to_i.to_s,
          d[:soffit].to_s.sub(/ in$/, '').sub(/ mm$/, '').sub(/ cm$/, '').sub(/ m$/, '').sub(/'$/, '').to_i.to_s
        ]

        results = UI.inputbox(prompts, values, '', 'Fascia & Soffit')
        return nil unless results

        {
          fascia: results[0].to_f.to_l,
          soffit: results[1].to_f.to_l
        }
      end

    end
  end
end
