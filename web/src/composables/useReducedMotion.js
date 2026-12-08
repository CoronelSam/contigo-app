import { ref, onMounted, onUnmounted } from 'vue'

export function useReducedMotion() {
  const reducedMotion = ref(false)
  let query
  const update = () => { reducedMotion.value = Boolean(query?.matches) }
  onMounted(() => {
    query = window.matchMedia('(prefers-reduced-motion: reduce)')
    update()
    query.addEventListener?.('change', update)
  })
  onUnmounted(() => query?.removeEventListener?.('change', update))
  return { reducedMotion }
}
