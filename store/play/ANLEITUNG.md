# Zechkumpel in die Google Play Console bringen

Alles zum Ausfüllen, Schritt für Schritt. Diese Seite kann auch ein Helfer im Browser abarbeiten.
An der App wird nichts geändert: Alle Funktionen und Zugriffe bleiben. Die Zustimmung zu Googles Verträgen und Erklärungen gibt der Besitzer des Kontos selbst.

| | |
|---|---|
| App-Name | Zechkumpel |
| Paketname | `de.zechkumpel.app` |
| Version | 1.2.1 (Versionscode 4) |
| Datei | [Zechkumpel-1.2.1-play.aab](https://raw.githubusercontent.com/mbverlagberlin-afk/eigener-app-store-auf-webseite/app-dateien/Zechkumpel-1.2.1-play.aab) |
| Sprache | Deutsch – de-DE |
| Art | App, kostenlos |
| Kategorie | Essen & Trinken |
| E-Mail | kontakt@oneberlinmedia.de |
| Website | https://oneberlinmedia.de/app-store/ |
| Datenschutzerklärung | https://oneberlinmedia.de/app-store/zechkumpel-datenschutz/ |

## Store-Eintrag

**Kurze Beschreibung**

```
Anschreiben wie auf dem Bierdeckel: Striche, Summe, Trinkgeld und Aufteilung.
```

**Vollständige Beschreibung**

```
Zechkumpel ist der Bierdeckel auf deinem Handy. Jede Bestellung ist ein Tipp und ein Strich. Die Summe siehst du sofort, und am Ende gibt es keine Überraschung beim Bezahlen.

SO GEHT ES
• Stammkneipe, Getränke und Preise einmal eintragen
• Bei jeder Bestellung antippen, der Strich steht auf dem Deckel
• „Zahlen, bitte“ zeigt die ganze Rechnung

RECHNUNG OHNE KOPFRECHNEN
• Trinkgeld aufrunden oder selbst eingeben
• Betrag durch mehrere Personen teilen
• Alte Deckel später noch einmal ansehen

DREI WIDGETS FÜR DEN STARTBILDSCHIRM
• Noch eins: ein Knopf für dein Lieblingsgetränk
• Bierdeckel: Striche und Summe im Blick
• Getränkekarte: mehrere Getränke direkt anschreiben

DEINE KNEIPEN
• Beliebig viele Kneipen mit eigenen Preisen
• Auf Wunsch schlägt die App am Standort den passenden Deckel auf
• Auf Wunsch sucht sie Lokale in deiner Nähe

OHNE HAKEN
• Kostenlos und ohne Konto
• Kneipen, Getränke und Rechnungen bleiben auf deinem Handy
• Der Standort ist freiwillig und wird nur für die Suche in der Nähe übertragen

Natürlich lassen sich auch Kaffee, Cola und Currywurst anschreiben. Zechkumpel hilft dir beim Überblick über die Rechnung und ist für Erwachsene gedacht. Bitte trink verantwortungsvoll und fahr nicht, wenn du Alkohol getrunken hast.
```

**Bilder** (in diesem Ordner)

- App-Symbol: [symbol.png](https://raw.githubusercontent.com/mbverlagberlin-afk/zechkumpel/main/store/play/symbol.png)
- Vorstellungsgrafik: [titelbild.png](https://raw.githubusercontent.com/mbverlagberlin-afk/zechkumpel/main/store/play/titelbild.png)
- Screenshots in dieser Reihenfolge: [1-deckel](https://raw.githubusercontent.com/mbverlagberlin-afk/zechkumpel/main/store/play/1-deckel.png), [2-rechnung](https://raw.githubusercontent.com/mbverlagberlin-afk/zechkumpel/main/store/play/2-rechnung.png), [3-widgets](https://raw.githubusercontent.com/mbverlagberlin-afk/zechkumpel/main/store/play/3-widgets.png), [4-nacht](https://raw.githubusercontent.com/mbverlagberlin-afk/zechkumpel/main/store/play/4-nacht.png)

## App-Inhalte

| Frage | Antwort |
|---|---|
| Werbung | Ja (eigenes Banner auf der Startseite, ohne Werbenetzwerk) |
| App-Zugriff | Alle Funktionen sind ohne besonderen Zugang nutzbar |
| Zielgruppe | Nur „18 Jahre und älter“ (es geht um Kneipe und Bier) |
| Werbe-ID | Nein |
| Nachrichten-App, Behörden-App | Nein |
| Finanzfunktionen | Keine. Die App rechnet nur zusammen, bezahlt wird nichts. |
| Gesundheit | Keine Gesundheitsfunktionen |

**Altersfreigabe:** Kategorie „Alle anderen App-Typen“. **Alkohol: Ja** (Bezug auf Alkohol). Alles andere Nein. Standort an andere Nutzer: Nein.

**Datensicherheit:**

- Daten erhoben oder weitergegeben: **Ja**
- Verschlüsselt übertragen: **Ja**
- Konto: Die App bietet keine Konten an
- Löschung anfordern: Nein, bei uns liegen keine Daten
- Datentyp: nur **Genauer Standort**, erhoben und weitergegeben (Kneipensuche über den Kartendienst Overpass), nicht nur kurzzeitig, freiwillig, Zweck App-Funktionen

## Test und Veröffentlichung

1. „Testen“ → „Geschlossener Test“ → Länder Deutschland, Österreich, Schweiz.
2. Tester: E-Mail-Liste „AppVorkoster Zechkumpel“ mit der CSV aus AppVorkoster (WordPress). Rückmeldungen an kontakt@oneberlinmedia.de.
3. Release erstellen, bei der App-Signatur Googles Vorschlag annehmen und die AAB hochladen.
4. Versionshinweise eintragen und zur Überprüfung senden:

```
<de-DE>
Erste Fassung im Play Store. Danke fürs Ausprobieren!
</de-DE>
```

Bei einem privaten Entwicklerkonto, das nach dem 13. November 2023 erstellt wurde, verlangt Google 12 Tester über 14 Tage. Danach lässt sich der Zugriff auf die Produktion beantragen.

## Gut zu wissen

- **Updates:** Die App sucht selbst nach neuen Fassungen. In der Play-Fassung lädt und installiert Google, in der Fassung von der Webseite macht es die App selbst.
- Nur die AAB hochladen, nie die APK von der Webseite.
- Wer die App schon von der Webseite hat, muss sie vor der Play-Fassung entfernen, weil Google anders signiert. Daten in der App gehen dabei verloren, wenn es keine eigene Sicherung gibt.
