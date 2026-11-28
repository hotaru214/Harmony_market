import { promptAction } from '@kit.ArkUI';
import { CommonConstants } from '../common/CommonConstants';
import { HttpError } from '../common/HttpClient';
import {
  DetailNavParam,
  OrderDetailNavParam,
  OrderItemModel,
  OrderModel,
  ReviewCreateBody
} from '../model/MallModels';
import { PriceCalculator } from '../model/PriceCalculator';
import { MallStore } from '../viewmodel/MallStore';

@Component
export struct OrderDetailPage {
  @State order: OrderModel | null = null;
  @State isLoading: boolean = true;
  @State reviewDialogOpen: boolean = false;
  @State reviewTargetItem: OrderItemModel | null = null;
  @State reviewRating: number = 5;
  @State reviewContent: string = '做工质感超出预期，物流速度也很快，非常满意！';

  private store: MallStore = MallStore.getInstance();
  private orderNo: string = '';

  aboutToAppear(): void {
    const params = this.store.navPathStack.getParamByName('OrderDetailPage') as OrderDetailNavParam[];
    if (params && params.length > 0 && params[params.length - 1]) {
      this.orderNo = params[params.length - 1].orderNo;
    }
    this.loadOrder();
  }

  async loadOrder(): Promise<void> {
    this.isLoading = true;
    try {
      this.order = await this.store.getOrderDetail(this.orderNo);
    } catch (err) {
      this.store.showToast('订单加载失败');
    } finally {
      this.isLoading = false;
    }
  }

  private getStepIdx(): number {
    if (!this.order) {
      return 0;
    }
    switch (this.order.status) {
      case 'unpaid':
        return 0;
      case 'pending':
        return 1;
      case 'delivering':
        return 2;
      case 'done':
        return 3;
      default:
        return 0;
    }
  }

  private getHeadTitle(): string {
    if (!this.order) {
      return '';
    }
    switch (this.order.status) {
      case 'unpaid':
        return '等待付款';
      case 'pending':
        return '待发货';
      case 'delivering':
        return '配送中';
      case 'done':
        return '订单已完成';
      default:
        return '订单已取消';
    }
  }

  private getHeadDesc(): string {
    if (!this.order) {
      return '';
    }
    switch (this.order.status) {
      case 'unpaid':
        return '请在 15 分钟内完成在线支付';
      case 'pending':
        return '仓库打包就绪，可点击底部“模拟发货”推进状态';
      case 'delivering':
        return '快递正在派送途中，收到商品后可点击“确认收货”';
      case 'done':
        return '交易已完成，欢迎对商品发表真实评价';
      default:
        return '该订单已取消';
    }
  }

  private getFirstUnreviewedItem(): OrderItemModel | null {
    if (!this.order) {
      return null;
    }
    for (let i = 0; i < this.order.items.length; i++) {
      if (!this.order.items[i].reviewed) {
        return this.order.items[i];
      }
    }
    return null;
  }

  private openReviewForItem(item: OrderItemModel): void {
    this.reviewTargetItem = item;
    this.reviewRating = 5;
    this.reviewContent = '做工质感超出预期，物流速度也很快，非常满意！';
    this.reviewDialogOpen = true;
  }

  private async handleSubmitReview(): Promise<void> {
    if (!this.order || !this.reviewTargetItem) {
      return;
    }
    const text = this.reviewContent.trim();
    if (text.length === 0) {
      this.store.showToast('请输入评价内容');
      return;
    }
    try {
      const body: ReviewCreateBody = {
        order_no: this.order.order_no,
        product_id: this.reviewTargetItem.product_id,
        rating: this.reviewRating,
        content: text
      };
      await this.store.submitReview(body);
      this.reviewDialogOpen = false;
      this.store.showToast('评价发布成功');
      await this.loadOrder();
    } catch (err) {
      if (err instanceof HttpError) {
        this.store.showToast(err.message);
      } else {
        this.store.showToast('评价提交失败');
      }
    }
  }

  private handleCancel(): void {
    if (!this.order) {
      return;
    }
    promptAction.showDialog({
      title: '确认取消订单？',
      message: '取消后订单将变为已取消状态。',
      buttons: [
        { text: '再想想', color: CommonConstants.COLOR_INK2 },
        { text: '取消订单', color: '#D9483B' }
      ]
    }).then((res) => {
      if (res.index === 1 && this.order) {
        this.store.cancelOrder(this.order.order_no).then((updated) => {
          this.order = updated;
          this.store.showToast('订单已取消');
        });
      }
    }).catch(() => {});
  }

  private handleRebuy(): void {
    if (!this.order) {
      return;
    }
    const tasks: Promise<void>[] = [];
    for (let i = 0; i < this.order.items.length; i++) {
      const it = this.order.items[i];
      tasks.push(this.store.addToCart(it.product_id, it.spec_index, it.qty, true));
    }
    Promise.all(tasks).then(() => {
      this.store.showToast('已重新加入购物车');
      this.store.navPathStack.clear();
      this.store.switchTab(2);
    });
  }

  build() {
    NavDestination() {
      if (this.isLoading || !this.order) {
        Column() {
          LoadingProgress().width(32).height(32)
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        Stack() {
          Column() {
            Scroll() {
              Column({ space: 12 }) {
                // 订单状态与四步进度条
                Column({ space: 10 }) {
                  Text(this.getHeadTitle())
                    .fontSize(21)
                    .fontWeight(FontWeight.Bold)
                  Text(this.getHeadDesc())
                    .fontSize(12.5)
                    .fontColor(CommonConstants.COLOR_INK2)

                  if (this.order!.status !== 'cancelled') {
                    Row() {
                      ForEach(['已下单', '待发货', '配送中', '已完成'], (stepName: string, sIdx: number) => {
                        Column({ space: 6 }) {
                          Text(sIdx <= this.getStepIdx() ? '●' : '○')
                            .fontSize(15)
                            .fontColor(sIdx <= this.getStepIdx() ? CommonConstants.COLOR_INK : CommonConstants.COLOR_INK3)
                          Text(stepName)
                            .fontSize(11)
                            .fontWeight(sIdx <= this.getStepIdx() ? FontWeight.Bold : FontWeight.Normal)
                            .fontColor(sIdx <= this.getStepIdx() ? CommonConstants.COLOR_INK : CommonConstants.COLOR_INK2)
                        }
                        .layoutWeight(1)
                      }, (stepName: string) => stepName)
                    }
                    .width('100%')
                    .padding({ top: 8 })
                  }
                }
                .width('94%')
                .padding(20)
                .margin({ top: 8 })
                .borderRadius(24)
                .alignItems(HorizontalAlign.Start)
                .linearGradient({
                  angle: 125,
                  colors: [['#FFD9CE', 0.0], ['#E6DCFF', 0.55], ['#D2F2E2', 1.0]]
                })

                // 收货信息
                Column({ space: 6 }) {
                  Text('📍 收货信息')
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                    .width('100%')
                  Text(`${this.order!.addr_snapshot.area ?? ''}${this.order!.addr_snapshot.detail ?? ''}`)
                    .fontSize(13.5)
                    .width('100%')
                  Text(`${this.order!.addr_snapshot.name ?? ''} ${this.order!.addr_snapshot.phone ?? ''} · ${this.order!.delivery_slot}`)
                    .fontSize(12)
                    .fontColor(CommonConstants.COLOR_INK3)
                    .width('100%')
                }
                .width('94%')
                .padding(16)
                .backgroundColor('#FFFFFF')
                .borderRadius(22)

                // 商品清单
                Column({ space: 10 }) {
                  Text('商品清单')
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                    .width('100%')

                  ForEach(this.order!.items, (it: OrderItemModel) => {
                    Row({ space: 10 }) {
                      Stack() {
                        Text(it.product_emoji).fontSize(28)
                      }
                      .width(54)
                      .height(54)
                      .backgroundColor(CommonConstants.getThemeBg(it.bg_theme))
                      .borderRadius(14)
                      .onClick(() => {
                        const param: DetailNavParam = { productId: it.product_id };
                        this.store.navPathStack.pushPathByName('GoodsDetailPage', param);
                      })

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

                      Column({ space: 4 }) {
                        Text(`¥${PriceCalculator.formatMoney(it.unit_price)} × ${it.qty}`)
                          .fontSize(13)
                          .fontWeight(FontWeight.Bold)
                        if (this.order!.status === 'done') {
                          Text(it.reviewed ? '已评价' : '写评价')
                            .fontSize(11)
                            .fontColor(it.reviewed ? CommonConstants.COLOR_INK3 : Color.White)
                            .backgroundColor(it.reviewed ? '#0F141414' : CommonConstants.COLOR_INK)
                            .padding({ left: 10, right: 10, top: 3, bottom: 3 })
                            .borderRadius(10)
                            .onClick(() => {
                              if (!it.reviewed) {
                                this.openReviewForItem(it);
                              }
                            })
                        }
                      }
                      .alignItems(HorizontalAlign.End)
                    }
                    .width('100%')
                  }, (it: OrderItemModel) => `${it.id}_${it.reviewed}`)

                  Row() {
                    Text('实付金额')
                      .fontSize(14)
                      .fontWeight(FontWeight.Bold)
                    Blank()
                    Text(`¥${PriceCalculator.formatMoney(this.order!.total_amt)}`)
                      .fontSize(19)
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

                // 订单元信息
                Column({ space: 6 }) {
                  Text(`订单编号：${this.order!.order_no}`)
                    .fontSize(12)
                    .fontColor(CommonConstants.COLOR_INK2)
                  Text(`下单时间：${this.order!.created_at}`)
                    .fontSize(12)
                    .fontColor(CommonConstants.COLOR_INK2)
                  Text(`支付方式：${this.order!.pay_method === 'bal' ? '账户余额' : '微信支付'}`)
                    .fontSize(12)
                    .fontColor(CommonConstants.COLOR_INK2)
                  if (this.order!.remark.length > 0) {
                    Text(`订单备注：${this.order!.remark}`)
                      .fontSize(12)
                      .fontColor(CommonConstants.COLOR_INK2)
                  }
                }
                .width('94%')
                .padding(16)
                .backgroundColor('#FFFFFF')
                .borderRadius(22)
                .alignItems(HorizontalAlign.Start)
              }
              .width('100%')
              .padding({ bottom: 20 })
            }
            .layoutWeight(1)
            .scrollBar(BarState.Off)

            // 底部操作 Dock
            Row({ space: 10 }) {
              if (this.order!.status === 'unpaid') {
                Button('取消订单')
                  .layoutWeight(1)
                  .height(44)
                  .backgroundColor('#EFEFEF')
                  .fontColor(CommonConstants.COLOR_INK)
                  .borderRadius(22)
                  .onClick(() => {
                    this.handleCancel();
                  })
                Button(`去支付 ¥${PriceCalculator.formatMoney(this.order!.total_amt)}`)
                  .layoutWeight(1.4)
                  .height(44)
                  .backgroundColor(CommonConstants.COLOR_INK)
                  .fontColor(Color.White)
                  .borderRadius(22)
                  .onClick(() => {
                    this.store.payOrder(this.order!.order_no, this.order!.pay_method).then((updated) => {
                      this.order = updated;
                      this.store.showToast('支付成功，订单进入待发货');
                    }).catch((err: Error) => {
                      this.store.showToast(err.message);
                    });
                  })
              } else if (this.order!.status === 'pending') {
                Button('取消订单')
                  .layoutWeight(1)
                  .height(44)
                  .backgroundColor('#EFEFEF')
                  .fontColor(CommonConstants.COLOR_INK)
                  .borderRadius(22)
                  .onClick(() => {
                    this.handleCancel();
                  })
                Button('模拟发货 →')
                  .layoutWeight(1.4)
                  .height(44)
                  .backgroundColor(CommonConstants.COLOR_INK)
                  .fontColor(Color.White)
                  .borderRadius(22)
                  .onClick(() => {
                    this.store.advanceOrder(this.order!.order_no).then((updated) => {
                      this.order = updated;
                      this.store.showToast('已模拟发货，进入配送中');
                    });
                  })
              } else if (this.order!.status === 'delivering') {
                Button('再来一单')
                  .layoutWeight(1)
                  .height(44)
                  .backgroundColor('#EFEFEF')
                  .fontColor(CommonConstants.COLOR_INK)
                  .borderRadius(22)
                  .onClick(() => {
                    this.handleRebuy();
                  })
                Button('确认收货 ✓')
                  .layoutWeight(1.4)
                  .height(44)
                  .backgroundColor(CommonConstants.COLOR_INK)
                  .fontColor(Color.White)
                  .borderRadius(22)
                  .onClick(() => {
                    this.store.advanceOrder(this.order!.order_no).then((updated) => {
                      this.order = updated;
                      this.store.showToast('已确认收货，现在可以评价商品了');
                    });
                  })
              } else if (this.order!.status === 'done') {
                if (this.getFirstUnreviewedItem() !== null) {
                  Button('评价晒单')
                    .layoutWeight(1)
                    .height(44)
                    .backgroundColor('#EFEFEF')
                    .fontColor(CommonConstants.COLOR_INK)
                    .borderRadius(22)
                    .onClick(() => {
                      const target = this.getFirstUnreviewedItem();
                      if (target) {
                        this.openReviewForItem(target);
                      }
                    })
                }
                Button('再来一单')
                  .layoutWeight(1.3)
                  .height(44)
                  .backgroundColor(CommonConstants.COLOR_INK)
                  .fontColor(Color.White)
                  .borderRadius(22)
                  .onClick(() => {
                    this.handleRebuy();
                  })
              } else {
                Button('再来一单')
                  .layoutWeight(1)
                  .height(44)
                  .backgroundColor(CommonConstants.COLOR_INK)
                  .fontColor(Color.White)
                  .borderRadius(22)
                  .onClick(() => {
                    this.handleRebuy();
                  })
              }
            }
            .width('94%')
            .height(62)
            .padding({ left: 10, right: 10 })
            .margin({ top: 6, bottom: 12 })
            .backgroundColor('#FFFFFF')
            .borderRadius(31)
          }
          .width('100%')
          .height('100%')

          // 写评价弹窗
          if (this.reviewDialogOpen && this.reviewTargetItem) {
            Column() {
              Column({ space: 12 }) {
                Text('发表商品评价')
                  .fontSize(17)
                  .fontWeight(FontWeight.Bold)
                Text(`${this.reviewTargetItem!.product_emoji} ${this.reviewTargetItem!.product_name}`)
                  .fontSize(13.5)
                  .fontColor(CommonConstants.COLOR_INK2)

                Row({ space: 10 }) {
                  ForEach([1, 2, 3, 4, 5], (star: number) => {
                    Text('★')
                      .fontSize(28)
                      .fontColor(star <= this.reviewRating ? '#F59E0B' : '#D6D3D1')
                      .onClick(() => {
                        this.reviewRating = star;
                      })
                  }, (star: number) => `star_${star}`)
                }

                TextArea({ text: this.reviewContent, placeholder: '分享商品做工、快递体验...' })
                  .height(92)
                  .backgroundColor('#F5F5F5')
                  .borderRadius(14)
                  .padding(12)
                  .onChange((val: string) => {
                    this.reviewContent = val;
                  })

                Row({ space: 10 }) {
                  Button('取消')
                    .layoutWeight(1)
                    .height(42)
                    .backgroundColor('#EFEFEF')
                    .fontColor(CommonConstants.COLOR_INK)
                    .onClick(() => {
                      this.reviewDialogOpen = false;
                    })
                  Button('提交评价')
                    .layoutWeight(1)
                    .height(42)
                    .backgroundColor(CommonConstants.COLOR_INK)
                    .fontColor(Color.White)
                    .onClick(() => {
                      this.handleSubmitReview();
                    })
                }
                .width('100%')
              }
              .width('86%')
              .padding(20)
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
    }
    .title('订单详情')
    .backgroundColor(CommonConstants.COLOR_BG_PAGE)
  }
}
