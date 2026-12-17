/// Default subcategory lists used across the app for expense and income entries.
library;

const List<Map<String, dynamic>> kExpenseSubcategories = [
  {'name': 'Food & Dining', 'icon': 'restaurant'},
  {'name': 'Groceries', 'icon': 'shopping_cart'},
  {'name': 'Transport', 'icon': 'directions_car'},
  {'name': 'Shopping', 'icon': 'shopping_bag'},
  {'name': 'Bills & Utilities', 'icon': 'receipt'},
  {'name': 'Rent / Housing', 'icon': 'home'},
  {'name': 'Health', 'icon': 'favorite'},
  {'name': 'Entertainment', 'icon': 'movie'},
  {'name': 'Education', 'icon': 'school'},
  {'name': 'Travel', 'icon': 'flight_takeoff'},
  {'name': 'Subscriptions', 'icon': 'subscriptions'},
  {'name': 'Personal Care', 'icon': 'self_improvement'},
  {'name': 'Family', 'icon': 'family_restroom'},
  {'name': 'Other', 'icon': 'category'},
];

/// Travel breakdown categories (spec §6: Hotel, Tickets, Food, Activities).
const List<String> kTravelSubcategories = [
  'Hotel',
  'Tickets',
  'Food',
  'Activities',
  'Transport',
  'Shopping',
  'Other',
];

const List<Map<String, dynamic>> kIncomeSubcategories = [
  {'name': 'Salary', 'icon': 'work'},
  {'name': 'Freelance', 'icon': 'laptop'},
  {'name': 'Business', 'icon': 'business'},
  {'name': 'Investment', 'icon': 'trending_up'},
  {'name': 'Gift', 'icon': 'card_giftcard'},
  {'name': 'Other Income', 'icon': 'attach_money'},
];

/// Currencies the app offers: Tunisian dinar, euro and US dollar.
const List<String> kSupportedCurrencies = ['TND', 'EUR', 'USD'];

/// Symbols, including older currencies so existing entries still display.
const Map<String, String> kCurrencySymbols = {
  'TND': 'TND',
  'EUR': '€',
  'USD': '\$',
  'GBP': '£',
  'MAD': 'MAD',
  'DZD': 'DZD',
  'SAR': 'SAR',
  'AED': 'AED',
  'JPY': '¥',
  'CNY': '¥',
};

const List<String> kRegions = [
  'Tunisia',
  'France',
  'United States',
  'United Kingdom',
  'Morocco',
  'Algeria',
  'Saudi Arabia',
  'UAE',
  'Germany',
  'Spain',
  'Italy',
  'Canada',
  'Australia',
  'Japan',
  'China',
  'Other',
];
