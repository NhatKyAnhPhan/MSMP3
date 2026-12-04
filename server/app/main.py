"""Backend self-host cho MS MP3.

Chạy:
    uvicorn server.app.main:app --host 0.0.0.0 --port 8000

Biến môi trường:
    API_TOKEN          - nếu đặt, client phải gửi header X-API-Token
    ENABLE_LINK_IMPORT - false để tắt hẳn endpoint dán link (bản store)
    STORAGE_DIR        - thư mục chứa file MP3 đã convert
    YTDLP_COOKIES      - đường dẫn file cookies.txt cho FB/IG
"""

from __future__ import annotations

import os
from pathlib import Path

from fastapi import Depends, FastAPI, Header, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from pydantic import BaseModel

from .downloader import extract_and_download

STORAGE = Path(os.getenv("STORAGE_DIR", "./storage")).resolve()
STORAGE.mkdir(parents=True, exist_ok=True)

TOKEN = os.getenv("API_TOKEN", "")
ENABLE_LINKS = os.getenv("ENABLE_LINK_IMPORT", "true").lower() in {
    "1",
    "true",
    "yes",
}

app = FastAPI(title="MS MP3 API", version="1.0.0")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


class ResolveRequest(BaseModel):
    url: str
    quality: str = "192"


def verify_token(x_api_token: str | None = Header(default=None)) -> None:
    if TOKEN and x_api_token != TOKEN:
        raise HTTPException(status_code=401, detail="Sai API token")


@app.get("/api/health")
def health() -> dict[str, str]:
    return {
        "ok": "true",
        "mode": "personal" if ENABLE_LINKS else "store",
    }


@app.post("/api/resolve")
def resolve(
    payload: ResolveRequest, _: None = Depends(verify_token)
) -> dict[str, object]:
    if not ENABLE_LINKS:
        raise HTTPException(
            status_code=403, detail="Server đang chạy chế độ store"
        )

    url = payload.url.strip()
    if not url.startswith(("http://", "https://")):
        raise HTTPException(status_code=400, detail="Link không hợp lệ")

    try:
        info = extract_and_download(url, STORAGE, payload.quality)
    except Exception as exc:  # yt-dlp có nhiều loại lỗi khác nhau
        raise HTTPException(status_code=400, detail=str(exc)) from exc

    filename = f"{info['id']}.mp3"
    return {
        **info,
        "stream_url": f"/files/{filename}",
        "download_url": f"/files/{filename}",
    }


@app.get("/files/{filename}")
def get_file(filename: str) -> FileResponse:
    if "/" in filename or "\\" in filename or ".." in filename:
        raise HTTPException(status_code=400, detail="Tên file không hợp lệ")
    path = STORAGE / filename
    if not path.is_file():
        raise HTTPException(status_code=404, detail="Không thấy file")
    media_type = "audio/mpeg" if path.suffix.lower() == ".mp3" else "image/jpeg"
    return FileResponse(path, media_type=media_type)
