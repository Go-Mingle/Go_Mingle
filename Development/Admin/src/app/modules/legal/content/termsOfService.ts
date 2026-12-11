import type { LegalDocument } from '../legalTypes'
import { LEGAL_CONTACT_EMAIL } from '../legalTypes'

const MAIL = `[${LEGAL_CONTACT_EMAIL}](mailto:${LEGAL_CONTACT_EMAIL})`

export const TERMS_OF_SERVICE: LegalDocument = {
  title: 'GoMingle Terms of Service',
  summary:
    'The rules for using GoMingle: booking seats at Interest Tables, paying and cancelling, behaving well at the table, and listing a restaurant as a Partner.',
  updated: '11 December 2026',
  updatedIso: '2026-12-11',
  sections: [
    {
      id: 'agreement',
      title: 'About these terms',
      blocks: [
        {
          kind: 'p',
          text: 'These terms are an agreement between you and the GoMingle project team in Karachi, Pakistan ("GoMingle", "we", "us"). They apply when you use the GoMingle Mingler app, the Partner Portal or any GoMingle website. By creating an account or using GoMingle you agree to them. If you do not agree, please do not use GoMingle.',
        },
        {
          kind: 'p',
          text: 'Our [Privacy Policy](https://gomingle-admin.vercel.app/privacy) explains how we handle your information and is part of these terms.',
        },
        {
          kind: 'callout',
          title: 'GoMingle is in a pilot phase',
          text: 'GoMingle is currently a pilot used by a small group of testers. Payments run in test mode and no real money is charged. Features may change, pause or stop while we test.',
        },
      ],
    },
    {
      id: 'service',
      title: 'What GoMingle is',
      blocks: [
        {
          kind: 'p',
          text: 'GoMingle helps people meet over food. Restaurants host Interest Tables: a meal on a set date and time, built around a shared interest, with a fixed number of seats. Minglers find tables they like, book a seat and pay in advance. Some tables are hosted by a ProMingler, a member chosen by GoMingle to lead the conversation.',
        },
        {
          kind: 'p',
          text: 'GoMingle connects Minglers and restaurants. The restaurant, not GoMingle, prepares and serves the food and is responsible for its quality, hygiene and safety.',
        },
      ],
    },
    {
      id: 'accounts',
      title: 'Your account',
      blocks: [
        {
          kind: 'list',
          items: [
            'You must be 18 or older to use GoMingle.',
            'Give true information, including your name, date of birth and gender, and keep it up to date.',
            'You can sign in with your mobile number and a one-time code, or with Google. Keep access to your phone, email and Google account secure, and do not share your account with anyone.',
            'Tell us straight away at ' +
              MAIL +
              ' if you think someone else is using your account.',
            'You can delete your account at any time. See the Privacy Policy for how deletion works.',
          ],
        },
      ],
    },
    {
      id: 'bookings-payments',
      title: 'Bookings and payments',
      blocks: [
        {
          kind: 'list',
          items: [
            'When you book a seat, you pay the full price for that seat in advance. The price is shown before you pay.',
            'Your payment is processed by our payment partner, Safepay. GoMingle holds the money and does not pay it to the restaurant until after the table has taken place.',
            'A booking is confirmed 24 hours before the table starts. We tell you when your booking is confirmed.',
            'You cannot book two tables that overlap in time.',
            'Prices are in Pakistani rupees and include any amounts shown at checkout. There are no hidden charges.',
          ],
        },
      ],
    },
    {
      id: 'cancellations-refunds',
      title: 'Cancellations and refunds',
      blocks: [
        {
          kind: 'callout',
          title: 'Our refund policy in short',
          text: 'Cancel for free until your booking is confirmed, 24 hours before the table starts, and you get your full payment back. After confirmation you cannot cancel, and missed bookings are not refunded. If the restaurant or GoMingle cancels, you always get a full refund.',
        },
        {
          kind: 'list',
          items: [
            'Before confirmation: cancel in the app under My Bookings. Nothing is charged and you get the full amount back.',
            'After confirmation: the booking can no longer be cancelled, and there is no refund if you do not attend.',
            'If the restaurant cancels the table, the table cannot go ahead, or the service you paid for is not provided, you get a full refund.',
            'Refunds go back to the card you paid with. The time it takes to appear depends on your bank.',
            'Nothing in these terms takes away rights you have under consumer protection law in Pakistan.',
          ],
        },
      ],
    },
    {
      id: 'conduct',
      title: 'Behaviour at the table and in the app',
      blocks: [
        {
          kind: 'p',
          text: 'GoMingle works because people treat each other with respect. You agree not to:',
        },
        {
          kind: 'list',
          items: [
            'Harass, threaten, insult or discriminate against other Minglers, ProMinglers or restaurant staff.',
            "Use GoMingle to sell things, recruit, spam or collect other people's contact details without their agreement.",
            'Post false, offensive or illegal content, or reviews of a table you did not attend.',
            'Pretend to be someone else, or create more than one account.',
            'Misuse the platform: break its security, copy its data, or interfere with how it works.',
          ],
        },
        {
          kind: 'p',
          text: 'You meet other people at your own judgement. GoMingle does not run background checks on Minglers. Meet only at the restaurant, and tell us about anyone who makes you feel unsafe. In an emergency, contact the police (15) first.',
        },
        {
          kind: 'p',
          text: 'We may remove content, suspend or close an account that breaks these rules. Where we can, we will tell you why.',
        },
      ],
    },
    {
      id: 'reviews-content',
      title: 'Reviews, photos and content',
      blocks: [
        {
          kind: 'p',
          text: 'You keep ownership of the reviews and photos you post. You give GoMingle permission to show them in the app and on GoMingle websites so other people can see them. Reviews must be honest and about a table you attended.',
        },
        {
          kind: 'p',
          text: 'The GoMingle name, logo, app and websites belong to GoMingle. You may not copy or reuse them without our permission.',
        },
      ],
    },
    {
      id: 'rewards',
      title: 'Loyalty points and referrals',
      blocks: [
        {
          kind: 'p',
          text: 'You may earn loyalty points for bookings and for referring friends. Points have no cash value, cannot be sold or transferred, and may change or expire under the rules shown in the app. We may cancel points earned through misuse.',
        },
      ],
    },
    {
      id: 'partners',
      title: 'Terms for restaurant Partners',
      blocks: [
        {
          kind: 'list',
          items: [
            'You must be authorised to act for the restaurant and hold the licences and permits it needs to operate.',
            'You share your available days, times and table capacity through the Partner Portal. A GoMingle admin reviews and accepts them before tables go live.',
            'You are responsible for the food, service, hygiene and safety at your restaurant, and for honouring every confirmed booking.',
            'GoMingle charges a commission on each confirmed booking. The rate depends on your restaurant category and is shown to you before it applies. Rate changes apply only to new bookings.',
            'We pay you for completed bookings, after our commission, in one payment for all your held bookings, monthly or every 15 days. Payouts are made manually to the details you give us.',
            'Keep guest information private and use it only to host GoMingle bookings.',
          ],
        },
      ],
    },
    {
      id: 'availability-liability',
      title: 'Availability and our responsibility',
      blocks: [
        {
          kind: 'p',
          text: 'We work to keep GoMingle running and accurate, but it may sometimes be unavailable or contain mistakes. The service is provided as it is, especially during the pilot.',
        },
        {
          kind: 'p',
          text: 'As far as the law allows, GoMingle is not responsible for the food or service at a restaurant, for the behaviour of other users, or for indirect losses. If GoMingle is responsible for a loss, our responsibility is limited to the amount you paid for the booking concerned. Nothing in these terms limits any responsibility that cannot be limited by law.',
        },
      ],
    },
    {
      id: 'changes-ending',
      title: 'Changes and ending these terms',
      blocks: [
        {
          kind: 'p',
          text: 'We may update these terms as GoMingle changes. We will update the date at the top and, for important changes, tell you in the app or by email before they apply. If you keep using GoMingle after that, the new terms apply. You can stop using GoMingle and delete your account at any time.',
        },
      ],
    },
    {
      id: 'law-contact',
      title: 'Governing law and contact',
      blocks: [
        {
          kind: 'p',
          text: `These terms are governed by the laws of Pakistan, and the courts at Karachi will deal with any dispute. This does not take away any right you have to bring a claim under the consumer protection law that applies to you. Please contact us first at ${MAIL} so we can try to sort out the problem; we aim to reply within 15 days.`,
        },
      ],
    },
  ],
}
