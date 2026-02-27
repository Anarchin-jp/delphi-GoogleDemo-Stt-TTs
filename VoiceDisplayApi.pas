unit VoiceDisplayApi;

interface

uses
  System.SysUtils, System.Classes, System.JSON, REST.Client, REST.Types, REST.Json, System.Generics.Collections;

type
  TVoiceDisplayResult = record
    Status: Boolean;
    Message: string;
    DataList: TArray<string>;
  end;

  TVoiceQnaResult = record
    Status: Boolean;
    Message: string;
    Value: string;
  end;

  TVoiceDisplayClient = class
  private
    const
      DEFAULT_BASE_URL = 'https://localhost';
      TOKEN_POS_WEB = '482|Qm7KxP9dV2LFaRZtY3eWcN8hJBg6S5U0A1oM4rI';
  public
    class function GetDisplayList(const BaseURL: string = DEFAULT_BASE_URL): TVoiceDisplayResult;
    class function GetQnaAnswer(const Question: string; const BaseURL: string = DEFAULT_BASE_URL): TVoiceQnaResult;
  end;

implementation

{ TVoiceDisplayClient }

class function TVoiceDisplayClient.GetDisplayList(const BaseURL: string): TVoiceDisplayResult;
var
  LClient: TRESTClient;
  LRequest: TRESTRequest;
  LResponse: TRESTResponse;
  LJsonBody: TJSONObject;
  LResponseJson: TJSONObject;
  LListArray: TJSONArray;
  LItem: TJSONValue;
  IApiUrl: string;
  I: Integer;
begin
  Result.Status := False;
  Result.Message := '';
  SetLength(Result.DataList, 0);

  LClient := TRESTClient.Create(nil);
  LRequest := TRESTRequest.Create(nil);
  LResponse := TRESTResponse.Create(nil);
  LJsonBody := TJSONObject.Create;

  try
    LClient.BaseURL := BaseURL;
    LRequest.Client := LClient;
    LRequest.Response := LResponse;
    LRequest.Method := rmPOST;

    LRequest.AddParameter('X-Kubun', 'interpia', TRESTRequestParameterKind.pkHTTPHEADER);

    LRequest.Resource := 'api/assistant/voice/display';
//    LRequest.AddParameter('X-Access-Token',ansiString('482|Qm7KxP9dV2LFaRZtY3eWcN8hJBg6S5U0A1oM4rI'), TRESTRequestParameterKind.pkHTTPHEADER);
    LRequest.AddParameter('X-Access-Token', TOKEN_POS_WEB, TRESTRequestParameterKind.pkHTTPHEADER, [poDoNotEncode]);
    LRequest.AddParameter('X-Device', 'pos', TRESTRequestParameterKind.pkHTTPHEADER);

    LJsonBody.AddPair('acc_cd', TJSONNumber.Create(101));
    LRequest.AddBody(LJsonBody.ToString, TRESTContentType.ctAPPLICATION_JSON);

    try
      LRequest.Execute;
    except
      on E: Exception do
      begin
        Result.Message := 'Exception: ' + E.Message;
        Exit;
      end;
    end;

    if LResponse.StatusCode = 200 then
    begin
      LResponseJson := TJSONObject.ParseJSONValue(LResponse.Content) as TJSONObject;
      try
        if Assigned(LResponseJson) then
        begin
          if LResponseJson.TryGetValue<Boolean>('status', Result.Status) and Result.Status then
          begin
             LResponseJson.TryGetValue<string>('message', Result.Message);

             LListArray := LResponseJson.GetValue('list') as TJSONArray;
             if Assigned(LListArray) then
             begin
               SetLength(Result.DataList, LListArray.Count);
               for I := 0 to LListArray.Count - 1 do
               begin
                 LItem := LListArray.Items[I];
                 Result.DataList[I] := LItem.Value;
               end;
             end;
          end
          else
          begin
            Result.Status := False;
            LResponseJson.TryGetValue<string>('message', Result.Message);
            if Result.Message = '' then Result.Message := 'API reported failure status.';
          end;
        end
        else
        begin
          Result.Message := 'Invalid JSON response';
        end;
      finally
        LResponseJson.Free;
      end;
    end
    else
    begin
      Result.Message := 'HTTP Error: ' + LResponse.StatusText + ' (' + LResponse.StatusCode.ToString + ')';
    end;

  finally
    LClient.Free;
    LRequest.Free;
    LResponse.Free;
    LJsonBody.Free;
  end;
end;

class function TVoiceDisplayClient.GetQnaAnswer(const Question: string; const BaseURL: string): TVoiceQnaResult;
var
  LClient: TRESTClient;
  LRequest: TRESTRequest;
  LResponse: TRESTResponse;
  LJsonBody: TJSONObject;
  LResponseJson: TJSONObject;
begin
  // 초기화
  Result.Status := False;
  Result.Message := '';
  Result.Value := '';

  LClient := TRESTClient.Create(nil);
  LRequest := TRESTRequest.Create(nil);
  LResponse := TRESTResponse.Create(nil);
  LJsonBody := TJSONObject.Create;

  try
    LClient.BaseURL := BaseURL;
    LRequest.Client := LClient;
    LRequest.Response := LResponse;
    LRequest.Method := rmPOST;

    LRequest.AddParameter('X-Kubun', 'interpia', TRESTRequestParameterKind.pkHTTPHEADER);

    LRequest.Resource := 'api/assistant/voice/qna';
    // Header
    LRequest.AddParameter('X-Access-Token', TOKEN_POS_WEB, TRESTRequestParameterKind.pkHTTPHEADER, [poDoNotEncode]);
    LRequest.AddParameter('X-Device', 'pos', TRESTRequestParameterKind.pkHTTPHEADER);

    LJsonBody.AddPair('acc_cd', TJSONNumber.Create(101));
    LJsonBody.AddPair('question', Question);
    LRequest.AddBody(LJsonBody.ToString, TRESTContentType.ctAPPLICATION_JSON);

    try
      LRequest.Execute;
    except
      on E: Exception do
      begin
        Result.Message := 'Exception: ' + E.Message;
        Exit;
      end;
    end;

    if LResponse.StatusCode = 200 then
    begin
      LResponseJson := TJSONObject.ParseJSONValue(LResponse.Content) as TJSONObject;
      try
        if Assigned(LResponseJson) then
        begin
          if LResponseJson.TryGetValue<Boolean>('status', Result.Status) and Result.Status then
          begin
             LResponseJson.TryGetValue<string>('message', Result.Message);
             LResponseJson.TryGetValue<string>('value', Result.Value);
          end
          else
          begin
            Result.Status := False;
            LResponseJson.TryGetValue<string>('message', Result.Message);
            if Result.Message = '' then Result.Message := 'API reported failure status.';
          end;
        end
        else
        begin
          Result.Message := 'Invalid JSON response';
        end;
      finally
        LResponseJson.Free;
      end;
    end
    else
    begin
      Result.Message := 'HTTP Error: ' + LResponse.StatusText + ' (' + LResponse.StatusCode.ToString + ')';
    end;

  finally
    LClient.Free;
    LRequest.Free;
    LResponse.Free;
    LJsonBody.Free;
  end;
end;

end.

