---
title: OrderFiles Subprocessors
description: All the third-party subprocessors that we use to run OrderFiles.
---

# OrderFiles subprocessors

We use third party subprocessors, such as cloud computing providers and customer support software, to run OrderFiles (the service). We establish GDPR-compliant data processing agreements with each subprocessor, extending [GDPR safeguards](../regulations/index.md) everywhere personal data is processed.

The following is a list of personal data subprocessors we use:

- [Cloudflare](https://www.cloudflare.com/trust-hub/gdpr/). Application hosting (Workers) and file storage in the EU (R2), with a daily backup copy of stored files in a second EU R2 bucket.
- [DigitalOcean](https://www.digitalocean.com/legal/gdpr/). Database hosting (PostgreSQL) in Frankfurt, Germany.
- [Amazon Web Services](https://aws.amazon.com/compliance/gdpr-center/). Isolated database backups in Ireland (S3).
- [Clerk](https://clerk.com/legal/privacy). Authentication and user management.
- [Stripe](https://stripe.com/privacy). Payment processing.
- [Sentry](https://blog.sentry.io/2018/03/14/gdpr-sentry-and-you). Error reporting software, with EU data storage in Frankfurt, Germany.
- [Mailgun](https://www.mailgun.com/gdpr/). Inbound order email forwarding, on EU servers.
- [Resend](https://resend.com/legal/privacy-policy). Transactional email, sent from the EU (Ireland).
