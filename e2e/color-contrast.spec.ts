import { expect, test, type APIRequestContext, type Locator, type Page } from '@playwright/test'
import { openDay } from './calendar-helpers'

// Доступность цвета (аудит Lighthouse `color-contrast`, issue #9): белый текст на фирменном
// оранжевом должен проходить порог 4.5:1 для обычного текста (README.md: находка аудита —
// 3.55:1 при норме 4.5:1). Проверяем оранжевые кнопки с белым текстом в обычном состоянии
// И на hover: `.button` (главная, формы) и `.day-slots__continue` на странице записи.
// Порог берём из требования, а не вычисляем тем же CSS.
// Файл идёт на собственном сервере порта 4591 (webServer в конфиге): свои фикстуры типов,
// чтобы не ломать строгие сверки составов списков на соседних портах.

test.describe.configure({ mode: 'serial' })
test.use({ baseURL: 'http://127.0.0.1:4591/' })

const MIN_CONTRAST = 4.5
const TYPE_ID = 'contrast-check-30'
const TYPE_NAME = 'Контрастный созвон'

interface DayCount {
  date: string
  available_count: number
}

function channel(value: number): number {
  const normalized = value / 255
  return normalized <= 0.03928 ? normalized / 12.92 : ((normalized + 0.055) / 1.055) ** 2.4
}

function parseRgb(value: string): [number, number, number] {
  const match = value.match(/rgba?\(([^)]+)\)/)
  if (match === null) throw new Error(`не разобрать цвет: ${value}`)
  const [r, g, b] = match[1].split(',').map((part) => Number.parseFloat(part.trim()))
  return [r, g, b]
}

function luminance(rgb: [number, number, number]): number {
  const [r, g, b] = rgb
  return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)
}

function contrastRatio(foreground: string, background: string): number {
  const first = luminance(parseRgb(foreground))
  const second = luminance(parseRgb(background))
  const lighter = Math.max(first, second)
  const darker = Math.min(first, second)
  return (lighter + 0.05) / (darker + 0.05)
}

async function currentContrast(locator: Locator): Promise<{ ratio: number; colors: string }> {
  const { color, backgroundColor } = await locator.evaluate((element) => {
    const style = getComputedStyle(element)
    return { color: style.color, backgroundColor: style.backgroundColor }
  })
  return { ratio: contrastRatio(color, backgroundColor), colors: `${color} на ${backgroundColor}` }
}

async function expectPassesContrast(locator: Locator, state: string): Promise<void> {
  const { ratio, colors } = await currentContrast(locator)
  expect(ratio, `${state}: контраст ${colors} = ${ratio.toFixed(2)}:1`).toBeGreaterThanOrEqual(MIN_CONTRAST)
}

async function getDays(request: APIRequestContext): Promise<DayCount[]> {
  const response = await request.get('/api/availability/days', { params: { meeting_type_id: TYPE_ID } })
  expect(response.ok(), `не удалось получить счётчики по дням: ${response.status()}`).toBe(true)
  const body = (await response.json()) as { days: DayCount[] }
  return body.days
}

async function openBookingForType(page: Page): Promise<void> {
  await page.goto(`/booking?type=${TYPE_ID}`)
  await expect(page.getByRole('region', { name: 'Календарь' })).toBeVisible()
}

test.beforeAll(async ({ request }) => {
  const response = await request.post('/api/meeting-types', {
    data: { id: TYPE_ID, name: TYPE_NAME, description: 'Тип для проверки контраста', duration: 30 },
  })
  expect(response.ok(), `не удалось создать тип ${TYPE_ID}: ${response.status()}`).toBe(true)
})

test('оранжевая кнопка «Записаться» на главной проходит 4.5:1 в обычном состоянии и на hover', async ({
  page,
}) => {
  await page.goto('/')

  const button = page.getByRole('link', { name: 'Записаться →', exact: true })
  await expect(button).toBeVisible()

  await expectPassesContrast(button, '«Записаться» в обычном состоянии')

  await button.hover()
  await expectPassesContrast(button, '«Записаться» на hover')
})

test('кнопка «Продолжить» проходит 4.5:1 в обычном состоянии и на hover', async ({ request, page }) => {
  const days = await getDays(request)
  const day = days[2].date

  await openBookingForType(page)
  await openDay(page, day)
  await page.getByRole('button', { name: /Свободно$/ }).first().click()

  const button = page.getByRole('button', { name: 'Продолжить' })
  await expect(button).toBeEnabled()

  await expectPassesContrast(button, '«Продолжить» в обычном состоянии')

  await button.hover()
  await expectPassesContrast(button, '«Продолжить» на hover')
})
