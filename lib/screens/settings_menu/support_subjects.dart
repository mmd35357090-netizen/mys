import 'package:flutter/material.dart';

/// Topics shown in Help. The key is saved with the request, the label is what the user sees.
const Map<String, String> kSupportSubjects = {
  'account': 'Account & login',
  'order': 'My order (buying)',
  'delivery': 'Delivery & tracking',
  'refund': 'Refund / dispute',
  'seller': 'Selling & my products',
  'verification': 'Seller account & verification',
  'ads': 'Ads & promotion',
  'payment': 'Payment, wallet & coins',
  'deposit': 'Deposit / withdraw',
  'subscription': 'Subscription & VIP',
  'event': 'Events & tickets',
  'dating': 'Dating',
  'chat_call': 'Chat & calls',
  'content': 'Posts, reels & stories',
  'report': 'Report a user or content',
  'bug': 'App problem / bug',
  'suggestion': 'Suggestion',
  'other': 'Other',
};

const Map<String, IconData> kSupportIcons = {
  'account': Icons.manage_accounts_outlined,
  'order': Icons.shopping_bag_outlined,
  'delivery': Icons.local_shipping_outlined,
  'refund': Icons.assignment_return_outlined,
  'seller': Icons.storefront_outlined,
  'verification': Icons.verified_user_outlined,
  'ads': Icons.campaign_outlined,
  'payment': Icons.account_balance_wallet_outlined,
  'deposit': Icons.currency_exchange,
  'subscription': Icons.workspace_premium_outlined,
  'event': Icons.confirmation_number_outlined,
  'dating': Icons.favorite_border,
  'chat_call': Icons.chat_bubble_outline,
  'content': Icons.photo_library_outlined,
  'report': Icons.flag_outlined,
  'bug': Icons.bug_report_outlined,
  'suggestion': Icons.lightbulb_outline,
  'other': Icons.help_outline,
};

/// A short tip shown under the topic: what to write so the team can help faster.
const Map<String, String> kSupportHints = {
  'order': 'Write the order number (for example #123) and what went wrong.',
  'delivery': 'Write the order number and where the parcel is stuck.',
  'refund': 'Write the order number and why you want a refund or want to open a dispute.',
  'seller': 'Tell us which product (name or number) you need help with.',
  'verification': 'Tell us what you see in the Seller account screen and which country you sell from.',
  'ads': 'Tell us the product name and what you see in Ads Manager.',
  'payment': 'Write the amount and the date of the payment.',
  'deposit': 'Write the amount, method and date of the deposit or withdrawal.',
  'report': 'Write the username or link of the user or content.',
  'bug': 'Tell us the screen where it happens and what you pressed.',
};

String supportSubjectLabel(String? key) => kSupportSubjects[key] ?? (key == null || key.isEmpty ? 'General' : key);
IconData supportSubjectIcon(String? key) => kSupportIcons[key] ?? Icons.help_outline;
