# overhang_dialog.rb - Native SketchUp overhang/details dialog
module ProRoof
  module Dialogs
    module OverhangDialog

      # Show overhang and details dialog
      # @return [Hash, nil] { overhang:, fascia:, soffit:, cap: } or nil if cancelled
      def self.show
        d = ProRoof::UnitsHelpers.defaults
        unit_name = ProRoof::UnitsHelpers.unit_name

        prompts = [
          "Eaves Overhang (#{unit_name}): ",
          "Fascia Board Depth (#{unit_name}): ",
          "Soffit Width (#{unit_name}): ",
          "Ridge Cap Width (#{unit_name}): "
        ]

        values = [
          d[:overhang].to_s.sub(/ in$/, '').sub(/ mm$/, '').sub(/ cm$/, '').sub(/ m$/, '').sub(/'$/, '').to_i.to_s,
          d[:fascia].to_s.sub(/ in$/, '').sub(/ mm$/, '').sub(/ cm$/, '').sub(/ m$/, '').sub(/'$/, '').to_i.to_s,
          d[:soffit].to_s.sub(/ in$/, '').sub(/ mm$/, '').sub(/ cm$/, '').sub(/ m$/, '').sub(/'$/, '').to_i.to_s,
          d[:cap].to_s.sub(/ in$/, '').sub(/ mm$/, '').sub(/ cm$/, '').sub(/ m$/, '').sub(/'$/, '').to_i.to_s
        ]

        results = UI.inputbox(prompts, values, '', 'Roof Details')
        return nil unless results

        {
          overhang: results[0].to_f.to_l,
          fascia: results[1].to_f.to_l,
          soffit: results[2].to_f.to_l,
          cap: results[3].to_f.to_l
        }
      end

      # Show simplified overhang dialog (just overhang)
      # @return [Length, nil] Overhang distance or nil
      def self.show_simple
        d = ProRoof::UnitsHelpers.defaults
        unit_name = ProRoof::UnitsHelpers.unit_name

        prompts = ["Eaves Overhang (#{unit_name}): "]
        values = [d[:overhang].to_s.sub(/ in$/, '').sub(/ mm$/, '').sub(/ cm$/, '').sub(/ m$/, '').sub(/'$/, '').to_i.to_s]

        results = UI.inputbox(prompts, values, '', 'Eaves Overhang')
        return nil unless results

        results[0].to_f.to_l
      end

    end
  end
end
