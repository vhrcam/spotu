import { html } from 'hono/html'

const style = `
  body { margin: 0; min-height: 100vh; display: flex; align-items: center; justify-content: center;
    background: #121212; color: #f2f2f2; font: 17px/1.45 -apple-system, BlinkMacSystemFont, system-ui, sans-serif; }
  main { width: 100%; max-width: 420px; padding: 32px 24px; box-sizing: border-box; }
  h1 { font-size: 24px; line-height: 1.25; margin: 0 0 12px; }
  p { color: #b3b3b3; margin: 0 0 16px; }
  a { color: #f2f2f2; }
  form { margin: 0; }
  .button { display: block; width: 100%; box-sizing: border-box; margin: 12px 0; padding: 14px; border: 0; border-radius: 999px;
    background: #1ed760; color: #000; font: 600 17px system-ui, sans-serif; text-align: center; text-decoration: none; cursor: pointer; }
  .quiet { background: #2a2a2a; color: #f2f2f2; }
  .danger { background: #2a2a2a; color: #ff7b72; }
  .small { font-size: 15px; text-align: center; }
  ul { list-style: none; padding: 0; margin: 0 0 24px; }
  li { display: flex; align-items: center; gap: 12px; padding: 10px 0; border-bottom: 1px solid #2a2a2a; }
  li img, li span.dot { width: 40px; height: 40px; border-radius: 50%; background: #2a2a2a; object-fit: cover; }
`

export const page = (title: string, body: unknown) => html`<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${title} · spotu</title>
<style>${style}</style>
</head>
<body><main>${body}</main></body>
</html>`
