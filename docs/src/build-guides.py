"""저장소 루트에서 python3 docs/src/build-guides.py 실행. Python 3 및 Chrome 필요.

Windows 원본은 그대로 두고 맥용 3쪽과 공통 설치 페이지를 넣은 통합 5쪽을 만든다.
"""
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


def sections(source):
    pages = re.findall(r"<section\b.*?</section>", source, re.S)
    if len(pages) != 3 or not all(f"{i} / 3" in page for i, page in enumerate(pages, 1)):
        raise ValueError("각 안내서의 설치, 효과, 보정 3쪽과 쪽 번호를 확인하세요.")
    return pages


def combined_parts(pages, platform, start):
    for i, page in enumerate(pages[1:], start):
        if i == start:
            page = page.replace("<section ", f'<section id="{platform.lower()}" ', 1)
        if platform == "Windows":
            page = page.replace("Velour 1.2&nbsp;", "Velour 1.2&nbsp;&nbsp;/&nbsp;&nbsp;Windows&nbsp;", 1)
        page = page.replace(f"{i - start + 2} / 3", f"{i} / 5")
        yield page.replace('<span class="right">', '<a class="home" href="#start">첫 쪽으로</a><span class="right">')


def chrome():
    for exe in (os.getenv("CHROME"), "google-chrome", "chromium",
                "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
                r"C:\Program Files\Google\Chrome\Application\chrome.exe"):
        if exe and shutil.which(exe):
            return exe
    raise RuntimeError("CHROME 환경 변수에 Chrome 실행 파일의 경로를 지정하세요.")


def main():
    windows = read("windows-guide.html")
    win = sections(windows)
    mac = sections(read("mac-pages.html"))
    prompt = win[0].split('<div class="prompt">', 1)[1].split('<div class="links">', 1)[0].strip()
    if "CLAUDE.md" not in prompt:
        raise ValueError("Windows 원본에서 공통 요청 문장을 찾을 수 없습니다.")
    style = windows.split("<style>", 1)[1].split("</style>", 1)[0] + read("guides.css")
    combined = [read("combined-start.html"), *combined_parts(mac, "Mac", 2), *combined_parts(win, "Windows", 4)]
    with TemporaryDirectory() as temp:
        folder = Path(temp)
        for platform, title, pages in [
            ("Mac", "Mac에서 Claude Code로 설치하기", mac),
            ("Combined", "Mac과 Windows 설치 및 첫 보정", combined),
        ]:
            name = f"Velour-{platform}-KO"
            body = "\n".join(pages).replace("{{prompt}}", prompt)
            for image in set(re.findall(r'<img src="([^"]+)"', body)):
                shutil.copyfile(SRC / image, folder / image)
            html = folder / (name + ".html")
            html.write_text(f'<!DOCTYPE html><html lang="ko"><head><meta charset="utf-8">'
                            f'<title>Velour 1.2 | {title}</title><style>{style}</style></head>'
                            f'<body>{body}</body></html>', encoding="utf-8")
            pdf = folder / (name + ".pdf")
            subprocess.run([chrome(), "--headless", "--no-pdf-header-footer", "--disable-extensions",
                            f"--user-data-dir={folder / 'profile'}", f"--print-to-pdf={pdf}", html.as_uri()],
                           check=True, timeout=60)
            shutil.copyfile(pdf, DOCS / pdf.name)


if __name__ == "__main__":
    main()
