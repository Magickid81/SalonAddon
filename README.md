# Salon Addon

Eigenständiges deutschsprachiges Gilden-Addon für **WoW Forever**, Interface 16001, für **Salon der Schwarzen Rose**. Version 0.1.0 ist eine **Vorabversion ohne Spielabnahme**. Quellcode: https://github.com/Magickid81/SalonAddon

## Bedienung

Das verschiebbare Fenster öffnet sich über den Knopf an der Minimap oder `/salon`. Es hat acht Registerkarten. Sämtliche Statusmeldungen erscheinen im Fenster; es werden keine sichtbaren Chatnachrichten geschrieben. Escape schließt das Fenster.

| Registerkarte | Funktionen |
| --- | --- |
| Start | Gildenlogo, Funktionskacheln und eigener Erfassungsstand |
| Berufe & Material | Berufs-Dropdown, Namens-/ID-Suche, Rezeptauswahl, Anzahl der Herstellungen, persönliche Taschen-/Bankmengen, farbige Verfügbarkeits- und Fehlmengenanzeige |
| Vergleichen | Herstellbares Produkt gegen getragene Ausrüstung, Stufen und Grundwertdifferenzen, beide Ring-/Schmuck-/Waffenplätze, Tooltips |
| Gildenrezepte | Wer kennt ein Rezept, wem fehlt es, wer hat keine oder alte Daten? Auch zuletzt empfangene Offline-Stände |
| Dungeons | Termine der Kategorie Dungeon und Rollen-Anmeldungen |
| Kalender | Monatsansicht ab Montag, Kategorien Dungeon/Raid/Event, eigene Termine anlegen/bearbeiten/löschen, Rollen-Anmeldung und Abmeldung |
| Admin | Inaktive Charaktere nach WoW-Gildenliste, Standardfilter länger als 30 Tage, Sortierung nach Offlinezeit; rangbasierte Lese-/Schreibrechte |
| Einstellungen | Drei Hintergrundhelligkeiten, Austausch abschalten, Position zurücksetzen, empfangene Gildendaten lokal löschen |

**Gildenbank gehört nicht zum Addon.** Die Materialübersicht zählt ausschließlich persönliche Taschen und die persönliche Bank dieses Charakters. Für bekannte Bankmengen die Bank mindestens einmal öffnen; Datum und unbekannte Werte werden ausgewiesen.

## Rezepte innerhalb der Gilde

1. Alle Mitglieder installieren dieselbe Addon-Version.
2. Mit jedem gewünschten Charakter die eigenen herstellenden Berufe öffnen und die Daten kurz laden lassen. Auch Twinks müssen selbst angemeldet und erfasst werden.
3. Im Reiter **Gildenrezepte** bei Bedarf **Gildendaten abfragen** wählen. Große Datenmengen werden gedrosselt in mehreren Nachrichten übertragen und erst vollständig übernommen.
4. Nach Rezeptnamen oder Herstellungs-Zauber-ID suchen und einen Eintrag auswählen. Einen Rezeptgegenstand kann man ins Suchfeld ziehen oder seinen Link einfügen und Enter drücken. Gegenstände werden anhand ihres Namens gesucht; bei ähnlichen Namen den passenden Eintrag selbst auswählen.

Ein Rezeptgegenstand und der Herstellungszauber haben unterschiedliche IDs. Es wird keine vollständige Gegenstand-zu-Rezept-Datenbank mitgeliefert. Nicht erfasste Rezepte können deshalb nicht durch eine beliebige Rezeptrolle automatisch eindeutig erkannt werden.

**Kennt das Rezept** beruht auf ausdrücklich gelesenen Kenntnissen des betreffenden Charakters. **Fehlt – möglicher Bedarf** beruht auf ausdrücklich gelesenen unbekannten Rezepten. Das bedeutet noch nicht, dass der Charakter alle Lernvoraussetzungen erfüllt: Ruf, Spezialisierung, Stufe und andere Einschränkungen müssen zusätzlich geprüft werden. Fehlende Daten werden niemals als „kennt es nicht“ ausgelegt. Berufsscans älter als sieben Tage sind veraltet. Ein Berufswechsel oder veränderte Fertigkeitsstufen verlangen einen neuen Scan.

## Kalender und Berechtigungen

Ein Termin liegt maximal 90 Tage in der Zukunft. Pro Charakter sind zwölf Termine vorgesehen. Termine bleiben bis 24 Stunden nach Beginn sichtbar. Eingabe und Anzeige verwenden die **lokale Zeit des jeweiligen PCs**; übertragen wird derselbe absolute Zeitpunkt. Anmeldungen sind unverbindlich und können eine gewünschte Gruppengröße überschreiten. Es werden keine Gruppen automatisch gebildet. Eigene Termine und eigene Anmeldungen werden jeweils vom betreffenden Charakter verwaltet.

Die Gildenleitung und die beiden fest eingetragenen Projektadministratoren **Magickid Eisenbart** und **Magickid Waldhain** haben unabhängig vom Rang Zugriff auf alle Addonbereiche und die Rechtevergabe. Beide vom Nutzer genannten Charaktere gehören zu Normal PVE. Forever-Vor- und Nachnamen werden als vollständiger Charaktername behandelt; der Nachname ist kein Realm. Es wird keine Admin-Ausnahme für bloß „Magickid“ oder den ersten Installierenden erzeugt.

Für Gildenrezepte und Kalender gibt es jeweils Lese- und Schreibschwellen, dazu eine Leseschwelle für den Adminbereich. Der gewählte Rang und alle höheren Ränge erhalten das Recht. Schreibrechte setzen Leserechte voraus. Standard: alle Mitglieder dürfen Rezepte und Kalender lesen/schreiben; der Adminbereich ist zunächst der Gildenleitung und den festen Projektadmins vorbehalten. Die eigentlichen WoW-Gildenränge und -Berechtigungen werden nicht geändert.

Rechte werden nur von aktuell als Gildenleitung erkannten Charakteren oder den fest eingetragenen Projektadmins angenommen. Andere Clients kontrollieren Schreibberechtigungen beim Empfang ebenfalls. Die festen Projektadmins lassen sich durch Rangregeln nicht aussperren. Nach einer ersten Synchronisierung bleibt die Rangkonfiguration lokal gespeichert. Eine frische Installation muss die Konfiguration zunächst von einem berechtigten online befindlichen Administrator empfangen. Bis dahin gelten die dokumentierten Voreinstellungen.

Die Rangregeln steuern die normale Oberfläche und akzeptierte Änderungen. Sie bieten **keine vertrauliche Datenabschottung** gegenüber veränderten Addons: Gilden-Addon-Nachrichten werden an den Gildenkanal verteilt. Der Adminbereich verwendet direkt die WoW-Gildenliste. Die Offlinezeit betrifft Charaktere, nicht sicher die Aktivität eines Menschen auf anderen Twinks. Fehlende Zeiten bleiben unbekannt; Monate werden mit 30,5 Tagen angenähert. Es werden keine Mitglieder automatisch entfernt.

## Installation und Updates

Vorgesehener Benutzerweg: **CurseForge**, dort ausdrücklich die Installation **WoW Forever** auswählen. Nach Freigabe des Projekts installieren Mitglieder Salon Addon einmal und aktualisieren es anschließend dort wie ihre anderen Addons. Kein eigenes Windows-Programm, kein Salon-Updater und keine geplante Hintergrundaufgabe sind erforderlich oder enthalten. Automatische Aktualisierung hängt von den CurseForge-Einstellungen ab und setzt eine laufende CurseForge-App voraus. Das Addon selbst lädt keine Programmdateien herunter.

Das CurseForge-Projekt hat die ID **1911120** ([Vorschau](https://www.curseforge.com/wow/addons/salonaddon/preview)). Der erste Alpha-Upload war erfolgreich (Datei-ID **10667928**, [Workflow](https://github.com/Magickid81/SalonAddon/actions/runs/52213822262)). Die Moderationsfreigabe steht noch aus. Das Uploadverfahren und die Paketinformationen sind in `distribution/CURSEFORGE.md` dokumentiert. GitHub Actions prüft den Paketbau und überträgt neu veröffentlichte GitHub-Releases zu CurseForge. Fehler können über [GitHub Issues](https://github.com/Magickid81/SalonAddon/issues) gemeldet werden.

Für einen gezielten manuellen Vorabtest die ZIP-Datei aus `artifacts/` in `Interface/AddOns` entpacken. Es muss genau `Interface/AddOns/SalonAddon/SalonAddon.toc` entstehen. Nach Installation oder Update WoW neu starten. Vorhandene SavedVariables bleiben außerhalb des Addonordners erhalten. Installation und Testbetrieb im Spiel sind nicht durch die automatisierten Prüfungen nachgewiesen.

## Daten und Grenzen

Der unsichtbare Gildenaustausch enthält Charaktername, Beruf mit Fertigkeit und Scanzeit, erfasste Rezeptkenntnisse und Produkt-ID, Kalendertermine, eigene Rollen-Anmeldungen, Addon-Version sowie autorisierte Rangkonfiguration. Es werden weder persönliche Taschen-/Bankbestände noch Gold, Chattexte, Ausrüstung oder Zugangsdaten übertragen. Nur eigene Daten werden erneut gesendet; Offline-Stände werden lokal gespeichert und nicht stellvertretend für andere Charaktere veröffentlicht. Mitglieder brauchen daher zeitweise überlappende Onlinezeiten. Ein Wechsel der Gilde trennt den aktiven Datenbestand und verwirft laufende Übertragungen.

Materialalternativen mit mehreren möglichen Gegenständen werden noch nicht ausgewertet. Fehlende Materialdaten werden entsprechend angezeigt. Der Ausrüstungsvergleich bewertet verfügbare Grundwerte, keine klassenabhängige Stärke, Setboni oder Spezialeffekte. Ein Zweihandvergleich enthält keinen vollständigen kombinierten Nebenhandvergleich.

## Entwicklung und Nachweise

```text
npm ci
npm test
npm run build
```

25 automatisierte Lua-/Oberflächen-/Protokollprüfungen in Fengari bestehen. Sie prüfen insbesondere vollständige Nachnamen, dauerhafte Projektadmins, Rangkontrollen auf Sender-/Empfängerseite, fehlende/veraltete Rezeptdaten, Bank-Unklarheit, unvollständige Übertragungen, Rollen und Kalender, Gildenwechsel und die Abwesenheit sichtbarer Chat-/Gildenbank-Aufrufe. Das ist eine nachgebildete Umgebung und **kein Spieltest**. Das ZIP wird beim Bau nochmals auf Struktur, Dateien und Texturformat geprüft.

`scripts/Convert-Logo.ps1` konvertiert das vom Nutzer bereitgestellte Original in die WoW-Textur und ein quadratisches CurseForge-Icon. Das Motiv wird nicht neu gestaltet. Es ist nur ein Entwicklungswerkzeug, kein Programm für Mitglieder.

Die Spielabnahme umfasst noch: echte Forever-Berufs-/Reagenzdaten, Bankaktualisierung, Ausrüstungswerte und Darstellung, Gildensynchronisierung mit mehreren realen Clients, tatsächliche Rangwechsel sowie die CurseForge-Installation und Aktualisierung. Keine offiziellen Spielclients wurden für diese Entwicklung verändert oder gesteuert.

## Referenzen

- [Forever-Berufsschnittstelle](https://warcraft.wiki.gg/wiki/API_C_TradeSkillUI.GetBaseProfessionInfo)
- [Rezeptdaten und Materialien](https://warcraft.wiki.gg/wiki/API_C_TradeSkillUI.GetRecipeSchematic)
- [Addon-Nachrichten und Registrierung](https://warcraft.wiki.gg/wiki/API_C_ChatInfo.RegisterAddonMessagePrefix)
- [Forever-Nachnamen und bekannte Verwechslungsgefahr](https://github.com/ATTWoWAddon/AllTheThings/issues/2630)
- [WoW-Gildenränge](https://warcraft.wiki.gg/wiki/API_GetGuildRosterInfo)
- [Letzte Onlinezeit](https://warcraft.wiki.gg/wiki/API_GetGuildRosterLastOnline)
- [CurseForge mit Forever](https://blog.curseforge.com/wow-forever-migrate-addons-beta-to-live/)
- [CurseForge-Updateeinstellungen](https://support.curseforge.com/support/solutions/articles/9000193488-getting-started/1000)
- [CurseForge-Projektanlage und Moderation](https://support.curseforge.com/support/solutions/articles/9000197241)
