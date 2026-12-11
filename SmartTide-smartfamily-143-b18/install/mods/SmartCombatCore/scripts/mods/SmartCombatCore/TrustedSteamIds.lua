-- HOTFIX92 - static trusted profiles, maintained offline.
-- Enter exact SteamID64 strings, NOT player names and NOT vanity URLs.
-- Example: "76561198000000000" (example only, do not copy as a real trusted player).
-- Send Steam profile URLs to the modpack maintainer to populate this list.
-- This file is loaded once. The game does not contact Steam or scan friends.
return {
    steam64_ids = {
        "76561197969793199",
        "76561197994036615",
    },
    -- Optional native Fatshark/Darktide account IDs when Steam platform ID
    -- is not published to other clients. Existing DMF whitelist is preserved.
    account_ids = {
    },
    -- HOTFIX94: native Steam <-> Fatshark IDs confirmed together in the
    -- 2026-11-03 game log (Steam IDs were native hexadecimal Steam3 IDs).
    -- These are tied to their SteamID64 entries; removing a SteamID revokes
    -- its Darktide ID too. Unlike a bare account_ids whitelist, this stays
    -- revocable and does not require a DMF settings write to start working.
    steam_account_links = {
        ["76561197969793199"] = "addc79e4-acab-4fb7-b7fb-148eceb24116",
        ["76561197994036615"] = "9ec49b2d-6cdb-4289-8102-d19c39cf95c5",
    },
}
