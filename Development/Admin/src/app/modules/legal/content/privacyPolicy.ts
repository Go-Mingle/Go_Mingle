import type { LegalDocument } from '../legalTypes'
import { LEGAL_CONTACT_EMAIL } from '../legalTypes'

const MAIL = `[${LEGAL_CONTACT_EMAIL}](mailto:${LEGAL_CONTACT_EMAIL})`

export const PRIVACY_POLICY: LegalDocument = {
  title: 'GoMingle Privacy Policy',
  summary:
    'What information GoMingle collects when you use the Mingler app, the Partner Portal or the Admin Panel, why we need it, who we share it with, and the choices you have.',
  updated: '11 December 2026',
  updatedIso: '2026-12-11',
  sections: [
    {
      id: 'who-we-are',
      title: 'Who we are',
      blocks: [
        {
          kind: 'p',
          text: 'GoMingle is a social dining platform. People ("Minglers") discover Interest Tables, which are meals at partner restaurants built around a shared interest, book a seat and meet new people over breakfast, brunch, lunch or dinner. Restaurants ("Partners") list their tables through the GoMingle Partner Portal, and the GoMingle team runs the platform through the Admin Panel.',
        },
        {
          kind: 'p',
          text: `GoMingle is run by the GoMingle project team in Karachi, Pakistan. In this policy "GoMingle", "we" and "us" mean that team. You can reach us at any time at ${MAIL}.`,
        },
        {
          kind: 'callout',
          title: 'GoMingle is in a pilot phase',
          text: "GoMingle is currently a pilot used by a small group of testers. Payments run in our payment partner's test mode, so no real money is charged. This policy describes how we handle information both now and once the service opens more widely.",
        },
      ],
    },
    {
      id: 'information-we-collect',
      title: 'Information we collect',
      blocks: [
        { kind: 'p', text: 'From Minglers (the mobile app):' },
        {
          kind: 'list',
          items: [
            'Account details: mobile number, email address (optional), full name, date of birth (to confirm you are 18 or older) and gender.',
            'Profile and preferences you choose to add: profile photo, interests, eating preferences and restrictions, favourite cuisines, profession, job title and answers to optional identity questions.',
            'Location: your device location, only if you allow it, to show Interest Tables near you. You can turn this off in your phone settings at any time.',
            'Bookings and activity: tables you join or cancel, reviews and photos you post, loyalty points and referrals.',
            'Payments: the amount, status and a reference for each payment. Card details are entered with, and handled by, our payment partner Safepay. GoMingle does not see or store your full card number.',
            'Device information: a push notification token if you allow notifications, and basic technical data needed to run and secure the app.',
          ],
        },
        { kind: 'p', text: 'From Partners (restaurants, through the Partner Portal):' },
        {
          kind: 'list',
          items: [
            'Business details: restaurant name, address, cuisine, photos, menus, opening days and times, table capacity and amenities.',
            'Contact details for the people who manage the account: name, email address and phone number.',
            'Payout details you give us so we can pay you for confirmed bookings.',
            'Your Google account name, email address and profile picture, if you choose "Sign in with Google" (see section 3).',
          ],
        },
        {
          kind: 'p',
          text: 'From GoMingle team members (the Admin Panel): name, work email address and sign-in records, including two-step sign-in settings and active sessions.',
        },
      ],
    },
    {
      id: 'google-sign-in',
      title: 'Sign in with Google',
      blocks: [
        {
          kind: 'p',
          text: 'You can sign in to GoMingle with your Google account. When you do, Google shares only basic profile information with us: your name, email address, profile picture and a Google account ID. We do not ask for access to your Gmail, Drive, contacts, calendar or any other Google data, and we never see your Google password.',
        },
        {
          kind: 'list',
          items: [
            'How we use it: only to create your GoMingle account, sign you in and show your name and picture in your account.',
            'Who we share it with: no one, except the service providers listed in section 6 that store and run GoMingle for us, or where the law requires it.',
            'How we protect it: it is sent over encrypted connections (HTTPS) and stored in our access-controlled database.',
            'How long we keep it: for as long as your account is open. When your account is deleted, it is deleted too (see section 8).',
            'What we never do with it: sell it, use it for advertising or retargeting, share it with data brokers, use it for credit or lending decisions, or use it to train general artificial intelligence models.',
          ],
        },
        {
          kind: 'p',
          text: "GoMingle's use of information received from Google APIs follows the [Google API Services User Data Policy](https://developers.google.com/terms/api-services-user-data-policy), including its Limited Use requirements. You can remove GoMingle's access to your Google account at any time from your [Google Account permissions page](https://myaccount.google.com/permissions).",
        },
      ],
    },
    {
      id: 'how-we-use-information',
      title: 'How we use your information',
      blocks: [
        {
          kind: 'list',
          items: [
            'To create and secure your account, including sending one-time sign-in codes.',
            'To show you Interest Tables that match your interests and location, and to seat you at tables.',
            'To take payments, hold them until the booking is confirmed, handle refunds and pay restaurants for confirmed bookings.',
            'To send booking confirmations, reminders and service messages by email, SMS or push notification. You can turn push notifications off at any time.',
            'To show your public profile (photo, name, interests, profession and age) to other Minglers at the same table, and to show restaurants the guest details they need to host you.',
            'To review partner applications, run loyalty rewards, answer support requests and keep the platform safe, including preventing fraud and misuse.',
            'To understand and fix problems, using error reports and usage statistics.',
          ],
        },
        {
          kind: 'p',
          text: 'We use your information only for these purposes. We do not sell personal information and we do not use it for third-party advertising.',
        },
      ],
    },
    {
      id: 'what-others-see',
      title: 'What other people can see',
      blocks: [
        {
          kind: 'p',
          text: 'When you join a table, other Minglers at that table can see your public profile: photo, first name, gender, interests, profession, job title and age. We show your age, not your full date of birth. Your phone number, email address and payment information are never shown to other Minglers.',
        },
        {
          kind: 'p',
          text: 'The restaurant hosting your table sees your name and booking details so it can seat you. Reviews you post are shown publicly with your name and photo.',
        },
      ],
    },
    {
      id: 'sharing',
      title: 'Who we share information with',
      blocks: [
        {
          kind: 'p',
          text: 'We share information only with the services that run GoMingle for us. Each one may use it only to provide its service to us.',
        },
        {
          kind: 'list',
          items: [
            'Vercel: hosts our websites and servers.',
            'Neon: our database provider, which stores account and booking data.',
            'Safepay: processes card payments and refunds.',
            'Our email provider (currently Mailtrap): sends sign-in codes and booking emails.',
            'Google: provides "Sign in with Google" and, through Firebase, push notifications.',
            'Amazon Web Services: sign-in and file storage for some features.',
            'Sentry: collects error reports so we can fix problems.',
          ],
        },
        {
          kind: 'p',
          text: 'We may also share information if the law requires it, to protect people from harm or fraud, or if GoMingle is reorganised or transferred. In that case we would tell you first. Some of these providers store data outside Pakistan, and we choose providers that protect it to a recognised standard.',
        },
      ],
    },
    {
      id: 'security',
      title: 'How we protect your information',
      blocks: [
        {
          kind: 'list',
          items: [
            'All connections to GoMingle use HTTPS encryption.',
            'Only the GoMingle team members who need information for their work can see it, through role-based access in the Admin Panel. Admin accounts are protected with two-step sign-in.',
            'Card details are handled by Safepay, not stored by GoMingle.',
            'If a security problem put your information at risk, we would tell you and take steps to limit the harm.',
          ],
        },
        {
          kind: 'p',
          text: 'No online service can be completely secure, but we work to protect your information and review our safeguards regularly.',
        },
      ],
    },
    {
      id: 'retention-deletion',
      title: 'How long we keep information and how to delete it',
      blocks: [
        {
          kind: 'p',
          text: 'We keep your information for as long as your account is open. You can delete your Mingler account in the app under Profile → View Profile → Delete Account. Your account is then deactivated, and you have 30 days to change your mind by signing in again. After 30 days, your account and personal information are permanently deleted.',
        },
        {
          kind: 'p',
          text: `You can also ask for deletion without the app, for a Mingler or Partner account, by emailing ${MAIL} from the email address or with the phone number on your account. We will confirm within 30 days.`,
        },
        {
          kind: 'p',
          text: 'Some records are kept after deletion when the law or accounting rules require it, such as payment and payout records for completed bookings. These are kept only as long as needed and are not used for anything else. Reviews you posted are removed or shown without your name.',
        },
      ],
    },
    {
      id: 'your-choices',
      title: 'Your choices and rights',
      blocks: [
        {
          kind: 'list',
          items: [
            'See and correct your information in your profile, or ask us for a copy of it.',
            'Delete your account (see section 8).',
            'Turn location and push notifications on or off in your phone settings.',
            'Withdraw your consent to optional information, such as identity questions, by removing it from your profile.',
            'Remove GoMingle from your Google account at any time.',
            `Contact us with a question or complaint at ${MAIL}. We aim to reply within 15 days.`,
          ],
        },
      ],
    },
    {
      id: 'age',
      title: 'Age limit',
      blocks: [
        {
          kind: 'p',
          text: 'GoMingle is only for people aged 18 or older. We ask for your date of birth when you sign up and do not let anyone younger create an account. If we learn that someone under 18 has an account, we delete it.',
        },
      ],
    },
    {
      id: 'changes',
      title: 'Changes to this policy',
      blocks: [
        {
          kind: 'p',
          text: 'We may update this policy as GoMingle changes. We will update the date at the top of the page and, for important changes, tell you in the app or by email before they apply.',
        },
      ],
    },
    {
      id: 'contact',
      title: 'Contact us',
      blocks: [
        {
          kind: 'p',
          text: `Questions about this policy or your information: ${MAIL}. GoMingle project team, Karachi, Pakistan. Our [Terms of Service](https://gomingle-admin.vercel.app/terms) explain the rules for using GoMingle.`,
        },
      ],
    },
  ],
}
