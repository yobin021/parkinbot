import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool
import datetime

from app.main import app
from app.database import Base, get_db
from app.services.key_service import KeyService
from app.models.models import ParkingSlot, Booking, BookingStatus

# SQLite with StaticPool so in-memory DB is shared across threads/requests
SQLALCHEMY_DATABASE_URL = "sqlite:///:memory:"
engine = create_engine(
    SQLALCHEMY_DATABASE_URL,
    connect_args={"check_same_thread": False},
    poolclass=StaticPool
)
TestingSessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)

def override_get_db():
    db = TestingSessionLocal()
    try:
        yield db
    finally:
        db.close()

app.dependency_overrides[get_db] = override_get_db
client = TestClient(app)

@pytest.fixture(autouse=True)
def setup_db():
    Base.metadata.create_all(bind=engine)
    yield
    Base.metadata.drop_all(bind=engine)

def test_key_service_hmac_verification():
    """Verify cryptographic HMAC-SHA256 derivation and nonce verification."""
    slot_id = "test_slot_101"
    permanent_key = KeyService.derive_slot_permanent_key(slot_id, master_key="secret_master_123")
    
    nonce = KeyService.generate_ble_nonce()
    assert len(nonce) == 32  # 16-byte hex
    
    # Valid response
    valid_hmac = KeyService.compute_hmac_response(permanent_key, nonce)
    assert KeyService.verify_hmac_response(permanent_key, nonce, valid_hmac) is True
    
    # Tampered response (Attack simulation)
    invalid_hmac = "0" * 64
    assert KeyService.verify_hmac_response(permanent_key, nonce, invalid_hmac) is False

def test_full_entry_and_exit_unlock_lifecycle():
    """Test the complete 2-way unlock workflow: Booking -> Entry Unlock -> Exit Unlock."""
    # 1. Create Slot
    slot_res = client.post("/api/v1/slots/", json={
        "id": "slot_t1",
        "slot_number": "T-01",
        "lot_name": "Test Lot",
        "ble_mac_address": "11:22:33:44:55:66",
        "ble_service_uuid": "0000180d-0000-1000-8000-00805f9b34fb"
    })
    assert slot_res.status_code == 201

    # 2. Create Booking
    book_res = client.post("/api/v1/bookings/", json={
        "user_phone": "9998887770",
        "user_name": "Test User",
        "slot_id": "slot_t1"
    })
    assert book_res.status_code == 201
    booking_id = book_res.json()["id"]
    assert book_res.json()["status"] == "awaiting_arrival"

    # 3. Retrieve Access Key for Mobile App
    key_res = client.get(f"/api/v1/ble/access-key/{booking_id}")
    assert key_res.status_code == 200
    assert "permanent_key" in key_res.json()

    # 4. ENTRY UNLOCK ("Unlock to Park")
    entry_res = client.post("/api/v1/ble/unlock-action", json={
        "booking_id": booking_id,
        "unlock_type": "ENTRY"
    })
    assert entry_res.status_code == 200
    assert entry_res.json()["new_status"] == "parked_active"

    # 5. Prevent Duplicate ENTRY UNLOCK
    dup_entry = client.post("/api/v1/ble/unlock-action", json={
        "booking_id": booking_id,
        "unlock_type": "ENTRY"
    })
    assert dup_entry.status_code == 400

    # 6. EXIT UNLOCK ("Unlock to Exit")
    exit_res = client.post("/api/v1/ble/unlock-action", json={
        "booking_id": booking_id,
        "unlock_type": "EXIT"
    })
    assert exit_res.status_code == 200
    assert exit_res.json()["new_status"] == "completed"

def test_expired_arrival_window_security():
    """Security Test: Verify expired 30-minute window bookings cannot be unlocked."""
    # Seed slot
    client.post("/api/v1/slots/", json={
        "id": "slot_exp",
        "slot_number": "EXP-1",
        "ble_mac_address": "AA:BB:CC:DD:EE:FF",
        "ble_service_uuid": "0000180d-0000-1000-8000-00805f9b34fb"
    })
    
    # Create booking directly with past deadline
    db = TestingSessionLocal()
    past_time = datetime.datetime.utcnow() - datetime.timedelta(minutes=35)
    expired_booking = Booking(
        id="bk_expired",
        user_phone="9990001112",
        slot_id="slot_exp",
        status=BookingStatus.AWAITING_ARRIVAL.value,
        created_at=past_time,
        arrival_deadline=past_time
    )
    db.add(expired_booking)
    db.commit()
    db.close()

    # Request key for expired booking should fail with 400
    res = client.get("/api/v1/ble/access-key/bk_expired")
    assert res.status_code == 400
    assert "expired" in res.json()["detail"].lower()
