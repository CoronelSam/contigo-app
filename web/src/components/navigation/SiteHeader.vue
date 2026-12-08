<script setup>
import { ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import { Menu, X, ArrowUpRight } from 'lucide-vue-next'
import BrandMark from '@/components/base/BrandMark.vue'
import BaseButton from '@/components/base/BaseButton.vue'
import MobileNavigation from './MobileNavigation.vue'
import { navigation } from '@/data/navigation.js'
const open = ref(false)
const route = useRoute()
watch(() => route.fullPath, () => { open.value = false })
</script>
<template>
  <header class="sticky top-0 z-50 border-b border-border/60 bg-white/95 shadow-[0_3px_20px_rgba(118,45,67,.04)] backdrop-blur-xl">
    <div class="container max-w-[1300px] flex min-h-[72px] items-center justify-between gap-4">
      <BrandMark />
      <nav class="hidden lg:flex items-center gap-1 xl:gap-3" aria-label="Navegación principal">
        <RouterLink v-for="item in navigation" :key="item.to" :to="item.to" class="rounded-lg px-3 py-2 text-sm font-medium text-ink/85 hover:text-wine hover:bg-cream/50 transition" active-class="!text-wine !font-bold" :exact-active-class="item.to === '/' ? '!text-wine !font-bold' : ''">{{ item.text }}</RouterLink>
      </nav>
      <div class="flex items-center gap-3">
        <BaseButton to="/contacto" class="hidden sm:inline-flex" variant="primary"><ArrowUpRight :size="17" /> Contáctanos</BaseButton>
        <button type="button" class="lg:hidden inline-flex h-11 w-11 items-center justify-center rounded-xl border border-border text-wine hover:bg-cream" :aria-expanded="open" aria-controls="mobile-navigation" :aria-label="open ? 'Cerrar menú' : 'Abrir menú'" @click="open = !open"><X v-if="open" :size="23"/><Menu v-else :size="23"/></button>
      </div>
    </div>
    <MobileNavigation v-model:open="open" />
  </header>
</template>
