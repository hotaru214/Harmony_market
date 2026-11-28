import { CommonConstants } from '../common/CommonConstants';
import {
  AddressNavParam,
  CategoryItem,
  DetailNavParam,
  LoginNavParam,
  ProductItem
} from '../model/MallModels';
import { PriceCalculator } from '../model/PriceCalculator';
import { ListDataSource } from '../viewmodel/ListDataSource';
import { MallStore } from '../viewmodel/MallStore';
import { GoodsListComponent } from './GoodsListComponent';
import { PutDownRefreshLayout } from './PutDownRefreshLayout';
import { TabBarsComponent } from './TabBarsComponent';

@Component
export struct HomeView {
  @StorageProp('mall_store_tick') @Watch('onStoreTick') storeTick: number = 0;
  @StorageProp('mall_is_logged_in') isLoggedIn: boolean = false;
  @StorageProp('mall_user_nickname') userNickname: string = '游客模式';

  @State selectedTabIndex: number = 0;
  @State refreshState: number = 0;
  @State pullOffset: number = 0;
  @State hasMore: boolean = false;
  @State isLoadingMore: boolean = false;
  @State isEmpty: boolean = true;
  @State loadError: string = '';
  @State deals: ProductItem[] = [];
  @State categories: CategoryItem[] = [];
  @State deliveryAddressShort: string = '上海市静安区';
  @State countdownSec: number = 2 * 3600 + 14 * 60 + 33;

  private store: MallStore = MallStore.getInstance();
  private feedDataSource: ListDataSource = new ListDataSource();
  private outerScroller: Scroller = new Scroller();
  private currentPage: number = 1;
  private touchStartY: number = 0;
  private isPullingDown: boolean = false;
  private timerId: number = -1;

  aboutToAppear(): void {
    this.syncStoreBindings();
    this.loadInitialData();
    this.timerId = setInterval(() => {
      if (this.countdownSec > 0) {
        this.countdownSec--;
      }
    }, 1000);
  }

  aboutToDisappear(): void {
    if (this.timerId !== -1) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
  }

  onStoreTick(): void {
    this.syncStoreBindings();
  }

  private syncStoreBindings(): void {
    this.categories = this.store.categories.slice();
    this.deliveryAddressShort = this.store.isLoggedIn()
      ? (this.store.getSelectedAddress()?.short_name ?? '请选择地址')
      : '上海市静安区';
  }

  private formatCountdown(): string {
    const h = Math.floor(this.countdownSec / 3600);
    const m = Math.floor((this.countdownSec % 3600) / 60);
    const s = this.countdownSec % 60;
    const hh = h < 10 ? `0${h}` : `${h}`;
    const mm = m < 10 ? `0${m}` : `${m}`;
    const ss = s < 10 ? `0${s}` : `${s}`;
    return `${hh}:${mm}:${ss}`;
  }

  async loadInitialData(): Promise<void> {
    await this.store.loadCategories();
    this.categories = this.store.categories.slice();
    try {
      const dealsResp = await this.store.fetchProducts('', '', 'default', 1, 8, true);
      this.deals = dealsResp.items;
    } catch (err) {
      // Handled by feed load error below
    }
    await this.reloadFeed();
  }

  async reloadFeed(): Promise<void> {
    this.currentPage = 1;
    this.hasMore = false;
    this.loadError = '';
    const tabConfig = CommonConstants.FEED_TABS[this.selectedTabIndex];
    try {
      const resp = await this.store.fetchProducts(
        tabConfig.categoryQuery,
        '',
        'default',
        1,
        CommonConstants.FEED_PAGE_SIZE
      );
      this.feedDataSource.reloadData(resp.items);
      this.isEmpty = resp.items.length === 0;
      this.hasMore = resp.has_more && this.feedDataSource.totalCount() < CommonConstants.MAX_FEED_COUNT;
    } catch (err) {
      this.loadError = '无法连接商城后端服务，请在“我的”页检查服务地址或确认 FastAPI 已启动';
      this.isEmpty = this.feedDataSource.totalCount() === 0;
    }
  }

  async loadMoreFeed(): Promise<void> {
    if (this.isLoadingMore || !this.hasMore) {
      return;
    }
    this.isLoadingMore = true;
    const nextPage = this.currentPage + 1;
    const tabConfig = CommonConstants.FEED_TABS[this.selectedTabIndex];
    try {
      const resp = await this.store.fetchProducts(
        tabConfig.categoryQuery,
        '',
        'default',
        nextPage,
        CommonConstants.FEED_PAGE_SIZE
      );
      this.feedDataSource.appendData(resp.items);
      this.currentPage = nextPage;
      this.hasMore = resp.has_more && this.feedDataSource.totalCount() < CommonConstants.MAX_FEED_COUNT;
    } catch (err) {
      this.store.showToast('加载更多失败');
    } finally {
      this.isLoadingMore = false;
    }
  }

  private async triggerRefresh(): Promise<void> {
    this.refreshState = 3;
    await this.loadInitialData();
    this.refreshState = 0;
    this.pullOffset = 0;
    this.store.showToast('推荐商品已刷新');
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
      if (this.refreshState === 2) {
        this.triggerRefresh();
      } else {
        this.refreshState = 0;
        this.pullOffset = 0;
      }
      this.isPullingDown = false;
    }
  }

  build() {
    Column() {
      // 顶部品牌栏与登录状态入口
      Row() {
        Row({ space: 8 }) {
          Column()
            .width(20)
            .height(20)
            .borderRadius(7)
            .linearGradient({
              angle: 135,
              colors: [[CommonConstants.COLOR_PEACH, 0.0], [CommonConstants.COLOR_LILAC, 0.55], [CommonConstants.COLOR_LIME, 1.0]]
            })
          Text(CommonConstants.BRAND_NAME)
            .fontSize(19)
            .fontWeight(FontWeight.Bold)
            .fontColor(CommonConstants.COLOR_INK)
        }

        Blank()

        Text(this.isLoggedIn ? `Hi, ${this.userNickname}` : '登录 / 注册')
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.isLoggedIn ? CommonConstants.COLOR_INK : Color.White)
          .backgroundColor(this.isLoggedIn ? '#FFFFFF' : CommonConstants.COLOR_INK)
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .borderRadius(14)
          .onClick(() => {
            if (this.isLoggedIn) {
              this.store.switchTab(3);
            } else {
              const param: LoginNavParam = { isRegister: false };
              this.store.navPathStack.pushPathByName('LoginPage', param);
            }
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 10, bottom: 6 })

      // 外层可滚动容器，嵌套内层 LazyForEach List 实现联动与触底回弹
      Scroll(this.outerScroller) {
        Column() {
          PutDownRefreshLayout({
            refreshState: this.refreshState,
            pullOffset: this.pullOffset
          })

          // 定位条 + 搜索框
          Column({ space: 10 }) {
            Row({ space: 4 }) {
              Text(`📍 配送至：${this.deliveryAddressShort}`)
                .fontSize(13)
                .fontColor(CommonConstants.COLOR_INK2)
              Text('›')
                .fontSize(14)
                .fontColor(CommonConstants.COLOR_INK3)
            }
            .width('100%')
            .padding({ left: 4 })
            .onClick(() => {
              this.store.requireAuth(() => {
                const param: AddressNavParam = { selectMode: true };
                this.store.navPathStack.pushPathByName('AddressPage', param);
              });
            })

            Row({ space: 8 }) {
              Text('🔍')
                .fontSize(15)
              Text('搜索“Mate 80”“机械键盘”“风衣”')
                .fontSize(13.5)
                .fontColor(CommonConstants.COLOR_INK3)
                .layoutWeight(1)
              Text('搜索')
                .fontSize(12.5)
                .fontColor(Color.White)
                .backgroundColor(CommonConstants.COLOR_INK)
                .padding({ left: 14, right: 14, top: 7, bottom: 7 })
                .borderRadius(16)
            }
            .width('100%')
            .height(44)
            .padding({ left: 14, right: 6 })
            .backgroundColor('#FFFFFF')
            .borderRadius(22)
            .onClick(() => {
              this.store.navPathStack.pushPathByName('SearchPage', null);
            })
          }
          .width('100%')
          .padding({ left: 14, right: 14, top: 4 })

          // 仅在“精选推荐”页签展示活动 Hero 与限时特惠（其余品类保持简洁列表）
          if (this.selectedTabIndex === 0) {
            Row({ space: 12 }) {
              Column({ space: 6 }) {
                Text('星选品质百货 · 官方正品保障')
                  .fontSize(11)
                  .fontColor(CommonConstants.COLOR_INK2)
                Text('全品类好物严选\n一站式省心购齐')
                  .fontSize(20)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(CommonConstants.COLOR_INK)
                  .lineHeight(26)
                Row({ space: 6 }) {
                  Text('多品类精选')
                    .fontSize(10.5)
                    .backgroundColor('#B3FFFFFF')
                    .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                    .borderRadius(8)
                  Text('7天无理由')
                    .fontSize(10.5)
                    .backgroundColor('#B3FFFFFF')
                    .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                    .borderRadius(8)
                }
                .margin({ top: 4 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Text('🛍️')
                .fontSize(42)
                .width(78)
                .height(78)
                .textAlign(TextAlign.Center)
                .backgroundColor('#B3FFFFFF')
                .borderRadius(24)
            }
            .width('92%')
            .padding(18)
            .margin({ top: 14 })
            .borderRadius(26)
            .linearGradient({
              angle: 125,
              colors: [['#FFD9CE', 0.0], ['#E1DBFF', 0.55], ['#D5F3E4', 1.0]]
            })

            // 6大品类快捷宫格
            if (this.categories.length > 0) {
              Row() {
                ForEach(this.categories, (cat: CategoryItem, idx: number) => {
                  Column({ space: 6 }) {
                    Text(cat.emoji)
                      .fontSize(22)
                      .width(44)
                      .height(44)
                      .textAlign(TextAlign.Center)
                      .backgroundColor(CommonConstants.getThemeBg(cat.bg_theme))
                      .borderRadius(16)
                    Text(cat.name.slice(0, 2))
                      .fontSize(11)
                      .fontColor(CommonConstants.COLOR_INK2)
                  }
                  .layoutWeight(1)
                  .onClick(() => {
                    this.store.openCategory(idx);
                  })
                }, (cat: CategoryItem) => cat.id)
              }
              .width('94%')
              .margin({ top: 16 })
            }

            // 限时特惠横滑区
            if (this.deals.length > 0) {
              Row({ space: 8 }) {
                Text('限时特惠')
                  .fontSize(17)
                  .fontWeight(FontWeight.Bold)
                Text(this.formatCountdown())
                  .fontSize(11.5)
                  .fontColor(Color.White)
                  .backgroundColor(CommonConstants.COLOR_INK)
                  .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                  .borderRadius(8)
                Blank()
                Text('全部 ›')
                  .fontSize(12)
                  .fontColor(CommonConstants.COLOR_INK3)
                  .onClick(() => {
                    this.store.openCategory(0);
                  })
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 18, bottom: 8 })

              Scroll() {
                Row({ space: 10 }) {
                  ForEach(this.deals, (deal: ProductItem) => {
                    Column({ space: 6 }) {
                      Row() {
                        Text(deal.emoji)
                          .fontSize(42)
                      }
                      .width('100%')
                      .height(90)
                      .justifyContent(FlexAlign.Center)
                      .backgroundColor(CommonConstants.getThemeBg(deal.bg_theme))
                      .borderRadius(14)

                      Text(deal.name)
                        .fontSize(12.5)
                        .fontWeight(FontWeight.Bold)
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                        .width('100%')

                      Row() {
                        Text(`¥${PriceCalculator.formatMoney(deal.price)}`)
                          .fontSize(15)
                          .fontWeight(FontWeight.Bold)
                        Blank()
                        Text('+')
                          .fontSize(15)
                          .fontWeight(FontWeight.Bold)
                          .fontColor(Color.White)
                          .width(24)
                          .height(24)
                          .textAlign(TextAlign.Center)
                          .backgroundColor(CommonConstants.COLOR_INK)
                          .borderRadius(12)
                          .onClick(() => {
                            this.store.requireAuth(() => {
                              this.store.addToCart(deal.id, 0, 1);
                            });
                          })
                      }
                      .width('100%')
                    }
                    .width(124)
                    .padding(8)
                    .backgroundColor('#FFFFFF')
                    .borderRadius(18)
                    .onClick(() => {
                      const param: DetailNavParam = { productId: deal.id };
                      this.store.navPathStack.pushPathByName('GoodsDetailPage', param);
                    })
                  }, (deal: ProductItem) => `deal_${deal.id}`)
                }
                .padding({ left: 14, right: 14, bottom: 6 })
              }
              .scrollable(ScrollDirection.Horizontal)
              .scrollBar(BarState.Off)
              .width('100%')
            }
          }

          // 商品推荐栏标题 + 顶部多品类 Tabs
          Row() {
            Text(CommonConstants.FEED_TABS[this.selectedTabIndex].label)
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
            Blank()
            Text('下拉刷新 · 触底提示')
              .fontSize(11.5)
              .fontColor(CommonConstants.COLOR_INK3)
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 14, bottom: 4 })

          TabBarsComponent({
            selectedTabIndex: $selectedTabIndex,
            onTabChange: () => {
              this.reloadFeed();
            }
          })

          // 核心懒加载列表区域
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
              this.loadInitialData();
            }
          })
            .height('86%')
        }
        .width('100%')
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .onTouch((event: TouchEvent) => {
        this.handleScrollTouch(event);
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(CommonConstants.COLOR_BG_PAGE)
  }
}
