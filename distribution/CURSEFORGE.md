# Vorbereitete CurseForge-Einreichung

Projektname: **Salon Addon**

Spiel: **World of Warcraft**, Variante **Forever**, passende Version zu **Interface 16001 / 1.60.1** im tatsächlichen Uploadformular auswählen. Nur diese Variante angeben.

Hauptkategorie: **Guild**. Weitere passende Kategorien: **Professions**, **TradeSkill**, **Raid Frames** nicht auswählen, da keine eigenen Raidrahmen enthalten sind; stattdessen **Miscellaneous** nur bei Bedarf. Die tatsächlich angebotenen Kategorien vor Einreichung prüfen.

Zusammenfassung (Englisch, gemäß CurseForge-Vorgaben):

> Guild recipe sharing, crafting materials, equipment comparisons and a guild event calendar for WoW Forever.

Beschreibung: Inhalt von `DESCRIPTION-EN.md` verwenden. Logo: `curseforge-icon.png`. Quellcode und Issue-Tracker: https://github.com/Magickid81/SalonAddon und https://github.com/Magickid81/SalonAddon/issues

Lizenz: MIT für den Programmcode; Logo ausdrücklich ausgenommen, siehe LICENSE.

Erstes Dateipaket: `artifacts/SalonAddon-Forever-0.1.0.zip`. Änderungsübersicht: `CHANGELOG.md`. Status zunächst **Alpha**, da die Spielprüfung aussteht. Nach erfolgreicher Abnahme eine neue Version als **Release** einreichen. Nach der offiziellen CurseForge-Anleitung benötigt ein Projekt mindestens eine Release-Datei, damit es zur CurseForge-App synchronisiert wird; ein hochgeladenes Alpha allein ist daher kein Nachweis der Installierbarkeit über die App.

Der Nutzer hat das CurseForge-Projekt angelegt und die Project ID **1911120** bestätigt. Sie steht in `SalonAddon.toc`. [Projekt-Vorschau](https://www.curseforge.com/wow/addons/salonaddon/preview). Der erste Alpha-Upload mit WoW-Version 1.60.1 war am 28.12.2026 erfolgreich; der Upload-API zufolge lautet die Datei-ID **10667928** ([Workflow](https://github.com/Magickid81/SalonAddon/actions/runs/52213822262)). Die Moderationsfreigabe steht aus.

Für spätere Versionen: Versionsnummern in package.json, SalonAddon.toc, Owners.lua, Dokumentation und Änderungsübersicht konsistent erhöhen; Tests und Paketbau ausführen; freigegebenes ZIP auf CurseForge hochladen. Ein GitHub-Commit oder GitHub-Release allein veröffentlicht kein Update bei CurseForge. Mitglieder aktualisieren nach CurseForge-Freigabe mit der CurseForge-App; kein separates Salon-Programm vorsehen.

GitHub-Automatisierung: `.github/workflows/check.yml` prüft und baut Quelländerungen. `.github/workflows/curseforge.yml` führt Tests und Paketbau erneut aus und lädt bei veröffentlichten GitHub-Releases das entsprechende Paket zu CurseForge hoch. Die erste Alpha kann über den manuellen Workflow-Aufruf gestartet werden. Ein manueller Lauf prüft standardmäßig nur das Paket (`dry_run: true`); für die Übertragung `dry_run: false` wählen. Release-Tags müssen zur Addon-Version passen, beispielsweise `v0.1.1` für ein Release oder `v0.1.1-alpha.1` für eine Vorabversion. Für den Upload ist der GitHub Actions Secret `CURSEFORGE_API_TOKEN` erforderlich. Der Token wird in den [Secret-Einstellungen des Repositorys](https://github.com/Magickid81/SalonAddon/settings/secrets/actions/new) hinterlegt.

Fehlermeldungen sollen über [GitHub Issues](https://github.com/Magickid81/SalonAddon/issues) eingehen. In CurseForge unter den Projekteinstellungen den externen Issue Tracker auf diese Adresse setzen. Die Quellcode-Adresse ist `https://github.com/Magickid81/SalonAddon`.

Quellen: [Projekteinreichung](https://support.curseforge.com/support/solutions/articles/9000197241), [Upload-API](https://support.curseforge.com/support/solutions/articles/9000197321-curseforge-upload-api), [Issue Tracker](https://support.curseforge.com/support/solutions/articles/9000199552-project-submission-guide-and-tips)
