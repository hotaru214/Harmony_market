import { CommonConstants, FeedTabConfig } from '../common/CommonConstants';
import { ListDataSource } from '../viewmodel/ListDataSource';
import { MallStore } from '../viewmodel/MallStore';
import { GoodsListComponent } from './GoodsListComponent';
import { PutDownRefreshLayout } from './PutDownRefreshLayout';

@Component
export struct TabBarsComponent {
  @BuilderParam commonHeader: () => void = this.emptyHeader;
  @BuilderParam featuredHeader: () => void = this.emptyHeader;
  onRefresh: () => Promise<void> = async () => {};

  @State selectedTabIndex: number = 0;

  @Builder
  emptyHeader() {}

  @Builder
  tabLabel(label: string, index: number) {
    Text(label)
      .fontSize(13)
      .fontWeight(this.selectedTabIndex === index ? FontWeight.Bold : FontWeight.Medium)
      .fontColor(this.selectedTabIndex === index ? Color.White : CommonConstants.COLOR_INK2)
      .backgroundColor(this.selectedTabIndex === index ? CommonConstants.COLOR_INK : '#B3FFFFFF')
      .padding({ left: 16, right: 16, top: 8, bottom: 8 })
      .margin({ left: 4, right: 4 })
      .borderRadius(18)
  }

  build() {
    Tabs({ barPosition: BarPosition.Start, index: this.selectedTabIndex }) {
      TabContent() {
        ProductFeedPage({
          tab: CommonConstants.FEED_TABS[0],
          header: () => { this.featuredHeader(); },
          onRefresh: this.onRefresh
        })
      }
      .tabBar(this.tabLabel(CommonConstants.FEED_TABS[0].label, 0))

      ForEach(CommonConstants.FEED_TABS.slice(1), (tab: FeedTabConfig, index: number) => {
        TabContent() {
          ProductFeedPage({
            tab: tab,
            header: () => { this.commonHeader(); },
            onRefresh: this.onRefresh
          })
        }
        .tabBar(this.tabLabel(tab.label, index + 1))
      }, (tab: FeedTabConfig) => tab.categoryQuery)
    }
    .width('100%')
    .height('100%')
    .barHeight(44)
    .barMode(BarMode.Scrollable, { margin: 12 })
    .scrollable(false)
    .onChange((index: number) => {
      this.selectedTabIndex = index;
    })
  }
}

@Component
struct ProductFeedPage {
  tab: FeedTabConfig = CommonConstants.FEED_TABS[0];
  @BuilderParam header: () => void = this.emptyHeader;
  onRefresh: () => Promise<void> = async () => {};

  @State refreshState: number = 0;
  @State pullOffset: number = 0;
  @State hasMore: boolean = false;
  @State isLoadingMore: boolean = false;
  @State isEmpty: boolean = true;
  @State loadError: string = '';

  private store: MallStore = MallStore.getInstance();
  private feedDataSource: ListDataSource = new ListDataSource();
  private outerScroller: Scroller = new Scroller();
  private currentPage: number = 1;
  private feedVersion: number = 0;
  private touchStartY: number = 0;
  private isPullingDown: boolean = false;

  aboutToAppear(): void {
    this.reloadFeed();
  }

  private async reloadFeed(): Promise<boolean> {
    const version = ++this.feedVersion;
    this.isLoadingMore = false;
    this.loadError = '';
    try {
      const response = await this.store.fetchProducts(
        this.tab.categoryQuery, '', 'default', 1, CommonConstants.FEED_PAGE_SIZE
      );
      if (version !== this.feedVersion) {
        return false;
      }
      this.currentPage = 1;
      this.feedDataSource.reloadData(response.items);
      this.isEmpty = response.items.length === 0;
      this.hasMore = response.has_more && this.feedDataSource.totalCount() < CommonConstants.MAX_FEED_COUNT;
      return true;
    } catch (err) {
      if (version === this.feedVersion) {
        this.loadError = '无法连接商城后端服务，请在“我的”页检查服务地址或确认 FastAPI 已启动';
        this.isEmpty = this.feedDataSource.totalCount() === 0;
      }
      return false;
    }
  }

  private async loadMoreFeed(): Promise<void> {
    if (this.refreshState === 3 || this.isLoadingMore || !this.hasMore) {
      return;
    }
    this.isLoadingMore = true;
    const version = this.feedVersion;
    const nextPage = this.currentPage + 1;
    try {
      const response = await this.store.fetchProducts(
        this.tab.categoryQuery, '', 'default', nextPage, CommonConstants.FEED_PAGE_SIZE
      );
      if (version !== this.feedVersion) {
        return;
      }
      this.feedDataSource.appendData(response.items);
      this.currentPage = nextPage;
      this.hasMore = response.has_more && this.feedDataSource.totalCount() < CommonConstants.MAX_FEED_COUNT;
    } catch (err) {
      if (version === this.feedVersion) {
        this.store.showToast('加载更多失败');
      }
    } finally {
      if (version === this.feedVersion) {
        this.isLoadingMore = false;
      }
    }
  }

  private async triggerRefresh(): Promise<void> {
    this.refreshState = 3;
    try {
      const results = await Promise.all([this.reloadFeed(), this.onRefresh()]);
      if (results[0]) {
        this.store.showToast('商品已刷新');
      } else if (!this.isEmpty) {
        this.store.showToast('刷新失败，请重试');
      }
    } finally {
      this.refreshState = 0;
      this.pullOffset = 0;
    }
  }

  private handleScrollTouch(event: TouchEvent): void {
    if (this.refreshState === 3) {
      return;
    }
    const yOffset = this.outerScroller.currentOffset().yOffset;
    if (event.type === TouchType.Down) {
      this.touchStartY = event.touches[0].y;
      this.isPullingDown = yOffset <= 2;
    } else if (event.type === TouchType.Move) {
      if (!this.isPullingDown && yOffset <= 2) {
        this.touchStartY = event.touches[0].y;
        this.isPullingDown = true;
      }
      if (this.isPullingDown) {
        const delta = event.touches[0].y - this.touchStartY;
        if (delta > 8 && yOffset <= 2) {
          this.pullOffset = delta;
          this.refreshState = delta >= CommonConstants.REFRESH_TRIGGER_OFFSET ? 2 : 1;
        } else if (delta <= 0) {
          this.pullOffset = 0;
          this.refreshState = 0;
        }
      }
    } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
      this.isPullingDown = false;
      if (event.type === TouchType.Up && this.refreshState === 2) {
        this.triggerRefresh();
      } else {
        this.refreshState = 0;
        this.pullOffset = 0;
      }
    }
  }

  @Builder
  emptyHeader() {}

  build() {
    Scroll(this.outerScroller) {
      Column() {
        PutDownRefreshLayout({
          refreshState: this.refreshState,
          pullOffset: this.pullOffset
        })

        this.header()

        Row() {
          Text(this.tab.label)
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
          Blank()
          Text('下拉刷新 · 触底提示')
            .fontSize(11.5)
            .fontColor(CommonConstants.COLOR_INK3)
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 14, bottom: 4 })

        GoodsListComponent({
          dataSource: this.feedDataSource,
          hasMore: this.hasMore,
          isLoadingMore: this.isLoadingMore,
          isEmpty: this.isEmpty,
          loadError: this.loadError,
          onLoadMore: () => {
            this.loadMoreFeed();
          },
          onRetry: () => {
            this.triggerRefresh();
          }
        })
          .height('86%')
      }
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .onTouch((event: TouchEvent) => {
      this.handleScrollTouch(event);
    })
  }
}
