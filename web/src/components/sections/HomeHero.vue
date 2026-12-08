<script setup>
import { ArrowUpRight, ArrowRight, Heart } from 'lucide-vue-next'
import BaseButton from '@/components/base/BaseButton.vue'
import familyPhoto from '@/assets/images/familia-conceptual.png'
</script>
<template>
  <section class="relative overflow-hidden bg-gradient-to-br from-peach via-cream/75 to-white" aria-labelledby="page-heading">
    <div class="container max-w-[1240px] grid items-center gap-9 py-12 md:py-20 lg:grid-cols-[.95fr_1.05fr] lg:gap-14">
      <div class="relative z-10 order-2 lg:order-1"><p class="eyebrow flex items-center gap-3 mb-5"><span class="h-px w-10 bg-gold"></span>Tecnología con propósito humano</p><h1 id="page-heading" tabindex="-1" class="display-xl max-w-[650px] text-wine">Cada paso importa. En CONTIGO, ninguno se da solo.</h1><p class="body-lead max-w-xl mt-6">Una plataforma que ayuda a las familias a organizar la información y documentación necesaria para sus solicitudes de atención médica infantil.</p>
        <div class="flex flex-col sm:flex-row gap-3 mt-8"><BaseButton to="/sobre-contigo">Conoce CONTIGO <ArrowUpRight :size="19" /></BaseButton><BaseButton to="/como-funciona" variant="secondary">Cómo funciona <ArrowRight :size="18"/></BaseButton></div>
        <p class="text-xs text-muted mt-6">Una iniciativa de apoyo documental, no un servicio de atención clínica.</p>
      </div>
      <div class="relative order-1 lg:order-2"><div class="absolute -right-6 -top-5 h-40 w-40 rounded-full bg-rose/20 blur-2xl"></div><img :src="familyPhoto" alt="Imagen conceptual de una madre y su hijo consultando información en un teléfono" class="relative z-10 aspect-[5/4] w-full rounded-[2rem] object-cover object-center shadow-lift lg:aspect-[5/5]" fetchpriority="high"/><div class="absolute -bottom-5 -left-4 z-20 hidden sm:flex gap-2 rounded-2xl border border-border bg-white px-5 py-4 shadow-soft"><span class="grid h-10 w-10 place-items-center rounded-full bg-cream text-wine"><Heart :size="20"/></span><div><span class="block text-sm font-bold text-wine">Acompañamiento</span><span class="text-xs text-muted">Con claridad y cercanía</span></div></div></div>
    </div>
  </section>
</template>
