# ridge_picker.rb - Ridge line drawing tool
module ProRoof
  class RidgePicker < BaseTool

    def prompt_for_state(state)
      case state
      when 0 then 'ProRoof Ridge Picker: Pick face first...'
      when 1 then 'ProRoof Ridge Picker: Pick ridge points. Click to add points, Enter to finish.'
      else 'ProRoof Ridge Picker: Ready'
      end
    end

    def can_generate?
      @state >= 1 && @ridge_ips.length >= 2
    end

    def generate_roof
      # This tool just picks ridge points - generation is done by the caller
      Sketchup.set_status_text("Ridge line defined with #{@ridge_ips.length} points.", SB_PROMPT)
    end

  end
end
