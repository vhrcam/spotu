import { Hono } from 'hono'
import { coverPng } from './art'

const dev = new Hono()

dev.get('/art/:file{[0-9]+\\.png}', c => {
  const png = coverPng(parseInt(c.req.param('file')))
  return c.body(png, 200, { 'Content-Type': 'image/png', 'Cache-Control': 'public, max-age=31536000' })
})

export default dev
