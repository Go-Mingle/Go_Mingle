import { useEffect, useState } from 'react'
import {
  Alert,
  Button,
  DatePicker,
  Form,
  Input,
  InputNumber,
  Modal,
  Radio,
  Select,
  Spin,
} from 'antd'
import dayjs, { type Dayjs } from 'dayjs'
import { useNavigate } from 'react-router-dom'
import { useTranslation } from 'react-i18next'
import {
  useInterestTableOptions,
  useMinglerOptions,
  usePayoutPreview,
  useReleasePayoutMutation,
} from '../hooks/useEscrow'
import type {
  EscrowRestaurantOption,
  PayoutPeriod,
  PayoutRequest,
  PayoutResult,
  TestBookingRequest,
} from '../types'

interface ReasonModalProps {
  open: boolean
  title: string
  confirmLabel: string
  required: boolean
  loading: boolean
  onCancel: () => void
  onConfirm: (reason: string) => void
}

/** Asks for the reason an older stand-alone payment is voided or refunded. */
export function ReasonModal({
  open,
  title,
  confirmLabel,
  required,
  loading,
  onCancel,
  onConfirm,
}: ReasonModalProps) {
  const { t } = useTranslation('finances')
  const [form] = Form.useForm<{ reason: string }>()

  useEffect(() => {
    if (open) form.resetFields()
  }, [open, form])

  return (
    <Modal
      open={open}
      title={title}
      okText={confirmLabel}
      cancelText={t('escrow.cancel')}
      confirmLoading={loading}
      onCancel={onCancel}
      onOk={() => {
        form
          .validateFields()
          .then((v) => onConfirm(v.reason?.trim() ?? ''))
          .catch(() => undefined)
      }}
      destroyOnHidden
    >
      <Form form={form} layout="vertical" requiredMark={false}>
        <Form.Item
          name="reason"
          label={t('escrow.reason')}
          rules={
            required
              ? [{ required: true, whitespace: true, message: t('escrow.reasonRequired') }]
              : []
          }
        >
          <Input.TextArea rows={3} maxLength={300} placeholder={t('escrow.reasonPlaceholder')} />
        </Form.Item>
      </Form>
    </Modal>
  )
}

interface TestBookingModalProps {
  open: boolean
  restaurants: EscrowRestaurantOption[]
  loading: boolean
  onCancel: () => void
  onSubmit: (body: TestBookingRequest) => void
}

/**
 * Creates a test booking: a real booking at an interest table for a Mingler
 * added in the Minglers screen. The Mingler pays the full seat price upfront and
 * it is held in escrow, as the Mingler app will do.
 */
export function TestBookingModal({
  open,
  restaurants,
  loading,
  onCancel,
  onSubmit,
}: TestBookingModalProps) {
  const { t } = useTranslation('finances')
  const navigate = useNavigate()
  const [form] = Form.useForm<TestBookingRequest>()

  const restaurantId = Form.useWatch('restaurantId', form)
  const tables = useInterestTableOptions(open ? restaurantId : undefined)
  const minglers = useMinglerOptions(open)
  const noMinglers = minglers.isSuccess && minglers.data.items.length === 0

  useEffect(() => {
    if (open) form.resetFields()
  }, [open, form])

  return (
    <Modal
      open={open}
      title={t('escrow.testBooking.title')}
      okText={t('escrow.testBooking.submit')}
      cancelText={t('escrow.cancel')}
      confirmLoading={loading}
      okButtonProps={{ disabled: noMinglers }}
      onCancel={onCancel}
      onOk={() => {
        form
          .validateFields()
          .then(onSubmit)
          .catch(() => undefined)
      }}
      destroyOnHidden
    >
      <p className="text-sm text-(--color-text-muted) mt-0 mb-4">{t('escrow.testBooking.body')}</p>
      {noMinglers && (
        <Alert
          type="info"
          showIcon
          className="mb-4"
          message={t('escrow.testBooking.noMinglers')}
          action={
            <Button size="small" onClick={() => void navigate('/minglers')}>
              {t('escrow.testBooking.addMingler')}
            </Button>
          }
        />
      )}
      <Form form={form} layout="vertical" requiredMark={false} initialValues={{ seats: 2 }}>
        <Form.Item
          name="restaurantId"
          label={t('escrow.testBooking.restaurant')}
          rules={[{ required: true, message: t('escrow.testBooking.restaurantRequired') }]}
        >
          <Select
            showSearch
            optionFilterProp="label"
            placeholder={t('escrow.testBooking.restaurantPlaceholder')}
            onChange={() => form.setFieldValue('interestTableId', undefined)}
            options={restaurants.map((r) => ({ value: r.id, label: r.name }))}
          />
        </Form.Item>
        <Form.Item
          name="interestTableId"
          label={t('escrow.testBooking.interestTable')}
          extra={t('escrow.testBooking.interestTableHelp')}
          rules={[{ required: true, message: t('escrow.testBooking.interestTableRequired') }]}
        >
          <Select
            showSearch
            optionFilterProp="label"
            disabled={!restaurantId}
            loading={tables.isFetching}
            placeholder={t('escrow.testBooking.interestTablePlaceholder')}
            options={(tables.data?.items ?? []).map((it) => ({
              value: it.interestTableId,
              label: it.interestTableName,
            }))}
          />
        </Form.Item>
        <Form.Item
          name="minglerId"
          label={t('escrow.testBooking.mingler')}
          rules={[{ required: true, message: t('escrow.testBooking.minglerRequired') }]}
        >
          <Select
            showSearch
            optionFilterProp="label"
            loading={minglers.isFetching}
            placeholder={t('escrow.testBooking.minglerPlaceholder')}
            options={(minglers.data?.items ?? []).map((m) => ({
              value: m.id,
              label: `${m.fullName} · ${m.email}`,
            }))}
          />
        </Form.Item>
        <div className="grid grid-cols-2 gap-3">
          <Form.Item
            name="seats"
            label={t('escrow.testBooking.seats')}
            rules={[{ required: true }]}
          >
            <InputNumber min={1} max={8} className="w-full" />
          </Form.Item>
          <Form.Item
            name="seatPricePkr"
            label={t('escrow.testBooking.seatPrice')}
            extra={t('escrow.testBooking.seatPriceHelp')}
          >
            <InputNumber min={100} max={100000} step={100} className="w-full" />
          </Form.Item>
        </div>
      </Form>
    </Modal>
  )
}

interface PayoutModalProps {
  open: boolean
  restaurants: EscrowRestaurantOption[]
  onCancel: () => void
  onReleased: (result: PayoutResult) => void
  onError: (err: unknown) => void
}

const formatPkr = (n: number) => `PKR ${n.toLocaleString('en-PK', { maximumFractionDigits: 2 })}`

/**
 * Releases a restaurant's payout for a month, or for half a month (1st–15th or
 * 16th–end): every payment held in escrow for events in that period that have
 * already taken place, as one payout with one reference.
 */
export function PayoutModal({
  open,
  restaurants,
  onCancel,
  onReleased,
  onError,
}: PayoutModalProps) {
  const { t } = useTranslation('finances')
  // The page mounts this only while it is open, so each opening starts fresh
  // on the latest period that has fully passed, the usual one to pay.
  const [restaurantId, setRestaurantId] = useState<string>()
  const [period, setPeriod] = useState<PayoutPeriod>('MONTH')
  const [month, setMonth] = useState<Dayjs>(() => dayjs().subtract(1, 'month'))
  const [half, setHalf] = useState<1 | 2>(() => (dayjs().date() > 15 ? 1 : 2))
  const release = useReleasePayoutMutation()

  const req: PayoutRequest | null = restaurantId
    ? {
        restaurantId,
        period,
        month: month.format('YYYY-MM'),
        ...(period === 'HALF_MONTH' ? { half } : {}),
      }
    : null
  const preview = usePayoutPreview(open ? req : null)
  const p = preview.data
  const canRelease = Boolean(req && p && p.count > 0 && p.hasPayoutAccount)

  return (
    <Modal
      open={open}
      title={t('escrow.payout.title')}
      okText={t('escrow.payout.submit')}
      cancelText={t('escrow.cancel')}
      confirmLoading={release.isPending}
      okButtonProps={{ disabled: !canRelease }}
      onCancel={onCancel}
      onOk={() => {
        if (!req) return
        release.mutate(req, { onSuccess: onReleased, onError })
      }}
      destroyOnHidden
    >
      <p className="text-sm text-(--color-text-muted) mt-0 mb-4">{t('escrow.payout.body')}</p>
      <div className="flex flex-col gap-4">
        <label className="flex flex-col gap-1.5">
          <span className="text-sm font-medium text-(--color-text)">
            {t('escrow.payout.restaurant')}
          </span>
          <Select
            showSearch
            optionFilterProp="label"
            value={restaurantId}
            onChange={setRestaurantId}
            placeholder={t('escrow.testBooking.restaurantPlaceholder')}
            options={restaurants.map((r) => ({
              value: r.id,
              label: r.hasPayoutAccount ? r.name : `${r.name} — ${t('escrow.noPayoutAccount')}`,
            }))}
          />
        </label>
        <div className="flex flex-col gap-1.5">
          <span className="text-sm font-medium text-(--color-text)">
            {t('escrow.payout.period')}
          </span>
          <Radio.Group
            optionType="button"
            value={period}
            onChange={(e) => setPeriod(e.target.value as PayoutPeriod)}
            options={[
              { value: 'MONTH', label: t('escrow.payout.monthly') },
              { value: 'HALF_MONTH', label: t('escrow.payout.halfMonthly') },
            ]}
          />
        </div>
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
          <label className="flex flex-col gap-1.5">
            <span className="text-sm font-medium text-(--color-text)">
              {t('escrow.payout.month')}
            </span>
            <DatePicker
              picker="month"
              format="MMM YYYY"
              allowClear={false}
              value={month}
              onChange={(v) => v && setMonth(v)}
              disabledDate={(d) => d.isAfter(dayjs(), 'month')}
            />
          </label>
          {period === 'HALF_MONTH' && (
            <label className="flex flex-col gap-1.5">
              <span className="text-sm font-medium text-(--color-text)">
                {t('escrow.payout.half')}
              </span>
              <Select<1 | 2>
                value={half}
                onChange={setHalf}
                options={[
                  { value: 1, label: t('escrow.payout.firstHalf') },
                  { value: 2, label: t('escrow.payout.secondHalf', { last: month.daysInMonth() }) },
                ]}
              />
            </label>
          )}
        </div>
        {req && (
          <div className="rounded-(--radius-md) border border-(--color-border) bg-(--color-bg) px-4 py-3">
            {preview.isFetching && !p ? (
              <Spin size="small" />
            ) : p ? (
              p.count === 0 ? (
                <span className="text-sm text-(--color-text-muted)">
                  {t('escrow.payout.nothing')}
                </span>
              ) : (
                <dl className="m-0 grid grid-cols-2 gap-y-1.5 text-sm">
                  <dt className="text-(--color-text-muted)">{t('escrow.payout.payments')}</dt>
                  <dd className="m-0 text-right tabular-nums">{p.count}</dd>
                  <dt className="text-(--color-text-muted)">{t('escrow.payout.gross')}</dt>
                  <dd className="m-0 text-right tabular-nums">{formatPkr(p.gross)}</dd>
                  <dt className="text-(--color-text-muted)">{t('escrow.payout.fee')}</dt>
                  <dd className="m-0 text-right tabular-nums">{formatPkr(p.platformFee)}</dd>
                  <dt className="font-medium text-(--color-text)">{t('escrow.payout.net')}</dt>
                  <dd className="m-0 text-right font-semibold tabular-nums">{formatPkr(p.net)}</dd>
                </dl>
              )
            ) : null}
            {p && p.count > 0 && !p.hasPayoutAccount && (
              <p className="text-xs text-(--color-error) mt-2 mb-0">
                {t('escrow.payout.noAccount')}
              </p>
            )}
          </div>
        )}
      </div>
    </Modal>
  )
}
