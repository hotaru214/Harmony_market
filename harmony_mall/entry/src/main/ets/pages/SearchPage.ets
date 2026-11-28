import { CommonConstants } from '../common/CommonConstants';
import { DetailNavParam, ProductItem } from '../model/MallModels';
import { PriceCalculator } from '../model/PriceCalculator';
import { MallStore } from '../viewmodel/MallStore';

@Component
export struct SearchPage {
  @State keyword: string = '';
  @State history: string[] = [];
  @State results: ProductItem[] = [];
  @State isSearching: boolean = false;
  @State hasSearched: boolean = false;

  private store: MallStore = MallStore.getInstance();
  private hotKeywords: string[] = ['Mate 80', '机械键盘', '防晒乳', '记忆棉枕', '瑜伽垫', '风衣'];

  aboutToAppear(): void {
    this.history = this.store.searchHistory.slice();
  }

  async performSearch(kw: string): Promise<void> {
    const trimmed = kw.trim();
    this.keyword = kw;
    if (trimmed.length === 0) {
      this.results = [];
      this.hasSearched = false;
      return;
    }
    this.isSearching = true;
    this.hasSearched = true;
    this.store.addSearchHistory(trimmed);
    this.history = this.store.searchHistory.slice();
    try {
      const resp = await this.store.fetchProducts('', trimmed, 'default', 1, 30);
      this.results = resp.items;
    } catch (err) {
      this.store.showToast('搜索失败，请检查网络');
    } finally {
      this.isSearching = false;
    }
  }

  build() {
    NavDestination() {
      Column() {
        // 搜索框
        Row({ space: 8 }) {
          Text('🔍')
            .fontSize(15)
          TextInput({ text: this.keyword, placeholder: '搜索手机、服饰、居家、美妆、运动' })
            .layoutWeight(1)
            .height(40)
            .backgroundColor(Color.Transparent)
            .onChange((val: string) => {
              this.keyword = val;
              if (val.trim().length === 0) {
                this.hasSearched = false;
                this.results = [];
              }
            })
            .onSubmit(() => {
              this.performSearch(this.keyword);
            })

          if (this.keyword.length > 0) {
            Text('✕')
              .fontSize(14)
              .fontColor(CommonConstants.COLOR_INK3)
              .padding(4)
              .onClick(() => {
                this.keyword = '';
                this.hasSearched = false;
                this.results = [];
              })
          }

          Text('搜索')
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor(Color.White)
            .backgroundColor(CommonConstants.COLOR_INK)
            .padding({ left: 14, right: 14, top: 8, bottom: 8 })
            .borderRadius(16)
            .onClick(() => {
              this.performSearch(this.keyword);
            })
        }
        .width('94%')
        .height(46)
        .padding({ left: 14, right: 6 })
        .margin({ top: 8, bottom: 12 })
        .backgroundColor('#FFFFFF')
        .borderRadius(23)

        if (!this.hasSearched) {
          Scroll() {
            Column({ space: 18 }) {
              // 最近搜索
              Column({ space: 10 }) {
                Row() {
                  Text('最近搜索')
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                  Blank()
                  if (this.history.length > 0) {
                    Text('清空')
                      .fontSize(12)
                      .fontColor(CommonConstants.COLOR_INK3)
                      .onClick(() => {
                        this.store.clearSearchHistory();
                        this.history = [];
                      })
                  }
                }
                .width('100%')

                if (this.history.length === 0) {
                  Text('暂无搜索记录')
                    .fontSize(12.5)
                    .fontColor(CommonConstants.COLOR_INK3)
                    .width('100%')
                } else {
                  Flex({ wrap: FlexWrap.Wrap }) {
                    ForEach(this.history, (h: string) => {
                      Text(h)
                        .fontSize(12.5)
                        .fontColor(CommonConstants.COLOR_INK)
                        .backgroundColor('#FFFFFF')
                        .padding({ left: 14, right: 14, top: 7, bottom: 7 })
                        .borderRadius(16)
                        .margin({ right: 8, bottom: 8 })
                        .onClick(() => {
                          this.performSearch(h);
                        })
                    }, (h: string) => h)
                  }
                  .width('100%')
                }
              }
              .width('92%')

              // 热门搜索
              Column({ space: 10 }) {
                Text('星选热搜榜')
                  .fontSize(14)
                  .fontWeight(FontWeight.Bold)
                  .width('100%')

                Column() {
                  ForEach(this.hotKeywords, (hot: string, idx: number) => {
                    Row({ space: 12 }) {
                      Text(`${idx + 1}`)
                        .width(22)
                        .fontSize(15)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(idx < 3 ? CommonConstants.COLOR_INK : CommonConstants.COLOR_INK3)
                      Text(hot)
                        .fontSize(14)
                        .fontColor(CommonConstants.COLOR_INK)
                      Blank()
                      Text(idx < 2 ? '热' : '')
                        .fontSize(11)
                        .fontColor('#D9483B')
                    }
                    .width('100%')
                    .padding({ top: 11, bottom: 11 })
                    .onClick(() => {
                      this.performSearch(hot);
                    })
                  }, (hot: string) => hot)
                }
                .width('100%')
                .padding({ left: 16, right: 16, top: 6, bottom: 6 })
                .backgroundColor('#FFFFFF')
                .borderRadius(22)
              }
              .width('92%')
            }
            .width('100%')
            .padding({ top: 4, bottom: 28 })
          }
          .layoutWeight(1)
        } else if (this.isSearching) {
          Column() {
            LoadingProgress().width(28).height(28)
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else if (this.results.length === 0) {
          Column({ space: 10 }) {
            Text('🔍')
              .fontSize(48)
            Text(`没找到与“${this.keyword.trim()}”相关的商品`)
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
            Text('换个关键词试试，比如“手机”“风衣”“咖啡”')
              .fontSize(12.5)
              .fontColor(CommonConstants.COLOR_INK3)
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else {
          List({ space: 10 }) {
            ListItem() {
              Text(`共找到 ${this.results.length} 件商品`)
                .fontSize(12)
                .fontColor(CommonConstants.COLOR_INK3)
                .padding({ left: 6, bottom: 4 })
            }
            ForEach(this.results, (item: ProductItem) => {
              ListItem() {
                Row({ space: 12 }) {
                  Stack() {
                    Text(item.emoji).fontSize(40)
                  }
                  .width(80)
                  .height(80)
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
                            this.store.addToCart(item.id, 0, 1);
                          });
                        })
                    }
                    .width('100%')
                    .margin({ top: 6 })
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
            }, (item: ProductItem) => `search_${item.id}`)
          }
          .layoutWeight(1)
          .width('100%')
          .padding({ left: 12, right: 12, bottom: 20 })
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(CommonConstants.COLOR_BG_PAGE)
    }
    .title('商品搜索')
    .backgroundColor(CommonConstants.COLOR_BG_PAGE)
  }
}
