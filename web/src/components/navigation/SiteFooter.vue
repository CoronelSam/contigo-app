<script setup>
import { Instagram, Facebook, Linkedin, Heart, ArrowUpRight } from 'lucide-vue-next'
import BrandMark from '@/components/base/BrandMark.vue'
import { navigation } from '@/data/navigation.js'
const socials = [
  { label: 'Instagram', link: import.meta.env.VITE_SOCIAL_INSTAGRAM, icon: Instagram },
  { label: 'Facebook', link: import.meta.env.VITE_SOCIAL_FACEBOOK, icon: Facebook },
  { label: 'LinkedIn', link: import.meta.env.VITE_SOCIAL_LINKEDIN, icon: Linkedin },
].filter(s => /^https:\/\//.test(s.link || ''))
</script>
<template>
  <footer class="bg-cream/75 pt-16 md:pt-20" aria-label="Pie de página">
    <div class="container max-w-[1240px] grid gap-10 pb-12 md:grid-cols-[1.4fr_1fr_1fr]">
      <div class="space-y-5"><BrandMark /><p class="max-w-sm leading-relaxed text-muted">Tecnología y acompañamiento humano para facilitar la preparación y el seguimiento documental de solicitudes de atención médica infantil.</p><p class="text-xs text-muted">CONTIGO no brinda ni garantiza atención médica.</p></div>
      <div><h2 class="font-display font-semibold text-lg text-wine mb-5">Explora CONTIGO</h2><nav aria-label="Enlaces de pie de página" class="grid gap-3"><RouterLink v-for="item in navigation" :key="item.to" :to="item.to" class="text-sm text-ink/90 hover:text-wine hover:underline">{{ item.text }}</RouterLink></nav></div>
      <div><h2 class="font-display font-semibold text-lg text-wine mb-5">Mantengamos el contacto</h2><p class="text-sm leading-relaxed text-muted mb-5">¿Tienes preguntas sobre el proyecto o te interesa colaborar?</p><RouterLink to="/contacto" class="inline-flex gap-2 items-center font-semibold text-wine underline underline-offset-4">Ir a contacto <ArrowUpRight :size="18"/></RouterLink><div v-if="socials.length" class="flex gap-3 mt-6"><a v-for="social in socials" :key="social.label" :href="social.link" target="_blank" rel="noopener noreferrer" :aria-label="social.label" class="grid h-11 w-11 place-items-center rounded-full border border-wine/20 hover:bg-white"><component :is="social.icon" :size="19" /></a></div></div>
    </div>
    <div class="border-t border-wine/10"><div class="container max-w-[1240px] flex flex-col gap-2 py-6 text-center sm:flex-row sm:justify-between sm:text-left text-xs text-muted"><span>© {{ new Date().getFullYear() }} CONTIGO. Proyecto de tecnología con propósito social.</span><span class="inline-flex justify-center items-center gap-1"><Heart :size="13" /> Información institucional · Sin expedientes médicos públicos</span></div></div>
  </footer>
</template>
