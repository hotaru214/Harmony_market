import { CommonConstants } from '../common/CommonConstants';
import { CartView } from '../view/CartView';
import { CategoryView } from '../view/CategoryView';
import { HomeView } from '../view/HomeView';
import { ProfileView } from '../view/ProfileView';
import { MallStore } from '../viewmodel/MallStore';
import { AddressPage } from './AddressPage';
import { CheckoutPage } from './CheckoutPage';
import { FavoritesPage } from './FavoritesPage';
import { GoodsDetailPage } from './GoodsDetailPage';
import { LoginPage } from './LoginPage';
import { OrderDetailPage } from './OrderDetailPage';
import { OrdersPage } from './OrdersPage';
import { PaySuccessPage } from './PaySuccessPage';
import { SearchPage } from './SearchPage';

@Entry
@Component
struct Index {
  @StorageProp('mall_cart_count') cartCount: number = 0;
  @StorageProp('mall_tab_index') @Watch('onTabIndexSync') storeTabIndex: number = 0;

  @State currentIndex: number = 0;

  private store: MallStore = MallStore.getInstance();
  private tabsController: TabsController = new TabsController();

  aboutToAppear(): void {
    this.store.bootstrap();
  }

  onTabIndexSync(): void {
    if (this.currentIndex !== this.storeTabIndex) {
      this.currentIndex = this.storeTabIndex;
      this.tabsController.changeIndex(this.storeTabIndex);
    }
  }

  @Builder
  pageMap(name: string) {
    if (name === 'LoginPage') {
      LoginPage()
    } else if (name === 'SearchPage') {
      SearchPage()
    } else if (name === 'GoodsDetailPage') {
      GoodsDetailPage()
    } else if (name === 'CheckoutPage') {
      CheckoutPage()
    } else if (name === 'PaySuccessPage') {
      PaySuccessPage()
    } else if (name === 'OrdersPage') {
      OrdersPage()
    } else if (name === 'OrderDetailPage') {
      OrderDetailPage()
    } else if (name === 'AddressPage') {
      AddressPage()
    } else if (name === 'FavoritesPage') {
      FavoritesPage()
    }
  }

  @Builder
  tabBarItem(index: number, icon: string, label: string, showBadge: boolean) {
    Column({ space: 2 }) {
      Stack({ alignContent: Alignment.TopEnd }) {
        Text(icon)
          .fontSize(19)
          .padding({ left: 6, right: 6 })
        if (showBadge && this.cartCount > 0) {
          Text(`${this.cartCount}`)
            .fontSize(9.5)
            .fontColor(Color.White)
            .backgroundColor(CommonConstants.COLOR_INK)
            .padding({ left: 4, right: 4, top: 1, bottom: 1 })
            .borderRadius(8)
        }
      }

      Text(label)
        .fontSize(11)
        .fontWeight(this.currentIndex === index ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.currentIndex === index ? CommonConstants.COLOR_INK : CommonConstants.COLOR_INK3)
    }
    .width('84%')
    .height(48)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(this.currentIndex === index ? CommonConstants.COLOR_LIME_LIGHT : Color.Transparent)
    .borderRadius(20)
  }

  build() {
    Navigation(this.store.navPathStack) {
      Tabs({ barPosition: BarPosition.End, controller: this.tabsController, index: this.currentIndex }) {
        TabContent() {
          HomeView()
        }
        .tabBar(this.tabBarItem(0, '🏠', '首页', false))

        TabContent() {
          CategoryView()
        }
        .tabBar(this.tabBarItem(1, '☷', '分类', false))

        TabContent() {
          CartView()
        }
        .tabBar(this.tabBarItem(2, '🛒', '购物车', true))

        TabContent() {
          ProfileView()
        }
        .tabBar(this.tabBarItem(3, '👤', '我的', false))
      }
      .width('100%')
      .height('100%')
      .barHeight(64)
      .barBackgroundColor('#FAFFFFFF')
      .scrollable(false)
      .onChange((index: number) => {
        this.currentIndex = index;
        this.store.switchTab(index);
      })
    }
    .mode(NavigationMode.Stack)
    .hideTitleBar(true)
    .navDestination(this.pageMap)
    .width('100%')
    .height('100%')
    .backgroundColor(CommonConstants.COLOR_BG_PAGE)
  }
}
