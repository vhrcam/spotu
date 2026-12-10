import { createMiddleware } from 'hono/factory'
import { db, getUser, type User } from './db.js'
import { baseUrl, newToken, sha256 } from './util.js'

export const cookieName = 'spotu_session'

export const cookieOptions = () => ({
  httpOnly: true,
  sameSite: 'Lax' as const,
  secure: baseUrl().startsWith('https'),
  path: '/',
  maxAge: 365 * 24 * 60 * 60,
})

export async function createSession(userId: string) {
  const token = newToken()
  await db.execute({
    sql: 'insert into sessions (token_hash, user_id, created_at) values (?, ?, ?)',
    args: [sha256(token), userId, Date.now()],
  })
  return token
}

export async function userForToken(token: string | undefined) {
  if (!token) return null
  const r = await db.execute({ sql: 'select user_id from sessions where token_hash = ?', args: [sha256(token)] })
  const id = r.rows[0]?.user_id
  return id ? getUser(String(id)) : null
}

export async function endSession(token: string) {
  await db.execute({ sql: 'delete from sessions where token_hash = ?', args: [sha256(token)] })
}

export const bearer = (auth: string | undefined) => auth?.match(/^Bearer (.+)$/)?.[1]

export type Auth = { Variables: { user: User; token: string } }

export const requireUser = createMiddleware<Auth>(async (c, next) => {
  const token = bearer(c.req.header('Authorization'))
  const user = await userForToken(token)
  if (!token || !user) return c.json({ error: 'Sign in again' }, 401)
  c.set('user', user)
  c.set('token', token)
  await next()
})
