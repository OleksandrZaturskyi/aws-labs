# 01. Lambda: async retries and on-failure destination

## Goal
See how a failing Lambda behaves when S3 invokes it asynchronously vs when it is called synchronously, where failed events go, and what reserved concurrency = 0 does.

## Setup
- SQS queue `lab-failed-events` (Standard)
- Lambda `lab-thumbnail`, Node.js 22.x, code in [handler.mjs](handler.mjs): throws when the object key contains `bad`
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
- Async attempts for `bad.txt`:
- Gaps between attempts:
- Failure record in SQS (fields):
- Retry attempts = 0:
- Sync invoke error:
- Reserved concurrency = 0, sync:
- Reserved concurrency = 0, async:

## Takeaways
<!-- fill in after the lab -->

## Cleanup
Function, queue, bucket (empty it first), CloudWatch log group.
