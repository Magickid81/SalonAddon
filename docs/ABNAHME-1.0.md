# Salon Addon · Abnahme für Version 1.0

Aktueller Abnahmestand: lokale Version 1.0.0 für WoW Forever. Die automatisierten Tests verwenden simulierte WoW-Clients. Eine öffentliche CurseForge-Veröffentlichung erfolgt nach ausdrücklicher Freigabe.

## Bereits im Spiel belegte Funktionen

- Kalendertermin mit unterschiedlichen angemeldeten Rollen und sichtbaren Namen.
- Empfangenes Auftragsereignis eines Gildenmitglieds.
- Empfangene Berufsprofile mit Schneiderei, Verzauberkunst und Erster Hilfe sowie ein separater Handwerkskatalog.
- Aufruf des kompakten Termin-Editors nach der Korrektur der früheren Clientabstürze.

## Praxistest zunächst mit mindestens zwei Gildenmitgliedern

| Test | Erwartetes Ergebnis | Status |
| --- | --- | --- |
| Beide installieren dasselbe lokale Paket und laden die Oberfläche neu | Eigene gespeicherte Daten bleiben erhalten; neue Versionsnummer sichtbar | Für 0.7.0 bei beiden im Spiel bestätigt, eigener Datenbestand lokal verifiziert; Wiederholung mit 1.0.0 ausstehend |
| Gildendaten abgleichen und Einstellungen öffnen | Für den jeweils anderen werden Version, Berufe, Rezepte und Handwerksdaten angezeigt; Versand und Empfang enden ohne Dauerschleife | Berufsprofile in beide Richtungen bestätigt; aktueller Handwerkskatalog und Ruhe der Warteschlangen noch prüfen |
| Einer loggt während der Übertragung aus und später wieder ein | Keine halben Rezeptlisten; nach erneutem Abgleich vollständiger Stand | Offen |
| Rezeptrolle aus Tasche und aus persönlicher Bank anbieten, zurückziehen und erneut anbieten | Gegenstand, Stückzahl, Lernstatus und erfasste Fertigkeitsanforderung stimmen; Rücknahme kommt beim anderen Client an | Offen |
| Materialgesuch und Skillplan veröffentlichen und zurückziehen | Nur ausdrücklich gesuchte Materialien erscheinen; richtige Mengen, nachvollziehbare Rücknahme | Offen |
| Bestellung mit realem Hersteller | Menge und Materialien stimmen; jeder Schritt löst beim anderen die Minimap-Markierung aus; nach Öffnen gelesen | Offen |
| Bestellung ablehnen und stornieren | Beide sehen den korrekten Endstatus; keine erneute Markierung bei identischem Abgleich | Offen |
| Verzauberungen für verschiedene getragene Ausrüstungsplätze | Nur passende Ausrüstungsplätze, Name des Verzauberers, Materialien und Tooltip sichtbar | Offen |
| Dungeon anlegen, bearbeiten, löschen und anmelden | Rollenplätze, Reserve und Nachrücken stimmen nach Abgleich beider Clients | Offen |
| Teilnehmer einladen | Nur regulär bestätigte Online-Mitglieder außerhalb der Gruppe werden eingeladen; WoW-Bestätigung bei Bedarf | Offen |
| Raid und Event planen | Korrekte Teilnehmerzahl, fünf Raid-Reserveplätze, Event-Gildensymbol | Offen |
| Login-Erinnerung an Vortag sowie Veranstaltungstag | Genau eine Erinnerung pro Phase und Charakter | Offen |
| Rechte zweier unterschiedlicher Ränge | Lesen und Schreiben entsprechend Rangkonfiguration; beide Projektadmins auf Normal PvE unabhängig vom Rang | Offen |
| Gildenwechsel/Twink ohne Gilde bzw. andere Spielregel | Getrennte gespeicherte Gildendaten und keine gildenübergreifenden Nachrichten; Admin-Ausnahme gilt auf Normal PvE | Offen |

## Test mit mehreren Gildenmitgliedern

- [ ] Gleichzeitiger Abgleich mehrerer großer Berufsstände; Statusanzeige beobachten und Ergebniszahlen vergleichen.
- [ ] Gleichzeitige Kalenderanmeldungen bei beinahe voller Gruppe; kein unbemerkter Überhang von Zusagen.
- [ ] Performancevergleich am selben Ort und mit derselben Grafik-/Addonkonfiguration: Salon geschlossen, geöffnet und während Abgleich. FPS im Spiel erfassen, keine anhaltende Verschlechterung oder LUA-/Clientabstürze.
- [ ] Verschiedene Fenstergrößen überprüfen; Texte, Tooltips und Mengenfelder vollständig lesbar, keine Fokusverluste.
- [ ] Fehlerberichte über den GitHub-Issue-Tracker mit Version und Schritten zur Reproduktion sammeln.

## Automatisierte Vorprüfung 0.7.0

61 Tests bestanden. Die Simulation einer vorhandenen lokalen SavedVariables-Datei bestätigt, dass Normal-PvE-Adminrechte und gespeicherte Berufs-/Gildendaten beim Upgrade erhalten bleiben. Ein synthetischer Test mit 90 Mitgliedern, 27.000 Rezeptdatensätzen und 13.500 Herstellereinträgen hat einmaligen Indexaufbau sowie wiederholte Suchanfragen geprüft. In Node/Fengari dauerten 20 erneute Abfragen der zwischengespeicherten Herstellerliste rund 15 ms insgesamt. Die tatsächliche Framerate, der native Client und der Gildenserver müssen weiterhin im Spiel abgenommen werden.

## Lokaler Spieltest am 28.12.2026

- Version 0.7.0 bei Magickid Eisenbart installiert und Oberfläche neu geladen. Die anschließend gespeicherte Datei enthält weiterhin fünf eigene Berufe, das vorhandene Berufsprofil und den Handwerkskatalog von Swen Bibabutz sowie die Zuordnung zum Normal-PvE-Regelwerk.
- Der WoW-Client wurde von 21:24 bis 21:29 beobachtet und reagierte bei allen Stichproben. Kein neuer nativer Absturzbericht. Eine FPS-Stichprobe bei geschlossenem Salon-Fenster ergab 59 FPS.
- Swens gespeichertes Profil stammt aus Version 0.6.4 und wurde vor dem Upgrade empfangen. Er war bei der Sichtprüfung offline. Ein neuer Abgleich zweier Clients mit Version 0.7.0 sowie der Vergleich der Framerate während eines Abgleichs stehen aus.

## Zweiter Spieltest am 28.12.2026 mit Swen Bibabutz

- 21:43–21:49: Der Versand und der Empfang liefen in Version 0.7.0. Das neue Berufsprofil von Swen wurde zunächst mit 767 Rezepten und danach mit fünf Berufen und 902 Rezepten empfangen. Der Nutzer bestätigte, dass seine eigenen Daten auch bei Swen angekommen sind.
- Die nach dem Reload um 21:49:43 geschriebene SavedVariables-Datei enthält Swens 0.7.0-Profil mit Empfangszeit 21:49:19 (263 Verzauberungen, 472 Schneiderrezepte, 3 Angeln, 132 Kochkunst, 32 Erste Hilfe). Der bisherige Handwerkskatalog mit 145 Einträgen trägt noch den Zeitstempel 21:17:51.
- FPS-Stichproben während des laufenden Abgleichs bei geöffnetem Salon-Fenster: 75–85 FPS. Nach dem Reload kurzzeitig 13 FPS während der UI-Ladephase, danach wieder 66 FPS. Keine kontrollierte Messung der CPU-Zeit des einzelnen Addons.
- Swen erschien während des aktiven Empfangs in der Salon-Statusanzeige weiterhin als offline. Ursache der Abweichung vom tatsächlichen Online-Status und vollständiger Abschluss der Handwerksübertragung müssen weiter geprüft werden.

## Automatisierte Vorprüfung 1.0.0

- 64 Tests bestanden. Reproduziert und korrigiert wurden die Offline-Anzeige bei laufendem Empfang sowie der bei großen Berufsprofilen zurückgestellte Katalog- und Kategorienversand. Die Prüfung umfasst auch unterbrochene Übertragungen und die Abwehr älterer Berufsprofile nach vollständigem Empfang neuerer Daten.
- Mit der realen gespeicherten Datei von Magickid Eisenbart wurden alle vier Handwerksformate kodiert und erfolgreich dekodiert. Bei acht erneut angeforderten Abgleichen während des simulierten Paketversands wurden alle Datenströme vollständig empfangen und die Warteschlangen anschließend geleert.
- Der aktuelle GitHub-Issue-Tracker des Projekts enthält keine offenen Einträge (Abfrage am 28.12.2026).
- Paket `SalonAddon-Forever-1.0.0.zip` mit 19 Dateien gebaut und geprüft. Veröffentlichungsmetadaten im Trockenlauf erfolgreich validiert. Lokale Installation bei Magickid Eisenbart am 28.12.2026 um 21:58 Uhr, neun aktualisierte Dateien, alle 19 Prüfsummen stimmen. Sicherung von 0.7.0 und vorhandenen SavedVariables erstellt. Wiederholung der noch offenen manuellen Spieltests anhand der Tabelle erforderlich.

## Freigabe

- [ ] Keine offenen funktionskritischen Fehler; automatisierte Prüfungen und manueller Test des ZIP-Pakets bestanden.
- [ ] CurseForge-Projekt und 1.0.0-Release freigegeben (Author-Dashboard-Screenshot). Installation und Update eines Gildenmitglieds über CurseForge noch prüfen.
- [x] Nutzer bestätigte die CurseForge-Veröffentlichung von 1.0.0 ausdrücklich am 28.12.2026. Der manuelle Workflow übermittelte das Release-Paket erfolgreich (Datei-ID 10689972). Die abschließende Spielabnahme bleibt offen.
- [x] Release-Datei 1.0.0 für Spielversion 1.60.1 genehmigt. Dashboard-Screenshot vom Nutzer zeigt „Approved“ und Release-Typ R.
- [ ] Öffentliche Auffindbarkeit und Installation über CurseForge bestätigen. Die öffentliche Dateiseite war über die externe Abfrage noch nicht verifizierbar.
