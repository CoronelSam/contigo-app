<script setup>
import { ArrowRight, HeartHandshake } from 'lucide-vue-next'
import HomeHero from '@/components/sections/HomeHero.vue'
import BenefitCard from '@/components/sections/BenefitCard.vue'
import ProcessTimeline from '@/components/sections/ProcessTimeline.vue'
import HumanStorySection from '@/components/sections/HumanStorySection.vue'
import CTASection from '@/components/sections/CTASection.vue'
import BaseSectionHeading from '@/components/base/BaseSectionHeading.vue'
import BaseButton from '@/components/base/BaseButton.vue'
import { benefits } from '@/data/content.js'
import { useReveal } from '@/composables/useReveal.js'
useReveal()
</script>
<template>
  <HomeHero />
  <section class="section-pad" id="que-es"><div class="container max-w-[1240px] grid items-center gap-12 lg:grid-cols-2"><div data-reveal><p class="eyebrow mb-4">Conoce CONTIGO</p><h2 class="display-lg text-wine">Una forma más sencilla de avanzar.</h2><p class="body-lead mt-6">CONTIGO nace para facilitar la organización de información y documentos relacionados con las solicitudes de atención médica infantil. A través de una aplicación móvil, las familias pueden registrar información y consultar avances mientras voluntarios y coordinadores apoyan la revisión.</p><BaseButton to="/sobre-contigo" variant="secondary" class="mt-7">Nuestra historia <ArrowRight :size="18"/></BaseButton></div><div data-reveal class="relative mx-auto grid h-[300px] w-full max-w-[530px] place-items-center rounded-[2.5rem] bg-gradient-to-br from-cream to-rose/20 sm:h-[380px]"><div class="absolute -left-4 top-8 h-24 w-24 rounded-full border-[18px] border-gold/20"></div><div class="w-[230px] rotate-[-6deg] rounded-[2rem] border-[8px] border-ink bg-white p-4 shadow-lift"><div class="mx-auto mb-5 h-1.5 w-12 rounded-full bg-muted/20"></div><h3 class="font-display text-xl font-bold text-wine">Mi solicitud</h3><p class="text-xs text-muted mb-5">Un proceso más claro</p><div class="space-y-3"><p v-for="line in ['Información familiar', 'Documentos', 'Seguimiento']" :key="line" class="rounded-lg bg-cream p-3 text-xs font-medium text-wine flex items-center gap-2"><HeartHandshake :size="16"/>{{ line }}</p></div></div><span class="absolute bottom-5 right-5 text-xs text-muted">Ilustración conceptual</span></div></div></section>
  <section class="section-pad bg-peach" id="beneficios"><div class="container max-w-[1240px]"><BaseSectionHeading eyebrow="¿Cómo te ayuda?" title="Un apoyo claro en cada etapa" subtitle="Organización, seguimiento y acompañamiento reunidos en una experiencia más sencilla." center/><div data-reveal class="grid gap-5 sm:grid-cols-2 lg:grid-cols-4"><BenefitCard v-for="item in benefits" :key="item.title" v-bind="item" /></div></div></section>
  <section class="section-pad"><div class="container max-w-[1240px]"><BaseSectionHeading eyebrow="El recorrido" title="Un proceso más claro, paso a paso" subtitle="Cuatro momentos para comprender la preparación y el seguimiento de una solicitud." center/><div data-reveal><ProcessTimeline/></div><div class="mt-10 text-center"><BaseButton to="/como-funciona" variant="secondary">Descubre cómo funciona <ArrowRight :size="18"/></BaseButton></div></div></section>
  <HumanStorySection />
  <CTASection />
</template>
