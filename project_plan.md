# onedevr — Plan für ein R-Paket (OneDev REST API Client)

**Stand:** 2026-12-22 (Paketversion 0.11.0)  
**Status:** Phasen 0–4 abgeschlossen, Paket auf GitHub veröffentlicht.
Dieses Dokument ist die **Spezifikation** (Ziel, Konventionen, bekannte
API-Quirks). **Maßgeblich für den Ist-Stand sind** `R/*.R`, `NAMESPACE`,
`DESCRIPTION`, `NEWS.md` und `ROADMAP.md`; Test- und CI-Beispiele in
§13–§14 sind Entwurfsvorlagen und können abweichen.  
**Ziel:** Eigenständiges R-Paket `onedevr` (Display-Name: **onedevR**),
analog zu [gitlabr](https://thinkr-open.github.io/gitlabr/), das die
OneDev-REST-API kapselt.

------------------------------------------------------------------------

## Inhaltsverzeichnis

1.  [Executive Summary](#id_1-executive-summary)
2.  [Motivation & Referenzmodell
    (gitlabr)](#id_2-motivation--referenzmodell-gitlabr)
3.  [Funktionsumfang MVP](#id_3-funktionsumfang-mvp)
4.  [Abhängigkeiten & öffentliche
    API](#id_4-abh%C3%A4ngigkeiten--%C3%B6ffentliche-api)
5.  [Architektur](#id_5-architektur)
6.  [API-Design](#id_6-api-design)
7.  [Referenz-Implementierung
    (Code-Snippets)](#id_7-referenz-implementierung)
8.  [Umgebungsvariablen &
    Konfiguration](#id_8-umgebungsvariablen--konfiguration)
9.  [UI-Nummern vs. interne
    API-IDs](#id_9-ui-nummern-vs-interne-api-ids)
10. [Bekannte API-Quirks](#id_10-bekannte-api-quirks)
11. [Phasen, Meilensteine &
    Akzeptanzkriterien](#id_11-phasen-meilensteine--akzeptanzkriterien)
12. [Consumer-Integration](#id_12-consumer-integration)
13. [Paket-Skeleton](#id_13-paket-skeleton)
14. [Test-Strategie](#id_14-test-strategie)
15. [Zukünftige API-Abdeckung](#id_15-zuk%C3%BCnftige-api-abdeckung)
16. [Referenzen & Links](#id_16-referenzen--links)
17. [Risiken & offene Fragen](#id_17-risiken--offene-fragen)
18. [Umsetzungs-Checkliste](#id_18-umsetzungs-checkliste)

------------------------------------------------------------------------

## 1. Executive Summary

**Ziel (präzisiert 2026-11-12):** Öffentliches Allzweck-Paket für die
OneDev-REST-API. Maßstab ist nachgewiesene Funktion: Der Kern (Issues,
Kommentare, Iterationen, Boards, PRs, Projekte, Verbindung) ist im
täglichen Einsatz gegen eine echte Instanz; Batch, Parallel, Streaming,
Cache, Webhooks und SSH-Keys sind als **experimentell** markiert, bis
sie live verifiziert sind. Der CLI-Wrapper `onedevr.cmd` bleibt
außerhalb des Pakets im Consumer-Projekt.

**Ziel (ergänzt 2026-12-10): tod-Parität.** onedevr bildet den vollen
Funktionsumfang von `tod` (offizielle OneDev-CLI,
github.com/theonedev/tod) ab: Jeder `tod`-Befehl, der mit dem
OneDev-Server spricht, hat eine `od_*`-Funktion oder eine dokumentierte
Kombination mit denselben Optionen. Stand, Lücken und Reihenfolge stehen
in `TOD-PARITY.md`; die Datei ist das Backlog für die KI-Agenten und
wird mit jeder Änderung nachgeführt. Dazu gehören auch die lokalen
Git-Befehle (`checkout`, `current-reference`, `build run --local`), als
letzte Phase. `tod stack` ist ausgenommen (Entscheidung 2026-12-10).

| Aspekt | Entscheidung |
|----|----|
| **Paketname** | `onedevr` (lowercase, R-Konvention) |
| **Display-Name** | onedevR |
| **Funktionspräfix** | `od_*` |
| **HTTP-Stack** | `httr2` + `jsonlite` |
| **Auth** | Bearer Token (Default) und Basic Auth (`username` + `password`/`token`) |
| **Lizenz** | MIT (entschieden) |
| **Umfang (Ist)** | Issues, Projekte, Iterations, Builds/Jobs, Pull Requests, Repository/Commits, Packages, Users/Groups, Artefakte, Streaming, Cache, Batch/Parallel |
| **Nicht im Paket** | App-spezifische Web-URL-Builder, Shiny-UI, domänenspezifische Issue-Titel |

### Leitprinzip: das Linux-Prinzip

Entwicklung und Design von onedevr folgen dem „Linux-Prinzip“:

> **Kleine, fokussierte, zusammenarbeitende Funktionen + offene,
> kollaborative und iterative Entwicklung.**

Es ist eine Haltung, keine starre Methode: Einfachheit, Modularität,
Transparenz und die Überzeugung, dass viele kompetente Köpfe gemeinsam
bessere Software bauen als ein kleines, abgeschottetes Team. Das Prinzip
hat zwei Teile, beide verbindlich.

#### A. Design (Unix-Philosophie)

| Unix-Regel | Regel für onedevr | Durchgesetzt durch |
|----|----|----|
| Ein Programm macht *eine* Sache gut | Eine `od_*`-Funktion bildet **eine** OneDev-Operation ab (oder eine klar benannte Auflösung/Hilfe). Abläufe aus mehreren Schritten gehören dem Aufrufer und werden aus kleinen Funktionen zusammengesetzt. Der Zweck einer neuen Funktion lässt sich in einem Satz ohne „und“ sagen. | Review (Definition of Done); Bereiche, die dagegen verstoßen, sind „experimentell“ |
| Programme sollen zusammenarbeiten (Pipes, Filter) | Das Objekt, auf dem gearbeitet wird (UI-Nummer, Name, Id), ist das **erste** Argument; `conn` und Optionen stehen hinten. So funktioniert `145 \|> od_get_issue()`. Kein versteckter Zustand außer der expliziten Verbindung und dem optionalen Cache. | Test „compose“ in `test-principles.R` |
| Text ist die universelle Schnittstelle | Ergebnisse sind Tibbles oder einfache Listen in JSON-Form, keine eigenen Klassen. Ausnahmen sind die Verbindung (`od_connection`) und Fehlerbedingungen (`od_http_error`). `as_tibble = FALSE` liefert das rohe, geparste JSON; [`od_request()`](https://alexseymer.github.io/onedevR/reference/od_request.md) ist der Ausweg für alles andere. | Test „plain data interface“ |
| Small is beautiful | Festes Abhängigkeitsbudget: `curl`, `digest`, `httr2`, `jsonlite`, `rlang`, `tibble`, `vctrs`. Funktionen bleiben kurz. Neues außerhalb des Kerns ist experimentell oder gehört in ein eigenes Paket. | Test „dependency budget“ |
| Prototyp so früh wie möglich | Zuerst die einfachste Lösung, die gegen eine echte Instanz funktioniert; ungeprüftes ist als „experimentell“ gekennzeichnet, bis ein Live-Test es belegt. | Definition of Done („Verifikation“) |
| Portabilität vor Effizienz | Reines R plus `httr2`: kein kompilierter Code, keine Systemabhängigkeiten; läuft auf Linux, macOS und Windows. | CI-Matrix (4 Plattformen) |
| Daten und Konfiguration als einfacher Text | Konfiguration über Umgebungsvariablen und `.Renviron`; keine Binärformate. | `.env.example`, [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md) |
| Kein „captive user interface“ | Bibliothekscode fragt nie nach Eingaben und schreibt nie auf stdout. Daten laufen über Rückgabewerte, Diagnose über [`message()`](https://rdrr.io/r/base/message.html) und Bedingungen. | Test „no captive interface“ |
| Jedes Programm ist ein Filter | Eingabe rein, Ergebnis raus; Fehler schlagen laut fehl. Rückfälle ([`od_whoami()`](https://alexseymer.github.io/onedevR/reference/od_whoami.md), Body-Varianten) sind dokumentiert und melden ihre Gründe. | Review; Feldprotokoll-Tests |

#### B. Prozess (Bazaar-Modell)

| Linux-Regel | Regel für onedevr |
|----|----|
| Release early, release often | Kleine Releases statt großer: Feldkorrekturen erscheinen als Patch-Release, ohne auf andere Arbeiten zu warten. Jedes Release hat einen `NEWS.md`-Abschnitt, einen Tag und ein GitHub-Release (`RELEASE.md`). |
| Given enough eyeballs, all bugs are shallow | Alles geschieht öffentlich über Issues und Pull Requests; CI (4 Plattformen, pkgdown, Sicherheit) und Review entscheiden über den Merge. Beispiele sind so geschrieben, dass andere sie nachvollziehen können. |
| Benutzer als Mit-Entwickler | Fehlerberichte mit reproduzierbarem Beispiel (Issue-Vorlage); jeder Eintrag im Feldprotokoll wird zu einem Regressionstest (`test-field-log.R`). |
| Offene Kommunikation | Entscheidungen stehen im Plan, in der Roadmap und in Pull Requests, nicht in privaten Notizen. Sicherheitsmeldungen laufen nach `SECURITY.md`. |
| Dezentrale Verantwortung, klare Maintainer | Der Maintainer entscheidet zuletzt. Bereiche haben eigene Reife: **Kern** (live verifiziert) und **experimentell**. Ein Bereich wird erst Kern, wenn ein Live-Test ihn belegt. |

#### Stand der Umsetzung

Verstöße, die gefunden und behoben wurden: Der Streaming-Fortschritt
schrieb mit [`cat()`](https://rdrr.io/r/base/cat.html) auf stdout und
nutzt jetzt [`message()`](https://rdrr.io/r/base/message.html).
Entscheidung (2026-11-20): Batch, Parallel, Streaming und Cache bleiben
im Kern, ohne eigenes Repository. Stand 2026-11-29 (0.7.7): Batch
anlegen/ändern/Status ändern, Cache, Streaming von Abfragen und
Build-Logs sind live geprüft und nicht mehr experimentell; sie sind
dünne Schleifen und Zusätze über geprüften Funktionen. Die „parallelen“
Helfer liefen nie parallel
([`future::sequential`](https://future.futureverse.org/reference/sequential.html),
`max_workers` ohne Wirkung) und sind veraltet; `future` ist keine
Abhängigkeit mehr, `is_future_installed()` entfällt. Experimentell
bleiben Batch-Verknüpfen (Endpunkt fehlt auf der Instanz), Webhooks,
SSH-Schlüssel und Gruppen-Schreiben.

**Kernidee:** Zwei Ebenen wie bei gitlabr:

- **Low-level:**
  [`od_request()`](https://alexseymer.github.io/onedevR/reference/od_request.md)
  — beliebiger REST-Aufruf gegen `https://<host>/~api/...`
- **High-level:**
  [`od_get_issue()`](https://alexseymer.github.io/onedevR/reference/od_get_issue.md),
  [`od_create_issue()`](https://alexseymer.github.io/onedevR/reference/od_create_issue.md),
  [`od_query_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_issues.md),
  …

------------------------------------------------------------------------

## 2. Motivation & Referenzmodell (gitlabr + tod)

**Zwei getrennte Referenzen:**

| Rolle | Referenz | Nutzen für onedevr |
|----|----|----|
| R-Paket-Architektur (GitLab → R) | [gitlabr](https://thinkr-open.github.io/gitlabr/) | Connection-Objekt, Low-level Escape Hatch, High-level `gl_*` → `od_*` |
| OneDev selbst bedienen (CLI / API-Formen) | [tod](https://github.com/theonedev/tod) | Issue/PR/Build-Refs (`#n`, `project#n`), Query-DSL, Payload-Konventionen — siehe [`cli.md`](https://github.com/theonedev/tod/blob/main/cli.md) |

`onedevr` wrappt **nicht** die `tod`-CLI; es spricht die REST-API direkt
an (`httr2`). `tod` ist die kanonische Referenz dafür, *wie* OneDev
gemeint ist — nicht die Laufzeitabhängigkeit.

### Was gitlabr liefert

| Ebene | gitlabr | geplantes onedevr-Äquivalent |
|----|----|----|
| Connection | `gl_connection()`, `set_gitlab_connection()` | [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md), [`od_set_connection()`](https://alexseymer.github.io/onedevR/reference/od_set_connection.md) |
| Low-level | `gitlab(req, verb, ...)` | `od_request(method, endpoint, ...)` |
| Issues | `gl_list_issues()`, `gl_create_issue()`, … | [`od_query_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_issues.md), [`od_create_issue()`](https://alexseymer.github.io/onedevR/reference/od_create_issue.md), … |
| Projekte | `gl_list_projects()`, … | [`od_resolve_project_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_project_id.md), [`od_list_projects()`](https://alexseymer.github.io/onedevR/reference/od_query_projects.md) |
| CI/Builds | `use_gitlab_ci()`, Pipeline-Wrapper | Phase 3: [`od_query_builds()`](https://alexseymer.github.io/onedevR/reference/od_query_builds.md), … |
| Vignetten | `vignette("a-gitlabr")` | [`vignette("getting-started")`](https://alexseymer.github.io/onedevR/articles/getting-started.md), [`vignette("issues-workflow")`](https://alexseymer.github.io/onedevR/articles/issues-workflow.md), [`vignette("function-map")`](https://alexseymer.github.io/onedevR/articles/function-map.md) |

### Warum ein separates Paket?

1.  **Wiederverwendung** — R-Projekte, CI-Skripte und Agents nutzen
    dieselbe API-Logik
2.  **Zentrale Pflege** — Payload-Varianten, UI-Nummern-Auflösung,
    Versionstoleranz an einem Ort
3.  **REST-first** — programmatischer Zugriff ohne CLI-Wrapper
4.  **Lücke im Ökosystem** — es gibt kein etabliertes R-Paket für OneDev
    (Stand 2026)

### OneDev vs. GitLab (designrelevant)

| Thema | GitLab | OneDev |
|----|----|----|
| Issue-IDs | global eindeutig | **projektbezogene UI-Nummer** `#NNN` |
| Interne ID | oft identisch mit IID | separates Feld `id` (z. B. `#145` → `id=283`) |
| Query-Syntax | GitLab-spezifisch | `"Number" is "ProjectPath#145"` |
| API-Doku | docs.gitlab.com | **pro Installation:** `https://<host>/~help/api` |
| Auth (Doku) | Private Token | Basic Auth **oder** Bearer Token |
| Self-hosted | üblich | **Standard-Use-Case** |

------------------------------------------------------------------------

## 3. Funktionsumfang MVP

### Phase 1 — Issue-Core (MVP)

| Modul | Funktionen |
|----|----|
| Config | [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md), später [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md) |
| HTTP | [`od_request()`](https://alexseymer.github.io/onedevR/reference/od_request.md) |
| Projekte | [`od_resolve_project_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_project_id.md), [`od_resolve_project_path()`](https://alexseymer.github.io/onedevR/reference/od_resolve_project_path.md) |
| Issues | [`od_query_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_issues.md), [`od_resolve_issue_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_issue_id.md), [`od_get_issue()`](https://alexseymer.github.io/onedevR/reference/od_get_issue.md) |
| Issues (write) | [`od_create_issue()`](https://alexseymer.github.io/onedevR/reference/od_create_issue.md), [`od_issue_set_title()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_title.md), [`od_issue_set_description()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_description.md), [`od_issue_set_fields()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_fields.md), [`od_issue_transition_state()`](https://alexseymer.github.io/onedevR/reference/od_issue_transition_state.md) |

### Phase 2 — Issues+

| Modul | Funktionen |
|----|----|
| Fields | [`od_get_issue_fields()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_fields.md) |
| Iterations | [`od_list_iterations()`](https://alexseymer.github.io/onedevR/reference/od_list_iterations.md), [`od_add_issue_iterations()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_iterations.md) |
| Create erweitert | `od_create_issue(..., iteration_ids =)` |

### Phase 3 — Builds & Pull Requests

| Modul | Funktionen |
|----|----|
| Builds | [`od_query_builds()`](https://alexseymer.github.io/onedevR/reference/od_query_builds.md), [`od_get_build()`](https://alexseymer.github.io/onedevR/reference/od_get_build.md), [`od_resolve_build_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_build_id.md) |
| PRs | [`od_query_pull_requests()`](https://alexseymer.github.io/onedevR/reference/od_query_pull_requests.md), [`od_get_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request.md), [`od_resolve_pull_request_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_pull_request_id.md), [`od_get_pull_request_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_comments.md), [`od_get_pull_request_reviews()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_reviews.md) |

### Nach Phase 3 (umgesetzt, siehe `NEWS.md`)

| Version | Inhalt |
|----|----|
| 0.2.0–0.3.0 | Query-DSL-Helfer, Tibble-Rückgaben (`options(onedevr.as_tibble)`), Basic Auth |
| 0.4.0 | Projects/Users/Groups, Build-Artefakte, [`od_download()`](https://alexseymer.github.io/onedevR/reference/od_download.md) |
| 0.5.0 | Jobs (run/rebuild/cancel), Packages, Repository-/Commit-Helfer |
| 0.5.1 | Dogfood-Hardening: Build-/PR-Status-Keywords, Pagination, Query-DSL |
| 0.5.2 | Titel/Beschreibung: Rohstring zuerst; aggregierte Varianten-Fehler |
| 0.6.0 | Boards/Projekt-Settings ([`od_list_boards()`](https://alexseymer.github.io/onedevR/reference/od_list_boards.md), [`od_query_board_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_board_issues.md)), [`od_get_iteration()`](https://alexseymer.github.io/onedevR/reference/od_get_iteration.md) |
| 0.7.0 | [`od_resolve_iteration_ids()`](https://alexseymer.github.io/onedevR/reference/od_resolve_iteration_ids.md), 406-Hinweis; Sicherheits-Härtung (Query-Escaping, Secret-Maskierung, Cache nach Zugangsdaten getrennt, Origin-Prüfung, `od_error`, TLS-Warnung); Tests für alle Exporte; Live-Test-Workflow; Schwachstellen- und Secret-Monitoring |
| 0.7.1 | [`od_whoami()`](https://alexseymer.github.io/onedevR/reference/od_whoami.md) mit Rückfall bei verweigertem `/users/me`; automatisches Paging für `count` über 100; HTML-Fehlerseiten gekürzt; Kommentar-Body wieder einfach; `scripts/diagnose-comments.R` |
| 0.7.2 | Kommentar-Autor standardmäßig der aktuelle User (behebt HTTP 500, live bestätigt 2026-11-22); [`od_create_issue()`](https://alexseymer.github.io/onedevR/reference/od_create_issue.md) liefert das angelegte Issue; Batch, Parallel, Streaming, Cache bleiben experimentell im Kern |
| 0.7.3 | Fixes aus agy-Review: `od_add_issue_comment(issue_number, content, conn, user)` wieder in der Reihenfolge von 0.7.1; Autor mit einer statt zwei Anfragen; [`od_create_issue()`](https://alexseymer.github.io/onedevR/reference/od_create_issue.md) behält die Id, wenn das Nachladen fehlschlägt; Batch-`numbers` bleiben ausgerichtet |
| 0.7.4 | Live verifiziert: Query-Escaping und Iterations-Body (nur Array); [`od_add_issue_iterations()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_iterations.md) ohne tote Variante; Live-Tests für beides |
| 0.7.5 | Endpunkt-Abgleich mit `/~api/help`: Dateien, Gruppen, Issue-/PR-Verknüpfung, SSH-Löschen und Boards korrigiert; nicht angebotene Endpunkte gekennzeichnet; `scripts/check-api-endpoints.R` |
| 0.7.6 | PR-Kommentare senden den Autor (`userId`), sonst HTTP 500; Issue/PR-Verknüpfung live mit Daten geprüft; Doku zum Projektbezug der Abfragen |
| 0.7.7 | Titel und Beschreibung ohne wörtliche Anführungszeichen; Batch-Status-Zählung; Batch, Cache und Streaming live geprüft und aus dem Experimentell-Status; „parallele“ Helfer veraltet |
| 0.7.8 | Artifact-Root-Listing (`children`); Seed-/Smoke-Skripte und Skill für Live-Export-Coverage; Doku zu [`od_query_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_issues.md)-Scope |
| 0.8.0 | tod-Funktionsumfang (ohne `tod stack`); Nummern nur im Projekt der Verbindung; gehärteter URL-Aufbau, maskierte Zugangsdaten, https als Vorgabe |
| 0.9.0 | PR aus Fork zielt auf das Elternprojekt; Assignees/Labels lesen; auf Builds warten; Anhänge ergänzen statt ersetzen; aktueller Branch; tod-Konfiguration |
| 0.10.0 | Zeitschätzung in Stunden (an die API in Minuten); PR-Labels als Satz setzen |
| 0.10.1 | Kommentare ohne bekannten Benutzer über tod statt HTTP 500 |
| 0.11.0 | Umbenennungen mit veraltetem Alias (Code-Kommentar-Status, `od_get_package*`); Namenstest; SSH-Schlüssel und Iterationen korrigiert |

Zusätzlich vorhanden: Batch-Operationen, Parallel/Concurrent-Helfer,
Streaming (Build-Logs, Query-Resultate) und optionaler Response-Cache
(`R/batch.R`, `R/concurrent.R`, `R/streaming.R`, `R/cache.R`).

### Bewusst außerhalb des Pakets

| Thema | Begründung |
|----|----|
| Web-URLs für „Neues Issue“-Formulare | Consumer-spezifisch (Shiny, HTML, JS) |
| Domänen-Titel/Beschreibungen | Gehört in die Anwendung, nicht in den API-Client |
| Issue-Schließen per Commit-Message | OneDev/Git-Workflow der jeweiligen Installation |

------------------------------------------------------------------------

## 4. Abhängigkeiten & öffentliche API

### DESCRIPTION (Ist-Stand, gekürzt)

``` r
Package: onedevr
Title: Access to the OneDev REST API
Version: 0.1.0
Description: R client for the OneDev project management REST API. Provides
    low-level request helpers and high-level convenience functions for
    issues, projects, and (future) builds. Designed for self-hosted OneDev
    instances.
Depends: R (>= 4.2.0)
Imports:
    digest (>= 0.6.0),
    httr2 (>= 1.0.0),
    jsonlite (>= 1.8.8),
    rlang (>= 1.0.0),
    tibble (>= 3.0.0),
    vctrs (>= 0.5.0)
Suggests:
    testthat (>= 3.1.0),
    mockery,
    withr,
    knitr,
    rmarkdown,
    pkgdown,
    future
VignetteBuilder: knitr
Roxygen: list(markdown = TRUE)
Encoding: UTF-8
License: MIT + file LICENSE
```

> Stand: `DESCRIPTION` im Repo ist maßgeblich (u. a. `digest` für
> Cache-Keys, `tibble`/`vctrs` für Tibble-Rückgaben, `future` optional
> für parallele Helfer).

### Interne Helfer (nicht exportiert)

    .od_trim_env
    .od_first_non_empty
    .od_parse_flag
    .od_derive_project_path
    .od_normalize_collection
    .od_parse_response_body
    .od_http_error
    .od_prepare_request
    .od_resolve_api_url
    .od_request_with_variants

### Öffentliche Exports (Ziel v0.1.0 — Kern)

> Der aktuelle Export-Umfang (ca. 100 Funktionen) steht in `NAMESPACE`
> und im Function-Map-Vignette (`vignettes/function-map.Rmd`). Unten der
> ursprüngliche Kern.

    export(od_get_config)
    export(od_request)
    export(od_resolve_project_id)
    export(od_resolve_project_path)
    export(od_query_issues)
    export(od_resolve_issue_id)
    export(od_get_issue)
    export(od_create_issue)
    export(od_issue_set_title)
    export(od_issue_set_description)
    export(od_issue_set_fields)
    export(od_issue_transition_state)

Phase 2 ergänzt: `od_get_issue_fields`, `od_list_iterations`,
`od_add_issue_iterations`, `od_resolve_iteration_ids`, `od_connection`,
`od_set_connection`, `od_get_connection`.

------------------------------------------------------------------------

## 5. Architektur

### Dateistruktur (Ist)

    onedevr/
    ├── DESCRIPTION, NAMESPACE, LICENSE, LICENSE.md, NEWS.md
    ├── README.md, ROADMAP.md, project_plan.md (diese Spec)
    ├── AGENTS.md, CONTRIBUTING.md, LIVE-TESTS.md, REFACTORING.md, RELEASE.md
    ├── R/
    │   ├── onedevr-package.R   # Paket-Doku, globalVariables
    │   ├── config.R            # od_get_config(), Env-Parsing
    │   ├── connection.R        # od_connection(), od_set_connection(), Auth-Validierung
    │   ├── request.R           # od_request(), .od_prepare_request(), Fehlerbehandlung
    │   ├── variants.R          # .od_request_with_variants()
    │   ├── normalize.R         # Response-Normalisierung, Tibble-Konvertierung
    │   ├── resolve.R           # UI-Nummer -> interne ID (Issue, Build, PR, User)
    │   ├── query.R             # Query-DSL-Beschreibung, od_paginate()
    │   ├── projects.R, issues.R, iterations.R, builds.R, jobs.R, artifacts.R
    │   ├── pull_requests.R, repository.R, commits.R, packages.R, users.R, groups.R
    │   ├── batch.R, concurrent.R, streaming.R, cache.R, download.R
    │   └── utils.R             # %||%, Coercion-Helfer
    ├── tests/testthat/         # test-<modul>.R je R-Datei + test-live.R (gated)
    ├── vignettes/              # getting-started, issues-workflow, builds-workflow,
    │                           # pull-requests-workflow, query-dsl-reference,
    │                           # function-map, ai-examples
    ├── .github/workflows/      # R-CMD-check.yaml, pkgdown.yaml
    ├── _pkgdown.yml, .env.example
    └── scripts/build-docker.sh

### Connection-Modell (gitlabr-ähnlich)

``` r

conn <- od_connection(
  host = "https://git.example.test",
  token = Sys.getenv("ONEDEV_API_TOKEN"),
  project_path = "MyProject",
  project_id = NULL,
  insecure_ssl = FALSE
)

od_set_connection(conn)  # optional: globale Default-Connection

issue <- od_get_issue(145, conn = conn)
```

**Env-Fallback:**
[`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
liest `ONEDEV_*` aus der Umgebung, wenn keine explizite `conn` übergeben
wird.

### Schichten-Diagramm

``` mermaid
flowchart TB
  subgraph consumers [Consumer Applications]
    Apps[R / Shiny Apps]
    Scripts[Automation Scripts]
    CI[CI / Agents]
  end

  subgraph onedevr_pkg [onedevr Package]
  HL[High-level od_* wrappers]
  LL[od_request low-level]
  RES[Resolve UI numbers to internal ids]
  CFG[Connection / Config]
  end

  subgraph onedev_srv [OneDev Server]
  API["/~api REST"]
  WEB["Web UI /~issues"]
  end

  Apps --> HL
  Scripts --> HL
  CI --> HL
  HL --> RES
  HL --> LL
  RES --> LL
  CFG --> LL
  LL --> API
  consumers -.->|browser links only| WEB
```

------------------------------------------------------------------------

## 6. API-Design

### Namenskonvention

| Präfix          | Bedeutung                    |
|-----------------|------------------------------|
| `od_*`          | Öffentliche API              |
| `.od_*`         | Interne Helfer               |
| `od_connection` | Explizites Verbindungsobjekt |

### Parameter-Konvention

- `conn` — optionales Connection-Objekt; Default aus Env via
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
- `issue_number` — **immer** UI-Nummer (`145` oder `"#145"`), nie
  interne `id`
- `project` — Pfad (`"group/project"`) oder numerische ID, je nach
  Funktion

### High-level vs. Low-level

``` r

# High-level (empfohlen)
issue <- od_get_issue(145)

# Low-level (Escape Hatch)
issue_id <- od_resolve_issue_id(145)
raw <- od_request("GET", paste0("/issues/", issue_id))
```

### Phase-2-Erweiterungen

| Funktion | Endpunkt |
|----|----|
| `od_get_issue_fields(issue_number)` | `GET /issues/{id}/fields` |
| `od_list_iterations(project)` | `GET /projects/{id}/iterations` |
| `od_add_issue_iterations(issue_number, ids)` | `POST /issues/{id}/iterations` |
| `od_create_issue(..., iteration_ids =)` | `iterationIds` im Create-Body |

------------------------------------------------------------------------

## 7. Referenz-Implementierung

> Ziel-API mit `od_*`-Präfix. Snippets sind Implementierungsvorlagen für
> das neue Paket.

### Wo die Referenz-Implementierung liegt

Die früheren Entwurfs-Snippets (7.1–7.10) sind durch den Code ersetzt
und wurden entfernt, damit die Spec nicht vom Code driftet. Maßgeblich
sind:

| Thema | Quelle |
|----|----|
| HTTP-Request-Vorbereitung, Auth-Header, TLS-Option | `R/request.R` (`.od_prepare_request()`), `R/connection.R` |
| Low-level Request, Fehlerbehandlung | `R/request.R` ([`od_request()`](https://alexseymer.github.io/onedevR/reference/od_request.md), `.od_http_error()`) |
| Config aus Umgebungsvariablen | `R/config.R` ([`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)) |
| Response-Normalisierung, Tibbles | `R/normalize.R` |
| UI-Nummer → interne ID (kritisch, siehe §9) | `R/resolve.R` |
| Payload-Varianten | `R/variants.R` (`.od_request_with_variants()`), Quirks in §10 |
| Issue Create/Iterations/Query/Transition | `R/issues.R`, `R/iterations.R` |
| End-to-End-Beispiele | `README.md`, `vignettes/getting-started.Rmd`, `vignettes/issues-workflow.Rmd` |

### Web-URL für „Neues Issue“ (Consumer-Hinweis, nicht Paket-API)

Anwendungen, die Nutzer im Browser zu einem vorausgefüllten
Issue-Formular leiten, bauen URLs selbst:

``` r

# Consumer code (outside onedevr)
new_issue_url <- function(host, project_path, params = list()) {
  base <- paste0(sub("/+$", "", host), "/", project_path, "/~issues/new")
  if (length(params) == 0) return(base)
  query <- paste(
    vapply(names(params), function(n) {
      paste0(URLencode(n, reserved = TRUE), "=", URLencode(params[[n]], reserved = FALSE))
    }, character(1)),
    collapse = "&"
  )
  paste0(base, "?", query)
}

new_issue_url(
  host = "https://git.example.test",
  project_path = "group/my-project",
  params = list(
    `request.type` = "Bug",
    `request.title` = "Something broke",
    `request.description` = "Steps to reproduce…"
  )
)
```

------------------------------------------------------------------------

## 8. Umgebungsvariablen & Konfiguration

### `.env.example` (Vorlage für Consumer und Tests)

``` bash
# --- OneDev REST API ---
ONEDEV_HOST=https://git.example.test
ONEDEV_API_TOKEN=your-personal-access-token
ONEDEV_PROJECT_PATH=group/my-project
ONEDEV_PROJECT_ID=42
ONEDEV_REPO_URL=https://git.example.test/group/my-project.git
ONEDEV_ISSUE_STATE=Open
# ONEDEV_CURL_INSECURE=1   # only for controlled internal setups with self-signed TLS
```

### Variablen-Matrix

| Variable | MVP | Beschreibung |
|----|----|----|
| `ONEDEV_HOST` | ✅ | Basis-URL des OneDev-Servers |
| `ONEDEV_API_TOKEN` | ✅ | Bevorzugtes API-Token |
| `ONEDEV_TOKEN` | ✅ | Fallback-Token |
| `ONEDEV_ISSUE_REPORTER_API_KEY` | ✅ | Legacy-Fallback |
| `ONEDEV_PROJECT_ID` | ✅ | Numerische Projekt-ID |
| `ONEDEV_PROJECT_PATH` | ✅ | Projektpfad für UI-Nummern-Queries |
| `ONEDEV_REPO_URL` | ✅ | Optional: Ableitung von `project_path` |
| `ONEDEV_ISSUE_STATE` | ✅ | Default-State für [`od_query_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_issues.md) |
| `ONEDEV_CURL_INSECURE` | ✅ | TLS-Verifikation deaktivieren (`1`/`true`) |
| `ONEDEV_USERNAME` | ✅ | Basic Auth: Benutzername; mit `ONEDEV_AUTH=bearer` nur Login-Name für [`od_whoami()`](https://alexseymer.github.io/onedevR/reference/od_whoami.md), wenn `GET /users/me` verweigert wird |
| `ONEDEV_PASSWORD` | ✅ | Basic Auth: Passwort (alternativ Token) |
| `ONEDEV_AUTH` | ✅ | `basic` erzwingt Basic Auth; sonst abgeleitet (Username gesetzt → Basic) |
| `ONEDEV_RUN_LIVE_TESTS` | — | `1` aktiviert Integrationstests in CI |

### Projekt-Pfad aus Repo-URL ableiten

``` r

.od_derive_project_path <- function(repo_url) {
  repo_url <- trimws(as.character(repo_url)[1])
  if (!nzchar(repo_url)) return("")
  path <- sub("^https?://[^/]+/", "", repo_url, perl = TRUE)
  path <- sub("\\.git/?$", "", path, perl = TRUE)
  path <- sub("^/+", "", path, perl = TRUE)
  trimws(path)
}
```

------------------------------------------------------------------------

## 9. UI-Nummern vs. interne API-IDs

### Golden Rule

Wenn Nutzer oder Workflows eine Issue-Nummer nennen (z. B. „Issue 129“,
`#129`), ist damit die **sichtbare UI-Nummer** gemeint — JSON-Feld
`number`, formatiert als `#129`.

Das ist **nicht** das interne REST-Feld `id` (z. B. `283` für UI
`#129`). Diese Werte unterscheiden sich und dürfen nicht vertauscht
werden.

### API-Design-Regeln für onedevr

| Kontext | Verwenden |
|----|----|
| High-level API (`od_get_issue(145)`) | UI-Nummer `#145` / `145` |
| User-Kommunikation, Commits, Branches | `#145` |
| Low-level (`od_request("GET", "/issues/283")`) | interne `id` — nur dokumentiert |
| Fehlermeldungen | UI-Nummer bevorzugen |

**Empfehlung:**
[`od_get_issue()`](https://alexseymer.github.io/onedevR/reference/od_get_issue.md)
akzeptiert standardmäßig keine interne ID. Optionaler Parameter
`use_internal_id = TRUE` nur für Debugging.

### Query-Muster für Auflösung

``` text
"Number" is "group/my-project#145"
```

Analog für Builds (Phase 3):

``` text
"Number" is "group/my-project#100"
```

------------------------------------------------------------------------

## 10. Bekannte API-Quirks

### Create Issue: zwei Body-Formen

| Variante | Schlüssel                  |
|----------|----------------------------|
| A        | `projectId` (scalar)       |
| B        | `project = list(id = ...)` |

→ `.od_request_with_variants()` probiert beide.

### State Transition: drei Body-Formen

| \#  | Body                          |
|-----|-------------------------------|
| 1   | `list(state = "Closed")`      |
| 2   | `list(transition = "Closed")` |
| 3   | `"Closed"` (raw string)       |

Structured forms stay preferred; the bare string is a last-resort
compatibility probe. When every variant fails,
`.od_request_with_variants()` reports **all** errors (numbered), not
only the last — so an unknown board state is not hidden behind a Jackson
`StateTransitionData` message from the raw-string attempt. State names
are board-/installation-specific (`Closed` vs `Done`, etc.).

### Set Title / Description: raw string before object form

| \#  | Body                                                       |
|-----|------------------------------------------------------------|
| 1   | `"New title"` (raw JSON string)                            |
| 2   | `list(title = "New title")` (same pattern for description) |

Some OneDev builds accept the object form and persist the JSON literal
as the title/description. Prefer the raw string first so the stored
value is the plain text.

### Iterations POST: Body ist ein JSON-Array (verifiziert 2026-11-23)

`POST /issues/{id}/iterations` erwartet die Iteration-Ids als Array und
ersetzt damit die Iterationen des Tickets. Gegen die Ziel-Instanz
geprüft:

| Body | Ergebnis |
|----|----|
| `[17]` (`list(17L)`) | funktioniert |
| `{"iterationIds": [17]}` | HTTP 400 (`Cannot deserialize ... ArrayList<Long> from Object value`) |

→ Umgesetzt:
[`od_add_issue_iterations()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_iterations.md)
sendet nur das Array, ohne Varianten-Helper.
`od_create_issue(iteration_ids =)` setzt `iterationIds` im Create-Body
und wurde ebenfalls live geprüft. Eine Iteration lässt sich per
`POST /iterations` (`projectId`, `name`, `description`) anlegen und per
`DELETE /iterations/{id}` löschen; das Paket bietet dafür keine
Funktion, der Live-Test nutzt
[`od_request()`](https://alexseymer.github.io/onedevR/reference/od_request.md).

### Issue-Kommentare: `POST /issue-comments`

Body: `list(issueId, content)`. Eine zweite Form mit verschachteltem
`issue = list(id = ...)` lehnt OneDev mit **HTTP 400** ab
(`Unrecognized field "issue"`, Feldprotokoll 2026-11-10) und wird nicht
mehr gesendet. Am Endpoint wurde wiederholt **HTTP 500** („Interner
Fehler“) beobachtet, vermutlich serverseitig (#256, \#258, \#259, \#303,
\#308, \#310, \#311, \#313, \#322); Statuswechsel (`transition`)
funktionieren dabei jeweils. Offen: ob der Kommentar trotz 500 angelegt
wird, und ob Verweise im Text (`#NNN`, Commit-Hashes) den Fehler
auslösen (alle bisher fehlgeschlagenen Texte enthielten Verweise, aber
das ist nur eine Vermutung). Neuer Ansatz (Hersteller-API-Hilfe,
`IssueComment.CREATE_BODY`): der Body kennt zusätzlich `userId` (Autor);
`GET /users/me` liefert auf der Ziel-Instanz HTTP 403, was auf ein Token
ohne Benutzeridentität deutet. `od_add_issue_comment(user =)` sendet den
Autor explizit. Zur Eingrenzung: `scripts/diagnose-comments.R` auf einem
Test-Ticket ausführen und das Serverlog (`logs/server.log`) zum
Aufrufzeitpunkt prüfen. Vor einem Retry
[`od_get_issue_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_comments.md)
ansehen.

**Gelöst (0.7.2, live bestätigt 2026-11-22):** Seit
[`od_add_issue_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_comment.md)
ohne `user` den aktuellen User als `userId` sendet, legt die
Ziel-Instanz alle fünf Proben aus `scripts/diagnose-comments.R` an
(einfacher Text, Markdown, Issue- und Commit-Verweis, expliziter Autor),
ohne HTTP 500. Der fehlende Autor war die Ursache.

### Endpunkte der Instanz: Abgleich mit `/~api/help` (2026-11-25)

Die Instanz beschreibt ihre REST-API maschinenlesbar unter `/~api/help`
(JSON; je Ressource und Methode eine eigene Hilfe-URL mit Parametern und
Schemas). `scripts/check-api-endpoints.R` vergleicht damit alle
`@endpoint`-Angaben des Pakets. Ergebnis der ersten Prüfung gegen die
Ziel-Instanz (308 Endpunkte):

| Funktion | Vorher | Instanz (jetzt umgesetzt) |
|----|----|----|
| [`od_get_file()`](https://alexseymer.github.io/onedevR/reference/od_get_file.md) | `GET /repositories/{id}/files/{Pfad}` (HTTP 405) | `GET /repositories/{id}/files?revision=&file=` |
| [`od_get_group()`](https://alexseymer.github.io/onedevR/reference/od_get_group.md), [`od_list_group_members()`](https://alexseymer.github.io/onedevR/reference/od_list_group_members.md) | Name im Pfad (404) | `GET /groups/ids/{name}`, dann `/groups/{id}` und `/groups/{id}/memberships` |
| [`od_add_group_member()`](https://alexseymer.github.io/onedevR/reference/od_add_group_member.md), [`od_remove_group_member()`](https://alexseymer.github.io/onedevR/reference/od_remove_group_member.md) | `/groups/{name}/members` | `POST /memberships`, `DELETE /memberships/{id}` |
| [`od_get_issue_pull_requests()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_pull_requests.md) | `/issues/{id}/pull-requests` (404) | `GET /issues/{id}/pulls` |
| [`od_get_pull_request_issues()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_issues.md) | `/pulls/{id}/issues` (404) | `GET /pulls/{id}/fixed-issue-ids` (nur Ids) |
| [`od_delete_user_ssh_key()`](https://alexseymer.github.io/onedevR/reference/od_delete_user_ssh_key.md) | `/users/{id}/ssh-keys/{key}` | `DELETE /ssh-keys/{id}` (Ids sind global) |
| [`od_list_boards()`](https://alexseymer.github.io/onedevR/reference/od_list_boards.md) | nur Projekt-Einstellung (leer) | zusätzlich `GET /settings/issue` (geerbte Boards) |
| [`od_list_webhooks()`](https://alexseymer.github.io/onedevR/reference/od_list_webhooks.md) | `/projects/{id}/webhooks` (404) | `webHooks` der Projekt-Einstellung |

Auf der Ziel-Instanz nicht vorhanden (kein Endpunkt in `/~api/help`):
Webhooks anlegen, holen, löschen; Commit-Status setzen und lesen;
`POST /builds/{id}/promotions`; Issue und Pull Request verknüpfen
(`POST /issues/{id}/pull-requests`). Die Funktionen bleiben, ein HTTP
404 oder 405 trägt einen Hinweis, und ihre Hilfe-Seiten nennen die
Einschränkung („Availability“). Andere OneDev-Versionen können die
Endpunkte anbieten.

Gelesen wird die Beschreibung mit `GET /~api/help` (Ressourcen), dann
der `help`-URL je Ressource und je Methode. Das Testprojekt der
Verifikation hat keine eigenen Boards, Tags, Webhooks, PR-Kommentare
oder Artefakte; Funktionen dafür sind nur auf Fehlerfreiheit, nicht auf
Feldinhalte geprüft.

### Listen: `count` höchstens 100

OneDev antwortet auf `count > 100` mit HTTP 406 „Count should not be
greater than 100“. Die Listen-Helfer holen größere Mengen automatisch
seitenweise (`.od_get_list()`, Seiten à 100 per `offset`).

### Feldnamen in Queries sind instanzabhängig

`"IsResolved" is true` liefert auf der Ziel-Instanz HTTP 406 „Invalid
query“; das Feld ist dort nicht Teil der Query-DSL. Feldnamen mit
`od_get_query_description("issue")` prüfen, für „erledigt“ den Status
(`--state Closed`) verwenden.

### Issue-Query: HTTP 406 „Invalid query“

`"Title" contains "…"` wird vom Query-Parser häufig abgelehnt.
Fuzzy-Text über `~text~` verwenden; Statusnamen müssen exakt zum Board
passen (`od_get_query_description("issue")`). Der Client ergänzt bei
406 + „Invalid query“ einen Hinweis; die Query selbst wird nicht
umgeschrieben.

### Merge-Konflikte bei PRs

[`od_merge_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_merge_pull_request.md)
liefert bei Konflikten HTTP 406 „There are merge conflicts“.
Source-Branch rebasen/mergen, pushen, Merge wiederholen.

### Nicht-ASCII-Zeichen in Shell-Wrappern

Aus R heraus wird der Body als UTF-8 gesendet. Windows-`cmd`/Codepages
können Zeichen wie `→` in Wrappern zu `?` verfälschen — kein
Paketfehler; in Skripten ASCII bevorzugen oder direkt aus R aufrufen.

### Custom Fields sind installationsabhängig

Beispiel-Response `GET /issues/{id}/fields`:

``` json
{
  "Assignee": "developer",
  "Type": "Task",
  "Priority": "Normal"
}
```

Feldnamen und erlaubte Werte variieren pro OneDev-Installation und
Issue-Schema. onedevr dokumentiert `fields` als named list ohne festes
Schema.

### Iteration-IDs

Iterationen haben interne numerische IDs. Namen (z. B. „Version 2.x“)
werden über `GET /projects/{id}/iterations` aufgelöst —
[`od_resolve_iteration_ids()`](https://alexseymer.github.io/onedevR/reference/od_resolve_iteration_ids.md)
erledigt das (Namen und/oder ids; unbekannter Name → Fehler mit Liste
verfügbarer Iterationen). Iterationen können über die API nicht angelegt
werden, sie müssen in OneDev existieren. IDs sind installations- und
projektspezifisch.

------------------------------------------------------------------------

## 11. Phasen, Meilensteine & Akzeptanzkriterien

### Phase 0 — Planung

Plan-Dokument (`project_plan.md`)

GitHub-Repo angelegt (`alexseymer/onedevR`)

Lizenz-Entscheid: MIT

Maintainer & Org: persönliches Repo unter `alexseymer`

### Phase 1 — MVP (Issue-Core)

**Ziel:** Paket installierbar, Tests grün, Issue-CRUD funktional.

| Task | Akzeptanzkriterium |
|----|----|
| Paket-Skeleton mit usethis | `R CMD check` ohne ERROR |
| [`od_request()`](https://alexseymer.github.io/onedevR/reference/od_request.md), [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md) | Vignette-Beispiel dokumentiert |
| Issue-CRUD + Auflösung | `testthat` failed=0 |
| UI-Nummern-Auflösung | Mock-Test: `#145` → Query `"Number" is "..."` |
| README Quick Start | 5-Minuten-Einstieg |

**Zeitschätzung:** 1–2 Arbeitstage

### Phase 2 — Issues+ (Iterations, Fields)

| Task | Akzeptanzkriterium |
|----|----|
| [`od_get_issue_fields()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_fields.md) | GET fields für UI-Nummer |
| [`od_list_iterations()`](https://alexseymer.github.io/onedevR/reference/od_list_iterations.md) | Liste für Projekt |
| [`od_add_issue_iterations()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_iterations.md) | Varianten-Helper + Integrationstest |
| `od_create_issue(iteration_ids=)` | Create mit `iterationIds` |
| [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md) | Explizite Connection statt nur Env |

**Zeitschätzung:** 2–3 Arbeitstage

### Phase 3 — Builds & Pull Requests

| Task | Endpunkt | Akzeptanzkriterium |
|----|----|----|
| [`od_query_builds()`](https://alexseymer.github.io/onedevR/reference/od_query_builds.md) | `GET /builds` | Offline-Test: Status-Keyword und Query werden korrekt gebaut, Rückgabe ist ein Tibble |
| [`od_get_build()`](https://alexseymer.github.io/onedevR/reference/od_get_build.md) | `GET /builds/{id}` | Offline-Test: UI-Nummer wird zur internen ID aufgelöst; `use_internal_id` nur für Debugging |
| [`od_resolve_build_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_build_id.md) | Query `"Number" is "path#N"` | Offline-Test: alle Query-Varianten (`path#N`, `#N`, `N`) werden nacheinander probiert |
| PR-Liste / Review-Kommentare | [`od_query_pull_requests()`](https://alexseymer.github.io/onedevR/reference/od_query_pull_requests.md), [`od_get_pull_request_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_comments.md), [`od_get_pull_request_reviews()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_reviews.md) | Offline-Tests für Query, Kommentare und Reviews; lesender Live-Test gegen eine Instanz |

**Zeitschätzung:** 1 Woche+

### Phase 4 — Veröffentlichung

| Task | Akzeptanzkriterium |
|----|----|
| GitHub Release | Tag `v<Version>` = `DESCRIPTION`-Version; Release-Notes aus dem `NEWS.md`-Abschnitt; `RELEASE.md` abgearbeitet |
| pkgdown-Site | Workflow `pkgdown` grün; [`pkgdown::check_pkgdown()`](https://pkgdown.r-lib.org/reference/check_pkgdown.html) ohne Befund; Seite unter <https://alexseymer.github.io/onedevR/> erreichbar |
| Keine Veröffentlichung außerhalb von GitHub | Entscheidung 2026-11-27: kein CRAN, kein R-universe, keine weitere Registry |

GitHub Release v0.1.0 (weitere Releases bis v0.7.0, veröffentlicht
2026-11-06)

pkgdown-Site: <https://alexseymer.github.io/onedevR/>

Entscheidung 2026-11-27: Distribution nur über GitHub (Releases, pkgdown
auf GitHub Pages); kein CRAN, kein R-universe

### Seit Phase 4 (Querschnittsbereiche)

| Bereich | Akzeptanzkriterium |
|----|----|
| Tibbles, Basic Auth (0.3.0) | Listen-Endpunkte liefern Tibbles, abschaltbar per Option; Basic und Bearer getrennt getestet |
| Projects, Users, Groups, Artefakte, Download (0.4.0) | je Funktion Offline-Test für Endpunkt und Argumentprüfung; Download schreibt nur an den angegebenen Pfad |
| Jobs, Packages, Repository (0.5.0) | je Funktion Offline-Test; schreibende Aufrufe (run, rebuild, cancel) nur mit expliziter Nutzeraktion |
| Boards (0.6.0) | Boards werden aus den Projekt-Settings gelesen; Query wird mit Iterations-Filter korrekt zusammengesetzt |
| Batch, Parallel, Streaming, Cache | Fehler einzelner Einträge brechen nicht ab (`od_error`); Cache nur auf Anforderung und nach Zugangsdaten getrennt |
| Sicherheit (0.7.0) | siehe „Definition of Done“, Abschnitt Sicherheit |

### Definition of Done

Gilt für jede Änderung und jeden Release; die Spalte „Prüfung“ sagt, wo
es erzwungen wird.

| Bereich | Kriterium | Prüfung |
|----|----|----|
| Feature | Roxygen-Doku mit Beispiel; Eintrag im pkgdown-Index; mindestens ein Offline-Test; `NEWS.md`-Eintrag | Guard-Test „jeder Export hat einen Test“; `pkgdown`-Workflow |
| Feature | Argumente für UI-Nummern, Namen oder Query-Werte werden validiert bzw. escaped | Unit-Tests je Funktion |
| Qualität | `R CMD check` ohne ERROR und WARNING; alle Offline-Tests grün | Workflow `R-CMD-check` (macOS, Windows, Ubuntu release, oldrel) |
| Doku | README, NEWS, ROADMAP, Plan und Vignetten nennen dieselbe Version; Beispiele rufen nur exportierte Funktionen auf | Tests „version consistency“ und „doc references“ |
| Release | Tag = `DESCRIPTION`-Version; `check_pkgdown()` ohne Befund; Release-Notes aus `NEWS.md` | `RELEASE.md` |
| Verifikation | Jede Funktion, die eine API-Annahme trifft (Body-Variante, Escaping, Endpunkt), hat einen Live-Test oder ist in `NEWS.md` bzw. der Doku als „nicht live verifiziert“ markiert | Workflow `live-tests` (manuell und wöchentlich, braucht Secrets) |
| Sicherheit | Token und Passwort erscheinen nie in Ausgabe, Cache-Schlüsseln oder Fehlermeldungen; Zugangsdaten gehen nur an den konfigurierten Host; deaktivierte TLS-Prüfung warnt | Tests; Workflow `security` (gitleaks, CodeQL) |
| Abhängigkeiten | Keine bekannte Schwachstelle in installierten oder minimal erlaubten Versionen | `scripts/audit-deps.R` im Workflow `security` |

Noch nicht automatisch prüfbar: Live-Verifikation ohne Test-Instanz.
Dafür fehlen die Repository-Secrets für `live-tests` (Issue \#26).

------------------------------------------------------------------------

## 12. Consumer-Integration

### Installation

``` r

# GitHub (einziger Verteilweg)
remotes::install_github("alexseymer/onedevR")
```

### Minimales Setup

``` r

library(onedevr)

Sys.setenv(
  ONEDEV_HOST = "https://git.example.test",
  ONEDEV_API_TOKEN = Sys.getenv("ONEDEV_API_TOKEN"),
  ONEDEV_PROJECT_PATH = "group/my-project"
)

od_query_issues(state = "Open")
```

### Explizite Connection (empfohlen für Skripte)

``` r

conn <- od_connection(
  host = "https://git.example.test",
  token = Sys.getenv("ONEDEV_API_TOKEN"),
  project_path = "group/my-project"
)

od_get_issue(42, conn = conn)
```

### Roxygen-Re-Export (optional, für Shiny-Pakete)

``` r

#' @importFrom onedevr od_get_issue od_create_issue
NULL
```

### Was Consumer selbst implementieren

| Bedarf | Empfehlung |
|----|----|
| Browser-Links zu Issue-Formularen | Eigene URL-Builder (siehe §7, „Web-URL“) |
| App-spezifische Issue-Titel | Domänenlogik im Consumer |
| Webhook-Handling | Separates Paket oder App-Code |

------------------------------------------------------------------------

## 13. Paket-Skeleton

### Quick Start (Ziel-README)

``` r

install.packages("onedevr")  # oder remotes::install_github("alexseymer/onedevR")

Sys.setenv(
  ONEDEV_HOST = "https://git.example.test",
  ONEDEV_API_TOKEN = "your-token",
  ONEDEV_PROJECT_PATH = "group/my-project"
)

library(onedevr)

od_query_issues(state = "Open")
issue <- od_get_issue(145)

created <- od_create_issue(
  title = "API test",
  description = "Created from R",
  fields = list(Priority = "Normal")
)

od_issue_transition_state(created$number, "Closed")
```

------------------------------------------------------------------------

## 14. Test-Strategie

### Unit-Tests (ohne Netzwerk)

| Test | Was geprüft wird |
|----|----|
| `od_get_config reads env vars` | Env-Parsing, `project_path`-Ableitung |
| `od_resolve_issue_id uses UI number query` | Query-String mit Projekt-Pfad |
| `od_get_issue resolves internal id` | GET `/issues/{id}` |
| `od_create_issue uses project id` | POST Body-Struktur |
| `od_issue_transition_state tries variants` | Drei Payload-Formen |
| `od_request handles HTTP errors` | Klare Fehlermeldungen bei 4xx/5xx |

### Beispiel: Config-Test

``` r

test_that("od_get_config reads ONEDEV env vars and derives project path", {
  withr::local_envvar(
    ONEDEV_HOST = "https://git.example.test/",
    ONEDEV_API_TOKEN = "api-token",
    ONEDEV_REPO_URL = "https://git.example.test/group/subgroup/project.git",
    ONEDEV_PROJECT_ID = "20",
    ONEDEV_PROJECT_PATH = "",
    ONEDEV_ISSUE_STATE = "Open",
    ONEDEV_CURL_INSECURE = "1"
  )

  cfg <- od_get_config()

  expect_equal(cfg$host, "https://git.example.test")
  expect_equal(cfg$api_base_url, "https://git.example.test/~api")
  expect_equal(cfg$token, "api-token")
  expect_equal(cfg$project_id, "20")
  expect_equal(cfg$project_path, "group/subgroup/project")
  expect_equal(cfg$default_issue_state, "Open")
  expect_true(isTRUE(cfg$insecure_ssl))
})
```

### Beispiel: UI-Nummer-Auflösung (mockery)

``` r

test_that("od_resolve_issue_id uses UI number query with project path", {
  skip_if_not_installed("mockery")
  mockery::stub(od_resolve_issue_id, "od_resolve_project_path", function(conn = NULL) {
    "my-project"
  })
  mockery::stub(od_resolve_issue_id, "od_query_issues", function(query, count, offset, conn = NULL) {
    expect_equal(query, '"Number" is "my-project#145"')
    list(list(id = 283, number = 145))
  })

  issue_id <- od_resolve_issue_id("#145", conn = list(host = "https://git.example.test"))
  expect_equal(issue_id, "283")
})
```

### Integrationstests (gated)

``` r

test_that("od_get_issue live", {
  skip_if(Sys.getenv("ONEDEV_RUN_LIVE_TESTS") != "1")
  skip_if_not(nzchar(Sys.getenv("ONEDEV_API_TOKEN")))
  issue <- od_get_issue(1)
  expect_true(!is.null(issue$title))
})
```

### CI (Entwurf; Ist: `.github/workflows/R-CMD-check.yaml`, `pkgdown.yaml`)

``` yaml
# .github/workflows/R-CMD-check.yaml
on: [push, pull_request]
jobs:
  R-CMD-check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: r-lib/actions/setup-r@v2
      - run: R CMD check .
```

Optional: separater Job `live-tests` mit Repository-Secrets
(`ONEDEV_HOST`, `ONEDEV_API_TOKEN`, `ONEDEV_PROJECT_PATH`).

------------------------------------------------------------------------

## 15. Zukünftige API-Abdeckung

Priorisiert nach OneDev `~help/api` Ressourcen:

| Ressource          | Priorität | geplante Funktionen   |
|--------------------|-----------|-----------------------|
| **Issues**         | P0        | MVP                   |
| **Projects**       | P0        | resolve id/path, list |
| **Iterations**     | P1        | list, add to issue    |
| **Issue Fields**   | P1        | get, set              |
| **Issue Comments** | P2        | list, create          |
| **Builds**         | P2        | query, get, promote   |
| **Pull Requests**  | P3        | list, merge, comments |
| **Users / Groups** | P3        | lookup                |
| **Attachments**    | P3        | upload/download       |

### Low-level Escape Hatch

``` r

od_request(
  method = "GET",
  endpoint = "/projects/42/iterations",
  conn = conn
)
```

### OneDev API-Ressourcen (Referenz)

Typische Endpunkte laut Installations-Doku:

| Operation        | Methode | Endpunkt                              |
|------------------|---------|---------------------------------------|
| Query Issues     | GET     | `/issues`                             |
| Get Issue        | GET     | `/issues/{issueId}`                   |
| Create Issue     | POST    | `/issues`                             |
| Set Title        | POST    | `/issues/{issueId}/title`             |
| Set Description  | POST    | `/issues/{issueId}/description`       |
| Set Fields       | POST    | `/issues/{issueId}/fields`            |
| State Transition | POST    | `/issues/{issueId}/state-transitions` |
| Get Project      | GET     | `/projects/{projectId}`               |
| Get Project Id   | GET     | `/projects/ids/{path}`                |
| Query Projects   | GET     | `/projects`                           |
| Query Iterations | GET     | `/projects/{projectId}/iterations`    |
| Query Builds     | GET     | `/builds`                             |
| Get Build        | GET     | `/builds/{buildId}`                   |

Vollständige Liste: `https://<ONEDEV_HOST>/~help/api`

------------------------------------------------------------------------

## 16. Referenzen & Links

### Extern

| Ressource | URL |
|----|----|
| OneDev REST API (allgemein) | <https://docs.onedev.io/restful-api> |
| OneDev Concepts | <https://docs.onedev.io/concepts> |
| API-Hilfe (pro Instanz) | `https://<ONEDEV_HOST>/~help/api` |
| **tod** (OneDev CLI — Referenz für API-Nutzung, Refs, Query-DSL) | <https://github.com/theonedev/tod> |
| tod CLI-Referenz | <https://github.com/theonedev/tod/blob/main/cli.md> |
| gitlabr (R-Paket-Referenzarchitektur, GitLab → R) | <https://thinkr-open.github.io/gitlabr/> |
| gitlabr GitHub | <https://github.com/ThinkR-open/gitlabr> |
| httr2 | <https://httr2.r-lib.org/> |
| usethis | <https://usethis.r-lib.org/> |
| testthat | <https://testthat.r-lib.org/> |

### Projekt-Artefakte (dieses Repo)

| Artefakt            | Pfad                    |
|---------------------|-------------------------|
| Diese Spec          | `project_plan.md`       |
| Paket-Quellcode     | `R/*.R`                 |
| Tests               | `tests/testthat/*.R`    |
| Vignetten           | `vignettes/*.Rmd`       |
| Env-Vorlage         | `.env.example`          |
| Roadmap / Changelog | `ROADMAP.md`, `NEWS.md` |
| Live-Tests          | `LIVE-TESTS.md`         |

------------------------------------------------------------------------

## 17. Risiken & offene Fragen

| Risiko | Mitigation |
|----|----|
| OneDev API ändert Payload-Formate zwischen Versionen | `.od_request_with_variants()`; Versionshinweis in README |
| Custom Fields installationsabhängig | Kein festes Schema; `fields` als named list |
| Bearer vs Basic Auth | Beide unterstützen; Bearer als Default, Basic als Option |
| Dokumentierte Payload-Formen weichen von echten Installationen ab (z. B. Kommentar-HTTP-500) | Live-Tests gated, Probe gegen Ziel-Instanz, Befunde in §10 |
| Doku/Spec driftet vom Code | Code ist maßgeblich; Spec bei jedem Minor-Release gegen `NAMESPACE`/`NEWS.md` abgleichen |
| Kleine Community | Gute Doku, pkgdown, klare Vignetten |
| Self-signed TLS in internen Setups | `ONEDEV_CURL_INSECURE` dokumentieren, nicht empfehlen |

### Entschiedene Fragen (vormals offen)

1.  **GitHub-Org:** persönliches Repo unter `alexseymer` (keine eigene
    Org).
2.  **Funktionspräfix:** `od_*` (analog `gl_*` in gitlabr).
3.  **Distribution:** nur GitHub + pkgdown auf GitHub Pages; kein CRAN,
    kein R-universe, keine weitere Registry (Entscheidung 2026-11-27).
4.  **Lizenz:** MIT.
5.  **Basic Auth:** unterstützt (seit 0.3.0).
6.  **Rückgabeformat:** Listen-Endpunkte liefern Tibbles
    (`options(onedevr.as_tibble = FALSE)` zum Abschalten); Einzelobjekte
    und Write-Helfer bleiben Listen.

### Offene Punkte

- Verifikation der Iterations- und Kommentar-Bodies gegen weitere
  OneDev-Versionen (bisher nur eine Ziel-Instanz).
- Repository-Secrets für den Workflow `live-tests` fehlen; die
  wöchentlichen Läufe brechen deshalb ab.

------------------------------------------------------------------------

## 18. Umsetzungs-Checkliste

Detaillierter Fortschritt: `ROADMAP.md`.

Phase 0: Plan, Repo, Lizenz (MIT), README

Phase 1: Issue-Core (Request, Config, Resolve, CRUD, Tests, Vignette)

Phase 2: Iterations, Fields,
[`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md)

Phase 3: Builds, Pull Requests

Phase 4: GitHub Release, pkgdown

Ergänzungen 0.3.0–0.5.2 (Tibbles, Basic Auth, Projects/Users, Jobs,
Packages, Hardening)

0.7.0: Review-Folgearbeit, Sicherheits-Härtung und Monitoring (PR \#17,
\#18, \#27, diese Version)

Distribution nur über GitHub (2026-11-27); kein CRAN, kein R-universe
