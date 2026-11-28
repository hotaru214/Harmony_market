import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { CommonConstants } from './CommonConstants';

const PREF_NAME: string = 'starmall_prefs';
const KEY_TOKEN: string = 'auth_token';
const KEY_USER_JSON: string = 'user_json';
const KEY_BASE_URL: string = 'api_base_url';
const KEY_SEARCH_HISTORY: string = 'search_history';
const KEY_SELECTED_ADDR_ID: string = 'selected_addr_id';

export class PreferencesUtil {
  private static pref: preferences.Preferences | null = null;

  static init(context: common.UIAbilityContext): void {
    try {
      PreferencesUtil.pref = preferences.getPreferencesSync(context, { name: PREF_NAME });
    } catch (err) {
      hilog.error(0x0001, CommonConstants.TAG, 'Preferences init error: %{public}s', JSON.stringify(err));
    }
  }

  private static getString(key: string, fallback: string): string {
    if (!PreferencesUtil.pref) {
      return fallback;
    }
    try {
      return PreferencesUtil.pref.getSync(key, fallback) as string;
    } catch (err) {
      return fallback;
    }
  }

  private static putString(key: string, value: string): void {
    if (!PreferencesUtil.pref) {
      return;
    }
    try {
      PreferencesUtil.pref.putSync(key, value);
      PreferencesUtil.pref.flush();
    } catch (err) {
      hilog.error(0x0001, CommonConstants.TAG, 'Preferences put error: %{public}s', JSON.stringify(err));
    }
  }

  static getToken(): string {
    return PreferencesUtil.getString(KEY_TOKEN, '');
  }

  static setToken(token: string): void {
    PreferencesUtil.putString(KEY_TOKEN, token);
  }

  static getUserJson(): string {
    return PreferencesUtil.getString(KEY_USER_JSON, '');
  }

  static setUserJson(userJson: string): void {
    PreferencesUtil.putString(KEY_USER_JSON, userJson);
  }

  static getBaseUrl(): string {
    return PreferencesUtil.getString(KEY_BASE_URL, CommonConstants.DEFAULT_BASE_URL);
  }

  static setBaseUrl(url: string): void {
    PreferencesUtil.putString(KEY_BASE_URL, url);
  }

  static getSearchHistory(): string[] {
    const raw = PreferencesUtil.getString(KEY_SEARCH_HISTORY, '');
    if (!raw) {
      return ['Mate 80', '机械键盘', '护眼台灯', '瑜伽垫'];
    }
    try {
      const parsed = JSON.parse(raw) as string[];
      if (Array.isArray(parsed)) {
        return parsed;
      }
    } catch (err) {
      // Fallback on malformed JSON
    }
    return ['Mate 80', '机械键盘', '护眼台灯', '瑜伽垫'];
  }

  static setSearchHistory(history: string[]): void {
    PreferencesUtil.putString(KEY_SEARCH_HISTORY, JSON.stringify(history));
  }

  static getSelectedAddrId(): number {
    if (!PreferencesUtil.pref) {
      return 0;
    }
    try {
      return PreferencesUtil.pref.getSync(KEY_SELECTED_ADDR_ID, 0) as number;
    } catch (err) {
      return 0;
    }
  }

  static setSelectedAddrId(id: number): void {
    if (!PreferencesUtil.pref) {
      return;
    }
    try {
      PreferencesUtil.pref.putSync(KEY_SELECTED_ADDR_ID, id);
      PreferencesUtil.pref.flush();
    } catch (err) {
      hilog.error(0x0001, CommonConstants.TAG, 'Preferences put addr error: %{public}s', JSON.stringify(err));
    }
  }
}
