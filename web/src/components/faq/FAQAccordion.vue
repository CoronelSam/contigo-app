<script setup>
import { ref } from 'vue'
import { ChevronDown } from 'lucide-vue-next'
import { faq } from '@/data/content.js'
const expanded = ref(-1)
</script>
<template><div class="divide-y divide-border rounded-card border border-border bg-white overflow-hidden shadow-soft"><div v-for="(item,i) in faq" :key="item.q" class="px-5 sm:px-7"><h3><button type="button" class="flex w-full min-h-[70px] items-center justify-between gap-5 py-5 text-left font-semibold text-ink hover:text-wine" :aria-expanded="expanded === i" :aria-controls="`faq-panel-${i}`" @click="expanded = expanded === i ? -1 : i"><span>{{ item.q }}</span><ChevronDown :size="21" class="shrink-0 text-wine transition-transform" :class="expanded === i && 'rotate-180'"/></button></h3><div v-show="expanded === i" :id="`faq-panel-${i}`" class="pb-6 pr-8 text-sm leading-relaxed text-muted">{{ item.a }}</div></div></div></template>
