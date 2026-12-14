local M = {}

function M.copy(wezterm, window, pane)
  if window:get_selection_text_for_pane(pane) ~= '' then
    window:perform_action(wezterm.action.CopyTo 'Clipboard', pane)
    return
  end

  local foreground = (pane:get_foreground_process_name() or ''):lower():match('[^/\\]+$')
  if foreground == 'opencode' or foreground == 'opencode.exe' then
    -- OpenCode copies its own selection on right-click; Ctrl+C can exit the application.
    local dimensions = pane:get_dimensions()
    local copy = string.format('\x1b[<2;%d;%dM\x1b[<2;%d;%dm',
      dimensions.cols, dimensions.viewport_rows, dimensions.cols, dimensions.viewport_rows)
    window:perform_action(wezterm.action.SendString(copy), pane)
    return
  end

  window:perform_action(wezterm.action.CopyTo 'Clipboard', pane)
end

return M
