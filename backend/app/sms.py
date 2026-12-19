import logging

import httpx

from .config import get_settings

log = logging.getLogger("agcc.sms")


async def send_otp(phone: str, code: str) -> None:
    s = get_settings()
    message = f"{code} is your AGCC verification code. It expires in {s.otp_ttl_seconds // 60} minutes."
    if s.otp_dev_mode:
        # Dev only: never enable this on a public server.
        print(f"[OTP] {phone}: {code}", flush=True)
        return
    await send_sms(phone, message)


async def send_sms(phone: str, message: str, *, dev_tag: str = "SMS") -> None:
    s = get_settings()
    if s.otp_dev_mode:
        print(f"[{dev_tag}] {phone}: {message}", flush=True)
        return

    url = f"https://api.twilio.com/2010-04-01/Accounts/{s.twilio_account_sid}/Messages.json"
    async with httpx.AsyncClient(timeout=10) as client:
        res = await client.post(
            url,
            auth=(s.twilio_account_sid, s.twilio_auth_token),
            data={"To": phone, "From": s.twilio_from_number, "Body": message},
        )
    if res.status_code >= 400:
        log.error("Twilio send failed (%s): %s", res.status_code, res.text)
        raise RuntimeError("Could not send SMS")
