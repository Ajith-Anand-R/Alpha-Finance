ALTER TABLE members ADD COLUMN profile TEXT NOT NULL DEFAULT '{}';
UPDATE members SET profile = COALESCE((
  SELECT json_object(
    'relationship', COALESCE(json_extract(a.data, '$.relationship'), 'Member'),
    'colorHex', COALESCE(json_extract(a.data, '$.color_hex'), '#0E7C66'),
    'monthlyAllowancePaise', COALESCE(json_extract(a.data, '$.monthly_allowance_paise'), 0),
    'isActive', json(CASE WHEN json_extract(a.data, '$.is_active') THEN 'true' ELSE 'false' END)
  ) FROM legacy_archive a
  WHERE a.table_name='workspace_members' AND a.id=members.member_id
), '{}');
