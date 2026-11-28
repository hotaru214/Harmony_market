import { CommonConstants } from '../common/CommonConstants';
import { DetailNavParam, ProductItem } from '../model/MallModels';
import { PriceCalculator } from '../model/PriceCalculator';
import { MallStore } from '../viewmodel/MallStore';

@Component
export struct FavoritesPage {
  @StorageProp('mall_store_tick') @Watch('syncFavs') storeTick: number = 0;
  @State items: ProductItem[] = [];

  private store: MallStore = MallStore.getInstance();

  aboutToAppear(): void {
    this.store.loadFavorites();
    this.syncFavs();
  }

  syncFavs(): void {
    this.items = this.store.favorites.slice();
  }

  build() {
    NavDestination() {
      if (this.items.length === 0) {
        Column({ space: 12 }) {
          Text('🤍')
            .fontSize(48)
            .width(96)
            .height(96)
            .textAlign(TextAlign.Center)
            .backgroundColor(CommonConstants.COLOR_PEACH_LIGHT)
            .borderRadius(32)
          Text('还没有收藏商品')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
          Text('在商品详情页点击爱心，即可随时回来查看')
            .fontSize(12.5)
            .fontColor(CommonConstants.COLOR_INK3)
          Button('去逛逛')
            .backgroundColor(CommonConstants.COLOR_INK)
            .fontColor(Color.White)
            .borderRadius(22)
            .height(42)
            .padding({ left: 28, right: 28 })
            .onClick(() => {
              this.store.navPathStack.clear();
              this.store.switchTab(0);
            })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        List({ space: 10 }) {
          ForEach(this.items, (item: ProductItem) => {
            ListItem() {
              Row({ space: 12 }) {
                Stack() {
                  Text(item.emoji).fontSize(38)
                }
                .width(76)
                .height(76)
                .backgroundColor(CommonConstants.getThemeBg(item.bg_theme))
                .borderRadius(16)

                Column({ space: 4 }) {
                  Text(item.name)
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text(item.sub)
                    .fontSize(11.5)
                    .fontColor(CommonConstants.COLOR_INK3)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  Row() {
                    Text(`¥${PriceCalculator.formatMoney(item.price)}`)
                      .fontSize(16)
                      .fontWeight(FontWeight.Bold)
                    Blank()
                    Text('取消收藏')
                      .fontSize(11.5)
                      .fontColor(CommonConstants.COLOR_INK2)
                      .backgroundColor('#0F141414')
                      .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                      .borderRadius(12)
                      .onClick(() => {
                        this.store.toggleFavorite(item.id);
                      })
                  }
                  .width('100%')
                  .margin({ top: 6 })
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)
              }
              .width('100%')
              .padding(12)
              .backgroundColor('#FFFFFF')
              .borderRadius(20)
              .onClick(() => {
                const param: DetailNavParam = { productId: item.id };
                this.store.navPathStack.pushPathByName('GoodsDetailPage', param);
              })
            }
          }, (item: ProductItem) => `fav_${item.id}`)
        }
        .width('100%')
        .height('100%')
        .padding({ left: 12, right: 12, top: 8, bottom: 20 })
      }
    }
    .title('我的收藏')
    .backgroundColor(CommonConstants.COLOR_BG_PAGE)
  }
}
