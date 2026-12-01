import { expect, type Locator, type Page } from '@playwright/test'

// Общий хелпер календаря страницы записи для e2e-спеков: один openDay вместо копий в пяти
// файлах (booking-conflict/flow/journey/slots, remote-journey). Локаторы — по ролям и
// доступным именам, не по CSS (ADR-0002).
//
// ГОНКА, КОТОРУЮ ЗАКРЫВАЕТ ЭТОТ ХЕЛПЕР: сетка месяца рисуется сразу, до ответа
// /api/availability/days — дни ещё некликабельны, а стрелка «Следующий месяц» выключена,
// пока границы окна не загружены. Старый цикл «пока день не кликабелен — требуем enabled
// у стрелки и кликаем» падал, когда всё 14-дневное окно лежит внутри одного месяца
// (например, 1–14 декабря): день ещё не доехал из API, а стрелка законно disabled.
// Поэтому переключение к месяцу дня делаем ТОЛЬКО пока заголовок месяца календаря
// (h2 внутри региона «Календарь», формат «Декабрь 2026 г.» — как рисует BookingCalendar.jsx)
// не равен месяцу дня key, а кликабельность самого дня ожидаем отдельным expect — он сам
// дожидается загрузки счётчиков.

const MONTHS_GENITIVE = [
  'января',
  'февраля',
  'марта',
  'апреля',
  'мая',
  'июня',
  'июля',
  'августа',
  'сентября',
  'октября',
  'ноября',
  'декабря',
]

const MONTHS_NOMINATIVE = [
  'январь',
  'февраль',
  'март',
  'апрель',
  'май',
  'июнь',
  'июль',
  'август',
  'сентябрь',
  'октябрь',
  'ноябрь',
  'декабрь',
]

// Окно 14 дней пересекает максимум два месяца, а после загрузки календарь стартует с месяца
// начала окна: больше двух переключений «Следующий месяц» не требуется никогда.
const MAX_MONTH_SWITCHES = 2

// Доступное имя дня в сетке: «20 ноября» (exact — иначе «1 декабря» попадается в «11/21/31 декабря»).
export function dayName(key: string): string {
  return `${Number(key.slice(8, 10))} ${MONTHS_GENITIVE[Number(key.slice(5, 7)) - 1]}`
}

// Заголовок месяца дня key: «Декабрь 2026 г.» — тот же формат, что у h2 в BookingCalendar.jsx
// и monthNominative в booking-calendar.spec.ts.
export function monthHeading(key: string): string {
  return `${MONTHS_NOMINATIVE[Number(key.slice(5, 7)) - 1]} ${key.slice(0, 4)} г.`
}

export function dayButton(page: Page, key: string): Locator {
  return page.getByRole('button', { name: dayName(key), exact: true })
}

// Переключить календарь к месяцу дня key: ждём загрузки календаря и кликаем «Следующий
// месяц» только пока показан не целевой месяц. Когда целевой месяц уже показан — ничего
// не делаем (стрелка при этом законно выключена, например когда всё окно в одном месяце).
// openDay — это navigateToDayMonth + ожидание кликабельности дня + клик; спек, которому
// нужно сверить бейдж дня ДО клика (booking-journey, remote-journey), использует
// navigateToDayMonth и кликает сам.
export async function navigateToDayMonth(page: Page, key: string): Promise<void> {
  const region = page.getByRole('region', { name: 'Календарь' })
  await expect(region).toBeVisible()

  const heading = region.getByRole('heading', { level: 2 })
  await expect(heading).toBeVisible()
  const next = page.getByRole('button', { name: 'Следующий месяц' })
  const target = monthHeading(key)

  // Готовность к решению о переходе: либо показан целевой месяц, либо стрелка активна.
  // До ответа /api/availability/days показан месяц браузера, а стрелка выключена, —
  // poll дожидается загрузки окна вместо сиюминутного провала на disabled-стрелке.
  const waitShownMonthOrArrow = async (): Promise<void> => {
    await expect
      .poll(async () => (await heading.textContent()) === target || (await next.isEnabled()))
      .toBe(true)
  }

  for (let step = 0; step <= MAX_MONTH_SWITCHES; step++) {
    await waitShownMonthOrArrow()
    if ((await heading.textContent()) === target) return
    if (step === MAX_MONTH_SWITCHES) break
    await next.click()
  }

  // Переключения исчерпаны, а целевой месяц так и не показан — это ошибка, а не гонка.
  await expect(heading).toHaveText(target)
}

// Открыть день окна: перейти к его месяцу, дождаться кликабельности дня (она приходит
// вместе с ответом /api/availability/days) и кликнуть по дню.
export async function openDay(page: Page, key: string): Promise<void> {
  await navigateToDayMonth(page, key)

  const cell = dayButton(page, key)
  await expect(cell).toBeEnabled()
  await cell.click()
}
