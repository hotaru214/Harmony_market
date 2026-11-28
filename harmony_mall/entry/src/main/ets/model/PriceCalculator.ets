import { CartItemModel, CheckoutLineItem, PriceSummary } from './MallModels';

export class PriceCalculator {
  static calculateCartSelected(items: CartItemModel[]): PriceSummary {
    let subtotal: number = 0;
    let origTotal: number = 0;
    let selectedQty: number = 0;
    for (let i = 0; i < items.length; i++) {
      const item = items[i];
      if (item.checked) {
        subtotal += item.unit_price * item.qty;
        origTotal += item.orig_price * item.qty;
        selectedQty += item.qty;
      }
    }
    const roundedSub = Math.round(subtotal * 100) / 100;
    const roundedOrig = Math.round(origTotal * 100) / 100;
    const saved = Math.max(0, Math.round((roundedOrig - roundedSub) * 100) / 100);
    return {
      subtotal: roundedSub,
      origTotal: roundedOrig,
      saved: saved,
      selectedQty: selectedQty
    };
  }

  static calculateCheckoutItems(items: CheckoutLineItem[]): PriceSummary {
    let subtotal: number = 0;
    let origTotal: number = 0;
    let selectedQty: number = 0;
    for (let i = 0; i < items.length; i++) {
      const item = items[i];
      subtotal += item.unit_price * item.qty;
      origTotal += item.orig_price * item.qty;
      selectedQty += item.qty;
    }
    const roundedSub = Math.round(subtotal * 100) / 100;
    const roundedOrig = Math.round(origTotal * 100) / 100;
    const saved = Math.max(0, Math.round((roundedOrig - roundedSub) * 100) / 100);
    return {
      subtotal: roundedSub,
      origTotal: roundedOrig,
      saved: saved,
      selectedQty: selectedQty
    };
  }

  static formatMoney(value: number): string {
    const fixed = (Math.round(value * 100) / 100).toFixed(2);
    if (fixed.endsWith('.00')) {
      return fixed.slice(0, fixed.length - 3);
    }
    if (fixed.endsWith('0')) {
      return fixed.slice(0, fixed.length - 1);
    }
    return fixed;
  }
}
