<script setup>
import { watch, onUnmounted } from 'vue'
import { useRoute } from 'vue-router'
import { navigation } from '@/data/navigation.js'
import { ArrowUpRight } from 'lucide-vue-next'
const props = defineProps({ open: Boolean })
const emit = defineEmits(['update:open'])
const route = useRoute()
watch(() => route.fullPath, () => emit('update:open', false))
function closeEsc(event) { if (event.key === 'Escape') emit('update:open', false) }
if (typeof window !== 'undefined') window.addEventListener('keydown', closeEsc)
onUnmounted(() => { if (typeof window !== 'undefined') window.removeEventListener('keydown', closeEsc) })
</script>
<template>
  <nav v-if="open" id="mobile-navigation" class="lg:hidden border-t border-border bg-white px-5 pb-5 pt-3 shadow-soft" aria-label="Navegación móvil">
    <div class="mx-auto max-w-2xl space-y-1">
      <RouterLink v-for="item in navigation" :key="item.to" :to="item.to" class="block rounded-xl px-4 py-3 font-medium hover:bg-cream" active-class="bg-cream text-wine font-bold" @click="emit('update:open', false)">{{ item.text }}</RouterLink>
      <RouterLink to="/contacto" class="mt-3 flex items-center justify-center gap-2 rounded-xl bg-wine px-4 py-3 font-semibold text-white" @click="emit('update:open', false)">Contáctanos <ArrowUpRight :size="18"/></RouterLink>
    </div>
  </nav>
</template>
