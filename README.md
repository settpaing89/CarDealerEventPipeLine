# keyloop-pipeline

Event-driven, serverless pipeline for ingesting car dealer sale events on AWS.

## Architecture

```
API Gateway --> SQS --> Lambda (processor) --> SNS --> Lambda (validator) --> DynamoDB
                                                                          \--> S3
```

1. **API Gateway** exposes `POST /events`, validates the request body against a JSON schema, and forwards it directly to SQS (no Lambda in the request path).
2. **SQS** buffers incoming events with long polling and a dead-letter queue (3 receive attempts before DLQ).
3. **Processor Lambda** consumes from SQS in batches, validates and enriches each event (`event_id`, `created_at`, `source`, `ttl`), and publishes the enriched event to SNS. Failed records are returned to SQS for retry.
4. **SNS** fans the enriched event out to the validator Lambda.
5. **Validator Lambda** writes the event to DynamoDB (idempotent via a conditional write on `event_id`) and archives a copy to S3, in parallel.
6. **CloudWatch** alarms on processor errors, SQS queue depth, and DynamoDB system errors, and a dashboard surfaces Lambda, SQS, and latency metrics.

## Stack

- **Compute**: AWS Lambda (Node.js 20.x)
- **Messaging**: SQS, SNS
- **API**: API Gateway (REST, direct AWS service integration)
- **Storage**: DynamoDB, S3
- **Observability**: CloudWatch alarms + dashboard
- **IaC**: Terraform (modular, per-service)
- **CI/CD**: GitHub Actions (lint, plan, deploy)

## Folder structure

```
keyloop-pipeline/
├── terraform/
│   ├── environments/dev/      # root module: backend, variables, outputs
│   └── modules/
│       ├── api_gateway/
│       ├── sqs/
│       ├── lambda/
│       ├── dynamodb/
│       ├── sns/
│       ├── s3/
│       └── cloudwatch/
├── src/
│   ├── processor/              # SQS -> SNS Lambda
│   └── validator/               # SNS -> DynamoDB + S3 Lambda
├── .github/workflows/deploy.yml # lint / plan / deploy
├── docs/setup.md
└── README.md
```

## Getting started

See [docs/setup.md](docs/setup.md) for backend bootstrap, variable configuration, deployment, and testing steps.
