# M321_Basic_Setup

## Schnittstellen

| Schnittstelle | Beschreibung | Provider | Consumer |
| --- | --- | --- | --- |
| Hello-Service (REST/HTTP) | [service-java/openapi.yaml](service-java/openapi.yaml) | service-java/HelloServer.java | client-delphi/HelloClient.dpr |

Die OpenAPI-Beschreibung ist die verbindliche Vertragsgrundlage. Aenderungen an
Endpoints, Parametern oder Response-Feldern werden zuerst dort nachgefuehrt;
Provider und Consumer richten sich danach.