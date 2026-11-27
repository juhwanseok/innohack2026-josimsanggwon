# 조심상권 백엔드 (FastAPI)

## 설치 (Windows, PowerShell, `backend` 폴더에서)

```powershell
python -m venv .venv
.venv\Scripts\python -m pip install --upgrade pip
# 1) NVIDIA GPU용 torch를 먼저 설치 (GPU가 없으면 이 줄은 건너뛴다 → 2)에서 CPU 버전이 설치됨)
.venv\Scripts\python -m pip install torch torchvision --index-url https://download.pytorch.org/whl/cu128
# 2) 나머지
.venv\Scripts\python -m pip install -r requirements.txt
```

- 누끼(배경 제거)용 `rembg` 모델(u2net, 약 170MB)은 **첫 판별 요청 때 자동으로 내려받습니다** (`%USERPROFILE%\.u2net`). 그래서 첫 요청은 오래 걸립니다.

## 실행

```powershell
copy .env.example .env   # 필요하면 값 수정
.venv\Scripts\python -m uvicorn app.main:app --reload --port 8000
```

API 문서(직접 눌러 보기): http://localhost:8000/docs

## 환경 변수 (`.env`)

| 이름 | 기본값 | 설명 |
|---|---|---|
| `ALLOWED_ORIGINS` | `*` | 호출을 허용할 프론트엔드 주소 (쉼표로 여러 개) |
| `MODEL_DIR` | `...\innohack2026-josimsanggwon\ai\runs\convnext_tiny` | 분류 모델 폴더. `best.pt`, `classes.json`이 있어야 함 |
| `CONFIDENCE_THRESHOLD` | `0.5` | 1순위 확신도가 이보다 낮으면 `"unknown"`으로 답함 |
| `FISH_INFO_PATH` | 저장소 `data/fish.json` | 어종 정보 파일 |

모델 파일이 없어도 서버는 켜집니다. 이때 `/fish/identify`만 503을 돌려줍니다. 모델은 첫 판별 요청 때 한 번 불러옵니다 (서버 재시작 없이 모델 파일이 생기면 바로 쓰기 시작).

## API

### `GET /health`
`{"status": "ok"}`

### `POST /fish/identify` — 물고기 사진 판별
`multipart/form-data`, 필드 이름 `file` (JPG·PNG 등 사진, 10MB 이하)

```powershell
curl.exe -F "file=@fish.jpg" http://localhost:8000/fish/identify
```

응답 예:
```json
{
  "status": "identified",
  "class_id": "scorpionfish",
  "name_ko": "쏨뱅이",
  "confidence": 0.9132,
  "danger": "spine",
  "features": "...",
  "cautions": ["지느러미 가시를 맨손으로 잡지 마세요."],
  "source": "...",
  "warning": "쏨뱅이입니다. 지느러미 가시를 맨손으로 잡지 마세요.",
  "candidates": [
    {"class_id": "scorpionfish", "name_ko": "쏨뱅이", "confidence": 0.9132, "danger": "spine"},
    {"class_id": "rockfish", "name_ko": "조피볼락", "confidence": 0.0411, "danger": "none"},
    {"class_id": "greenling", "name_ko": null, "confidence": 0.0102, "danger": null}
  ],
  "cutout_png_base64": "iVBORw0KGgoAAAANSUhEUgAA..."
}
```

- `status`: `"identified"`(판별됨) 또는 `"unknown"`(확신도가 기준보다 낮음). `unknown`이면 `class_id`·`name_ko`·`danger`·`features`·`source`는 `null`, `warning`은 `"확인되지 않은 어종입니다. 함부로 만지거나 먹지 마세요."` (위험 어종 후보가 있으면 그 경고가 덧붙음)
- `confidence`: 1순위 확신도 (0~1)
- `danger`: `"none"`, `"spine"`(가시 주의), `"poison"`(먹으면 위험)
- `warning`: 화면에 눈에 띄게 보여 줄 경고. 없으면 `null`
  - 위험 어종으로 판별되면 그 주의 문구
  - 1순위가 위험 어종이 아니어도 2·3순위에 위험 어종이 15% 이상이면 `"쏨뱅이일 가능성도 있습니다. ..."`
- `candidates`: 확신도 상위 3개
- `cutout_png_base64`: 배경을 지운 투명 PNG (base64). 프론트에서 `<img src="data:image/png;base64,{값}">`로 표시. 배경 제거에 실패하면 `null`
- `fish.json`에 아직 정보가 없는 어종이면 `class_id`는 나오고 `name_ko`·`features` 등은 `null`

오류: `400` 사진이 아니거나 10MB 초과 / `503` 모델이 아직 준비되지 않음. 본문은 `{"detail": "한국어 메시지"}`.

### `GET /fish/photo-guide` — 사진 찍는 요령
```json
{"tips": ["물고기를 바닥(평평하고 무늬 없는 곳)에 내려놓고, 바로 위에서 내려다보며 찍어 주세요.", "..."]}
```

### `GET /fish/classes` — 판별 가능한 어종 목록
```json
{"classes": [{"class_id": "black_seabream", "name_ko": null, "danger": null}, {"class_id": "scorpionfish", "name_ko": "쏨뱅이", "danger": "spine"}, "..."]}
```

## 시연용 공개 주소 (Cloudflare 임시 터널)
원격 PC라 폰과 같은 와이파이가 아니어도, 터널로 서버를 인터넷 주소(https)로 열 수 있습니다.

```powershell
powershell -ExecutionPolicy Bypass -File backend\start_demo.ps1
```
- `C:\src\cloudflared\cloudflared.exe`(Cloudflare 공식 배포본)가 필요합니다.
- 실행하면 `https://xxxx.trycloudflare.com` 주소가 출력됩니다. **주소는 켤 때마다 바뀝니다.**
- 켜 있는 동안은 누구나 그 주소로 접속할 수 있으니 **시연할 때만 켜고 Ctrl+C로 끄세요.**
- https 주소라 아이폰 Safari에서도 카메라/사진 업로드가 동작합니다.
