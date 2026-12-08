import test from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync, existsSync } from 'node:fs'
import { fileURLToPath } from 'node:url'
import path from 'node:path'
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..')
const load = (p) => readFileSync(path.join(root, p), 'utf8')
test('five independent Vue institutional views', () => {
  for (const view of ['HomeView','AboutView','HowItWorksView','ImpactView','ContactView']) {
    const file = `src/views/${view}.vue`
    assert.ok(existsSync(path.join(root, file)), file)
    assert.match(load(file), /<template>/)
  }
})
test('router has five paths plus fallback', () => {
  const source = load('src/router/index.js')
  for (const route of ["path: '/'", "path: '/sobre-contigo'", "path: '/como-funciona'", "path: '/nuestro-impacto'", "path: '/contacto'"]) assert.ok(source.includes(route), route)
  assert.ok(source.includes('NotFoundView.vue'))
})
test('contact form does not collect clinical data or post to arbitrary API', () => {
  const source = load('src/composables/useContactForm.js')
  assert.ok(source.includes('mailto:'))
  assert.ok(source.includes('emailConfigured'))
  assert.ok(!source.includes('fetch('))
  assert.ok(!source.includes('localStorage'))
})
test('Vite, Tailwind, PostCSS configured', () => {
  for (const file of ['vite.config.js','tailwind.config.js','postcss.config.js','index.html','src/main.js']) assert.ok(existsSync(path.join(root, file)), file)
})
