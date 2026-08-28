program HelloClient;

{ Delphi-Client fuer das Hello-World-Setup (Modul M321, verteilte Systeme).

  Der Client ist ein eigenstaendiger Prozess und kennt den Service nur ueber
  dessen HTTP-Adresse. Er ruft GET /hello auf, liest die JSON-Antwort und gibt
  sie auf der Konsole aus.

  Schnittstellenbeschreibung (verbindlich): ../service-java/openapi.yaml
  Bei Aenderungen am Response-Format (Felder, Typen, Endpoints) ist zuerst
  die openapi.yaml anzupassen; dieser Client muss ihr folgen.

  Aufruf:  HelloClient.exe [Name] [BaseUrl]
  Beispiel: HelloClient.exe Levin http://localhost:8080 }

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  System.JSON,
  System.NetEncoding,
  System.NetConsts,
  System.Net.HttpClient,
  System.Net.URLClient;

const
  DefaultBaseUrl = 'http://localhost:8080';
  DefaultName    = 'World';

type
  THelloResponse = record
    Message: string;
    Service: string;
    Timestamp: string;
  end;

{ Baut die Ziel-URL inkl. korrekt kodiertem Query-Parameter. }
function BuildUrl(const ABaseUrl, AName: string): string;
begin
  Result := ABaseUrl.TrimRight(['/']) + '/hello?name=' + TNetEncoding.URL.Encode(AName);
end;

{ Liest einen String-Wert aus dem JSON-Objekt, ohne bei fehlendem Feld zu scheitern. }
function ReadString(const AObject: TJSONObject; const AKey, ADefault: string): string;
begin
  if not AObject.TryGetValue<string>(AKey, Result) then
    Result := ADefault;
end;

function ParseResponse(const AJson: string): THelloResponse;
var
  Value: TJSONValue;
begin
  Value := TJSONObject.ParseJSONValue(AJson);
  if not (Value is TJSONObject) then
  begin
    Value.Free;
    raise Exception.Create('Antwort ist kein gueltiges JSON-Objekt: ' + AJson);
  end;

  try
    Result.Message   := ReadString(TJSONObject(Value), 'message', '(kein message-Feld)');
    Result.Service   := ReadString(TJSONObject(Value), 'service', '(unbekannt)');
    Result.Timestamp := ReadString(TJSONObject(Value), 'timestamp', '(unbekannt)');
  finally
    Value.Free;
  end;
end;

{ Fuehrt den eigentlichen Remote-Aufruf aus. }
function CallHelloService(const ABaseUrl, AName: string): THelloResponse;
var
  Client: THTTPClient;
  Response: IHTTPResponse;
  Url, Body: string;
begin
  Url := BuildUrl(ABaseUrl, AName);
  Writeln('--> GET ', Url);

  Client := THTTPClient.Create;
  try
    Client.ConnectionTimeout := 5000;
    Client.ResponseTimeout   := 5000;
    Client.Accept            := 'application/json';

    Response := Client.Get(Url);
    Body := Response.ContentAsString(TEncoding.UTF8);

    Writeln('<-- HTTP ', Response.StatusCode, ' ', Response.StatusText);

    if Response.StatusCode <> 200 then
      raise Exception.CreateFmt('Service antwortete mit HTTP %d: %s',
        [Response.StatusCode, Body]);

    Result := ParseResponse(Body);
  finally
    Client.Free;
  end;
end;

procedure Run;
var
  BaseUrl, Name: string;
  Hello: THelloResponse;
begin
  Name    := ParamStr(1);
  BaseUrl := ParamStr(2);
  if Name = '' then
    Name := DefaultName;
  if BaseUrl = '' then
    BaseUrl := DefaultBaseUrl;

  Writeln('=== Delphi Hello-World-Client (M321) ===');
  Writeln;

  Hello := CallHelloService(BaseUrl, Name);

  Writeln;
  Writeln('Nachricht : ', Hello.Message);
  Writeln('Service   : ', Hello.Service);
  Writeln('Zeitpunkt : ', Hello.Timestamp);
end;

begin
  try
    Run;
    ExitCode := 0;
  except
    on E: ENetHTTPClientException do
    begin
      Writeln;
      Writeln('FEHLER: Der Service ist nicht erreichbar.');
      Writeln('Details: ', E.Message);
      Writeln('Laeuft der Java-Service? (siehe README)');
      ExitCode := 2;
    end;
    on E: Exception do
    begin
      Writeln;
      Writeln('FEHLER (', E.ClassName, '): ', E.Message);
      ExitCode := 1;
    end;
  end;

  if FindCmdLineSwitch('wait', ['-', '/'], True) then
  begin
    Writeln;
    Writeln('Beliebige Taste zum Beenden ...');
    Readln;
  end;
end.
