from sqlalchemy import Column, String, Integer, Boolean, DateTime, ForeignKey, Enum
from sqlalchemy.orm import relationship
import datetime
import enum
from app.database import Base

class BookingStatus(str, enum.Enum):
    AWAITING_ARRIVAL = "awaiting_arrival"  # Reserved, car en route
    PARKED_ACTIVE = "parked_active"        # Car unlocked at entry & currently parked
    COMPLETED = "completed"                # Car unlocked at exit & departed
    CANCELLED = "cancelled"                # Expired 30-min window

class ParkingSlot(Base):
    __tablename__ = "parking_slots"

    id = Column(String, primary_key=True, index=True) # e.g. "slot_a12"
    slot_number = Column(String, nullable=False)        # e.g. "A-12"
    lot_name = Column(String, nullable=False, default="ParkinToday Central")
    ble_mac_address = Column(String, nullable=False)   # e.g. "AA:BB:CC:11:22:33"
    ble_service_uuid = Column(String, nullable=False)  # e.g. "0000180d-0000-1000-8000-00805f9b34fb"
    permanent_key = Column(String, nullable=False)     # Permanent secret key flashed in ESP32 NVS
    is_occupied = Column(Boolean, default=False)
    is_active = Column(Boolean, default=True)

    bookings = relationship("Booking", back_populates="slot")

class Booking(Base):
    __tablename__ = "bookings"

    id = Column(String, primary_key=True, index=True)
    user_phone = Column(String, nullable=False)
    user_name = Column(String, default="Valued Driver")
    slot_id = Column(String, ForeignKey("parking_slots.id"), nullable=False)
    
    status = Column(String, default=BookingStatus.AWAITING_ARRIVAL.value)
    
    created_at = Column(DateTime, default=datetime.datetime.utcnow)
    arrival_deadline = Column(DateTime, nullable=False) # 30 min from booking time
    entry_unlocked_at = Column(DateTime, nullable=True) # Timestamp when user tapped "Unlock to Park"
    exit_unlocked_at = Column(DateTime, nullable=True)  # Timestamp when user tapped "Unlock to Exit"
    completed_at = Column(DateTime, nullable=True)

    slot = relationship("ParkingSlot", back_populates="bookings")

class UnlockLog(Base):
    __tablename__ = "unlock_logs"

    id = Column(Integer, primary_key=True, autoincrement=True)
    booking_id = Column(String, nullable=False)
    slot_id = Column(String, nullable=False)
    unlock_type = Column(String, nullable=False) # "ENTRY" or "EXIT"
    timestamp = Column(DateTime, default=datetime.datetime.utcnow)
    status = Column(String, default="SUCCESS")
