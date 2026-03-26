# slope_inspector.rb - Click a face to read its slope
module ProRoof
  class SlopeInspector

    def activate
      Sketchup.set_status_text('ProRoof Slope Inspector: Click any face to read its slope...', SB_PROMPT)
    end

    def deactivate(view)
      view.invalidate
    end

    def onMouseMove(flags, x, y, view)
      view.invalidate
    end

    def onLButtonDown(flags, x, y, view)
      ip = Sketchup::InputPoint.new
      ip.pick(view, x, y)

      if ip.face
        read_slope(ip.face)
      else
        Sketchup.set_status_text('ProRoof Slope Inspector: No face found at click point.', SB_PROMPT)
      end
    end

    def draw(view)
      # Highlight face under cursor would require onMouseMove tracking
    end

    def onReturn(view)
      Sketchup.send_action('selectSelectionTool:')
    end

    def onCancel(flag, view)
      Sketchup.send_action('selectSelectionTool:')
    end

    private

    def read_slope(face)
      normal = face.normal
      up = Geom::Vector3d.new(0, 0, 1)

      # Angle between face normal and vertical = 90 - slope angle
      angle_from_vertical = normal.angle_between(up)
      slope_angle = 90.0 - (angle_from_vertical * 180.0 / Math::PI)

      # Handle horizontal face
      if normal.z.abs > 0.999
        slope_angle = 0.0
      end

      # Format slope as ratio
      if slope_angle > 0 && slope_angle < 90
        rise = Math.tan(slope_angle.degrees)
        ratio_str = "1 : #{(1.0 / rise).round(3)}"
        ratio12 = "#{(12.0 * rise).round(3)} : 12"
      else
        ratio_str = "0 : 1 (flat)"
        ratio12 = "0 : 12 (flat)"
      end

      msg = "Slope: #{slope_angle.round(2)}°\nRatio: #{ratio_str}\nPitch: #{ratio12}"
      UI.messagebox(msg, MB_OK, 'ProRoof Slope Inspector')

      Sketchup.set_status_text("Slope: #{slope_angle.round(2)}° | #{ratio_str}", SB_PROMPT)
    end

  end
end
