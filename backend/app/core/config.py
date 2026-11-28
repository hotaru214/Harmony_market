import os
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent.parent
DEFAULT_DB_PATH = BASE_DIR / "mall.db"

DATABASE_URL = os.getenv("MALL_DATABASE_URL", f"sqlite:///{DEFAULT_DB_PATH.as_posix()}")
JWT_SECRET = os.getenv("MALL_JWT_SECRET", "starmall-harmonyos-dev-secret-2026")
JWT_EXPIRE_SECONDS = int(os.getenv("MALL_JWT_EXPIRE_SECONDS", str(7 * 24 * 3600)))
