import { CommonConstants, FeedTabConfig } from '../common/CommonConstants';

@Component
export struct TabBarsComponent {
  @Link selectedTabIndex: number;
  onTabChange: (index: number) => void = () => {};

  build() {
    Scroll() {
      Row({ space: 8 }) {
        // 单独编写“精选推荐”页签，其余品类使用 ForEach 遍历生成（契合课程作业规范）
        Text(CommonConstants.FEED_TABS[0].label)
          .fontSize(13)
          .fontWeight(this.selectedTabIndex === 0 ? FontWeight.Bold : FontWeight.Medium)
          .fontColor(this.selectedTabIndex === 0 ? Color.White : CommonConstants.COLOR_INK2)
          .backgroundColor(this.selectedTabIndex === 0 ? CommonConstants.COLOR_INK : '#B3FFFFFF')
          .padding({ left: 16, right: 16, top: 8, bottom: 8 })
          .borderRadius(18)
          .onClick(() => {
            if (this.selectedTabIndex !== 0) {
              this.selectedTabIndex = 0;
              this.onTabChange(0);
            }
          })

        ForEach(
          CommonConstants.FEED_TABS.slice(1),
          (tabItem: FeedTabConfig, idx: number) => {
            Text(tabItem.label)
              .fontSize(13)
              .fontWeight(this.selectedTabIndex === (idx + 1) ? FontWeight.Bold : FontWeight.Medium)
              .fontColor(this.selectedTabIndex === (idx + 1) ? Color.White : CommonConstants.COLOR_INK2)
              .backgroundColor(this.selectedTabIndex === (idx + 1) ? CommonConstants.COLOR_INK : '#B3FFFFFF')
              .padding({ left: 16, right: 16, top: 8, bottom: 8 })
              .borderRadius(18)
              .onClick(() => {
                const realIdx = idx + 1;
                if (this.selectedTabIndex !== realIdx) {
                  this.selectedTabIndex = realIdx;
                  this.onTabChange(realIdx);
                }
              })
          },
          (tabItem: FeedTabConfig) => tabItem.label
        )
      }
      .padding({ left: 16, right: 16, top: 8, bottom: 8 })
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')
  }
}
