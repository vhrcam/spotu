import type { Client } from '@libsql/client'

const url = process.env.DATABASE_URL || 'file:dev.db'

// The native client can't be traced into a Vercel function, so remote databases use the web client.
const { createClient } = url.startsWith('file:') ? await import('@libsql/client') : await import('@libsql/client/web')

export const db: Client = createClient({ url, authToken: process.env.DATABASE_TOKEN || undefined })

export type User = {
  id: string
  spotify_id: string | null
  name: string
  image: string | null
  sharing: number
  invite: string
  access_token: string | null
  refresh_token: string | null
  expires_at: number | null
  needs_reconnect: number
  last_track: string | null
  last_seen_at: number | null
  demo: string | null
  created_at: number
}

const schema = [
  `create table if not exists users (
    id text primary key,
    spotify_id text unique,
    name text not null,
    image text,
    sharing integer not null default 1,
    invite text not null unique,
    access_token text,
    refresh_token text,
    expires_at integer,
    needs_reconnect integer not null default 0,
    last_track text,
    last_seen_at integer,
    demo text,
    created_at integer not null
  )`,
  `create table if not exists sessions (
    token_hash text primary key,
    user_id text not null,
    created_at integer not null
  )`,
  `create table if not exists connections (
    user_id text not null,
    friend_id text not null,
    created_at integer not null,
    primary key (user_id, friend_id)
  )`,
  `create table if not exists auth_states (
    state text primary key,
    client text not null,
    invite text,
    created_at integer not null
  )`,
]

let migrated: Promise<unknown> | undefined

export function migrate() {
  migrated ??= db.batch(schema, 'write').catch(e => {
    migrated = undefined
    throw e
  })
  return migrated
}

export async function getUser(id: string) {
  const r = await db.execute({ sql: 'select * from users where id = ?', args: [id] })
  return (r.rows[0] as unknown as User) ?? null
}
