<script setup lang="ts">
import { ref, computed, onMounted, onBeforeUnmount } from 'vue'

type Action = 'lock' | 'unlock' | 'trunk' | 'engine' | 'lights' | 'horn' | 'find'
type Led = '' | 'red' | 'green' | 'amber'

interface VehicleState {
  plate: string
  model: string
  locked: boolean
  engine: boolean
  lights: boolean
  trunk: boolean
  inRange: boolean
  distance: number
}

type LabelKey = 'remote' | 'lock' | 'unlock' | 'trunk' | 'engine' | 'horn' | 'lights' | 'find'
type Labels = Record<LabelKey, string>

type NuiMessage =
  | { action: 'open'; data: VehicleState; labels?: Partial<Labels> }
  | { action: 'update'; data: VehicleState }
  | { action: 'close' }

const resource = window.GetParentResourceName?.() ?? 'npk-carkeys'
const visible = ref(false)
const state = ref<VehicleState>({ plate: '', model: '', locked: true, engine: false, lights: false, trunk: false, inRange: true, distance: 0 })
const labels = ref<Labels>({ remote: 'Pilot', lock: 'Zamknij', unlock: 'Otwórz', trunk: 'Bagażnik', engine: 'Zdalny start silnika', horn: 'Klakson', lights: 'Światła', find: 'Znajdź pojazd' })
const pressed = ref<Action | ''>('')
const led = ref<Led>('')
let pressTimer: ReturnType<typeof setTimeout> | undefined
let ledTimer: ReturnType<typeof setTimeout> | undefined

const inRange = computed(() => state.value.inRange !== false)

const disabled = (action: Action) => {
  if (action === 'find') return false
  if (!inRange.value) return true
  return action === 'trunk' && state.value.locked
}

const post = <T,>(name: string, data: object = {}): Promise<T | false> =>
  fetch(`https://${resource}/${name}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json; charset=UTF-8' },
    body: JSON.stringify(data),
  })
    .then((res) => res.json() as Promise<T>)
    .catch(() => false as const)

async function run(action: Action) {
  if (disabled(action)) return
  clearTimeout(pressTimer)
  clearTimeout(ledTimer)
  pressed.value = action
  led.value = action === 'lock' ? 'red' : action === 'unlock' ? 'green' : 'amber'
  pressTimer = setTimeout(() => (pressed.value = ''), 140)
  ledTimer = setTimeout(() => (led.value = ''), 500)
  const result = await post<VehicleState>('action', { action })
  if (result) state.value = result
}

const close = () => post<boolean>('close')

function onMessage({ data }: MessageEvent<NuiMessage>) {
  if (data.action === 'open') {
    state.value = data.data
    if (data.labels) labels.value = { ...labels.value, ...data.labels }
    visible.value = true
    clearTimeout(ledTimer)
    ledTimer = setTimeout(() => {
      led.value = 'green'
      ledTimer = setTimeout(() => (led.value = ''), 180)
    }, 450)
  } else if (data.action === 'update') {
    state.value = data.data
  } else if (data.action === 'close') {
    visible.value = false
  }
}

function onKey(e: KeyboardEvent) {
  if (visible.value && (e.key === 'Escape' || e.key === 'Backspace')) close()
}

onMounted(() => {
  window.addEventListener('message', onMessage)
  window.addEventListener('keydown', onKey)
})

onBeforeUnmount(() => {
  window.removeEventListener('message', onMessage)
  window.removeEventListener('keydown', onKey)
})
</script>

<template>
  <div class="wrapper">
    <Transition name="key">
      <div v-if="visible" class="remote" :class="{ far: !inRange, locked: state.locked, open: !state.locked }">

        <svg class="fob" viewBox="0 0 240 470" role="group" :aria-label="labels.remote">
          <defs>
            <filter id="grain" x="0" y="0" width="100%" height="100%">
              <feTurbulence type="fractalNoise" baseFrequency="1.2" numOctaves="2" seed="4" result="noise" />
              <feColorMatrix in="noise" type="matrix" values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  0 0 0 0.035 0" result="speck" />
              <feComposite in="speck" in2="SourceAlpha" operator="in" result="speckIn" />
              <feMerge>
                <feMergeNode in="SourceGraphic" />
                <feMergeNode in="speckIn" />
              </feMerge>
            </filter>
            <filter id="drop" x="-30%" y="-20%" width="160%" height="150%">
              <feGaussianBlur in="SourceAlpha" stdDeviation="10" />
              <feOffset dx="0" dy="12" result="off" />
              <feComponentTransfer><feFuncA type="linear" slope="0.5" /></feComponentTransfer>
              <feMerge>
                <feMergeNode />
                <feMergeNode in="SourceGraphic" />
              </feMerge>
            </filter>
            <linearGradient id="rim" x1="0" y1="0" x2="1" y2="0.25">
              <stop offset="0" stop-color="#6d737a" />
              <stop offset="0.2" stop-color="#c4c9ce" />
              <stop offset="0.45" stop-color="#474c52" />
              <stop offset="0.75" stop-color="#9ba1a8" />
              <stop offset="1" stop-color="#3c4045" />
            </linearGradient>
            <linearGradient id="ring" x1="0" y1="0" x2="1" y2="1">
              <stop offset="0" stop-color="#d9dde1" />
              <stop offset="0.5" stop-color="#6b7178" />
              <stop offset="1" stop-color="#a9afb5" />
            </linearGradient>
            <linearGradient id="shellPaint" x1="0" y1="0" x2="1" y2="0">
              <stop offset="0" stop-color="#16181b" />
              <stop offset="0.22" stop-color="#26292d" />
              <stop offset="0.55" stop-color="#17191c" />
              <stop offset="1" stop-color="#0c0d0f" />
            </linearGradient>
            <linearGradient id="facePaint" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stop-color="#0d0e10" />
              <stop offset="1" stop-color="#040405" />
            </linearGradient>
            <linearGradient id="sheen" x1="0" y1="0" x2="1" y2="1">
              <stop offset="0" stop-color="#fff" stop-opacity="0.07" />
              <stop offset="0.5" stop-color="#fff" stop-opacity="0" />
            </linearGradient>
            <radialGradient id="cap" cx="0.45" cy="0.3" r="0.85">
              <stop offset="0" stop-color="#2c2f34" />
              <stop offset="1" stop-color="#15171a" />
            </radialGradient>
            <linearGradient id="capEdge" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stop-color="#fff" stop-opacity="0.16" />
              <stop offset="0.6" stop-color="#fff" stop-opacity="0" />
            </linearGradient>
            <clipPath id="faceClip">
              <path d="M120 76 C160 76 184 82 190 106 C198 150 204 210 204 286 C204 362 178 398 120 398 C62 398 36 362 36 286 C36 210 42 150 50 106 C56 82 80 76 120 76 Z" />
            </clipPath>
          </defs>

          <circle cx="120" cy="22" r="14" fill="none" stroke="url(#ring)" stroke-width="3.6" />

          <g filter="url(#drop)">
            <path filter="url(#grain)" fill="url(#shellPaint)" stroke="url(#rim)" stroke-width="3" d="M120 26 C166 26 194 34 202 70 C212 118 220 206 220 302 C220 404 188 460 120 460 C52 460 20 404 20 302 C20 206 28 118 38 70 C46 34 74 26 120 26 Z" />
          </g>
          <path fill="none" stroke="rgba(0,0,0,0.7)" stroke-width="1.2" transform="translate(120 243) scale(0.972 0.986) translate(-120 -243)" d="M120 26 C166 26 194 34 202 70 C212 118 220 206 220 302 C220 404 188 460 120 460 C52 460 20 404 20 302 C20 206 28 118 38 70 C46 34 74 26 120 26 Z" />
          <rect x="108" y="34" width="24" height="7" rx="3.5" fill="#050506" stroke="rgba(255,255,255,0.06)" stroke-width="0.8" />

          <path fill="url(#facePaint)" stroke="rgba(255,255,255,0.07)" stroke-width="1" d="M120 76 C160 76 184 82 190 106 C198 150 204 210 204 286 C204 362 178 398 120 398 C62 398 36 362 36 286 C36 210 42 150 50 106 C56 82 80 76 120 76 Z" />
          <path clip-path="url(#faceClip)" fill="url(#sheen)" d="M30 70 H150 L40 300 H30 Z" />

          <circle cx="120" cy="98" r="4.6" fill="#08080a" stroke="rgba(255,255,255,0.08)" stroke-width="0.8" />
          <circle style="--i: 0" class="led" :class="led" cx="120" cy="98" r="2.6" />

          <g style="--i: 1" class="btn b-lock" :class="{ down: pressed === 'lock', active: state.locked, dis: disabled('lock') }" @click="run('lock')">
            <title>{{ labels.lock }}</title>
            <circle class="well" cx="82" cy="150" r="30.5" />
            <g class="press"><circle class="cap" cx="82" cy="150" r="27" />
              <g class="ico" transform="translate(69.4 137) scale(0.9)">
                <path d="M6 13 v-4 a8 8 0 0 1 16 0 v4" /><rect x="3" y="13" width="22" height="15" rx="3" /><path d="M14 19 v4" />
              </g>
            </g>
          </g>

          <g style="--i: 2" class="btn b-unlock" :class="{ down: pressed === 'unlock', active: !state.locked, dis: disabled('unlock') }" @click="run('unlock')">
            <title>{{ labels.unlock }}</title>
            <circle class="well" cx="158" cy="150" r="30.5" />
            <g class="press"><circle class="cap" cx="158" cy="150" r="27" />
              <g class="ico" transform="translate(145.4 137) scale(0.9)">
                <path d="M6 13 v-5 a8 8 0 0 1 15.4 -3" /><rect x="3" y="13" width="22" height="15" rx="3" /><path d="M14 19 v4" />
              </g>
            </g>
          </g>

          <g style="--i: 3" class="btn b-trunk" :class="{ down: pressed === 'trunk', active: state.trunk, dis: disabled('trunk') }" @click="run('trunk')">
            <title>{{ labels.trunk }}</title>
            <rect class="well" x="48" y="201" width="144" height="56" rx="28" />
            <g class="press"><rect class="cap" x="52" y="205" width="136" height="48" rx="24" />
              <g class="ico" transform="translate(102 213.5)">
                <path d="M3 26 V18 C3 15.5 4.5 14 7 14 H29 C31.5 14 33 15.5 33 18 V26 Z" /><path d="M7 14 L12 5 H24 L29 14" /><path d="M8 20 h4 M24 20 h4" />
              </g>
            </g>
          </g>

          <g style="--i: 4" class="btn b-engine" :class="{ down: pressed === 'engine', active: state.engine, dis: disabled('engine') }" @click="run('engine')">
            <title>{{ labels.engine }}</title>
            <circle class="well" cx="86" cy="300" r="26.5" />
            <g class="press"><circle class="cap" cx="86" cy="300" r="23" />
              <g class="ico" transform="translate(74 288)">
                <path d="M19.5 6.5 A10 10 0 1 1 4.5 6.5" /><path d="M12 1.5 V11" />
              </g>
            </g>
          </g>

          <g style="--i: 5" class="btn panic" :class="{ down: pressed === 'horn', dis: disabled('horn') }" @click="run('horn')">
            <title>{{ labels.horn }}</title>
            <circle class="well" cx="154" cy="300" r="26.5" />
            <g class="press"><circle class="cap" cx="154" cy="300" r="23" />
              <g class="ico" transform="translate(141 288)">
                <path d="M3 9 v6 h4 l6 5 V4 l-6 5 Z" /><path d="M17 8.5 a5 5 0 0 1 0 7" /><path d="M20 5.5 a9 9 0 0 1 0 13" />
              </g>
            </g>
          </g>

          <g style="--i: 6" class="btn small" :class="{ down: pressed === 'lights', active: state.lights, dis: disabled('lights') }" @click="run('lights')">
            <title>{{ labels.lights }}</title>
            <rect class="well" x="63" y="347" width="54" height="30" rx="15" />
            <g class="press"><rect class="cap" x="66" y="350" width="48" height="24" rx="12" />
              <g class="ico" transform="translate(82.8 354.8) scale(0.6)">
                <path d="M3 12h1m8 -9v1m8 8h1m-15.4 -6.4l.7 .7m12.1 -.7l-.7 .7" /><path d="M9 16a5 5 0 1 1 6 0a3.5 3.5 0 0 0 -1 3a2 2 0 0 1 -4 0a3.5 3.5 0 0 0 -1 -3" />
              </g>
            </g>
          </g>

          <g style="--i: 7" class="btn small" :class="{ down: pressed === 'find' }" @click="run('find')">
            <title>{{ labels.find }}</title>
            <rect class="well" x="123" y="347" width="54" height="30" rx="15" />
            <g class="press"><rect class="cap" x="126" y="350" width="48" height="24" rx="12" />
              <g class="ico" transform="translate(142.8 354.8) scale(0.6)">
                <path d="M9 11a3 3 0 1 0 6 0a3 3 0 0 0 -6 0" /><path d="M17.657 16.657l-4.243 4.243a2 2 0 0 1 -2.827 0l-4.244 -4.243a8 8 0 1 1 11.314 0z" />
              </g>
            </g>
          </g>

          <text style="--i: 8" class="engrave" x="120" y="432" text-anchor="middle">{{ state.plate }}</text>
        </svg>
      </div>
    </Transition>
  </div>
</template>
