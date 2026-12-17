# AWS labs

Hands-on labs while preparing for AWS Certified Developer - Associate (DVA-C03).
Each folder is one lab: what I wanted to check, how I set it up, and what I actually saw.

| # | Lab | Topics |
|---|-----|--------|
| 01 | [Lambda async retries](01-lambda-async-retries/) | invocation types, retries, on-failure destination, reserved concurrency |
| 02 | [API Gateway + Lambda aliases](02-api-gateway-lambda-aliases/) | proxy integration, 502 / 504 / 500, execution role, versions, aliases, stage variables, weighted alias |
| 03 | [IAM: assume a narrow role](03-iam-assume-role/) | trust vs permissions policy, implicit and explicit deny, CLI `source_profile`, role chaining |

See [cheatsheets.md](cheatsheets.md) for the reading list.

## Sources legend
Every explanation in the labs is labelled by its source, in this order of priority:

- 📘 **AWS docs**: current official documentation, with a link and a quote
- 📗 **Cheat sheet**: Tutorials Dojo, with a link
- 🧠 **Memory**: from memory, not checked against a source (❔); used only when the first two say nothing
- 🔬 **Observation**: what I saw in my own account during the lab; a fact about this setup, not a general AWS rule

Resources are created on the AWS Free plan and deleted after each lab.
