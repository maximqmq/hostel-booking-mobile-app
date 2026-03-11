from fastapi import FastAPI, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import select, and_
from datetime import date
from .db import get_db
from .models import User, Role, Room, Booking, Notification
from .schemas import (
    RegisterIn, LoginIn, TokenOut,
    RoomOut, BookingCreateIn, BookingOut, NotificationOut
)
from .auth import hash_password, verify_password, create_access_token, get_current_user, require_admin

app = FastAPI(title="Hostel API", version="1.0")

# ---- helper: create notification ----
def create_notification(db: Session, user_id: int, booking_id: int | None, type_: str, message: str) -> None:
    n = Notification(user_id=user_id, booking_id=booking_id, type=type_, message=message, is_read=False)
    db.add(n)

# ---- ensure roles exist (id=1 client, id=2 admin) ----
@app.on_event("startup")
def ensure_roles():
    # This runs once when app starts. If roles already exist, it does nothing.
    from .db import SessionLocal
    db = SessionLocal()
    try:
        roles = db.execute(select(Role)).scalars().all()
        if not roles:
            db.add_all([Role(name="Клиент"), Role(name="Администратор")])
            db.commit()
    finally:
        db.close()

# ---------------- AUTH ----------------
@app.post("/auth/register", response_model=TokenOut)
def register(data: RegisterIn, db: Session = Depends(get_db)):
    if not data.email and not data.phone:
        raise HTTPException(400, "Нужно указать email или телефон")

    if data.email:
        exists = db.execute(select(User).where(User.email == data.email)).scalar_one_or_none()
        if exists:
            raise HTTPException(409, "Email уже зарегистрирован")
    if data.phone:
        exists = db.execute(select(User).where(User.phone == data.phone)).scalar_one_or_none()
        if exists:
            raise HTTPException(409, "Телефон уже зарегистрирован")

    user = User(
        full_name=data.full_name,
        email=str(data.email) if data.email else None,
        phone=data.phone,
        password_hash=hash_password(data.password),
        role_id=1,  # Клиент
    )
    db.add(user)
    db.commit()
    db.refresh(user)

    token = create_access_token(subject=user.email or user.phone or "user", user_id=user.user_id)
    return TokenOut(access_token=token)

@app.post("/auth/login", response_model=TokenOut)
def login(data: LoginIn, db: Session = Depends(get_db)):
    if not data.email and not data.phone:
        raise HTTPException(400, "Нужно указать email или телефон")

    q = select(User)
    if data.email:
        q = q.where(User.email == str(data.email))
    else:
        q = q.where(User.phone == data.phone)

    user = db.execute(q).scalar_one_or_none()
    if not user or not verify_password(data.password, user.password_hash):
        raise HTTPException(401, "Неверные учетные данные")

    token = create_access_token(subject=user.email or user.phone or "user", user_id=user.user_id)
    return TokenOut(access_token=token)

# ---------------- ROOMS ----------------
@app.get("/rooms", response_model=list[RoomOut])
def list_rooms(db: Session = Depends(get_db)):
    rooms = db.execute(select(Room).order_by(Room.room_number)).scalars().all()
    return [
        RoomOut(
            room_id=r.room_id,
            room_number=r.room_number,
            room_type=r.room_type,
            capacity=r.capacity,
            price_per_night=float(r.price_per_night),
            status=r.status,
        )
        for r in rooms
    ]

@app.post("/admin/rooms", response_model=RoomOut)
def create_room(
    room_number: str,
    room_type: str,
    capacity: int,
    price_per_night: float,
    status: str = "active",
    db: Session = Depends(get_db),
    _: User = Depends(require_admin),
):
    r = Room(
        room_number=room_number,
        room_type=room_type,
        capacity=capacity,
        price_per_night=price_per_night,
        status=status,
    )
    db.add(r)
    db.commit()
    db.refresh(r)
    return RoomOut(
        room_id=r.room_id,
        room_number=r.room_number,
        room_type=r.room_type,
        capacity=r.capacity,
        price_per_night=float(r.price_per_night),
        status=r.status,
    )

# ---------------- BOOKINGS ----------------
def dates_overlap(a_from: date, a_to: date, b_from: date, b_to: date) -> bool:
    # overlap if: a_from < b_to AND b_from < a_to
    return a_from < b_to and b_from < a_to

@app.post("/bookings", response_model=BookingOut)
def create_booking(
    data: BookingCreateIn,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    if data.date_from >= data.date_to:
        raise HTTPException(400, "date_from должна быть меньше date_to")

    room = db.get(Room, data.room_id)
    if not room:
        raise HTTPException(404, "Номер не найден")
    if room.status != "active":
        raise HTTPException(400, "Номер недоступен (status != active)")
    if data.guests_count > room.capacity:
        raise HTTPException(400, "Количество гостей превышает вместимость номера")

    # check conflicts:
    # existing where same room AND dates overlap AND status not cancelled
    conflict_q = select(Booking).where(
        and_(
            Booking.room_id == data.room_id,
            Booking.status != "cancelled",
            Booking.date_from < data.date_to,
            data.date_from < Booking.date_to,
        )
    )
    conflict = db.execute(conflict_q).scalar_one_or_none()
    if conflict:
        raise HTTPException(409, "На выбранные даты номер уже забронирован")

    booking = Booking(
        user_id=user.user_id,
        room_id=data.room_id,
        date_from=data.date_from,
        date_to=data.date_to,
        guests_count=data.guests_count,
        status="created",
    )
    db.add(booking)
    db.commit()
    db.refresh(booking)

    create_notification(
        db, user.user_id, booking.booking_id,
        "booking_created",
        f"Бронирование №{booking.booking_id} создано (с {booking.date_from} по {booking.date_to})."
    )
    db.commit()

    return BookingOut(
        booking_id=booking.booking_id,
        room_id=booking.room_id,
        user_id=booking.user_id,
        date_from=booking.date_from,
        date_to=booking.date_to,
        guests_count=booking.guests_count,
        status=booking.status,
    )

@app.get("/bookings", response_model=list[BookingOut])
def my_bookings(db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    rows = db.execute(select(Booking).where(Booking.user_id == user.user_id).order_by(Booking.created_at.desc())).scalars().all()
    return [
        BookingOut(
            booking_id=b.booking_id,
            room_id=b.room_id,
            user_id=b.user_id,
            date_from=b.date_from,
            date_to=b.date_to,
            guests_count=b.guests_count,
            status=b.status,
        ) for b in rows
    ]

@app.post("/bookings/{booking_id}/cancel", response_model=BookingOut)
def cancel_booking(booking_id: int, db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    b = db.get(Booking, booking_id)
    if not b:
        raise HTTPException(404, "Бронирование не найдено")
    if b.user_id != user.user_id:
        raise HTTPException(403, "Нельзя отменить чужое бронирование")
    if b.status == "cancelled":
        raise HTTPException(400, "Бронирование уже отменено")

    b.status = "cancelled"
    create_notification(
        db, user.user_id, b.booking_id,
        "booking_cancelled",
        f"Бронирование №{b.booking_id} отменено."
    )
    db.commit()

    return BookingOut(
        booking_id=b.booking_id,
        room_id=b.room_id,
        user_id=b.user_id,
        date_from=b.date_from,
        date_to=b.date_to,
        guests_count=b.guests_count,
        status=b.status,
    )

# ---------------- NOTIFICATIONS ----------------
@app.get("/notifications", response_model=list[NotificationOut])
def my_notifications(db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    rows = db.execute(select(Notification).where(Notification.user_id == user.user_id).order_by(Notification.created_at.desc())).scalars().all()
    return [
        NotificationOut(
            notification_id=n.notification_id,
            user_id=n.user_id,
            booking_id=n.booking_id,
            type=n.type,
            message=n.message,
            is_read=n.is_read
        )
        for n in rows
    ]