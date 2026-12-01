# User guide

This guide covers using the application. For installation, configuration, and provider setup, see [README.md](README.md).

## Accounts and access

Sign in with the account provided by your administrator. Use **Sign out** in the top navigation to end your session; you will be returned to the sign-in page.

For a locally seeded demo, use one of these accounts:

| Role | Email | Password |
| --- | --- | --- |
| Administrator | `admin@example.test` | The value of `ADMIN_PASSWORD` used when seeding |
| Editor | `editor@example.test` | The value of `SEED_PASSWORD` used when seeding |

These are synthetic local accounts, not production credentials. The app does not set a default password; configure both environment variables before running the seed task as described in [README.md](README.md). No reviewer account is seeded by default.

| Role | Main capabilities |
| --- | --- |
| Reviewer | View the review queue and record suggestion decisions |
| Editor | Manage sources and published resources, review suggestions, and view audit history |
| Administrator | Editor capabilities plus user and role management |

## Prepare the workspace

1. **Add resources.** In **Resources**, create a record for each published item that may depend on changing evidence. Include its current title and body. Only resources with **Published** status are considered during analysis; drafts and archived resources are excluded.
2. **Add sources.** In **Sources**, create a source record for each document or guidance source the team relies on.
3. **Add a source version.** Open a source, choose **Add new version**, enter a label, then paste document text or upload a UTF-8 plain-text, Markdown, or CSV file up to 1 MB. Analysis runs in the background. Later versions are compared with the previous version; the first version has no earlier version to compare against.

Published resource text is chunked and indexed for semantic retrieval after creation or edits. On a resource page, **Retrieval index** shows whether its index is pending, indexing, indexed, skipped, or failed. Analysis waits for all published resource indexes to be indexed instead of silently ignoring resources; editors can retry failed indexing there.

## Review a source analysis

Open the version to see its analysis status, a concise advisory summary, the exact detected changes, and any resource suggestions. Suggestions are based on retrieved passages, with exact source and resource quotes. Check the summary against the change list. A completed analysis may have no suggestions; that is not proof that no resource is affected.

For each item in **Review queue**:

1. Open the suggestion and confirm the source version.
2. Compare the quoted changed-source passage with the quoted published-resource passage. Treat the rationale as an AI-generated lead, not a conclusion.
3. Choose both a **Decision** and a **Status**:
   - **Decision** records the action: update, re-review, or leave unchanged.
   - **Status** records the suggestion outcome: accepted, rejected, or corrected.
4. Add a rationale for the human decision and choose **Record decision**.

Recording a decision does not edit or publish the resource. Make any content change through your normal publishing process. The review decision and reviewer are recorded for traceability.

## Analysis failures

Versions move through queued, running, completed, or failed status. If a version fails, check its input and the workspace's AI-provider configuration, then use **Retry analysis** on that failed version. Retries are available only for failed analyses. If a version remains queued or running, the background worker may not be running; see the setup instructions in [README.md](README.md).

## Audit history and accounts

Editors and administrators can open **Audit** to review recorded workspace actions. Administrators can open **Users** to create accounts and change roles. Role changes are recorded in the audit history.

## Handling content

Use synthetic or approved non-sensitive content only. If the OpenAI adapter is enabled, published resource chunks are sent to the configured embeddings provider and retrieved passages plus source changes are sent for analysis; check provider configuration and data-handling policy before adding content. The adapter does not make clinical decisions or publish resources.
