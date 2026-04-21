# --- ビルドステージ ---
FROM python:3.12-slim AS builder

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir --user -r requirements.txt


# --- 実行ステージ ---
FROM python:3.12-slim

WORKDIR /app

# 非rootユーザーを作成
RUN useradd --create-home appuser

# ビルドステージの依存関係をコピー
COPY --from=builder /root/.local /home/appuser/.local

COPY app/ ./app/
COPY alembic/ ./alembic/
COPY alembic.ini .
COPY tests/ ./tests/
COPY .flake8 pyproject.toml ./

RUN chown -R appuser:appuser /app/app /app/alembic /app/tests && chmod 777 /app

USER appuser

ENV PATH=/home/appuser/.local/bin:$PATH

EXPOSE 8000

CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
