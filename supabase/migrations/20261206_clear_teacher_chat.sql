-- Allows a teacher to clear all messages and shared test cards in a conversation
CREATE OR REPLACE FUNCTION public.clear_teacher_conversation(p_conversation_id UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_caller UUID := auth.uid();
  v_teacher_id UUID;
BEGIN
  IF v_caller IS NULL THEN
    RAISE EXCEPTION 'Authentication required.';
  END IF;

  SELECT teacher_id INTO v_teacher_id
  FROM public.chat_conversations
  WHERE id = p_conversation_id;

  IF v_teacher_id IS NULL THEN
    RAISE EXCEPTION 'Conversation not found.';
  END IF;

  IF v_teacher_id <> v_caller THEN
    RAISE EXCEPTION 'Only the teacher of this conversation can clear the chat.';
  END IF;

  DELETE FROM public.chat_messages
  WHERE conversation_id = p_conversation_id;

  UPDATE public.chat_conversations
  SET
    last_message_text = NULL,
    last_message_at = NULL,
    last_message_sender_id = NULL
  WHERE id = p_conversation_id;
END;
$$;

REVOKE ALL ON FUNCTION public.clear_teacher_conversation(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.clear_teacher_conversation(UUID) TO authenticated;
