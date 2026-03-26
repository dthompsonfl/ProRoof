# base_tool.rb - Shared tool behavior for ProRoof tools
module ProRoof
  class BaseTool

    attr_reader :pitch, :state

    def initialize
      @ip = Sketchup::InputPoint.new
      @face_ip = nil
      @ridge_ips = []
      @state = 0
      @pitch = 30.0
      @overhang = 0.to_l
      @fascia = 0.to_l
      @soffit = 0.to_l
      @cap = 0.to_l
      @drawn = false
      @shift_down_time = 0
    end

    def activate
      reset
    end

    def deactivate(view)
      view.invalidate if @drawn
    end

    def reset
      @state = 0
      @face_ip = nil
      @ridge_ips.clear
      @ip = Sketchup::InputPoint.new
      @drawn = false
      Sketchup.set_status_text(prompt_for_state(@state), SB_PROMPT)
      Sketchup.active_model.active_view.invalidate
    end

    def onMouseMove(flags, x, y, view)
      @ip.pick(view, x, y)
      view.invalidate
      @drawn = true
    end

    def onLButtonDown(flags, x, y, view)
      @ip.pick(view, x, y)
      handle_pick(view) if @ip.valid?
    end

    def onCancel(flag, view)
      view.invalidate if @drawn
      reset
    end

    def onReturn(view)
      return unless can_generate?
      generate_roof
    end

    def onKeyDown(key, repeat, flags, view)
      if key == CONSTRAIN_MODIFIER_KEY && repeat == 1
        @shift_down_time = Time.now
        if view.inference_locked?
          view.lock_inference
        elsif @ip.valid?
          view.lock_inference(@ip)
        end
      end
    end

    def onKeyUp(key, repeat, flags, view)
      if key == CONSTRAIN_MODIFIER_KEY && view.inference_locked? && Time.now - @shift_down_time > 0.5
        view.lock_inference
      end
      if key == 13  # Enter key
        onReturn(view)
      end
    end

    def onUserText(text, view)
      parsed = ProRoof::GeomHelpers.parse_pitch(text)
      if parsed && parsed > 0 && parsed < 90
        @pitch = parsed
        Sketchup.set_status_text("Pitch set: #{@pitch.round(2)}°", SB_PROMPT)
      else
        Sketchup.set_status_text('Invalid pitch. Use: 30, 1:2, or ^500', SB_PROMPT)
      end
    rescue
      Sketchup.set_status_text('Invalid input. Use: 30, 1:2, or ^500', SB_PROMPT)
    end

    def draw(view)
      @ip.draw(view) if @ip.valid? && @ip.display?
      draw_face_preview(view) if @face_ip && @state >= 1
      draw_ridge_preview(view) if @state >= 1
      @drawn = true
    end

    def getExtents
      bounds = Sketchup.active_model.bounds
      if @face_ip
        face = @face_ip.face
        if face
          face.vertices.each { |v| bounds.add(v.position) }
        end
      end
      @ridge_ips.each { |ip| bounds.add(ip.position) if ip.valid? }
      bounds
    end

    # Override in subclasses
    def prompt_for_state(state)
      case state
      when 0 then 'Pick horizontal face for roof base...'
      when 1 then 'Pick ridge points. Press Enter when done.'
      else 'Ready'
      end
    end

    def can_generate?
      @state >= 1 && @face_ip && @ridge_ips.length >= 2
    end

    def handle_pick(view)
      case @state
      when 0
        if @ip.face && ProRoof::FaceHelpers.horizontal?(@ip.face)
          @face_ip = Sketchup::InputPoint.new(@ip)
          @state = 1
          Sketchup.set_status_text(prompt_for_state(1), SB_PROMPT)
        else
          UI.messagebox('Please select a HORIZONTAL face.')
        end
      when 1
        @ridge_ips << Sketchup::InputPoint.new(@ip)
        Sketchup.set_status_text("Ridge point #{@ridge_ips.length} set. Pick more or press Enter.", SB_PROMPT)
      end
      view.invalidate
    end

    def generate_roof
      # Override in subclasses
    end

    private

    def draw_face_preview(view)
      return unless @face_ip
      face = @face_ip.face
      return unless face
      view.drawing_color = [0, 180, 0, 80]
      pts = face.vertices.map(&:position)
      view.draw(GL_POLYGON, pts)
      view.drawing_color = [0, 180, 0, 255]
      view.draw(GL_LINE_LOOP, pts)
    end

    def draw_ridge_preview(view)
      return if @ridge_ips.empty?

      view.drawing_color = [255, 0, 0, 255]
      ridge_pts = @ridge_ips.map(&:position)

      # Draw ridge lines
      ridge_pts.each_cons(2) do |p1, p2|
        view.draw(GL_LINES, p1, p2)
      end

      # Draw ridge points
      ridge_pts.each do |pt|
        view.draw_points(pt, 10, 1, [255, 0, 0, 255])
      end

      # Draw line from last ridge point to cursor
      if @ridge_ips.last && @ip.valid?
        view.drawing_color = [255, 100, 0, 200]
        view.draw(GL_LINES, @ridge_ips.last.position, @ip.position)
      end
    end

    def get_boundary
      return nil unless @face_ip && @face_ip.face
      ProRoof::FaceHelpers.boundary_points(@face_ip.face)
    end

    def get_ridge_points
      @ridge_ips.map(&:position)
    end

  end
end
