import { Hono } from 'hono'
import { coverPng } from './art.js'
import { seed } from './demo.js'

const dev = new Hono()

dev.get('/art/:file{[0-9]+\\.png}', c => {
  const png = coverPng(parseInt(c.req.param('file')))
  return c.body(png, 200, { 'Content-Type': 'image/png', 'Cache-Control': 'public, max-age=31536000' })
})

dev.post('/seed', async c => c.json({ token: await seed() }))

export default dev
