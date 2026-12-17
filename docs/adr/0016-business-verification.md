# 0016: Companies register themselves in the app

Date: 2026-12-17. Status: accepted.

## Context

Until now a ProCap admin created every company by hand after a call with the builder. That does not scale, and it
makes every builder wait for a person. The owner asked for a self-service path in the app, checked by AI, with an email
when the company is approved.

## Decision

- **Where:** Settings → Business account in the app. The company sends its registered (legal) name, city, GST number,
  RERA number, a photo of its RERA registration, registered office address (which must match GST), an optional working
  address, and the owner's name, mobile number and email.
- **Who decides:** a verifier or admin, in the admin panel's Business checks page. Approving creates the company with
  the applicant as its owner, notifies them in the app and by push, and emails them. A rejection carries a reason they
  see in the app, and they can send again.
- **AI later:** the owner chose AI for clear cases and people for doubtful ones, but no AI key exists yet, so people
  decide every application for now. An AI check reads the RERA photo and the typed details only; it cannot prove a GST
  or RERA number is real, so doubtful cases always go to staff.
- **Email:** Resend, sent from the admin panel's server code (`RESEND_API_KEY`, `RESEND_FROM` in Vercel). Until those
  are set the approval still works and the panel says no email went.
- **Privacy:** the owner's mobile and email live in a private table the app cannot read; documents sit in a private
  bucket that only the applicant and verifiers open. Both are in the person's data export, and the documents are
  removed with the account.
- **Abuse:** one application waiting at a time, five a day, ten uploaded files per person, and a GST number can belong
  to only one approved company.

## Consequences

- Admins no longer need to create companies by hand; `/admin/companies` stays for special cases.
- Email confirmation (a code sent to the email first) is not built: a mistyped email only means the welcome email is
  lost, and the app notification still arrives.
