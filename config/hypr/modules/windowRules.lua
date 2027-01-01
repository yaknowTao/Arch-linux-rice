--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/
-- and https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/

-- Example window rules that are useful

hl.window_rule({
    -- Ignore maximize requests from all apps. You'll probably like this.
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

-- Layer rules also return a handle.
-- local overlayLayerRule = hl.layer_rule({
--     name  = "no-anim-overlay",
--     match = { namespace = "^my-overlay$" },
--     no_anim = true,
-- })
-- overlayLayerRule:set_enabled(false)

-- Hyprland-run windowrule
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})

-- Floating translucent Peaclock widget window
hl.window_rule({
    name  = "float-peaclock",
    match = { class = "peaclock-float" },

    float  = true,
    size   = "620 340",
    center = true,
})

-- Crisp high-clarity frosted glass opacity for Spotify (prevents faded text/logos)
hl.window_rule({
    name  = "crisp-spotify",
    match = { class = "^([Ss]potify)$" },

    opacity = "0.92 0.86",
})

-- Floating Picture-in-Picture Webcam overlay (stays on top across all workspaces)
hl.window_rule({
    name              = "webcam-pip",
    match             = { class = "^(webcam-pip)$" },

    float             = true,
    pin               = true,
    keep_aspect_ratio = true,
    size              = "320 180",
    move              = "monitor_w-340 monitor_h-200",
    opacity           = "1.0 override 1.0 override",
    rounding          = 14,
})

-- Floating Multi-Color Sticky Notes
hl.window_rule({
    name     = "sticky-notes",
    match    = { class = "^(sticky-note)$" },

    float    = true,
    opacity  = "0.97 override 0.94 override",
    rounding = 12,
})

