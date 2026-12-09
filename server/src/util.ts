import { createHash, randomBytes, randomInt } from 'node:crypto'

export const baseUrl = () => (process.env.BASE_URL || 'http://127.0.0.1:8787').replace(/\/$/, '')

export const newId = () => 'u_' + randomBytes(9).toString('base64url')

export const newToken = () => randomBytes(32).toString('base64url')

export const sha256 = (s: string) => createHash('sha256').update(s).digest('hex')

const letters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'

export const newInvite = () => Array.from({ length: 6 }, () => letters[randomInt(letters.length)]).join('')
