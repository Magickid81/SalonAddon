# Salon Addon – Übergabe

## Verbindlicher Umfang

WoW Forever, eigenständiges Gildenaddon namens Salon Addon. Keine Gildenbank. Der Nutzer hat nach dem ersten Spieltest die Handwerksbörse mit Rezeptvermittlung, Materialbedarf zum Skillen und Herstellungsbestellungen verlangt. Den Ausrüstungsvergleich hat er ausdrücklich als überflüssig bewertet; sein Reiter wurde durch Aufträge ersetzt. Itemicons mit nativen Tooltips und klar lesbare Mengenbeschriftungen sind erforderlich. Weiterhin gewünscht: Startkacheln und Helligkeit, Kalender für Dungeons/Raids/Events, Rollen-Anmeldungen, rangbasierte Lese-/Schreibrechte und Inaktivitätsübersicht. Keine sichtbaren Chatnachrichten. Das vom Nutzer bereitgestellte Gildenlogo verwenden.

**Magickid Eisenbart** und **Magickid Waldhain** sind vollständige Forever-Charakternamen mit Vor-/Nachnamen, beide Normal PVE. Eisenbart/Waldhain sind keine Realms. Beide sind fest eingetragene Projektadmins unabhängig vom Rang.

## Aktuelle Implementierung

Alle acht Registerkarten und die dazugehörigen Module liegen in `addon/SalonAddon`. Komplette Berufsscans werden atomar übernommen. Unsichtbarer Gildenaustausch mit begrenzten, gedrosselten Paketübertragungen, aktueller Gildenmitgliedschaft als Empfangsfilter und Rechteprüfung beim Empfang. Fremde Änderungsidentitäten werden nicht angenommen. Kein Code für einen separaten Windows-Updater ist enthalten: Der Nutzer hat das ausdrücklich abgelehnt.

GitHub: https://github.com/Magickid81/SalonAddon. Benutzer sollen **über CurseForge installieren und aktualisieren**. Der Nutzer hat das Projekt mit ID **1911120** angelegt und den Upload-Token als GitHub Actions Secret `CURSEFORGE_API_TOKEN` hinterlegt. Uploadworkflow und Versionsprüfung liegen in `.github/workflows/curseforge.yml` und `scripts/publish_curseforge.py`. Der erste Alpha-Upload war erfolgreich: Datei-ID **10667928**, [Workflow](https://github.com/Magickid81/SalonAddon/actions/runs/52213822262), WoW 1.60.1. Die erste Freigabe steht aus. Als gemeinsamen Fehlertracker die externen GitHub Issues in CurseForge verlinken; die Einstellung dort ist noch nicht bestätigt.

**Veröffentlichungsentscheidung vom 28.12.2026:** Jede neue Version darf erst nach konkreter ausdrücklicher Freigabe des Nutzers zu CurseForge hochgeladen werden. Entwicklung, GitHub-Quellcode-Commits, Tests, lokale Pakete und die lokale Testinstallation können weiterlaufen. Der frühere Release-Trigger wurde entfernt; `curseforge.yml` ist nur noch per manuellem Workflow-Aufruf nutzbar. Die tägliche Fehlerwartung bereitet geprüfte lokale Versionen vor und lädt sie nicht automatisch hoch. Bereits hochgeladene Versionen 0.1.0 und 0.2.0 bleiben bestehen, bis der Nutzer eine andere Anweisung gibt.

Lokale Version **0.2.1** korrigiert die vom Nutzer im Spiel gefundenen Probleme: eigener Rezeptstatus immer sichtbar; Filter für erfasste Mitgliedsdaten; Rezeptangebote auch ohne Empfänger; Mengenfelder behalten den Fokus; eigener Hersteller ermöglicht einen privaten Testauftrag ohne Gildenaustausch; größere deckende Rosen-Textur im Kopf und an der Minimap. 32 automatisierte Tests bestanden, ZIP mit 15 Dateien geprüft. Am 28.12.2026 bei geschlossenem WoW direkt in den Forever-Addonordner installiert und die 15 installierten Dateien gegen das Manifest verifiziert. Die Version bleibt bis ausdrücklicher Nutzerfreigabe ausschließlich ein lokales Testpaket; kein GitHub-Release und kein CurseForge-Upload.

Lokale Version **0.3.0** enthält zusätzlich den Reiter Verzauberungen mit eigener Ausrüstung, Rezepten der Gildenverzauberer, deren Online-/Datenstatus und Materialliste. Native Eignungsprüfung und gekennzeichnete Platzvorschläge werden unterschieden. Der Minimap-Knopf ist auf 28 × 28 verkleinert, mit eigener 32 × 32 BLP-Textur und separater Kopftextur. 34 automatisierte Tests bestanden. ZIP mit 18 Dateien geprüft und am 28.12.2026 bei geschlossenem WoW im Forever-Addonordner installiert. Die Spielabnahme steht aus. Veröffentlichung bleibt manuell.

Lokale Version **0.4.0** enthält in Berufe & Material und Gildenrezepte einen aufklappbaren Berufsbaum aus nativen WoW-Kategorien und Rezepten. Kategorien werden beim erneuten Berufsscan separat für den bisherigen Gildenaustausch kompatibel übertragen. Materialbedarf folgt bekannten Rezeptverwendungen; unzugeordnete Gesuche bleiben auffindbar. Der separate Dungeon-Reiter wurde auf Wunsch entfernt, Dungeon-Termine und Anmeldungen werden vollständig über den Kalender verwaltet. 36 automatisierte Tests bestanden. ZIP mit 19 Dateien geprüft und am 28.12.2026 bei geschlossenem WoW direkt in den Forever-Addonordner installiert. Die 19 installierten Dateiprüfsummen stimmen. Die Spielabnahme steht aus. Veröffentlichung bleibt manuell.

## Prüfen und bauen

`npm ci`, `npm test`, `npm run build`. Version 0.2.0: 28 Tests bestanden, ZIP-Struktur/Textur/Dateien geprüft. `artifacts/SalonAddon-Forever-0.2.0.zip` war das erstmals hochgeladene Vorabpaket. GitHub-Release `v0.2.0-alpha.1`, CurseForge Alpha-Datei **10668394** am 28.12.2026 erfolgreich hochgeladen ([Workflow](https://github.com/Magickid81/SalonAddon/actions/runs/52217750802)); Moderationsfreigabe offen. Die Version wurde bei geschlossenem WoW im Nutzerclient `E:\Spiele\WOW\World of Warcraft\_forever_\Interface\AddOns\SalonAddon` installiert, alle 14 Dateiprüfsummen stimmen. Vorherigen Addonordner gesichert, gespeicherte Einstellungen außerhalb des Ordners erhalten. Englischsprachige aktuelle CurseForge-Beschreibung und Einreichungshinweise liegen unter `distribution/`, dort auch das quadratische Logo. Die bisherige externe Projektbeschreibung muss der Nutzer noch durch die aktualisierte Beschreibung ersetzen. CI unter `.github/workflows/check.yml` führt Tests und Paketbau aus.

Der Nutzer hat 0.1.0 im offiziellen Forever-Client selbst ausprobiert und die Oberfläche kritisiert. Die eigenständige Prüfung von 0.2.0 im Spiel, insbesondere Auftragsablauf mit zwei echten Clients und Tooltips, steht noch aus. Spielsteuerung und offizielle Spieltests durch die KI sind nicht beauftragt. Der Nutzer hat die direkte lokale Addoninstallation zum eigenen Test ausdrücklich gewünscht. Die wirkliche CurseForge-Installation/Updateprüfung bleibt offen.

## Wesentliche Grenzen

- Alle teilnehmenden Charaktere müssen die eigenen Berufe öffnen und zeitweise gemeinsam online sein.
- „Fehlt“ bedeutet möglichen Bedarf, keine vollständige Lernbarkeitsprüfung.
- Keine komplette Rezeptgegenstand-zu-Herstellungszauber-Datenbank. Gegenstandslinks werden über Namen gesucht; Auswahl erfolgt durch Benutzer.
- Unbekannte oder veraltete Rezept-/Bankdaten bleiben gekennzeichnet.
- Kalender: zwölf Termine pro Charakter, bis 90 Tage voraus, sichtbar bis 24 Stunden nach Beginn; lokale Zeitdarstellung. Änderungen/Anmeldungen gehören dem jeweiligen Charakter.
- Rangrechte sind Bedien-/Änderungsregeln, keine Vertraulichkeit gegenüber veränderten Clients im Gildenkanal. Neue Installationen müssen die Konfiguration erst von einem berechtigten online befindlichen Administrator empfangen.
- Inaktivität laut WoW-Roster, mit Monatsnäherung und unbekannten Werten; keine automatische Entfernung von Mitgliedern.
- Kein eigener Desktop-Updater, keine geplante Aufgabe. CurseForge übernimmt den gewählten Installations-/Updateweg, sobald Projekt und Dateien freigegeben sind.
