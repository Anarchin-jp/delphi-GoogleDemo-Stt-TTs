unit uMain;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Vcl.MPlayer, TextToSpeech, SpeechToText, MicVadRecorder;

type
  TFMain = class(TForm)
    Memo1: TMemo;
    Button1: TButton;
    Button2: TButton;
    Edit1: TEdit;
    MediaPlayer1: TMediaPlayer;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure Button2Click(Sender: TObject);
  private
    { Private declarations }
    FVadRecorder: TMicVadRecorder;
    procedure OnVadStatus(Sender: TObject; Active: Boolean; Level: Integer);
    procedure OnRecFinished(Sender: TObject; const FilePath: string);
    procedure SendResult(SpeechText: String);
  public
    { Public declarations }
    FCalibratedThreshold: Integer;
    FCalibrationMaxLevel: Integer;
  end;

var
  fMain: TFMain;
const
  SavePath = 'voice.wav';
  GoogleApiKey = ''; // input google stt,tts Apikey

implementation

{$R *.dfm}

procedure TFMain.Button2Click(Sender: TObject);
var
  OutputFilePath: string;
begin
  OutputFilePath := 'output_speech.mp3';
  deletefile(OutputFilePath);
  if GoogleTextToSpeech(GoogleApiKey, Edit1.Text, OutputFilePath,'KO-kr', 'Ko-kr-Neural2-B') then
  begin
//    Memo1.Lines.Add('Ok ' + OutputFilePath);
    MediaPlayer1.Close;
    MediaPlayer1.FileName := OutputFilePath;
    MediaPlayer1.Open;
    MediaPlayer1.Play;
  end
  else
  begin
//    Memo1.Lines.Add('Error');
  end;

end;

procedure TFMain.FormCreate(Sender: TObject);
begin
  FVadRecorder := nil;
end;

procedure TFMain.FormDestroy(Sender: TObject);
begin
  if Assigned(FVadRecorder) then
  begin
    FVadRecorder.Stop;
    FVadRecorder.Free;
  end;
end;

procedure TFMain.Button1Click(Sender: TObject);
var
  TranscribedText: string;
begin
  if Assigned(FVadRecorder) then
  begin
    FVadRecorder.Stop;
    FVadRecorder.Free;
  end;
  FVadRecorder := TMicVadRecorder.Create;
  FVadRecorder.OnVadStatus := OnVadStatus;
  FVadRecorder.OnRecordingFinished := OnRecFinished;
  FVadRecorder.StartRecording('vad_output.wav', 2000, 1500);
  fMain.Memo1.Lines.Add('Recoding Start ..');
end;

procedure TFMain.SendResult(SpeechText: String);
begin
  //
end;

procedure TFMain.OnVadStatus(Sender: TObject; Active: Boolean; Level: Integer);
begin
  if Active then
    fMain.Caption := Format('Say... (Level: %d)', [Level])
  else
    fMain.Caption := Format('Wait... (Level: %d)', [Level]);
end;

procedure TFMain.OnRecFinished(Sender: TObject; const FilePath: string);
begin
  Memo1.Lines.Add('Recode End: ' + FilePath);
  FMain.Caption := 'Conversion...';

  TThread.CreateAnonymousThread(procedure
  var
    STTResult: string;

  begin
    try
      STTResult := TGoogleSpeechToText.Recognize(GoogleApiKey, FilePath, 16000, 'Ko-kr');

      TThread.Synchronize(nil, procedure
      begin
        if STTResult <> '' then
        begin
          Memo1.Lines.Add('Result Text: ' + STTResult);
          SendResult(STTResult);
        end
        else
        begin
          Memo1.Lines.Add('Not Voice recoding');
        end;

        FMain.Caption := 'Conversion End.';
      end);

    except
      on E: Exception do
      begin
        TThread.Synchronize(nil, procedure
        begin
          Memo1.Lines.Add('STT Error: ' + E.Message);
          FMain.Caption := 'Error.';
        end);
      end;
    end;

    TThread.Queue(nil, procedure
    begin
      if Assigned(FMain.FVadRecorder) then
      begin
        FMain.FVadRecorder.Free;
        FMain.FVadRecorder := nil;
      end;
    end);

  end).Start;
end;




end.
