import { useEffect, useMemo } from 'react'
import {
  Checkbox,
  Col,
  DatePicker,
  Divider,
  Form,
  Input,
  InputNumber,
  Modal,
  Radio,
  Row,
  Select,
  Switch,
} from 'antd'
import dayjs, { type Dayjs } from 'dayjs'
import { useTranslation } from 'react-i18next'
import { HttpError } from '../../../../shared/api/httpClient'
import { useMinglerFormOptions } from '../hooks/useMinglersQuery'
import {
  MINGLER_CUISINES,
  MINGLER_ENERGY_DRIVES,
  MINGLER_GENDERS,
  MINGLER_RESTRICTIONS,
  type MinglerProfileInput,
} from '../types'

const MIN_AGE = 18
const INTERESTS_MIN = 3
const INTERESTS_MAX = 10
const CUISINES_MAX = 3

/** The form's own shape: the date as a picker value, preferences flattened per question. */
interface FormValues extends Omit<MinglerProfileInput, 'dateOfBirth' | 'preferences'> {
  dateOfBirth?: Dayjs | null
  preferences?: Record<string, string | string[] | undefined>
}

interface MinglerFormModalProps {
  open: boolean
  /** Present when editing; the form starts from it. */
  initial?: MinglerProfileInput
  loading: boolean
  /** The error of the last save, so the server's field messages land on their fields. */
  error: unknown
  onCancel: () => void
  onSubmit: (body: MinglerProfileInput) => void
}

const toFormValues = (p?: MinglerProfileInput): FormValues => ({
  ...p,
  fullName: p?.fullName ?? '',
  email: p?.email ?? '',
  phone: p?.phone ?? '',
  dateOfBirth: p?.dateOfBirth ? dayjs(p.dateOfBirth) : null,
  interestIds: p?.interestIds ?? [],
  restrictions: p?.restrictions ?? [],
  favouriteCuisines: p?.favouriteCuisines ?? [],
  about: p?.about ?? {},
  preferences: p?.preferences ?? {},
  isProMingler: p?.isProMingler ?? false,
})

/**
 * Create and Edit Mingler. Asks what the Mingler app's onboarding asks
 * (phone, email, name, date of birth, gender, interests, culinary
 * restrictions, favourite cuisines, location), the profile's identity
 * questions, the eating-preference questions from the catalogue, and whether
 * the Mingler is a Pro Mingler.
 */
export function MinglerFormModal({
  open,
  initial,
  loading,
  error,
  onCancel,
  onSubmit,
}: MinglerFormModalProps) {
  const { t } = useTranslation('minglers')
  const [form] = Form.useForm<FormValues>()
  const { interests, questions } = useMinglerFormOptions(open)
  const editing = Boolean(initial)

  useEffect(() => {
    if (open) form.setFieldsValue(toFormValues(initial))
    if (!open) form.resetFields()
  }, [open, initial, form])

  // Server-side field errors (taken email or number, and so on) shown on their fields.
  useEffect(() => {
    if (!(error instanceof HttpError)) return
    const body = error.responseBody as {
      error?: { details?: { fields?: Record<string, string> } }
    } | null
    const fields = body?.error?.details?.fields
    if (!fields) return
    form.setFields(
      Object.entries(fields).map(([name, message]) => ({
        name: name.includes('.') ? name.split('.') : name,
        errors: [message],
      })) as Parameters<typeof form.setFields>[0],
    )
  }, [error, form])

  const interestOptions = useMemo(() => {
    const groups = new Map<string, { label: string; value: string }[]>()
    for (const i of interests.data ?? []) {
      const g = i.groupName || t('form.otherInterests')
      groups.set(g, [...(groups.get(g) ?? []), { label: i.name, value: i.id }])
    }
    return [...groups.entries()].map(([label, options]) => ({ label, options }))
  }, [interests.data, t])

  const latestBirthday = dayjs().subtract(MIN_AGE, 'year')

  const submit = () => {
    form
      .validateFields()
      .then((v) => {
        const preferences: Record<string, string[]> = {}
        for (const [qid, answer] of Object.entries(v.preferences ?? {})) {
          const list = Array.isArray(answer) ? answer : answer ? [answer] : []
          if (list.length) preferences[qid] = list
        }
        const about = Object.fromEntries(
          Object.entries(v.about ?? {}).filter(
            ([, value]) => value !== undefined && value !== null && value !== '',
          ),
        )
        onSubmit({
          fullName: v.fullName.trim(),
          email: v.email.trim(),
          phone: v.phone.trim(),
          dateOfBirth: v.dateOfBirth ? v.dateOfBirth.format('YYYY-MM-DD') : null,
          gender: v.gender ?? null,
          city: v.city?.trim() || null,
          area: v.area?.trim() || null,
          interestIds: v.interestIds ?? [],
          restrictions: v.restrictions ?? [],
          favouriteCuisines: v.favouriteCuisines ?? [],
          about,
          preferences,
          isProMingler: Boolean(v.isProMingler),
        })
      })
      .catch(() => undefined)
  }

  return (
    <Modal
      open={open}
      title={editing ? t('form.editTitle') : t('form.createTitle')}
      okText={editing ? t('form.save') : t('form.create')}
      cancelText={t('common:buttons.cancel')}
      confirmLoading={loading}
      onCancel={onCancel}
      onOk={submit}
      width={760}
      destroyOnHidden
      styles={{ body: { maxHeight: '68vh', overflowY: 'auto', paddingRight: 4 } }}
    >
      <Form<FormValues>
        form={form}
        layout="vertical"
        requiredMark="optional"
        initialValues={toFormValues(initial)}
      >
        <Divider titlePlacement="start" plain className="!mt-1">
          {t('form.sections.account')}
        </Divider>
        <Row gutter={16}>
          <Col xs={24} md={12}>
            <Form.Item
              name="fullName"
              label={t('form.fullName')}
              rules={[
                { required: true, whitespace: true, message: t('form.errors.fullName') },
                { min: 2, max: 80, message: t('form.errors.fullName') },
                {
                  // Checked as it will be saved: without spaces around it.
                  validator: (_r, value?: string) =>
                    !value?.trim() || /^[\p{L}][\p{L} .'-]*$/u.test(value.trim())
                      ? Promise.resolve()
                      : Promise.reject(new Error(t('form.errors.fullNameChars'))),
                },
              ]}
            >
              <Input maxLength={80} autoComplete="off" placeholder="Sana Khan" />
            </Form.Item>
          </Col>
          <Col xs={24} md={12}>
            <Form.Item
              name="email"
              label={t('form.email')}
              rules={[
                { required: true, message: t('form.errors.email') },
                { type: 'email', message: t('form.errors.email') },
              ]}
            >
              <Input maxLength={120} autoComplete="off" placeholder="sana@example.com" />
            </Form.Item>
          </Col>
          <Col xs={24} md={12}>
            <Form.Item
              name="phone"
              label={t('form.phone')}
              extra={t('form.phoneHelp')}
              rules={[
                { required: true, message: t('form.errors.phone') },
                {
                  // Same rule as the API: spaces, dashes and brackets are ignored.
                  validator: (_r, value?: string) =>
                    !value || /^(?:\+?92|0)?3\d{9}$/.test(value.replace(/[\s()-]/g, ''))
                      ? Promise.resolve()
                      : Promise.reject(new Error(t('form.errors.phone'))),
                },
              ]}
            >
              <Input maxLength={16} autoComplete="off" placeholder="0300 1234567" />
            </Form.Item>
          </Col>
          <Col xs={24} md={12}>
            <Form.Item
              name="dateOfBirth"
              label={t('form.dateOfBirth')}
              extra={t('form.dateOfBirthHelp')}
            >
              <DatePicker
                className="w-full"
                format="D MMM YYYY"
                defaultPickerValue={latestBirthday.subtract(7, 'year')}
                disabledDate={(d) =>
                  d.isAfter(latestBirthday, 'day') || d.isBefore(dayjs('1900-01-01'))
                }
              />
            </Form.Item>
          </Col>
          <Col xs={24}>
            <Form.Item name="gender" label={t('form.gender')}>
              <Radio.Group
                optionType="button"
                options={MINGLER_GENDERS.map((g) => ({ value: g, label: t(`form.genders.${g}`) }))}
              />
            </Form.Item>
          </Col>
          <Col xs={24} md={12}>
            <Form.Item name="city" label={t('form.city')}>
              <Input maxLength={80} placeholder="Karachi" />
            </Form.Item>
          </Col>
          <Col xs={24} md={12}>
            <Form.Item name="area" label={t('form.area')}>
              <Input maxLength={80} placeholder="DHA Phase 6" />
            </Form.Item>
          </Col>
        </Row>

        <Divider titlePlacement="start" plain>
          {t('form.sections.taste')}
        </Divider>
        <Form.Item
          name="interestIds"
          label={t('form.interests')}
          extra={t('form.interestsHelp', { min: INTERESTS_MIN, max: INTERESTS_MAX })}
          rules={[
            {
              validator: (_r, value: string[] | undefined) =>
                !value ||
                value.length === 0 ||
                (value.length >= INTERESTS_MIN && value.length <= INTERESTS_MAX)
                  ? Promise.resolve()
                  : Promise.reject(
                      new Error(
                        t('form.errors.interests', { min: INTERESTS_MIN, max: INTERESTS_MAX }),
                      ),
                    ),
            },
          ]}
        >
          <Select
            mode="multiple"
            allowClear
            showSearch
            optionFilterProp="label"
            loading={interests.isFetching}
            maxCount={INTERESTS_MAX}
            placeholder={t('form.interestsPlaceholder')}
            options={interestOptions}
          />
        </Form.Item>
        <Form.Item name="restrictions" label={t('form.restrictions')}>
          <Checkbox.Group options={MINGLER_RESTRICTIONS.map((r) => ({ value: r, label: r }))} />
        </Form.Item>
        <Form.Item
          name="favouriteCuisines"
          label={t('form.cuisines')}
          extra={t('form.cuisinesHelp', { max: CUISINES_MAX })}
          rules={[
            {
              validator: (_r, value: string[] | undefined) =>
                !value || value.length <= CUISINES_MAX
                  ? Promise.resolve()
                  : Promise.reject(new Error(t('form.errors.cuisines', { max: CUISINES_MAX }))),
            },
          ]}
        >
          <Checkbox.Group options={MINGLER_CUISINES.map((c) => ({ value: c, label: c }))} />
        </Form.Item>

        <Divider titlePlacement="start" plain>
          {t('form.sections.identity')}
        </Divider>
        <Row gutter={16}>
          <Col xs={24}>
            <Form.Item name={['about', 'energyDrive']} label={t('form.energyDrive')}>
              <Radio.Group
                optionType="button"
                options={MINGLER_ENERGY_DRIVES.map((e) => ({ value: e, label: e }))}
              />
            </Form.Item>
          </Col>
          <Col xs={24} md={12}>
            <Form.Item name={['about', 'profession']} label={t('form.profession')}>
              <Input maxLength={80} />
            </Form.Item>
          </Col>
          <Col xs={24} md={12}>
            <Form.Item name={['about', 'professionIndustry']} label={t('form.professionIndustry')}>
              <Input maxLength={80} />
            </Form.Item>
          </Col>
          <Col xs={12} md={6}>
            <Form.Item name={['about', 'children']} label={t('form.children')}>
              <InputNumber min={0} max={20} precision={0} className="w-full" />
            </Form.Item>
          </Col>
          <Col xs={12} md={6}>
            <Form.Item name={['about', 'pets']} label={t('form.pets')}>
              <Input maxLength={80} placeholder="Cat" />
            </Form.Item>
          </Col>
          <Col xs={24} md={12}>
            <Form.Item name={['about', 'footballTeam']} label={t('form.footballTeam')}>
              <Input maxLength={80} />
            </Form.Item>
          </Col>
          <Col xs={24} md={12}>
            <Form.Item name={['about', 'budget']} label={t('form.budget')}>
              <Input maxLength={80} placeholder="Rs 6,000 – 8,000" />
            </Form.Item>
          </Col>
          <Col xs={24} md={12}>
            <Form.Item name={['about', 'enneagramType']} label={t('form.enneagramType')}>
              <Input maxLength={80} />
            </Form.Item>
          </Col>
        </Row>

        {(questions.data?.length ?? 0) > 0 && (
          <>
            <Divider titlePlacement="start" plain>
              {t('form.sections.preferences')}
            </Divider>
            {questions.data!.map((q) => (
              <Form.Item key={q.id} name={['preferences', q.id]} label={q.question}>
                <Select
                  allowClear
                  mode={q.type === 'MULTI_SELECT' ? 'multiple' : undefined}
                  placeholder={t(q.type === 'MULTI_SELECT' ? 'form.chooseAny' : 'form.chooseOne')}
                  options={q.options.map((o) => ({ value: o.id, label: o.text }))}
                />
              </Form.Item>
            ))}
          </>
        )}

        <Divider titlePlacement="start" plain>
          {t('form.sections.proMingler')}
        </Divider>
        <div className="flex items-start justify-between gap-4">
          <p className="m-0 text-sm text-(--color-text-muted)">{t('form.proMinglerHelp')}</p>
          <Form.Item name="isProMingler" valuePropName="checked" className="!mb-0">
            <Switch aria-label={t('form.proMingler')} />
          </Form.Item>
        </div>
      </Form>
    </Modal>
  )
}
