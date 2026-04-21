# task-api

## 概要
FastAPIで構築したタスク管理CRUD API。本番運用を意識した設計・品質管理・コンテナ化を行っている。

## 技術スタック
| カテゴリ | 技術 |
|---------|------|
| フレームワーク | FastAPI |
| ORM | SQLAlchemy |
| DB | MySQL |
| マイグレーション | Alembic |
| コンテナ | Docker / Docker Compose |
| テスト | pytest |
| 静的解析 | flake8 / black / mypy |

## エンドポイント一覧

| メソッド | パス | 説明 |
|---------|------|------|
| GET | /health | ヘルスチェック |
| POST | /api/v1/tasks | タスク作成 |
| GET | /api/v1/tasks | タスク一覧取得 |
| GET | /api/v1/tasks/{task_id} | タスク詳細取得 |
| PATCH | /api/v1/tasks/{task_id} | タスク更新 |
| DELETE | /api/v1/tasks/{task_id} | タスク削除 |

### リクエスト/レスポンス例

**GET /health**
```json
// レスポンス（200）
{ "status": "ok" }
```

---

**POST /api/v1/tasks**
```json
// リクエスト
{
  "title": "タスクのタイトル",
  "description": "詳細説明（任意）",
  "status": "todo"
}

// レスポンス（201）
{
  "id": 1,
  "title": "タスクのタイトル",
  "description": "詳細説明",
  "status": "todo",
  "created_at": "2024-01-01T00:00:00",
  "updated_at": "2024-01-01T00:00:00"
}
```

---

**GET /api/v1/tasks**
```json
// レスポンス（200）
[
  {
    "id": 1,
    "title": "タスクのタイトル",
    "description": "詳細説明",
    "status": "todo",
    "created_at": "2024-01-01T00:00:00",
    "updated_at": "2024-01-01T00:00:00"
  }
]
```

---

**GET /api/v1/tasks/{task_id}**
```json
// レスポンス（200）
{
  "id": 1,
  "title": "タスクのタイトル",
  "description": "詳細説明",
  "status": "todo",
  "created_at": "2024-01-01T00:00:00",
  "updated_at": "2024-01-01T00:00:00"
}
```

---

**PATCH /api/v1/tasks/{task_id}**
```json
// リクエスト（変更するフィールドのみ指定）
{
  "status": "in_progress"
}

// レスポンス（200）
{
  "id": 1,
  "title": "タスクのタイトル",
  "description": "詳細説明",
  "status": "in_progress",
  "created_at": "2024-01-01T00:00:00",
  "updated_at": "2024-01-01T00:00:01"
}
```

---

**DELETE /api/v1/tasks/{task_id}**
```
// レスポンス（204 No Content）
```

---

**エラーレスポンス**
```json
// 404
{ "detail": "Task not found" }

// 422（バリデーションエラー）
{ "detail": [{ "loc": ["body", "title"], "msg": "...", "type": "..." }] }

// 500
{ "detail": "Internal server error" }
```

---

## ローカル環境のセットアップ
```bash
# 環境変数を設定する
cp .env.example .env

# コンテナを起動する
docker compose up -d

# マイグレーションを適用する
docker compose exec api alembic upgrade head
```

## テストの実行方法
```bash
docker compose exec api python -m pytest tests/ -v
```

## 静的解析の実行方法
```bash
# コードフォーマット
docker compose exec api black .

# Linting
docker compose exec api flake8 .

# 型チェック
docker compose exec api mypy app/
```

## 設計判断
本番運用を意識して行った設計判断の理由を記載する。

### ステップ3（API構築）での設計判断

| 観点 | 選択 | 理由 | 活きる場面 |
|------|------|------|-----------|
| テーブル管理 | Alembic | カラム追加などの変更履歴を管理するため。`Base.metadata.create_all` は変更履歴が残らないため不採用 | - |
| エラーハンドリング | API仕様書に沿った形式（400/404/409/500） | レスポンス形式を統一しフロントエンドが扱いやすい形にするため | - |
| 依存関係管理 | requirements.txtでバージョン固定 | 本番環境での再現性を保つため（例：fastapi==0.115.0） | - |
| 静的解析 | flake8 / black / mypy | コード品質・型安全性を担保するため | ステップ6（CI/CD）：PRマージ時に自動実行される |
| テスト | pytest（正常系・異常系） | APIの動作を自動検証するため | ステップ6（CI/CD）：PRマージ時に自動実行される |
| 設定管理 | 環境変数（python-dotenv） | DB接続情報・シークレットをハードコーディングしない | ステップ4（AWSデプロイ）：ECSタスク定義にそのまま渡せる / ステップ5（Terraform IaC）：ECSタスク定義のコード化時にそのまま使える |
| ベースイメージ | python:3.12-slim | glibcベースでPyPIパッケージの互換性が高く実務での実績が多い。Alpineはmusl libcベースのため依存ライブラリのビルド失敗リスクがある | - |
| MySQLバージョン | 8.4 LTS | 8.0はコミュニティEOLが2026年4月のため新規採用には不適。8.4は2032年4月までサポートで本番運用を意識した選定 | ステップ4（AWSデプロイ）：RDSのバージョン選定に直結 |
| Dockerfile | マルチステージビルド・非rootユーザ | イメージサイズを削減しセキュリティを確保するため | ステップ4（AWSデプロイ）：ECRにそのまま使える品質でECSのpull時間・コストを最適化できる / ステップ6（CI/CD）：CDパイプラインでビルド・ECRプッシュに使われる |
| ログ形式 | JSON形式（標準出力） | 構造化ログにすることで検索・フィルタリングがしやすいため | ステップ4（AWSデプロイ）：CloudWatch Logsがそのまま収集・検索できる |
