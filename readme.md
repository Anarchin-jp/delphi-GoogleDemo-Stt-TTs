안녕하세요.
 델파이로 구글 SpeechToText, TextToSpeech 를 구현해 보았습니다.

 기본적으로 구현된 파일은

 1. SpeechToText.pas - 구글의 SpeechToText API 를 호출하는 유닛
 2. TextToSpeech.pas - 구글의 TextToSpeech API 를 호출하는 유닛
 3. VoiceDisplayApi.pas - 음성의 종료를 감지하는 유닛
 4. uMain.pas - 메인 폼
 5. hbGoogleDemo.dpr - 프로젝트 파일

 입니다.

 먼저 사용하시기 위해서는 구글의 stt와 tts api를 사용하기 위한 인증키를 발급받아야 합니다.

uMain.pas 파일의

 GoogleApiKey = ''; // input google stt,tts Apikey

 에 인증키를 넣으시면 됩니다.

 호출함수는

 TGoogleSpeechToText.Recognize(GoogleApiKey, FilePath, 16000, 'Ko-kr');
 입니다. 16000은 샘플링 레이트입니다.
 ko-kr은 한국어입니다. 다른 국가의 음성 인식을 위해서는 이곳에 언어 코드를 넣으시면 됩니다.

 GoogleTextToSpeech(GoogleApiKey, Edit1.Text, OutputFilePath,'KO-kr', 'Ko-kr-Neural2-B')
이것도 마찬가지로 KO-kr은 한국어입니다. Ko-kr-Neural2-B는 한국어 여성 보이스입니다. 다른 보이스를 사용하시려면 이곳에 보이스 코드를 넣으시면 됩니다.
OutputFilePath 에 mp3파일로 저장됩니다.

 1.
