from pydantic import BaseModel, EmailStr, Field
from datetime import date

# ---- Auth ----
class RegisterIn(BaseModel):
    full_name: str = Field(min_length=2, max_length=150)
    email: EmailStr | None = None
    phone: str | None = None
    password: str = Field(min_length=6, max_length=128)

class LoginIn(BaseModel):
    email: EmailStr | None = None
    phone: str | None = None
    password: str

class TokenOut(BaseModel):
    access_token: str
    token_type: str = "bearer"

# ---- Rooms ----
class RoomOut(BaseModel):
    room_id: int
    room_number: str
    room_type: str
    capacity: int
    price_per_night: float
    status: str

# ---- Bookings ----
class BookingCreateIn(BaseModel):
    room_id: int
    date_from: date
    date_to: date
    guests_count: int = Field(gt=0)

class BookingOut(BaseModel):
    booking_id: int
    room_id: int
    user_id: int
    date_from: date
    date_to: date
    guests_count: int
    status: str

# ---- Notifications ----
class NotificationOut(BaseModel):
    notification_id: int
    user_id: int
    booking_id: int | None
    type: str
    message: str
    is_read: bool