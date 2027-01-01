# MediFlow-Glossar

Bei einem Auftrag wie „Wartende nach dem Aufruf aktualisieren“ entscheidet die Kennung, wo die Suche beginnt. Ein anonymes Ticket wie A13, ein Besuch mit einem Code wie W-ABC123 und eine Anfrage nach einem freien Termin haben jeweils einen eigenen Zustand.

## Am Empfang

| Begriff | Bedeutung und Beispiel | Einstieg im Code |
| --- | --- | --- |
| Standort | Mitte (`center`) oder Nord (`north`). Eine lokale Profil-ID ist nur innerhalb der jeweiligen Standortdatenbank eindeutig. | [Sitzung](../../app/lib/data/auth/session.dart) |
| Profil | Synthetischer Personeneintrag. Zwei gleiche Anzeigenamen können verschiedene IDs haben. Die Suche nach `#7` wählt gezielt ID 7. | [Verzeichnis](../../app/lib/features/patients/screen.dart) |
| Ticket | Anonymer Eintrag im Wartezimmer. Beim Abgleich zählen Code, Bearbeitungsstand und Version. `pending` kennzeichnet eine ausstehende Änderung. | [TicketStore](../../app/lib/data/sync/ticket_store.dart) |
| Besuch | Check-in mit Wartebereich und optionalem Termin. Die Phasen `waiting`, `called` und `treating` gelten als aktiv. | [VisitStage](../../app/lib/data/visits/visits.dart) |
| Termin-Warteliste | Lokaler Wunsch nach einem passenden Zeitfenster. Wird ein Termin frei, kommt die älteste passende Anfrage zuerst zum Zug. | [AppointmentWaitlistState](../../app/lib/data/appointments/reservation_store.dart) |
| Schichtübergabe | Lokal gespeicherte Momentaufnahme für die nächste Schicht am selben Standort und Gerät. Die Bestätigung lässt sich einmal ergänzen. | [Übergabe](../../app/lib/data/visits/handover.dart) |

## Was bedeutet „Status“ bei einem Termin?

Die [Terminverwaltung](../../app/lib/data/appointments/reservation_store.dart) unterscheidet drei Fragen.

- **Ist der Termin gebucht?** `BookingStatus` zählt `local` und `confirmed` als fest eingeplant. `pending` wartet auf die Serverantwort, `cancelling` auf die Absagebestätigung. Bei `conflict` ist die Zeit belegt, bei `expired` verstrichen.
- **Wie weit ist der Ablauf vor Ort?** `AppointmentProgress` beschreibt `scheduled`, `arrived`, `inProgress` und `completed`. Ein Aufruf (`VisitStage.called`) entspricht beim verknüpften Termin noch `arrived`. Erst `treating` entspricht `inProgress`.
- **Wurde das Angebot angenommen?** Bei `offered` blockiert ein Angebot den Platz. Eine rechtzeitige Annahme setzt die Wartelistenanfrage auf `accepted` und den Termin auf `local`. Die Frist endet nach 24 Stunden oder zum früheren Terminbeginn. [Grenzfälle W-02](../../app/test/appointments/waitlist_deadline_test.dart)

## Zeit und Abgleich

| Begriff | Regel |
| --- | --- |
| [Praxiszeit](booking-time.md) | Kalender und Serien folgen Europe/Berlin. Ein wöchentlicher Termin um 09:00 bleibt auch nach einer Zeitumstellung um 09:00. |
| Ressource | Lokal können verschiedene Teammitglieder parallel arbeiten. Ein nicht zugeordneter Termin sperrt alle. Der Server reserviert pro Standort und halber Stunde nur einmal. |
| [Anfrage-ID](../../app/lib/data/appointments/reservation_reply.dart) | Identifiziert die Reservierung über Übertragungsversuche hinweg. Die lokale Zeilen-ID kann beim Wechsel auf eine Ersatzzeit gleich bleiben, die Anfrage-ID wechselt. |
| [Replay](../../app/lib/data/appointments/reservation_sync.dart) | Nach verlorener Antwort wird dieselbe Anfrage erneut gesendet. Eine verspätete Antwort für die ursprüngliche Zeit darf die Ersatzzeit nie bestätigen. |
| [Version und Revision](../../app/lib/data/visits/visits.dart) | Bei Besuchen prüft `version` den Stand der lokalen Bedienaktion und `revision` den Stand auf dem Server. Diese Unterscheidung gilt für den Besuchsabgleich. |

## Zwei Arten von KI

Der **Praxisassistent** ist eine Funktion der App. Er sucht in freigegebenen Abschnitten des [synthetischen Handbuchs](../../backend/knowledge/handbook.json). Ein Quellenbeleg zeigt, woher der Wortlaut stammt. Ob die Passage die Frage beantwortet, bleibt fachlich zu prüfen.

Ein **Entwicklungsagent** unterstützt bei Änderungen am Repository. Seine Arbeitsgrundlage bilden [AGENTS.md](../../AGENTS.md), der konkrete [Arbeitsauftrag](../development/ai-workflow.md) und die [Prüffälle](../testing/testing.md).
