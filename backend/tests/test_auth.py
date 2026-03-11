from app.auth import hash_password, verify_password


def test_password_hash_and_verify():
    password = "123456"

    hashed = hash_password(password)

    # Проверяем, что хэш не равен самому паролю
    assert hashed != password

    # Проверяем, что пароль корректно проходит проверку
    assert verify_password(password, hashed) is True

    # Проверяем, что неправильный пароль не проходит
    assert verify_password("wrong_password", hashed) is False