# Privacy Policy — AprovaAura

Version 2027-01-15.

> (Translation of the Brazilian Portuguese text. In case of divergence, the pt-BR text prevails.)

This Policy explains what data AprovaAura processes, why, with whom we share it and what your rights are (Brazil's General Data Protection Law — LGPD). It replaces the 01/12/2026 policy (version 2026-12-01). What changed: date of birth and guardian authorization for minors (items 2 and 10), age rules for AI feedback and for sharing with a teacher (items 5 and 9), reports inside the app and new retention periods (item 7).

## 1. Controller and contact

Controller: Lucas Diogo Franca (marca Lucksrei), CNPJ 54.868.173/0001-55, Rua CB-5, No. 77, Residencial Cléa Borges, ZIP 74884-702, Goiânia, Goiás, Brazil.
Data protection officer: the controller itself, through marketing@lucksrei.com. Under ANPD Resolution CD/ANPD No. 2/2022, small-scale processing agents may be exempt from appointing a data protection officer provided they keep a communication channel with data subjects, which is this one.
Privacy and support channel: marketing@lucksrei.com · https://lucksrei.com/projects/aura/support/

## 2. Data we process

| Category | Examples |
|---|---|
| Account | e-mail, password (**not stored in plain text**; credentials are managed by the authentication service), e-mail confirmation |
| Sign in with Google or Apple | name, e-mail and a unique identifier provided by the provider; with Google, also the address (URL) of your profile photo; with Apple, your real e-mail or the hidden address ("Hide My Email"). Details in item 2.1 |
| Profile | name and username, study goal (ENEM, Vestibulares or Concursos), exam year; language and theme stay on the device only. Older accounts may have saved "subjects of interest", which the app no longer uses |
| Age | **date of birth** (day, month and year) entered by you, or by whoever created the account, on the age screen, and what follows from it: whether the account belongs to a person under 18 and whether guardian authorization is needed. We do not ask for documents, photos or biometrics. Accounts created before version 1.3.1 may be asked to enter the date at next access |
| Guardian | when guardian authorization is needed: the **guardian's e-mail** (entered by the minor), the guardian's declaration (over 18 and legal guardian), the scopes granted or denied (use of the app; sharing performance with a teacher), date and time, version of the text shown, method and an **irreversible code (hash) of the IP**. The authorization link is **single-use**: we keep only the token's hash, never the token. We also keep a hash of the guardian's e-mail, only to limit abuse |
| Sharing with a teacher | record of the authorization, of its revocation and of the eligibility check (for minors, the guardian's authorization) |
| Reports | when you use "Report this marking" (AI essay feedback) or report an error in a question: your user ID, the feedback or question, the reason and the optional text you write |
| Study | answers, progress by subject/topic, mock exams, streak and points |
| Essays | topic, text, draft and feedback result (estimated score and comments) |
| Teacher | link to a partner teacher (when any) and your consents. If you are a partner teacher (by administrator invitation): display name, code, percentage and Pix key to pay commissions, handled in the teacher portal |
| Subscription and payments | plan, period, amounts and transaction identifiers. **We do not receive or store card numbers.** |
| Acceptances | record of which version of the Terms and this Policy you accepted, when, by which route (sign-up or app) and on which platform (Android, iOS or Web) |
| Access logs | IP address and access date/time, as required by law |

### 2.1 Sign in with Google or Apple, password and account recovery

- You can create an account with e-mail and password, or **sign in with Google or Apple**. In that case we receive from the provider, as you authorize: your **name, e-mail and a unique identifier** of your account at the provider; Google also provides the address (URL) of your profile photo, which the authentication service records but the app neither uses nor displays. Apple may give us your real e-mail or a **hidden address** ("Hide My Email"); we use the address Apple provides. Apple provides the name only on the first sign-in. We do not receive your Google or Apple password.
- For new accounts created through these providers we ask for a **name and username** (you can edit what the provider suggests) and for your **acceptance of the Terms and this Policy**.
- **There is no screen to connect or disconnect providers.** If you sign in with Google or Apple using the same e-mail as an existing account whose e-mail has already been verified, the sign-in is linked to that account; with a different e-mail (for example, "Hide My Email"), a new account is created.
- You can **create or change a password** in Profile → My account → Security and recover it from the sign-in screen. Passwords are **not stored in plain text**: credentials are managed by the authentication service (Supabase).
- **How to stop using a provider:** you can remove AprovaAura's access in your Google or Apple account settings (Apple: Settings → your name → Sign in with Apple). This blocks new sign-ins through that provider but **does not delete** your account or data here; if you have no password, create one first to keep signing in. To erase everything, delete the account (item 8): the provider sign-in data is erased and, for Apple, the token is revoked.
- We store, encrypted, the **Apple refresh token**, only so we can **revoke it when you delete your account** (item 8).
- **Free trial used once**: to prevent the same trial from being reused, we keep an **irreversible code (salted hash) of the provider identifier**, with no e-mail and no link to your account.
- **E-mail confirmation and account recovery**: we e-mail you a confirmation code and, if you ask, a code or link to reset your password.

## 3. Purposes and legal bases (LGPD, art. 7)

| Purpose | Legal basis |
|---|---|
| Create and maintain your account, authenticate, confirm e-mail, send transactional e-mails | Performance of a contract (art. 7, V) |
| Provide the Service: questions, mock exams, progress, subject-based personalization | Performance of a contract (art. 7, V) |
| Sign in with Google or Apple | Performance of a contract (art. 7, V) |
| Prevent reuse of the free trial (irreversible code of the provider identifier) | Legitimate interest (art. 7, IX) |
| AI essay feedback when you request it | Performance of a contract (art. 7, V), at your request; see section 5 |
| Billing, paid access, financial reconciliation, courtesies | Performance of a contract (art. 7, V) and legal obligation (art. 7, II) |
| Keeping access logs and tax/financial records | Legal obligation (art. 7, II) |
| Sharing your statistics with the teacher who referred you | Specific, revocable **consent** (art. 7, I); for people under 18, the **legal guardian's authorization** |
| Asking for date of birth, applying age rules, requesting, recording and allowing revocation of guardian authorization, and e-mailing the guardian (request, confirmation and notice) | Protection of the best interest of children and teenagers and compliance with a legal or regulatory obligation (LGPD, art. 14 and art. 7, II); for children, the **specific, prominent consent** of a parent or guardian (art. 14, §1). The guardian's e-mail is used only for this |
| Receiving and handling reports about AI feedback and errors in questions | Legitimate interest (art. 7, IX) and security of the Service |
| Security, fraud and abuse prevention, troubleshooting | Legitimate interest (art. 7, IX), with impact assessment and without harming your rights |
| Recording your acceptance of Terms and Policy | Legal obligation and regular exercise of rights (art. 7, II and VI) |

We do not sell data, and **we do not do behavioral profiling or behavioral advertising**.

## 4. Who we share with (processors)

These providers process data on our behalf, as necessary:

| Provider | What it receives |
|---|---|
| **Supabase** (database, authentication, functions, storage) | account, profile, progress, answers, essays, teacher link, consents, payment records (amounts and transaction IDs, no card) and acceptances |
| **Cloudflare** (web hosting and content delivery) | network data needed to deliver the web app (such as IP), served content |
| **AI providers** (Groq and Cloudflare Workers AI; Google Gemini is not used) | only topic, supporting texts, essay text and criteria, **without your identifiers**; for people under 18, only under the conditions of item 5 |
| **Resend** (transactional e-mail) | your e-mail, the guardian's e-mail (when authorization is requested) and the message content (for example, the confirmation code or the authorization link) |
| **Google** and **Apple** (sign-in) | the providers receive the sign-in request and return your name, e-mail and identifier, as you authorize; Apple also receives the token revocation when you delete your account. Their own policies apply |
| **Apple (App Store)** and **Google Play** | data of the purchase/subscription made in the respective store, under their policies; we do not see your card |
| **Mercado Pago** | web payment data (card or Pix), processed by Mercado Pago; we do not see your card |
| **Partner teacher** (only with your consent) | performance statistics only, section 9 |

We may also disclose data when required by law or authority order.

## 5. Essay feedback and AI providers

- **Current status: AI essay feedback is available** to people with Premium access or an active trial who meet the age rules below. AI is used **only** to correct essays you submit: there is no chatbot or free conversation. The limit is **3 corrections per day** per user, across all providers.
- **Age rules**: adults may use it. For **people under 18**, AI feedback is only available **with the guardian's authorization** (item 10); without it, the essay stays saved, nothing is sent to a provider and no correction is counted against the limit. [CONDICIONAL-IA18: migration 20270102000100 currently applies the use cutoff (16) to AI; the 1.3.1 server must apply the age-18 cutoff (configurable) before this Policy is published. If the final cutoff is different, adjust this item and item 10.]
- Feedback uses **external AI providers**, in priority order, switching automatically if the first is unavailable or out of quota: currently **Groq** and **Cloudflare Workers AI**. **Google Gemini** remains integrated but is **not used** and would never receive minors' data under any circumstances (its free-tier terms allow content to be used to improve products and prohibit applications used by people under 18). If we change providers we will update this Policy first. Which one processes an essay is an internal choice.
- We send **no identifiers**: no name, e-mail, account ID, date of birth or username. The essay text, however, is content **you wrote**; **avoid including personal data about yourself or others**. We do not record the essay text or the full AI response in our logs; we keep only usage counts and error codes, without content. The essay and its feedback are stored in your account as your history.
- According to the providers' official documentation read on 2026-12-01: **Cloudflare** states that content processed by Workers AI is not used to train models and that, in standard inference, inputs and outputs are not retained after the response (retention may occur if features such as AI Gateway, with logging or caching, are turned on; **we do not use them**: we call the Workers AI API directly); **Groq** states that, by default, it does not retain inference data, that it may keep temporary logs for up to 30 days for reliability and abuse prevention, that it offers a zero data retention (ZDR) option and that, under its contract, it may not use inputs and outputs to train models without the customer's permission; Groq stores data in cloud buckets in the United States. [CONDICIONAL-ZDR: if Groq zero data retention is switched on in our account before publication, add "and zero data retention is switched on in our account"; if not, remove this marker and keep the text above.] These providers may process data outside Brazil. We do not control these periods.
- Feedback is **generated by artificial intelligence**, may contain errors and is **study support and a practice estimate, not an official ENEM score** or an exam-board or teacher opinion. If you prefer, do not use AI feedback: the rest of the app does not depend on it.
- **Reporting inside the app**: on the feedback result, the **"Report this marking"** button lets you say it is incorrect, offensive or inappropriate (with optional text of up to 500 characters). Each correction can be reported once; reports are reviewed by the administrator and used to improve the service. You can also write to marketing@lucksrei.com.

## 6. International transfer

The database and authentication (Supabase) are hosted in the São Paulo region (sa-east-1, AWS). Our providers (such as Supabase, Cloudflare, Resend, Google, Apple, Mercado Pago and, for AI essay feedback, Groq and Cloudflare) may process data in other countries, including outside Brazil, such as the United States. These transfers follow arts. 33 et seq. of the LGPD and CD/ANPD Resolution No. 19/2024 and rely on the data-processing agreements each provider publishes. From what we read on 2026-12-01, Groq's agreement (effective 2025-10-15) cites European Union, United Kingdom and Swiss standard contractual clauses, and Cloudflare's (version 6.4, of 2026-04-03) cites EU standard clauses, the Data Privacy Framework and CBPR/PRP certifications; **we did not find in those agreements a clause specific to the LGPD**. We therefore adopt minimization measures (sending no identifiers and no contact data) and, for minors, guardian authorization before anything is sent to AI. You can ask for more information through our support channel.

## 7. Retention

- **Account, profile, progress, essays and date of birth**: while the account exists; deleted on account deletion (section 8).
- **Guardian's e-mail**: deleted when the request expires (7 days), is cancelled or replaced, and whenever the account is deleted; while the authorization is active, it is kept so we can send confirmations and notices to the guardian.
- **Record of guardian authorizations** (scopes, dates, text version, IP hash): while the account exists, to prove consent and allow revocation; deleted with the account.
- **Reports about feedback or questions**: while the account exists; a feedback report does not contain the essay text.
- **Access logs**: **6 months**, by legal obligation (Brazilian Internet Civil Framework, art. 15).
- **Financial data** (amounts, dates, transaction IDs): **anonymized and preserved** for the period required by legal/tax obligation, under the applicable tax legislation.
- **Acceptance records** of the Terms and Policy: for as long as needed to prove consent and compliance.
- Data sent to AI providers: not retained by default according to each provider's documentation (Groq may keep logs up to 30 days); we do not control that period.

## 8. Account deletion

You may delete your account **in the app (Profile → Delete account)** or at https://lucksrei.com/projects/aura/data-deletion/. For a minor's account, the **guardian** can also delete it through the authorization link (item 10), in two steps. The action is permanent.

- **Deleted**: profile, date of birth, progress, answers, essays, associated links and consents, guardian authorization records and the guardian's e-mail, reports and login data.
- **Token revocation (Apple)**: if you signed in with Apple, we revoke the stored token **before** deleting the account (this also applies when deletion is requested by the guardian). If Apple does not respond, the deletion is **not completed** and can be tried again.
- **Anonymized and preserved**: financial records, unlinked from you, by legal obligation.
- **Retained by law**: access logs for 6 months.
- Deletion **does not cancel store subscriptions** (Apple/Google): cancel them in the store.

## 9. Teacher referral and sharing of performance

These are **two separate things**:

**Commercial link (referral)**: choosing a teacher is optional and can be done at sign-up or later in **My account**. The link is used to compute the teacher's commission on payments made **after** the link; it **does not depend** on sharing your performance and does not change the price you pay. In the portal the teacher sees **aggregated commercial indicators**, the commercial status of each link (trial, subscription, expired or courtesy, and the plan) identified only by a **pseudonymous label**, and their commissions. The teacher **does not see** your name, email, study statistics, essays, answers, credentials or payment data.

**Performance sharing (separate authorization)**: applies to users of **any age** and happens only with **recorded authorization**. You switch sharing on or off in **My account → Teacher monitoring** [CONDICIONAL-UI: confirm the card name and path in the final app]. For **people under 18**, the **separate** authorization of a **parent or legal guardian** for this sharing is needed **first** ("sharing" scope of the authorization link, item 10); the guardian can revoke it **on its own**, without affecting use of the app, and revoking it also switches off the student's consent. Without it, sharing stays **blocked** and the teacher sees no individual data. For **adults**, sharing depends on your recorded authorization and on eligibility verified by us; a mere statement of being an adult is not enough. With authorization the teacher sees the **identification needed (name and username), questions answered, right and wrong answers, performance by subject, activity, progress and Premium status**, and **never** email, password, credentials, payment or financial data, or full essays. The authorization can be revoked **at any time**, in the app, by the guardian (for a minor) or through the support channel: revoking stops the teacher's access to individual data **without undoing the commercial link** or erasing commissions already generated. We keep the history of authorizations, revocations and verifications as proof.

## 10. Children and teenagers

AprovaAura can be used by **people of all ages**, including children and teenagers. **We are not a service directed at children** and we are not in the stores' kids categories; a store's age rating describes content and is **not an age limit** for using the app. We process children's and teenagers' data **in their best interest**, as required by LGPD art. 14, and follow the Digital ECA (Law No. 15,211/2025) and ANPD guidance, in particular ANPD Statement CD/ANPD No. 1/2023.

### 10.1 Date of birth

- On first access to version 1.3.1 (or when creating the account) we ask for your **date of birth** on a neutral screen: day, month and year, with no pre-filled value and no minimum age shown. We keep only the date, to know whether an age restriction applies and when it ends; **we do not ask for documents, photos or biometrics**.
- The date is **entered by you**: it is not identity verification. Once a minor has entered a date, it cannot be changed in the app to an older age (only through support, on reasonable proof).

### 10.2 Rules by age

- **Under 16**: use of the app depends on **guardian authorization**. The current limit is 16; it is a setting we may adjust, saying so here, and is **not** a universal legal limit.
- **Under 18**: **sharing performance with a teacher** (item 9) and **AI feedback** (item 5) depend on guardian authorization, in separate scopes.
- **16 and 17**: no use authorization, but with the requirements above for sharing and AI.
- **18 or over**: no guardian authorization.
- While the required authorization does not exist, a minor's account has **no access to content or purchases**, and can only enter the age, request authorization, read the Terms and this Policy, sign out and delete the account. The **72-hour trial only starts** once the requirement is met.
- **Older accounts** with no date of birth keep working until the app asks for the date; after that the rules above apply.

### 10.3 How we request guardian authorization

- The minor enters the **guardian's e-mail** (different from their own). We send the guardian a message with a **single-use link, valid for 7 days**. Whoever opens the link sees the minor's name and a partly masked e-mail, **declares to be over 18 and the minor's legal guardian**, and chooses, **separately**, whether to authorize **use of the app** and **sharing performance with a teacher** (sharing is optional and unticked).
- We record: version of the text shown, scopes, date and time, method and an IP hash. The guardian receives a **confirmation message** explaining how to revoke [CONDICIONAL-UI: confirm that the confirmation e-mail is implemented in 1.3.1; the e-mail templates are being built separately].
- If the guardian does not reply within 7 days, the request **expires** and their e-mail is deleted; the minor can ask again. To prevent abuse we limit the number of requests per account and per guardian e-mail.
- For children, the guardian's e-mail is used **only** to request authorization (LGPD, art. 14, §3).

### 10.4 Limits of this authorization (please read)

**A confirmed e-mail is not identity verification.** We cannot prove that whoever opened the link is actually an adult or the minor's legal guardian, and we do not want to collect documents or biometrics from families for that, out of respect for data minimization. We make **reasonable efforts, considering the available technologies** (LGPD, art. 14, §5): a single-use link with a deadline, the guardian's declaration, an e-mail different from the minor's, limits against abuse and a record. For that reason **we do not say that age or the guardian were "verified"**. If you think there was an error or misuse, contact us (marketing@lucksrei.com); we can review and, if appropriate, revoke the authorization.

### 10.5 Guardian rights

Through the same link, the guardian can, **at any time**: see the status; **grant or revoke each authorization separately** (revoking use blocks the minor's access again; revoking sharing stops the teacher's access); and **delete the minor's account**, in two steps (item 8). The guardian can also request access, correction and deletion of the minor's data at marketing@lucksrei.com (item 11).

### 10.6 Purchases

Minors without the required authorization cannot subscribe or restore a subscription. Payment is always made on the store account or payment method of whoever pays, and the guardian is responsible for subscriptions made under their authorization.

### 10.7 Store age signals

Today we **do not use** the age signals provided by the stores (Play Age Signals and Apple's Declared Age Range). If we start using them we will update this Policy and use them **only** to adapt the experience to age and to comply with the law, never for advertising, profiling or analytics.

### 10.8 Territory and COPPA

AprovaAura is aimed at the Brazilian public (ENEM, entrance exams and civil service exams) and, on Google Play, is available **only in Brazil** (checked in the Play Console on 2026-12-01). [CONDICIONAL-TERRITORIO: check in App Store Connect > Availability which countries the App Store covers and adjust this sentence; if there is distribution in the United States, describe how COPPA is handled.] We do not target children in other countries. If the service is ever offered in the United States or the European Union, we will update this Policy first and, until there is a suitable parental-consent method, sharing with a teacher will stay blocked for people under 13 outside Brazil.

### 10.9 Other commitments

**No behavioral profiling and no behavioral advertising.** The app has no ads, chat, feed or interaction between users, and uses no compulsive-use features. Essays sent to AI carry no identifiers (item 5).

## 11. Your rights

Under LGPD art. 18, you may request: confirmation of processing; access; correction; anonymization, blocking or deletion of unnecessary data; portability; information on sharing; information on the possibility of refusing consent and its consequences; withdrawal of consent; and review of automated decisions. Ask through the privacy channel/DPO. You may also complain to the Brazilian National Data Protection Authority (ANPD).

## 12. Security

We use HTTPS, row-level access control (each user accesses only their own data), passwords not stored in plain text (credentials managed by the authentication service), segregation of processors and audited administrative access. No system is 100% secure; in case of a relevant incident, we will notify you and the ANPD as required by law.

## 13. Changes to this Policy

Material changes will be notified in advance and, when required, we will ask for new acceptance. Each version has a number and an effective date.
