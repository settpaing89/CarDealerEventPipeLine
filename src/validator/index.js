const { DynamoDBClient, PutItemCommand } = require("@aws-sdk/client-dynamodb");
const { S3Client, PutObjectCommand } = require("@aws-sdk/client-s3");
const { marshall } = require("@aws-sdk/util-dynamodb");

const dynamodb = new DynamoDBClient({});
const s3 = new S3Client({});

function archiveKey(eventId, createdAt) {
  const date = new Date(createdAt).toISOString().slice(0, 10);
  return `events/${date}/${eventId}.json`;
}

async function writeToDynamoDb(saleEvent) {
  return dynamodb.send(
    new PutItemCommand({
      TableName: process.env.DYNAMODB_TABLE,
      Item: marshall(saleEvent),
      ConditionExpression: "attribute_not_exists(event_id)",
    })
  );
}

async function archiveToS3(saleEvent) {
  return s3.send(
    new PutObjectCommand({
      Bucket: process.env.S3_BUCKET,
      Key: archiveKey(saleEvent.event_id, saleEvent.created_at),
      Body: JSON.stringify(saleEvent),
      ContentType: "application/json",
    })
  );
}

async function processRecord(record) {
  const saleEvent = JSON.parse(record.Sns.Message);

  await Promise.all([writeToDynamoDb(saleEvent), archiveToS3(saleEvent)]);
}

exports.handler = async (event) => {
  await Promise.all(event.Records.map(processRecord));
};
