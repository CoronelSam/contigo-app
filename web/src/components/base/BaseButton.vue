<script setup>
import { computed } from 'vue'
const props = defineProps({ to: String, href: String, variant: { type: String, default: 'primary' }, block: Boolean, disabled: Boolean, type: { type: String, default: 'button' } })
const tag = computed(() => props.to ? 'RouterLink' : props.href ? 'a' : 'button')
const css = computed(() => [
  'inline-flex min-h-[48px] items-center justify-center gap-2 rounded-2xl px-6 py-3 font-semibold text-sm sm:text-base transition duration-200 focus-visible:outline focus-visible:outline-rose focus-visible:outline-offset-4',
  props.variant === 'primary' ? 'bg-wine text-white hover:bg-wine-dark hover:-translate-y-0.5 hover:shadow-lift' :
  props.variant === 'secondary' ? 'border border-wine text-wine bg-white/70 hover:bg-cream hover:-translate-y-0.5' :
  props.variant === 'light' ? 'bg-white text-wine hover:bg-cream hover:-translate-y-0.5' :
  'text-wine hover:bg-cream',
  props.block && 'w-full', props.disabled && 'opacity-50 cursor-not-allowed hover:translate-y-0 hover:shadow-none',
])
</script>
<template>
  <component :is="tag" :to="to" :href="href" :type="tag === 'button' ? type : undefined" :disabled="tag === 'button' ? disabled : undefined" :aria-disabled="disabled ? 'true' : undefined" :tabindex="disabled ? -1 : undefined" :class="css">
    <slot />
  </component>
</template>
