# units_helpers.rb - Unit detection and conversion utilities
module ProRoof
  module UnitsHelpers

    # Detect current model units
    def self.current_unit
      model = Sketchup.active_model
      unit_index = model.options['UnitsOptions']['LengthUnit']
      case unit_index
      when 0 then :inches
      when 1 then :feet
      when 2 then :mm
      when 3 then :cm
      when 4 then :m
      else :inches
      end
    end

    # Get unit display name
    def self.unit_name
      case current_unit
      when :inches then 'inches'
      when :feet then 'feet'
      when :mm then 'mm'
      when :cm then 'cm'
      when :m then 'm'
      end
    end

    # Get default values for a given unit
    def self.defaults
      case current_unit
      when :inches
        { overhang: 12.to_l, fascia: 6.to_l, soffit: 16.to_l, cap: 4.to_l,
          gable: 16.to_l, break_height: 48.to_l }
      when :feet
        { overhang: 1.to_l, fascia: 0.5.to_l, soffit: 1.33.to_l, cap: 0.33.to_l,
          gable: 1.33.to_l, break_height: 4.to_l }
      when :mm
        { overhang: 300.to_l, fascia: 150.to_l, soffit: 400.to_l, cap: 100.to_l,
          gable: 400.to_l, break_height: 1200.to_l }
      when :cm
        { overhang: 30.to_l, fascia: 15.to_l, soffit: 40.to_l, cap: 10.to_l,
          gable: 40.to_l, break_height: 120.to_l }
      when :m
        { overhang: 0.3.to_l, fascia: 0.15.to_l, soffit: 0.4.to_l, cap: 0.1.to_l,
          gable: 0.4.to_l, break_height: 1.2.to_l }
      end
    end

    # Convert a string value to Length object
    def self.to_length(value)
      case value
      when Length then value
      when String then value.to_l
      when Numeric then value.to_l
      else 0.to_l
      end
    end

  end
end
