-- The OT context and detection tuning built-ins (AgentId.OT_CONTEXT,
-- AgentId.DETECTION_TUNING), seeded as 0131 seeded the site context agent.
INSERT INTO public.principals (principal_id, kind, label) VALUES
    ('agent:ot_context', 'agent', 'OT context agent'),
    ('agent:detection_tuning', 'agent', 'Detection tuning agent')
ON CONFLICT (principal_id) DO NOTHING;
