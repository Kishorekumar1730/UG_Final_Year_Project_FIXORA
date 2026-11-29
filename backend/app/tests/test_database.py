from sqlalchemy.orm import Session
from app.models.user import User
from app.core.security import get_password_hash


def test_user_model_persistence(db_session: Session):
    """Verify that User entity can be persisted, queried, and timestamps populate."""
    test_user = User(
        email="test.customer@fixora.academic",
        phone_number="+919876543210",
        hashed_password=get_password_hash("TestPassword123!"),
        full_name="Academic Test User",
        role="customer",
        is_active=True,
        is_verified=True
    )
    db_session.add(test_user)
    db_session.commit()
    db_session.refresh(test_user)
    
    assert test_user.id is not None
    assert test_user.email == "test.customer@fixora.academic"
    assert test_user.role == "customer"
    assert test_user.created_at is not None
    assert test_user.updated_at is not None
    
    # Query back from database
    retrieved = db_session.query(User).filter_by(email="test.customer@fixora.academic").first()
    assert retrieved is not None
    assert retrieved.id == test_user.id
    assert repr(retrieved) == f"<User id={test_user.id} email='test.customer@fixora.academic' role='customer'>"
