# 02. API Gateway + Lambda: proxy integration, errors, versions and aliases

## Goal
See what a REST API with Lambda proxy integration passes to the function and expects back, what the client gets when the function fails, returns a wrong shape or runs too long, and how versions, aliases, stage variables and weighted aliases route traffic.

## Reading
- [Amazon API Gateway](https://tutorialsdojo.com/amazon-api-gateway/) (Tutorials Dojo): REST vs HTTP API, integration types, stages and stage variables, 502 / 504 / 429, integration timeout
- [AWS Lambda](https://tutorialsdojo.com/aws-lambda/) (Tutorials Dojo): versions, aliases, weighted aliases, resource-based policy
- [Lambda proxy integrations](https://docs.aws.amazon.com/apigateway/latest/developerguide/set-up-lambda-proxy-integrations.html): input event and output format
- [Lambda aliases](https://docs.aws.amazon.com/lambda/latest/dg/configuration-aliases.html), [stage variables](https://docs.aws.amazon.com/apigateway/latest/developerguide/stage-variables.html)

## Goals
Code: [handler.mjs](handler.mjs) logs the whole event; query parameters drive it: `fail=1` throws, `raw=1` returns a plain string, `sleep=N` waits N seconds.

1. `GET /hello` on a REST API answers with the Lambda function's response through proxy integration, and the function's role allows only logging
   - the function works on its own, invoked directly
   - the API answers on the `dev` stage
2. Find out what the client gets and what the function sees when it returns a wrong shape, throws, or runs longer than API Gateway waits
3. The `dev` stage calls an immutable version of the function through an alias chosen by a stage variable
   - two different published versions and an alias on the older one
   - the API answers through the alias, with permission on that alias only
4. Canary release: ~10% of traffic goes to the new version through a weighted alias, and the real split is measured

## Predictions
<!-- my answers before trying, one line each -->
1. Besides the query, what does the function get from API Gateway? What does the client get for a path that doesn't exist, and does the request reach Lambda?
   - Event (don't remember where these fields sit): domain, account ID, request ID, method and other request data. Unknown path: 404, doesn't reach Lambda
2. Status code the client gets for `raw=1`, `fail=1`, `sleep=35`? Does Lambda stop when API Gateway has already returned an error?
   - `raw=1`: don't know. `fail=1`: 502. `sleep=35`: the client gets the normal response after the wait. Lambda keeps running after API Gateway returns an error
3. What does the client get while API Gateway has no permission on the alias?
   - 403, probably nothing in the Lambda logs
4. Out of 30 calls, how many go to the new version? How to tell its calls apart in CloudWatch Logs?
   - About 3. Logs: don't know yet, probably some field with the alias in the log record

## What I saw
<!-- fill in: numbers, timings, error messages -->

### Screenshots

## Takeaways

## Cleanup
Run [`cleanup.sh`](cleanup.sh) in AWS CloudShell in the lab's region.
