from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
import datetime
from app.database import get_db
from app.models.models import Booking, ParkingSlot, BookingStatus, UnlockLog
from app.schemas.schemas import (
    BLEKeyResponse,
    UnlockActionRequest,
    UnlockActionResponse,
    BLEHandshakeSimulateRequest,
    BLEHandshakeSimulateResponse
)
from app.services.key_service import KeyService

router = APIRouter(prefix="/ble", tags=["BLE Access & Security"])

@router.get("/access-key/{booking_id}", response_model=BLEKeyResponse)
def get_ble_access_key(booking_id: str, db: Session = Depends(get_db)):
    """
    Retrieve the BLE configuration and permanent secret key for an active booking.
    The phone app fetches this key over cellular/internet before arriving at the offline parking slot.
    """
    booking = db.query(Booking).filter(Booking.id == booking_id).first()
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found")

    # Security check: Check 30-minute arrival window expiration if not yet parked
    now = datetime.datetime.utcnow()
    if booking.status == BookingStatus.AWAITING_ARRIVAL.value and now > booking.arrival_deadline:
        booking.status = BookingStatus.CANCELLED.value
        db.commit()
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Booking has expired due to 30-minute arrival window limit."
        )

    if booking.status in [BookingStatus.COMPLETED.value, BookingStatus.CANCELLED.value]:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Booking is no longer active (Status: {booking.status})"
        )

    slot = db.query(ParkingSlot).filter(ParkingSlot.id == booking.slot_id).first()
    if not slot:
        raise HTTPException(status_code=404, detail="Parking slot not found")

    return BLEKeyResponse(
        booking_id=booking.id,
        slot_id=slot.id,
        slot_number=slot.slot_number,
        ble_mac_address=slot.ble_mac_address,
        ble_service_uuid=slot.ble_service_uuid,
        permanent_key=slot.permanent_key,
        status=booking.status,
        valid_until=booking.arrival_deadline if booking.status == BookingStatus.AWAITING_ARRIVAL.value else now + datetime.timedelta(hours=12)
    )

@router.post("/unlock-action", response_model=UnlockActionResponse)
def record_unlock_action(action: UnlockActionRequest, db: Session = Depends(get_db)):
    """
    Record an unlock attempt ("ENTRY" for parking or "EXIT" for leaving) when the user taps the button on the interface.
    Updates booking lifecycle status and logs audit records.
    """
    booking = db.query(Booking).filter(Booking.id == action.booking_id).first()
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found")

    slot = db.query(ParkingSlot).filter(ParkingSlot.id == booking.slot_id).first()
    if not slot:
        raise HTTPException(status_code=404, detail="Parking slot not found")

    now = datetime.datetime.utcnow()
    unlock_type = action.unlock_type.upper()

    if unlock_type == "ENTRY":
        if booking.status != BookingStatus.AWAITING_ARRIVAL.value:
            raise HTTPException(
                status_code=400,
                detail=f"Cannot execute ENTRY unlock when booking status is '{booking.status}'"
            )
        booking.status = BookingStatus.PARKED_ACTIVE.value
        booking.entry_unlocked_at = now
        slot.is_occupied = True
        msg = f"Entry unlock authorized for Slot {slot.slot_number}. Barrier opening to park."

    elif unlock_type == "EXIT":
        if booking.status != BookingStatus.PARKED_ACTIVE.value:
            raise HTTPException(
                status_code=400,
                detail=f"Cannot execute EXIT unlock when booking status is '{booking.status}'"
            )
        booking.status = BookingStatus.COMPLETED.value
        booking.exit_unlocked_at = now
        booking.completed_at = now
        slot.is_occupied = False
        msg = f"Exit unlock authorized for Slot {slot.slot_number}. Barrier opening to depart."

    else:
        raise HTTPException(status_code=400, detail="Invalid unlock_type. Must be 'ENTRY' or 'EXIT'.")

    # Add audit log
    log_entry = UnlockLog(
        booking_id=booking.id,
        slot_id=slot.id,
        unlock_type=unlock_type,
        timestamp=now,
        status="SUCCESS"
    )
    db.add(log_entry)
    db.commit()

    return UnlockActionResponse(
        success=True,
        message=msg,
        booking_id=booking.id,
        slot_id=slot.id,
        unlock_type=unlock_type,
        timestamp=now,
        new_status=booking.status
    )

@router.post("/simulate-handshake", response_model=BLEHandshakeSimulateResponse)
def simulate_esp32_handshake(data: BLEHandshakeSimulateRequest, db: Session = Depends(get_db)):
    """
    Simulate the offline ESP32 bot checking the mobile app's HMAC signature response.
    Computes HMAC-SHA256(permanent_key, nonce) locally and compares with response_hmac.
    """
    slot = db.query(ParkingSlot).filter(ParkingSlot.id == data.slot_id).first()
    if not slot:
        raise HTTPException(status_code=404, detail="Slot not found")

    is_valid = KeyService.verify_hmac_response(
        permanent_key=slot.permanent_key,
        nonce=data.nonce,
        response_hmac=data.response_hmac
    )

    if is_valid:
        return BLEHandshakeSimulateResponse(
            verified=True,
            message="HMAC signature matches! ESP32 worm-gear motor actuated to lower barrier."
        )
    else:
        return BLEHandshakeSimulateResponse(
            verified=False,
            message="HMAC signature mismatch! Access denied by ESP32."
        )
