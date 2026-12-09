from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
import datetime
import uuid
from app.database import get_db
from app.models.models import Booking, ParkingSlot, BookingStatus
from app.schemas.schemas import BookingCreate, BookingResponse
from app.config import settings

router = APIRouter(prefix="/bookings", tags=["Bookings"])

@router.post("/", response_model=BookingResponse, status_code=status.HTTP_201_CREATED)
def create_booking(booking_in: BookingCreate, db: Session = Depends(get_db)):
    """Create a new parking reservation with a 30-minute arrival window."""
    slot = db.query(ParkingSlot).filter(ParkingSlot.id == booking_in.slot_id).first()
    if not slot:
        raise HTTPException(status_code=404, detail="Parking slot not found")
    if slot.is_occupied:
        raise HTTPException(status_code=400, detail="Parking slot is currently occupied")

    now = datetime.datetime.utcnow()
    deadline = now + datetime.timedelta(minutes=settings.ARRIVAL_WINDOW_MINUTES)
    booking_id = f"bk_{uuid.uuid4().hex[:8]}"

    db_booking = Booking(
        id=booking_id,
        user_phone=booking_in.user_phone,
        user_name=booking_in.user_name,
        slot_id=slot.id,
        status=BookingStatus.AWAITING_ARRIVAL.value,
        created_at=now,
        arrival_deadline=deadline
    )
    db.add(db_booking)
    db.commit()
    db.refresh(db_booking)

    return BookingResponse(
        id=db_booking.id,
        user_phone=db_booking.user_phone,
        user_name=db_booking.user_name,
        slot_id=db_booking.slot_id,
        slot_number=slot.slot_number,
        status=db_booking.status,
        created_at=db_booking.created_at,
        arrival_deadline=db_booking.arrival_deadline,
        entry_unlocked_at=db_booking.entry_unlocked_at,
        exit_unlocked_at=db_booking.exit_unlocked_at
    )

@router.get("/{booking_id}", response_model=BookingResponse)
def get_booking(booking_id: str, db: Session = Depends(get_db)):
    """Get detailed booking status by booking ID."""
    booking = db.query(Booking).filter(Booking.id == booking_id).first()
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found")

    slot = db.query(ParkingSlot).filter(ParkingSlot.id == booking.slot_id).first()
    return BookingResponse(
        id=booking.id,
        user_phone=booking.user_phone,
        user_name=booking.user_name,
        slot_id=booking.slot_id,
        slot_number=slot.slot_number if slot else booking.slot_id,
        status=booking.status,
        created_at=booking.created_at,
        arrival_deadline=booking.arrival_deadline,
        entry_unlocked_at=booking.entry_unlocked_at,
        exit_unlocked_at=booking.exit_unlocked_at
    )
