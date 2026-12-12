# 안내서 수정하기

1. Windows는 [windows-guide.html](windows-guide.html)에서 수정하고, 파일 맨 위의 Chrome 명령으로 윈도우용 PDF를 다시 만듭니다. 맥용 본문은 [mac-pages.html](mac-pages.html), 통합본의 첫 쪽은 [combined-start.html](combined-start.html)에서 수정합니다.
2. 어느 쪽을 수정해도 저장소 루트에서 `python3 docs/src/build-guides.py`를 실행합니다. Windows에서는 `py -3 docs/src/build-guides.py`를 사용해도 됩니다. Python 3과 Chrome이 필요합니다. Chrome을 다른 곳에 설치했다면 `CHROME` 환경 변수로 실행 파일 경로를 지정하세요.
3. 이 명령은 Windows 원본의 공통 서식과 Claude 요청 문장을 읽고 [추가 서식](guides.css)을 적용해 맥용 3쪽과 통합 5쪽을 만듭니다. 통합본 2~3쪽은 맥용, 4~5쪽은 윈도우용 안내서에서 가져옵니다. Windows 원본 HTML과 PDF는 수정하지 않습니다.
4. 배포 전에는 PDF에서 요청 문장을 복사해 저장소 첫 화면과 대조하세요. 화면 표시 번호와 버튼 위치, 하단의 쪽 번호, 통합본의 이동 링크도 확인하세요. 캡처에는 얼굴, 계정, 개인 경로가 없어야 합니다.
