object fMain: TfMain
  Left = 0
  Top = 0
  BorderIcons = [biSystemMenu]
  BorderStyle = bsSingle
  Caption = 'fMain'
  ClientHeight = 375
  ClientWidth = 437
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'Tahoma'
  Font.Style = []
  Position = poDesigned
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  TextHeight = 13
  object Memo1: TMemo
    Left = 0
    Top = 8
    Width = 410
    Height = 208
    ScrollBars = ssBoth
    TabOrder = 0
  end
  object Button1: TButton
    Left = 32
    Top = 240
    Width = 97
    Height = 25
    Caption = 'Speech to Text'
    TabOrder = 1
    OnClick = Button1Click
  end
  object Button2: TButton
    Left = 326
    Top = 328
    Width = 75
    Height = 25
    Caption = 'TextToSpeech'
    TabOrder = 2
    OnClick = Button2Click
  end
  object Edit1: TEdit
    Left = 8
    Top = 293
    Width = 393
    Height = 21
    TabOrder = 3
    Text = #50504#45397#54616#49464#50836' '#44396#44544#51032' '#51020#49457#53580#49828#53944#51077#45768#45796'.'
  end
  object MediaPlayer1: TMediaPlayer
    Left = 8
    Top = 320
    Width = 253
    Height = 30
    DoubleBuffered = True
    Visible = False
    ParentDoubleBuffered = False
    TabOrder = 4
  end
end
