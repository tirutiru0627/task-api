# task-api

## 概要
FastAPIで構築したタスク管理CRUD API。本番運用を意識した設計・品質管理・コンテナ化を行っている。

## AWS構成図

![AWS構成図](docs/aws-architecture.png)

主な設計上の特徴：
- **HTTPS化・マルチAZ構成**：ALB + ACM でHTTPS終端、AZ-a / AZ-c の2AZ構成で可用性を確保
- **IaC（Terraform）**：VPC・ECS・RDS・ALB・Route53・ACMをすべてコード管理し、S3+DynamoDBでtfstateを管理
- **CI/CD（GitHub Actions + OIDC）**：アクセスキー不要のOIDC認証でECRへのイメージPushとECSデプロイを自動化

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
| コンテナレジストリ | Amazon ECR |
| コンテナ実行 | Amazon ECS Fargate |
| DB（本番） | Amazon RDS MySQL 8.4 |
| ロードバランサー | Amazon ALB |
| シークレット管理 | AWS Systems Manager Parameter Store |
| DNS | Amazon Route53 |
| 証明書 | AWS Certificate Manager |

## デプロイ済みURL
`https://task-api-06277260.link`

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

## Terraform

### ディレクトリ構成

```
terraform/
├── backend.tf          # S3バックエンド設定
├── versions.tf         # TerraformとAWS Providerのバージョン制約
├── variables.tf        # 変数定義
├── locals.tf           # name_prefix・common_tags などの共通値
├── main.tf             # モジュール呼び出し
├── outputs.tf          # ECR URL・ALB DNS名などの出力値
├── terraform.tfvars    # 実際の変数値（.gitignore 対象）
├── terraform.tfvars.example  # 設定例（コミット対象）
└── modules/
    ├── network/        # VPC・サブネット・IGW・NAT GW・SG
    ├── database/       # RDS・DB サブネットグループ
    └── app/            # ECR・ECS・ALB・Auto Scaling・IAM・ACM・Route 53
```

### モジュールの説明

| モジュール | 管理リソース |
|-----------|------------|
| network | VPC・パブリック/プライベートサブネット・IGW・NAT GW・ルートテーブル・セキュリティグループ（ALB/ECS/RDS） |
| database | RDS（MySQL 8.4 マルチAZ）・DB サブネットグループ |
| app | ECR（ライフサイクルポリシー含む）・CloudWatch Logs・Parameter Store（DATABASE_URL）・IAM ロール（タスク実行ロール・タスクロール）・ECS クラスター（Container Insights有効）/タスク定義/サービス・ALB（アクセスログS3出力）・ターゲットグループ・リスナー・Auto Scaling・ACM証明書（DNS検証）・Route 53 レコード（ALBエイリアス・ACM検証CNAME）・S3バケット（ALBアクセスログ保存） |

### terraform apply の実行手順

```bash
cd terraform

# 1. tfvars を作成する（exampleをコピーして値を設定する）
cp terraform.tfvars.example terraform.tfvars
# terraform.tfvars の db_password・db_connection_string を編集する

# 2. 初期化
terraform init

# 3. 差分確認
terraform plan

# 4. 適用（モジュール単位で段階的に実行する）
terraform apply -target=module.network -auto-approve
terraform apply -target=module.database -auto-approve
terraform apply -target=module.app -auto-approve
```

### 環境の削除手順（terraform destroy）

```bash
cd terraform

# 全リソースを削除する（NAT GW・RDS が含まれるため数分かかる）
terraform destroy -auto-approve
```

> **注意**：Route53ホストゾーン自体はTerraform管理外（既存リソースを `data` ソースで参照）のため、削除対象に含まれない。ACM証明書・Route53レコードはTerraform管理対象のため `terraform destroy` で削除される。

---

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

### ステップ5（Terraform IaC）での設計判断

| 観点 | 選択 | 理由 | 活きる場面 |
|------|------|------|-----------|
| モジュール分割 | network・database・app の3分割 | リソース種別（rds・ecs・alb個別）で分割すると依存関係が複雑になる。レイヤー単位で分割すると「network → database → app」の一方向依存になり把握しやすい | - |
| tfstateの管理 | S3バックエンド + DynamoDBロック | 後から変えるとstateの移行が必要で手間がかかるため最初に設定する。DynamoDBロックはチーム開発向けだが、ポートフォリオでも習慣として入れる | - |
| 既存リソースの扱い | 手動削除 → terraform apply で作り直し | `terraform import` は既存 state とのズレが起きやすく学習目的では体感が薄い。destroy → apply の流れでTerraformの動作（依存関係の解決・作成順序）を体感できる | - |
| バージョン制約 | versions.tf で `required_version` と `required_providers` を明示 | 再現性の担保とバージョン統一のため。後から追加すると既存コードとの互換性確認が必要になる | - |
| シークレット管理 | terraform.tfvars を .gitignore に追加・tfvars.example をコミット | tfvarsにはDBパスワード・ARNなどの機密情報が含まれる。exampleをコミットすることで「何を設定すべきか」を示す | - |
| 共通タグ戦略 | locals.tf に common_tags を定義して全リソースに付与 | コスト管理・リソース検索・CI/CD連携で役立つ。1箇所で管理することでタグの付け忘れを防ぐ | ステップ6（CI/CD）：リソースの識別に使える |
| outputs.tf | ecr_repository_url・ecs_cluster_name・ecs_service_name・alb_dns_name・api_url を出力 | CI/CDパイプラインがインフラの値を参照するために必要。今のうちに出力しておくことでCI/CD実装時の手戻りを防ぐ | ステップ6（CI/CD）：GitHub Actionsが `terraform output` で値を参照する |
| Parameter Store実装（DB接続情報） | aws_ssm_parameter（SecureString）+ タスク定義の secrets ブロック | ステップ4の設計判断テーブルで「Parameter Store SecureString」を選択していたが、手動設定のみでTerraformコードとして未実装だった。secrets ブロックを使うことで DATABASE_URL がtfstate・CloudTrail・コンソールに平文で残らない | - |
| タスクロールとタスク実行ロールの分離 | aws_iam_role を2つ定義（ecs_task_execution・ecs_task） | タスク実行ロール（ECR pull・CloudWatch Logs書き込み・SSMパラメータ取得）とタスクロール（コンテナがS3・SQSなどのAWS APIを呼び出す際に付与するロール）は責務が異なる。現時点ではコンテナがAWS APIを直接呼び出す処理はないためタスクロールの権限は空だが、将来の拡張に備えて構造として分離しておく | - |
| NAT Gateway単一構成 | AZ-a のパブリックサブネット1台のみ配置 | マルチAZ NAT GW（2台）は月 $0.045×24h×30日×2 = 約$65のコスト増。ポートフォリオ規模ではAZ-a障害時にECSからの外部通信（ECR・CloudWatch）が止まるリスクを許容してコスト最小化を優先。本番商用サービスではマルチAZ構成にする | - |
| ECRライフサイクルポリシー | aws_ecr_lifecycle_policy で最新10世代のみ保持 | ステップ6でコミットハッシュタグを付与し始めると1デプロイごとにイメージが蓄積する。ECRは1GBあたり$0.10/月の課金があるため自動削除ポリシーを設定しておく | ステップ6（CI/CD）：コミットハッシュタグで push するたびにイメージが増加するため、このポリシーが機能する |
| ECS Container Insights有効化 | aws_ecs_cluster の setting ブロックで containerInsights = enabled | デフォルト無効。有効化することでECSタスクのCPU・メモリ・ネットワーク使用率がCloudWatchのContainer Insightsダッシュボードで可視化される。追加費用あり（$0.50/million metric）だがポートフォリオ規模では無視できる | ステップ6（CI/CD）：デプロイ後のタスク状態確認・パフォーマンス分析に使える |
| ALBアクセスログS3出力 | aws_lb の access_logs ブロック + 専用S3バケット | ALBのアクセスログはデフォルト無効。S3に出力することでリクエストのIPアドレス・レスポンスタイム・ステータスコードをあとから分析できる。ログは90日で自動削除するライフサイクルポリシーを設定 | ステップ6（CI/CD）：性能テスト・セキュリティテストでアクセスパターンを分析する際に活用できる |
| aws_caller_identity / aws_region データソース活用 | data "aws_caller_identity" と data "aws_region" でアカウントID・リージョンを動的取得 | ARNやバケット名にアカウントIDをハードコードすると他環境への移植時に手修正が必要になる。データソースで動的に取得することで再利用性が上がる | ステップ6（CI/CD）：GitHub ActionsからTerraformを実行する際にも同じコードが使える |

### ステップ6（CI/CD）での設計判断

| 観点 | 選択 | 理由 | 活きる場面 |
|------|------|------|-----------|
| ワークフローファイル分割 | ci.yml（PR時）+ cd.yml（mainマージ時）の2ファイル構成 | トリガー（`on:`）と権限（`permissions:`）を別々に管理できる。CDだけにAWSへのアクセス権限を絞ることができ、最小権限の原則を実現しやすい | - |
| AWSの認証方法 | OIDC方式（IAMロール）。アクセスキー方式は採用しない | アクセスキー方式は長期有効な認証情報をGitHub Secretsに保存するため漏洩リスクが大きい。OIDC方式は実行のたびに短命の一時認証情報（デフォルト1時間）を発行するため、漏洩しても攻撃可能なウィンドウが極小。2024〜2026年にかけてCI実行環境の環境変数からアクセスキーを窃取するサプライチェーン攻撃が相次いでおり（tj-actions/changed-files 改ざん事案など）、AWS・GitHub公式ともにOIDCを第一推奨としている | - |
| イメージタグ | コミットハッシュ（`${{ github.sha }}`）+ `latest` の両方をPush | コミットハッシュタグで「どのコミットのイメージが本番で動いているか」を追跡できる。`latest` も残すことでロールバック・動作確認時のイメージ参照が便利になる。`latest` 単独は「どのバージョンか」が追跡できないため本番では非推奨 | - |
| CDのデプロイ方法 | 新しいタスク定義を登録 → `aws ecs update-service` | `--force-new-deployment` のみだと「いま動いているコードが何か」がAWSコンソール側で追跡できない。タスク定義を新規登録することでAWSコンソール・GitHub両方でバージョンを追跡でき、ロールバック・障害調査の起点になる | - |
| デプロイ後ヘルスチェック | `aws ecs wait services-stable` + ALB経由で `curl /health` の両方 | `aws ecs wait services-stable` はECS側のサービス安定を確認する。ALB経由のcurlはユーザー目線で実際にHTTPSアクセスできるかを確認する。両方を組み合わせることでデプロイの成功をより確実に検証できる | - |
| CIでのDB起動 | GitHub Actions の `services:` キーワードでMySQLを起動 | ワークフローファイル単独で完結するためシンプル。Docker Compose方式は「ローカルとCIで同じ環境」というメリットはあるが、CIに余分なステップが増える | - |
| ブランチ保護ルールの方式 | Branch rulesetではなくClassic branch protection ruleを採用 | Branch rulesetはGitHub Team プラン以上が必要で、個人の無料プランのプライベートリポジトリでは適用されない。Classic branch protection ruleは無料プランでも機能するため採用 | - |

---

## CI/CD

### パイプラインの概要

| タイミング | ワークフロー | 実行内容 |
|-----------|------------|---------|
| PRを作成・更新したとき | ci.yml | flake8・black・mypy（静的解析）→ pytest（自動テスト） |
| mainブランチにマージしたとき | cd.yml | Dockerイメージビルド → ECRプッシュ → ECSデプロイ → ヘルスチェック |

CIが成功しないとmainへのマージがブロックされる（ブランチ保護ルールで設定）。

### GitHub Secretsに設定が必要な値

| Secret名 | 説明 |
|---------|------|
| `AWS_ROLE_ARN` | GitHub Actions用IAMロールのARN（OIDC認証で使用） |
| `AWS_REGION` | AWSリージョン（`ap-northeast-1`） |

※ アクセスキー（`AWS_ACCESS_KEY_ID`・`AWS_SECRET_ACCESS_KEY`）はOIDC方式のため不要。

### OIDC用IAMロールのセットアップ手順

GitHub ActionsからAWSへOIDC認証するためのIAMロールをAWSコンソールで作成する。

**1. OIDCプロバイダを登録する**

IAM → ID プロバイダ → プロバイダを追加

| 項目 | 値 |
|------|-----|
| プロバイダのタイプ | OpenID Connect |
| プロバイダのURL | `https://token.actions.githubusercontent.com` |
| 対象者（Audience） | `sts.amazonaws.com` |

**2. IAMロールを作成する**

IAM → ロール → ロールを作成 → カスタム信頼ポリシー

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::<AWSアカウントID>:oidc-provider/token.actions.githubusercontent.com"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "token.actions.githubusercontent.com:aud": "sts.amazonaws.com",
          "token.actions.githubusercontent.com:sub": "repo:<GitHubユーザー名>/<リポジトリ名>:ref:refs/heads/main"
        }
      }
    }
  ]
}
```

> `sub` の値でリポジトリ・ブランチを限定することで、他のリポジトリからこのロールを使えなくする。

**3. 必要な権限ポリシーをアタッチする**

| ポリシー | 用途 |
|---------|------|
| `AmazonEC2ContainerRegistryPowerUser` | ECRへのイメージプッシュ |
| `AmazonECS_FullAccess` | ECSタスク定義登録・サービス更新 |
| `AmazonSSMReadOnlyAccess` | Parameter Store参照（デプロイ時のタスク定義取得） |

**4. GitHub Secretsに登録する**

作成したIAMロールのARN（`arn:aws:iam::<AWSアカウントID>:role/<ロール名>`）を `AWS_ROLE_ARN` として登録する。

### パイプラインの動作確認手順

**CIの確認**
1. mainから作業ブランチを切る
2. 空コミットでPRを作成する（`git commit --allow-empty -m "test: CI確認"`）
3. GitHubのActionsタブで `CI` ワークフローが実行されることを確認する
4. `lint-and-test` ジョブがすべてグリーンになることを確認する
5. テストを意図的に失敗させてPRのマージがブロックされることを確認する

**CDの確認**
1. PRをmainにマージする
2. GitHubのActionsタブで `CD` ワークフローが実行されることを確認する
3. ECRに新しいイメージ（コミットハッシュタグ + latest）がプッシュされることを確認する
4. ECSサービスのタスクが新しいタスク定義で RUNNING になることを確認する
5. `https://task-api-06277260.link/health` が `{"status":"ok"}` を返すことを確認する
