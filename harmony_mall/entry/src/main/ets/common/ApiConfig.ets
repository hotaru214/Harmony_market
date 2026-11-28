import { CommonConstants } from './CommonConstants';
import { PreferencesUtil } from './PreferencesUtil';

export class ApiConfig {
  private static baseUrl: string = CommonConstants.DEFAULT_BASE_URL;

  static load(): string {
    const saved = PreferencesUtil.getBaseUrl();
    if (saved && saved.trim().length > 0) {
      ApiConfig.baseUrl = ApiConfig.normalize(saved);
    }
    return ApiConfig.baseUrl;
  }

  static getBaseUrl(): string {
    return ApiConfig.baseUrl;
  }

  static setBaseUrl(url: string): string {
    const cleaned = ApiConfig.normalize(url);
    ApiConfig.baseUrl = cleaned;
    PreferencesUtil.setBaseUrl(cleaned);
    return cleaned;
  }

  static normalize(raw: string): string {
    let trimmed = raw.trim();
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      trimmed = `http://${trimmed}`;
    }
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.slice(0, trimmed.length - 1);
    }
    return trimmed;
  }
}
