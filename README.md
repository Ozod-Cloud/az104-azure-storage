# AZ-104 Lab 07 – Manage Azure Storage (CLI)

Hands-on lab from the Microsoft AZ-104 course, completed with **Azure CLI** instead of the portal.
Goal: create a secure storage account, protect blob data, share files and restrict network access.

## Tasks

| Task | What was done | File |
|---|---|---|
| 1 | Storage account (Standard, **RA-GRS**), public access disabled → selected networks with IP rules, soft delete 7 days, lifecycle rule **Movetocool** (30 days → Cool) | `cli/task1-storage-account.sh` |
| 2 | Private blob container `data`, **time-based immutability (180 days)**, upload to `securitytest/` folder (Hot tier), anonymous access test, **SAS token** (Read, 48h) | `cli/task2-blob-storage.sh` |
| 3 | File share `share1` (Transaction optimized), VNet `vnet1` with **Microsoft.Storage service endpoint**, storage access limited to the VNet only | `cli/task3-file-share.sh` |

## Key concepts

- **Redundancy** – LRS / ZRS / GRS / RA-GRS: RA-GRS keeps a read-only copy in the paired region (East US → West US).
- **Lifecycle management** – automatically moves old data to cheaper tiers (Hot → Cool → Archive).
- **Immutable storage (WORM)** – data can't be modified or deleted during the retention period; protects against ransomware and meets compliance.
- **SAS token** – time-limited, permission-scoped access without sharing the account key.
- **Service endpoint + firewall** – storage is reachable only from a specific VNet subnet.

## Real-world issues I hit

- **Network rules apply to Cloud Shell too** – files had to be uploaded *before* IP rules were removed, otherwise `AuthorizationFailure`.
- **Portal "Add client IP" vs CLI** – the browser and Cloud Shell have different public IPs, so both were added.
- **Anonymous URL returns `PublicAccessNotPermitted`** – expected for a private container; SAS URL worked.
- **SAS tokens are secrets** – never committed to the repo.
- **`git commit` failed: "Author identity unknown"** – new Cloud Shell session; fixed with `git config` (typo `user.mail` vs `user.email` caught).

## Skills demonstrated

Azure CLI · Bash scripting · Azure Storage · Blob & Files · SAS · Immutability policies · Lifecycle management · VNet service endpoints · Git/GitHub
