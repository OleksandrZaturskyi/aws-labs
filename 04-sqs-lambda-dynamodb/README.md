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
- function: `worker` (created under this name instead of the planned `lab-worker`), execution role: `lab-worker-role`
- table: `lab-orders`, partition key `orderId` (string)

## Goals
Code: [`handler.mjs`](handler.mjs) writes each message body to the table (goal 1 version; a field in the body that makes it fail or sleep comes in goals 2 and 5). Execution role inline policy: [`worker-role-policy.json`](worker-role-policy.json) (final version after the event source mapping check).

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
   - The message with structured message parameters: source ID, message ID, probably a correlation ID. The function polls the queue, so it needs permission to read messages from it
   - ✗ partly: see What I saw (event fields; the role needs `ReceiveMessage`, `DeleteMessage` and `GetQueueAttributes`)
2. With `maxReceiveCount = 3`, how many times does the function see the failing message before it moves to the DLQ? Who moves it, Lambda or SQS?
   - At least 3 times. Lambda moves it to the DLQ. `ApproximateReceiveCount` on the last attempt: about 3
3. One message in a batch of five throws. What happens to the other four? What changes with a partial batch response?
   - Without `ReportBatchItemFailures` the whole batch fails and the function gets it again. With it, the good messages are processed and only the bad ones fail
   - Without it, after all 3 attempts: all good messages in the table and deleted from the queue, only the bad one in the DLQ
   - Revised after rereading the handler, before running: the whole invocation fails, so all five messages end up in the DLQ; to fail only the bad one, each message has to be handled separately and reported as failed on its own. Table: every item before the bad one gets written, the loop stops at the bad one
   - With `ReportBatchItemFailures` and per-message try/catch ([`handler-partial-batch.mjs`](handler-partial-batch.mjs)), a good message `c-4` batched with `not-json` shows up in the logs 3 times
4. What does `PutItem` with `attribute_not_exists(orderId)` return for the second copy, and what should the handler do with that error?
   - It returns an error that the item already exists. The handler should treat it as success: the key is already in the table, so this is most likely a repeated delivery. Maybe send it to the DLQ for debugging
5. The function sleeps longer than the visibility timeout. What does the queue do with the message while the function is still running?
   - The message becomes visible again and another invocation can receive it. With the idempotent handler the order is written once, the function runs twice. Recommended ratio of visibility timeout to function timeout: not found

## What I saw
Labels: see the [sources legend](../README.md#sources-legend).

### Goal 1: table, queues, role, function
- 🔬 `create-table` returns at once with `TableStatus: CREATING`: the table is not ready yet, writes work after `ACTIVE`
- 🔬 In on-demand mode (`PAY_PER_REQUEST`) `ReadCapacityUnits` and `WriteCapacityUnits` are 0: no capacity to set

![Table and queues created](screenshots/01-create-table-and-queues.png)
- Role policy, first draft: `sqs:ReceiveMessage` in the same statement as the table ARN. An SQS action never matches a DynamoDB resource, so the queue permission would silently not exist. Fixed with a second statement for the queue ARN, and `dynamodb:UpdateItem` removed (the handler only puts)
  ![Draft with one statement](screenshots/02-policy-draft-one-statement.png) ![Two statements](screenshots/03-policy-two-statements.png)
- 🔬 Console test with `body` as a JSON object failed: `SyntaxError: "[object Object]" is not valid JSON`. In a real SQS event `body` is always a string, so the test event needs `"body": "{\"orderId\":\"o-1\"}"`
  ![Body as object](screenshots/04-test-event-body-as-object.png) ![Syntax error](screenshots/05-test-syntax-error.png)
- 🔬 With `body` as a string the direct test wrote item `o-1`
  ![Item o-1 in the table](screenshots/06-test-item-written.png)
- 🔬 `create-event-source-mapping` checks the execution role before anything is polled, and names one missing SQS action per attempt: first `DeleteMessage`, then `GetQueueAttributes`. With `ReceiveMessage`, `DeleteMessage` and `GetQueueAttributes` the mapping was created (`State: Creating`, `FunctionResponseTypes: []`, `MaximumBatchingWindowInSeconds: 0`)
  ![Missing DeleteMessage](screenshots/07-esm-missing-delete-message.png) ![Mapping created](screenshots/08-esm-created.png)
- 🔬 `send-message` of `{"orderId":"o-2"}` → item `o-2` in the table within seconds: queue → mapping → function → DynamoDB works
  ![Send message](screenshots/09-send-message.png) ![Item o-2](screenshots/10-item-from-queue.png)
- 🔬 A log stream is per execution environment, not per invocation: three console test invocations (14:04–14:05) share one stream; the first invocation from the queue (14:13) opened a new stream starting with `INIT_START` (cold start). Runtime: `nodejs:26.mainline`
  ![Log streams](screenshots/11-log-streams.png)
- 🔬 The real SQS event: `Records` is an array (a batch, one record here); each record has `messageId`, `receiptHandle` (what `DeleteMessage` needs), `body` as a string, `attributes` (`ApproximateReceiveCount`, `SentTimestamp`, `SenderId`, `ApproximateFirstReceiveTimestamp`), `messageAttributes`, `md5OfBody`, `eventSource: aws:sqs`, `eventSourceARN`, `awsRegion`. No correlation ID unless the sender puts one in `messageAttributes`. Prediction 1: body, message ID and source right; correlation ID wrong; missed the batch array, `receiptHandle` and `ApproximateReceiveCount`
  ![SQS event](screenshots/12-sqs-event.png)

### Goal 2: DLQ

- 🔬 Redrive policy with `$ACCOUNT_ID:lab-orders-dlq` in zsh failed with "Dead-letter target ARN should be fully qualified": zsh read `:l` as the lowercase modifier and ate it. Fix: `${ACCOUNT_ID}`; then moved the policy to [`redrive-policy.json`](redrive-policy.json), rendered by [`make-attributes.sh`](make-attributes.sh)
  ![zsh ate :l](screenshots/13-zsh-modifier-ate-colon-l.png)
- 🔬 `not-json` ended up in the DLQ with `DeadLetterQueueSourceArn` pointing at `lab-orders`. The function's role has no permission on the DLQ at all, so it was not the function that moved it
- 🔬 `ApproximateReceiveCount` in the DLQ is `4`, not 3: 3 receives by the mapping (see the logs below), the count is not reset on the move, and my own `receive-message` on the DLQ is the 4th
  ![Message in DLQ](screenshots/14-message-in-dlq.png)
- 📘 CloudWatch Logs filter patterns: "Filter patterns are case sensitive. Enclose exact phrases and terms that include non-alphanumeric characters in double quotation marks" and "Place a minus symbol ("-") before the terms that you want to exclude" ([filter pattern syntax](https://docs.aws.amazon.com/AmazonCloudWatch/latest/logs/FilterAndPatternSyntax.html#matching-terms-unstructured-log-events)). Unquoted `not-json` only found the old console tests with `not valid JSON`. ❔ Guess: it was read as `not` minus `json` (lowercase, case sensitive), which hides exactly the events with `not-json` in them; the page doesn't say how an unquoted in-term `-` is parsed. Use `"not-json"`
- 🔬 With `"not-json"` quoted: exactly 3 invocations (3 request IDs, 2 log lines each: the event and the error) at 14:30:48, 14:31:17.7, 14:31:47.9, all in one warm stream. About 30 s apart, which matches the queue's visibility timeout (❔ default 30 s, not checked on this queue). The quoted filter finds them and the unquoted one didn't, which fits the `not -json` guess above
  ![Three attempts](screenshots/15-three-attempts.png)
- Prediction 2 check: "at least 3 times" ✓, and "at least" is the right wording: here it was exactly 3, but a standard queue is at-least-once and the receive count is approximate, so more deliveries are possible (🧠 ❔, not checked in the docs). Who moves it: ✗, not Lambda: the redrive policy is an attribute of the source queue, the function's role has no DLQ permissions, and the DLQ message carries `DeadLetterQueueSourceArn` (🔬 observation). 📘 The SQS DLQ page describes `maxReceiveCount` as "the number of times a consumer can receive a message from a source queue before it is moved to a dead-letter queue", set in the redrive policy, but never says in one sentence who moves it, nor whether the receive count is kept ([SQS dead-letter queues](https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/sqs-dead-letter-queues.html)); "SQS moves it" stays 🧠 ❔ backed by the observation. Count "about 3": 3 receives by the mapping ✓, the DLQ showed 4 because of my own receive
- 📘 The handler never deletes messages: the event source mapping deletes the batch after the function returns successfully, with the function's execution role; if the function throws, the messages stay and reappear after the visibility timeout ([Using Lambda with Amazon SQS](https://docs.aws.amazon.com/lambda/latest/dg/with-sqs.html), paraphrased)


### Goal 3: one bad message in a batch

- 🔬 Five messages sent with `send-message-batch` while the mapping was disabled (sent 14:47:41, mapping enabled 14:47:54, first receive 14:48:07) still did not arrive as one batch: one invocation got `b-1` + `b-2`, another got `not-json` + `b-4`. `ReceiveMessage` returned only part of the queue (❔ standard queue sampling, not checked in the docs)
- 🔬 The batch `[not-json, b-4]` failed on `not-json`, so `b-4` was not written and not deleted either: it came back 30 s later (14:48:37) in a different batch without `not-json` and was written then. The failed invocation returned the whole batch to the queue, good message included
- Log excerpts (redacted): [`logs/goal3-batch-split.log`](logs/goal3-batch-split.log)
- 🔬 Result: table `b-1`, `b-2`, `b-4`, `b-5`; DLQ only `not-json`. Batches are not fixed groups: every retry is a new receive, so a good message that failed next to a bad one can succeed on the next attempt
- Prediction 3 check: the first guess ("all good in the table, only the bad one in the DLQ") matched the outcome, but by accident of batching. The revised guess got the mechanism right (the whole batch fails, the good message after the bad one is not written and comes back), but "all five in the DLQ" ✗: the good ones were re-batched without the bad one

- 🔬 With `ReportBatchItemFailures` on the mapping and [`handler-partial-batch.mjs`](handler-partial-batch.mjs) (try/catch per message, failed `messageId`s returned in `batchItemFailures`): `c-4` arrived in the same invocation as `not-json` (15:05:23, the batch starts with the `not-json` message) and appears in the logs once. Table: `c-1`, `c-2`, `c-4`, `c-5`; DLQ: only `not-json`
- 📘 "The `batchItemFailures` response must include a list of message IDs, as `itemIdentifier` JSON values"; "If your function throws an exception, the entire batch is considered a complete failure" ([Lambda SQS error handling](https://docs.aws.amazon.com/lambda/latest/dg/services-sqs-errorhandling.html)). So only the listed messages go back to the queue; the rest of the batch is deleted after the first attempt
- Prediction check (`c-4` 3 times): ✗, once. Only `not-json` was retried until the DLQ

### Goal 4: idempotent write

- [`handler-idempotent.mjs`](handler-idempotent.mjs): `PutCommand` with `ConditionExpression: 'attribute_not_exists(orderId)'`; `ConditionalCheckFailedException` is logged as a duplicate and skipped (not in `batchItemFailures`), any other error goes to `batchItemFailures`
- 🔬 Sent `c-1` (already in the table) and `d-1` (new). `d-1` written; `c-1` arrived once, the function logged `duplicate <messageId>` and returned no failures, nothing new in the DLQ ([`logs/goal4-duplicate.log`](logs/goal4-duplicate.log)). That invocation had `Init Duration: 299.72 ms`: the first call after the deploy ran in a new environment with the new code
- 🔬 Without the log line the result would look the same as the old code silently overwriting `c-1`: one attempt, empty DLQ. A test of idempotency needs a signal from the duplicate branch itself
- Prediction 4 check: an error ✓ (`ConditionalCheckFailedException`), treat it as success ✓. "Send it to the DLQ for debugging" ✗: the only way into the DLQ is to fail the message, so a duplicate would be retried `maxReceiveCount` times, fail every time, and end up mixed with real failures. A log line or a metric is the debugging signal

### Goal 5: function longer than the visibility timeout

- 📘 Lambda docs: "set the source queue's visibility timeout to at least six times the configuration timeout on your function", "Your function's timeout must be less than or equal to the queue's visibility timeout", and "Lambda doesn't check this requirement when you change the function timeout" ([Configuring a queue to use with Lambda](https://docs.aws.amazon.com/lambda/latest/dg/services-sqs-configure.html)). SQS: "The default visibility timeout for a queue is 30 seconds" ([visibility timeout](https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/sqs-visibility-timeout.html))
- [`handler-slow.mjs`](handler-slow.mjs): the idempotent handler plus `await setTimeout(45_000)` from `node:timers/promises` (first try imported `node:timeout/promise`, which fails with `ERR_UNKNOWN_BUILTIN_MODULE`; `node --check` does not resolve imports, so it didn't catch it)
- 🔬 `update-function-configuration --timeout 60` with a 30 s queue visibility timeout was accepted with no error, as the docs say
- 🔬 `e-1`: invocation 1 received it at 13:50:37; exactly 30 s later (13:51:07) the same `messageId` went to invocation 2 in a new environment (`INIT_START`, the first one was still busy); invocation 1 ended at 13:51:23 after 45.6 s. Logs: [`logs/goal5-visibility-timeout.log`](logs/goal5-visibility-timeout.log)
- 🔬 Invocation 1 wrote `e-1` at the end of its 45 s; invocation 2 finished at 13:51:53 and logged `duplicate`: the conditional write turned the second processing into a no-op. No third invocation, although invocation 2's receive (13:51:07) would have expired at 13:51:37, before it finished. So the delete after invocation 1 (with the receipt handle of the first receive) did remove the message (❔ inference from the logs; whether an older receipt handle is always accepted is not checked in the docs)
- Prediction 5 check: visible again while still running ✓, written once ✓, function ran twice ✓. The ratio question: not found while reading (it's on the configure page, see the quote above)
- Paid for it twice: 45.9 s + 46.1 s billed for one order

## Takeaways
- 📘 With an SQS event source mapping, Lambda polls the queue with the function's execution role and deletes the batch after the function returns. The role needs `sqs:ReceiveMessage`, `sqs:DeleteMessage` and `sqs:GetQueueAttributes` on the queue (🔬 `create-event-source-mapping` named them one by one). The handler code never deletes anything
- 🔬 The SQS `body` is always a string: `JSON.parse(record.body)`, and a console test event needs the body as an escaped string
- 🔬 The DLQ is a property of the source queue (redrive policy, `maxReceiveCount`): the function's role has no access to it. A standard queue is at-least-once and `ApproximateReceiveCount` is approximate, so "at least N times" is the right way to say it
- 📘 Without `ReportBatchItemFailures` a thrown error fails the whole batch and the good messages come back with the bad one (🔬 `b-4`). With it, the handler catches errors per message and returns only the failed `messageId`s in `batchItemFailures`; the rest is deleted after the first attempt (🔬 `c-4` processed once). Throwing still fails the whole batch
- 🔬 Duplicates are normal: from at-least-once delivery, from whole-batch retries and from a function that outlives the visibility timeout. A conditional write (`attribute_not_exists(orderId)`) makes the handler idempotent; `ConditionalCheckFailedException` is treated as success and logged, not sent to the DLQ (that would burn retries and hide real failures)
- 📘 Queue visibility timeout at least 6× the function timeout. Lambda checks "function timeout ≤ visibility timeout" when the mapping is created or updated, but not when the function timeout changes (🔬 a 45 s run with a 30 s visibility timeout was processed twice)
- 🔬 A log stream is per execution environment, not per invocation; a new stream starts with `INIT_START`. CloudWatch filter patterns are case sensitive, and a term with `-` needs double quotes

## Cleanup
Run [`cleanup.sh`](cleanup.sh) with the lab credentials (`AWS_PROFILE=lab ./cleanup.sh`) or in AWS CloudShell. It deletes the event source mapping, the function and its log group, both queues, the table and the role with its policies.

🔬 Ran 18.12.2026: mapping, function, log group, both queues, table and role deleted. `delete-function` prints `{"StatusCode": 204}`.
