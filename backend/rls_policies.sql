-- LearnLynk Tech Test - Task 2: RLS Policies on leads

alter table public.leads enable row level security;

-- Example helper: assume JWT has tenant_id, user_id, role.
-- You can use: current_setting('request.jwt.claims', true)::jsonb

-- TODO: write a policy so:
-- - counselors see leads where they are owner_id OR in one of their teams
-- - admins can see all leads of their tenant


-- SELECT policy: counselors see leads they own or leads assigned to their teams
-- admins see all leads of their tenant
create policy "leads_select_policy"
on public.leads
for select
using (
  -- Admin can see all leads of their tenant
  (
    (current_setting('request.jwt.claims', true)::jsonb->>'role') = 'admin' 
    AND tenant_id = (current_setting('request.jwt.claims', true)::jsonb->>'tenant_id')::uuid
  )
  OR
  -- Counselor can see leads they own
  (
    (current_setting('request.jwt.claims', true)::jsonb->>'role') = 'counselor'
    AND owner_id = (current_setting('request.jwt.claims', true)::jsonb->>'user_id')::uuid
    AND tenant_id = (current_setting('request.jwt.claims', true)::jsonb->>'tenant_id')::uuid
  )
  OR
  -- Counselor can see leads assigned to teams they belong to
  -- (leads where the owner is in the same team as the counselor)
  (
    (current_setting('request.jwt.claims', true)::jsonb->>'role') = 'counselor'
    AND tenant_id = (current_setting('request.jwt.claims', true)::jsonb->>'tenant_id')::uuid
    AND EXISTS (
      SELECT 1
      FROM public.user_teams ut_counselor
      JOIN public.user_teams ut_owner ON ut_counselor.team_id = ut_owner.team_id
      WHERE ut_counselor.user_id = (current_setting('request.jwt.claims', true)::jsonb->>'user_id')::uuid
      AND ut_owner.user_id = leads.owner_id
    )
  )
);

-- INSERT policy: counselors and admins can insert leads for their tenant
create policy "leads_insert_policy"
on public.leads
for insert
with check (
  (
    (current_setting('request.jwt.claims', true)::jsonb->>'role') IN ('admin', 'counselor')
    AND tenant_id = (current_setting('request.jwt.claims', true)::jsonb->>'tenant_id')::uuid
  )
);
