"""저장소 루트에서 python3 docs/src/build-guides.py 실행. Python 3 및 Chrome 필요."""
import os
from pathlib import Path
import re
import shutil
import subprocess
from tempfile import TemporaryDirectory

SRC = Path(__file__).resolve().parent
DOCS = SRC.parent


def read(name):
    return (SRC / name).read_text(encoding="utf-8")


def chrome():
    for exe in (os.getenv("CHROME"), "google-chrome", "chromium",
                "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
                r"C:\Program Files\Google\Chrome\Application\chrome.exe"):
        if exe and shutil.which(exe):
            return exe
    raise RuntimeError("CHROME 환경 변수에 Chrome 실행 파일의 경로를 지정하세요.")


def render(platform):
    mac = platform == "Mac"
    body = read("guide.html").replace("{{effects}}", read(platform.lower() + "-guide.html"))
    # 두 PDF 모두 같은 사용 순서를 유지하고, 메뉴와 캡처는 해당 환경에 맞게 선택한다.
    parts = {
        "platform": platform,
        "edition": "Mac" if mac else "Windows x64 시험판",
        "key": "⌘" if mac else "Ctrl",
        "app": "<b>Premiere</b>" if mac else "",
        "import": "가져오기" if mac else "열기",
        "menu": "맥 화면 맨 위" if mac else "Premiere 창 맨 위",
        "platform_note": "Mac Premiere 화면" if mac else "공통 조작 · Mac 화면 예시",
        "panel_note": "Mac에서 열린 Velour 패널" if mac else "확장 패널이 열릴 때 · Mac 패널 예시",
        "native_note": "Mac" if mac else "Windows",
        "shortcut": "맥에서는 ⌘가 Command 키입니다." if mac else "확장명이 보이지 않으면 3쪽부터 따라 하세요.",
    }
    for key, value in parts.items():
        body = body.replace("{{" + key + "}}", value)
    if "{{" in body or body.count("<section ") != 4:
        raise ValueError("안내서 4쪽의 내용과 치환 항목을 확인하세요.")
    return body


def main():
    with TemporaryDirectory() as temp:
        folder = Path(temp)
        for platform in ("Mac", "Windows"):
            name = f"Velour-{platform}-KO"
            body = render(platform)
            for image in set(re.findall(r'<img src="([^"]+)"', body)):
                shutil.copyfile(SRC / image, folder / image)
            html = folder / (name + ".html")
            html.write_text(f'<!DOCTYPE html><html lang="ko"><head><meta charset="utf-8">'
                            f'<title>Velour 1.2 | {platform} 사용설명서</title>'
                            f'<style>{read("guides.css")}</style></head>'
                            f'<body class="{platform.lower()}">{body}</body></html>', encoding="utf-8")
            pdf = folder / (name + ".pdf")
            subprocess.run([chrome(), "--headless", "--no-pdf-header-footer", "--disable-extensions",
                            f"--user-data-dir={folder / 'profile'}", f"--print-to-pdf={pdf}", html.as_uri()],
                           check=True, timeout=60)
        for pdf in folder.glob("Velour-*-KO.pdf"):
            shutil.copyfile(pdf, DOCS / pdf.name)


if __name__ == "__main__":
    main()
