# Salon Addon – Übergabe

## Verbindlicher Umfang

WoW Forever, eigenständiges Gildenaddon namens Salon Addon. Keine Gildenbank. Der Nutzer hat nach dem ersten Spieltest die Handwerksbörse mit Rezeptvermittlung, Materialbedarf zum Skillen und Herstellungsbestellungen verlangt. Den Ausrüstungsvergleich hat er ausdrücklich als überflüssig bewertet; sein Reiter wurde durch Aufträge ersetzt. Itemicons mit nativen Tooltips und klar lesbare Mengenbeschriftungen sind erforderlich. Weiterhin gewünscht: Startkacheln und Helligkeit, Kalender für Dungeons/Raids/Events, Rollen-Anmeldungen, rangbasierte Lese-/Schreibrechte und Inaktivitätsübersicht. Keine sichtbaren Chatnachrichten. Das vom Nutzer bereitgestellte Gildenlogo verwenden.

**Magickid Eisenbart** und **Magickid Waldhain** sind vollständige Forever-Charakternamen mit Vor-/Nachnamen, beide Normal PVE. Eisenbart/Waldhain sind keine Realms. Beide sind fest eingetragene Projektadmins unabhängig vom Rang.

## Aktuelle Implementierung

Alle acht Registerkarten und die dazugehörigen Module liegen in `addon/SalonAddon`. Komplette Berufsscans werden atomar übernommen. Unsichtbarer Gildenaustausch mit begrenzten, gedrosselten Paketübertragungen, aktueller Gildenmitgliedschaft als Empfangsfilter und Rechteprüfung beim Empfang. Fremde Änderungsidentitäten werden nicht angenommen. Kein Code für einen separaten Windows-Updater ist enthalten: Der Nutzer hat das ausdrücklich abgelehnt.

GitHub: https://github.com/Magickid81/SalonAddon. Benutzer sollen **über CurseForge installieren und aktualisieren**. Der Nutzer hat das Projekt mit ID **1911120** angelegt und den Upload-Token als GitHub Actions Secret `CURSEFORGE_API_TOKEN` hinterlegt. Uploadworkflow und Versionsprüfung liegen in `.github/workflows/curseforge.yml` und `scripts/publish_curseforge.py`. Der erste Alpha-Upload war erfolgreich: Datei-ID **10667928**, [Workflow](https://github.com/Magickid81/SalonAddon/actions/runs/52213822262), WoW 1.60.1. Die erste Freigabe steht aus. Als gemeinsamen Fehlertracker die externen GitHub Issues in CurseForge verlinken; die Einstellung dort ist noch nicht bestätigt.

## Prüfen und bauen

`npm ci`, `npm test`, `npm run build`. 25 Tests bestanden, ZIP-Struktur/Textur/Dateien geprüft. `artifacts/SalonAddon-Forever-0.1.0.zip` ist das vorbereitete Vorabpaket. Englischsprachige CurseForge-Beschreibung und Einreichungshinweise liegen unter `distribution/`, dort auch das quadratische Logo. CI unter `.github/workflows/check.yml` führt Tests und Paketbau aus.

Eine Spielprüfung ist noch nicht erfolgt. Keine offiziellen Clients steuern oder verändern und keinen Spieltest behaupten. Bestehende andere Insel-Projekte wurden nicht geändert. Die Spiel- und Mehrclientabnahme sowie die wirkliche CurseForge-Installation/Updateprüfung bleiben offen.

## Wesentliche Grenzen

- Alle teilnehmenden Charaktere müssen die eigenen Berufe öffnen und zeitweise gemeinsam online sein.
- „Fehlt“ bedeutet möglichen Bedarf, keine vollständige Lernbarkeitsprüfung.
- Keine komplette Rezeptgegenstand-zu-Herstellungszauber-Datenbank. Gegenstandslinks werden über Namen gesucht; Auswahl erfolgt durch Benutzer.
- Unbekannte oder veraltete Rezept-/Bankdaten bleiben gekennzeichnet.
- Kalender: zwölf Termine pro Charakter, bis 90 Tage voraus, sichtbar bis 24 Stunden nach Beginn; lokale Zeitdarstellung. Änderungen/Anmeldungen gehören dem jeweiligen Charakter.
- Rangrechte sind Bedien-/Änderungsregeln, keine Vertraulichkeit gegenüber veränderten Clients im Gildenkanal. Neue Installationen müssen die Konfiguration erst von einem berechtigten online befindlichen Administrator empfangen.
- Inaktivität laut WoW-Roster, mit Monatsnäherung und unbekannten Werten; keine automatische Entfernung von Mitgliedern.
- Kein eigener Desktop-Updater, keine geplante Aufgabe. CurseForge übernimmt den gewählten Installations-/Updateweg, sobald Projekt und Dateien freigegeben sind.
