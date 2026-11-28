import { promptAction } from '@kit.ArkUI';
import { CommonConstants } from '../common/CommonConstants';
import {
  AddressNavParam,
  CartItemModel,
  CheckoutLineItem,
  CheckoutNavParam,
  DetailNavParam
} from '../model/MallModels';
import { PriceCalculator } from '../model/PriceCalculator';
import { MallStore } from '../viewmodel/MallStore';

@Component
export struct CartView {
  @StorageProp('mall_store_tick') @Watch('onStoreChange') storeTick: number = 0;
  @StorageProp('mall_is_logged_in') @Watch('onStoreChange') isLoggedIn: boolean = false;

  @State cartItems: CartItemModel[] = [];
  @State editMode: boolean = false;
  @State deliveryAddressShort: string = '请选择收货地址';

  private store: MallStore = MallStore.getInstance();

  aboutToAppear(): void {
    this.syncFromStore();
  }

  onStoreChange(): void {
    this.syncFromStore();
  }

  private syncFromStore(): void {
    this.cartItems = this.store.cart.slice();
    this.deliveryAddressShort = this.store.getSelectedAddress()?.short_name ?? '请选择收货地址';
  }

  private getSelectedIds(): number[] {
    const ids: number[] = [];
    for (let i = 0; i < this.cartItems.length; i++) {
      if (this.cartItems[i].checked) {
        ids.push(this.cartItems[i].id);
      }
    }
    return ids;
  }

  private handleQtyChange(item: CartItemModel, delta: number): void {
    const nextQty = item.qty + delta;
    if (nextQty <= 0) {
      promptAction.showDialog({
        title: '移出购物车？',
        message: `确认将「${item.product_name}」从购物车移除吗？`,
        buttons: [
          { text: '取消', color: CommonConstants.COLOR_INK2 },
          { text: '移除', color: '#D9483B' }
        ]
      }).then((res) => {
        if (res.index === 1) {
          this.store.updateCartItem(item.id, 0);
        }
      }).catch(() => {});
      return;
    }
    this.store.updateCartItem(item.id, nextQty);
  }

  private handleBatchDelete(): void {
    const ids = this.getSelectedIds();
    if (ids.length === 0) {
      return;
    }
    promptAction.showDialog({
      title: '删除所选商品？',
      message: `将删除选中的 ${ids.length} 件商品，确认继续？`,
      buttons: [
        { text: '取消', color: CommonConstants.COLOR_INK2 },
        { text: '删除', color: '#D9483B' }
      ]
    }).then((res) => {
      if (res.index === 1) {
        this.store.batchDeleteCart(ids).then(() => {
          this.editMode = false;
          this.store.showToast('已删除');
        });
      }
    }).catch(() => {});
  }

  private handleCheckout(): void {
    const checkoutItems: CheckoutLineItem[] = [];
    for (let i = 0; i < this.cartItems.length; i++) {
      const it = this.cartItems[i];
      if (it.checked) {
        checkoutItems.push({
          product_id: it.product_id,
          product_name: it.product_name,
          product_emoji: it.product_emoji,
          bg_theme: it.bg_theme,
          spec_index: it.spec_index,
          spec_label: it.spec_label,
          unit_price: it.unit_price,
          orig_price: it.orig_price,
          qty: it.qty
        });
      }
    }
    if (checkoutItems.length === 0) {
      this.store.showToast('请先勾选要结算的商品');
      return;
    }
    const param: CheckoutNavParam = { items: checkoutItems, fromCart: true };
    this.store.navPathStack.pushPathByName('CheckoutPage', param);
  }

  build() {
    Column() {
      // 标题栏
      Row() {
        Text('购物车')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(CommonConstants.COLOR_INK)
        Blank()
        if (this.isLoggedIn && this.cartItems.length > 0) {
          Text(this.editMode ? '完成' : '管理')
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor(CommonConstants.COLOR_INK)
            .backgroundColor('#FFFFFF')
            .padding({ left: 14, right: 14, top: 6, bottom: 6 })
            .borderRadius(14)
            .onClick(() => {
              this.editMode = !this.editMode;
            })
        }
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 14, bottom: 10 })

      if (!this.isLoggedIn) {
        Column({ space: 12 }) {
          Text('🔒')
            .fontSize(48)
            .width(96)
            .height(96)
            .textAlign(TextAlign.Center)
            .backgroundColor(CommonConstants.COLOR_PEACH_LIGHT)
            .borderRadius(32)
          Text('登录后查看购物车')
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
          Text('同步加购商品、多规格选择与一键结算')
            .fontSize(13)
            .fontColor(CommonConstants.COLOR_INK3)
          Button('立即登录 / 注册')
            .backgroundColor(CommonConstants.COLOR_INK)
            .fontColor(Color.White)
            .borderRadius(24)
            .height(44)
            .padding({ left: 28, right: 28 })
            .margin({ top: 6 })
            .onClick(() => {
              this.store.requireAuth(() => {});
            })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else if (this.cartItems.length === 0) {
        Column({ space: 12 }) {
          Text('🛒')
            .fontSize(52)
            .width(104)
            .height(104)
            .textAlign(TextAlign.Center)
            .backgroundColor(CommonConstants.COLOR_LILAC_LIGHT)
            .borderRadius(34)
          Text('购物车还空着')
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
          Text('去逛逛数码家电、服饰穿搭和居家好物吧')
            .fontSize(13)
            .fontColor(CommonConstants.COLOR_INK3)
          Button('去逛逛')
            .backgroundColor(CommonConstants.COLOR_INK)
            .fontColor(Color.White)
            .borderRadius(24)
            .height(44)
            .padding({ left: 32, right: 32 })
            .margin({ top: 6 })
            .onClick(() => {
              this.store.switchTab(0);
            })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        // 配送地址条
        Row({ space: 6 }) {
          Text(`📍 配送至：${this.deliveryAddressShort}`)
            .fontSize(13)
            .fontColor(CommonConstants.COLOR_INK2)
          Blank()
          Text('切换 >')
            .fontSize(12)
            .fontColor(CommonConstants.COLOR_INK3)
        }
        .width('100%')
        .padding({ left: 18, right: 18, bottom: 10 })
        .onClick(() => {
          const param: AddressNavParam = { selectMode: true };
          this.store.navPathStack.pushPathByName('AddressPage', param);
        })

        // 商品列表
        List({ space: 10 }) {
          ListItem() {
            Row({ space: 8 }) {
              Text('星选官方自营')
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
              Blank()
              Text('官方直发 · 正品保障')
                .fontSize(11.5)
                .fontColor(CommonConstants.COLOR_INK3)
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 12, bottom: 4 })
          }

          ForEach(this.cartItems, (item: CartItemModel) => {
            ListItem() {
              Row({ space: 10 }) {
                Checkbox()
                  .select(item.checked)
                  .selectedColor(CommonConstants.COLOR_INK)
                  .onChange((val: boolean) => {
                    if (val !== item.checked) {
                      this.store.updateCartItem(item.id, undefined, val);
                    }
                  })

                Stack() {
                  Text(item.product_emoji)
                    .fontSize(38)
                }
                .width(76)
                .height(76)
                .backgroundColor(CommonConstants.getThemeBg(item.bg_theme))
                .borderRadius(16)
                .onClick(() => {
                  const param: DetailNavParam = { productId: item.product_id };
                  this.store.navPathStack.pushPathByName('GoodsDetailPage', param);
                })

                Column({ space: 4 }) {
                  Text(item.product_name)
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .onClick(() => {
                      const param: DetailNavParam = { productId: item.product_id };
                      this.store.navPathStack.pushPathByName('GoodsDetailPage', param);
                    })

                  Text(item.spec_label)
                    .fontSize(11)
                    .fontColor(CommonConstants.COLOR_INK2)
                    .backgroundColor('#0F141414')
                    .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                    .borderRadius(8)

                  Row() {
                    Text(`¥${PriceCalculator.formatMoney(item.unit_price)}`)
                      .fontSize(16)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(CommonConstants.COLOR_INK)
                    Blank()
                    Row() {
                      Text('−')
                        .width(28)
                        .height(28)
                        .textAlign(TextAlign.Center)
                        .fontSize(15)
                        .onClick(() => {
                          this.handleQtyChange(item, -1);
                        })
                      Text(`${item.qty}`)
                        .width(26)
                        .textAlign(TextAlign.Center)
                        .fontSize(13)
                        .fontWeight(FontWeight.Bold)
                      Text('+')
                        .width(28)
                        .height(28)
                        .textAlign(TextAlign.Center)
                        .fontSize(15)
                        .onClick(() => {
                          this.handleQtyChange(item, 1);
                        })
                    }
                    .backgroundColor('#0F141414')
                    .borderRadius(14)
                  }
                  .width('100%')
                  .margin({ top: 4 })
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)
              }
              .width('100%')
              .padding(12)
              .backgroundColor('#FFFFFF')
              .borderRadius(20)
            }
          }, (item: CartItemModel) => `${item.id}_${item.qty}_${item.checked}`)
        }
        .layoutWeight(1)
        .width('100%')
        .padding({ left: 12, right: 12 })
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)

        // 底部结算 Dock
        Row({ space: 10 }) {
          Row({ space: 6 }) {
            Checkbox()
              .select(this.store.cartAllChecked)
              .selectedColor(CommonConstants.COLOR_LIME)
              .onChange((val: boolean) => {
                if (val !== this.store.cartAllChecked) {
                  this.store.checkAllCart(val);
                }
              })
            Text('全选')
              .fontSize(13)
              .fontColor(Color.White)
          }

          Blank()

          if (this.editMode) {
            Button(`删除所选 (${this.getSelectedIds().length})`)
              .height(42)
              .backgroundColor(CommonConstants.COLOR_PEACH)
              .fontColor(CommonConstants.COLOR_INK)
              .fontSize(13.5)
              .fontWeight(FontWeight.Bold)
              .borderRadius(21)
              .enabled(this.getSelectedIds().length > 0)
              .onClick(() => {
                this.handleBatchDelete();
              })
          } else {
            Column({ space: 1 }) {
              Text(`合计 ¥${PriceCalculator.formatMoney(PriceCalculator.calculateCartSelected(this.cartItems).subtotal)}`)
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(Color.White)
              if (PriceCalculator.calculateCartSelected(this.cartItems).saved > 0) {
                Text(`已省 ¥${PriceCalculator.formatMoney(PriceCalculator.calculateCartSelected(this.cartItems).saved)}`)
                  .fontSize(10.5)
                  .fontColor('#B0FFFFFF')
              }
            }
            .alignItems(HorizontalAlign.End)

            Button(`去结算 (${PriceCalculator.calculateCartSelected(this.cartItems).selectedQty})`)
              .height(42)
              .backgroundColor(CommonConstants.COLOR_LIME)
              .fontColor(CommonConstants.COLOR_INK)
              .fontSize(13.5)
              .fontWeight(FontWeight.Bold)
              .borderRadius(21)
              .enabled(PriceCalculator.calculateCartSelected(this.cartItems).selectedQty > 0)
              .onClick(() => {
                this.handleCheckout();
              })
          }
        }
        .width('94%')
        .height(62)
        .padding({ left: 16, right: 10 })
        .margin({ top: 8, bottom: 10 })
        .backgroundColor(CommonConstants.COLOR_INK)
        .borderRadius(31)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(CommonConstants.COLOR_BG_PAGE)
  }
}
