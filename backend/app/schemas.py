from typing import List, Literal, Optional

from pydantic import BaseModel, Field, field_validator

MAX_CHARS = 5000  # emails are longer than SMS


class AnalyzeRequest(BaseModel):
    type: Literal["text", "link", "email"] = "text"
    content: str = Field(..., min_length=1, max_length=MAX_CHARS)

    @field_validator("content")
    @classmethod
    def not_blank(cls, v: str) -> str:
        v = v.strip()
        if not v:
            raise ValueError("content must not be blank")
        return v


class AnalyzeResponse(BaseModel):
    verdict: Literal["safe", "suspicious", "scam"]
    score: int = Field(..., ge=0, le=100)
    flags: List[str]  # most severe first, max 6
    explanation: str
    tip: str
    ml_used: bool = False
    ml_confidence: Optional[int] = None


class FeedbackRequest(BaseModel):
    content: str = Field(..., min_length=1, max_length=MAX_CHARS)
    correct_label: Literal["scam", "safe"]
