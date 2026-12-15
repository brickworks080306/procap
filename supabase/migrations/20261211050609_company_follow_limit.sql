-- The daily limit on company follows counted rows that unfollowing deletes, so following and unfollowing could repeat
-- without end (pushing the company's follower count up and down). It moves onto the shared action log
-- (20261211045747_action_limits.sql), which undoing cannot shrink.

drop trigger company_follows_rate_limit on public.company_follows;
create trigger company_follows_rate_limit before insert on public.company_follows
  for each row execute function private.enforce_action_limit('user_id', 'company_follow', '200', '1 day');
