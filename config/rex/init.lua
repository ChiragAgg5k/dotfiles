-- tmux-style splits, prefix ctrl+b
rex.bind("ctrl+b>shift+'", "pane.split", { direction = "down" })
rex.bind("ctrl+b>shift+5", "pane.split", { direction = "right" })
rex.bind("ctrl+b>ctrl+b", "pane.send_key", { key = "ctrl+b" })

-- Pass these through to the program in the pane
rex.bind("alt+backspace", "pane.send_key", { key = "alt+backspace" })
rex.bind("shift+enter", "pane.send_key", { key = "shift+enter" })
