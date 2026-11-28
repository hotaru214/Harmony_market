import { CommonConstants } from '../common/CommonConstants';
import {
  AddressNavParam,
  CheckoutLineItem,
  CheckoutNavParam,
  DetailNavParam,
  ProductItem,
  ProductSpec,
  ReviewItemModel
} from '../model/MallModels';
import { PriceCalculator } from '../model/PriceCalculator';
import { MallStore } from '../viewmodel/MallStore';

@Component
export struct GoodsDetailPage {
  @StorageProp('mall_cart_count') cartCount: number = 0;
  @StorageProp('mall_is_logged_in') isLoggedIn: boolean = false;
  @StorageProp('mall_store_tick') @Watch('onStoreChange') storeTick: number = 0;

  @State product: ProductItem | null = null;
  @State selectedSpecIdx: number = 0;
  @State quantity: number = 1;
  @State galleryIdx: number = 0;
  @State isFav: boolean = false;
  @State reviews: ReviewItemModel[] = [];
  @State positiveRate: number = 98;
  @State isLoading: boolean = true;
  @State deliveryAddressDetail: string = '登录后选择收货地址';

  private store: MallStore = MallStore.getInstance();
  private productId: number = 1;

  aboutToAppear(): void {
    const params = this.store.navPathStack.getParamByName('GoodsDetailPage') as DetailNavParam[];
    if (params && params.length > 0 && params[params.length - 1]) {
      this.productId = params[params.length - 1].productId;
    }
    this.syncDeliveryAddr();
    this.loadDetail();
  }

  onStoreChange(): void {
    this.isFav = this.store.favoriteIds.has(this.productId);
    this.syncDeliveryAddr();
  }

  private syncDeliveryAddr(): void {
    this.deliveryAddressDetail = this.store.isLoggedIn()
      ? (this.store.getSelectedAddress()?.detail ?? '请选择收货地址')
      : '登录后选择收货地址';
  }

  async loadDetail(): Promise<void> {
    this.isLoading = true;
    try {
      const detail = await this.store.fetchProductDetail(this.productId);
      const revResp = await this.store.fetchProductReviews(this.productId);
      this.product = detail;
      this.isFav = detail.is_favorite || this.store.favoriteIds.has(this.productId);
      this.reviews = revResp.items;
      this.positiveRate = revResp.positive_rate;
    } catch (err) {
      this.store.showToast('商品详情加载失败');
    } finally {
      this.isLoading = false;
    }
  }

  private getCurrentSpec(): ProductSpec {
    if (!this.product || this.product.specs.length === 0) {
      return { label: '标准款', price: 0, origPrice: 0 };
    }
    const idx = Math.min(this.selectedSpecIdx, this.product.specs.length - 1);
    return this.product.specs[idx];
  }

  private renderStars(rating: number): string {
    let out = '';
    for (let i = 0; i < 5; i++) {
      out += i < rating ? '★' : '☆';
    }
    return out;
  }

  build() {
    NavDestination() {
      if (this.isLoading || !this.product) {
        Column() {
          LoadingProgress().width(32).height(32)
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        Column() {
          Scroll() {
            Column({ space: 12 }) {
              // 顶部轮播展示画廊
              Stack({ alignContent: Alignment.BottomEnd }) {
                Swiper() {
                  ForEach([0, 1, 2], (idx: number) => {
                    Row() {
                      Text(this.product!.emoji)
                        .fontSize(idx === 0 ? 116 : (idx === 1 ? 96 : 124))
                    }
                    .width('100%')
                    .height(300)
                    .justifyContent(FlexAlign.Center)
                    .backgroundColor(
                      idx === 0
                        ? CommonConstants.getThemeBg(this.product!.bg_theme)
                        : (idx === 1 ? CommonConstants.COLOR_LILAC_LIGHT : CommonConstants.COLOR_MINT_LIGHT)
                    )
                  }, (idx: number) => `slide_${idx}`)
                }
                .height(300)
                .width('100%')
                .indicator(false)
                .onChange((index: number) => {
                  this.galleryIdx = index;
                })

                Text(`${this.galleryIdx + 1} / 3`)
                  .fontSize(12)
                  .fontColor(Color.White)
                  .backgroundColor('#99141414')
                  .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                  .borderRadius(10)
                  .margin({ right: 16, bottom: 16 })
              }
              .width('100%')

              // 价格与标题卡片
              Column({ space: 8 }) {
                Row({ space: 8 }) {
                  Text(`¥${PriceCalculator.formatMoney(this.getCurrentSpec().price)}`)
                    .fontSize(28)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(CommonConstants.COLOR_INK)
                  Text(`¥${PriceCalculator.formatMoney(this.getCurrentSpec().origPrice)}`)
                    .fontSize(13)
                    .fontColor(CommonConstants.COLOR_INK3)
                    .decoration({ type: TextDecorationType.LineThrough })
                  Blank()
                  Text(`已售 ${this.product!.sold_count}`)
                    .fontSize(12)
                    .fontColor(CommonConstants.COLOR_INK3)
                }
                .width('100%')
                .alignItems(VerticalAlign.Bottom)

                Row({ space: 10 }) {
                  Text(this.product!.name)
                    .fontSize(19)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(CommonConstants.COLOR_INK)
                    .layoutWeight(1)
                  Text(this.isFav ? '♥' : '♡')
                    .fontSize(19)
                    .fontColor(this.isFav ? Color.White : CommonConstants.COLOR_INK)
                    .width(38)
                    .height(38)
                    .textAlign(TextAlign.Center)
                    .backgroundColor(this.isFav ? CommonConstants.COLOR_INK : CommonConstants.COLOR_PEACH_LIGHT)
                    .borderRadius(19)
                    .onClick(() => {
                      this.store.requireAuth(() => {
                        this.store.toggleFavorite(this.productId).then((res) => {
                          this.isFav = res;
                        });
                      });
                    })
                }
                .width('100%')

                Text(this.product!.sub)
                  .fontSize(13)
                  .fontColor(CommonConstants.COLOR_INK2)
                  .width('100%')

                Row({ space: 6 }) {
                  ForEach(this.product!.tags, (tag: string, tIdx: number) => {
                    Text(tag)
                      .fontSize(11)
                      .fontColor(CommonConstants.getTagText(tIdx))
                      .backgroundColor(CommonConstants.getTagBg(tIdx))
                      .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                      .borderRadius(8)
                  }, (tag: string) => tag)

                  Text(`发货地 · ${this.product!.origin}`)
                    .fontSize(11)
                    .fontColor('#2C6B4C')
                    .backgroundColor(CommonConstants.COLOR_MINT_LIGHT)
                    .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                    .borderRadius(8)
                }
                .width('100%')
              }
              .width('94%')
              .padding(18)
              .backgroundColor('#FFFFFF')
              .borderRadius(24)

              // 规格、数量、送至与保障
              Column({ space: 14 }) {
                Column({ space: 8 }) {
                  Text('选择规格')
                    .fontSize(13)
                    .fontColor(CommonConstants.COLOR_INK3)
                    .width('100%')
                  Flex({ wrap: FlexWrap.Wrap }) {
                    ForEach(this.product!.specs, (sp: ProductSpec, idx: number) => {
                      Text(sp.label)
                        .fontSize(12.5)
                        .fontWeight(this.selectedSpecIdx === idx ? FontWeight.Bold : FontWeight.Normal)
                        .fontColor(CommonConstants.COLOR_INK)
                        .backgroundColor(this.selectedSpecIdx === idx ? CommonConstants.COLOR_LIME_LIGHT : '#0A141414')
                        .border({
                          width: 1.5,
                          color: this.selectedSpecIdx === idx ? CommonConstants.COLOR_INK : Color.Transparent
                        })
                        .padding({ left: 12, right: 12, top: 7, bottom: 7 })
                        .borderRadius(12)
                        .margin({ right: 8, bottom: 8 })
                        .onClick(() => {
                          this.selectedSpecIdx = idx;
                        })
                    }, (sp: ProductSpec) => sp.label)
                  }
                  .width('100%')
                }
                .width('100%')

                Row() {
                  Text('购买数量')
                    .fontSize(13)
                    .fontColor(CommonConstants.COLOR_INK3)
                  Blank()
                  Row() {
                    Text('−')
                      .width(30)
                      .height(30)
                      .textAlign(TextAlign.Center)
                      .onClick(() => {
                        if (this.quantity > 1) {
                          this.quantity--;
                        }
                      })
                    Text(`${this.quantity}`)
                      .width(28)
                      .textAlign(TextAlign.Center)
                      .fontSize(14)
                      .fontWeight(FontWeight.Bold)
                    Text('+')
                      .width(30)
                      .height(30)
                      .textAlign(TextAlign.Center)
                      .onClick(() => {
                        if (this.quantity < 99) {
                          this.quantity++;
                        }
                      })
                  }
                  .backgroundColor('#0F141414')
                  .borderRadius(15)
                }
                .width('100%')

                Row() {
                  Text('送至')
                    .fontSize(13)
                    .fontColor(CommonConstants.COLOR_INK3)
                    .width(42)
                  Text(this.deliveryAddressDetail)
                    .fontSize(13)
                    .fontColor(CommonConstants.COLOR_INK)
                    .layoutWeight(1)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text('›')
                    .fontSize(16)
                    .fontColor(CommonConstants.COLOR_INK3)
                }
                .width('100%')
                .onClick(() => {
                  this.store.requireAuth(() => {
                    const param: AddressNavParam = { selectMode: true };
                    this.store.navPathStack.pushPathByName('AddressPage', param);
                  });
                })

                Row() {
                  Text('保障')
                    .fontSize(13)
                    .fontColor(CommonConstants.COLOR_INK3)
                    .width(42)
                  Text('· 正品保障  · 7天无理由退货  · 官方直发')
                    .fontSize(12.5)
                    .fontColor(CommonConstants.COLOR_INK2)
                    .layoutWeight(1)
                }
                .width('100%')
              }
              .width('94%')
              .padding(18)
              .backgroundColor('#FFFFFF')
              .borderRadius(24)

              // 商品评价卡片（真实后端聚合展示）
              Column({ space: 12 }) {
                Row() {
                  Text('商品评价')
                    .fontSize(15)
                    .fontWeight(FontWeight.Bold)
                  Text(`  好评率 ${this.positiveRate}%`)
                    .fontSize(12)
                    .fontColor(CommonConstants.COLOR_INK3)
                  Blank()
                  Text(`共 ${this.reviews.length} 条`)
                    .fontSize(12)
                    .fontColor(CommonConstants.COLOR_INK3)
                }
                .width('100%')

                if (this.reviews.length === 0) {
                  Text('暂无用户评价，确认收货后可在订单中发表首条真实评价。')
                    .fontSize(12.5)
                    .fontColor(CommonConstants.COLOR_INK3)
                    .width('100%')
                    .padding({ top: 6, bottom: 6 })
                } else {
                  ForEach(this.reviews, (rev: ReviewItemModel) => {
                    Column({ space: 6 }) {
                      Row({ space: 8 }) {
                        Text('😊')
                          .fontSize(13)
                          .width(26)
                          .height(26)
                          .textAlign(TextAlign.Center)
                          .backgroundColor(CommonConstants.COLOR_LILAC_LIGHT)
                          .borderRadius(13)
                        Text(rev.user_nickname)
                          .fontSize(12.5)
                          .fontWeight(FontWeight.Medium)
                        Blank()
                        Text(rev.created_at)
                          .fontSize(11)
                          .fontColor(CommonConstants.COLOR_INK3)
                      }
                      .width('100%')

                      Text(this.renderStars(rev.rating))
                        .fontSize(12)
                        .fontColor('#F59E0B')
                        .width('100%')

                      Text(rev.content)
                        .fontSize(13)
                        .fontColor('#2F2C2E')
                        .lineHeight(19)
                        .width('100%')
                    }
                    .width('100%')
                    .padding({ top: 10 })
                    .border({ width: { top: 1 }, color: CommonConstants.COLOR_LINE })
                  }, (rev: ReviewItemModel) => `${rev.id}`)
                }
              }
              .width('94%')
              .padding(18)
              .backgroundColor('#FFFFFF')
              .borderRadius(24)
            }
            .width('100%')
            .padding({ bottom: 20 })
          }
          .layoutWeight(1)
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.Spring)

          // 底部购买 Dock
          Row({ space: 8 }) {
            Column({ space: 2 }) {
              Text('🏠').fontSize(17)
              Text('首页').fontSize(10).fontColor(CommonConstants.COLOR_INK2)
            }
            .width(42)
            .onClick(() => {
              this.store.navPathStack.clear();
              this.store.switchTab(0);
            })

            Stack({ alignContent: Alignment.TopEnd }) {
              Column({ space: 2 }) {
                Text('🛒').fontSize(17)
                Text('购物车').fontSize(10).fontColor(CommonConstants.COLOR_INK2)
              }
              .width(46)
              if (this.cartCount > 0) {
                Text(`${this.cartCount}`)
                  .fontSize(9.5)
                  .fontColor(Color.White)
                  .backgroundColor(CommonConstants.COLOR_INK)
                  .padding({ left: 4, right: 4, top: 1, bottom: 1 })
                  .borderRadius(8)
              }
            }
            .onClick(() => {
              this.store.requireAuth(() => {
                this.store.navPathStack.clear();
                this.store.switchTab(2);
              });
            })

            Button('加入购物车')
              .layoutWeight(1)
              .height(44)
              .backgroundColor(CommonConstants.COLOR_LILAC_LIGHT)
              .fontColor(CommonConstants.COLOR_INK)
              .fontSize(13.5)
              .fontWeight(FontWeight.Bold)
              .borderRadius(22)
              .onClick(() => {
                this.store.requireAuth(() => {
                  this.store.addToCart(this.product!.id, this.selectedSpecIdx, this.quantity);
                });
              })

            Button('立即购买')
              .layoutWeight(1)
              .height(44)
              .backgroundColor(CommonConstants.COLOR_INK)
              .fontColor(Color.White)
              .fontSize(13.5)
              .fontWeight(FontWeight.Bold)
              .borderRadius(22)
              .onClick(() => {
                this.store.requireAuth(() => {
                  const sp = this.getCurrentSpec();
                  const line: CheckoutLineItem = {
                    product_id: this.product!.id,
                    product_name: this.product!.name,
                    product_emoji: this.product!.emoji,
                    bg_theme: this.product!.bg_theme,
                    spec_index: this.selectedSpecIdx,
                    spec_label: sp.label,
                    unit_price: sp.price,
                    orig_price: sp.origPrice,
                    qty: this.quantity
                  };
                  const param: CheckoutNavParam = { items: [line], fromCart: false };
                  this.store.navPathStack.pushPathByName('CheckoutPage', param);
                });
              })
          }
          .width('94%')
          .height(64)
          .padding({ left: 10, right: 10 })
          .margin({ top: 6, bottom: 12 })
          .backgroundColor('#FFFFFF')
          .borderRadius(32)
        }
        .width('100%')
        .height('100%')
      }
    }
    .title('商品详情')
    .backgroundColor(CommonConstants.COLOR_BG_PAGE)
  }
}
