# Setup

## 1. Bootstrap the Terraform backend

Create the S3 bucket and DynamoDB lock table used by the `dev` backend (must exist before `terraform init`):

```bash
aws s3api create-bucket \
  --bucket keyloop-pipeline-tfstate-dev \
  --region ap-southeast-1 \
  --create-bucket-configuration LocationConstraint=ap-southeast-1

aws s3api put-bucket-versioning \
  --bucket keyloop-pipeline-tfstate-dev \
  --versioning-configuration Status=Enabled \
  --region ap-southeast-1

aws dynamodb create-table \
  --table-name keyloop-pipeline-tfstate-lock \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --region ap-southeast-1
```

## 2. Configure variables

```bash
cd terraform/environments/dev
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and set `alarm_email` to the address that should receive CloudWatch alarm notifications.

## 3. Install Lambda dependencies

```bash
cd src/processor && npm install && cd -
cd src/validator && npm install && cd -
```

## 4. Deploy with Terraform

```bash
cd terraform/environments/dev
terraform init
terraform plan
terraform apply
```

## 5. Test the pipeline

```bash
API_URL=$(terraform output -raw api_gateway_url)

curl -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -d '{"dealer_id": "dealer_001", "vehicle_id": "veh_123", "sale_price": 28500, "currency": "SGD"}'
```

Check the `sale_events` DynamoDB table and the events archive S3 bucket for the processed record.

## 6. Set a billing alert

Create a budget that alerts at 80% of a $1 monthly threshold:

```bash
aws budgets create-budget \
  --account-id $(aws sts get-caller-identity --query Account --output text) \
  --budget '{
    "BudgetName": "keyloop-pipeline-dev-budget",
    "BudgetLimit": { "Amount": "1", "Unit": "USD" },
    "TimeUnit": "MONTHLY",
    "BudgetType": "COST"
  }' \
  --notifications-with-subscribers '[{
    "Notification": {
      "NotificationType": "ACTUAL",
      "ComparisonOperator": "GREATER_THAN",
      "Threshold": 80,
      "ThresholdType": "PERCENTAGE"
    },
    "Subscribers": [{ "SubscriptionType": "EMAIL", "Address": "you@example.com" }]
  }]'
```
