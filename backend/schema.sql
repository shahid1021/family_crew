-- Reference PostgreSQL schema (managed automatically via Django migrations)

CREATE TABLE IF NOT EXISTS profiles (
    id UUID PRIMARY KEY,
    full_name VARCHAR(150) NOT NULL,
    date_of_birth DATE NOT NULL,
    role VARCHAR(60) NOT NULL DEFAULT 'Admin',
    family_code VARCHAR(16) NOT NULL DEFAULT '',
    crew_owner_id UUID REFERENCES profiles(id) ON DELETE SET NULL,
    avatar_url TEXT NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS family_members (
    id VARCHAR(64) PRIMARY KEY,
    owner_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    full_name VARCHAR(150) NOT NULL,
    relationship VARCHAR(80) NOT NULL,
    category VARCHAR(30) NOT NULL DEFAULT 'family',
    family_group VARCHAR(80) NOT NULL DEFAULT 'My Family',
    date_of_birth DATE NOT NULL,
    phone_number VARCHAR(40) NOT NULL DEFAULT '',
    instagram_handle VARCHAR(80) NOT NULL DEFAULT '',
    avatar_url TEXT NOT NULL DEFAULT '',
    generation INTEGER NOT NULL DEFAULT 0,
    spouse_id VARCHAR(64),
    parent_ids JSONB NOT NULL DEFAULT '[]'::jsonb,
    google_photos_album_url TEXT NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS events (
    id VARCHAR(64) PRIMARY KEY,
    owner_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    title VARCHAR(160) NOT NULL,
    subtitle VARCHAR(160) NOT NULL DEFAULT '',
    event_date DATE NOT NULL,
    event_type VARCHAR(30) NOT NULL DEFAULT 'other',
    member_id VARCHAR(64),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS photos (
    id UUID PRIMARY KEY,
    owner_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    member_id VARCHAR(64) NOT NULL,
    image VARCHAR(200) NOT NULL,
    caption VARCHAR(200) NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
