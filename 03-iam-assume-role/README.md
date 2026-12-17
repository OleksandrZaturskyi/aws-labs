# 03. IAM: assume a narrow role from the CLI

## Goal
Use a narrow role for everyday CLI work instead of the admin session: create a role with read-only Lambda access, let my admin role assume it, and call AWS through a CLI profile that assumes the role on its own. Along the way, see which policy answers which question and how long a chained session can last.

## Reading
- [AWS IAM](https://tutorialsdojo.com/aws-identity-and-access-management-iam/) (Tutorials Dojo): policies, roles, assume role
- [Roles terms and concepts](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_terms-and-concepts.html): trust policy, permissions policy, role chaining
- [Use an IAM role in the AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-role.html): `role_arn`, `source_profile`, credentials cache
- [Policy evaluation logic](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_evaluation-logic.html): default deny, explicit deny
- [Principal element](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_elements_principal.html): role principals in a trust policy

## Names
- role: `MyRole` (planned as `lab-dev`)
- inline permissions policy: `lab-read`
- CLI profile that assumes the role: `my-role`
- source profile: the `aws login` session of the account's admin role (`AccountFullAccessRole`)

## Goals
1. My admin role can assume `MyRole`, and `MyRole` alone can't do anything yet
2. A CLI profile assumes the role by itself: `aws ... --profile my-role` works without calling `sts assume-role` by hand
3. `MyRole` can list Lambda functions and nothing more
4. Find out how long a session of `MyRole` can last when it is assumed from another role

## Predictions
<!-- my answers before trying -->
1. Does `assume-role` work, and what does `list-functions` return with the role's credentials before any permissions policy?
   - AssumeRole works; `list-functions` returns an empty list
2. How does the CLI get credentials for `--profile my-role`?
   - not written
3. What happens with `--duration-seconds 7200`?
   - fails, the role is set to one hour; maybe a limit on re-login

## What I saw
Labels: see the [sources legend](../README.md#sources-legend).

| Case | Result |
|------|--------|
| `sts assume-role` on `MyRole` created as a Lambda execution role | AccessDenied: not authorized to perform `sts:AssumeRole` on the role |
| Trust policy principal written as `role/AccountFullAccessRole` | `Invalid principal in policy` |
| Principal copied from IAM: `role/managed/AccountFullAccessRole` | saved; the first retry right after saving still AccessDenied, the next one worked |
| `lambda list-functions --profile my-role`, no permissions policy | AccessDeniedException: "no identity-based policy allows the lambda:ListFunctions action" |
| The same after adding `lab-read` | worked a few minutes later, 0 functions |
| `assume-role --duration-seconds 7200` | ValidationError: "The requested DurationSeconds exceeds the MaxSessionDuration set for this role" |

Other observations:
- 🔬 The role was first created with the console's Lambda use case, so its trust policy trusted `lambda.amazonaws.com`, not my admin role. That was the AccessDenied in the first row.
- 🔬 The admin role lives under the path `/managed/`. The assumed-role ARN of the login session doesn't show the path, so a principal ARN built by hand from it is invalid. Copy the role ARN from IAM.
- 🔬 The session ARN of the profile looks like `assumed-role/MyRole/botocore-session-…`: the CLI assumed the role itself, with a session name it chose.
- 🔬 A profile with `credential_process` (exporting the `aws login` credentials) works as `source_profile`.
- 🔬 Without `--profile` the CLI used an old `default` profile from another account; the error came from a different identity. Since then there is no `default` profile.
- 🔬 After adding `lab-read`, an existing session kept failing for a few minutes while a fresh one already worked. ❔ IAM eventual consistency, not checked in the docs.
- 🔬 `iam simulate-principal-policy` reported a deny even for the admin role whose real calls succeed. ❔ The simulator doesn't see the organization's SCP conditions correctly.

### Screenshots
![Trust policy: Invalid principal in policy](screenshots/01-trust-policy-invalid-principal.png)

## Takeaways
- 📘 Trust policy: "A JSON policy document in which you define the principals that you trust to assume the role." It says **who** can assume the role and is checked by STS on `AssumeRole`. "The trust policy doesn't actually grant permissions." ([terms](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_terms-and-concepts.html), [CLI](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-role.html))
- 📘 Permissions policy: "identity-based policies that define what actions and resources the role can use." It says **what** the role can do and is checked on every call made with the role's credentials. ([terms](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_terms-and-concepts.html))
- 📘 "Access is denied by default and is allowed only when a policy explicitly grants access" ([IAM FAQ](https://aws.amazon.com/iam/faqs/)): no Allow means an implicit deny, fixed by adding an Allow. "An explicit deny in the identity-based policy, an SCP, or an RCP overrides the allow" ([evaluation logic](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_evaluation-logic.html)): no Allow can override it.
- 📘 With `role_arn` and `source_profile` "the AWS CLI uses the source profile's credentials to call AWS Security Token Service (AWS STS) and request temporary credentials for the specified role"; "These credentials are stored in `~/.aws/cli/cache`." ([CLI](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-role.html)) So `--profile my-role` is: source credentials → `sts:AssumeRole` → trust policy check → role credentials → the call, checked against the permissions policy.
- 📘 "Role chaining is when you use a role to assume a second role." It "limits your AWS Management Console, AWS CLI or AWS API role session to a maximum of one hour", and a `DurationSeconds` above one hour fails. ([terms](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_terms-and-concepts.html)) Here `MyRole` is assumed from the admin role, so it is chained. In this lab the error named `MaxSessionDuration` (1 hour on this role), so both limits pointed the same way.
- 📘 "If your `Principal` element in a role trust policy contains an ARN that points to a specific IAM role, then that ARN transforms to the role's unique principal ID when you save the policy." ([principal](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_elements_principal.html))

## Cleanup
Nothing to delete: the role and the profile are kept for the next labs. 📘 "IAM is offered at no additional charge." ([IAM FAQ](https://aws.amazon.com/iam/faqs/))
