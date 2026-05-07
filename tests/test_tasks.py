import os

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

from app.database import Base, get_db
from app.main import app

# CIではDATABASE_URL環境変数（MySQL）を優先し、未設定時はSQLite（ローカル用）にフォールバックする
TEST_DATABASE_URL = os.getenv("DATABASE_URL", "sqlite:///./test.db")

if TEST_DATABASE_URL.startswith("sqlite"):
    engine = create_engine(TEST_DATABASE_URL, connect_args={"check_same_thread": False})
else:
    engine = create_engine(TEST_DATABASE_URL)
TestingSessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)


def override_get_db():
    db = TestingSessionLocal()
    try:
        yield db
    finally:
        db.close()


@pytest.fixture(autouse=True)
def setup_db():
    Base.metadata.create_all(bind=engine)
    app.dependency_overrides[get_db] = override_get_db
    yield
    Base.metadata.drop_all(bind=engine)
    app.dependency_overrides.clear()


client = TestClient(app)


# --- 正常系 ---


def test_health():
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok"}


def test_create_task():
    response = client.post(
        "/api/v1/tasks", json={"title": "Test task", "status": "todo"}
    )
    assert response.status_code == 201
    data = response.json()
    assert data["title"] == "Test task"
    assert data["status"] == "todo"
    assert "id" in data


def test_list_tasks():
    client.post("/api/v1/tasks", json={"title": "Task 1", "status": "todo"})
    client.post("/api/v1/tasks", json={"title": "Task 2", "status": "done"})
    response = client.get("/api/v1/tasks")
    assert response.status_code == 200
    assert len(response.json()) == 2


def test_get_task():
    created = client.post(
        "/api/v1/tasks", json={"title": "Get me", "status": "todo"}
    ).json()
    response = client.get(f"/api/v1/tasks/{created['id']}")
    assert response.status_code == 200
    assert response.json()["title"] == "Get me"


def test_update_task():
    created = client.post(
        "/api/v1/tasks", json={"title": "Old title", "status": "todo"}
    ).json()
    response = client.put(
        f"/api/v1/tasks/{created['id']}",
        json={"title": "New title", "status": "in_progress"},
    )
    assert response.status_code == 200
    data = response.json()
    assert data["title"] == "New title"
    assert data["status"] == "in_progress"


def test_delete_task():
    created = client.post(
        "/api/v1/tasks", json={"title": "Delete me", "status": "todo"}
    ).json()
    response = client.delete(f"/api/v1/tasks/{created['id']}")
    assert response.status_code == 204
    get_response = client.get(f"/api/v1/tasks/{created['id']}")
    assert get_response.status_code == 404


# --- 異常系 ---


def test_get_task_not_found():
    response = client.get("/api/v1/tasks/9999")
    assert response.status_code == 404


def test_update_task_not_found():
    response = client.put("/api/v1/tasks/9999", json={"title": "x", "status": "todo"})
    assert response.status_code == 404


def test_delete_task_not_found():
    response = client.delete("/api/v1/tasks/9999")
    assert response.status_code == 404


def test_create_task_missing_title():
    response = client.post("/api/v1/tasks", json={"status": "todo"})
    assert response.status_code == 422


def test_create_task_title_too_long():
    response = client.post("/api/v1/tasks", json={"title": "a" * 101, "status": "todo"})
    assert response.status_code == 422


def test_create_task_invalid_status():
    response = client.post("/api/v1/tasks", json={"title": "Test", "status": "invalid"})
    assert response.status_code == 422


def test_create_task_duplicate_title():
    client.post("/api/v1/tasks", json={"title": "Duplicate", "status": "todo"})
    response = client.post(
        "/api/v1/tasks", json={"title": "Duplicate", "status": "todo"}
    )
    assert response.status_code == 409


def test_update_task_duplicate_title():
    client.post("/api/v1/tasks", json={"title": "Task A", "status": "todo"})
    created = client.post(
        "/api/v1/tasks", json={"title": "Task B", "status": "todo"}
    ).json()
    response = client.put(
        f"/api/v1/tasks/{created['id']}",
        json={"title": "Task A", "status": "todo"},
    )
    assert response.status_code == 409


def test_update_task_missing_required_fields():
    created = client.post(
        "/api/v1/tasks", json={"title": "Task", "status": "todo"}
    ).json()
    response = client.put(f"/api/v1/tasks/{created['id']}", json={})
    assert response.status_code == 422
