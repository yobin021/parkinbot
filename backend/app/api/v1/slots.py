from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import List
from app.database import get_db
from app.models.models import ParkingSlot
from app.schemas.schemas import SlotCreate, SlotResponse
from app.services.key_service import KeyService

router = APIRouter(prefix="/slots", tags=["Slots & Hardware Bots"])

@router.get("/", response_model=List[SlotResponse])
def list_slots(db: Session = Depends(get_db)):
    """List all registered parking slot barrier bots."""
    return db.query(ParkingSlot).all()

@router.post("/", response_model=SlotResponse, status_code=status.HTTP_201_CREATED)
def create_slot(slot_in: SlotCreate, db: Session = Depends(get_db)):
    """Register a new parking slot bot with a unique permanent key."""
    existing = db.query(ParkingSlot).filter(ParkingSlot.id == slot_in.id).first()
    if existing:
        raise HTTPException(status_code=400, detail="Slot ID already exists")

    # Generate deterministic permanent key if custom key is not provided
    perm_key = slot_in.custom_permanent_key or KeyService.derive_slot_permanent_key(slot_in.id)

    db_slot = ParkingSlot(
        id=slot_in.id,
        slot_number=slot_in.slot_number,
        lot_name=slot_in.lot_name,
        ble_mac_address=slot_in.ble_mac_address,
        ble_service_uuid=slot_in.ble_service_uuid,
        permanent_key=perm_key
    )
    db.add(db_slot)
    db.commit()
    db.refresh(db_slot)
    return db_slot

@router.get("/{slot_id}/permanent-key")
def get_slot_permanent_key(slot_id: str, db: Session = Depends(get_db)):
    """
    [ADMIN / FACTORY PROVISIONING]
    Retrieve the permanent secret key for an offline ESP32 bot to flash into its NVS memory.
    """
    slot = db.query(ParkingSlot).filter(ParkingSlot.id == slot_id).first()
    if not slot:
        raise HTTPException(status_code=404, detail="Slot not found")
    
    return {
        "slot_id": slot.id,
        "slot_number": slot.slot_number,
        "ble_mac_address": slot.ble_mac_address,
        "ble_service_uuid": slot.ble_service_uuid,
        "permanent_key": slot.permanent_key,
        "instructions": "Flash this permanent_key into ESP32 NVS memory for offline HMAC challenge-response."
    }
