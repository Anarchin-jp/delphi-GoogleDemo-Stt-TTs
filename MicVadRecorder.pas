unit MicVadRecorder;

interface

uses
  Winapi.Windows, Winapi.MMSystem, System.SysUtils, System.Classes, System.Math, System.SyncObjs;

type
  TVadStatusEvent = procedure(Sender: TObject; Active: Boolean; Level: Integer) of object;
  TRecordingFinishedEvent = procedure(Sender: TObject; const FilePath: string) of object;

  TMicVadRecorder = class(TThread)
  private
    FWaveIn: HWAVEIN;
    FBuffer1, FBuffer2: TWaveHdr;
    FData1, FData2: PAnsiChar;
    FBufferSize: Integer;
    FPipe: TMemoryStream;

    FSampleRate: Integer;
    FVolumeThreshold: Integer;
    fsilenceCounter: Integer;
    FMaxSilence: Integer;
    FIsSpeaking: Boolean;

    FOnVadStatus: TVadStatusEvent;
    FOnRecordingFinished: TRecordingFinishedEvent;
    FWavFilePath: string;
    FStopSignal: TEvent;

    procedure ProcessBuffer(pHdr: PWaveHdr);
    procedure SaveToWavFile;
  protected
    procedure Execute; override;
  public
    constructor Create;
    destructor Destroy; override;

    procedure StartRecording(const OutputFile: string; Threshold: Integer = 5000; SilenceTimeout: Integer = 1500);

    procedure Stop;

    property OnVadStatus: TVadStatusEvent read FOnVadStatus write FOnVadStatus;
    property OnRecordingFinished: TRecordingFinishedEvent read FOnRecordingFinished write FOnRecordingFinished;
  end;

implementation

{ TMicVadRecorder }

constructor TMicVadRecorder.Create;
begin
  inherited Create(True); // Create Suspended
  FSampleRate := 16000;
  FBufferSize := FSampleRate * 2 div 10; // 100ms buffer (16bit mono) = 3200 bytes

  GetMem(FData1, FBufferSize);
  GetMem(FData2, FBufferSize);

  FPipe := TMemoryStream.Create;
  FStopSignal := TEvent.Create(nil, True, False, '');
end;

destructor TMicVadRecorder.Destroy;
begin
  Stop;
  FStopSignal.Free;
  FPipe.Free;
  FreeMem(FData1);
  FreeMem(FData2);
  inherited;
end;

procedure TMicVadRecorder.StartRecording(const OutputFile: string; Threshold, SilenceTimeout: Integer);
begin
  if not Suspended then Exit;

  FWavFilePath := OutputFile;
  FVolumeThreshold := Threshold;
  FMaxSilence := SilenceTimeout;

  FPipe.Clear;
  fsilenceCounter := 0;
  FIsSpeaking := False;
  FStopSignal.ResetEvent;

  inherited Start; // TThread.Start 호출
end;

procedure TMicVadRecorder.Stop;
begin
  if not Suspended then
  begin
    FStopSignal.SetEvent;
    WaitFor;
  end;
end;

procedure TMicVadRecorder.ProcessBuffer(pHdr: PWaveHdr);
var
  i: Integer;
  Sample: SmallInt;
  MaxLevel: Integer;
  Samples: PSmallInt;
  SampleCount: Integer;
begin
  MaxLevel := 0;
  Samples := PSmallInt(pHdr.lpData);
  SampleCount := pHdr.dwBytesRecorded div 2; // 16bit = 2bytes

  for i := 0 to SampleCount - 1 do
  begin
    Sample := PSmallInt(PAnsiChar(Samples) + (i * 2))^;
    if Abs(Sample) > MaxLevel then
      MaxLevel := Abs(Sample);
  end;

  if MaxLevel > FVolumeThreshold then
  begin
    if not FIsSpeaking then FIsSpeaking := True;
    fsilenceCounter := 0;
  end
  else
  begin
    if FIsSpeaking then
    begin

      Inc(fsilenceCounter, 100);

      if fsilenceCounter >= FMaxSilence then
      begin
        FStopSignal.SetEvent;
      end;
    end
    else
    begin

    end;
  end;

  if Assigned(FOnVadStatus) then
  begin
    Synchronize(procedure
    begin
      FOnVadStatus(Self, FIsSpeaking, MaxLevel);
    end);
  end;

  if pHdr.dwBytesRecorded > 0 then
    FPipe.Write(pHdr.lpData^, pHdr.dwBytesRecorded);
end;

procedure TMicVadRecorder.Execute;
var
  Format: TWaveFormatEx;
  Msg: TMsg;
  ActiveBuffer: PWaveHdr;
  Res: MMRESULT;
begin
  FillChar(Format, SizeOf(Format), 0);
  Format.wFormatTag := WAVE_FORMAT_PCM;
  Format.nChannels := 1;
  Format.nSamplesPerSec := FSampleRate;
  Format.wBitsPerSample := 16;
  Format.nBlockAlign := Format.nChannels * (Format.wBitsPerSample div 8);
  Format.nAvgBytesPerSec := Format.nSamplesPerSec * Format.nBlockAlign;
  Format.cbSize := 0;

  if waveInOpen(@FWaveIn, WAVE_MAPPER, @Format, ThreadID, 0, CALLBACK_THREAD) <> MMSYSERR_NOERROR then
    Exit;

  FillChar(FBuffer1, SizeOf(FBuffer1), 0);
  FBuffer1.lpData := FData1;
  FBuffer1.dwBufferLength := FBufferSize;
  waveInPrepareHeader(FWaveIn, @FBuffer1, SizeOf(TWaveHdr));
  waveInAddBuffer(FWaveIn, @FBuffer1, SizeOf(TWaveHdr));

  FillChar(FBuffer2, SizeOf(FBuffer2), 0);
  FBuffer2.lpData := FData2;
  FBuffer2.dwBufferLength := FBufferSize;
  waveInPrepareHeader(FWaveIn, @FBuffer2, SizeOf(TWaveHdr));
  waveInAddBuffer(FWaveIn, @FBuffer2, SizeOf(TWaveHdr));

  waveInStart(FWaveIn);

  while (not Terminated) and (FStopSignal.WaitFor(0) <> wrSignaled) do
  begin
    if PeekMessage(Msg, 0, 0, 0, PM_REMOVE) then
    begin
      if Msg.message = MM_WIM_DATA then
      begin
        ActiveBuffer := PWaveHdr(Msg.lParam);

        ProcessBuffer(ActiveBuffer);

        if FStopSignal.WaitFor(0) <> wrSignaled then
        begin
          waveInAddBuffer(FWaveIn, ActiveBuffer, SizeOf(TWaveHdr));
        end;
      end;
    end
    else
      Sleep(1);
  end;

  waveInStop(FWaveIn);
  waveInReset(FWaveIn);

  waveInUnprepareHeader(FWaveIn, @FBuffer1, SizeOf(TWaveHdr));
  waveInUnprepareHeader(FWaveIn, @FBuffer2, SizeOf(TWaveHdr));
  waveInClose(FWaveIn);

  Synchronize(SaveToWavFile);
end;

procedure TMicVadRecorder.SaveToWavFile;
var
  WavHeader: record
    RIFF: array[0..3] of AnsiChar;
    ChunkSize: Integer;
    WAVE: array[0..3] of AnsiChar;
    fmt: array[0..3] of AnsiChar;
    Subchunk1Size: Integer;
    AudioFormat: Word;
    NumChannels: Word;
    SampleRate: Cardinal;
    ByteRate: Cardinal;
    BlockAlign: Word;
    BitsPerSample: Word;
    data: array[0..3] of AnsiChar;
    Subchunk2Size: Integer;
  end;
  FileStream: TFileStream;
begin
  if FPipe.Size = 0 then Exit;

  try
    FileStream := TFileStream.Create(FWavFilePath, fmCreate);
    try
      WavHeader.RIFF := 'RIFF';
      WavHeader.ChunkSize := 36 + FPipe.Size;
      WavHeader.WAVE := 'WAVE';
      WavHeader.fmt := 'fmt ';
      WavHeader.Subchunk1Size := 16;
      WavHeader.AudioFormat := 1; // PCM
      WavHeader.NumChannels := 1; // Mono
      WavHeader.SampleRate := FSampleRate;
      WavHeader.BitsPerSample := 16;
      WavHeader.ByteRate := FSampleRate * 1 * 16 div 8;
      WavHeader.BlockAlign := 1 * 16 div 8;
      WavHeader.data := 'data';
      WavHeader.Subchunk2Size := FPipe.Size;

      FileStream.Write(WavHeader, SizeOf(WavHeader));

      FPipe.Position := 0;
      FileStream.CopyFrom(FPipe, FPipe.Size);
    finally
      FileStream.Free;
    end;

    if Assigned(FOnRecordingFinished) then
      FOnRecordingFinished(Self, FWavFilePath);

  except
    on E: Exception do

      ;
  end;
end;

end.

