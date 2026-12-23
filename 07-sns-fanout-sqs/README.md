# 07. SNS: one event, two SQS queues

## Goal
Publish one "order created" event to an SNS topic and deliver it to two SQS queues: the warehouse gets every order, the second queue only the big ones. See what SNS needs to write to a queue and what happens to a message a subscription filters out.

## Reading
- [Amazon SNS](https://tutorialsdojo.com/amazon-sns/) (Tutorials Dojo): topics, subscriptions, SNS vs SQS
- [Subscribing an SQS queue to an SNS topic](https://docs.aws.amazon.com/sns/latest/dg/subscribe-sqs-queue-to-sns-topic.html): the permission on the queue
- [Message filtering](https://docs.aws.amazon.com/sns/latest/dg/sns-message-filtering.html): filter policy and its scope

## Names
`create.sh`, `cleanup.sh` and the code rely on them: topic `lab-orders-topic`, queues `lab-warehouse` and `lab-big-orders`. Region `eu-north-1`.

## Files
- `create.sh`: the topic and the queues, without subscriptions and permissions
- `delivery-metrics.sh`: what SNS published, delivered, failed and filtered out, from CloudWatch
- `clients.ts`: SDK clients and lookups by name; `receive.ts`: prints the messages of a queue
- `goal-1/`, `goal-2/`: one folder per goal with its scripts and output

## Goals
1. An order published to the topic arrives in `lab-warehouse`
   - the queue is subscribed, but has no permission for SNS: check the prediction
   - the permission is added, the order is in the queue
2. One topic, two queues: `lab-warehouse` gets every order, `lab-big-orders` only orders with a total of 1000 or more

## Predictions
<!-- my answers before trying, one line each -->
1. The queue is subscribed, but doesn't let SNS write to it. What happens on publish?
   - The publish itself succeeds, SNS fails to deliver to this queue because it has no rights; other subscribers with the right permission still get the message
2. An order of 120 doesn't pass the filter of `lab-big-orders`. Where is it now?
   - For this queue it simply doesn't exist

## What I saw
Labels: see the [sources legend](../README.md#sources-legend).

### Goal 1: the queue has to let the topic in

- [`allow-sns.ts`](goal-1/allow-sns.ts), [`subscribe.ts`](goal-1/subscribe.ts), [`publish.ts`](goal-1/publish.ts), the same calls on the CLI: [`deliver-order.sh`](goal-1/deliver-order.sh). Output: [`output.log`](goal-1/output.log)
- 🔬 Without a queue policy, `Publish` returned 200 and a `MessageId`, and the queue stayed empty. The publisher sees no error
- 🔬 The order published before the policy was added (`o-1`) never arrived; the next one (`o-2`) did
- 📘 "Amazon SNS doesn't retry the message delivery that fails because of a client-side error", and a missing permission is one ([SNS dead-letter queues](https://docs.aws.amazon.com/sns/latest/dg/sns-dead-letter-queues.html)). The message is discarded unless the subscription has its own DLQ
- 🔬 Subscribing the same queue five times returned the same `SubscriptionArn`: no duplicate subscriptions
- Prediction 1 check: publish succeeds, delivery fails ✓ (the part about other subscribers wasn't tested). My extra prediction, that `o-1` would arrive later because SNS retries: ✗

### Goal 2: one topic, two queues, one filter

- [`subscribe.ts`](goal-2/subscribe.ts) with `FilterPolicyScope: 'MessageBody'` and `{"total": [{"numeric": [">=", 1000]}]}`, the same call on the CLI: [`subscribe.sh`](goal-2/subscribe.sh). Output: [`output.log`](goal-2/output.log)
- 🔬 `lab-warehouse` got `o-2`, `o-3` and `o-4`; `lab-big-orders` got only `o-4` (5000), with the same SNS `MessageId` as the copy in `lab-warehouse`
- 🔬 With three messages in the queue, each `ReceiveMessage` returned one, although up to 10 were asked for: a short answer doesn't mean the queue is empty
- Prediction 2 check ✓: for that queue the order of 120 doesn't exist

### Where the lost order is visible

- [`delivery-metrics.sh`](delivery-metrics.sh), output: [`delivery-metrics.log`](delivery-metrics.log)
- 🔬 `NumberOfNotificationsFailed` was 2 while the queue had no policy: `o-1` was published twice, because the first run of `publish.ts` had no `await` and printed `Promise { <pending> }`, but the message was sent anyway
- 🔬 `o-3` + `o-4`: 2 published, 3 delivered, 1 filtered out. Deliveries are counted per subscription, not per message. The filtered order is not a failure
- 📘 The metric doesn't say which message failed or why. For that, set up beforehand: delivery status logging on the topic ([topic attributes](https://docs.aws.amazon.com/sns/latest/dg/sns-topic-attributes.html)) or a DLQ on the subscription ([SNS dead-letter queues](https://docs.aws.amazon.com/sns/latest/dg/sns-dead-letter-queues.html))

## Takeaways
- 📘 "If a subscription doesn't have a filter policy, the subscriber receives every message published to its topic" ([message filtering](https://docs.aws.amazon.com/sns/latest/dg/sns-message-filtering.html)). One publish, a separate copy for every subscription
- 🔬 The permission is a resource-based policy on the queue: principal `sns.amazonaws.com`, action `sqs:SendMessage`, condition `aws:SourceArn` = the topic
- 🔬 200 from `Publish` means "SNS took it", not "the queue got it"
- 🔬 The order arrives as a string in the `Message` field of the SNS envelope, so the consumer parses JSON twice
- 📘 With raw message delivery "any Amazon SNS metadata is stripped from the published message and the message is sent as is" ([raw message delivery](https://docs.aws.amazon.com/sns/latest/dg/sns-large-payload-raw-message-delivery.html)); not tried here
- 🔬 The filter belongs to the subscription, not to the topic or the queue. The scope `MessageBody` was set because `total` is in the body

## Cleanup
Run [`cleanup.sh`](cleanup.sh) with the lab credentials (`AWS_PROFILE=lab ./cleanup.sh`).

🔬 Ran 23.12.2026: two subscriptions, the topic and both queues deleted.
