import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { ApiConfig } from '../common/ApiConfig';
import { CommonConstants } from '../common/CommonConstants';
import { HttpClient, HttpError } from '../common/HttpClient';
import { PreferencesUtil } from '../common/PreferencesUtil';
import {
  AddressBody,
  AddressModel,
  AuthResp,
  CartAddBody,
  CartBatchDeleteBody,
  CartCheckAllBody,
  CartItemModel,
  CartResp,
  CartUpdateBody,
  CategoryItem,
  LoginBody,
  LoginNavParam,
  OrderCreateBody,
  OrderModel,
  OrderPayBody,
  ProductItem,
  ProductPageResp,
  ProductReviewsResp,
  RegisterBody,
  ReviewCreateBody,
  ReviewItemModel,
  SecurityBody,
  ToggleFavResp,
  UserInfo
} from '../model/MallModels';

export class MallStore {
  private static instance: MallStore | null = null;

  navPathStack: NavPathStack = new NavPathStack();
  user: UserInfo | null = null;
  categories: CategoryItem[] = [];
  cart: CartItemModel[] = [];
  cartTotalQty: number = 0;
  cartSelectedQty: number = 0;
  cartSelectedAmount: number = 0;
  cartSelectedSaved: number = 0;
  cartAllChecked: boolean = false;
  favorites: ProductItem[] = [];
  favoriteIds: Set<number> = new Set<number>();
  addresses: AddressModel[] = [];
  selectedAddressId: number = 0;
  orders: OrderModel[] = [];
  searchHistory: string[] = [];
  apiBaseUrl: string = CommonConstants.DEFAULT_BASE_URL;
  currentTabIndex: number = 0;
  selectedCategoryIndex: number = 0;
  private pendingAuthAction: (() => void) | null = null;
  private uiContext: common.UIAbilityContext | null = null;

  private constructor() {
    AppStorage.setOrCreate<number>('mall_cart_count', 0);
    AppStorage.setOrCreate<boolean>('mall_is_logged_in', false);
    AppStorage.setOrCreate<string>('mall_user_nickname', '游客模式');
    AppStorage.setOrCreate<number>('mall_store_tick', 0);
    AppStorage.setOrCreate<number>('mall_tab_index', 0);
    AppStorage.setOrCreate<number>('mall_category_idx', 0);
  }

  static getInstance(): MallStore {
    if (!MallStore.instance) {
      MallStore.instance = new MallStore();
    }
    return MallStore.instance;
  }

  initContext(context: common.UIAbilityContext): void {
    this.uiContext = context;
    this.apiBaseUrl = ApiConfig.load();
    this.searchHistory = PreferencesUtil.getSearchHistory();
    this.selectedAddressId = PreferencesUtil.getSelectedAddrId();
    const token = PreferencesUtil.getToken();
    const userJson = PreferencesUtil.getUserJson();
    if (token.length > 0) {
      HttpClient.setToken(token);
      if (userJson.length > 0) {
        try {
          this.user = JSON.parse(userJson) as UserInfo;
        } catch (err) {
          this.user = null;
        }
      }
    }
    HttpClient.setUnauthorizedHandler(() => {
      this.clearAuthLocally();
    });
    this.syncAppStorage();
  }

  private bumpTick(): void {
    const current = AppStorage.get<number>('mall_store_tick') ?? 0;
    AppStorage.setOrCreate<number>('mall_store_tick', current + 1);
  }

  private syncAppStorage(): void {
    AppStorage.setOrCreate<number>('mall_cart_count', this.user ? this.cartTotalQty : 0);
    AppStorage.setOrCreate<boolean>('mall_is_logged_in', this.user !== null);
    AppStorage.setOrCreate<string>('mall_user_nickname', this.user ? this.user.nickname : '游客模式');
    this.bumpTick();
  }

  isLoggedIn(): boolean {
    return this.user !== null && HttpClient.getToken().length > 0;
  }

  showToast(message: string): void {
    try {
      promptAction.showToast({ message: message, duration: 1800 });
    } catch (err) {
      hilog.info(0x0001, CommonConstants.TAG, 'Toast: %{public}s', message);
    }
  }

  switchTab(index: number): void {
    this.currentTabIndex = index;
    AppStorage.setOrCreate<number>('mall_tab_index', index);
    this.bumpTick();
  }

  openCategory(catIdx: number): void {
    this.selectedCategoryIndex = catIdx;
    AppStorage.setOrCreate<number>('mall_category_idx', catIdx);
    this.navPathStack.clear();
    this.switchTab(1);
  }

  requireAuth(action: () => void): void {
    if (this.isLoggedIn()) {
      action();
      return;
    }
    this.pendingAuthAction = action;
    this.showToast('请先登录后再操作');
    const param: LoginNavParam = { isRegister: false };
    this.navPathStack.pushPathByName('LoginPage', param);
  }

  setServerUrl(url: string): string {
    const normalized = ApiConfig.setBaseUrl(url);
    this.apiBaseUrl = normalized;
    this.bumpTick();
    return normalized;
  }

  async bootstrap(): Promise<void> {
    await this.loadCategories();
    if (HttpClient.getToken().length > 0) {
      try {
        const me = await HttpClient.get<UserInfo>('/api/auth/me');
        this.user = me;
        PreferencesUtil.setUserJson(JSON.stringify(me));
        await Promise.all([
          this.refreshCart(),
          this.loadFavorites(),
          this.loadAddresses(),
          this.loadOrders()
        ]);
      } catch (err) {
        if (err instanceof HttpError && err.statusCode === 401) {
          this.clearAuthLocally();
        }
      }
    }
    this.syncAppStorage();
  }

  async loadCategories(): Promise<void> {
    try {
      this.categories = await HttpClient.get<CategoryItem[]>('/api/categories');
      this.bumpTick();
    } catch (err) {
      hilog.error(0x0001, CommonConstants.TAG, 'loadCategories failed: %{public}s', JSON.stringify(err));
    }
  }

  async fetchProducts(
    category: string,
    q: string,
    sort: string,
    page: number,
    pageSize: number,
    isDeal?: boolean
  ): Promise<ProductPageResp> {
    let url = `/api/products?page=${page}&page_size=${pageSize}&sort=${encodeURIComponent(sort)}`;
    if (category.length > 0) {
      url += `&category=${encodeURIComponent(category)}`;
    }
    if (q.trim().length > 0) {
      url += `&q=${encodeURIComponent(q.trim())}`;
    }
    if (isDeal !== undefined) {
      url += `&is_deal=${isDeal ? 'true' : 'false'}`;
    }
    return HttpClient.get<ProductPageResp>(url);
  }

  async fetchProductDetail(productId: number): Promise<ProductItem> {
    return HttpClient.get<ProductItem>(`/api/products/${productId}`);
  }

  async fetchProductReviews(productId: number): Promise<ProductReviewsResp> {
    return HttpClient.get<ProductReviewsResp>(`/api/products/${productId}/reviews`);
  }

  async login(username: string, password: string): Promise<void> {
    const body: LoginBody = { username: username, password: password };
    const resp = await HttpClient.post<AuthResp>('/api/auth/login', body);
    await this.applyAuthSuccess(resp);
  }

  async register(username: string, password: string, nickname: string): Promise<void> {
    const body: RegisterBody = { username: username, password: password, nickname: nickname };
    const resp = await HttpClient.post<AuthResp>('/api/auth/register', body);
    await this.applyAuthSuccess(resp);
  }

  private async applyAuthSuccess(resp: AuthResp): Promise<void> {
    HttpClient.setToken(resp.access_token);
    PreferencesUtil.setToken(resp.access_token);
    this.user = resp.user;
    PreferencesUtil.setUserJson(JSON.stringify(resp.user));
    await Promise.all([
      this.refreshCart(),
      this.loadFavorites(),
      this.loadAddresses(),
      this.loadOrders()
    ]);
    this.syncAppStorage();
    this.showToast(`欢迎回来，${resp.user.nickname}`);
    this.navPathStack.pop();
    const pending = this.pendingAuthAction;
    this.pendingAuthAction = null;
    if (pending !== null) {
      pending();
    }
  }

  logout(): void {
    this.pendingAuthAction = null;
    this.clearAuthLocally();
    this.showToast('已退出登录');
  }

  private clearAuthLocally(): void {
    HttpClient.setToken('');
    PreferencesUtil.setToken('');
    PreferencesUtil.setUserJson('');
    this.user = null;
    this.cart = [];
    this.cartTotalQty = 0;
    this.cartSelectedQty = 0;
    this.cartSelectedAmount = 0;
    this.cartSelectedSaved = 0;
    this.cartAllChecked = false;
    this.favorites = [];
    this.favoriteIds.clear();
    this.addresses = [];
    this.orders = [];
    this.syncAppStorage();
  }

  async toggleUserAuthSetting(enabled: boolean): Promise<void> {
    const body: SecurityBody = { user_auth_enabled: enabled };
    const updated = await HttpClient.put<UserInfo>('/api/auth/security', body);
    this.user = updated;
    PreferencesUtil.setUserJson(JSON.stringify(updated));
    this.syncAppStorage();
  }

  async refreshUser(): Promise<void> {
    if (!this.isLoggedIn()) {
      return;
    }
    this.user = await HttpClient.get<UserInfo>('/api/auth/me');
    PreferencesUtil.setUserJson(JSON.stringify(this.user));
    this.syncAppStorage();
  }

  private applyCartResp(resp: CartResp): void {
    this.cart = resp.items;
    this.cartTotalQty = resp.total_qty;
    this.cartSelectedQty = resp.selected_qty;
    this.cartSelectedAmount = resp.selected_amount;
    this.cartSelectedSaved = resp.selected_saved;
    this.cartAllChecked = resp.all_checked;
    this.syncAppStorage();
  }

  async refreshCart(): Promise<void> {
    if (!this.isLoggedIn()) {
      return;
    }
    const resp = await HttpClient.get<CartResp>('/api/cart');
    this.applyCartResp(resp);
  }

  async addToCart(productId: number, specIndex: number = 0, qty: number = 1, silent: boolean = false): Promise<void> {
    const body: CartAddBody = { product_id: productId, spec_index: specIndex, qty: qty };
    const resp = await HttpClient.post<CartResp>('/api/cart/items', body);
    this.applyCartResp(resp);
    if (!silent) {
      this.showToast('已加入购物车');
    }
  }

  async updateCartItem(itemId: number, qty?: number, checked?: boolean): Promise<void> {
    const body: CartUpdateBody = {};
    if (qty !== undefined) {
      body.qty = qty;
    }
    if (checked !== undefined) {
      body.checked = checked;
    }
    const resp = await HttpClient.put<CartResp>(`/api/cart/items/${itemId}`, body);
    this.applyCartResp(resp);
  }

  async checkAllCart(checked: boolean): Promise<void> {
    const body: CartCheckAllBody = { checked: checked };
    const resp = await HttpClient.put<CartResp>('/api/cart/check-all', body);
    this.applyCartResp(resp);
  }

  async batchDeleteCart(ids: number[]): Promise<void> {
    const body: CartBatchDeleteBody = { ids: ids };
    const resp = await HttpClient.post<CartResp>('/api/cart/batch-delete', body);
    this.applyCartResp(resp);
  }

  getCartItemByProduct(productId: number, specIndex: number = 0): CartItemModel | null {
    for (let i = 0; i < this.cart.length; i++) {
      if (this.cart[i].product_id === productId && this.cart[i].spec_index === specIndex) {
        return this.cart[i];
      }
    }
    return null;
  }

  async loadFavorites(): Promise<void> {
    if (!this.isLoggedIn()) {
      return;
    }
    const items = await HttpClient.get<ProductItem[]>('/api/favorites');
    this.favorites = items;
    const nextIds = new Set<number>();
    for (let i = 0; i < items.length; i++) {
      nextIds.add(items[i].id);
    }
    this.favoriteIds = nextIds;
    this.bumpTick();
  }

  async toggleFavorite(productId: number): Promise<boolean> {
    const resp = await HttpClient.post<ToggleFavResp>(`/api/favorites/${productId}/toggle`);
    if (resp.is_favorite) {
      this.favoriteIds.add(productId);
      this.showToast('已加入收藏');
    } else {
      this.favoriteIds.delete(productId);
      this.showToast('已取消收藏');
    }
    await this.loadFavorites();
    return resp.is_favorite;
  }

  async loadAddresses(): Promise<void> {
    if (!this.isLoggedIn()) {
      return;
    }
    const rows = await HttpClient.get<AddressModel[]>('/api/addresses');
    this.addresses = rows;
    if (rows.length > 0) {
      let found = false;
      for (let i = 0; i < rows.length; i++) {
        if (rows[i].id === this.selectedAddressId) {
          found = true;
          break;
        }
      }
      if (!found) {
        this.selectedAddressId = rows[0].id;
        PreferencesUtil.setSelectedAddrId(rows[0].id);
      }
    } else {
      this.selectedAddressId = 0;
    }
    this.bumpTick();
  }

  getSelectedAddress(): AddressModel | null {
    for (let i = 0; i < this.addresses.length; i++) {
      if (this.addresses[i].id === this.selectedAddressId) {
        return this.addresses[i];
      }
    }
    return this.addresses.length > 0 ? this.addresses[0] : null;
  }

  selectAddress(addrId: number): void {
    this.selectedAddressId = addrId;
    PreferencesUtil.setSelectedAddrId(addrId);
    this.bumpTick();
  }

  async createAddress(body: AddressBody): Promise<AddressModel> {
    const created = await HttpClient.post<AddressModel>('/api/addresses', body);
    await this.loadAddresses();
    this.selectAddress(created.id);
    return created;
  }

  async deleteAddress(addrId: number): Promise<void> {
    await HttpClient.del<Object>(`/api/addresses/${addrId}`);
    await this.loadAddresses();
  }

  async loadOrders(): Promise<void> {
    if (!this.isLoggedIn()) {
      return;
    }
    this.orders = await HttpClient.get<OrderModel[]>('/api/orders');
    this.bumpTick();
  }

  async getOrderDetail(orderNo: string): Promise<OrderModel> {
    return HttpClient.get<OrderModel>(`/api/orders/${orderNo}`);
  }

  countOrdersByStatus(status: string): number {
    let count = 0;
    for (let i = 0; i < this.orders.length; i++) {
      if (this.orders[i].status === status) {
        count++;
      }
    }
    return count;
  }

  async createOrder(body: OrderCreateBody): Promise<OrderModel> {
    const order = await HttpClient.post<OrderModel>('/api/orders', body);
    await Promise.all([this.loadOrders(), this.refreshCart(), this.refreshUser()]);
    return order;
  }

  async payOrder(orderNo: string, payMethod: string): Promise<OrderModel> {
    const body: OrderPayBody = { pay_method: payMethod };
    const order = await HttpClient.post<OrderModel>(`/api/orders/${orderNo}/pay`, body);
    await Promise.all([this.loadOrders(), this.refreshUser()]);
    return order;
  }

  async cancelOrder(orderNo: string): Promise<OrderModel> {
    const order = await HttpClient.post<OrderModel>(`/api/orders/${orderNo}/cancel`);
    await Promise.all([this.loadOrders(), this.refreshUser()]);
    return order;
  }

  async advanceOrder(orderNo: string): Promise<OrderModel> {
    const order = await HttpClient.post<OrderModel>(`/api/orders/${orderNo}/advance`);
    await this.loadOrders();
    return order;
  }

  async submitReview(body: ReviewCreateBody): Promise<ReviewItemModel> {
    const rev = await HttpClient.post<ReviewItemModel>('/api/reviews', body);
    await this.loadOrders();
    return rev;
  }

  addSearchHistory(keyword: string): void {
    const trimmed = keyword.trim();
    if (trimmed.length === 0) {
      return;
    }
    const next: string[] = [trimmed];
    for (let i = 0; i < this.searchHistory.length; i++) {
      if (this.searchHistory[i] !== trimmed && next.length < 8) {
        next.push(this.searchHistory[i]);
      }
    }
    this.searchHistory = next;
    PreferencesUtil.setSearchHistory(next);
    this.bumpTick();
  }

  clearSearchHistory(): void {
    this.searchHistory = [];
    PreferencesUtil.setSearchHistory([]);
    this.bumpTick();
  }
}
