export interface UserInfo {
  id: number;
  username: string;
  nickname: string;
  balance: number;
  points: number;
  user_auth_enabled: boolean;
}

export interface AuthResp {
  access_token: string;
  token_type: string;
  user: UserInfo;
}

export interface CategoryItem {
  id: string;
  name: string;
  emoji: string;
  bg_theme: string;
  slogan: string;
  sort_order: number;
}

export interface ProductSpec {
  label: string;
  price: number;
  origPrice: number;
}

export interface ProductItem {
  id: number;
  cat_id: string;
  cat_name: string;
  name: string;
  sub: string;
  price: number;
  orig_price: number;
  specs: ProductSpec[];
  emoji: string;
  bg_theme: string;
  tags: string[];
  origin: string;
  sold_count: number;
  stock: number;
  is_deal: boolean;
  is_favorite: boolean;
  review_count: number;
  positive_rate: number;
}

export interface ProductPageResp {
  items: ProductItem[];
  total: number;
  page: number;
  page_size: number;
  has_more: boolean;
}

export interface CartItemModel {
  id: number;
  product_id: number;
  product_name: string;
  product_emoji: string;
  bg_theme: string;
  spec_index: number;
  spec_label: string;
  unit_price: number;
  orig_price: number;
  qty: number;
  checked: boolean;
}

export interface CartResp {
  items: CartItemModel[];
  total_qty: number;
  selected_qty: number;
  selected_amount: number;
  selected_saved: number;
  all_checked: boolean;
}

export interface AddressModel {
  id: number;
  name: string;
  phone: string;
  area: string;
  detail: string;
  tag: string;
  short_name: string;
  is_default: boolean;
}

export interface AddressSnapshot {
  name?: string;
  phone?: string;
  area?: string;
  detail?: string;
  tag?: string;
}

export interface OrderItemModel {
  id: number;
  product_id: number;
  product_name: string;
  product_emoji: string;
  bg_theme: string;
  spec_index: number;
  spec_label: string;
  unit_price: number;
  qty: number;
  reviewed: boolean;
}

export interface OrderModel {
  order_no: string;
  status: string;
  total_amt: number;
  pay_method: string;
  delivery_slot: string;
  addr_snapshot: AddressSnapshot;
  remark: string;
  created_at: string;
  items: OrderItemModel[];
}

export interface ReviewItemModel {
  id: number;
  product_id: number;
  order_no: string;
  user_nickname: string;
  rating: number;
  content: string;
  created_at: string;
}

export interface ProductReviewsResp {
  product_id: number;
  total_count: number;
  positive_rate: number;
  items: ReviewItemModel[];
}

export interface ToggleFavResp {
  product_id: number;
  is_favorite: boolean;
}

export interface PriceSummary {
  subtotal: number;
  origTotal: number;
  saved: number;
  selectedQty: number;
}

export interface CheckoutLineItem {
  product_id: number;
  product_name: string;
  product_emoji: string;
  bg_theme: string;
  spec_index: number;
  spec_label: string;
  unit_price: number;
  orig_price: number;
  qty: number;
}

export interface DetailNavParam {
  productId: number;
}

export interface CheckoutNavParam {
  items: CheckoutLineItem[];
  fromCart: boolean;
}

export interface SuccessNavParam {
  orderNo: string;
  totalAmt: number;
}

export interface OrdersNavParam {
  initialTab: number;
}

export interface OrderDetailNavParam {
  orderNo: string;
}

export interface AddressNavParam {
  selectMode: boolean;
}

export interface LoginNavParam {
  isRegister: boolean;
}

export interface RegisterBody {
  username: string;
  password: string;
  nickname: string;
}

export interface LoginBody {
  username: string;
  password: string;
}

export interface SecurityBody {
  user_auth_enabled: boolean;
}

export interface CartAddBody {
  product_id: number;
  spec_index: number;
  qty: number;
}

export interface CartUpdateBody {
  qty?: number;
  checked?: boolean;
}

export interface CartCheckAllBody {
  checked: boolean;
}

export interface CartBatchDeleteBody {
  ids: number[];
}

export interface AddressBody {
  name: string;
  phone: string;
  area: string;
  detail: string;
  tag: string;
  is_default: boolean;
}

export interface OrderCreateItemBody {
  product_id: number;
  spec_index: number;
  qty: number;
}

export interface OrderCreateBody {
  items: OrderCreateItemBody[];
  address_id?: number;
  delivery_slot: string;
  pay_method: string;
  remark: string;
  from_cart: boolean;
  pay_now: boolean;
}

export interface OrderPayBody {
  pay_method: string;
}

export interface ReviewCreateBody {
  order_no: string;
  product_id: number;
  rating: number;
  content: string;
}
