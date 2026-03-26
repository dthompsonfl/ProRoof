# ridge_pick_tool.rb - Manual ridge line picking tool
module ProRoof
  class RidgePickTool

    def initialize(&completion_callback)
      @callback = completion_callback
      @ip1 = Sketchup::InputPoint.new
      @ip2 = Sketchup::InputPoint.new
      @state = 0
      @drawn = false
    end

    def activate
      reset
      Sketchup.set_status_text('ProRoof: Click the FIRST point for the ridge line...', SB_PROMPT)
    end

    def deactivate(view)
      view.invalidate if @drawn
    end

    def reset
      @state = 0
      @ip1 = Sketchup::InputPoint.new
      @ip2 = Sketchup::InputPoint.new
      @drawn = false
    end

    def onMouseMove(flags, x, y, view)
      @ip2.pick(view, x, y)
      view.invalidate
      @drawn = true
    end

    def onLButtonDown(flags, x, y, view)
      @ip2.pick(view, x, y)

      case @state
      when 0
        @ip1.copy!(@ip2)
        @state = 1
        Sketchup.set_status_text('ProRoof: Click the SECOND point for the ridge line...', SB_PROMPT)
      when 1
        if @ip2.valid? && @ip1.valid?
          points = [@ip1.position, @ip2.position]
          Sketchup.active_model.select_tool(nil)
          @callback.call(points) if @callback
        end
      end
    end

    def onCancel(flag, view)
      view.invalidate if @drawn
      Sketchup.active_model.select_tool(nil)
    end

    def draw(view)
      if @ip1.valid? && @ip1.display?
        view.drawing_color = 'blue'
        view.draw(GL_POINTS, @ip1.position)
      end

      if @ip2.valid? && @ip2.display?
        view.draw(GL_POINTS, @ip2.position)

        if @state >= 1 && @ip1.valid?
          view.drawing_color = 'red'
          view.draw(GL_LINES, @ip1.position, @ip2.position)
        end
      end

      @drawn = true
    end

    def getExtents
      bounds = Geom::BoundingBox.new
      bounds.add(@ip1.position) if @ip1.valid?
      bounds.add(@ip2.position) if @ip2.valid?
      bounds
    end

  end
end
