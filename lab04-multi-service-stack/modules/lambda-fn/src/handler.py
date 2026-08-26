import json


def lambda_handler(event, context):
    """Sample handler that logs each SQS record body."""
    for record in event.get("Records", []):
        print("Processed message:", record.get("body"))
    return {"statusCode": 200, "body": json.dumps("ok")}
