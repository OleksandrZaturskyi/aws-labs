# 05. Secrets Manager vs Parameter Store: reading, KMS and deletion

A short lab: the same value stored as a `SecureString` parameter and as a secret, read by the admin session and by a narrow role, then deleted.

## Reading
- [AWS Systems Manager](https://tutorialsdojo.com/aws-systems-manager/) (Tutorials Dojo): Parameter Store section
- [AWS Secrets Manager](https://tutorialsdojo.com/aws-secrets-manager/) (Tutorials Dojo)
- [Parameter Store](https://docs.aws.amazon.com/systems-manager/latest/userguide/systems-manager-parameter-store.html), [SecureString and KMS](https://docs.aws.amazon.com/systems-manager/latest/userguide/secure-string-parameter-kms-encryption.html), [standard vs advanced parameters](https://docs.aws.amazon.com/systems-manager/latest/userguide/parameter-store-advanced-parameters.html)
- [Secrets Manager](https://docs.aws.amazon.com/secretsmanager/latest/userguide/intro.html), [deleting a secret](https://docs.aws.amazon.com/secretsmanager/latest/userguide/manage_delete-secret.html), [rotation](https://docs.aws.amazon.com/secretsmanager/latest/userguide/rotating-secrets.html)

## Names
- parameter: `test_parameter` (`SecureString`, AWS managed key `aws/ssm`)
- secret: `/lab/db-password` (key/value, AWS managed key `aws/secretsmanager`)
- narrow role: `MyRole` from [lab 03](../03-iam-assume-role/), CLI profile `my-role`; admin session: profile `lab`

## Goals
1. The same value lives in both places, and the admin session reads both
2. `my-role` reads the parameter decrypted, with the least permissions
3. `my-role` reads the secret
4. The secret is deleted, and I know what happens during the recovery window

## Predictions
<!-- my answers before trying -->
1. What comes back from the parameter without decryption, and from the secret?
   - the parameter: an encrypted string; the secret: plain text
2. Is `ssm:GetParameter` alone enough to read the parameter decrypted?
   - no, KMS permissions are needed too
3. Calling `kms decrypt` on the parameter's ciphertext directly, bypassing SSM?
   - it decrypts, since the key policy allows it
4. What does the role need to read the secret? Is `kms:Decrypt` needed?
   - `secretsmanager:GetSecretValue`, no KMS
5. After a plain `delete-secret`: can it be read? Can a new secret with the same name be created?
   - it can be read; a new one only after 7 days

## What I saw
Labels: see the [sources legend](../README.md#sources-legend).

| Case | Result |
|------|--------|
| `get-parameter` without `--with-decryption` | ✓ `Value` is the KMS ciphertext |
| `get-parameter --with-decryption` | ✓ plain value |
| `get-secret-value` | ✓ plain `SecretString` (JSON for a key/value secret) |
| `my-role` with only `ssm:GetParameter`, `--with-decryption` | ✗ prediction: decrypted without any `kms:Decrypt` in the role's policies |
| `kms decrypt` of that ciphertext under `my-role` | ✗ prediction: AccessDenied, "no resource-based policy allows the kms:Decrypt action" |
| `my-role` without a Secrets Manager permission | AccessDenied, "no identity-based policy allows the secretsmanager:GetSecretValue action" |
| `my-role` with only `secretsmanager:GetSecretValue` on the secret's ARN | ✓ secret returned, no `kms:Decrypt` needed |
| `delete-parameter`, then `get-parameter` | `ParameterNotFound` at once |
| plain `delete-secret` | `DeletionDate` 30 days later |
| `get-secret-value` after that | ✗ prediction: `InvalidRequestException`, "marked for deletion" |
| new secret with the same name | "A secret with this name already exists" |

Other observations:
- 🔬 Why `my-role` could decrypt the parameter: the key policy of `aws/ssm` allows `kms:Decrypt` to every principal in the account, but only through SSM in this Region:

```json
{
  "Sid": "Allow access through SSM for all principals in the account that are authorized to use SSM",
  "Effect": "Allow",
  "Principal": { "AWS": "*" },
  "Action": ["kms:Encrypt", "kms:Decrypt", "kms:ReEncrypt*", "kms:GenerateDataKey*", "kms:DescribeKey"],
  "Resource": "*",
  "Condition": {
    "StringEquals": {
      "kms:CallerAccount": "000000000000",
      "kms:ViaService": "ssm.eu-north-1.amazonaws.com"
    }
  }
}
```

  A direct `kms decrypt` doesn't come through SSM, so the condition fails; the role's own policies have no `kms:Decrypt`, so it's an implicit deny.
- 🔬 The key policy of `aws/secretsmanager` has the same statement with `kms:ViaService = secretsmanager.eu-north-1.amazonaws.com` (and `secretsmanager.*.amazonaws.com` for `kms:GenerateDataKey*`).
- 🔬 The IAM console lists `kms:Decrypt` as a dependent action of `GetSecretValue` that "might be required". Not needed here, with the AWS managed key.
- 🔬 The error text names the side that is missing an Allow: "no identity-based policy" (the role) vs "no resource-based policy" (the key).
- 🔬 A new Allow on `MyRole` took about a minute to apply to an existing session, the same as in lab 03. ❔ IAM eventual consistency, not checked in the docs.
- 🔬 A secret ARN ends with a random suffix (`-xzRSBx`) that the name doesn't have.

### Screenshots
![Parameter without decryption: Value is ciphertext](screenshots/01-parameter-encrypted.png)
![Parameter with --with-decryption: plain value](screenshots/02-parameter-with-decryption.png)
![Secret: plain SecretString](screenshots/03-secret-plaintext.png)
![Inline policy with only ssm:GetParameter](screenshots/04-policy-ssm-getparameter-only.png)
![my-role decrypts the parameter without kms:Decrypt](screenshots/05-my-role-decrypts-without-kms.png)
![The caller is assumed-role/MyRole](screenshots/06-caller-is-my-role.png)
![Direct kms decrypt under my-role: no resource-based policy allows](screenshots/07-direct-kms-decrypt-denied.png)
![IAM console: GetSecretValue depends on kms:Decrypt (might be required)](screenshots/08-getsecretvalue-depends-on-kms-decrypt.png)
![Inline policy: GetSecretValue on one secret](screenshots/09-policy-getsecretvalue-one-secret.png)
![Secret denied: no identity-based policy allows](screenshots/10-secret-denied-no-identity-policy.png)
![my-role reads the secret](screenshots/11-my-role-reads-secret.png)
![Parameter deleted at once: ParameterNotFound](screenshots/12-parameter-deleted-at-once.png)
![delete-secret: DeletionDate 30 days later, then marked for deletion](screenshots/13-delete-secret-30-days.png)
![Reading a secret marked for deletion](screenshots/14-secret-marked-for-deletion.png)
![The name is still taken during the recovery window](screenshots/15-secret-name-still-taken.png)

## Takeaways
- 📘 `SecureString` without a key specified uses "the AWS managed key that Systems Manager automatically creates in your account. This KMS key has the `aws/ssm` alias." "When you get a `SecureString` parameter from Parameter Store, its value is encrypted." ([SecureString and KMS](https://docs.aws.amazon.com/systems-manager/latest/userguide/secure-string-parameter-kms-encryption.html))
- 📘 "To decrypt either type of `SecureString` parameter value, the user needs `kms:Decrypt` permission." With `aws/ssm` that permission comes from the key policy, through SSM only (🔬 above). 📘 "you cannot establish access control policies for the default `aws/ssm` KMS key": to limit who decrypts, use a customer managed key. (same page)
- 📘 Standard parameters: up to 10,000, 4 KB, "No additional charge"; advanced: 100,000, 8 KB, "Charges apply". ([advanced parameters](https://docs.aws.amazon.com/systems-manager/latest/userguide/parameter-store-advanced-parameters.html))
- 📘 Parameter Store: "Credential rotation: None"; "For secrets such as database credentials, API keys, or tokens, we recommend AWS Secrets Manager". ([Parameter Store](https://docs.aws.amazon.com/systems-manager/latest/userguide/systems-manager-parameter-store.html)) Secrets Manager has managed rotation and rotation by a Lambda function. ([rotation](https://docs.aws.amazon.com/secretsmanager/latest/userguide/rotating-secrets.html))
- 📘 Deleting a secret: "a recovery window of a minimum of seven days"; "Secrets Manager immediately makes the secrets inaccessible and scheduled for deletion"; `--force-delete-without-recovery` "deletes a secret immediately … You can't recover this secret." ([deleting a secret](https://docs.aws.amazon.com/secretsmanager/latest/userguide/manage_delete-secret.html)) 🔬 Without flags the window was 30 days, and the name stayed taken.
- 📘 "There is no charge for secrets that you have marked for deletion." ([Secrets Manager](https://docs.aws.amazon.com/secretsmanager/latest/userguide/intro.html))

## Cleanup
- the parameter is deleted
- the secret is in its recovery window until 16.01.2027 (free); `restore-secret` or `--force-delete-without-recovery` to end it earlier
- inline policies `GetLabParameters` and `GetLabSecret` on `MyRole`: remove when not needed
