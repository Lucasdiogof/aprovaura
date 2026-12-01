# Privacy Policy — AprovaAura

Version 2026-12-01.

> (Translation of the Brazilian Portuguese text. In case of divergence, the pt-BR text prevails.)

This Policy explains what data AprovaAura processes, why, with whom we share it and what your rights are (Brazil's General Data Protection Law — LGPD). It replaces the 28/09/2026 policy.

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
| Authorization to share performance | only if sharing with a teacher is requested: record of the authorization and of the eligibility check (for minors, the legal guardian's authorization). We do not ask for age at sign-up and **do not collect date of birth**. |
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
| Sharing your statistics with the teacher who referred you | Specific, revocable **consent** (art. 7, I) |
| Security, fraud and abuse prevention, troubleshooting | Legitimate interest (art. 7, IX), with impact assessment and without harming your rights |
| Recording your acceptance of Terms and Policy | Legal obligation and regular exercise of rights (art. 7, II and VI) |

We do not sell data, and **we do not do behavioral profiling or behavioral advertising**.

## 4. Who we share with (processors)

These providers process data on our behalf, as necessary:

| Provider | What it receives |
|---|---|
| **Supabase** (database, authentication, functions, storage) | account, profile, progress, answers, essays, teacher link, consents, payment records (amounts and transaction IDs, no card) and acceptances |
| **Cloudflare** (web hosting and content delivery) | network data needed to deliver the web app (such as IP), served content |
| **AI providers** (Groq and Cloudflare Workers AI; Google Gemini is not used) | only topic, supporting texts, essay text and criteria, **without your identifiers** |
| **Resend** (transactional e-mail) | your e-mail and the message content (for example, the confirmation code) |
| **Google** and **Apple** (sign-in) | the providers receive the sign-in request and return your name, e-mail and identifier, as you authorize; Apple also receives the token revocation when you delete your account. Their own policies apply |
| **Apple (App Store)** and **Google Play** | data of the purchase/subscription made in the respective store, under their policies; we do not see your card |
| **Mercado Pago** | web payment data (card or Pix), processed by Mercado Pago; we do not see your card |
| **Partner teacher** (only with your consent) | performance statistics only, section 9 |

We may also disclose data when required by law or authority order.

## 5. Essay feedback and AI providers

- **Current status: AI essay feedback is available** to people with Premium access or an active trial. AI is used **only** to correct essays you submit: there is no chatbot or free conversation. The limit is **3 corrections per day** per user, across all providers.
- Feedback uses **external AI providers**, in priority order, switching automatically if the first is unavailable or out of quota: currently **Groq** and **Cloudflare Workers AI**. **Google Gemini** remains integrated but is **not used** (its free-tier terms allow content to be used to improve products). If we change providers we will update this Policy first. Which one processes an essay is an internal choice.
- We send **no identifiers**: no name, e-mail, account ID or username. The essay text, however, is content **you wrote**; **avoid including personal data about yourself or others**. We do not record the essay text or the full AI response in our logs; we keep only usage counts and error codes, without content. The essay and its feedback are stored in your account as your history.
- According to the official documentation read on 2026-11-26: Cloudflare states that content sent to Workers AI is not used to train models and is not retained after the response; Groq states that, by default, inputs and outputs are not retained, and logs may be kept for up to 30 days for reliability and abuse prevention. These providers may process data outside Brazil. We do not control these periods.
- Feedback is **generated by artificial intelligence**, may contain errors and is **study support and a practice estimate, not an official ENEM score** or an exam-board or teacher opinion. If you prefer, do not use AI feedback: the rest of the app does not depend on it. To report an inappropriate response, write to marketing@lucksrei.com.

## 6. International transfer

The database and authentication (Supabase) are hosted in the São Paulo region (sa-east-1, AWS). Our providers (such as Supabase, Cloudflare, Resend, Google, Apple, Mercado Pago and, for AI essay feedback, Groq and Cloudflare) may process data in other countries, including outside Brazil, such as the United States. These transfers follow arts. 33 et seq. of the LGPD and CD/ANPD Resolution No. 19/2024, and rely on the data-processing terms each provider publishes (data processing agreements with contractual data-protection clauses). You can ask for more information on this through our support channel.

## 7. Retention

- **Account, profile, progress and essays**: while the account exists; deleted on account deletion (section 8).
- **Access logs**: **6 months**, by legal obligation (Brazilian Internet Civil Framework, art. 15).
- **Financial data** (amounts, dates, transaction IDs): **anonymized and preserved** for the period required by legal/tax obligation. Exact period: for the period set by the applicable tax legislation.
- **Acceptance records**: for as long as needed to prove consent and compliance. 
- Data sent to AI providers: not retained by default according to each provider's documentation (Groq may keep logs up to 30 days); we do not control that period.

## 8. Account deletion

You may delete your account **in the app (Profile → Delete account)** or at https://lucksrei.com/projects/aura/data-deletion/. The action is permanent.

- **Deleted**: profile, progress, answers, essays, associated links and consents, login data.
- **Token revocation (Apple)**: if you signed in with Apple, we revoke the stored token **before** deleting the account. If Apple does not respond, the deletion is **not completed** and you can try again.
- **Anonymized and preserved**: financial records, unlinked from you, by legal obligation.
- **Retained by law**: access logs for 6 months.
- Deletion **does not cancel store subscriptions** (Apple/Google): cancel them in the store.

## 9. Teacher referral and sharing of performance

These are **two separate things**:

**Commercial link (referral)**: choosing a teacher is optional and can be done at sign-up or later in **My account**. The link is used to compute the teacher's commission on payments made **after** the link; it **does not depend** on sharing your performance and does not change the price you pay. In the portal the teacher sees **aggregated commercial indicators**, the commercial status of each link (trial, subscription, expired or courtesy, and the plan) identified only by a **pseudonymous label**, and their commissions. The teacher **does not see** your name, email, study statistics, essays, answers, credentials or payment data.

**Performance sharing (separate authorization)**: applies to users of **any age** and happens only with **recorded authorization and eligibility verified** by us. In this version there is no switch in the app: the request is made through the support channel. For **people under 18**, authorization must come from a **parent or legal guardian** ("guardian consent" method); without that verification sharing stays **blocked** and the teacher sees none of your individual data. With verified authorization the teacher sees the **identification needed (name and username), questions answered, right and wrong answers, performance by subject, activity, progress and Premium status**, and **never** email, password, credentials, payment or financial data, or full essays. The authorization (from the data subject or the guardian) can be revoked **at any time** through the support channel: revoking stops the teacher's access to individual data **without undoing the commercial link** or erasing commissions already generated. We keep the history of authorizations, revocations and verifications as proof.

## 10. Children and teenagers

AprovaAura can be used by **people of all ages**, including children and teenagers. We process children's and teenagers' data **in their best interest**, as required by LGPD art. 14, and follow the Digital ECA (Law No. 15,211/2025) and ANPD guidance, in particular ANPD Statement CD/ANPD No. 1/2023 on the legal bases applicable to this data.

- **We collect the minimum**: name, username, email, study goal and study data. We do not ask for date of birth, documents, location or contacts.
- **Children (under 12)**: processing requires specific, prominent consent from at least one parent or legal guardian. Because sign-up does not ask for age, if we learn that a child uses the Service without that authorization we may ask the guardian to confirm, suspend the account and delete the data, subject to legal obligations.
- **Teenagers**: should use the Service with their parents' or guardians' knowledge. Paid plans must be bought by someone aged 18 or over, or by a legal guardian, or with their authorization; in the stores, Apple's and Google's parental controls apply.
- **Guardian rights**: parents and guardians may request access, correction and deletion of a minor's data and revoke authorizations through the privacy channel (marketing@lucksrei.com) or by deleting the account in the app.
- **Sharing with a teacher**: for minors only with the legal guardian's verified authorization (section 9). Essays sent to AI carry no identifiers (section 5).
- **No behavioral profiling and no behavioral advertising.** The app has no ads and uses no compulsive-use features.

## 11. Your rights

Under LGPD art. 18, you may request: confirmation of processing; access; correction; anonymization, blocking or deletion of unnecessary data; portability; information on sharing; information on the possibility of refusing consent and its consequences; withdrawal of consent; and review of automated decisions. Ask through the privacy channel/DPO. You may also complain to the Brazilian National Data Protection Authority (ANPD).

## 12. Security

We use HTTPS, row-level access control (each user accesses only their own data), passwords not stored in plain text (credentials managed by the authentication service), segregation of processors and audited administrative access. No system is 100% secure; in case of a relevant incident, we will notify you and the ANPD as required by law.

## 13. Changes to this Policy

Material changes will be notified in advance and, when required, we will ask for new acceptance. Each version has a number and an effective date.
