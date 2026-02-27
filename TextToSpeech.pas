unit TextToSpeech;

interface

uses
  System.SysUtils, System.Classes, System.JSON, System.NetEncoding,
  REST.Client, REST.Types, REST.Json, IPPeerClient;

function GoogleTextToSpeech(const ApiKey, Text, OutputFileName: string;
                            LanguageCode: string = 'Ko-kr';
                            SayVoice: string = 'Ko-kr-Neural2-B'): Boolean;

implementation

function GoogleTextToSpeech(const ApiKey, Text, OutputFileName: string; LanguageCode: string;  SayVoice: string): Boolean;
var
  LClient: TRESTClient;
  LRequest: TRESTRequest;
  LResponse: TRESTResponse;
  LJsonToSend, LInputObj, LVoiceObj, LAudioConfigObj: TJSONObject;
  LResponseJson: TJSONObject;
  LBase64Audio: string;
  LAudioBytes: TBytes;
  LFileStream: TFileStream;
begin
  Result := False;
  LJsonToSend := TJSONObject.Create;
  try
    LInputObj := TJSONObject.Create;
    LInputObj.AddPair('text', Text);
    LJsonToSend.AddPair('input', LInputObj);

    LVoiceObj := TJSONObject.Create;
    LVoiceObj.AddPair('languageCode', LanguageCode);
    LVoiceObj.AddPair('name', SayVoice);
    //LVoiceObj.AddPair('ssmlGender', 'FEMALE');
    LJsonToSend.AddPair('voice', LVoiceObj);

    LAudioConfigObj := TJSONObject.Create;
    LAudioConfigObj.AddPair('audioEncoding', 'MP3');
    LJsonToSend.AddPair('audioConfig', LAudioConfigObj);

    LClient := TRESTClient.Create(nil);
    LRequest := TRESTRequest.Create(nil);
    LResponse := TRESTResponse.Create(nil);
    try
      LClient.BaseURL := 'https://texttospeech.googleapis.com/v1/text:synthesize';

      LRequest.Client := LClient;
      LRequest.Response := LResponse;
      LRequest.Method := rmPOST;

      LRequest.AddParameter('key', ApiKey, TRESTRequestParameterKind.pkQUERY);

      LRequest.AddBody(LJsonToSend.ToString, TRESTContentType.ctAPPLICATION_JSON);

      LRequest.Execute;

      if LResponse.StatusCode = 200 then
      begin
        LResponseJson := TJSONObject.ParseJSONValue(LResponse.Content) as TJSONObject;
        try
          if Assigned(LResponseJson) and LResponseJson.TryGetValue('audioContent', LBase64Audio) then
          begin
            LAudioBytes := TNetEncoding.Base64.DecodeStringToBytes(LBase64Audio);
            LFileStream := TFileStream.Create(OutputFileName, fmCreate);
            try
              LFileStream.WriteBuffer(LAudioBytes[0], Length(LAudioBytes));
              Result := True;
            finally
              LFileStream.Free;
            end;
          end;
        finally
          LResponseJson.Free;
        end;
      end
      else
      begin
        Writeln('Error: ' + LResponse.StatusText);
        Writeln(LResponse.Content);
      end;

    finally
      LClient.Free;
      LRequest.Free;
      LResponse.Free;
    end;

  finally
    LJsonToSend.Free;
  end;
end;

end.

