const { SNSClient, PublishCommand } = require("@aws-sdk/client-sns");

const sns = new SNSClient({});

const REQUIRED_FIELDS = ["dealer_id", "vehicle_id", "sale_price", "currency"];
const TTL_SECONDS = 90 * 24 * 60 * 60;

function validate(payload) {
  for (const field of REQUIRED_FIELDS) {
    if (payload[field] === undefined || payload[field] === null || payload[field] === "") {
      throw new Error(`Missing required field: ${field}`);
    }
  }

  if (typeof payload.sale_price !== "number" || payload.sale_price <= 0) {
    throw new Error("sale_price must be a number greater than 0");
  }
}

function generateEventId() {
  return `evt_${Date.now()}_${Math.random().toString(36).slice(2, 10)}`;
}

function enrich(payload) {
  const now = Date.now();

  return {
    ...payload,
    event_id: generateEventId(),
    created_at: new Date(now).toISOString(),
    source: "api-gateway",
    ttl: Math.floor(now / 1000) + TTL_SECONDS,
  };
}

async function processRecord(record) {
  const payload = JSON.parse(record.body);
  validate(payload);

  const enriched = enrich(payload);

  await sns.send(
    new PublishCommand({
      TopicArn: process.env.SNS_TOPIC_ARN,
      Message: JSON.stringify(enriched),
      MessageAttributes: {
        event_type: {
          DataType: "String",
          StringValue: "sale_event",
        },
      },
    })
  );

  return enriched;
}

exports.handler = async (event) => {
  const results = await Promise.allSettled(event.Records.map(processRecord));

  const failures = results.filter((result) => result.status === "rejected");

  if (failures.length > 0) {
    failures.forEach((failure) => console.error("Failed to process record:", failure.reason));
    throw new Error(`${failures.length} of ${results.length} record(s) failed to process`);
  }

  return { batchSize: results.length };
};
