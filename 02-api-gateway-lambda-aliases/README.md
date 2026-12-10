# 02. API Gateway + Lambda: proxy integration, errors, versions and aliases

## Goal
See what a REST API with Lambda proxy integration passes to the function and expects back, what the client gets when the function fails, returns a wrong shape or runs too long, and how versions, aliases, stage variables and weighted aliases route traffic.

## Reading
- [Amazon API Gateway](https://tutorialsdojo.com/amazon-api-gateway/) (Tutorials Dojo): REST vs HTTP API, integration types, stages and stage variables, 502 / 504 / 429, integration timeout
- [AWS Lambda](https://tutorialsdojo.com/aws-lambda/) (Tutorials Dojo): versions, aliases, weighted aliases, resource-based policy
- [Lambda proxy integrations](https://docs.aws.amazon.com/apigateway/latest/developerguide/set-up-lambda-proxy-integrations.html): input event and output format
- [Lambda aliases](https://docs.aws.amazon.com/lambda/latest/dg/configuration-aliases.html), [stage variables](https://docs.aws.amazon.com/apigateway/latest/developerguide/stage-variables.html)

## Names
`cleanup.sh` relies on these names:
- execution role: `lab-api-role`
- function: `lab-api`
- REST API: `aws-lab-1`
- stage: `dev`
- alias: `live`

Function timeout: 40 s (longer than API Gateway's 29 s integration timeout, so goal 2 can show who gives up first).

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
5. If the function's role has no log permissions at all, does the function fail or run without logs? What does the client get?
   - The function fails, the client gets 502

## What I saw
Labels: see the [sources legend](../README.md#sources-legend).

| Case | Client got | Lambda side |
|------|-----------|-------------|
| `GET /hello` on `dev` | 200 | event logged |
| Unknown path `/hellow` | 403 `Missing Authentication Token` | no invocation in the logs |
| `raw=true` (plain string) | 502 in 297 ms | 🔬 invocation ended without an error (END / REPORT, ~100 ms) |
| `fail=true` (throws) | 502 in 106 ms | error in the function |
| `sleep=30`, function timeout 3 s | 502 after 3.48 s | function timed out |
| `sleep=30`, function timeout 40 s | 504 `Endpoint request timed out` after 29.22 s | 🔬 ran on: Duration 30046.72 ms, Billed Duration 30177 ms |
| No permission for API Gateway on `live` | 500 | 🔬 no invocation in the logs |
| Execution role without log permissions | 200 | 🔬 the function ran, no log events at all |
| Weighted alias `live`: 3 at 90%, 4 at 10% | 200 | 🔬 three runs of 30 calls: 6, 6 and 3 went to version 4 (15 of 90) |

Other observations:
- 🔬 `x-amzn-RequestId` in the response equals `requestContext.requestId` in the event; the Lambda request ID is a different one.
- 🔬 Changing the role on `$LATEST` changed nothing for calls through `live`: the alias pointed to version 1, published with the old role.
- 🔬 A stage variable changed with `update-stage` showed up in the event before `create-deployment`; the integration change needed the deployment.
- 🔬 Right after a deployment the old behaviour answered for a short time.
- 🔬 The executed version shows in the log stream name (`[3]…`, `[4]…`) and in the `START` line.

Event from a real call through the `dev` stage (Postman): [events/proxy-event-stage-dev.json](events/proxy-event-stage-dev.json). Sensitive values are replaced with `REDACTED-…` markers.

No permission for API Gateway on the alias (console Test on `GET /hello`, account ID redacted):

```
Sending request to https://lambda.eu-north-1.amazonaws.com/2015-03-31/functions/arn:aws:lambda:eu-north-1:000000000000-REDACTED-ACCOUNT-ID:function:lab-api:live/invocations
Execution failed due to configuration error: Invalid permissions on Lambda function
Method completed with status: 500
```

### Screenshots
![Lambda invoked directly: 200, $LATEST](screenshots/01-lambda-direct-invoke.png)
![Integration timeout: 50 to 29,000 ms by default](screenshots/02-integration-timeout-limit.png)
![Console Test in API Gateway: stage test-invoke-stage, no stage variables](screenshots/03-console-test-bypasses-stage.png)
![curl through the dev stage](screenshots/04-curl-stage-dev.png)
![Unknown path /hellow: 403 Missing Authentication Token](screenshots/05-unknown-path-403.png)
![GET /hello through the dev stage: 200](screenshots/06-stage-dev-200.png)
![Log streams: no new invocation after the 403 call](screenshots/07-log-streams.png)
![Search by the API Gateway request ID (x-amzn-RequestId) finds the Lambda log stream](screenshots/08-find-stream-by-apigw-request-id.png)
![raw=true: 502 in 297 ms](screenshots/09-raw-502.png)
![fail=true: 502 in 106 ms](screenshots/10-fail-502.png)
![sleep=30 with the default 3 s function timeout: 502 after 3.48 s](screenshots/11-sleep30-502.png)
![sleep=30 with a 40 s function timeout: 504 Endpoint request timed out after 29.22 s](screenshots/12-sleep30-504.png)
![The same call in Lambda logs: START 15:09:37, END 15:10:07, the function ran ~30 s after the client already got 504](screenshots/13-lambda-runs-past-504.png)
![Through the stage variable: stageVariables.alias = live, version 3](screenshots/14-stage-variable-alias-live.png)
![Canary baseline before weights: 30 of 30 calls answered by version 3](screenshots/15-canary-baseline-30x-v3.png)
![Weighted alias live: 3 at 90%, 4 at 10%. Three runs of 30 calls: 6, 6 and 3 went to version 4 (15 of 90, ~17%)](screenshots/16-canary-10pct-runs.png)
![START lines of canary calls: log stream names start with [3] or [4], the executed version](screenshots/17-canary-logs-version-in-stream.png)

## Takeaways
- 📘 With Lambda proxy integration the function must return `{statusCode, headers, body}`; another shape gives 502. [Proxy integrations](https://docs.aws.amazon.com/apigateway/latest/developerguide/set-up-lambda-proxy-integrations.html): "If the function output is of a different format, API Gateway returns a 502 Bad Gateway error response."
- 🔬 + 🧠 ❔ API Gateway gives up at the integration timeout (504), but the function keeps running and is billed until it ends.
- 🧠 ❔ 500 with "Invalid permissions on Lambda function" means API Gateway could not invoke the function; the Lambda logs stay empty. Not found in the docs yet, seen in this lab.
- 📘 The execution role says what the function can do; the resource-based policy says who can invoke it. Permission is scoped to a function, version or alias. [Resource-based policies](https://docs.aws.amazon.com/lambda/latest/dg/access-control-resource-based.html)
- 📘 A published version is an immutable snapshot of code and "most other configuration settings"; only `$LATEST` can be changed. [Versions](https://docs.aws.amazon.com/lambda/latest/dg/configuration-versions.html)
- 📘 Lambda does not publish a new version if code and configuration have not changed. [PublishVersion](https://docs.aws.amazon.com/lambda/latest/api/API_PublishVersion.html)
- 📘 With a stage variable in the integration URI the permission must be added manually. [Stage variables](https://docs.aws.amazon.com/apigateway/latest/developerguide/stage-variables.html)
- 📘 Stage settings apply without redeploying; methods and integrations need a new deployment. [Updating an API](https://docs.aws.amazon.com/apigateway/latest/developerguide/updating-api.html)
- 📘 Weighted alias: "a simple probabilistic model", high variance at low traffic; both versions must be published and have the same execution role; the `START` log line carries the version. [Alias routing](https://docs.aws.amazon.com/lambda/latest/dg/configuring-alias-routing.html)

## Cleanup
Run [`cleanup.sh`](cleanup.sh) in AWS CloudShell in the lab's region.
