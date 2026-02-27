program Google_Stt_Tts;

uses
  Vcl.Forms,
  uMain in 'uMain.pas' {fMain},
  TextToSpeech in 'TextToSpeech.pas',
  SpeechToText in 'SpeechToText.pas',
  VoiceDisplayApi in 'VoiceDisplayApi.pas',
  MicVadRecorder in 'MicVadRecorder.pas';

{$R *.res}

begin
  Application.Initialize;
  ReportMemoryLeaksOnShutdown := True;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TfMain, fMain);
  Application.Run;
end.
