local _,S=...
S.version="0.4.0"
-- Fixed project-owner identities. Populated only from the user's exact names.
-- Shared with every guild installation so receiver-side checks agree.
-- Never grant this exception to whichever character happens to install first.
S.owners={
    ["Magickid Eisenbart"]=true,
    ["Magickid Waldhain"]=true,
}
S.ownerRuleset="Normal PVE"
