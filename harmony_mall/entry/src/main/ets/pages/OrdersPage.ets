import { promptAction } from '@kit.ArkUI';
import { CommonConstants } from '../common/CommonConstants';
import { OrderDetailNavParam, OrderItemModel, OrderModel, OrdersNavParam } from '../model/MallModels';
import { PriceCalculator } from '../model/PriceCalculator';
import { MallStore } from '../viewmodel/MallStore';

@Component
export struct OrdersPage {
  @StorageProp('mall_store_tick') @Watch('syncOrders') storeTick: number = 0;

  @State selectedTab: number = 0;
  @State allOrders: OrderModel[] = [];

  private store: MallStore = MallStore.getInstance();
  private tabLabels: string[] = ['全部', '待付款', '待发货', '配送中', '已完成'];
  private tabStatusKeys: string[] = ['', 'unpaid', 'pending', 'delivering', 'done'];

  aboutToAppear(): void {
    const params = this.store.navPathStack.getParamByName('OrdersPage') as OrdersNavParam[];
    if (params && params.length > 0 && params[params.length - 1]) {
      this.selectedTab = params[params.length - 1].initialTab;
    }
    this.store.loadOrders();
    this.syncOrders();
  }

  syncOrders(): void {
    this.allOrders = this.store.orders.slice();
  }

  private getFilteredOrders(): OrderModel[] {
    const key = this.tabStatusKeys[this.selectedTab];
    if (key.length === 0) {
      return this.allOrders;
    }
    const out: OrderModel[] = [];
    for (let i = 0; i < this.allOrders.length; i++) {
      if (this.allOrders[i].status === key) {
        out.push(this.allOrders[i]);
      }
    }
    return out;
  }

  private getTotalQty(order: OrderModel): number {
    let total = 0;
    for (let i = 0; i < order.items.length; i++) {
      total += order.items[i].qty;
    }
    return total;
  }

  private handleCancel(orderNo: string): void {
    promptAction.showDialog({
      title: '取消订单？',
      message: '取消后库存将恢复，若使用余额付款将原路退回。',
      buttons: [
        { text: '再想想', color: CommonConstants.COLOR_INK2 },
        { text: '确认取消', color: '#D9483B' }
      ]
    }).then((res) => {
      if (res.index === 1) {
        this.store.cancelOrder(orderNo).then(() => {
          this.store.showToast('订单已取消');
        });
      }
    }).catch(() => {});
  }

  private handleRebuy(order: OrderModel): void {
    const tasks: Promise<void>[] = [];
    for (let i = 0; i < order.items.length; i++) {
      const it = order.items[i];
      tasks.push(this.store.addToCart(it.product_id, it.spec_index, it.qty, true));
    }
    Promise.all(tasks).then(() => {
      this.store.showToast('商品已加入购物车');
      this.store.navPathStack.clear();
      this.store.switchTab(2);
    });
  }

  build() {
    NavDestination() {
      Column() {
        // 状态 Tabs
        Row() {
          ForEach(this.tabLabels, (label: string, idx: number) => {
            Text(label)
              .layoutWeight(1)
              .height(34)
              .textAlign(TextAlign.Center)
              .fontSize(13)
              .fontWeight(this.selectedTab === idx ? FontWeight.Bold : FontWeight.Normal)
              .fontColor(this.selectedTab === idx ? Color.White : CommonConstants.COLOR_INK2)
              .backgroundColor(this.selectedTab === idx ? CommonConstants.COLOR_INK : Color.Transparent)
              .borderRadius(17)
              .onClick(() => {
                this.selectedTab = idx;
              })
          }, (label: string) => label)
        }
        .width('94%')
        .padding({ top: 6, bottom: 10 })

        if (this.getFilteredOrders().length === 0) {
          Column({ space: 10 }) {
            Text('📦')
              .fontSize(48)
            Text('当前分类下还没有订单')
              .fontSize(15.5)
              .fontWeight(FontWeight.Bold)
            Button('去逛逛')
              .backgroundColor(CommonConstants.COLOR_INK)
              .fontColor(Color.White)
              .borderRadius(22)
              .height(40)
              .padding({ left: 26, right: 26 })
              .onClick(() => {
                this.store.navPathStack.clear();
                this.store.switchTab(0);
              })
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else {
          List({ space: 10 }) {
            ForEach(this.getFilteredOrders(), (order: OrderModel) => {
              ListItem() {
                Column({ space: 12 }) {
                  Row() {
                    Text(`${order.created_at} · 星选官方自营`)
                      .fontSize(12)
                      .fontColor(CommonConstants.COLOR_INK3)
                    Blank()
                    Text(CommonConstants.getOrderStatusText(order.status))
                      .fontSize(12.5)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(CommonConstants.COLOR_INK)
                      .backgroundColor(
                        order.status === 'delivering' || order.status === 'unpaid'
                          ? CommonConstants.COLOR_LIME_LIGHT
                          : Color.Transparent
                      )
                      .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                      .borderRadius(8)
                  }
                  .width('100%')

                  Row({ space: 8 }) {
                    ForEach(order.items.slice(0, 3), (it: OrderItemModel) => {
                      Stack() {
                        Text(it.product_emoji).fontSize(30)
                      }
                      .width(58)
                      .height(58)
                      .backgroundColor(CommonConstants.getThemeBg(it.bg_theme))
                      .borderRadius(14)
                    }, (it: OrderItemModel) => `${order.order_no}_${it.id}`)

                    Blank()

                    Column({ space: 2 }) {
                      Text(`共 ${this.getTotalQty(order)} 件`)
                        .fontSize(11.5)
                        .fontColor(CommonConstants.COLOR_INK3)
                      Text(`¥${PriceCalculator.formatMoney(order.total_amt)}`)
                        .fontSize(17)
                        .fontWeight(FontWeight.Bold)
                    }
                    .alignItems(HorizontalAlign.End)
                  }
                  .width('100%')

                  Row({ space: 8 }) {
                    Blank()
                    if (order.status === 'unpaid') {
                      Button('取消订单')
                        .height(32)
                        .fontSize(12)
                        .backgroundColor('#FFFFFF')
                        .fontColor(CommonConstants.COLOR_INK)
                        .border({ width: 1, color: '#26141414' })
                        .borderRadius(16)
                        .onClick(() => {
                          this.handleCancel(order.order_no);
                        })
                      Button('去支付')
                        .height(32)
                        .fontSize(12)
                        .backgroundColor(CommonConstants.COLOR_INK)
                        .fontColor(Color.White)
                        .borderRadius(16)
                        .onClick(() => {
                          this.store.payOrder(order.order_no, order.pay_method).then(() => {
                            this.store.showToast('支付成功，订单已进入待发货');
                          });
                        })
                    } else if (order.status === 'pending') {
                      Button('模拟发货')
                        .height(32)
                        .fontSize(12)
                        .backgroundColor(CommonConstants.COLOR_INK)
                        .fontColor(Color.White)
                        .borderRadius(16)
                        .onClick(() => {
                          this.store.advanceOrder(order.order_no).then(() => {
                            this.store.showToast('已模拟发货，进入配送中');
                          });
                        })
                    } else if (order.status === 'delivering') {
                      Button('确认收货')
                        .height(32)
                        .fontSize(12)
                        .backgroundColor(CommonConstants.COLOR_INK)
                        .fontColor(Color.White)
                        .borderRadius(16)
                        .onClick(() => {
                          this.store.advanceOrder(order.order_no).then(() => {
                            this.store.showToast('已确认收货，可前往评价');
                          });
                        })
                    } else if (order.status === 'done') {
                      Button('评价晒单')
                        .height(32)
                        .fontSize(12)
                        .backgroundColor('#FFFFFF')
                        .fontColor(CommonConstants.COLOR_INK)
                        .border({ width: 1, color: '#26141414' })
                        .borderRadius(16)
                        .onClick(() => {
                          const param: OrderDetailNavParam = { orderNo: order.order_no };
                          this.store.navPathStack.pushPathByName('OrderDetailPage', param);
                        })
                      Button('再来一单')
                        .height(32)
                        .fontSize(12)
                        .backgroundColor(CommonConstants.COLOR_INK)
                        .fontColor(Color.White)
                        .borderRadius(16)
                        .onClick(() => {
                          this.handleRebuy(order);
                        })
                    } else {
                      Button('再来一单')
                        .height(32)
                        .fontSize(12)
                        .backgroundColor(CommonConstants.COLOR_INK)
                        .fontColor(Color.White)
                        .borderRadius(16)
                        .onClick(() => {
                          this.handleRebuy(order);
                        })
                    }
                  }
                  .width('100%')
                }
                .width('100%')
                .padding(16)
                .backgroundColor('#FFFFFF')
                .borderRadius(22)
                .onClick(() => {
                  const param: OrderDetailNavParam = { orderNo: order.order_no };
                  this.store.navPathStack.pushPathByName('OrderDetailPage', param);
                })
              }
            }, (order: OrderModel) => `${order.order_no}_${order.status}`)
          }
          .layoutWeight(1)
          .width('100%')
          .padding({ left: 12, right: 12, bottom: 20 })
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.Spring)
        }
      }
      .width('100%')
      .height('100%')
    }
    .title('我的订单')
    .backgroundColor(CommonConstants.COLOR_BG_PAGE)
  }
}
