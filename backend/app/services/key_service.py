import hmac
import hashlib
import secrets
from app.config import settings

class KeyService:
    @staticmethod
    def derive_slot_permanent_key(slot_id: str, master_key: str = None) -> str:
        """
        Derives a unique, deterministic 256-bit permanent secret key for an offline ESP32 bot slot.
        This key is flashed into the bot's NVS memory at setup time.
        """
        key = master_key or settings.MASTER_SECRET_KEY
        signature = hmac.new(
            key.encode('utf-8'),
            slot_id.encode('utf-8'),
            hashlib.sha256
        ).hexdigest()
        return signature

    @staticmethod
    def generate_ble_nonce() -> str:
        """
        Generates a random 16-byte (32 hex character) one-time nonce.
        Simulates the ESP32 bot issuing a challenge upon BLE connection.
        """
        return secrets.token_hex(16)

    @staticmethod
    def compute_hmac_response(permanent_key: str, nonce: str) -> str:
        """
        Computes HMAC-SHA256 signature over the nonce using the slot's permanent key.
        This is what the mobile app calculates and writes to the ESP32 BLE characteristic.
        """
        signature = hmac.new(
            permanent_key.encode('utf-8'),
            nonce.encode('utf-8'),
            hashlib.sha256
        ).hexdigest()
        return signature

    @staticmethod
    def verify_hmac_response(permanent_key: str, nonce: str, response_hmac: str) -> bool:
        """
        Verifies whether the response HMAC matches the expected HMAC for the given nonce & permanent key.
        Simulates the ESP32 bot checking the app's signature.
        """
        expected_hmac = KeyService.compute_hmac_response(permanent_key, nonce)
        return hmac.compare_digest(expected_hmac, response_hmac)
