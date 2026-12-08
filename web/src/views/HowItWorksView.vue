<script setup>
import { ArrowRight, Users, HandHeart, ClipboardCheck } from 'lucide-vue-next'
import PageHero from '@/components/sections/PageHero.vue'
import BaseSectionHeading from '@/components/base/BaseSectionHeading.vue'
import ProcessTimeline from '@/components/sections/ProcessTimeline.vue'
import AppPreviewShowcase from '@/components/sections/AppPreviewShowcase.vue'
import FAQAccordion from '@/components/faq/FAQAccordion.vue'
import CTASection from '@/components/sections/CTASection.vue'
import { useReveal } from '@/composables/useReveal.js'
useReveal()
</script>
<template>
  <PageHero eyebrow="Un recorrido más sencillo" title="Cómo funciona CONTIGO" description="Conoce el camino documental que acompaña a una familia: desde organizar la información hasta consultar los avances de una solicitud." image/>
  <section class="section-pad"><div class="container max-w-[1240px]"><BaseSectionHeading eyebrow="Tu recorrido" title="Cuatro etapas para orientarte mejor" subtitle="La aplicación y el equipo autorizado ayudan a mantener el proceso más organizado." center/><div data-reveal><ProcessTimeline detailed/></div><p class="mt-8 text-sm text-center text-muted">Los requisitos y las decisiones dependen del proceso institucional correspondiente.</p></div></section>
  <section class="section-pad bg-peach"><div class="container max-w-[1240px]"><BaseSectionHeading eyebrow="Una experiencia más clara" title="Conoce la experiencia móvil" subtitle="Estas vistas son ilustrativas y muestran cómo podría organizarse la información. No contienen datos reales de pacientes." center/><div data-reveal><AppPreviewShowcase/></div></div></section>
  <section class="section-pad"><div class="container max-w-[1240px]"><BaseSectionHeading eyebrow="Trabajo en equipo" title="Personas que acompañan el recorrido" center/><div class="grid gap-5 md:grid-cols-3"><div v-for="item in [{icon:Users,title:'Familia',text:'Organiza su información y consulta avances desde la aplicación.'},{icon:HandHeart,title:'Voluntariado',text:'Apoya la captura, revisión y orientación de documentación.'},{icon:ClipboardCheck,title:'Coordinación',text:'Da seguimiento a expedientes y a las etapas del proceso.'}]" :key="item.title" class="rounded-card bg-cream/70 p-8"><component :is="item.icon" :size="30" class="text-wine mb-4"/><h3 class="text-xl font-display font-semibold text-wine">{{ item.title }}</h3><p class="mt-3 text-muted leading-relaxed">{{ item.text }}</p></div></div></div></section>
  <section class="section-pad bg-peach"><div class="container max-w-[900px]"><BaseSectionHeading eyebrow="Resolvemos tus dudas" title="Preguntas frecuentes" subtitle="Respuestas claras sobre lo que CONTIGO hace y lo que no hace." center/><FAQAccordion/></div></section>
  <CTASection title="¿Te quedó alguna pregunta?" description="Nuestro sitio es informativo. Si quieres conocer mejor la iniciativa o explorar posibilidades de colaboración, visita la sección de contacto."/>
</template>
