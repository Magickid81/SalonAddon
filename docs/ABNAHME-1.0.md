# Salon Addon · Abnahme für Version 1.0

Ausgangsstand: lokale Version 0.7.0 für WoW Forever. Die automatisierten Tests verwenden simulierte WoW-Clients. Eine öffentliche CurseForge-Veröffentlichung erfolgt nach ausdrücklicher Freigabe.

## Bereits im Spiel belegte Funktionen

- Kalendertermin mit unterschiedlichen angemeldeten Rollen und sichtbaren Namen.
- Empfangenes Auftragsereignis eines Gildenmitglieds.
- Empfangene Berufsprofile mit Schneiderei, Verzauberkunst und Erster Hilfe sowie ein separater Handwerkskatalog.
- Aufruf des kompakten Termin-Editors nach der Korrektur der früheren Clientabstürze.

## Praxistest zunächst mit mindestens zwei Gildenmitgliedern

| Test | Erwartetes Ergebnis | Status |
| --- | --- | --- |
| Beide installieren dasselbe lokale Paket und laden die Oberfläche neu | Eigene gespeicherte Daten bleiben erhalten; Version 0.7.0 sichtbar | Offen |
| Gildendaten abgleichen und Einstellungen öffnen | Für den jeweils anderen werden Version, Berufe, Rezepte und Handwerksdaten angezeigt; Versand und Empfang enden ohne Dauerschleife | Offen |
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

## Freigabe

- [ ] Keine offenen funktionskritischen Fehler; automatisierte Prüfungen und manueller Test des ZIP-Pakets bestanden.
- [ ] CurseForge-Projekt freigegeben; Installation und Update eines Gildenmitglieds über CurseForge geprüft.
- [ ] Nutzer bestätigt Veröffentlichung der stabilen 1.0 ausdrücklich. Danach Upload über den vorhandenen manuellen Workflow.
