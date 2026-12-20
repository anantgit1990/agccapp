from functools import lru_cache
from pathlib import Path

from pydantic_settings import BaseSettings, SettingsConfigDict

BACKEND_DIR = Path(__file__).resolve().parent.parent
PROJECT_DIR = BACKEND_DIR.parent


class Settings(BaseSettings):
    # backend/.env holds the app's own settings. The Neon CLI (`neon deploy` / `neon env pull`)
    # writes DATABASE_URL and DATABASE_URL_UNPOOLED to the project root's .env.local; later files
    # win, so the Neon values take precedence. Real environment variables beat both.
    model_config = SettingsConfigDict(
        env_file=(BACKEND_DIR / ".env", PROJECT_DIR / ".env.local"),
        env_file_encoding="utf-8",
        extra="ignore",
    )

    # Neon pooled URL (PgBouncer, "-pooler" host): the API's normal query traffic.
    database_url: str
    # Neon direct URL: migrations and admin scripts. Falls back to database_url when unset.
    database_url_unpooled: str = ""
    jwt_secret: str
    jwt_algorithm: str = "HS256"
    access_token_minutes: int = 15
    refresh_token_days: int = 30

    otp_ttl_seconds: int = 300
    otp_max_attempts: int = 5
    otp_resend_seconds: int = 30
    otp_dev_mode: bool = True

    twilio_account_sid: str = ""
    twilio_auth_token: str = ""
    twilio_from_number: str = ""

    # Fernet key for PAN and bank account numbers. Losing it makes that data unreadable.
    field_encryption_key: str
    kyc_provider: str = "sandbox"
    ifsc_api_url: str = "https://ifsc.razorpay.com"
    max_selfie_bytes: int = 5 * 1024 * 1024

    # CIBIL soft pull. "sandbox" returns sample scores; "surepass" calls the live API.
    bureau_provider: str = "sandbox"
    surepass_base_url: str = "https://kyc-api.surepass.io"
    surepass_cibil_path: str = "/api/v1/credit-report-cibil/fetch-report"
    surepass_api_token: str = ""
    # A pull for the same PAN within this many days is reused instead of paying for a new one.
    credit_score_reuse_days: int = 30
    credit_score_daily_limit: int = 3

    # Average Bank Balance. AA: "sandbox" (approves at once, sample data) or "setu" (live).
    aa_provider: str = "sandbox"
    setu_base_url: str = "https://fiu-sandbox.setu.co"
    setu_api_prefix: str = "/v2"
    setu_client_id: str = ""
    setu_client_secret: str = ""
    setu_product_instance_id: str = ""
    # Where Setu's consent screen sends the customer when they finish.
    setu_redirect_url: str = "https://setu.co/"
    # Statement fallback: "sandbox" (sample figures) or "manual" (credit team reviews the PDF).
    statement_analyser: str = "sandbox"
    bank_data_months: int = 6

    cors_origins: list[str] = ["*"]

    # Team sign-in throttle: this many wrong passwords for one account within the window locks
    # it for the rest of the window.
    staff_login_max_failures: int = 5
    staff_login_window_minutes: int = 15

    # Staff web app: the refresh token travels in an httpOnly cookie. Keep Secure on in production
    # (HTTPS); browsers also accept Secure cookies on http://localhost for development.
    web_refresh_cookie_name: str = "agcc_staff_rt"
    web_refresh_cookie_secure: bool = True

    @property
    def direct_database_url(self) -> str:
        return self.database_url_unpooled or self.database_url


@lru_cache
def get_settings() -> Settings:
    return Settings()
