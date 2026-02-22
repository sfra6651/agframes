local addonName, ns = ...

-- Shared layout constants
ns.LAYOUT = {
    PLAYER_WIDTH   = 200,
    PLAYER_HEIGHT  = 40,
    TARGET_WIDTH   = 200,
    TARGET_HEIGHT  = 40,
    TOT_WIDTH      = 130,
    TOT_HEIGHT     = 28,
    PET_WIDTH      = 130,
    PET_HEIGHT     = 28,

    BAR_TEXTURE    = "Interface\\TargetingFrame\\UI-StatusBar",
    FONT           = "Fonts\\FRIZQT__.TTF",
    FONT_SIZE      = 11,
    FONT_SIZE_SM   = 9,
    FONT_FLAGS     = "OUTLINE",

    BG_R = 0.05,
    BG_G = 0.05,
    BG_B = 0.05,
    BG_A = 0.85,

    BORDER_R = 0.3,
    BORDER_G = 0.3,
    BORDER_B = 0.3,
    BORDER_A = 1,

    POWER_HEIGHT_RATIO = 0.28, -- power bar takes 28% of frame height
    PADDING = 1,
}
