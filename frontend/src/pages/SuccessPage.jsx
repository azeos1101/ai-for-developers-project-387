import { Link, useLocation, useSearchParams } from 'react-router'

// Экран успеха (GLOSSARY.md), тикет #25, спецификация #19: «Бронь подтверждена. До встречи!»
// и «Забронировать ещё». По спецификации #3 (тикет #5) показываем непустые тему и заметку,
// переданные состоянием навигации; при пустых значениях — прежний экран без новых блоков.
// При ручной перезагрузке URL детали не восстанавливаются (отдельного запроса брони нет).
// «Забронировать ещё» — страница записи с тем же типом, выбор сброшен, счётчики приезжают
// свежим запросом при обычном переходе (user story 18).

function SuccessPage() {
  const [searchParams] = useSearchParams()
  const location = useLocation()
  const typeParam = searchParams.get('type')
  const againHref = typeParam !== null ? `/booking?type=${typeParam}` : '/booking'
  const state = /** @type {{ topic?: string, note?: string } | null} */ (location.state)
  const topic = state?.topic ?? ''
  const note = state?.note ?? ''

  return (
    <main className="page">
      <h1>Бронь подтверждена. До встречи!</h1>

      {topic !== '' ? <p className="success-detail">Тема: {topic}</p> : null}
      {note !== '' ? (
        <p className="success-detail success-detail--note">Заметка: {note}</p>
      ) : null}

      <p className="notice">
        <Link to={againHref}>Забронировать ещё</Link>
      </p>
    </main>
  )
}

export default SuccessPage
