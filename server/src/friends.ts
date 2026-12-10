import { db, type User } from './db.js'

export async function userByInvite(code: unknown) {
  if (typeof code !== 'string') return null
  const r = await db.execute({ sql: 'select * from users where invite = ?', args: [code.trim().toUpperCase()] })
  return (r.rows[0] as unknown as User) ?? null
}

export async function connect(a: string, b: string) {
  const r = await db.execute({
    sql: 'insert or ignore into connections (user_id, friend_id, created_at) values (?, ?, ?), (?, ?, ?)',
    args: [a, b, Date.now(), b, a, Date.now()],
  })
  return r.rowsAffected > 0
}

export async function disconnect(a: string, b: string) {
  await db.execute({
    sql: 'delete from connections where (user_id = ? and friend_id = ?) or (user_id = ? and friend_id = ?)',
    args: [a, b, b, a],
  })
}

export async function deleteUser(id: string) {
  await db.batch([
    { sql: 'delete from sessions where user_id = ?', args: [id] },
    { sql: 'delete from connections where user_id = ? or friend_id = ?', args: [id, id] },
    { sql: 'delete from users where id = ?', args: [id] },
  ], 'write')
}
