-- quickevent.mod by xxbellatrix

return {
run = function()
fassert(rawget(_G, "new_mod"), "quickevent encountered an error loading the Darktide Mod Framework.")

new_mod("quickevent", {
mod_script = "quickevent/scripts/mods/quickevent/quickevent",
mod_data = "quickevent/scripts/mods/quickevent/quickevent_data",
mod_localization = "quickevent/scripts/mods/quickevent/quickevent_localization",
})
end,
packages = {},
version = "0.3-pl1",
}