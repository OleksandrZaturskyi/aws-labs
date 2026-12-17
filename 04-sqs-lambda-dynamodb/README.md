# 04. SQS + Lambda + DynamoDB: retries, DLQ and idempotent writes

## Goal
Process messages from an SQS queue with a Lambda function that writes to DynamoDB, and see what happens when processing fails: how the message comes back, when it lands in a dead-letter queue, what a failed batch does to the good messages in it, and how a conditional write keeps a redelivered message from being written twice.

## Reading
- [Amazon SQS](https://tutorialsdojo.com/amazon-sqs/) (Tutorials Dojo): visibility timeout, DLQ and maxReceiveCount, standard vs FIFO
- [Amazon DynamoDB](https://tutorialsdojo.com/amazon-dynamodb/) (Tutorials Dojo): keys, PutItem, conditional writes
- [Using Lambda with Amazon SQS](https://docs.aws.amazon.com/lambda/latest/dg/with-sqs.html): event source mapping, batch size, batch window
- [Handling errors for an SQS event source](https://docs.aws.amazon.com/lambda/latest/dg/services-sqs-errorhandling.html): partial batch responses
- [Visibility timeout](https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/sqs-visibility-timeout.html), [dead-letter queues](https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/sqs-dead-letter-queues.html)
- [Condition expressions](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/Expressions.ConditionExpressions.html)

## Names
`cleanup.sh` will rely on these names:
- queue: `lab-orders`, dead-letter queue: `lab-orders-dlq`
- function: `lab-worker`, execution role: `lab-worker-role`
- table: `lab-orders`, partition key `orderId` (string)

## Goals
Code: `handler.mjs` (to be written during the lab) writes each message body to the table; a field in the body makes it fail or sleep.

1. A message sent to `lab-orders` ends up as an item in the `lab-orders` table, and the function's role allows only what it needs
   - the function works on its own with a test SQS event
   - the queue triggers the function through an event source mapping
2. A message that always fails comes back several times and then lands in `lab-orders-dlq`
3. One bad message in a batch of five: find out what happens to the four good ones, then fix it with a partial batch response
4. The same message delivered twice is written once: a conditional write on `orderId`
5. A function that runs longer than the queue's visibility timeout: find out what happens to the message

## Predictions
<!-- my answers before trying, one line each -->
1. What does the function get in the event from SQS, and what does it need permission for besides DynamoDB?
   -
2. With `maxReceiveCount = 3`, how many times does the function see the failing message before it moves to the DLQ? Who moves it, Lambda or SQS?
   -
3. One message in a batch of five throws. What happens to the other four? What changes with a partial batch response?
   -
4. What does `PutItem` with `attribute_not_exists(orderId)` return for the second copy, and what should the handler do with that error?
   -
5. The function sleeps longer than the visibility timeout. What does the queue do with the message while the function is still running?
   -

## What I saw
Labels: see the [sources legend](../README.md#sources-legend).

## Takeaways

## Cleanup
Run `cleanup.sh` in AWS CloudShell in the lab's region (to be written with the lab).
