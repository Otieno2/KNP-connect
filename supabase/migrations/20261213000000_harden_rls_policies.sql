-- Harden row-level security and column-level writes.
-- This migration preserves the current client features while preventing
-- users from changing protected identity, message, membership, and status fields.

-- ---------------------------------------------------------------------------
-- PROFILE EDITING
-- Users may edit their own public profile fields, but not their user_id,
-- primary key, verification flag, or timestamps.
-- ---------------------------------------------------------------------------
DROP POLICY IF EXISTS "Users can update own profile" ON public.profiles;
CREATE POLICY "Users can update own profile"
ON public.profiles
FOR UPDATE
TO authenticated
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

REVOKE UPDATE ON TABLE public.profiles FROM authenticated;
REVOKE UPDATE (
  id,
  user_id,
  username,
  full_name,
  avatar_url,
  cover_url,
  bio,
  department,
  course,
  year_of_study,
  phone,
  website,
  is_verified,
  created_at,
  updated_at
) ON TABLE public.profiles FROM authenticated;

GRANT UPDATE (
  username,
  full_name,
  avatar_url,
  cover_url,
  bio,
  department,
  course,
  year_of_study,
  phone,
  website
) ON TABLE public.profiles TO authenticated;

-- ---------------------------------------------------------------------------
-- CONVERSATIONS AND MEMBERSHIP
-- A conversation creator can read the conversation immediately after
-- inserting it, before adding the first membership row.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.is_conversation_creator(
  _user_id UUID,
  _conversation_id UUID
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.conversations
    WHERE id = _conversation_id
      AND created_by = _user_id
  );
$$;

CREATE OR REPLACE FUNCTION public.is_conversation_admin(
  _user_id UUID,
  _conversation_id UUID
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.conversation_members
    WHERE user_id = _user_id
      AND conversation_id = _conversation_id
      AND is_admin = TRUE
  );
$$;

REVOKE ALL ON FUNCTION public.is_conversation_creator(UUID, UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.is_conversation_admin(UUID, UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_conversation_creator(UUID, UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_conversation_admin(UUID, UUID) TO authenticated;

DROP POLICY IF EXISTS "Members can view conversations" ON public.conversations;
CREATE POLICY "Members creators and moderators can view conversations"
ON public.conversations
FOR SELECT
TO authenticated
USING (
  public.is_conversation_member(auth.uid(), id)
  OR public.is_conversation_creator(auth.uid(), id)
  OR public.is_admin_or_moderator(auth.uid())
);

DROP POLICY IF EXISTS "Members can add members" ON public.conversation_members;
CREATE POLICY "Creators and conversation admins can add members"
ON public.conversation_members
FOR INSERT
TO authenticated
WITH CHECK (
  (
    auth.uid() = user_id
    AND public.is_conversation_creator(auth.uid(), conversation_id)
    AND COALESCE(is_admin, FALSE) = TRUE
  )
  OR
  (
    public.is_conversation_admin(auth.uid(), conversation_id)
    AND COALESCE(is_admin, FALSE) = FALSE
  )
);

-- Conversation metadata is not currently edited by the client. Prevent
-- arbitrary members from changing ownership, group settings, or timestamps.
DROP POLICY IF EXISTS "Admins can update conversations" ON public.conversations;
REVOKE UPDATE ON TABLE public.conversations FROM authenticated;
REVOKE UPDATE (
  id,
  is_group,
  name,
  avatar_url,
  created_by,
  created_at,
  updated_at
) ON TABLE public.conversations FROM authenticated;

-- Keep conversation ordering current without granting clients UPDATE access.
CREATE OR REPLACE FUNCTION public.touch_conversation_after_message()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  UPDATE public.conversations
  SET updated_at = now()
  WHERE id = NEW.conversation_id;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS touch_conversation_after_message ON public.messages;
CREATE TRIGGER touch_conversation_after_message
AFTER INSERT ON public.messages
FOR EACH ROW
EXECUTE FUNCTION public.touch_conversation_after_message();

-- ---------------------------------------------------------------------------
-- MESSAGE READ STATUS
-- Conversation members may mark messages from other users as read.
-- They cannot edit message content, sender, conversation, or media URL.
-- ---------------------------------------------------------------------------
DROP POLICY IF EXISTS "Members can update message read status" ON public.messages;
CREATE POLICY "Recipients can mark messages as read"
ON public.messages
FOR UPDATE
TO authenticated
USING (
  public.is_conversation_member(auth.uid(), conversation_id)
  AND sender_id <> auth.uid()
  AND is_read = FALSE
)
WITH CHECK (
  public.is_conversation_member(auth.uid(), conversation_id)
  AND sender_id <> auth.uid()
  AND is_read = TRUE
);

REVOKE UPDATE ON TABLE public.messages FROM authenticated;
REVOKE UPDATE (
  id,
  conversation_id,
  sender_id,
  content,
  image_url,
  is_read,
  created_at
) ON TABLE public.messages FROM authenticated;
GRANT UPDATE (is_read) ON TABLE public.messages TO authenticated;

-- ---------------------------------------------------------------------------
-- NOTIFICATIONS
-- Recipients may change only the read flag on their own notifications.
-- ---------------------------------------------------------------------------
DROP POLICY IF EXISTS "Users can update own notifications" ON public.notifications;
CREATE POLICY "Recipients can mark notifications as read"
ON public.notifications
FOR UPDATE
TO authenticated
USING (auth.uid() = recipient_id AND is_read = FALSE)
WITH CHECK (auth.uid() = recipient_id AND is_read = TRUE);

REVOKE UPDATE ON TABLE public.notifications FROM authenticated;
REVOKE UPDATE (
  id,
  recipient_id,
  sender_id,
  type,
  entity_type,
  entity_id,
  content,
  is_read,
  created_at
) ON TABLE public.notifications FROM authenticated;
GRANT UPDATE (is_read) ON TABLE public.notifications TO authenticated;

-- ---------------------------------------------------------------------------
-- REPORT MODERATION
-- Moderators/admins can update only moderation fields through the client.
-- ---------------------------------------------------------------------------
REVOKE UPDATE ON TABLE public.reports FROM authenticated;
REVOKE UPDATE (
  id,
  reporter_id,
  reported_entity_type,
  reported_entity_id,
  reason,
  status,
  admin_notes,
  created_at,
  resolved_at
) ON TABLE public.reports FROM authenticated;
GRANT UPDATE (status, admin_notes, resolved_at) ON TABLE public.reports TO authenticated;

-- ---------------------------------------------------------------------------
-- POSTS AND COMMENTS
-- Authors may edit content/media, but cannot rewrite ownership, timestamps,
-- or the moderation-controlled pinned flag.
-- ---------------------------------------------------------------------------
DROP POLICY IF EXISTS "Users can update own posts" ON public.posts;
CREATE POLICY "Users can update own posts"
ON public.posts
FOR UPDATE
TO authenticated
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

REVOKE UPDATE ON TABLE public.posts FROM authenticated;
REVOKE UPDATE (
  id,
  user_id,
  content,
  image_url,
  video_url,
  post_type,
  is_pinned,
  created_at,
  updated_at
) ON TABLE public.posts FROM authenticated;
GRANT UPDATE (content, image_url, video_url, post_type) ON TABLE public.posts TO authenticated;

DROP POLICY IF EXISTS "Users can update own comments" ON public.comments;
CREATE POLICY "Users can update own comments"
ON public.comments
FOR UPDATE
TO authenticated
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

REVOKE UPDATE ON TABLE public.comments FROM authenticated;
REVOKE UPDATE (
  id,
  post_id,
  user_id,
  parent_id,
  content,
  created_at
) ON TABLE public.comments FROM authenticated;
GRANT UPDATE (content) ON TABLE public.comments TO authenticated;
