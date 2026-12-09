from pydantic import BaseModel, Field, ConfigDict
from typing import Optional
from datetime import datetime

class SlotCreate(BaseModel):
    id: str = Field(..., json_schema_extra={"example": "slot_a12"})
    slot_number: str = Field(..., json_schema_extra={"example": "A-12"})
    lot_name: str = Field("ParkinToday Central", json_schema_extra={"example": "ParkinToday Central"})
    ble_mac_address: str = Field(..., json_schema_extra={"example": "AA:BB:CC:11:22:33"})
    ble_service_uuid: str = Field(..., json_schema_extra={"example": "0000180d-0000-1000-8000-00805f9b34fb"})
    custom_permanent_key: Optional[str] = None

class SlotResponse(BaseModel):
    id: str
    slot_number: str
    lot_name: str
    ble_mac_address: str
    ble_service_uuid: str
    is_occupied: bool
    is_active: bool

    model_config = ConfigDict(from_attributes=True)

class BookingCreate(BaseModel):
    user_phone: str = Field(..., json_schema_extra={"example": "9876543210"})
    user_name: str = Field("Valued Driver", json_schema_extra={"example": "John Doe"})
    slot_id: str = Field(..., json_schema_extra={"example": "slot_a12"})

class BookingResponse(BaseModel):
    id: str
    user_phone: str
    user_name: str
    slot_id: str
    slot_number: str
    status: str
    created_at: datetime
    arrival_deadline: datetime
    entry_unlocked_at: Optional[datetime] = None
    exit_unlocked_at: Optional[datetime] = None

    model_config = ConfigDict(from_attributes=True)

class BLEKeyResponse(BaseModel):
    booking_id: str
    slot_id: str
    slot_number: str
    ble_mac_address: str
    ble_service_uuid: str
    permanent_key: str
    status: str
    valid_until: datetime

class UnlockActionRequest(BaseModel):
    booking_id: str
    unlock_type: str = Field(..., json_schema_extra={"example": "ENTRY"}, description="ENTRY for parking or EXIT for leaving")

class UnlockActionResponse(BaseModel):
    success: bool
    message: str
    booking_id: str
    slot_id: str
    unlock_type: str
    timestamp: datetime
    new_status: str

class BLEHandshakeSimulateRequest(BaseModel):
    slot_id: str
    nonce: str
    response_hmac: str

class BLEHandshakeSimulateResponse(BaseModel):
    verified: bool
    message: str
