from fastapi import FastAPI, Request, Depends, HTTPException, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import HTMLResponse, JSONResponse
from fastapi.staticfiles import StaticFiles
from sqlalchemy.orm import Session
from contextlib import asynccontextmanager
import os

from app.config import settings
from app.database import engine, Base, get_db
from app.models.models import ParkingSlot
from app.services.key_service import KeyService
from app.api.v1 import slots, bookings, ble_keys

Base.metadata.create_all(bind=engine)

@asynccontextmanager
async def lifespan(app: FastAPI):
    db = next(get_db())
    try:
        if db.query(ParkingSlot).count() == 0:
            demo_slots = [
                {
                    "id": "slot_a12",
                    "slot_number": "A-12",
                    "lot_name": "ParkinToday Central Lot",
                    "ble_mac_address": "C4:4F:33:1A:B2:A1",
                    "ble_service_uuid": "0000180d-0000-1000-8000-00805f9b34fb"
                }
            ]
            for s_data in demo_slots:
                perm_key = KeyService.derive_slot_permanent_key(s_data["id"])
                slot = ParkingSlot(
                    id=s_data["id"],
                    slot_number=s_data["slot_number"],
                    lot_name=s_data["lot_name"],
                    ble_mac_address=s_data["ble_mac_address"],
                    ble_service_uuid=s_data["ble_service_uuid"],
                    permanent_key=perm_key
                )
                db.add(slot)
            db.commit()
    finally:
        db.close()
    yield

app = FastAPI(
    title=settings.PROJECT_NAME,
    version=settings.VERSION,
    description="ParkinToday Minimalist Slide-to-Unlock Interface.",
    lifespan=lifespan
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    if isinstance(exc, HTTPException):
        return JSONResponse(status_code=exc.status_code, content={"success": False, "error": exc.detail})
    return JSONResponse(status_code=500, content={"success": False, "error": "Internal server error."})

app.include_router(slots.router, prefix=settings.API_V1_STR)
app.include_router(bookings.router, prefix=settings.API_V1_STR)
app.include_router(ble_keys.router, prefix=settings.API_V1_STR)

static_dir = os.path.join(os.path.dirname(__file__), "static")
if os.path.exists(static_dir):
    app.mount("/static", StaticFiles(directory=static_dir), name="static")

@app.get("/", response_class=HTMLResponse)
def get_slide_unlock_dashboard():
    return """<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>ParkinToday - Slide to Unlock</title>
    <link href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css" rel="stylesheet">
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@500;600;700;800&display=swap" rel="stylesheet">
    <style>
        * { box-sizing: border-box; margin: 0; padding: 0; font-family: 'Plus Jakarta Sans', system-ui, -apple-system, sans-serif; }
        body {
            background: #090E14;
            background-image: 
                radial-gradient(circle at 50% 20%, rgba(37, 217, 230, 0.18) 0%, transparent 60%),
                radial-gradient(circle at 50% 80%, rgba(255, 176, 32, 0.12) 0%, transparent 65%);
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
            padding: 20px;
            color: #F1F5F9;
            overflow: hidden;
            user-select: none;
            -webkit-user-select: none;
        }

        /* Glassmorphism Outer Card */
        .glass-card {
            width: 100%;
            max-width: 400px;
            background: rgba(20, 29, 39, 0.72);
            backdrop-filter: blur(32px);
            -webkit-backdrop-filter: blur(32px);
            border: 1.5px solid rgba(255, 255, 255, 0.12);
            border-radius: 40px;
            box-shadow: 
                0 30px 80px rgba(0, 0, 0, 0.7),
                inset 0 1px 1px rgba(255, 255, 255, 0.22);
            padding: 52px 32px 48px;
            display: flex;
            flex-direction: column;
            align-items: center;
            justify-content: center;
            text-align: center;
            position: relative;
        }

        /* Ambient Glow */
        .card-glow {
            position: absolute;
            top: 50%;
            left: 50%;
            transform: translate(-50%, -50%);
            width: 280px;
            height: 280px;
            background: radial-gradient(circle, rgba(37, 217, 230, 0.2) 0%, transparent 70%);
            border-radius: 50%;
            pointer-events: none;
            transition: background 0.6s ease;
            z-index: 0;
        }
        .card-glow.exit-mode {
            background: radial-gradient(circle, rgba(255, 176, 32, 0.2) 0%, transparent 70%);
        }

        /* Top Centered Brand Logo */
        .brand-header {
            display: flex;
            flex-direction: column;
            align-items: center;
            justify-content: center;
            gap: 12px;
            margin-bottom: 46px;
            position: relative;
            z-index: 1;
        }
        .brand-logo-img-wrapper {
            width: 80px;
            height: 80px;
            border-radius: 24px;
            overflow: hidden;
            display: flex;
            align-items: center;
            justify-content: center;
            box-shadow: 0 0 30px rgba(37, 217, 230, 0.45);
            border: 2px solid rgba(37, 217, 230, 0.6);
            background: #0B1118;
            transition: all 0.5s ease;
        }
        .brand-logo-img {
            width: 100%;
            height: 100%;
            object-fit: cover;
            border-radius: 22px;
            display: block;
        }
        .brand-title {
            font-size: 30px;
            font-weight: 800;
            color: #FFF;
            letter-spacing: 0.5px;
        }
        .brand-title span { 
            color: #25D9E6; 
            transition: color 0.5s ease; 
        }

        /* Status Badge */
        .status-badge {
            display: inline-flex;
            align-items: center;
            gap: 8px;
            font-size: 13px;
            color: #94A3B8;
            font-weight: 600;
            margin-bottom: 34px;
            position: relative;
            z-index: 1;
        }
        .status-dot {
            width: 8px;
            height: 8px;
            background: #16C47F;
            border-radius: 50%;
            box-shadow: 0 0 8px #16C47F;
            animation: pulse-dot 2s infinite ease-in-out;
        }
        @keyframes pulse-dot {
            0% { transform: scale(0.9); opacity: 0.6; }
            50% { transform: scale(1.2); opacity: 1; }
            100% { transform: scale(0.9); opacity: 0.6; }
        }

        /* Slide-to-Unlock Container & Track */
        .slider-track {
            position: relative;
            width: 100%;
            height: 72px;
            background: rgba(15, 23, 32, 0.85);
            border: 1.5px solid rgba(255, 255, 255, 0.12);
            border-radius: 36px;
            padding: 5px;
            display: flex;
            align-items: center;
            overflow: hidden;
            box-shadow: inset 0 2px 6px rgba(0, 0, 0, 0.6);
            z-index: 2;
            cursor: pointer;
        }

        /* Glowing Progress Fill along the slider trail */
        .slider-fill {
            position: absolute;
            left: 0;
            top: 0;
            height: 100%;
            width: 72px;
            background: linear-gradient(90deg, rgba(37, 217, 230, 0.35), rgba(37, 217, 230, 0.7));
            border-radius: 36px;
            pointer-events: none;
            transition: width 0.05s linear;
        }
        .slider-fill.exit-mode {
            background: linear-gradient(90deg, rgba(255, 176, 32, 0.35), rgba(255, 176, 32, 0.7));
        }

        /* Shimmering Text inside the Track */
        .slider-text {
            position: absolute;
            left: 0;
            right: 0;
            text-align: center;
            font-size: 15px;
            font-weight: 700;
            letter-spacing: 1.2px;
            pointer-events: none;
            background: linear-gradient(90deg, rgba(255,255,255,0.3) 0%, rgba(255,255,255,0.95) 50%, rgba(255,255,255,0.3) 100%);
            background-size: 200% auto;
            color: transparent;
            -webkit-background-clip: text;
            background-clip: text;
            animation: text-shimmer 2.5s infinite linear;
            padding-left: 54px;
            transition: opacity 0.3s;
        }
        @keyframes text-shimmer {
            0% { background-position: -200% center; }
            100% { background-position: 200% center; }
        }

        /* Draggable Slider Thumb */
        .slider-thumb {
            position: absolute;
            left: 5px;
            top: 5px;
            width: 60px;
            height: 60px;
            border-radius: 50%;
            background: linear-gradient(135deg, #25D9E6, #18BFD1);
            color: #0F1720;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 22px;
            cursor: grab;
            box-shadow: 0 4px 15px rgba(37, 217, 230, 0.6);
            transition: transform 0.05s linear, background 0.4s ease, box-shadow 0.4s ease;
            z-index: 5;
            touch-action: none;
        }
        .slider-thumb:active, .slider-thumb.dragging {
            cursor: grabbing;
            transform: scale(1.06);
            box-shadow: 0 4px 25px rgba(37, 217, 230, 0.9);
        }
        .slider-thumb.exit-mode {
            background: linear-gradient(135deg, #FFB020, #E58E00);
            box-shadow: 0 4px 15px rgba(255, 176, 32, 0.6);
        }

        /* Completed State Pulse */
        .slider-track.completed {
            border-color: #16C47F;
            box-shadow: 0 0 30px rgba(22, 196, 127, 0.4);
        }
        .slider-track.completed .slider-fill {
            width: 100% !important;
            background: #16C47F !important;
        }
        .slider-track.completed .slider-text {
            color: #0F1720 !important;
            background: none !important;
            font-weight: 800;
            padding-left: 0;
        }

        /* Subtitle Note */
        .action-subtext {
            margin-top: 20px;
            font-size: 12px;
            color: #64748B;
            font-weight: 500;
            letter-spacing: 0.5px;
        }
    </style>
</head>
<body>

    <div class="glass-card">
        <div id="cardGlow" class="card-glow"></div>

        <!-- Top: Centered Brand Logo -->
        <div class="brand-header">
            <div id="brandLogoWrap" class="brand-logo-img-wrapper">
                <img src="/static/logo.png" alt="ParkinToday" class="brand-logo-img">
            </div>
            <div class="brand-title">Parkin<span id="brandSpan">Today</span></div>
        </div>

        <!-- Bluetooth Connection Status -->
        <div class="status-badge">
            <div class="status-dot"></div>
            <span id="statusText">Connected</span>
        </div>

        <!-- Center: Interactive Slide-to-Unlock Track -->
        <div class="slider-track" id="sliderTrack">
            <div class="slider-fill" id="sliderFill"></div>
            <div class="slider-text" id="sliderText">SLIDE TO UNLOCK &gt;&gt;</div>
            <div class="slider-thumb" id="sliderThumb">
                <i id="thumbIcon" class="fa-solid fa-lock"></i>
            </div>
        </div>

        <!-- Helper Subtext -->
        <div id="actionSubtext" class="action-subtext">Slide right to lower parking barrier</div>
    </div>

    <script>
        let bookingId = null;
        let permanentKey = null;
        let mode = 'ENTRY'; // 'ENTRY' or 'EXIT'
        let isCompleted = false;

        // Audio synthesizer for slider snap & unlock sound
        const AudioFX = {
            ctx: null,
            init() {
                if (!this.ctx) this.ctx = new (window.AudioContext || window.webkitAudioContext)();
            },
            playSnap() {
                this.init();
                const osc = this.ctx.createOscillator();
                const gain = this.ctx.createGain();
                osc.type = 'sine';
                osc.frequency.setValueAtTime(400, this.ctx.currentTime);
                osc.frequency.exponentialRampToValueAtTime(150, this.ctx.currentTime + 0.04);
                gain.gain.setValueAtTime(0.12, this.ctx.currentTime);
                gain.gain.exponentialRampToValueAtTime(0.01, this.ctx.currentTime + 0.04);
                osc.connect(gain);
                gain.connect(this.ctx.destination);
                osc.start();
                osc.stop(this.ctx.currentTime + 0.04);
            },
            playSuccess() {
                this.init();
                [523.25, 659.25, 783.99, 1046.50].forEach((freq, i) => {
                    const osc = this.ctx.createOscillator();
                    const gain = this.ctx.createGain();
                    osc.type = 'sine';
                    osc.frequency.setValueAtTime(freq, this.ctx.currentTime + i * 0.07);
                    gain.gain.setValueAtTime(0.2, this.ctx.currentTime + i * 0.07);
                    gain.gain.exponentialRampToValueAtTime(0.001, this.ctx.currentTime + i * 0.07 + 0.3);
                    osc.connect(gain);
                    gain.connect(this.ctx.destination);
                    osc.start(this.ctx.currentTime + i * 0.07);
                    osc.stop(this.ctx.currentTime + i * 0.07 + 0.3);
                });
            }
        };

        async function init() {
            try {
                const res = await fetch('/api/v1/bookings/', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({ user_phone: "9876543210", user_name: "Valued Driver", slot_id: "slot_a12" })
                });
                const data = await res.json();
                bookingId = data.id;

                const keyRes = await fetch(`/api/v1/ble/access-key/${bookingId}`);
                const keyData = await keyRes.json();
                permanentKey = keyData.permanent_key;
            } catch (err) {
                console.error("Init failed:", err);
            }
        }

        async function computeHMAC(keyStr, msgStr) {
            const encoder = new TextEncoder();
            const cryptoKey = await crypto.subtle.importKey(
                'raw', encoder.encode(keyStr),
                { name: 'HMAC', hash: 'SHA-256' },
                false, ['sign']
            );
            const signature = await crypto.subtle.sign('HMAC', cryptoKey, encoder.encode(msgStr));
            return Array.from(new Uint8Array(signature)).map(b => b.toString(16).padStart(2, '0')).join('');
        }

        // --- Drag Physics & Touch Handlers ---
        const track = document.getElementById('sliderTrack');
        const thumb = document.getElementById('sliderThumb');
        const fill = document.getElementById('sliderFill');
        const text = document.getElementById('sliderText');
        const thumbIcon = document.getElementById('thumbIcon');
        const cardGlow = document.getElementById('cardGlow');
        const brandLogoWrap = document.getElementById('brandLogoWrap');
        const brandSpan = document.getElementById('brandSpan');
        const statusText = document.getElementById('statusText');
        const actionSubtext = document.getElementById('actionSubtext');

        let isDragging = false;
        let startX = 0;
        let currentX = 0;
        let maxSlide = 0;

        function updateBounds() {
            maxSlide = track.clientWidth - thumb.clientWidth - 10;
        }
        window.addEventListener('resize', updateBounds);
        updateBounds();

        function onStart(e) {
            if (isCompleted) return;
            isDragging = true;
            thumb.classList.add('dragging');
            startX = (e.touches ? e.touches[0].clientX : e.clientX) - currentX;
            thumb.style.transition = 'none';
            fill.style.transition = 'none';
        }

        function onMove(e) {
            if (!isDragging) return;
            const clientX = e.touches ? e.touches[0].clientX : e.clientX;
            currentX = Math.max(0, Math.min(clientX - startX, maxSlide));

            thumb.style.transform = `translateX(${currentX}px)`;
            fill.style.width = `${currentX + 60}px`;

            // Fade out the track text as user slides right
            const opacity = 1 - (currentX / maxSlide) * 1.5;
            text.style.opacity = Math.max(0, opacity);
        }

        async function onEnd() {
            if (!isDragging) return;
            isDragging = false;
            thumb.classList.remove('dragging');

            if (currentX >= maxSlide * 0.88) {
                // Succeeded! Lock into fully unlocked position
                currentX = maxSlide;
                thumb.style.transition = 'transform 0.2s ease';
                thumb.style.transform = `translateX(${currentX}px)`;
                fill.style.transition = 'width 0.2s ease';
                fill.style.width = '100%';
                await triggerUnlock();
            } else {
                // Snapped back!
                AudioFX.playSnap();
                currentX = 0;
                thumb.style.transition = 'transform 0.35s cubic-bezier(0.34, 1.56, 0.64, 1)';
                thumb.style.transform = `translateX(0px)`;
                fill.style.transition = 'width 0.35s ease';
                fill.style.width = `72px`;
                text.style.opacity = '1';
            }
        }

        thumb.addEventListener('mousedown', onStart);
        window.addEventListener('mousemove', onMove);
        window.addEventListener('mouseup', onEnd);

        thumb.addEventListener('touchstart', onStart, { passive: true });
        window.addEventListener('touchmove', onMove, { passive: true });
        window.addEventListener('touchend', onEnd);

        async function triggerUnlock() {
            isCompleted = true;
            AudioFX.playSuccess();
            thumbIcon.className = 'fa-solid fa-lock-open';
            track.classList.add('completed');
            text.innerText = 'UNLOCKED!';
            text.style.opacity = '1';

            try {
                // Execute BLE Nonce + HMAC Challenge Response
                const nonce = Array.from(crypto.getRandomValues(new Uint8Array(16)))
                    .map(b => b.toString(16).padStart(2, '0')).join('');
                const signature = await computeHMAC(permanentKey, nonce);

                await fetch('/api/v1/ble/simulate-handshake', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({ slot_id: "slot_a12", nonce: nonce, response_hmac: signature })
                });

                await fetch('/api/v1/ble/unlock-action', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({ booking_id: bookingId, unlock_type: mode })
                });

                if (mode === 'ENTRY') {
                    statusText.innerText = "Connected";
                    actionSubtext.innerText = "Barrier lowered. Preparing departure slider...";

                    setTimeout(() => {
                        // Switch to Exit Mode
                        mode = 'EXIT';
                        isCompleted = false;
                        track.classList.remove('completed');
                        currentX = 0;
                        thumb.style.transition = 'transform 0.4s ease';
                        thumb.style.transform = `translateX(0px)`;
                        fill.style.transition = 'width 0.4s ease';
                        fill.style.width = `72px`;
                        thumbIcon.className = 'fa-solid fa-lock';

                        thumb.classList.add('exit-mode');
                        fill.classList.add('exit-mode');
                        cardGlow.classList.add('exit-mode');
                        brandLogoWrap.style.borderColor = "#FFB020";
                        brandLogoWrap.style.boxShadow = "0 0 30px rgba(255, 176, 32, 0.55)";
                        brandSpan.style.color = "#FFB020";

                        text.innerText = "SLIDE TO EXIT >>";
                        text.style.opacity = '1';
                        statusText.innerText = "Connected";
                        actionSubtext.innerText = "Slide right to lower barrier and leave";
                    }, 2800);

                } else {
                    statusText.innerText = "Connected";
                    actionSubtext.innerText = "Barrier unlocked for departure.";
                }

            } catch (err) {
                console.error("Unlock failed:", err);
            }
        }

        window.onload = init;
    </script>
</body>
</html>
"""
