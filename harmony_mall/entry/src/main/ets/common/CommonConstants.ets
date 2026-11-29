export interface FeedTabConfig {
  label: string;
  categoryQuery: string;
}

export interface DeliverySlotGroup {
  day: string;
  slots: string[];
}

export class CommonConstants {
  static readonly BRAND_NAME: string = '星选商城';
  static readonly BRAND_EN: string = 'STARMALL';
  static readonly TAG: string = 'StarMall';

  static readonly COLOR_BG_PAGE: string = '#FFF8F1';
  static readonly COLOR_CARD_BG: string = '#FFFFFF';
  static readonly COLOR_INK: string = '#141414';
  static readonly COLOR_INK2: string = '#5E5A5C';
  static readonly COLOR_INK3: string = '#A19B9E';
  static readonly COLOR_LINE: string = '#12141414';

  static readonly COLOR_PEACH: string = '#FFCDBF';
  static readonly COLOR_PEACH_LIGHT: string = '#FFE7DF';
  static readonly COLOR_LILAC: string = '#DCD0FF';
  static readonly COLOR_LILAC_LIGHT: string = '#F1ECFF';
  static readonly COLOR_MINT: string = '#BFEBD5';
  static readonly COLOR_MINT_LIGHT: string = '#E2F7EC';
  static readonly COLOR_LIME: string = '#DDF27C';
  static readonly COLOR_LIME_LIGHT: string = '#F3FBCB';
  static readonly COLOR_MILK: string = '#FFF3E4';

  static readonly REFRESH_TRIGGER_OFFSET: number = 70;
  static readonly FEED_PAGE_SIZE: number = 8;
  static readonly MAX_FEED_COUNT: number = 24;

  static readonly DEFAULT_BASE_URL: string = 'http://127.0.0.1:8000';

  static readonly FEED_TABS: FeedTabConfig[] = [
    { label: '精选推荐', categoryQuery: '' },
    { label: '手机', categoryQuery: 'phone' },
    { label: '数码家电', categoryQuery: 'digital' },
    { label: '服饰穿搭', categoryQuery: 'fashion' },
    { label: '居家生活', categoryQuery: 'home' },
    { label: '美妆个护', categoryQuery: 'beauty' },
    { label: '食品运动', categoryQuery: 'food,sports' }
  ];

  static readonly DELIVERY_GROUPS: DeliverySlotGroup[] = [
    { day: '今天', slots: ['极速发出 · 预计明日达', '18:00-20:00 · 晚间配送', '20:00-22:00 · 夜间配送'] },
    { day: '明天', slots: ['09:00-12:00 · 上午达', '14:00-18:00 · 下午达', '18:00-21:00 · 晚间达'] }
  ];

  static getThemeBg(theme: string): string {
    switch (theme) {
      case 'peach':
        return CommonConstants.COLOR_PEACH_LIGHT;
      case 'mint':
        return CommonConstants.COLOR_MINT_LIGHT;
      case 'lime':
        return CommonConstants.COLOR_LIME_LIGHT;
      case 'milk':
        return CommonConstants.COLOR_MILK;
      default:
        return CommonConstants.COLOR_LILAC_LIGHT;
    }
  }

  static getThemeAccentBg(theme: string): string {
    switch (theme) {
      case 'peach':
        return CommonConstants.COLOR_PEACH;
      case 'mint':
        return CommonConstants.COLOR_MINT;
      case 'lime':
        return CommonConstants.COLOR_LIME;
      case 'milk':
        return CommonConstants.COLOR_MILK;
      default:
        return CommonConstants.COLOR_LILAC;
    }
  }

  static getTagBg(index: number): string {
    const mod = index % 4;
    if (mod === 0) {
      return CommonConstants.COLOR_LIME_LIGHT;
    }
    if (mod === 1) {
      return CommonConstants.COLOR_PEACH_LIGHT;
    }
    if (mod === 2) {
      return CommonConstants.COLOR_LILAC_LIGHT;
    }
    return CommonConstants.COLOR_MINT_LIGHT;
  }

  static getTagText(index: number): string {
    const mod = index % 4;
    if (mod === 0) {
      return '#4D5A12';
    }
    if (mod === 1) {
      return '#8A4433';
    }
    if (mod === 2) {
      return '#54459A';
    }
    return '#2C6B4C';
  }

  static getOrderStatusText(status: string): string {
    switch (status) {
      case 'unpaid':
        return '待付款';
      case 'pending':
        return '待发货';
      case 'delivering':
        return '配送中';
      case 'done':
        return '已完成';
      case 'cancelled':
        return '已取消';
      default:
        return status;
    }
  }
}
