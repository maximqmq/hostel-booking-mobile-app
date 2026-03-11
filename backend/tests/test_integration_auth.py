from fastapi.testclient import TestClient
from app.main import app
import uuid

client = TestClient(app)


def test_register_and_login():
    # Генерируем уникальный email каждый раз
    unique_email = f"test_{uuid.uuid4()}@example.com"

    register_data = {
        "full_name": "Test User",
        "email": unique_email,
        "phone": None,
        "password": "123456"
    }

    response = client.post("/auth/register", json=register_data)

    assert response.status_code == 200
    assert "access_token" in response.json()

    login_data = {
        "email": unique_email,
        "phone": None,
        "password": "123456"
    }

    response = client.post("/auth/login", json=login_data)

    assert response.status_code == 200
    assert "access_token" in response.json()