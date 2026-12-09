# 01. Lambda: async retries and on-failure destination

## Goal
See how a failing Lambda behaves when S3 invokes it asynchronously vs when it is called synchronously, where failed events go, and what reserved concurrency = 0 does.

## Setup
- SQS queue `lab-failed-events` (Standard)
- Lambda `lab-thumbnail`, Node.js 26.x, code in [handler.mjs](handler.mjs): throws when the object key contains `bad`
- Asynchronous invocation: retry attempts 2, on-failure destination -> `lab-failed-events`
- S3 bucket with an event notification on object create -> `lab-thumbnail`

## Steps
1. Upload `ok.txt` and `bad.txt` to the bucket
2. Check CloudWatch Logs: how many attempts for `bad.txt`, and the gaps between them
3. Poll `lab-failed-events`: what the failure record contains
4. Set retry attempts to 0, upload `bad2.txt`, compare
5. Invoke synchronously (console Test) with key `bad-sync`
6. Set reserved concurrency to 0, invoke synchronously and upload a file again

## What I saw
<!-- fill in: numbers, timings, error messages -->
- Async attempts for `bad.txt`: 14:48:44.658 (fail), 14:49:47.850 (fail), 14:51:51.079 (fail). 3 attempts in total. All attempts share one RequestId, so a retry is the same event and the handler must be idempotent
- Gaps between attempts: about 63 s before the first retry, about 123 s before the second (the delay grows)
- `ok.txt`: one invocation, 15 ms, no error
- Cold start: first call Duration 81.87 ms vs Billed 217 ms; warm call 30.85 ms, billed 31 ms
- Two log streams: the second one has only INIT_START and no invocations (a second environment was started, both events ran in the first one)
- No on-failure destination was set on the first run: after the 3rd failed attempt the event was silently dropped. Without a destination or DLQ a failed async event is lost
- Failure record in SQS (on-failure destination), main fields:
  - `requestContext.condition: "RetriesExhausted"`, `approximateInvokeCount: 1` (retry attempts = 0)
  - `requestPayload`: the original S3 event, so it can be replayed
  - `responseContext: { statusCode: 200, functionError: "Unhandled" }`: the Invoke call itself returns 200, the function error is a separate flag
  - `responsePayload`: errorType, errorMessage (`corrupted file: bad2.txt`) and the stack trace
  - Uploaded 14:57:22.001, record in SQS at 14:57:23.347: about 1.3 s with no retries
- Retry attempts = 0: one attempt, then straight to the destination
- Sync invoke error (console Test, key `bad-sync`): the caller gets the error right away (errorType, errorMessage, trace, requestId). No retries by Lambda (`bad-sync` appears once in the logs), nothing goes to the on-failure destination: destinations only apply to async invocations, a sync caller handles retries itself
- After about 9 idle minutes `bad2.txt` ran in a new log stream with INIT_START again (cold start: Duration 60.78 ms, Billed 195 ms): the old environment was gone
- Account concurrency limit on a new Free plan account: 10, not the usual 1000. Reserving is blocked ("The unreserved account concurrency can't go below 100"), even 0. The Throttle button is the way to set it to 0
- Reserved concurrency = 0 (Throttle button), sync: the console Test fails right away with "Calling the invoke API action failed with this message: Rate Exceeded" (HTTP 429, TooManyRequestsException). The function never starts, nothing in the logs, no retry by Lambda
- Reserved concurrency = 0 (Throttle button), async (`ok2.txt`): no wait and no retries. The event went straight to the on-failure destination in under a second (uploaded 15:06:36.824Z, record 15:06:37.648Z) with `condition: "ZeroReservedConcurrency"`, `approximateInvokeCount: 0`, and no `responseContext` / `responsePayload` (the function never ran). After Unthrottle it was not replayed: an event sent to the destination is gone from Lambda, replaying it from SQS is up to me
- My prediction was wrong: the docs say throttled (429) async events go back to the queue for up to 6 hours, but reserved concurrency 0 is not that case. Lambda treats it as "function disabled" and fails the event at once

- Cleanup: the execution role was `PowerUserRole` with the AWS managed `PowerUserAccess` policy, far more than the function needed (logs and SQS SendMessage). Next time: a new role with basic Lambda permissions. `cleanup.sh` now reads the role name from the function before deleting it

### Screenshots
![Function overview: S3 trigger, on-failure destination SQS](screenshots/01-diagram-s3-lambda-sqs.png)
![CloudWatch: three attempts of bad.txt with one RequestId](screenshots/02-logs-three-attempts.png)
![Monitor tab: throttles, concurrent executions, async event age](screenshots/03-monitor-graphs.png)

## Takeaways
1. An async invoke returns 202 right away. A failed event gets 2 retries (about 1 and 2 minutes apart), then it is dropped silently unless there is an on-failure destination or a DLQ
2. A destination record carries the reason (`condition`), the attempt count, the error and the original payload. A DLQ keeps only the payload
3. Retries reuse the same event and RequestId, and delivery is at-least-once, so the handler must be idempotent: a key from the event (bucket + key + eTag) with a unique constraint in the same transaction
4. A sync invoke gets the error (or a 429 when throttled) directly. Lambda doesn't retry it and destinations don't apply
5. Throttle (reserved concurrency 0) is not a pause: async events go straight to the destination with `ZeroReservedConcurrency`. For a pipeline that must survive a stop, put SQS in front and disable the event source mapping

## Cleanup
Run [`cleanup.sh`](cleanup.sh) in AWS CloudShell in the lab's region: it deletes the function, the bucket (emptied first), the queue, the log group and the execution role (policies detached first).
