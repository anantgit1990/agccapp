"""Customer app: profile, requirements (cases), CIBIL score, documents, verification, readiness, dashboard."""
import re
from uuid import UUID

import asyncpg
from fastapi import APIRouter, Depends, File, Form, HTTPException, Response, UploadFile, status

from .. import case_queries as q
from .. import checks
from ..case_schemas import (
    ActivityItem,
    CaseCreate,
    ChecklistItem,
    CreditScoreIn,
    CreditScoreOut,
    CustomerCaseOut,
    CustomerDashboard,
    CustomerProfileIn,
    CustomerProfileOut,
    DocType,
    DocumentOut,
    ReadinessOut,
    VerificationOut,
)
from ..db import get_db
from ..deps import require_role

router = APIRouter(prefix="/api/customer", tags=["customer"])
customer_user = require_role("customer")


# Customers see stage changes and their own document activity, not internal team notes.
_CUSTOMER_EVENT_KINDS = ("created", "stage")


@router.get("/profile", response_model=CustomerProfileOut)
async def get_profile(user=Depends(customer_user), conn: asyncpg.Connection = Depends(get_db)):
    return await q.fetch_profile(conn, user["id"])


@router.put("/profile", response_model=CustomerProfileOut)
async def update_profile(
    body: CustomerProfileIn, user=Depends(customer_user), conn: asyncpg.Connection = Depends(get_db)
):
    fields = body.model_dump(exclude_unset=True)
    async with conn.transaction():
        if "full_name" in fields:
            await conn.execute(
                "UPDATE users SET full_name = $2, updated_at = now() WHERE id = $1",
                user["id"], fields.pop("full_name").strip(),
            )
        await q.ensure_profile_row(conn, user["id"])
        if fields:
            if fields.get("email"):
                fields["email"] = fields["email"].lower()
            sets = ", ".join(f"{k} = ${i + 2}" for i, k in enumerate(fields))
            await conn.execute(
                f"UPDATE customer_profiles SET {sets}, updated_at = now() WHERE user_id = $1",
                user["id"], *fields.values(),
            )
    return await q.fetch_profile(conn, user["id"])


@router.post("/cases", response_model=CustomerCaseOut, status_code=status.HTTP_201_CREATED)
async def create_case(body: CaseCreate, user=Depends(customer_user), conn: asyncpg.Connection = Depends(get_db)):
    case_id = await q.create_case(conn, body, customer_id=user["id"], actor_id=user["id"])
    return q.customer_case(await q.get_case_row(conn, case_id))


@router.get("/cases", response_model=list[CustomerCaseOut])
async def list_cases(user=Depends(customer_user), conn: asyncpg.Connection = Depends(get_db)):
    rows = await conn.fetch(f"{q.CASE_SELECT} WHERE c.customer_id = $1 ORDER BY c.created_at DESC", user["id"])
    return [q.customer_case(r) for r in rows]


@router.get("/cases/{case_id}", response_model=CustomerCaseOut)
async def get_case(case_id: UUID, user=Depends(customer_user), conn: asyncpg.Connection = Depends(get_db)):
    row = await q.get_case_row(conn, case_id)
    if row["customer_id"] != user["id"]:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Case not found")
    return q.customer_case(row)


@router.get("/readiness", response_model=ReadinessOut)
async def readiness(user=Depends(customer_user), conn: asyncpg.Connection = Depends(get_db)):
    return await q.readiness(conn, user["id"])


@router.get("/credit-score", response_model=CreditScoreOut | None)
async def get_credit_score(user=Depends(customer_user), conn: asyncpg.Connection = Depends(get_db)):
    """The customer's latest CIBIL score, or null if they have not fetched one yet."""
    return await q.latest_credit_score(conn, user["id"])


@router.post("/credit-score", response_model=CreditScoreOut)
async def fetch_credit_score(
    body: CreditScoreIn, user=Depends(customer_user), conn: asyncpg.Connection = Depends(get_db)
):
    """Soft pull of the customer's own CIBIL score, with the consent they give in the app."""
    return await checks.pull_credit_score(conn, customer_id=user["id"], phone=user["phone"], details=body)


@router.get("/documents", response_model=list[ChecklistItem])
async def documents(user=Depends(customer_user), conn: asyncpg.Connection = Depends(get_db)):
    profile = await q.fetch_profile(conn, user["id"])
    return q.checklist(profile.applicant_type, await q.latest_documents(conn, user["id"]))


@router.post("/documents", response_model=DocumentOut, status_code=status.HTTP_201_CREATED)
async def upload_document(
    doc_type: DocType = Form(...),
    file: UploadFile = File(...),
    user=Depends(customer_user),
    conn: asyncpg.Connection = Depends(get_db),
):
    content = await file.read(checks.MAX_DOCUMENT_BYTES + 1)
    if len(content) > checks.MAX_DOCUMENT_BYTES:
        raise HTTPException(status.HTTP_413_CONTENT_TOO_LARGE, "File must be under 10 MB")
    if not content:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_CONTENT, "The file is empty")
    mime = checks.detect_mime(content)
    # Only the base name, and only safe characters: it is echoed in a response header later.
    base = (file.filename or doc_type).replace("\\", "/").rsplit("/", 1)[-1]
    filename = re.sub(r"[^\w.\- ]", "_", base)[:120] or doc_type
    row = await conn.fetchrow(
        f"""
        INSERT INTO customer_documents (customer_id, doc_type, filename, mime_type, size_bytes, data)
        VALUES ($1, $2, $3, $4, $5, $6) RETURNING {q.DOC_COLUMNS}
        """,
        user["id"], doc_type, filename, mime, len(content), content,
    )
    return DocumentOut(**dict(row))


@router.get("/documents/{doc_id}/file")
async def document_file(doc_id: UUID, user=Depends(customer_user), conn: asyncpg.Connection = Depends(get_db)):
    row = await conn.fetchrow(
        "SELECT filename, mime_type, data FROM customer_documents WHERE id = $1 AND customer_id = $2",
        doc_id, user["id"],
    )
    if row is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Document not found")
    return Response(
        row["data"], media_type=row["mime_type"],
        headers={"Cache-Control": "private, no-store", "Content-Disposition": f'inline; filename="{row["filename"]}"'},
    )


@router.get("/verification", response_model=VerificationOut)
async def verification(user=Depends(customer_user), conn: asyncpg.Connection = Depends(get_db)):
    profile = await q.fetch_profile(conn, user["id"])
    return q.verification(profile.applicant_type, await q.latest_documents(conn, user["id"]))


@router.get("/dashboard", response_model=CustomerDashboard)
async def dashboard(user=Depends(customer_user), conn: asyncpg.Connection = Depends(get_db)):
    profile = await q.fetch_profile(conn, user["id"])
    docs = await q.latest_documents(conn, user["id"])
    latest = await conn.fetchrow(
        f"{q.CASE_SELECT} WHERE c.customer_id = $1 ORDER BY c.created_at DESC LIMIT 1", user["id"]
    )
    events = await conn.fetch(
        """
        SELECT e.kind, e.to_value, e.created_at FROM case_events e JOIN cases c ON c.id = e.case_id
        WHERE c.customer_id = $1 AND e.kind = ANY($2::text[])
        ORDER BY e.created_at DESC LIMIT 10
        """,
        user["id"], list(_CUSTOMER_EVENT_KINDS),
    )
    doc_events = await conn.fetch(
        """
        SELECT doc_type, 'uploaded' AS what, created_at AS at FROM customer_documents WHERE customer_id = $1
        UNION ALL
        SELECT doc_type, status, reviewed_at FROM customer_documents
        WHERE customer_id = $1 AND reviewed_at IS NOT NULL
        ORDER BY at DESC LIMIT 10
        """,
        user["id"],
    )
    activity = [
        ActivityItem(kind="case", text_key="case_created" if e["kind"] == "created" else "case_stage",
                     value=e["to_value"], created_at=e["created_at"])
        for e in events
    ] + [
        ActivityItem(kind="document", text_key=f"document_{d['what']}", value=d["doc_type"], created_at=d["at"])
        for d in doc_events
    ]
    activity.sort(key=lambda a: a.created_at, reverse=True)
    return CustomerDashboard(
        full_name=profile.full_name,
        latest_case=q.customer_case(latest) if latest else None,
        readiness=await q.readiness(conn, user["id"]),
        verification_percent=q.verification(profile.applicant_type, docs).percent,
        activity=activity[:8],
    )
