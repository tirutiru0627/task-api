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
// 400
{ "detail": "No fields to update" }

// 404
{ "detail": "Task not found" }

// 409（タイトル重複）
{ "detail": "Task with this title already exists" }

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

# コンテナを起動する（マイグレーションも自動実行される）
docker compose up -d
```

## テストの実行方法
テスト用イメージ（Dockerfile.test）を使用する。本番イメージにはテストコードを含めないため分離している。

```bash
# テストコンテナを起動してpytestを実行する（終了後コンテナを削除）
docker compose --profile test run --rm test
```

## 静的解析の実行方法
```bash
# テストイメージをビルドして静的解析を実行する
docker build -f Dockerfile.test -t task-api-test .

# コードフォーマット
docker run --rm task-api-test black --check .

# Linting
docker run --rm task-api-test flake8 .

# 型チェック
docker run --rm task-api-test mypy app/
```

## 設計判断
本番運用を意識して行った設計判断の理由を記載する。

### ステップ3（API構築）での設計判断

| 観点 | 選択 | 理由 | 活きる場面 |
|------|------|------|-----------|
| テーブル管理 | Alembic | カラム追加などの変更履歴を管理するため。`Base.metadata.create_all` は変更履歴が残らないため不採用 | - |
| エラーハンドリング | API仕様書に沿った形式（400/404/409/422/500） | レスポンス形式を統一しフロントエンドが扱いやすい形にするため | - |
| 依存関係管理 | requirements.txtでバージョン固定 | 本番環境での再現性を保つため（例：fastapi==0.115.0） | - |
| 静的解析 | flake8 / black / mypy | コード品質・型安全性を担保するため | ステップ6（CI/CD）：PRマージ時に自動実行される |
| テスト | pytest（正常系・異常系） | APIの動作を自動検証するため | ステップ6（CI/CD）：PRマージ時に自動実行される |
| 設定管理 | 環境変数（python-dotenv） | DB接続情報・シークレットをハードコーディングしない | ステップ4（AWSデプロイ）：ECSタスク定義にそのまま渡せる / ステップ5（Terraform IaC）：ECSタスク定義のコード化時にそのまま使える |
| ベースイメージ | python:3.12-slim | glibcベースでPyPIパッケージの互換性が高く実務での実績が多い。Alpineはmusl libcベースのため依存ライブラリのビルド失敗リスクがある | - |
| MySQLバージョン | 8.4 LTS | 8.0はコミュニティEOLが2026年4月のため新規採用には不適。8.4は2032年4月までサポートで本番運用を意識した選定 | ステップ4（AWSデプロイ）：RDSのバージョン選定に直結 |
| Dockerfile | マルチステージビルド・非rootユーザ | イメージサイズを削減しセキュリティを確保するため | ステップ4（AWSデプロイ）：ECRにそのまま使える品質でECSのpull時間・コストを最適化できる / ステップ6（CI/CD）：CDパイプラインでビルド・ECRプッシュに使われる |
| ログ形式 | JSON形式（標準出力） | 構造化ログにすることで検索・フィルタリングがしやすいため | ステップ4（AWSデプロイ）：CloudWatch Logsがそのまま収集・検索できる |
| マイグレーション実行タイミング | APIコンテナ起動時に `alembic upgrade head` を実行 | `docker compose up` 一発でCRUDまで動く状態にするため。ECSワンショットタスクで別途実行する方法もあるが、ポートフォリオ規模では起動時実行がシンプル | ステップ4（AWSデプロイ）：ECSでのマイグレーション実行方法の判断に直結 |
| Dockerfileの分割 | 本番用（`Dockerfile`）とテスト用（`Dockerfile.test`）を分離 | 本番イメージにテストコード・静的解析設定を含めないことでイメージサイズ削減とセキュリティ向上を両立するため | ステップ6（CI/CD）：CIでテストイメージをビルドしてpytestを実行する構成にそのまま使える |

### ステップ4（AWS構築）での設計判断

| 観点 | 選択 | 理由 | 活きる場面 |
|------|------|------|-----------|
| DB接続情報管理 | Parameter Store（SecureString） | DB パスワードをタスク定義に平文で書くと CloudTrail・コンソール・Terraform state など複数箇所に残る。Parameter Store SecureString（無料枠あり）を使いコンテナ起動時に復号して渡す。Secrets Managerと同等の評価でコストを抑えられるため採用 | ステップ5（Terraform IaC）：variable の description にそのまま転記できる |
| IAMロール設計 | タスク実行ロールとタスクロールを分離 | タスク実行ロール（ECR pull・CloudWatch Logs書き込み）とタスクロール（Secrets Manager/Parameter Store参照）は責務が異なる。混在させると過剰な権限付与になる | ステップ5（Terraform IaC）：aws_iam_role を2つ定義する構成がそのまま使える |
| VPC/サブネット分離 | Public（ALBのみ）/ Private（ECS・RDS）の2層構成 | ECS・RDS をインターネットから直接到達不能な Private サブネットに置きアタックサーフェスを最小化。ECS から外部（ECR・CloudWatch）への通信は NAT GW 経由 | ステップ5（Terraform IaC）：サブネット分離構成がそのままコード化できる |
| セキュリティグループ設計 | ALB SG → ECS SG → RDS SG の参照チェーン | IP アドレスでの許可は環境変化に脆弱。SG ID 参照にすることで「ALBからのみECSへ」「ECSからのみRDSへ」という意図が設定値として明示される | ステップ5（Terraform IaC）：aws_security_group_rule の依存関係がそのまま使える |
| HTTPS化 | ACM証明書 + ALBリスナー（443） + HTTP→HTTPSリダイレクト（80→443） | カスタムドメインでの HTTPS は課題の動作確認要件。ACM は証明書発行・更新が無料 | - |
| ログ出力設計 | awslogs ドライバーで CloudWatch Logs へ出力 | ECS Fargate は標準で awslogs をサポート。ステップ3で JSON 形式にしているため CloudWatch Logs Insights でのフィルタリングがそのまま使える | - |
| ECSタスクサイズ | 0.25vCPU / 0.5GB（Fargate最小構成） | ポートフォリオのトラフィック規模では十分。コスト最小化を優先 | ステップ5（Terraform IaC）：タスク定義のコード化時にそのまま使える |
| RDSインスタンスタイプ | db.t4g.micro | t3.micro と性能同等で約10%安価。ARM Graviton2ベース | ステップ5（Terraform IaC）：RDS リソース定義にそのまま使える |
| Auto Scaling | 最小1・最大3タスク・CPU使用率70% | 最小1で常時稼働保証。CPU 70% しきい値はタスク起動（約30秒）中のレスポンス劣化を防ぐ余裕を持たせるため | - |
| RDSマルチAZ | Primary（AZ-a）+ Standby（AZ-c） | 構成図に沿ってマルチAZ構成を採用。AZ障害時にスタンバイへ自動フェイルオーバーできる | ステップ5（Terraform IaC）：multi_az = true でそのままコード化できる |
| RDSバックアップ | 自動バックアップ保持期間7日 | デフォルト1日では障害発生から気づくまでの時間を考えると復元できないケースがある | - |
| ALBヘルスチェック | /health エンドポイント・200応答確認 | 起動途中のタスクへのトラフィック流入を防ぐ。ステップ3で /health を実装済みのためそのまま使える | - |
| コストモニタリング | AWS Budgets で月次アラート設定 | NAT GW（$0.045/時間）・ALB（$0.008/時間）・RDS（$0.016〜/時間）は停止忘れで想定外の課金が発生する | - |
