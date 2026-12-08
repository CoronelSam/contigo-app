import { onMounted, onUnmounted } from 'vue'
export function useReveal() {
  let observer
  onMounted(() => {
    const nodes = [...document.querySelectorAll('[data-reveal]')]
    if (!('IntersectionObserver' in window) || window.matchMedia('(prefers-reduced-motion: reduce)').matches) return
    observer = new IntersectionObserver((entries) => {
      for (const entry of entries) if (entry.isIntersecting) { entry.target.classList.add('is-visible'); observer.unobserve(entry.target) }
    }, { threshold: 0.09 })
    nodes.forEach((node) => { node.classList.add('reveal-ready'); observer.observe(node) })
  })
  onUnmounted(() => observer?.disconnect())
}
