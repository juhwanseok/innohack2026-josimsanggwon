"""조심상권 백엔드 서버 (FastAPI).

실행: backend 폴더에서 `uvicorn app.main:app --reload`
"""
import os

from dotenv import load_dotenv
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

load_dotenv()

from .data_router import router as data_router  # noqa: E402
from .fish_router import router as fish_router  # noqa: E402  (.env를 먼저 읽은 뒤 불러온다)

app = FastAPI(title="조심상권 API", version="0.1.0")

# 프론트엔드가 다른 주소(포트)에서 이 서버를 호출할 수 있도록 허용한다.
# 해커톤 개발 중에는 전체 허용, 필요하면 .env의 ALLOWED_ORIGINS로 좁힌다.
origins = [o.strip() for o in os.getenv("ALLOWED_ORIGINS", "*").split(",") if o.strip()]
app.add_middleware(
    CORSMiddleware,
    allow_origins=origins,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(fish_router)
app.include_router(data_router)


@app.get("/health")
def health():
    """서버가 켜져 있는지 확인하는 주소."""
    return {"status": "ok"}
