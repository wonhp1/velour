# Velour 1.2 · Windows에서 시작하기

**Windows PC의 Claude 앱에서 코드 모드를 열고 아래 문장만 보내세요.** 이 컴퓨터에서 작업하는 로컬 모드를 선택하세요.

```text
https://github.com/wonhp1/velour-windows 내려받고 CLAUDE.md를 읽어줘. 벨루어 설치부터 Premiere에서 한국어 피부 보정과 내보내기 테스트까지 진행해줘.
```

이미 이 폴더를 Claude Code로 열었다면 **“벨루어 설치하고 테스트해줘”** 라고 하세요.

- **사용 환경** · Intel 또는 AMD x64 Windows 10·11, 편집 화면까지 열리는 Windows용 Premiere Pro 2022 이상. Windows ARM은 이 시험판의 대상이 아닙니다.
- **설치 파일** · Claude가 GitHub 로그인 없이 [윈도우 시험판 원본 ZIP](https://github.com/wonhp1/velour-windows/releases/download/v1.2.0/Velour-1.2.0-Windows-trial.zip)을 자동으로 받습니다. 직접 내려받았다면 압축을 풀지 말고 다운로드 폴더에 두세요.
- **직접 할 일** · 작업을 저장하고 필요할 때 Adobe 로그인과 Windows 관리자 승인을 직접 합니다. 비밀번호나 인증 코드를 채팅에 쓰지 마세요.
- **처음 보정할 영상** · 정면 얼굴이 잘 보이는 짧은 클립을 PC에 준비하세요. 테스트 파일과 결과는 사용자의 PC에 둡니다.

[한 장짜리 한국어 PDF 보기](docs/Velour-Windows-KO.pdf)

## 설치 확인

Claude가 먼저 환경을 확인하고 ZIP과 내부 파일 11개의 SHA-256을 대조합니다. 파일이 다르면 덮어쓰지 않습니다. 설치 도구는 기존 Velour와 AI Retouch를 제거하거나 보안 설정을 바꾸지 않습니다. 원본 ZIP의 배치 파일을 따로 실행할 필요가 없습니다.

1. Premiere에서 영상 클립을 한 개 선택합니다.
2. **창 > 확장 또는 확장명 > Velour > Velour 넣기**를 선택합니다. 서명 없는 패널이 보이지 않으면 **창 > 효과**에서 Velour를 찾아 클립에 끌어 놓습니다.
3. **창 > 효과 컨트롤**에서 ‘피부 매끄럽게’가 실제로 바뀌는지 확인합니다. ‘인식 영역 보기’를 꺼야 영상 위에 색과 점이 남지 않습니다.

## 무엇을 확인했나요?

| 항목 | 확인 범위 |
| --- | --- |
| Mac 한국어 Premiere | 샘플에 피부 보정, 저장 후 다시 열기, 영상과 소리 내보내기 확인 |
| Parallels Windows 11 ARM | 별도 진단 환경에서 효과와 모델로 90프레임 처리. Premiere는 GPU 호환성 경고와 기기 활성화 제한으로 편집 화면에 진입하지 못함 |
| 실제 Windows x64 Premiere | 이 저장소로 진행할 현장 테스트. 파일 복사만으로 성공 처리하지 않음 |
| [Windows 자동 검사](https://github.com/wonhp1/velour-windows/actions/workflows/windows.yml) | 테스트 파일로 재설치와 충돌 방지를 검사. 수동 실행 시 공개 원본의 다운로드와 압축 해제, 파일 해시도 검사. Adobe 앱이나 시험판은 실행하지 않음 |

[Claude 작업 순서](CLAUDE.md) · [설치 파일 목록과 해시](checksums.json) · [Claude Code의 프로젝트 안내 파일](https://code.claude.com/docs/en/memory) · [Adobe Windows ARM 확장 지원 안내](https://helpx.adobe.com/creative-cloud/apps/integration-with-other-apps/manage-plugins/winarm-support-for-uxp-plugins.html)
