"""Tests that must pass before GitHub Actions publishes the image."""

from app import create_app


def test_index_returns_message_and_version(monkeypatch):
    monkeypatch.setenv("APP_VERSION", "test-version")
    client = create_app().test_client()

    response = client.get("/")

    assert response.status_code == 200
    assert response.get_json() == {
        "message": "Hello from the Session 10 AWS application!",
        "version": "test-version",
    }


def test_health_endpoint_is_healthy():
    client = create_app().test_client()

    response = client.get("/health")

    assert response.status_code == 200
    assert response.get_json() == {"status": "healthy"}
