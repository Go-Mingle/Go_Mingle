import { describe, it, expect, vi } from 'vitest'
import { http, HttpResponse } from 'msw'
import { Route, Routes } from 'react-router-dom'
import { screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import * as antd from 'antd'
import { server } from '../../../../mocks/server'
import { renderWithProviders } from '../../../../test-utils/renderWithProviders'
import { MinglersPage } from '../MinglersPage'
import { MinglerDetailPage } from '../MinglerDetailPage'
import { MinglerFormModal } from '../components/MinglerFormModal'
import type { MinglerProfileInput } from '../types'

vi.setConfig({ testTimeout: 30000 })

const renderApp = (route: string) =>
  renderWithProviders(
    <Routes>
      <Route path="/minglers" element={<MinglersPage />} />
      <Route path="/minglers/:id" element={<MinglerDetailPage />} />
    </Routes>,
    { route },
  )

const fillAccount = async (
  user: ReturnType<typeof userEvent.setup>,
  dialog: HTMLElement,
  values: { name: string; email: string; phone: string },
) => {
  await user.type(within(dialog).getByLabelText(/Full name/), values.name)
  await user.type(within(dialog).getByLabelText(/^Email/), values.email)
  await user.type(within(dialog).getByLabelText(/Mobile number/), values.phone)
}

describe('MinglerFormModal', () => {
  const renderForm = (initial?: MinglerProfileInput) => {
    const onSubmit = vi.fn()
    renderWithProviders(
      <MinglerFormModal
        open
        initial={initial}
        loading={false}
        error={null}
        onCancel={vi.fn()}
        onSubmit={onSubmit}
      />,
    )
    return onSubmit
  }

  it("asks what the Mingler app's onboarding and profile ask", async () => {
    renderForm()
    const dialog = await screen.findByRole('dialog')
    expect(within(dialog).getByText('Add a Mingler')).toBeInTheDocument()
    for (const label of [
      'Full name',
      'Email',
      'Mobile number',
      'Date of birth',
      'Gender',
      'City',
      'Area',
      'Interests',
      'Culinary restrictions',
      'Favourite cuisines',
      'What drives your energy?',
      'Profession',
      'Profession industry',
      'Favourite football team',
      'Budget to spend',
      'Enneagram type',
    ]) {
      expect(within(dialog).getAllByText(label).length).toBeGreaterThan(0)
    }
    for (const option of [
      'Male',
      'Female',
      'Prefer not to say',
      'Halal',
      'No beef',
      'Korean',
      'Introvert',
      'Extrovert',
    ]) {
      expect(within(dialog).getByText(option)).toBeInTheDocument()
    }
    expect(within(dialog).getByRole('switch', { name: 'Pro Mingler' })).toBeInTheDocument()
    // The eating-preference questions come from the catalogue.
    expect(await within(dialog).findByText('Eating preferences')).toBeInTheDocument()
  })

  it('checks the name, email and Pakistani mobile number', async () => {
    const user = userEvent.setup()
    const onSubmit = renderForm()
    const dialog = await screen.findByRole('dialog')
    await fillAccount(user, dialog, { name: 'S4na', email: 'not-an-email', phone: '12345' })
    await user.click(within(dialog).getByRole('button', { name: 'Add Mingler' }))
    expect(
      await within(dialog).findByText('Use letters, spaces, dots, apostrophes and hyphens only.'),
    ).toBeInTheDocument()
    expect(await within(dialog).findByText('Enter a valid email address.')).toBeInTheDocument()
    expect(
      await within(dialog).findByText('Enter a Pakistani mobile number, e.g. 0300 1234567.'),
    ).toBeInTheDocument()
    expect(onSubmit).not.toHaveBeenCalled()
  })

  it('allows at most 3 favourite cuisines', async () => {
    const user = userEvent.setup()
    const onSubmit = renderForm()
    const dialog = await screen.findByRole('dialog')
    await fillAccount(user, dialog, {
      name: 'Sana Ali',
      email: 'sana.ali@example.com',
      phone: '03001234567',
    })
    for (const c of ['Pakistani', 'Thai', 'French', 'Korean'])
      await user.click(within(dialog).getByText(c))
    await user.click(within(dialog).getByRole('button', { name: 'Add Mingler' }))
    expect(await within(dialog).findByText('Choose up to 3 cuisines.')).toBeInTheDocument()
    expect(onSubmit).not.toHaveBeenCalled()
  })

  it('sends a tidy record, Pro Mingler included', async () => {
    const user = userEvent.setup()
    const onSubmit = renderForm()
    const dialog = await screen.findByRole('dialog')
    await fillAccount(user, dialog, {
      name: '  Sana Ali ',
      email: 'sana.ali@example.com',
      phone: '0300 1234567',
    })
    await user.click(within(dialog).getByText('Female'))
    await user.click(within(dialog).getByText('Halal'))
    await user.click(within(dialog).getByText('Thai'))
    await user.click(within(dialog).getByText('Introvert'))
    await user.type(within(dialog).getByLabelText(/^Profession(?! industry)/), 'Architect')
    await user.click(within(dialog).getByRole('switch', { name: 'Pro Mingler' }))
    await user.click(within(dialog).getByRole('button', { name: 'Add Mingler' }))
    await waitFor(() => expect(onSubmit).toHaveBeenCalled())
    expect(onSubmit.mock.calls[0][0]).toMatchObject({
      fullName: 'Sana Ali',
      email: 'sana.ali@example.com',
      phone: '0300 1234567',
      gender: 'FEMALE',
      restrictions: ['Halal'],
      favouriteCuisines: ['Thai'],
      about: { energyDrive: 'Introvert', profession: 'Architect' },
      isProMingler: true,
      dateOfBirth: null,
    })
  })

  it('starts from the saved record when editing', async () => {
    renderForm({
      fullName: 'Hira Shah',
      email: 'hira@example.com',
      phone: '+923211234567',
      favouriteCuisines: ['Italian'],
      isProMingler: true,
    })
    const dialog = await screen.findByRole('dialog')
    expect(within(dialog).getByText('Edit Mingler')).toBeInTheDocument()
    expect(within(dialog).getByLabelText(/Full name/)).toHaveValue('Hira Shah')
    expect(within(dialog).getByRole('checkbox', { name: 'Italian' })).toBeChecked()
    expect(within(dialog).getByRole('switch', { name: 'Pro Mingler' })).toBeChecked()
    expect(within(dialog).getByRole('button', { name: 'Save changes' })).toBeInTheDocument()
  })
})

describe('Mingler CRUD in the Admin Panel', () => {
  it('adds a Mingler from the list and opens their page', async () => {
    const user = userEvent.setup()
    renderApp('/minglers')
    await user.click(await screen.findByRole('button', { name: /Add Mingler/ }))
    const dialog = await screen.findByRole('dialog')
    await fillAccount(user, dialog, {
      name: 'Zoya Rahman',
      email: 'zoya@example.com',
      phone: '03331234567',
    })
    await user.click(within(dialog).getByRole('button', { name: 'Add Mingler' }))
    expect(await screen.findByRole('heading', { name: /Zoya Rahman/ })).toBeInTheDocument()
  })

  it("shows the server's message on the field when the email is taken", async () => {
    const user = userEvent.setup()
    renderApp('/minglers')
    await user.click(await screen.findByRole('button', { name: /Add Mingler/ }))
    const dialog = await screen.findByRole('dialog')
    await fillAccount(user, dialog, {
      name: 'Sana Copy',
      email: 'sana.khan@gmail.com',
      phone: '03451234567',
    })
    await user.click(within(dialog).getByRole('button', { name: 'Add Mingler' }))
    expect(
      await within(dialog).findByText('Another Mingler already uses this email.'),
    ).toBeInTheDocument()
  })

  it('edits a Mingler from their page', async () => {
    const user = userEvent.setup()
    renderApp('/minglers/m2')
    await user.click(await screen.findByRole('button', { name: /Edit/ }))
    const dialog = await screen.findByRole('dialog')
    const name = within(dialog).getByLabelText(/Full name/)
    await user.clear(name)
    await user.type(name, 'Danish A Khan')
    await user.click(within(dialog).getByRole('button', { name: 'Save changes' }))
    expect(await screen.findByText('Danish A Khan was updated.')).toBeInTheDocument()
  })

  it('deletes a Mingler after confirming, and goes back to the list', async () => {
    const user = userEvent.setup()
    renderApp('/minglers/m3')
    await user.click(await screen.findByRole('button', { name: /Delete/ }))
    const dialog = await screen.findByRole('dialog')
    expect(
      within(dialog).getByText(
        'Their account and profile are removed. Past bookings keep their name for the records.',
      ),
    ).toBeInTheDocument()
    const success = vi.spyOn(antd.message, 'success')
    await user.click(within(dialog).getByRole('button', { name: 'Delete' }))
    await waitFor(() => expect(success).toHaveBeenCalledWith(expect.stringMatching(/was deleted/)))
    expect(await screen.findByRole('button', { name: /Add Mingler/ })).toBeInTheDocument()
  })

  it('keeps the delete dialog open when it fails', async () => {
    server.use(
      http.delete('*/api/v1/minglers/:id', () =>
        HttpResponse.json(
          { success: false, error: { code: 'ERR', message: 'Could not delete.' } },
          { status: 500 },
        ),
      ),
    )
    const user = userEvent.setup()
    renderApp('/minglers/m4')
    await user.click(await screen.findByRole('button', { name: /Delete/ }))
    const dialog = await screen.findByRole('dialog')
    await user.click(within(dialog).getByRole('button', { name: 'Delete' }))
    expect(await screen.findByText('Could not delete.')).toBeInTheDocument()
    expect(screen.getByRole('dialog')).toBeInTheDocument()
  })
})
