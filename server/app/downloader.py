"""Tải và convert link từ các trang video/âm thanh sang MP3.

Chạy ngoài app Flutter vì: yt-dlp là Python, hay cập nhật, và các store
từ chối app nhúng trình tải nội dung có bản quyền.
"""

from __future__ import annotations

import os
import uuid
from pathlib import Path
from typing import Any

import yt_dlp


def extract_and_download(
    url: str, storage: Path, quality: str = "192"
) -> dict[str, Any]:
    storage.mkdir(parents=True, exist_ok=True)
    task_id = uuid.uuid4().hex[:12]
    outtmpl = str(storage / f"{task_id}.%(ext)s")

    options: dict[str, Any] = {
        "format": "bestaudio/best",
        "outtmpl": outtmpl,
        "noplaylist": True,
        "quiet": True,
        "no_warnings": True,
        "writethumbnail": True,
        "postprocessors": [
            {
                "key": "FFmpegExtractAudio",
                "preferredcodec": "mp3",
                "preferredquality": quality,
            },
            {"key": "FFmpegMetadata"},
        ],
    }

    # Facebook/Instagram thường cần cookies của tài khoản đã đăng nhập.
    cookie_file = os.getenv("YTDLP_COOKIES", "")
    if cookie_file and Path(cookie_file).is_file():
        options["cookiefile"] = cookie_file

    with yt_dlp.YoutubeDL(options) as ydl:
        info = ydl.extract_info(url, download=True)

    mp3 = storage / f"{task_id}.mp3"
    if not mp3.is_file():
        raise RuntimeError(
            "Không tạo được file MP3. Kiểm tra xem đã cài ffmpeg chưa."
        )

    thumbnail: str | None = None
    for extension in ("jpg", "jpeg", "png", "webp"):
        candidate = storage / f"{task_id}.{extension}"
        if candidate.is_file():
            thumbnail = f"/files/{candidate.name}"
            break

    duration = info.get("duration")
    return {
        "id": task_id,
        "title": str(info.get("title") or "Không tên"),
        "artist": str(
            info.get("artist")
            or info.get("uploader")
            or info.get("channel")
            or ""
        ),
        "duration": int(duration) if duration else None,
        "thumbnail": thumbnail,
        "source_url": url,
    }
