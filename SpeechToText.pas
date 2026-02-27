unit SpeechToText;

interface

uses
  System.SysUtils, System.Classes, System.JSON, System.NetEncoding,
  REST.Client, REST.Types, REST.Json, IPPeerClient;

type
  TGoogleSpeechToText = class
  public
    class function Recognize(const ApiKey, AudioFilePath: string;
      SampleRate: Integer = 16000;
      LanguageCode: string = 'Ko-kr'): string;
  end;

implementation

{ TGoogleSpeechToText }

class function TGoogleSpeechToText.Recognize(const ApiKey, AudioFilePath: string;
  SampleRate: Integer; LanguageCode: string): string;
var
  LClient: TRESTClient;
  LRequest: TRESTRequest;
  LResponse: TRESTResponse;
  LJsonToSend, LConfigObj, LAudioObj: TJSONObject;
  LResponseJson: TJSONObject;
  LResultsArray: TJSONArray;
  LAlternativesArray: TJSONArray;
  LReqResult: TJSONObject;
  LFileStream: TMemoryStream;
  LBase64Audio: string;
begin
  Result := '';

  if not FileExists(AudioFilePath) then
    raise Exception.Create('Audio file not found: ' + AudioFilePath);
  LFileStream := TMemoryStream.Create;
  try
    LFileStream.LoadFromFile(AudioFilePath);
    LFileStream.Position := 0;
    LBase64Audio := TNetEncoding.Base64.EncodeBytesToString(LFileStream.Memory, LFileStream.Size);
    LBase64Audio := StringReplace(LBase64Audio, sLineBreak, '', [rfReplaceAll]);
  finally
    LFileStream.Free;
  end;
 LJsonToSend := TJSONObject.Create;
  try
    // Config
    LConfigObj := TJSONObject.Create;
    LConfigObj.AddPair('encoding', 'LINEAR16');
    LConfigObj.AddPair('sampleRateHertz', TJSONNumber.Create(SampleRate));
    LConfigObj.AddPair('languageCode', LanguageCode);
    LJsonToSend.AddPair('config', LConfigObj);
    // Audio
    LAudioObj := TJSONObject.Create;
    LAudioObj.AddPair('content', LBase64Audio);
    LJsonToSend.AddPair('audio', LAudioObj);

    LClient := TRESTClient.Create(nil);
    LRequest := TRESTRequest.Create(nil);
    LResponse := TRESTResponse.Create(nil);
    try
      LClient.BaseURL := 'https://speech.googleapis.com/v1/speech:recognize';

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
          if Assigned(LResponseJson) then
          begin
            LResultsArray := LResponseJson.GetValue('results') as TJSONArray;
            if Assigned(LResultsArray) and (LResultsArray.Count > 0) then
            begin
              LReqResult := LResultsArray.Items[0] as TJSONObject;
              LAlternativesArray := LReqResult.GetValue('alternatives') as TJSONArray;
              if Assigned(LAlternativesArray) and (LAlternativesArray.Count > 0) then
              begin
                Result := (LAlternativesArray.Items[0] as TJSONObject).GetValue('transcript').Value;
              end;
            end;
          end;
        finally
          LResponseJson.Free;
        end;
      end
      else
      begin
        raise Exception.Create('API Error: ' + LResponse.StatusText + ' - ' + LResponse.Content);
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
