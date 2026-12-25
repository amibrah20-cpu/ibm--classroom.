IBM CLASSROOM — STAGE 2 STARTER

WHAT'S INCLUDED
- Responsive website UI
- Supabase phone OTP sign-up/sign-in integration hook
- User profile schema with Student, Teacher, Parent, Administrator roles
- Phone-number contact discovery with opt-in privacy
- Contact requests and acceptance
- Direct conversations and realtime message subscription
- Supabase Row Level Security policies

IMPORTANT
This is an integration-ready starter, not a live hosted service yet. You must create and configure a Supabase project before real accounts, SMS verification, contact requests, or messages can work. Do not enter real user data until you have configured and tested the project policies.

SETUP
1. Create a project at https://supabase.com/.
2. In Authentication > Providers, enable Phone and configure an SMS provider. Supabase may require a paid plan or external SMS provider for production OTP delivery.
3. Open SQL Editor and run supabase/schema.sql.
4. In Project Settings > API, copy the Project URL and anon/public key.
5. Open index.html and replace the empty SUPABASE_URL and SUPABASE_ANON_KEY values near the top of the main script with your project URL and anon key.
6. In Supabase Authentication settings, configure allowed redirect/site URLs for the domain where you host this site.
7. Host the folder on an HTTPS static host. For local testing, use a local web server rather than opening index.html as file://.
8. Sign up with a phone number in international format, verify the SMS code, then sign in.
9. In your profile table, set phone_discoverable=true only for accounts that explicitly want to be found by phone number.

SECURITY NOTES
- Never put a Supabase service_role key in the website. Only the anon/public key belongs in frontend code.
- Never store passwords yourself. Supabase Auth handles authentication.
- Phone lookup is opt-in. The search function returns only accounts with phone_discoverable=true.
- Review and test RLS policies before inviting a real class.
- Public registration means anyone can create an account, but every new account is safely created as Student. Teacher, Parent and Administrator access must be granted through a trusted school/admin verification process; never let visitors self-assign privileged roles.
- For minors, get appropriate school/parent approval, collect minimal data, and provide reporting/blocking and moderation before enabling open messaging.

CURRENT SCOPE
Stage 2 delivers authentication and messaging foundations. Video/voice calling, teacher classroom management, AI provider integrations, assignments and lessons are later stages.

STAGE 3 — IBM CONNECT (LIVE CALLS)
The website now includes a Live calls page with audio-only or video joining, participant tiles, microphone/camera controls, and screen sharing. Real calls require a LiveKit Cloud project and the secure Node.js token service in stage3/. Follow stage3/README.md carefully. The token endpoint verifies Supabase login, but class-membership authorization, rate limiting, moderation and safeguarding checks must be added before production use. Do not share room codes publicly or use real student data until the service is deployed and reviewed.

STAGE 4 — STUDY GROUPS
- Added subject/class-based study groups with invite codes.
- Group chat uses the existing messages table and conversation membership.
- Group owners can change group name, description, visibility, join approval, member invitations and member chat permissions.
- Demo mode stores sample groups locally in this browser only; it does not sync to classmates.
- For real shared groups, run supabase/study-groups.sql AFTER supabase/schema.sql and configure Supabase Auth as in the steps above.
- Group creation and joining use security-definer RPC functions; group settings are protected by Row Level Security.
- Realtime group chat requires the messages table to be enabled in Supabase Realtime.
- Group owner approval requests are stored and can be reviewed with review_study_group_join_request(request_id, approve). A dedicated in-app moderation inbox is a future improvement.
