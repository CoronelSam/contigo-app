<script setup>
import { Building2, HandHeart } from 'lucide-vue-next'
import PageHero from '@/components/sections/PageHero.vue'
import ContactForm from '@/components/contact/ContactForm.vue'
import ContactInfoCard from '@/components/contact/ContactInfoCard.vue'
import BaseSectionHeading from '@/components/base/BaseSectionHeading.vue'
</script>
<template>
  <PageHero eyebrow="Conversemos" title="Estamos para escucharte" description="¿Tienes preguntas, quieres conocer más sobre CONTIGO o explorar una colaboración? Aquí encontrarás los canales disponibles para consultas sobre el proyecto."/>
  <section class="section-pad"><div class="container max-w-[1240px] grid items-start gap-10 lg:grid-cols-[1.2fr_.8fr]"><ContactForm/><aside class="space-y-5"><h2 class="font-display text-2xl font-bold text-wine">Información de contacto</h2><p class="text-muted leading-relaxed">Queremos que cada conversación sea clara y respetuosa. Los datos de contacto solo aparecen cuando están verificados y autorizados.</p><ContactInfoCard/><p class="text-sm text-muted rounded-xl bg-cream p-5">Esta página no recibe solicitudes de atención, expedientes ni datos médicos. Para dudas sobre una solicitud, utiliza exclusivamente los canales oficiales que correspondan.</p></aside></div></section>
  <section class="section-pad bg-peach"><div class="container max-w-[1240px]"><BaseSectionHeading eyebrow="Colaboración" title="Diferentes formas de acercarte" center/><div class="grid gap-6 md:grid-cols-2"><article class="card-surface p-8"><HandHeart :size="34" class="text-wine mb-5"/><h3 class="font-display text-xl font-semibold text-wine">Para aliados y organizaciones</h3><p class="mt-3 leading-relaxed text-muted">Conoce cómo esta iniciativa busca facilitar la organización y el acompañamiento de las familias.</p><p class="mt-5 text-sm font-semibold text-wine">Tipo de consulta: Colaboración</p></article><article class="card-surface p-8"><Building2 :size="34" class="text-wine mb-5"/><h3 class="font-display text-xl font-semibold text-wine">Para instituciones</h3><p class="mt-3 leading-relaxed text-muted">Conversemos sobre los objetivos del proyecto y las oportunidades de trabajo conjunto.</p><p class="mt-5 text-sm font-semibold text-wine">Tipo de consulta: Instituciones</p></article></div></div></section>
</template>
