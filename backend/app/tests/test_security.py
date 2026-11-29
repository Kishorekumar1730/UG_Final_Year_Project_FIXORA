from datetime import timedelta
import pytest
import jwt
from app.core.security import (
    verify_password,
    get_password_hash,
    create_access_token,
    decode_access_token
)


def test_password_hashing_and_verification():
    """Verify that password hashing produces valid salted hashes and verifies accurately."""
    raw_password = "SecureAcademicPassword2026!"
    hashed = get_password_hash(raw_password)
    
    assert hashed != raw_password
    assert hashed.startswith("$2b$") or hashed.startswith("$2a$")
    assert verify_password(raw_password, hashed) is True
    assert verify_password("WrongPassword!", hashed) is False


def test_jwt_token_generation_and_decoding():
    """Verify that JWT tokens encode subject, role, and decode accurately."""
    user_id = 42
    role = "service_provider"
    token = create_access_token(subject=user_id, role=role)
    
    decoded = decode_access_token(token)
    assert decoded["sub"] == str(user_id)
    assert decoded["role"] == role
    assert "exp" in decoded
    assert decoded["type"] == "access_token"


def test_jwt_token_expiration():
    """Verify that expired JWT tokens raise ExpiredSignatureError."""
    token = create_access_token(subject=101, expires_delta=timedelta(seconds=-10))
    with pytest.raises(jwt.ExpiredSignatureError):
        decode_access_token(token)
