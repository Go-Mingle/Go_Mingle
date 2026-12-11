import { celebrate } from '../../visual/celebrate'
import { PageSkeleton } from '../../visual/PageSkeleton'
import { CountUp } from '../../visual/CountUp'
import { EscrowFlow, type FlowStep } from '../../visual/EscrowFlow'
import { useEffect, useMemo, useRef, useState } from 'react'
import { Alert, Select, Table, Tag, Tooltip, message } from 'antd'
import type { TableProps } from 'antd/es/table'
import { ArrowLeft, Bank, Plus } from '@phosphor-icons/react'
import { useTranslation } from 'react-i18next'
import { useNavigate, useSearchParams } from 'react-router-dom'
import { AppButton } from '../../atoms/AppButton'
import { HttpError } from '../../../shared/api/httpClient'
import { CardStepActions } from './components/CardStepActions'
import { PayoutModal, ReasonModal, TestBookingModal } from './components/EscrowModals'
import { FailedCollections } from './components/FailedCollections'
import { TestCardModal } from './components/TestCardModal'
import { CHECKOUT_RETURN_PARAM } from './constants'
import { useAnnounceCheckout } from './hooks/useAnnounceCheckout'
import {
  useConfirmCheckoutMutation,
  useEscrowActionMutation,
  useEscrowQuery,
  useTestBookingMutation,
  useTestCardMutation,
} from './hooks/useEscrow'
import type { EscrowAction, EscrowItem, EscrowStatus, EscrowSummary } from './types'

const STATUS_COLOR: Record<EscrowStatus, string> = {
  PENDING_PAYMENT: 'default',
  AUTHORIZED: 'gold',
  IN_ESCROW: 'blue',
  RELEASED: 'green',
  REFUNDED: 'magenta',
  VOIDED: 'default',
}

const formatPkr = (n: number) =>
  `PKR ${n.toLocaleString('en-PK', { minimumFractionDigits: 0, maximumFractionDigits: 2 })}`

/** Prefers the API's human-readable `error.message` over the bare error code. */
function errorMessage(err: unknown, fallback: string): string {
  if (err instanceof HttpError) {
    const body = err.responseBody as { error?: { message?: string } } | null | undefined
    return body?.error?.message || fallback
  }
  return fallback
}

function SummaryCards({ summary }: { summary: EscrowSummary }) {
  const { t } = useTranslation('finances')
  const amount = (value: number) => <CountUp value={value} format={formatPkr} />
  // The path a payment takes, left to right.
  const steps: FlowStep[] = [
    {
      key: 'inEscrow',
      label: t('escrow.summary.inEscrow'),
      amount: amount(summary.inEscrow),
      hint: t('escrow.summaryHint.inEscrow'),
    },
    {
      key: 'released',
      label: t('escrow.summary.released'),
      amount: amount(summary.released),
      hint: t('escrow.summaryHint.released'),
      final: true,
    },
  ]
  // What left the path: money given back, and GoMingle's share.
  const aside = [
    { key: 'refunded', value: summary.refunded, hint: t('escrow.summaryHint.refunded') },
    {
      key: 'platformFees',
      value: summary.platformFees,
      hint: t('escrow.summaryHint.platformFees', { pct: summary.platformFeePct }),
    },
  ] as const
  return (
    <div className="grid grid-cols-1 xl:grid-cols-[minmax(0,3fr)_minmax(0,2fr)] gap-3 mb-6">
      <EscrowFlow steps={steps} />
      <div className="grid grid-cols-2 gap-3">
        {aside.map(({ key, value, hint }) => (
          <div
            key={key}
            className="rounded-(--radius-lg) border border-(--color-border) bg-(--color-card) px-4 py-3.5"
          >
            <div className="text-[12px] font-semibold text-(--color-text-secondary)">
              {t(`escrow.summary.${key}`)}
            </div>
            <div className="text-[20px] font-semibold text-(--color-text) leading-tight mt-1 tabular-nums whitespace-nowrap">
              {amount(value)}
            </div>
            <div className="text-[12px] text-(--color-text-muted) mt-1">{hint}</div>
          </div>
        ))}
      </div>
    </div>
  )
}

/**
 * Escrow & payouts: every Mingler payment GoMingle holds, from the upfront
 * payment to the restaurant's payout (monthly or every 15 days) or a refund.
 */
export function EscrowPage() {
  const { t } = useTranslation('finances')
  const navigate = useNavigate()
  const [status, setStatus] = useState<EscrowStatus | undefined>()
  const [pending, setPending] = useState<{ item: EscrowItem; action: 'void' | 'refund' } | null>(
    null,
  )
  const [testOpen, setTestOpen] = useState(false)
  const [payoutOpen, setPayoutOpen] = useState(false)
  const query = useEscrowQuery(status)
  const actionMutation = useEscrowActionMutation()
  const testMutation = useTestBookingMutation()
  const cardMutation = useTestCardMutation()
  const [cardFor, setCardFor] = useState<EscrowItem | null>(null)
  const live = query.data?.gateway.mode === 'live'

  // Back from Safepay's checkout page: ask Safepay whether it was paid, once.
  const [params, setParams] = useSearchParams()
  const confirmCheckout = useConfirmCheckoutMutation()
  const announceCheckout = useAnnounceCheckout()
  const returnedFor = params.get(CHECKOUT_RETURN_PARAM)
  const handledReturn = useRef(false)
  useEffect(() => {
    if (!returnedFor || handledReturn.current) return
    handledReturn.current = true
    setParams({}, { replace: true })
    confirmCheckout.mutate(returnedFor, {
      onSuccess: (result) => announceCheckout('', result),
      onError: (err) => void message.error(errorMessage(err, t('escrow.checkout.failed'))),
    })
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [returnedFor])

  const run = (item: EscrowItem, action: EscrowAction, reason?: string) => {
    actionMutation.mutate(
      { id: item.id, action, reason },
      {
        onSuccess: () => {
          setPending(null)
          void message.success(t(`escrow.done.${action}`, { ref: item.bookingRef }))
          // A payout reaching a restaurant is the moment the whole flow exists for.
          if (action === 'release') celebrate()
        },
        onError: (err) => void message.error(errorMessage(err, t('escrow.actionFailed'))),
      },
    )
  }

  const columns = useMemo<TableProps<EscrowItem>['columns']>(
    () => [
      {
        title: t('escrow.col.booking'),
        key: 'booking',
        render: (_, r) => (
          <div>
            <div className="font-semibold">{r.bookingRef}</div>
            <div className="text-xs text-(--color-text-muted)">
              {r.eventName}
              {r.kind === 'BOOKING' && ` · ${t('escrow.seat', { seat: r.seatNo ?? 1 })}`}
            </div>
            {r.checkout && (
              <div className="text-xs text-(--color-text-muted)">
                {t(r.checkout.paidAt ? 'escrow.checkout.paid' : 'escrow.checkout.started')}
              </div>
            )}
            {r.testCard && (
              <div className="text-xs text-(--color-text-muted)">
                {t('escrow.testCard.onHold', { brand: r.testCard.brand, last4: r.testCard.last4 })}
              </div>
            )}
          </div>
        ),
      },
      { title: t('escrow.col.restaurant'), dataIndex: 'restaurantName', key: 'restaurant' },
      {
        title: t('escrow.col.mingler'),
        key: 'mingler',
        render: (_, r) => `${r.minglerName} · ${t('escrow.guests', { count: r.guests })}`,
      },
      {
        title: t('escrow.col.amount'),
        key: 'amount',
        align: 'right',
        render: (_, r) => <span className="tabular-nums">{formatPkr(r.amount)}</span>,
      },
      {
        title: t('escrow.col.status'),
        key: 'status',
        render: (_, r) => (
          <Tooltip
            title={r.timeline
              .map((e) => `${e.status} · ${e.by}${e.note ? ` · ${e.note}` : ''}`)
              .join('\n')}
          >
            <Tag color={STATUS_COLOR[r.status]}>{t(`escrow.status.${r.status}`)}</Tag>
          </Tooltip>
        ),
      },
      {
        title: t('escrow.col.payout'),
        key: 'payout',
        render: (_, r) => {
          if (r.payout) {
            return (
              <div>
                <div className="tabular-nums">{formatPkr(r.payout.amount)}</div>
                <div className="text-xs text-(--color-text-muted)">
                  {r.payout.bank} {r.payout.ibanMasked} · {r.payout.reference}
                </div>
              </div>
            )
          }
          // Only money that is held or in escrow can still reach the restaurant.
          if (r.status !== 'AUTHORIZED' && r.status !== 'IN_ESCROW') {
            return <span className="text-xs text-(--color-text-muted)">—</span>
          }
          return (
            <div className="text-xs text-(--color-text-muted)">
              {t('escrow.netAfterFee', {
                net: formatPkr(r.restaurantNet),
                fee: formatPkr(r.platformFee),
              })}
              <div>{r.payoutTo ?? t('escrow.noPayoutAccount')}</div>
            </div>
          )
        },
      },
      {
        title: t('escrow.col.actions'),
        key: 'actions',
        render: (_, r) => {
          const busy = actionMutation.isPending && actionMutation.variables?.id === r.id
          // TEMPORARY (GM-255): until the Mingler app takes the card, an admin completes the card step.
          if (r.status === 'PENDING_PAYMENT') {
            return (
              <CardStepActions
                item={r}
                live={live}
                onAddTestCard={(item) => {
                  cardMutation.reset()
                  setCardFor(item)
                }}
              />
            )
          }
          // A booking payment is refunded with its booking or paid out with the period's payout.
          if (r.kind === 'BOOKING') {
            return (
              <span className="text-xs text-(--color-text-muted)">
                {r.status === 'IN_ESCROW' ? t('escrow.paidOutByPeriod') : '—'}
              </span>
            )
          }
          if (r.status === 'AUTHORIZED') {
            return (
              <div className="flex gap-2">
                <AppButton variant="primary" loading={busy} onClick={() => run(r, 'capture')}>
                  {t('escrow.action.capture')}
                </AppButton>
                <AppButton
                  variant="neutral"
                  disabled={busy}
                  onClick={() => setPending({ item: r, action: 'void' })}
                >
                  {t('escrow.action.void')}
                </AppButton>
              </div>
            )
          }
          if (r.status === 'IN_ESCROW') {
            return (
              <div className="flex gap-2">
                <AppButton variant="primary" loading={busy} onClick={() => run(r, 'release')}>
                  {t('escrow.action.release')}
                </AppButton>
                <AppButton
                  variant="neutral"
                  disabled={busy}
                  onClick={() => setPending({ item: r, action: 'refund' })}
                >
                  {t('escrow.action.refund')}
                </AppButton>
              </div>
            )
          }
          return <span className="text-xs text-(--color-text-muted)">—</span>
        },
      },
    ],
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [t, actionMutation.isPending, actionMutation.variables, live],
  )

  const data = query.data

  return (
    <div className="flex flex-col">
      <button
        type="button"
        onClick={() => navigate('/finances')}
        className="inline-flex items-center gap-1.5 text-sm text-(--color-accent) bg-transparent border-0 p-0 mb-3 cursor-pointer w-fit"
      >
        <ArrowLeft size={14} /> {t('escrow.back')}
      </button>
      <div className="flex flex-wrap items-center justify-between gap-3 mb-6">
        <h1 className="m-0 text-[26px] font-semibold text-(--color-text) [font-family:var(--font-ui)] leading-tight">
          {t('escrow.title')}
        </h1>
        <div className="flex flex-wrap gap-2">
          <AppButton variant="neutral" onClick={() => setTestOpen(true)} disabled={!data}>
            <Plus size={15} /> {t('escrow.testBooking.open')}
          </AppButton>
          <AppButton variant="primary" onClick={() => setPayoutOpen(true)} disabled={!data}>
            <Bank size={15} /> {t('escrow.payout.open')}
          </AppButton>
        </div>
      </div>

      {query.isLoading && <PageSkeleton variant="table" />}
      {query.isError && <Alert type="error" showIcon message={t('escrow.loadFailed')} />}

      {data && (
        <>
          <SummaryCards summary={data.summary} />
          <FailedCollections failures={data.paymentFailures ?? []} />
          <div className="flex items-center justify-between gap-3 mb-3">
            <Select
              allowClear
              className="w-56"
              placeholder={t('escrow.filterStatus')}
              value={status}
              onChange={(v?: EscrowStatus) => setStatus(v)}
              options={(Object.keys(STATUS_COLOR) as EscrowStatus[]).map((s) => ({
                value: s,
                label: t(`escrow.status.${s}`),
              }))}
            />
            <span className="text-sm text-(--color-text-muted)">
              {t('escrow.count', { count: data.items.length })}
            </span>
          </div>
          {/* Shares the Finances grid styling (padding, header, row hover). */}
          <div className="finances-table">
            <Table<EscrowItem>
              rowKey="id"
              columns={columns}
              dataSource={data.items}
              size="middle"
              pagination={{ pageSize: 10, hideOnSinglePage: true }}
              scroll={{ x: 'max-content' }}
              locale={{ emptyText: t('escrow.empty') }}
            />
          </div>
        </>
      )}

      <ReasonModal
        open={pending !== null}
        title={
          pending ? t(`escrow.confirm.${pending.action}`, { ref: pending.item.bookingRef }) : ''
        }
        confirmLabel={pending ? t(`escrow.action.${pending.action}`) : ''}
        required={pending?.action === 'refund'}
        loading={actionMutation.isPending}
        onCancel={() => setPending(null)}
        onConfirm={(reason) => pending && run(pending.item, pending.action, reason || undefined)}
      />
      <TestCardModal
        open={cardFor !== null}
        bookingRef={cardFor?.bookingRef ?? ''}
        loading={cardMutation.isPending}
        error={cardMutation.error}
        onCancel={() => setCardFor(null)}
        onSubmit={(body) => {
          if (!cardFor) return
          const target = cardFor
          cardMutation.mutate(
            { id: target.id, body },
            {
              onSuccess: ({ items }) => {
                setCardFor(null)
                void message.success(
                  t('escrow.testCard.done', { ref: target.bookingRef, count: items.length }),
                )
              },
            },
          )
        }}
      />
      <TestBookingModal
        open={testOpen}
        restaurants={data?.restaurants ?? []}
        loading={testMutation.isPending}
        onCancel={() => setTestOpen(false)}
        onSubmit={(body) => {
          testMutation.mutate(body, {
            onSuccess: (result) => {
              setTestOpen(false)
              void message.success(
                result.amountPkr > 0
                  ? t('escrow.testBooking.done', {
                      ref: result.bookingRef,
                      amount: formatPkr(result.amountPkr),
                    })
                  : t('escrow.testBooking.doneFree', { ref: result.bookingRef }),
              )
            },
            onError: (err) => void message.error(errorMessage(err, t('escrow.actionFailed'))),
          })
        }}
      />
      {payoutOpen && (
        <PayoutModal
          open
          restaurants={data?.restaurants ?? []}
          onCancel={() => setPayoutOpen(false)}
          onReleased={(result) => {
            setPayoutOpen(false)
            void message.success(
              t('escrow.payout.done', {
                ref: result.reference,
                count: result.count,
                amount: formatPkr(result.net),
                period: result.label,
              }),
            )
            celebrate()
          }}
          onError={(err) => void message.error(errorMessage(err, t('escrow.actionFailed')))}
        />
      )}
    </div>
  )
}
