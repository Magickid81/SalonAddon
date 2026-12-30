# 1.1.3 – Stündlicher Gildenabgleich (lokale Testversion)

- Ein vollständiger Abgleich aller vorhandenen Gildendaten wird etwa stündlich auch bei geschlossenem Salon-Fenster ausgelöst. Zeitversetzte Abfragen und das Verschieben des eigenen Abgleichs nach einer vollständigen Gildenabfrage reduzieren Mehrfachversand. Die bestehenden gedrosselten Paketübertragungen bleiben erhalten.
- Die Einstellungen zeigen die Zeit bis zur nächsten automatischen Abfrage. Persönliche Bestände und Berufe werden weiterhin entsprechend der bisherigen Scanregeln erfasst.

# 1.1.2 – Fortschrittsbalken und Navigation (lokale Testversion)

- Echte farbige Balken für die Fertigkeitsstände auf der Startseite. Die aktive Seitennavigation bleibt nach einem Mauswechsel hervorgehoben.
- Berufsgruppen im Rezeptbaum zeigen die passenden WoW-Berufssymbole. Der Kalender erhält eine scrollbare Teilnehmerliste mit größeren Klassensymbolen, separaten Namen, Klassen, Rollen und Anmeldestatus.
- Die erfolgreiche Sichtprüfung von Startseite und Berufe & Material mit Version 1.1.1 bestätigte den verzögerten Aufbau im Forever-Client. Der begrenzte Aufbau bleibt erhalten.

# 1.1.1 – Reduzierter Aufbau beim Öffnen (lokale Testversion)

- Seitennavigation und Startseite öffnen mit weniger UI-Elementen. Weitere Reiter werden beim ersten Besuch aufgebaut und anschließend wiederverwendet. Klassensymbole, Dashboard-Symbole und Fortschrittsanzeige verwenden kompakte Textdarstellungen.
- Reaktion auf einen nativen Forever-Absturz beim Öffnen von 1.1.0. Der tatsächliche native Auslöser ist noch im Client zu bestätigen.

# 1.1.0 – Neue Salon-Oberfläche und Kalenderklassen (lokale Testversion)

- Seitliche Navigation mit Gildenrose, Seitentitel, aktiver Registerkarte und eigener dunkelgrauer Salon-Farbgestaltung. Startseite mit Gildenwappen, beruflichen Fertigkeitsständen, Kennzahlen und kommenden Gildenterminen. Die Fenstergröße passt sich an den verfügbaren Bildschirm an.
- Einheitliche Gestaltung der Rezeptbäume, Auftragslisten, Verzauberungen und Kalenderfelder mit dezenter Zeilenabsetzung und hervorgehobener Auswahl.
- Kalender zeigt angemeldete Charaktere mit Klassenname, Klassensymbol und Klassenfarbe sowie die Klassenverteilung der Stammgruppe. Rollen, Reserve, Einladung und Termintooltips bleiben verfügbar.

# 1.0.2 – Bestelloberfläche ohne Testauftrag (lokale Testversion)

- Eigene Rezepte zeigen den Hinweis zur Selbstherstellung und die Materialberechnung. Bestellungen können bei anderen Gildenherstellern ausgelöst werden.
- Die Ausführung lokaler Testaufträge aus der Entwicklungsphase ist entfernt. Alte gespeicherte Testdaten erscheinen nicht mehr in der Auftragsübersicht.

# 1.0.1 – Deutsche Verzauberungsbeschreibungen (lokale Testversion)

- Deutsche Zauber- oder Rezeptbeschreibungen werden bevorzugt. Eindeutige englische Verzauberungsboni wie „30 additional armor“ werden mit dem tatsächlichen Zahlenwert auf Deutsch dargestellt. Unbekannte Effekte erhalten einen deutschen Hinweis auf den nativen Zaubertooltip.
- Die ursprünglichen Zauberdaten bleiben für die Ausrüstungsplatzprüfung verfügbar. Ein Regressionstest prüft die tatsächliche Detailsicht mit der vom Nutzer gemeldeten Beschreibung.

# 1.0.0 – Lokaler Abnahmestand

- Aktiver Empfang von Gildendaten zählt vorübergehend als Online-Nachweis, falls die native Gildenliste den Online-Status noch nicht aktualisiert hat. Der native Gildenstatus wird bei Bedarf gedrosselt erneut angefragt.
- Berufsprofile, Handwerkskataloge und Rezeptkategorien werden abwechselnd übertragen. Aufträge, Rezeptangebote und Kalender behalten ihren bevorzugten Versand. Die Paketfrequenz bleibt unverändert.
- Unvollständige und ältere Berufsprofile überschreiben keine neueren vollständigen Stände. Empfangszeiten für Berufsprofile und Kataloge werden getrennt angezeigt.
- 64 automatisierte Prüfungen bestanden; vollständiger Abgleich mit echten gespeicherten Rezeptdaten und wiederholten Anfragen in der Simulation geprüft. Der reale Zwei-Client-Abgleich von Version 0.7.0 ist bestätigt, die Abnahme des neuen Pakets steht aus.

# 0.7.0 – Stabilisierung und Gildenabgleich (lokale Testversion)

- Abgleichstatus je Mitglied in Einstellungen: Version, empfangene Berufe/Rezepte, Herstellungsdaten, Zeitpunkt und Fortschritt der laufenden Pakete.
- Laufende Übertragungen werden durch weitere Anfragen nicht neu gestartet. Bei unterbrochenen Übertragungen erfolgen höchstens zwei gezielte Wiederholungsanfragen an den jeweiligen aktuellen Absender, mit zeitlichem Abstand. Das bestehende Datenformat bleibt kompatibel.
- Die Normal-PvE-Adminausnahme verwendet die Spielregeln von Forever. Geänderte Rangrechte filtern bereits empfangene Rezept- und Kalenderdaten unmittelbar. Lokale Daten anderer Spielregeln werden getrennt gespeichert; vorhandene Daten bleiben im bisherigen Speicher für die zuerst erkannte Spielregel.
- Die Herstellersuche verwendet einen bei Datenänderungen erneuerten Index während der UI-Nutzung. Rezeptangebote zeigen erkannte berufliche Fertigkeitsanforderungen und den Fertigkeitsstand möglicher Empfänger an.

# 0.6.8 – Kalender-Tooltip und Gruppeneinladungen (lokale Testversion)

- Beim Überfahren der Tagesfelder und der Termine in der Tagesliste zeigt der native Tooltip Terminname, Zeitpunkt, Belegung, Rollen und Teilnehmer einschließlich Reserve.
- Die Terminansicht ordnet Teilnehmer übersichtlich nach Tank, Heiler und Schaden. Der Name des Heilers bleibt in der kompakten Übersicht sichtbar.
- Die Schaltfläche „Teilnehmer einladen“ löst native Gruppeneinladungen für bestätigte Online-Mitglieder aus und berücksichtigt die Gruppengröße.

# 0.6.7 – Auftragsmeldungen an der Minimap (lokale Testversion)

- Alle Auftragsstatuswechsel einschließlich Annahme, Ablehnung, Materialversand und -erhalt, Herstellung, Rückversand, Warenerhalt und Stornierung markieren den Minimap-Knopf des jeweils anderen Beteiligten. Die bisherigen Auftrags-Popups entfallen.
- Roter Zähler für Aufträge mit ungelesenen Änderungen, auch nach einem Reload. Der Knopf öffnet die Auftragsübersicht und die dort angezeigten Meldungen werden als gelesen bestätigt. Wiederholte identische Datenpakete erzeugen keine neue Markierung.

# 0.6.6 – Verzauberungen nach Ausrüstungsplatz (lokale Testversion)

- Die Zuordnung zum angeklickten Ausrüstungsplatz ist zwingend, auch wenn die native Eignungsprüfung für andere Rezepte positiv zurückkommt. Kopf-/Beinverzauberungen erscheinen auf beiden passenden Plätzen; Rezepte ohne zugeordneten Platz werden ausgeblendet.

# 0.6.5 – Gildendatenaustausch (lokale Testversion)

- Rezept-, Handwerks-, Kategorie- und Kalenderpakete kodieren Sonderzeichen als ASCII-Escapes, damit Umlaute nicht zwischen zwei Addon-Nachrichten getrennt werden. Der bestehende Decoder und das Paketformat bleiben kompatibel.
- Native Sendefehler überspringen keine Datenpakete mehr. Fehlgeschlagene Übertragungen werden mit zunehmend verzögerten Wiederholungen fortgesetzt.

# 0.6.4 – Instanzsuche (lokale Testversion)

- Volltextsuche über alle verfügbaren Dungeon- und Raidnamen, auf Deutsch und Englisch, unabhängig von der aktuellen Listenseite. Trefferzahl und Seitenanzeige passen sich beim Tippen an.

# 0.6.3 – Termin-Editor (lokale Testversion)

- Nach erneutem nativen Clientabsturz wird der Termin-Editor als kompaktes Formular mit blätterbarer Instanzliste und direkter Datum-/Uhrzeitauswahl angezeigt. Die großen verschachtelten Auswahlfenster werden nicht mehr erzeugt.
- Termin anlegen, bearbeiten und löschen sowie Datum, Uhrzeit und Instanzen auswählen werden über die tatsächlichen Schaltflächen in der Simulation geprüft. Die Editor-Elemente werden wiederverwendet.

# 0.6.2 – Kalenderoberfläche (lokale Testversion)

- Nach erneutem Fehler #132: Tagesfelder verwenden den bisherigen Kalenderaufbau und zeigen Termine als eingebettete Symbole. Keine verschachtelten Icon-Schaltflächen oder unbenutzten Texturen mehr; Instanzsuche erst bei Bedarf.
- Die Tagesauswahl sowie die Termin-, Rollen- und Reservelisten bleiben erhalten. Automatisierter Test prüft leere und belegte Tagesfelder.

# 0.6.1 – Kalender-Stabilität (lokale Testversion)

- Beim Öffnen des Kalenders und der Instanzauswahl werden keine nativen LFG- oder Kartenabfragen mehr ausgeführt. Statische Forever-Instanzliste und lokale Symbole bleiben verfügbar.
- Regressionstest verhindert erneute native Instanzabfragen im Kalender.

# 0.6.0 – Kalender und Gesuche (lokale Testversion)

- Einzelne eigene Materialgesuche und vollständige Skillpläne lassen sich ausdrücklich zurückziehen. Unabhängige Gesuche bleiben erhalten.
- Termin-Editor mit Datumskalender, Uhrzeitauswahl und Instanzliste für die 28 verfügbaren Forever-Dungeons und drei aktuell freigegebenen Raids.
- Kalender zeigt individuelle Instanzsymbole und die Gildenrose für Events.
- Teilnehmergrenzen je Instanz, zwei Dungeon- und fünf Raid-Reserveplätze; Fünfer-Dungeons mit einem Tank, einem Heiler und drei Schaden. Nachrücken nach Anmeldezeitpunkt, gleichzeitige Anmeldungen werden zusammengeführt.
- Raid-/Event-Bildschirmhinweis beim Login für Gildenmitglieder mit Kalender-Leserecht, einmal am Vortag und Veranstaltungstag.

# 0.5.1 – Tatsächlicher Materialbedarf

- „Wer braucht Material?“ zeigt ausschließlich ausdrücklich veröffentlichte Materialgesuche. Erfasste Rezepte erstellen keine Bedarfsannahmen. Ein neues Gesuch hat ein leeres Mengenfeld.
- Skill-Rezepte werden auf die native Schwierigkeit, Fertigkeitsobergrenze und veraltete ungeprüfte Daten überprüft.

# 0.5.0 – Rezeptgegenstände und Gildenangebote (lokale Testversion)

- Rezepte anbieten zeigt ungebundene Rezeptgegenstände aus Taschen und persönlicher Bank, mit Lernstatus bei eindeutiger Zuordnung. Veröffentlichen und Zurückziehen eigener Gildenangebote; Anbieteransicht für Mitglieder.
- Taschen nur beim Öffnen oder manuellen Aktualisieren. Bankstand beim Bankbesuch in kleinen Paketen. Berufsscans und automatische Kategorieabfragen nur bei geöffnetem Salon-Fenster, Gildenaustausch weiter gedrosselt im Hintergrund.
- Klarere Arbeitsbereiche „Wer braucht Material?“ und „Meinen Beruf skillen“, direkter Sprung aus dem Skillplan zum Materialbedarf. Beschriftung der Offline-Tage verbreitert.

# 0.4.0 – Berufsbäume (lokale Testversion)

- Berufe & Material und Gildenrezepte nach Beruf und nativen, aufklappbaren WoW-Berufskategorien strukturiert; Suche öffnet passende Zweige.
- Materialbedarf anhand bekannter Rezeptverwendungen kategorisiert; separate Kategorie für unzugeordnete Gesuche.
- Separaten Dungeon-Reiter entfernt. Dungeon-, Raid- und Eventtermine im gemeinsamen Kalender.

# 0.3.0 – Verzauberungen (lokale Testversion)

- Neuer Reiter mit eigener getragener Ausrüstung, nativen Itemtooltips und aktuellem Verzauberungsstand.
- Passende bekannte Gildenverzauberungen, Verzauberer mit Online-/Datenstatus, benötigte Materialien und Kennzeichnung unbestätigter Platzvorschläge.
- Minimap-Knopf von 40 × 40 auf 28 × 28 verkleinert, separate vorgefilterte BLP-Texturen für Minimap und Fensterkopf.

# 0.2.1 – Lokale Testkorrekturen

- Eigener Rezeptstatus dauerhaft sichtbar, mit Filter für Mitglieder mit Rezeptdaten und getrennten Zustandszählern. Rezeptangebote sind auch ohne erfasste Empfänger auffindbar.
- Mengen- und Notizfelder behalten den Tastaturfokus beim Neuberechnen der Materialliste.
- Eigene Hersteller können einen lokalen, deutlich gekennzeichneten Testauftrag erstellen und beide Auftragsrollen durchspielen. Testaufträge bleiben auf dem eigenen Client; echte Bestellungen gehen an einen anderen Gildencharakter.
- Bestellknopf und Erklärung bei fehlenden Materialdaten beziehungsweise ungültiger Menge.
- Besser lesbares Logo: deckende Rosen-Textur für Fensterkopf und Minimap, korrigierte Alpha-Werte beim vollständigen Wappen.
- CurseForge-Veröffentlichung ausschließlich manuell nach ausdrücklicher Nutzerfreigabe.

# 0.2.0 – Handwerksbörse (Vorabversion)

- Berufe & Material als Gilden-Handwerksbörse mit Herstellersuche, Rezeptvermittlung, Materialgesuchen und Skillplanung neu gestaltet.
- Herstellungsbestellungen mit gewünschter Stückzahl, automatisch berechneten Materialien, Herstellerwahl und durch die Beteiligten bestätigten Auftragsständen von Anfrage bis Erhalt.
- Benachrichtigung im Addonfenster und Auftragsanzeige am Minimap-Knopf; Austausch ausschließlich über unsichtbare Addon-Nachrichten.
- Gegenstandsicons mit nativen WoW-Tooltips für Produkte, Materialien, Rezepte und Aufträge. Mengenbeschriftung mit genügend Platz.
- Ausrüstungsvergleich durch den Auftragsreiter ersetzt. Bestehende Gildenrezept- und Kalenderdaten bleiben kompatibel; die Handwerksbörse benötigt 0.2.0 bei beiden Beteiligten.
- 28 automatisierte Prüfungen bestanden, darunter ein vollständiger Auftragsablauf mit zwei simulierten Charakteren. Spielprüfung der neuen Funktionen steht aus.

# 0.1.0 – Vorabversion

- Eigenes Gildenfenster mit acht Registerkarten, Minimap-Knopf und /salon.
- Originales Gildenlogo und dunkelblaue/goldene Oberfläche; Helligkeitsauswahl.
- Erfassung eigener Berufe, Rezeptsuche und Materialmengen aus Taschen/persönlicher Bank.
- Grundwertvergleich herstellbarer Ausrüstung mit getragenen Gegenständen.
- Unsichtbarer Gildenaustausch mit getrennten Zuständen für bekannt, fehlt, unbekannt und veraltet.
- Kalender für Dungeon-, Raid- und Eventtermine sowie Rollen-Anmeldungen.
- Rangbasierte Lese-/Schreibrechte und feste Projektadmins Magickid Eisenbart / Magickid Waldhain.
- Adminübersicht zur letzten Onlinezeit, Standardfilter länger als 30 Tage.
- Versionshinweise ausschließlich im Addonfenster; Updateweg über CurseForge vorgesehen.

25 automatisierte Prüfungen bestanden. Noch kein Nachweis aus dem Spiel oder einer CurseForge-Installation. Projektfreigabe und erste Veröffentlichung auf CurseForge stehen aus.
