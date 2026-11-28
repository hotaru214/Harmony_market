import { CommonConstants } from '../common/CommonConstants';

@Component
export struct PutDownRefreshLayout {
  @Prop refreshState: number = 0; // 0: 隐藏, 1: 继续下拉, 2: 松开刷新, 3: 正在刷新
  @Prop pullOffset: number = 0;

  private getHintText(): string {
    if (this.refreshState === 2) {
      return '松开立即刷新商品';
    }
    if (this.refreshState === 3) {
      return '正在刷新最新好物...';
    }
    return '继续下拉刷新列表';
  }

  build() {
    if (this.refreshState > 0) {
      Row({ space: 8 }) {
        if (this.refreshState === 3) {
          LoadingProgress()
            .width(18)
            .height(18)
            .color(CommonConstants.COLOR_INK)
        } else {
          Text(this.refreshState === 2 ? '↑' : '↓')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor(CommonConstants.COLOR_INK)
        }
        Text(this.getHintText())
          .fontSize(12)
          .fontColor(CommonConstants.COLOR_INK2)
      }
      .width('100%')
      .height(this.refreshState === 3 ? 44 : Math.min(54, Math.max(28, this.pullOffset * 0.6)))
      .justifyContent(FlexAlign.Center)
      .alignItems(VerticalAlign.Center)
    }
  }
}
