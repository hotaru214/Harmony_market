import { CommonConstants } from '../common/CommonConstants';
import { OrderDetailNavParam, SuccessNavParam } from '../model/MallModels';
import { PriceCalculator } from '../model/PriceCalculator';
import { MallStore } from '../viewmodel/MallStore';

@Component
export struct PaySuccessPage {
  @State orderNo: string = '';
  @State totalAmt: number = 0;

  private store: MallStore = MallStore.getInstance();

  aboutToAppear(): void {
    const params = this.store.navPathStack.getParamByName('PaySuccessPage') as SuccessNavParam[];
    if (params && params.length > 0 && params[params.length - 1]) {
      this.orderNo = params[params.length - 1].orderNo;
      this.totalAmt = params[params.length - 1].totalAmt;
    }
  }

  build() {
    NavDestination() {
      Column({ space: 18 }) {
        Column({ space: 12 }) {
          Text('✓')
            .fontSize(48)
            .fontWeight(FontWeight.Bold)
            .fontColor(CommonConstants.COLOR_INK)
            .width(104)
            .height(104)
            .textAlign(TextAlign.Center)
            .borderRadius(36)
            .linearGradient({
              angle: 135,
              colors: [[CommonConstants.COLOR_MINT, 0.0], [CommonConstants.COLOR_LIME, 1.0]]
            })

          Text('支付成功')
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor(CommonConstants.COLOR_INK)

          Text(`实付 ¥${PriceCalculator.formatMoney(this.totalAmt)}  ·  订单号 ${this.orderNo}`)
            .fontSize(13)
            .fontColor(CommonConstants.COLOR_INK2)
        }
        .margin({ top: 44 })

        Row({ space: 12 }) {
          Text('📦')
            .fontSize(24)
            .width(46)
            .height(46)
            .textAlign(TextAlign.Center)
            .backgroundColor(CommonConstants.COLOR_LILAC_LIGHT)
            .borderRadius(16)
          Column({ space: 3 }) {
            Text('订单已进入「待发货」')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
            Text('可在订单详情页点击“模拟发货 → 确认收货 → 评价晒单”')
              .fontSize(12)
              .fontColor(CommonConstants.COLOR_INK3)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
        }
        .width('92%')
        .padding(16)
        .backgroundColor('#FFFFFF')
        .borderRadius(22)

        Row({ space: 12 }) {
          Button('继续逛逛')
            .layoutWeight(1)
            .height(46)
            .backgroundColor('#FFFFFF')
            .fontColor(CommonConstants.COLOR_INK)
            .border({ width: 1.5, color: '#24141414' })
            .borderRadius(23)
            .onClick(() => {
              this.store.navPathStack.clear();
              this.store.switchTab(0);
            })

          Button('查看订单')
            .layoutWeight(1)
            .height(46)
            .backgroundColor(CommonConstants.COLOR_INK)
            .fontColor(Color.White)
            .borderRadius(23)
            .onClick(() => {
              const param: OrderDetailNavParam = { orderNo: this.orderNo };
              this.store.navPathStack.replacePathByName('OrderDetailPage', param);
            })
        }
        .width('92%')
        .margin({ top: 6 })
      }
      .width('100%')
      .height('100%')
      .backgroundColor(CommonConstants.COLOR_BG_PAGE)
    }
    .title('支付成功')
    .backgroundColor(CommonConstants.COLOR_BG_PAGE)
  }
}
