import { render, screen, waitFor } from '@testing-library/react'
import userEvent from '@testing-library/user-event'

import { OtpDialog } from './OtpDialog'

function setup(onVerify: (code: string) => Promise<string>) {
  const onVerified = vi.fn()
  render(
    <OtpDialog<string>
      open
      onOpenChange={() => {}}
      destination="+91 ••••••3210"
      onVerify={onVerify}
      onResend={async () => {}}
      onVerified={onVerified}
    />,
  )
  return { onVerified, input: screen.getByRole('textbox') }
}

describe('OtpDialog', () => {
  it('verifies as soon as six digits are entered', async () => {
    const onVerify = vi.fn(async () => 'ok')
    const { onVerified, input } = setup(onVerify)
    await userEvent.type(input, '12a3456')
    await waitFor(() => expect(onVerified).toHaveBeenCalledWith('ok'))
    expect(onVerify).toHaveBeenCalledWith('123456')
  })

  it('shows the error and clears the code when the OTP is wrong', async () => {
    const { onVerified, input } = setup(async () => {
      throw new Error('Incorrect OTP')
    })
    await userEvent.type(input, '000000')
    expect(await screen.findByText('Incorrect OTP')).toBeInTheDocument()
    expect(input).toHaveValue('')
    expect(onVerified).not.toHaveBeenCalled()
  })

  it('counts down before the code can be resent', () => {
    setup(async () => 'ok')
    expect(screen.getByRole('button', { name: /resend/i })).toBeDisabled()
  })
})
