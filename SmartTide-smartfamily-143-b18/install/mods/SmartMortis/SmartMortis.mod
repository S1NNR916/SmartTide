return {run=function()
    fassert(rawget(_G,"new_mod"),"SmartMortis requires Darktide Mod Framework")
    new_mod("SmartMortis",{
        mod_script="SmartMortis/scripts/mods/SmartMortis/SmartMortis",
        mod_data="SmartMortis/scripts/mods/SmartMortis/SmartMortis_data",
        mod_localization="SmartMortis/scripts/mods/SmartMortis/SmartMortis_localization",
    })
end,packages={},version = "0.3.1-next32"}
