import { describe, it, expect } from '@ohos/hypium';
import { CartItemModel, CheckoutLineItem, ProductItem } from '../main/ets/model/MallModels';
import { PriceCalculator } from '../main/ets/model/PriceCalculator';
import { ListDataSource } from '../main/ets/viewmodel/ListDataSource';

export default function localUnitTest() {
  describe('StarMallUnitTests', () => {
    it('calculateCartSelectedSumsOnlyCheckedItems', 0, () => {
      const items: CartItemModel[] = [
        {
          id: 1,
          product_id: 2,
          product_name: '耳机',
          product_emoji: '🎧',
          bg_theme: 'lilac',
          spec_index: 0,
          spec_label: '标准版',
          unit_price: 1199,
          orig_price: 1399,
          qty: 1,
          checked: true
        },
        {
          id: 2,
          product_id: 9,
          product_name: '台灯',
          product_emoji: '💡',
          bg_theme: 'milk',
          spec_index: 0,
          spec_label: '基础款',
          unit_price: 189,
          orig_price: 259,
          qty: 2,
          checked: false
        }
      ];
      const summary = PriceCalculator.calculateCartSelected(items);
      expect(summary.subtotal).assertEqual(1199);
      expect(summary.saved).assertEqual(200);
      expect(summary.selectedQty).assertEqual(1);
    });

    it('calculateCheckoutItemsAndFormatMoney', 0, () => {
      const lines: CheckoutLineItem[] = [
        {
          product_id: 17,
          product_name: '草莓',
          product_emoji: '🍓',
          bg_theme: 'peach',
          spec_index: 0,
          spec_label: '500g',
          unit_price: 39.9,
          orig_price: 49.9,
          qty: 2
        }
      ];
      const summary = PriceCalculator.calculateCheckoutItems(lines);
      expect(summary.subtotal).assertEqual(79.8);
      expect(PriceCalculator.formatMoney(79.8)).assertEqual('79.8');
      expect(PriceCalculator.formatMoney(100.0)).assertEqual('100');
    });

    it('listDataSourceSupportsReloadAndAppend', 0, () => {
      const ds = new ListDataSource();
      const sample: ProductItem = {
        id: 1,
        cat_id: 'digital',
        cat_name: '数码家电',
        name: '手机',
        sub: '旗舰',
        price: 5999,
        orig_price: 6499,
        specs: [],
        emoji: '📱',
        bg_theme: 'lilac',
        tags: [],
        origin: '深圳',
        sold_count: 100,
        stock: 99,
        is_deal: true,
        is_favorite: false,
        review_count: 0,
        positive_rate: 98
      };
      ds.reloadData([sample]);
      expect(ds.totalCount()).assertEqual(1);
      ds.appendData([sample]);
      expect(ds.totalCount()).assertEqual(2);
    });
  });
}
