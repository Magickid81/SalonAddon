# Vorbereitete CurseForge-Einreichung

Projektname: **Salon Addon**

Spiel: **World of Warcraft**, Variante **Forever**, passende Version zu **Interface 16001 / 1.60.1** im tatsächlichen Uploadformular auswählen. Nur diese Variante angeben.

Hauptkategorie: **Guild**. Weitere passende Kategorien: **Professions**, **TradeSkill**, **Raid Frames** nicht auswählen, da keine eigenen Raidrahmen enthalten sind; stattdessen **Miscellaneous** nur bei Bedarf. Die tatsächlich angebotenen Kategorien vor Einreichung prüfen.

Zusammenfassung (Englisch, gemäß CurseForge-Vorgaben):

> Guild recipe sharing, crafting materials, equipment comparisons and a guild event calendar for WoW Forever.

Beschreibung: Inhalt von `DESCRIPTION-EN.md` verwenden. Logo: `curseforge-icon.png`. Quellcode und Issue-Tracker: https://github.com/Magickid81/SalonAddon und https://github.com/Magickid81/SalonAddon/issues

Lizenz: MIT für den Programmcode; Logo ausdrücklich ausgenommen, siehe LICENSE.

Erstes Dateipaket: `artifacts/SalonAddon-Forever-0.1.0.zip`. Änderungsübersicht: `CHANGELOG.md`. Status zunächst **Alpha**, da die Spielprüfung aussteht. Nach erfolgreicher Abnahme eine neue Version als **Release** einreichen. Nach der offiziellen CurseForge-Anleitung benötigt ein Projekt mindestens eine Release-Datei, damit es zur CurseForge-App synchronisiert wird; ein hochgeladenes Alpha allein ist daher kein Nachweis der Installierbarkeit über die App.

Noch erforderlich: angemeldeter CurseForge-Autorenaccount, Projektanlage mit Beschreibung/Logo, Dateiupload und Moderationsfreigabe. Danach die echte numerische Projekt-ID als `## X-Curse-Project-ID: ...` in `SalonAddon.toc` ergänzen. Keine erfundene ID eintragen. Projektlink im README und in den Versionshinweisen ergänzen.

Für spätere Versionen: Versionsnummern in package.json, SalonAddon.toc, Owners.lua, Dokumentation und Änderungsübersicht konsistent erhöhen; Tests und Paketbau ausführen; freigegebenes ZIP auf CurseForge hochladen. Ein GitHub-Commit oder GitHub-Release allein veröffentlicht kein Update bei CurseForge. Mitglieder aktualisieren nach CurseForge-Freigabe mit der CurseForge-App; kein separates Salon-Programm vorsehen.

GitHub-Automatisierung: `.github/workflows/check.yml` prüft und baut Quelländerungen. Eine automatische CurseForge-Veröffentlichung wird erst nach echter Projektanlage und ausdrücklich konfiguriertem Uploadzugang eingerichtet. Keine Zugangsdaten in Quellcode oder Paket ablegen.

Quelle: https://support.curseforge.com/support/solutions/articles/9000197241
