import { CommonConstants } from '../common/CommonConstants';
import { CategoryItem, DetailNavParam, ProductItem } from '../model/MallModels';
import { PriceCalculator } from '../model/PriceCalculator';
import { MallStore } from '../viewmodel/MallStore';

@Component
export struct CategoryView {
  @StorageProp('mall_store_tick') @Watch('onStoreTick') storeTick: number = 0;
  @StorageProp('mall_category_idx') @Watch('onExternalCatChange') externalCatIdx: number = 0;

  @State categories: CategoryItem[] = [];
  @State selectedCatIdx: number = 0;
  @State selectedSort: number = 0; // 0: default, 1: sold, 2: price_asc
  @State products: ProductItem[] = [];
  @State isLoading: boolean = false;
  @State loadError: string = '';

  private store: MallStore = MallStore.getInstance();
  private listScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    this.selectedCatIdx = this.store.selectedCategoryIndex;
    this.categories = this.store.categories.slice();
    this.loadCategoryProducts();
  }

  onStoreTick(): void {
    if (this.store.categories.length > 0 && this.categories.length === 0) {
      this.categories = this.store.categories.slice();
      this.loadCategoryProducts();
    }
  }

  onExternalCatChange(): void {
    if (this.externalCatIdx !== this.selectedCatIdx) {
      this.selectedCatIdx = this.externalCatIdx;
      this.selectedSort = 0;
      this.loadCategoryProducts();
    }
  }

  private getSortParam(): string {
    if (this.selectedSort === 1) {
      return 'sold';
    }
    if (this.selectedSort === 2) {
      return 'price_asc';
    }
    return 'default';
  }

  async loadCategoryProducts(): Promise<void> {
    if (this.categories.length === 0) {
      await this.store.loadCategories();
      this.categories = this.store.categories.slice();
    }
    if (this.categories.length === 0) {
      return;
    }
    const safeIdx = Math.min(this.selectedCatIdx, this.categories.length - 1);
    const catId = this.categories[safeIdx].id;
    this.isLoading = true;
    this.loadError = '';
    try {
      const resp = await this.store.fetchProducts(catId, '', this.getSortParam(), 1, 30);
      this.products = resp.items;
      this.listScroller.scrollTo({ xOffset: 0, yOffset: 0 });
    } catch (err) {
      this.loadError = '商品加载失败，请检查后端连接';
    } finally {
      this.isLoading = false;
    }
  }

  private getCurrentCategory(): CategoryItem | null {
    if (this.categories.length === 0) {
      return null;
    }
    const safeIdx = Math.min(this.selectedCatIdx, this.categories.length - 1);
    return this.categories[safeIdx];
  }

  build() {
    Column() {
      // 顶部搜索栏
      Row({ space: 8 }) {
        Text('🔍')
          .fontSize(15)
        Text('搜索全品类商品')
          .fontSize(14)
          .fontColor(CommonConstants.COLOR_INK3)
          .layoutWeight(1)
      }
      .width('100%')
      .height(44)
      .padding({ left: 16, right: 16 })
      .backgroundColor('#FFFFFF')
      .borderRadius(22)
      .margin({ top: 10, bottom: 12 })
      .onClick(() => {
        this.store.navPathStack.pushPathByName('SearchPage', null);
      })

      // 左右联动主体
      Row() {
        // 左侧品类导航
        List({ space: 4 }) {
          ForEach(this.categories, (cat: CategoryItem, idx: number) => {
            ListItem() {
              Column({ space: 4 }) {
                Text(cat.emoji)
                  .fontSize(22)
                  .width(42)
                  .height(42)
                  .textAlign(TextAlign.Center)
                  .backgroundColor(this.selectedCatIdx === idx ? CommonConstants.getThemeBg(cat.bg_theme) : Color.Transparent)
                  .borderRadius(14)
                Text(cat.name)
                  .fontSize(11.5)
                  .fontWeight(this.selectedCatIdx === idx ? FontWeight.Bold : FontWeight.Normal)
                  .fontColor(this.selectedCatIdx === idx ? CommonConstants.COLOR_INK : CommonConstants.COLOR_INK2)
              }
              .width('100%')
              .padding({ top: 10, bottom: 10 })
              .border({
                width: { left: this.selectedCatIdx === idx ? 3 : 0 },
                color: CommonConstants.COLOR_INK
              })
              .onClick(() => {
                this.selectedCatIdx = idx;
                this.selectedSort = 0;
                this.store.selectedCategoryIndex = idx;
                AppStorage.setOrCreate<number>('mall_category_idx', idx);
                this.loadCategoryProducts();
              })
            }
          }, (cat: CategoryItem) => cat.id)
        }
        .width(86)
        .height('100%')
        .scrollBar(BarState.Off)

        // 右侧列表区域
        Column() {
          if (this.getCurrentCategory() !== null) {
            Row() {
              Column({ space: 6 }) {
                Text(this.getCurrentCategory()!.name)
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(CommonConstants.COLOR_INK)
                Text(this.getCurrentCategory()!.slogan)
                  .fontSize(12)
                  .fontColor(CommonConstants.COLOR_INK2)
                  .maxLines(2)
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Text(this.getCurrentCategory()!.emoji)
                .fontSize(48)
            }
            .width('100%')
            .padding(16)
            .backgroundColor(CommonConstants.getThemeBg(this.getCurrentCategory()!.bg_theme))
            .borderRadius(22)
          }

          // 排序选项卡
          Row({ space: 18 }) {
            ForEach(['综合', '销量', '价格从低到高'], (label: string, sIdx: number) => {
              Text(label)
                .fontSize(13)
                .fontWeight(this.selectedSort === sIdx ? FontWeight.Bold : FontWeight.Normal)
                .fontColor(this.selectedSort === sIdx ? CommonConstants.COLOR_INK : CommonConstants.COLOR_INK3)
                .padding({ top: 12, bottom: 10 })
                .onClick(() => {
                  this.selectedSort = sIdx;
                  this.loadCategoryProducts();
                })
            }, (label: string) => label)
          }
          .width('100%')
          .padding({ left: 4 })

          if (this.isLoading) {
            Column() {
              LoadingProgress()
                .width(28)
                .height(28)
              Text('加载中...')
                .fontSize(12)
                .fontColor(CommonConstants.COLOR_INK3)
                .margin({ top: 6 })
            }
            .width('100%')
            .layoutWeight(1)
            .justifyContent(FlexAlign.Center)
          } else if (this.loadError.length > 0) {
            Column({ space: 10 }) {
              Text(this.loadError)
                .fontSize(13)
                .fontColor(CommonConstants.COLOR_INK2)
              Button('重新加载')
                .fontSize(13)
                .backgroundColor(CommonConstants.COLOR_INK)
                .fontColor(Color.White)
                .height(34)
                .onClick(() => {
                  this.loadCategoryProducts();
                })
            }
            .width('100%')
            .layoutWeight(1)
            .justifyContent(FlexAlign.Center)
          } else {
            List({ space: 10, scroller: this.listScroller }) {
              ForEach(this.products, (item: ProductItem) => {
                ListItem() {
                  Row({ space: 12 }) {
                    Stack() {
                      Text(item.emoji)
                        .fontSize(38)
                    }
                    .width(82)
                    .height(82)
                    .backgroundColor(CommonConstants.getThemeBg(item.bg_theme))
                    .borderRadius(16)

                    Column({ space: 4 }) {
                      Text(item.name)
                        .fontSize(14)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(CommonConstants.COLOR_INK)
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                      Text(item.sub)
                        .fontSize(11.5)
                        .fontColor(CommonConstants.COLOR_INK3)
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })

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

                      Row() {
                        Row({ space: 4 }) {
                          Text(`¥${PriceCalculator.formatMoney(item.price)}`)
                            .fontSize(16)
                            .fontWeight(FontWeight.Bold)
                            .fontColor(CommonConstants.COLOR_INK)
                          Text(`¥${PriceCalculator.formatMoney(item.orig_price)}`)
                            .fontSize(11)
                            .fontColor(CommonConstants.COLOR_INK3)
                            .decoration({ type: TextDecorationType.LineThrough })
                        }
                        .alignItems(VerticalAlign.Bottom)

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
                      .margin({ top: 4 })
                    }
                    .layoutWeight(1)
                    .alignItems(HorizontalAlign.Start)
                  }
                  .width('100%')
                  .padding(10)
                  .backgroundColor('#FFFFFF')
                  .borderRadius(20)
                  .onClick(() => {
                    const param: DetailNavParam = { productId: item.id };
                    this.store.navPathStack.pushPathByName('GoodsDetailPage', param);
                  })
                }
              }, (item: ProductItem) => `${item.id}_${this.selectedSort}`)

              ListItem() {
                Text(`— 共 ${this.products.length} 件商品 —`)
                  .fontSize(12)
                  .fontColor(CommonConstants.COLOR_INK3)
                  .width('100%')
                  .textAlign(TextAlign.Center)
                  .padding({ top: 12, bottom: 24 })
              }
            }
            .layoutWeight(1)
            .width('100%')
            .scrollBar(BarState.Off)
            .edgeEffect(EdgeEffect.Spring)
          }
        }
        .layoutWeight(1)
        .height('100%')
        .padding({ left: 6 })
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .padding({ left: 12, right: 12 })
    .backgroundColor(CommonConstants.COLOR_BG_PAGE)
  }
}
