# Salon Addon

Eigenständiges deutschsprachiges Gilden-Addon für **WoW Forever**, Interface 16001, für **Salon der Schwarzen Rose**. Version 1.1.2 wurde als Release zu CurseForge hochgeladen. Version 1.1.3 ist der lokale Teststand mit stündlichem Gildenabgleich. Weitere Ansichten werden bei Bedarf aufgebaut. Der Stand der Spielabnahme steht in [docs/ABNAHME-1.0.md](docs/ABNAHME-1.0.md). Quellcode: https://github.com/Magickid81/SalonAddon

## Bedienung

Das verschiebbare Fenster öffnet sich über den Knopf an der Minimap oder `/salon`. Es hat acht Registerkarten. Sämtliche Statusmeldungen erscheinen im Fenster; es werden keine sichtbaren Chatnachrichten geschrieben. Escape schließt das Fenster.

| Registerkarte | Funktionen |
| --- | --- |
| Start | Gildenlogo, Funktionskacheln und eigener Erfassungsstand |
| Berufe & Material | Hersteller suchen, Rezepte anbieten, Materialgesuche einsehen und melden, Skillplan mit persönlichem Materialbestand, Itemicons und Tooltips |
| Aufträge | Bestellungen annehmen oder ablehnen, Materialversand, Herstellung, Rücksendung und Erhalt bestätigen |
| Gildenrezepte | Wer kennt ein Rezept, wem fehlt es, wer hat keine oder alte Daten? Auch zuletzt empfangene Offline-Stände |
| Verzauberungen | Getragene Ausrüstung mit Itemtooltips, passende Verzauberungen, Verzauberer und Materialien aus erfassten Gildenberufen |
| Kalender | Monatsansicht ab Montag, Kategorien Dungeon/Raid/Event, eigene Termine anlegen/bearbeiten/löschen, Rollen-Anmeldung und Abmeldung |
| Admin | Inaktive Charaktere nach WoW-Gildenliste, Standardfilter länger als 30 Tage, Sortierung nach Offlinezeit; rangbasierte Lese-/Schreibrechte |
| Einstellungen | Drei Hintergrundhelligkeiten, Austausch abschalten, Position zurücksetzen, empfangene Gildendaten lokal löschen |

**Gildenbank gehört nicht zum Addon.** Die Materialübersicht zählt ausschließlich persönliche Taschen und die persönliche Bank dieses Charakters. Für bekannte Bankmengen die Bank mindestens einmal öffnen; Datum und unbekannte Werte werden ausgewiesen.

## Berufskategorien

Berufe & Material und Gildenrezepte zeigen eine aufklappbare Hierarchie aus Beruf, im WoW-Berufsfenster erfassten Kategorien und Rezepten. Veröffentlichte Materialgesuche aus einem Skillplan können unter dessen Rezeptkategorie erscheinen. Manuell veröffentlichte Gesuche erscheinen unter Materialgesuche. Suche öffnet die passenden Zweige automatisch. Die Listen lassen sich mit Mausrad oder den Pfeiltasten durchblättern. Bereits gespeicherte Rezept-IDs werden beim Öffnen des Addons in kleinen Paketen auf native Kategorien abgefragt. Kategorien werden zwischen Charakteren und über Gildendaten wiederverwendet. Falls die Originalkategorie noch nicht verfügbar ist, steht das Rezept unter „Kategorie noch nicht erfasst“. Ein späterer Berufsscan kann die fehlenden Daten ergänzen.

## Rezepte innerhalb der Gilde

1. Alle Mitglieder installieren dieselbe Addon-Version.
2. Mit jedem gewünschten Charakter das Salon-Fenster und die eigenen herstellenden Berufe öffnen und die Daten kurz laden lassen. Auch Twinks müssen selbst angemeldet und erfasst werden.
3. Im Reiter **Gildenrezepte** bei Bedarf **Gildendaten abfragen** wählen. Große Datenmengen werden gedrosselt in mehreren Nachrichten übertragen und erst vollständig übernommen.
4. Nach Rezeptnamen oder Herstellungs-Zauber-ID suchen und einen Eintrag auswählen. Einen Rezeptgegenstand kann man ins Suchfeld ziehen oder seinen Link einfügen und Enter drücken. Gegenstände werden anhand ihres Namens gesucht; bei ähnlichen Namen den passenden Eintrag selbst auswählen.

Ein Rezeptgegenstand und der Herstellungszauber haben unterschiedliche IDs. Es wird keine vollständige Gegenstand-zu-Rezept-Datenbank mitgeliefert. Nicht erfasste Rezepte können deshalb nicht durch eine beliebige Rezeptrolle automatisch eindeutig erkannt werden.

**Kennt das Rezept** beruht auf ausdrücklich gelesenen Kenntnissen des betreffenden Charakters. **Fehlt – möglicher Bedarf** beruht auf ausdrücklich gelesenen unbekannten Rezepten. Das bedeutet noch nicht, dass der Charakter alle Lernvoraussetzungen erfüllt: Ruf, Spezialisierung, Stufe und andere Einschränkungen müssen zusätzlich geprüft werden. Fehlende Daten werden niemals als „kennt es nicht“ ausgelegt. Berufsscans älter als sieben Tage sind veraltet. Ein Berufswechsel oder veränderte Fertigkeitsstufen verlangen einen neuen Scan.

## Handwerksbörse und Aufträge

- **Herstellen lassen:** Produktname oder Gegenstandslink suchen, Hersteller auswählen, gewünschte Stückzahl eingeben. Die Materialliste errechnet sich aus der vom Hersteller erfassten Rezeptur und der minimalen Ausgabemenge pro Herstellung. Bei variabler Ausgabe wird die mögliche Spannweite angezeigt. Wenn Materialdaten oder Ausgabe unbekannt sind, ist eine Bestellung gesperrt.
- **Rezepte anbieten:** Ausschließlich ungebundene Rezeptgegenstände aus den erfassten Taschen und der persönlichen Bank. Gegenstand auswählen, mögliche Empfänger prüfen und eine Menge in der Gilde anbieten. Unter „Angebote der Gilde“ sind veröffentlichte Gegenstände, Mengen und Anbieter sichtbar; eigene Angebote lassen sich zurückziehen. Bei mehrdeutiger Zuordnung wird kein Lernstatus behauptet.
- **Wer braucht Material?:** Gegenstandsname, Item-ID oder Gegenstandslink suchen. Es erscheinen ausschließlich ausdrücklich gemeldete Gesuche mit Menge. Bekannte Rezepte erzeugen keinen Materialbedarf. Eigenes Gesuch auswählen und „Eigenes Gesuch zurückziehen“ drücken. Bei zugehörigem Skillplan können dessen Gesuche auch gemeinsam zurückgezogen werden; andere Quellen für dasselbe Material bleiben beim Zurückziehen eines Skillplans erhalten.
- **Meinen Beruf skillen:** eigenes, beim Berufsscan auf Fertigkeitspunkte geprüftes Skill-Rezept und Anzahl der geplanten Herstellungen auswählen. Die tatsächlichen Fehlmengen lassen sich als Gesuche übernehmen. Ein Material in der Liste anklicken, um direkt den Gildenbedarf dafür zu öffnen. Bei unklarer Bankmenge zuerst Bank öffnen oder ein manuelles Gesuch erstellen. Gesuche nach Erhalt überprüfen oder über „Skillplan zurückziehen“ entfernen.
- **Aufträge:** Auftraggeber bestellt, der Hersteller nimmt an. Auftraggeber verschickt Material und bestätigt den Versand. Hersteller bestätigt Erhalt, Herstellung und Rücksendung. Auftraggeber bestätigt abschließend den Erhalt. Die tatsächliche WoW-Post bzw. der Handel wird vom Spieler durchgeführt. Das Addon zeigt Empfänger, benötigte Mengen und Auftragsstatus und löst keine automatischen Post- oder Herstellungsvorgänge aus.
- **Selbst herstellen:** Eigenen Charakter als Hersteller auswählen, um die benötigte Materialmenge zu sehen. Für eine Bestellung einen anderen Hersteller auswählen. In Gildenrezepte steht der eigene Charakter immer oberhalb der gefilterten Mitgliederliste. Der Filter „Mit Rezeptdaten“ ist vorausgewählt und „Alle Mitglieder“ zeigt auch Charaktere ohne erfasste Rezepte.

Taschen werden beim Öffnen des Salon-Fensters oder mit „Bestand prüfen“ eingelesen. Die persönliche Bank wird beim Bankbesuch in kleinen Paketen erfasst. Angezeigt wird der letzte vollständige Bankstand mit Zeitangabe. Berufsscans und native Kategorieabfragen sind auf ein geöffnetes Salon-Fenster beschränkt und werden in kurzen Paketen ausgeführt. Der gedrosselte Gildenaustausch läuft auch bei geschlossenem Salon-Fenster, solange WoW läuft. Etwa stündlich wird ein vollständiger Abgleich der vorhandenen Gildendaten angefordert; eine eingehende vollständige Abfrage verschiebt den nächsten eigenen Abgleich. Er überträgt ausdrücklich veröffentlichte Rezeptangebote und deren Rücknahme; Empfänger speichern sie lokal. Falls beim Angebot niemand online ist, erfolgt die erste Übertragung bei gemeinsamer Onlinezeit.

Neue Bestellungen und alle übermittelten Auftragsstatuswechsel werden durch eine rote Markierung mit der Anzahl ungelesener Aufträge am Minimap-Knopf angezeigt. Ein Klick öffnet den Reiter Aufträge und bestätigt die dort angezeigten Meldungen als gelesen. Die Markierung bleibt bis dahin auch nach einem Reload erhalten. Die Übertragung erfolgt über getrennte, unsichtbare Addon-Kanäle. Unter Einstellungen zeigt der Gildenabgleich einzelne Mitglieder, eingegangene Berufsprofile und Kataloge, Versionen und laufende Paketübertragungen an. Unterbrochene Übertragungen werden von aktuellen Clients mit begrenzten, gezielten Wiederholungsanfragen repariert. Alte Versionen können weiterhin Gildenrezepte und Kalender austauschen; die Handwerksbörse setzt bei Auftraggeber und Hersteller mindestens 0.2.0 voraus. Offline-Aufträge werden gespeichert und bei gegenseitiger Onlinezeit übertragen. Ohne zeitweise gemeinsame Onlinezeit gibt es keine garantierte Zustellung. Ein Auftrag erscheint erst mit Annahme als bestätigt.

## Verzauberungen

Öffne den Reiter **Verzauberungen**, wähle einen getragenen Gegenstand und anschließend ein Rezept. Rechts stehen die verfügbaren Verzauberer, ihr Online-/Datenstatus und die benötigten Materialien. Der WoW-Tooltip zeigt die aktuelle Verzauberung. Die Rezeptliste enthält ausschließlich Verzauberungen, deren Ziel zum ausgewählten Ausrüstungsplatz passt. Das Spiel kann nicht alle fremden Rezepte lokal prüfen. In solchen Fällen sind Treffer anhand des Ausrüstungsplatzes ausdrücklich als Platzvorschläge markiert; die Eignung wird beim Verzaubern im Handelsfenster geprüft. Hierfür müssen Mitglieder ihre Verzauberkunst bereits erfasst und die Gildendaten abgeglichen haben. Persönliche Ausrüstung bleibt lokal.

## Kalender und Berechtigungen

Ein Termin liegt maximal 90 Tage in der Zukunft. Pro Charakter sind zwölf Termine vorgesehen. Termine bleiben bis 24 Stunden nach Beginn sichtbar. Im Kalender den gewünschten Tag wählen und „Neu“ anklicken. Datum und Uhrzeit können direkt eingegeben oder in Tages- und 15-Minuten-Schritten angepasst werden. Der Termin-Editor zeigt eine blätterbare Liste der verfügbaren Forever-Dungeons und -Raids mit Volltextsuche nach deutschen und englischen Namen. Eigene Events sind Freitexttermine. Kalenderzellen zeigen bis zu drei Terminsymbole einschließlich der Gildenrose für Events. Beim Überfahren erscheinen Termine mit Gruppengröße, Rollen, Namen und Reserve. Die Terminliste rechts bietet denselben Tooltip und eine klar nach Rollen gegliederte Teilnehmerliste. „Teilnehmer einladen“ löst native Gruppeneinladungen für bestätigte Online-Mitglieder aus, die noch nicht zur Gruppe gehören. WoW kann bei größeren Gruppen eine Umwandlungsbestätigung anzeigen. Die Instanzliste verwendet den mitgelieferten Stand mit lokalen Symbolen ohne native LFG- oder Kartenabfrage, nachdem der Forever-Client beim ersten Kalenderwechsel abstürzte. Eingabe und Anzeige verwenden die **lokale Zeit des jeweiligen PCs**; übertragen wird derselbe absolute Zeitpunkt.

Für Dungeons gelten die Instanzgröße plus zwei Reserveplätze, für Raids die Instanzgröße plus fünf Reserveplätze. Fünfer-Dungeons haben einen Tank-, einen Heiler- und drei Schadensplätze. Bei freien regulären Plätzen rückt passende Reserve nach. Anmeldungen werden nach erfasstem Anmeldezeitpunkt sortiert. Bei gleichzeitig eintreffenden Anmeldungen entscheidet der zusammengeführte Stand; überzählige Anmeldungen erhalten keine Zusage. Bestehende Anmeldungen bleiben beim Bearbeiten eines Termins gespeichert. Die neuen Kalenderdaten nutzen einen zusätzlichen kompakten, unsichtbaren Austausch, während ältere Addons weiterhin den bisherigen Kalenderstand empfangen können.

Alle Gildenmitglieder mit Kalender-Leserecht sehen beim Login einen Bildschirmhinweis auf Raid- und Eventtermine, einmal am Vortag und einmal am Veranstaltungstag. Hinweise werden pro Charakter und Termin gespeichert.

Die Gildenleitung und die beiden fest eingetragenen Projektadministratoren **Magickid Eisenbart** und **Magickid Waldhain** haben unabhängig vom Rang Zugriff auf alle Addonbereiche und die Rechtevergabe. Beide vom Nutzer genannten Charaktere gehören zu Normal PvE. Die Admin-Ausnahme gilt nur bei dieser erkannten Spielregel. Lokale Daten anderer Spielregeln werden getrennt gespeichert; der bestehende Gildenschlüssel der übertragenen Nachrichten bleibt kompatibel. Forever-Vor- und Nachnamen werden als vollständiger Charaktername behandelt; der Nachname ist kein Realm. Es wird keine Admin-Ausnahme für bloß „Magickid“ oder den ersten Installierenden erzeugt.

Für Gildenrezepte und Kalender gibt es jeweils Lese- und Schreibschwellen, dazu eine Leseschwelle für den Adminbereich. Der gewählte Rang und alle höheren Ränge erhalten das Recht. Schreibrechte setzen Leserechte voraus. Standard: alle Mitglieder dürfen Rezepte und Kalender lesen/schreiben; der Adminbereich ist zunächst der Gildenleitung und den festen Projektadmins vorbehalten. Die eigentlichen WoW-Gildenränge und -Berechtigungen werden nicht geändert.

Rechte werden nur von aktuell als Gildenleitung erkannten Charakteren oder den fest eingetragenen Projektadmins angenommen. Andere Clients kontrollieren Schreibberechtigungen beim Empfang ebenfalls. Die festen Projektadmins lassen sich durch Rangregeln nicht aussperren. Nach einer ersten Synchronisierung bleibt die Rangkonfiguration lokal gespeichert. Eine frische Installation muss die Konfiguration zunächst von einem berechtigten online befindlichen Administrator empfangen. Bis dahin gelten die dokumentierten Voreinstellungen.

Die Rangregeln steuern die normale Oberfläche und akzeptierte Änderungen. Sie bieten **keine vertrauliche Datenabschottung** gegenüber veränderten Addons: Gilden-Addon-Nachrichten werden an den Gildenkanal verteilt. Der Adminbereich verwendet direkt die WoW-Gildenliste. Die Offlinezeit betrifft Charaktere, nicht sicher die Aktivität eines Menschen auf anderen Twinks. Fehlende Zeiten bleiben unbekannt; Monate werden mit 30,5 Tagen angenähert. Es werden keine Mitglieder automatisch entfernt.

## Installation und Updates

Vorgesehener Benutzerweg: **CurseForge**, dort ausdrücklich die Installation **WoW Forever** auswählen. Nach Freigabe des Projekts installieren Mitglieder Salon Addon einmal und aktualisieren es anschließend dort wie ihre anderen Addons. Kein eigenes Windows-Programm, kein Salon-Updater und keine geplante Hintergrundaufgabe sind erforderlich oder enthalten. Automatische Aktualisierung hängt von den CurseForge-Einstellungen ab und setzt eine laufende CurseForge-App voraus. Das Addon selbst lädt keine Programmdateien herunter.

Das [CurseForge-Projekt](https://www.curseforge.com/wow/addons/salonaddon) hat die ID **1911120**. Der erste Alpha-Upload war erfolgreich (Datei-ID **10667928**, [Workflow](https://github.com/Magickid81/SalonAddon/actions/runs/52213822262)). Die Projektleitung hat die Freigabe am 28.12.2026 bestätigt. Die Installation über die App ist noch zu prüfen. Das Uploadverfahren und die Paketinformationen sind in `distribution/CURSEFORGE.md` dokumentiert. GitHub Actions prüft weiterhin den Paketbau. Ein Upload zu CurseForge erfolgt ausschließlich nach ausdrücklicher Freigabe des Nutzers über den manuellen Upload-Workflow. Fehler können über [GitHub Issues](https://github.com/Magickid81/SalonAddon/issues) gemeldet werden.

Für einen gezielten manuellen Vorabtest die ZIP-Datei aus `artifacts/` in `Interface/AddOns` entpacken. Es muss genau `Interface/AddOns/SalonAddon/SalonAddon.toc` entstehen. Nach Installation oder Update WoW neu starten. Vorhandene SavedVariables bleiben außerhalb des Addonordners erhalten. Installation und Testbetrieb im Spiel sind nicht durch die automatisierten Prüfungen nachgewiesen.

## Daten und Grenzen

Der unsichtbare Gildenaustausch enthält Charaktername, Beruf mit Fertigkeit und Scanzeit, erfasste Rezeptkenntnisse und Produkt-ID, Materialrezepturen, ausdrücklich veröffentlichte Materialgesuche und Rezeptangebote, Herstellungsaufträge und eigene Auftragsbestätigungen, Berufskategorien, Kalendertermine, Rollen-Anmeldungen, Addon-Version sowie autorisierte Rangkonfiguration. Persönliche Taschen-/Bankbestände, Gold, Chattexte, Ausrüstung und Zugangsdaten bleiben lokal. Nur eigene Daten werden erneut gesendet; Offline-Stände werden lokal gespeichert. Mitglieder brauchen zeitweise überlappende Onlinezeiten. Ein Wechsel der Gilde trennt den aktiven Datenbestand und verwirft laufende Übertragungen.

Materialalternativen mit mehreren möglichen Gegenständen werden noch nicht ausgewertet. Fehlende Materialdaten werden angezeigt. Der Hersteller prüft die Materialliste vor der Annahme gegen seinen eigenen aktuellen Rezeptstand. Beim ausgewählten Rezeptgegenstand liest das Addon die erkennbare berufliche Fertigkeitsanforderung aus dem Gegenstandstooltip und zeigt je möglichen Empfänger an, ob seine erfasste Fertigkeit ausreicht. Weitere Lern- und Herstellvoraussetzungen sowie die tatsächliche Postzustellung werden im Spiel geprüft.

## Entwicklung und Nachweise

```text
npm ci
npm test
npm run build
```

67 automatisierte Lua-/Oberflächen-/Protokollprüfungen in Fengari bestehen. Sie prüfen insbesondere den stündlichen Hintergrundabgleich, die Seitennavigation und das Dashboard auf Größenanpassung und Wiederverwendung der UI-Elemente, die Kalenderklassen und Rollen, den vollständigen Bestellablauf mit zwei getrennten simulierten Spielern, die Materialansicht für eigene Rezepte, den eigenen Rezeptstatus, mehrstellige Eingaben mit erhaltenem Fokus, Materialmengen, Itemtooltips, deutsche Verzauberungstexte, Skillbedarf, Rangkontrollen, fehlerhafte und unterbrochene Übertragungen, faire Verteilung von Handwerksdaten, Gildenwechsel und die Abwesenheit sichtbarer Chat-/Gildenbank-Aufrufe. Die Prüfung umfasst eine nachgebildete Umgebung. Das ZIP wird beim Bau nochmals auf Struktur, Dateien und Texturformat geprüft.

`scripts/Convert-Logo.ps1` konvertiert das vom Nutzer bereitgestellte Original in die WoW-Textur und ein quadratisches CurseForge-Icon. Das Motiv wird nicht neu gestaltet. Anschließend erzeugt `python scripts/build_minimap_icon.py` separate BLP-Texturen für Fensterkopf und den 28 × 28 großen Minimap-Knopf. Es ist nur ein Entwicklungswerkzeug, kein Programm für Mitglieder.

Die Spielabnahme der neuen Handwerksbörse umfasst echte Forever-Berufs-/Reagenzdaten, Bankaktualisierung, Itemtooltips, Lesbarkeit, vollständige Aufträge mit mehreren realen Clients und die CurseForge-Installation und Aktualisierung. Der Nutzer meldete nach der ersten Alpha unter anderem abgeschnittene Beschriftungen und fehlende Itemicons; diese Version enthält die entsprechenden Änderungen für seinen nächsten Test.

## Referenzen

- [Forever-Instanzübersicht mit Gruppengrößen (Client-Build 71619)](https://wowforevertalents.com/dungeons/)
- [WoW Forever dungeons and raids, aktuell zugängliche Instanzen](https://azerothguide.com/raids/)

- [Forever-Berufsschnittstelle](https://warcraft.wiki.gg/wiki/API_C_TradeSkillUI.GetBaseProfessionInfo)
- [Rezeptdaten und Materialien](https://warcraft.wiki.gg/wiki/API_C_TradeSkillUI.GetRecipeSchematic)
- [Addon-Nachrichten und Registrierung](https://warcraft.wiki.gg/wiki/API_C_ChatInfo.RegisterAddonMessagePrefix)
- [Forever-Nachnamen und bekannte Verwechslungsgefahr](https://github.com/ATTWoWAddon/AllTheThings/issues/2630)
- [WoW-Gildenränge](https://warcraft.wiki.gg/wiki/API_GetGuildRosterInfo)
- [Letzte Onlinezeit](https://warcraft.wiki.gg/wiki/API_GetGuildRosterLastOnline)
- [CurseForge mit Forever](https://blog.curseforge.com/wow-forever-migrate-addons-beta-to-live/)
- [CurseForge-Updateeinstellungen](https://support.curseforge.com/support/solutions/articles/9000193488-getting-started/1000)
- [CurseForge-Projektanlage und Moderation](https://support.curseforge.com/support/solutions/articles/9000197241)
