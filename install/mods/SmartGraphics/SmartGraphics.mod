-- SmartGraphics v4.7.10.41, renamed from legacy FPS Doctor derivative.
-- Based on FPS Doctor (Nexus Mods #932):
-- https://www.nexusmods.com/warhammer40kdarktide/mods/932
-- DMF ID, loader name, scripts and UI are now SmartGraphics.
-- Old DMF settings are copied once by SmartGraphics_data.lua.

return {
    run = function()
        fassert(rawget(_G, "new_mod"), "SmartGraphics requires Darktide Mod Framework")
        new_mod("SmartGraphics", {
            mod_script = "SmartGraphics/scripts/mods/SmartGraphics/SmartGraphics",
            mod_data = "SmartGraphics/scripts/mods/SmartGraphics/SmartGraphics_data",
            mod_localization = "SmartGraphics/scripts/mods/SmartGraphics/SmartGraphics_localization",
        })
    end,
    packages = {},
    version = "4.7.10.58",
}
