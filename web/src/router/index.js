import { createRouter, createWebHistory } from 'vue-router'

const routes = [
  { path: '/', name: 'inicio', component: () => import('@/views/HomeView.vue'), meta: { title: 'Inicio' } },
  { path: '/sobre-contigo', name: 'sobre', component: () => import('@/views/AboutView.vue'), meta: { title: 'Sobre CONTIGO' } },
  { path: '/como-funciona', name: 'funciona', component: () => import('@/views/HowItWorksView.vue'), meta: { title: 'Cómo funciona' } },
  { path: '/nuestro-impacto', name: 'impacto', component: () => import('@/views/ImpactView.vue'), meta: { title: 'Nuestro impacto' } },
  { path: '/contacto', name: 'contacto', component: () => import('@/views/ContactView.vue'), meta: { title: 'Contacto' } },
  { path: '/:pathMatch(.*)*', name: '404', component: () => import('@/views/NotFoundView.vue'), meta: { title: 'Página no encontrada' } },
]

const router = createRouter({ history: createWebHistory(), routes, scrollBehavior(to, from, savedPosition) {
  if (savedPosition) return savedPosition
  if (to.hash) return { el: to.hash, behavior: 'smooth', top: 100 }
  return { top: 0 }
} })
router.afterEach((to) => {
  document.title = `${to.meta.title || 'CONTIGO'} | CONTIGO`
  // Focus restoration after route rendering, without stealing focus on in-page hash links.
  if (!to.hash) requestAnimationFrame(() => {
    const heading = document.querySelector('#page-heading')
    if (heading) heading.focus({ preventScroll: true })
  })
})
export default router
