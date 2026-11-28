import { CommonConstants } from '../common/CommonConstants';
import { DetailNavParam, ProductItem } from '../model/MallModels';
import { PriceCalculator } from '../model/PriceCalculator';
import { ListDataSource } from '../viewmodel/ListDataSource';
import { MallStore } from '../viewmodel/MallStore';

@Component
export struct GoodsListComponent {
  dataSource: ListDataSource = new ListDataSource();
  @Prop hasMore: boolean = true;
  @Prop isLoadingMore: boolean = false;
  @Prop isEmpty: boolean = false;
  @Prop loadError: string = '';

  onLoadMore: () => void = () => {};
  onRetry: () => void = () => {};

  private store: MallStore = MallStore.getInstance();

  @Builder
  listFooter() {
    Row({ space: 8 }) {
      if (this.isLoadingMore) {
        LoadingProgress()
          .width(18)
          .height(18)
          .color(CommonConstants.COLOR_INK)
        Text('正在懒加载更多商品...')
          .fontSize(12)
          .fontColor(CommonConstants.COLOR_INK3)
      } else if (this.hasMore) {
        Text('上滑懒加载更多商品')
          .fontSize(12)
          .fontColor(CommonConstants.COLOR_INK3)
      } else {
        Text('— 已经到底了 —')
          .fontSize(12)
          .fontColor(CommonConstants.COLOR_INK3)
      }
    }
    .width('100%')
    .height(56)
    .justifyContent(FlexAlign.Center)
    .alignItems(VerticalAlign.Center)
  }

  build() {
    if (this.loadError.length > 0 && this.isEmpty) {
      Column({ space: 10 }) {
        Text('📡')
          .fontSize(42)
        Text(this.loadError)
          .fontSize(13)
          .fontColor(CommonConstants.COLOR_INK2)
          .textAlign(TextAlign.Center)
        Button('重新连接加载')
          .height(36)
          .backgroundColor(CommonConstants.COLOR_INK)
          .fontColor(Color.White)
          .fontSize(13)
          .borderRadius(18)
          .onClick(() => {
            this.onRetry();
          })
      }
      .width('100%')
      .padding({ top: 36, bottom: 36, left: 20, right: 20 })
    } else {
      List({ space: 10 }) {
        ListItemGroup({ footer: () => { this.listFooter(); } }) {
          LazyForEach(
            this.dataSource,
            (item: ProductItem, index: number) => {
              ListItem() {
                Column({ space: 6 }) {
                  Stack({ alignContent: Alignment.TopStart }) {
                    Row() {
                      Text(item.emoji)
                        .fontSize(index % 2 === 0 ? 58 : 64)
                    }
                    .width('100%')
                    .height(index % 2 === 0 ? 132 : 148)
                    .justifyContent(FlexAlign.Center)
                    .backgroundColor(CommonConstants.getThemeBg(item.bg_theme))
                    .borderRadius(18)

                    Text(item.cat_name.slice(0, 2))
                      .fontSize(10)
                      .fontColor(CommonConstants.COLOR_INK)
                      .backgroundColor('#D9FFFFFF')
                      .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                      .borderRadius(9)
                      .margin({ left: 8, top: 8 })
                  }
                  .width('100%')

                  Text(item.name)
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(CommonConstants.COLOR_INK)
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .width('100%')

                  Text(item.sub)
                    .fontSize(11)
                    .fontColor(CommonConstants.COLOR_INK3)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .width('100%')

                  Row({ space: 4 }) {
                    ForEach(item.tags.slice(0, 2), (tag: string, tIdx: number) => {
                      Text(tag)
                        .fontSize(10)
                        .fontColor(CommonConstants.getTagText(tIdx))
                        .backgroundColor(CommonConstants.getTagBg(tIdx))
                        .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                        .borderRadius(6)
                    }, (tag: string) => tag)
                  }
                  .width('100%')

                  Row() {
                    Text(`¥${PriceCalculator.formatMoney(item.price)}`)
                      .fontSize(17)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(CommonConstants.COLOR_INK)
                    Blank()
                    Text('+')
                      .fontSize(17)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(Color.White)
                      .width(28)
                      .height(28)
                      .textAlign(TextAlign.Center)
                      .backgroundColor(CommonConstants.COLOR_INK)
                      .borderRadius(14)
                      .onClick(() => {
                        this.store.requireAuth(() => {
                          this.store.addToCart(item.id, 0, 1).catch(() => {
                            this.store.showToast('加入购物车失败');
                          });
                        });
                      })
                  }
                  .width('100%')
                  .margin({ top: 2 })
                }
                .width('100%')
                .padding(8)
                .backgroundColor('#FFFFFF')
                .borderRadius(22)
                .onClick(() => {
                  const param: DetailNavParam = { productId: item.id };
                  this.store.navPathStack.pushPathByName('GoodsDetailPage', param);
                })
              }
            },
            (item: ProductItem) => `${item.id}`
          )
        }
      }
      .lanes(2, 10)
      .width('100%')
      .height('100%')
      .padding({ left: 12, right: 12, top: 4 })
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .nestedScroll({
        scrollForward: NestedScrollMode.PARENT_FIRST,
        scrollBackward: NestedScrollMode.SELF_FIRST
      })
      .onReachEnd(() => {
        if (this.dataSource.totalCount() > 0 && this.hasMore && !this.isLoadingMore) {
          this.onLoadMore();
        }
      })
    }
  }
}
