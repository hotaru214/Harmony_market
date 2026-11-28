import { CommonConstants, DeliverySlotGroup } from '../common/CommonConstants';
import { HttpError } from '../common/HttpClient';
import { UserAuthHelper } from '../common/UserAuthHelper';
import {
  AddressModel,
  AddressNavParam,
  CheckoutLineItem,
  CheckoutNavParam,
  OrderCreateBody,
  OrderCreateItemBody,
  OrderDetailNavParam,
  SuccessNavParam
} from '../model/MallModels';
import { PriceCalculator } from '../model/PriceCalculator';
import { MallStore } from '../viewmodel/MallStore';

@Component
export struct CheckoutPage {
  @StorageProp('mall_store_tick') @Watch('syncAddr') storeTick: number = 0;

  @State items: CheckoutLineItem[] = [];
  @State fromCart: boolean = false;
  @State selectedDayIdx: number = 0;
  @State selectedSlotIdx: number = 0;
  @State payMethod: string = 'wx';
  @State remark: string = '';
  @State selectedAddr: AddressModel | null = null;
  @State isSubmitting: boolean = false;
  @State fallbackDialogOpen: boolean = false;
  @State fallbackHint: string = '';

  private store: MallStore = MallStore.getInstance();

  aboutToAppear(): void {
    const params = this.store.navPathStack.getParamByName('CheckoutPage') as CheckoutNavParam[];
    if (params && params.length > 0 && params[params.length - 1]) {
      this.items = params[params.length - 1].items.slice();
      this.fromCart = params[params.length - 1].fromCart;
    }
    this.store.loadAddresses().then(() => {
      this.syncAddr();
    });
    this.syncAddr();
  }

  syncAddr(): void {
    this.selectedAddr = this.store.getSelectedAddress();
  }

  private getSlotText(): string {
    const group = CommonConstants.DELIVERY_GROUPS[this.selectedDayIdx];
    const slot = group.slots[this.selectedSlotIdx] ?? group.slots[0];
    return `${group.day} ${slot}`;
  }

  private async startPayFlow(): Promise<void> {
    if (!this.selectedAddr) {
      this.store.showToast('请先添加并选择收货地址');
      const param: AddressNavParam = { selectMode: true };
      this.store.navPathStack.pushPathByName('AddressPage', param);
      return;
    }

    const needUserAuth = this.store.user ? this.store.user.user_auth_enabled : false;
    if (needUserAuth) {
      const authOutcome = await UserAuthHelper.authenticate('星选商城支付安全认证');
      if (!authOutcome.verified) {
        if (authOutcome.usedFallback) {
          this.fallbackHint = authOutcome.message;
          this.fallbackDialogOpen = true;
          return;
        }
        this.store.showToast(authOutcome.message);
        return;
      }
      this.store.showToast(authOutcome.message);
    }
    await this.submitOrder(true);
  }

  private async submitOrder(payNow: boolean): Promise<void> {
    if (!this.selectedAddr) {
      this.store.showToast('请先添加收货地址');
      return;
    }
    this.isSubmitting = true;
    try {
      const itemBodies: OrderCreateItemBody[] = [];
      for (let i = 0; i < this.items.length; i++) {
        itemBodies.push({
          product_id: this.items[i].product_id,
          spec_index: this.items[i].spec_index,
          qty: this.items[i].qty
        });
      }
      const body: OrderCreateBody = {
        items: itemBodies,
        address_id: this.selectedAddr.id,
        delivery_slot: this.getSlotText(),
        pay_method: this.payMethod,
        remark: this.remark.trim(),
        from_cart: this.fromCart,
        pay_now: payNow
      };
      const order = await this.store.createOrder(body);
      if (payNow) {
        const successParam: SuccessNavParam = { orderNo: order.order_no, totalAmt: order.total_amt };
        this.store.navPathStack.replacePathByName('PaySuccessPage', successParam);
      } else {
        this.store.showToast('已生成待付款订单');
        const detailParam: OrderDetailNavParam = { orderNo: order.order_no };
        this.store.navPathStack.replacePathByName('OrderDetailPage', detailParam);
      }
    } catch (err) {
      if (err instanceof HttpError) {
        this.store.showToast(err.message);
      } else {
        this.store.showToast('下单失败，请重试');
      }
    } finally {
      this.isSubmitting = false;
    }
  }

  build() {
    NavDestination() {
      Stack() {
        Column() {
          Scroll() {
            Column({ space: 12 }) {
              // 收货地址卡片
              Row({ space: 12 }) {
                Text('📍')
                  .fontSize(20)
                  .width(40)
                  .height(40)
                  .textAlign(TextAlign.Center)
                  .backgroundColor(CommonConstants.COLOR_PEACH_LIGHT)
                  .borderRadius(14)

                if (this.selectedAddr) {
                  Column({ space: 3 }) {
                    Row({ space: 6 }) {
                      Text(this.selectedAddr.tag)
                        .fontSize(10)
                        .fontColor(Color.White)
                        .backgroundColor(CommonConstants.COLOR_INK)
                        .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                        .borderRadius(6)
                      Text(this.selectedAddr.area)
                        .fontSize(12)
                        .fontColor(CommonConstants.COLOR_INK2)
                    }
                    Text(this.selectedAddr.detail)
                      .fontSize(15.5)
                      .fontWeight(FontWeight.Bold)
                    Text(`${this.selectedAddr.name} ${this.selectedAddr.phone}`)
                      .fontSize(12)
                      .fontColor(CommonConstants.COLOR_INK2)
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                } else {
                  Text('请先添加收货地址')
                    .fontSize(14.5)
                    .fontWeight(FontWeight.Bold)
                    .layoutWeight(1)
                }

                Text('›')
                  .fontSize(18)
                  .fontColor(CommonConstants.COLOR_INK3)
              }
              .width('94%')
              .padding(16)
              .margin({ top: 8 })
              .backgroundColor('#FFFFFF')
              .borderRadius(22)
              .onClick(() => {
                const param: AddressNavParam = { selectMode: true };
                this.store.navPathStack.pushPathByName('AddressPage', param);
              })

              // 配送时段
              Column({ space: 10 }) {
                Row() {
                  Text('配送时间')
                    .fontSize(14.5)
                    .fontWeight(FontWeight.Bold)
                  Blank()
                  Text('星选直发')
                    .fontSize(12)
                    .fontColor(CommonConstants.COLOR_INK3)
                }
                .width('100%')

                Row({ space: 6 }) {
                  ForEach(CommonConstants.DELIVERY_GROUPS, (g: DeliverySlotGroup, idx: number) => {
                    Text(g.day)
                      .fontSize(13)
                      .fontWeight(this.selectedDayIdx === idx ? FontWeight.Bold : FontWeight.Normal)
                      .backgroundColor(this.selectedDayIdx === idx ? '#FFFFFF' : Color.Transparent)
                      .padding({ left: 16, right: 16, top: 6, bottom: 6 })
                      .borderRadius(10)
                      .onClick(() => {
                        this.selectedDayIdx = idx;
                        this.selectedSlotIdx = 0;
                      })
                  }, (g: DeliverySlotGroup) => g.day)
                }
                .padding(3)
                .backgroundColor('#0D141414')
                .borderRadius(13)

                Scroll() {
                  Row({ space: 8 }) {
                    ForEach(
                      CommonConstants.DELIVERY_GROUPS[this.selectedDayIdx].slots,
                      (slot: string, sIdx: number) => {
                        Text(slot)
                          .fontSize(12)
                          .fontWeight(this.selectedSlotIdx === sIdx ? FontWeight.Bold : FontWeight.Normal)
                          .backgroundColor(this.selectedSlotIdx === sIdx ? CommonConstants.COLOR_MINT_LIGHT : '#0A141414')
                          .border({
                            width: 1.5,
                            color: this.selectedSlotIdx === sIdx ? CommonConstants.COLOR_INK : Color.Transparent
                          })
                          .padding({ left: 12, right: 12, top: 9, bottom: 9 })
                          .borderRadius(14)
                          .onClick(() => {
                            this.selectedSlotIdx = sIdx;
                          })
                      },
                      (slot: string) => slot
                    )
                  }
                }
                .scrollable(ScrollDirection.Horizontal)
                .scrollBar(BarState.Off)
                .width('100%')
              }
              .width('94%')
              .padding(16)
              .backgroundColor('#FFFFFF')
              .borderRadius(22)
              .alignItems(HorizontalAlign.Start)

              // 商品清单
              Column({ space: 10 }) {
                Row() {
                  Text('商品清单')
                    .fontSize(14.5)
                    .fontWeight(FontWeight.Bold)
                  Blank()
                  Text(`共 ${PriceCalculator.calculateCheckoutItems(this.items).selectedQty} 件`)
                    .fontSize(12)
                    .fontColor(CommonConstants.COLOR_INK3)
                }
                .width('100%')

                ForEach(this.items, (it: CheckoutLineItem) => {
                  Row({ space: 10 }) {
                    Stack() {
                      Text(it.product_emoji).fontSize(28)
                    }
                    .width(54)
                    .height(54)
                    .backgroundColor(CommonConstants.getThemeBg(it.bg_theme))
                    .borderRadius(14)

                    Column({ space: 3 }) {
                      Text(it.product_name)
                        .fontSize(13.5)
                        .fontWeight(FontWeight.Bold)
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                      Text(it.spec_label)
                        .fontSize(11.5)
                        .fontColor(CommonConstants.COLOR_INK3)
                    }
                    .alignItems(HorizontalAlign.Start)
                    .layoutWeight(1)

                    Column({ space: 2 }) {
                      Text(`¥${PriceCalculator.formatMoney(it.unit_price)}`)
                        .fontSize(14.5)
                        .fontWeight(FontWeight.Bold)
                      Text(`× ${it.qty}`)
                        .fontSize(11.5)
                        .fontColor(CommonConstants.COLOR_INK3)
                    }
                    .alignItems(HorizontalAlign.End)
                  }
                  .width('100%')
                }, (it: CheckoutLineItem) => `${it.product_id}_${it.spec_index}`)

                Row() {
                  Text('应付总额')
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                  Blank()
                  Text(`¥${PriceCalculator.formatMoney(PriceCalculator.calculateCheckoutItems(this.items).subtotal)}`)
                    .fontSize(20)
                    .fontWeight(FontWeight.Bold)
                }
                .width('100%')
                .padding({ top: 10 })
                .border({ width: { top: 1 }, color: CommonConstants.COLOR_LINE })
              }
              .width('94%')
              .padding(16)
              .backgroundColor('#FFFFFF')
              .borderRadius(22)

              // 备注
              Column({ space: 8 }) {
                Text('订单备注')
                  .fontSize(14.5)
                  .fontWeight(FontWeight.Bold)
                  .width('100%')
                TextInput({ text: this.remark, placeholder: '选填：放驿站 / 周末配送等' })
                  .height(40)
                  .backgroundColor('#0A141414')
                  .borderRadius(12)
                  .padding({ left: 12, right: 12 })
                  .onChange((val: string) => {
                    this.remark = val;
                  })
              }
              .width('94%')
              .padding(16)
              .backgroundColor('#FFFFFF')
              .borderRadius(22)

              // 支付方式
              Column({ space: 10 }) {
                Text('支付方式')
                  .fontSize(14.5)
                  .fontWeight(FontWeight.Bold)
                  .width('100%')

                Row({ space: 10 }) {
                  Text('💬').fontSize(18)
                  Text('微信支付').fontSize(14).layoutWeight(1)
                  Radio({ value: 'wx', group: 'payGroup' })
                    .checked(this.payMethod === 'wx')
                    .onChange((checked: boolean) => {
                      if (checked) {
                        this.payMethod = 'wx';
                      }
                    })
                }
                .width('100%')
                .onClick(() => {
                  this.payMethod = 'wx';
                })

                Row({ space: 10 }) {
                  Text('👛').fontSize(18)
                  Text(`账户余额 (可用 ¥${PriceCalculator.formatMoney(this.store.user?.balance ?? 0)})`)
                    .fontSize(14)
                    .layoutWeight(1)
                  Radio({ value: 'bal', group: 'payGroup' })
                    .checked(this.payMethod === 'bal')
                    .onChange((checked: boolean) => {
                      if (checked) {
                        this.payMethod = 'bal';
                      }
                    })
                }
                .width('100%')
                .onClick(() => {
                  this.payMethod = 'bal';
                })
              }
              .width('94%')
              .padding(16)
              .backgroundColor('#FFFFFF')
              .borderRadius(22)
            }
            .width('100%')
            .padding({ bottom: 20 })
          }
          .layoutWeight(1)
          .scrollBar(BarState.Off)

          // 底部结算操作栏
          Row({ space: 10 }) {
            Column({ space: 2 }) {
              Text(`实付 ¥${PriceCalculator.formatMoney(PriceCalculator.calculateCheckoutItems(this.items).subtotal)}`)
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
              Text(this.store.user?.user_auth_enabled ? '已启用 UserAuth 安全验证' : '直接安全支付')
                .fontSize(10.5)
                .fontColor(CommonConstants.COLOR_INK3)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Button('稍后付')
              .height(44)
              .backgroundColor('#EFEFEF')
              .fontColor(CommonConstants.COLOR_INK)
              .fontSize(13)
              .borderRadius(22)
              .enabled(!this.isSubmitting)
              .onClick(() => {
                this.submitOrder(false);
              })

            Button(this.isSubmitting ? '处理中...' : '确认支付')
              .height(44)
              .padding({ left: 22, right: 22 })
              .backgroundColor(CommonConstants.COLOR_INK)
              .fontColor(Color.White)
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .borderRadius(22)
              .enabled(!this.isSubmitting)
              .onClick(() => {
                this.startPayFlow();
              })
          }
          .width('94%')
          .height(64)
          .padding({ left: 16, right: 10 })
          .margin({ top: 6, bottom: 12 })
          .backgroundColor('#FFFFFF')
          .borderRadius(32)
        }
        .width('100%')
        .height('100%')

        // UserAuth 模拟器不可用时的安全确认降级弹窗
        if (this.fallbackDialogOpen) {
          Column() {
            Column({ space: 12 }) {
              Text('🛡️ 应用内安全确认')
                .fontSize(17)
                .fontWeight(FontWeight.Bold)
              Text(this.fallbackHint)
                .fontSize(12.5)
                .fontColor(CommonConstants.COLOR_INK2)
                .lineHeight(19)
              Text(`确认向星选商城支付 ¥${PriceCalculator.formatMoney(PriceCalculator.calculateCheckoutItems(this.items).subtotal)}？`)
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontColor(CommonConstants.COLOR_INK)
              Row({ space: 10 }) {
                Button('取消')
                  .layoutWeight(1)
                  .height(42)
                  .backgroundColor('#EFEFEF')
                  .fontColor(CommonConstants.COLOR_INK)
                  .onClick(() => {
                    this.fallbackDialogOpen = false;
                  })
                Button('确认支付')
                  .layoutWeight(1)
                  .height(42)
                  .backgroundColor(CommonConstants.COLOR_INK)
                  .fontColor(Color.White)
                  .onClick(() => {
                    this.fallbackDialogOpen = false;
                    this.submitOrder(true);
                  })
              }
              .width('100%')
              .margin({ top: 4 })
            }
            .width('84%')
            .padding(22)
            .backgroundColor('#FFFFFF')
            .borderRadius(26)
          }
          .width('100%')
          .height('100%')
          .backgroundColor('#66000000')
          .justifyContent(FlexAlign.Center)
        }
      }
    }
    .title('确认订单')
    .backgroundColor(CommonConstants.COLOR_BG_PAGE)
  }
}
