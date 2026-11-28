import { CommonConstants } from '../common/CommonConstants';
import {
  AddressNavParam,
  LoginNavParam,
  OrdersNavParam,
  UserInfo
} from '../model/MallModels';
import { PriceCalculator } from '../model/PriceCalculator';
import { MallStore } from '../viewmodel/MallStore';

@Component
export struct ProfileView {
  @StorageProp('mall_store_tick') @Watch('onStoreTick') storeTick: number = 0;
  @StorageProp('mall_is_logged_in') @Watch('onStoreTick') isLoggedIn: boolean = false;

  @State currentUser: UserInfo | null = null;
  @State favCount: number = 0;
  @State orderCount: number = 0;
  @State unpaidCount: number = 0;
  @State pendingCount: number = 0;
  @State deliveringCount: number = 0;
  @State doneCount: number = 0;
  @State userAuthEnabled: boolean = true;
  @State serverDialogOpen: boolean = false;
  @State editingUrl: string = '';
  @State displayBaseUrl: string = CommonConstants.DEFAULT_BASE_URL;

  private store: MallStore = MallStore.getInstance();

  aboutToAppear(): void {
    this.syncState();
  }

  onStoreTick(): void {
    this.syncState();
  }

  private syncState(): void {
    this.currentUser = this.store.user;
    this.favCount = this.store.favoriteIds.size;
    this.orderCount = this.store.orders.length;
    this.unpaidCount = this.store.countOrdersByStatus('unpaid');
    this.pendingCount = this.store.countOrdersByStatus('pending');
    this.deliveringCount = this.store.countOrdersByStatus('delivering');
    this.doneCount = this.store.countOrdersByStatus('done');
    this.userAuthEnabled = this.store.user ? this.store.user.user_auth_enabled : true;
    this.editingUrl = this.store.apiBaseUrl;
    this.displayBaseUrl = this.store.apiBaseUrl;
  }

  @Builder
  orderStatusItem(emoji: string, label: string, count: number, bgColor: string, tabIdx: number) {
    Column({ space: 6 }) {
      Stack({ alignContent: Alignment.TopEnd }) {
        Text(emoji)
          .fontSize(20)
          .width(44)
          .height(44)
          .textAlign(TextAlign.Center)
          .backgroundColor(bgColor)
          .borderRadius(15)
        if (count > 0) {
          Text(`${count}`)
            .fontSize(10)
            .fontColor(Color.White)
            .backgroundColor(CommonConstants.COLOR_INK)
            .padding({ left: 5, right: 5, top: 1, bottom: 1 })
            .borderRadius(8)
        }
      }
      Text(label)
        .fontSize(11.5)
        .fontColor(CommonConstants.COLOR_INK2)
    }
    .layoutWeight(1)
    .onClick(() => {
      this.store.requireAuth(() => {
        const param: OrdersNavParam = { initialTab: tabIdx };
        this.store.navPathStack.pushPathByName('OrdersPage', param);
      });
    })
  }

  build() {
    Stack() {
      Scroll() {
        Column({ space: 12 }) {
          // 头部用户信息
          Row({ space: 14 }) {
            Text(this.isLoggedIn ? '🍑' : '👤')
              .fontSize(30)
              .width(64)
              .height(64)
              .textAlign(TextAlign.Center)
              .backgroundColor(CommonConstants.COLOR_PEACH_LIGHT)
              .borderRadius(22)
              .border({ width: 2, color: Color.White })

            Column({ space: 4 }) {
              Text(this.currentUser ? this.currentUser.nickname : '游客模式')
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor(CommonConstants.COLOR_INK)
              Text(this.currentUser ? `账号：${this.currentUser.username}` : '点击右侧登录或注册账号')
                .fontSize(12)
                .fontColor(CommonConstants.COLOR_INK2)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Text(this.isLoggedIn ? '退出登录' : '登录 / 注册')
              .fontSize(12)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.isLoggedIn ? CommonConstants.COLOR_INK : Color.White)
              .backgroundColor(this.isLoggedIn ? '#FFFFFF' : CommonConstants.COLOR_INK)
              .padding({ left: 14, right: 14, top: 8, bottom: 8 })
              .borderRadius(16)
              .onClick(() => {
                if (this.isLoggedIn) {
                  this.store.logout();
                } else {
                  const param: LoginNavParam = { isRegister: false };
                  this.store.navPathStack.pushPathByName('LoginPage', param);
                }
              })
          }
          .width('100%')
          .padding({ left: 18, right: 18, top: 20, bottom: 6 })

          if (!this.isLoggedIn) {
            Column({ space: 10 }) {
              Text('登录后解锁完整商城能力')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
              Text('支持购物车云端同步、模拟下单支付、订单配送状态推进、已完成商品真实评价与收货地址管理。')
                .fontSize(12.5)
                .fontColor(CommonConstants.COLOR_INK2)
                .textAlign(TextAlign.Center)
                .lineHeight(20)
              Button('立即登录 / 注册 (内置演示账号)')
                .width('100%')
                .height(44)
                .backgroundColor(CommonConstants.COLOR_INK)
                .fontColor(Color.White)
                .borderRadius(22)
                .margin({ top: 6 })
                .onClick(() => {
                  const param: LoginNavParam = { isRegister: false };
                  this.store.navPathStack.pushPathByName('LoginPage', param);
                })
            }
            .width('94%')
            .padding(20)
            .backgroundColor('#FFFFFF')
            .borderRadius(24)
          } else {
            // 资产与统计栏
            Row() {
              Column({ space: 4 }) {
                Text(`${this.orderCount}`)
                  .fontSize(19)
                  .fontWeight(FontWeight.Bold)
                Text('全部订单')
                  .fontSize(11.5)
                  .fontColor(CommonConstants.COLOR_INK3)
              }
              .layoutWeight(1)
              .onClick(() => {
                const param: OrdersNavParam = { initialTab: 0 };
                this.store.navPathStack.pushPathByName('OrdersPage', param);
              })

              Column({ space: 4 }) {
                Text(`¥${PriceCalculator.formatMoney(this.currentUser?.balance ?? 0)}`)
                  .fontSize(19)
                  .fontWeight(FontWeight.Bold)
                Text('账户余额')
                  .fontSize(11.5)
                  .fontColor(CommonConstants.COLOR_INK3)
              }
              .layoutWeight(1)

              Column({ space: 4 }) {
                Text(`${this.favCount}`)
                  .fontSize(19)
                  .fontWeight(FontWeight.Bold)
                Text('我的收藏')
                  .fontSize(11.5)
                  .fontColor(CommonConstants.COLOR_INK3)
              }
              .layoutWeight(1)
              .onClick(() => {
                this.store.navPathStack.pushPathByName('FavoritesPage', null);
              })
            }
            .width('94%')
            .padding({ top: 18, bottom: 18 })
            .backgroundColor('#FFFFFF')
            .borderRadius(24)

            // 我的订单状态入口
            Column({ space: 14 }) {
              Row() {
                Text('我的订单')
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                Blank()
                Text('查看全部 >')
                  .fontSize(12)
                  .fontColor(CommonConstants.COLOR_INK3)
                  .onClick(() => {
                    const param: OrdersNavParam = { initialTab: 0 };
                    this.store.navPathStack.pushPathByName('OrdersPage', param);
                  })
              }
              .width('100%')

              Row() {
                this.orderStatusItem('💳', '待付款', this.unpaidCount, CommonConstants.COLOR_PEACH_LIGHT, 1)
                this.orderStatusItem('📦', '待发货', this.pendingCount, CommonConstants.COLOR_LILAC_LIGHT, 2)
                this.orderStatusItem('🚚', '配送中', this.deliveringCount, CommonConstants.COLOR_MINT_LIGHT, 3)
                this.orderStatusItem('⭐', '已完成', this.doneCount, CommonConstants.COLOR_LIME_LIGHT, 4)
              }
              .width('100%')
            }
            .width('94%')
            .padding(16)
            .backgroundColor('#FFFFFF')
            .borderRadius(24)

            // UserAuth 安全认证开关
            Row({ space: 12 }) {
              Text('🛡️')
                .fontSize(22)
              Column({ space: 3 }) {
                Text('UserAuth 支付安全认证')
                  .fontSize(14.5)
                  .fontWeight(FontWeight.Bold)
                Text(this.userAuthEnabled ? '支付确认时调用系统口令/生物验证' : '已关闭快捷身份验证')
                  .fontSize(11.5)
                  .fontColor(CommonConstants.COLOR_INK3)
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Toggle({ type: ToggleType.Switch, isOn: this.userAuthEnabled })
                .selectedColor(CommonConstants.COLOR_INK)
                .onChange((isOn: boolean) => {
                  this.userAuthEnabled = isOn;
                  this.store.toggleUserAuthSetting(isOn).then(() => {
                    this.store.showToast(isOn ? '已开启 UserAuth 安全验证' : '已关闭 UserAuth 验证');
                  }).catch(() => {
                    this.store.showToast('设置同步失败');
                  });
                })
            }
            .width('94%')
            .padding(16)
            .backgroundColor('#FFFFFF')
            .borderRadius(24)

            // 常用服务入口
            Row() {
              Column({ space: 6 }) {
                Text('📍')
                  .fontSize(22)
                Text('收货地址')
                  .fontSize(12)
                  .fontColor(CommonConstants.COLOR_INK2)
              }
              .layoutWeight(1)
              .onClick(() => {
                const param: AddressNavParam = { selectMode: false };
                this.store.navPathStack.pushPathByName('AddressPage', param);
              })

              Column({ space: 6 }) {
                Text('❤️')
                  .fontSize(22)
                Text('我的收藏')
                  .fontSize(12)
                  .fontColor(CommonConstants.COLOR_INK2)
              }
              .layoutWeight(1)
              .onClick(() => {
                this.store.navPathStack.pushPathByName('FavoritesPage', null);
              })

              Column({ space: 6 }) {
                Text('🧾')
                  .fontSize(22)
                Text('订单流转')
                  .fontSize(12)
                  .fontColor(CommonConstants.COLOR_INK2)
              }
              .layoutWeight(1)
              .onClick(() => {
                const param: OrdersNavParam = { initialTab: 0 };
                this.store.navPathStack.pushPathByName('OrdersPage', param);
              })

              Column({ space: 6 }) {
                Text('⚙️')
                  .fontSize(22)
                Text('服务地址')
                  .fontSize(12)
                  .fontColor(CommonConstants.COLOR_INK2)
              }
              .layoutWeight(1)
              .onClick(() => {
                this.editingUrl = this.store.apiBaseUrl;
                this.serverDialogOpen = true;
              })
            }
            .width('94%')
            .padding({ top: 18, bottom: 18 })
            .backgroundColor('#FFFFFF')
            .borderRadius(24)
          }

          // 服务端联调地址配置卡（始终可访问，方便模拟器配置）
          Row({ space: 10 }) {
            Column({ space: 3 }) {
              Text('后端服务地址 (FastAPI)')
                .fontSize(13)
                .fontWeight(FontWeight.Bold)
              Text(this.displayBaseUrl)
                .fontSize(11.5)
                .fontColor(CommonConstants.COLOR_INK3)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Text('修改')
              .fontSize(12)
              .fontWeight(FontWeight.Bold)
              .fontColor(CommonConstants.COLOR_INK)
              .backgroundColor(CommonConstants.COLOR_LIME_LIGHT)
              .padding({ left: 12, right: 12, top: 6, bottom: 6 })
              .borderRadius(12)
              .onClick(() => {
                this.editingUrl = this.store.apiBaseUrl;
                this.serverDialogOpen = true;
              })
          }
          .width('94%')
          .padding(16)
          .backgroundColor('#FFFFFF')
          .borderRadius(24)
        }
        .width('100%')
        .padding({ bottom: 28 })
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)

      // 服务端地址配置弹窗
      if (this.serverDialogOpen) {
        Column() {
          Column({ space: 14 }) {
            Text('配置后端 API 地址')
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
            Text('使用 hdc rport 端口转发可填 http://127.0.0.1:8000；直连宿主机局域网请填 http://宿主机IP:8000')
              .fontSize(12)
              .fontColor(CommonConstants.COLOR_INK2)
              .lineHeight(18)
            TextInput({ text: this.editingUrl, placeholder: 'http://127.0.0.1:8000' })
              .height(44)
              .backgroundColor('#F5F5F5')
              .borderRadius(14)
              .padding({ left: 14, right: 14 })
              .onChange((val: string) => {
                this.editingUrl = val;
              })
            Row({ space: 10 }) {
              Button('取消')
                .layoutWeight(1)
                .height(42)
                .backgroundColor('#EFEFEF')
                .fontColor(CommonConstants.COLOR_INK)
                .onClick(() => {
                  this.serverDialogOpen = false;
                })
              Button('保存并重连')
                .layoutWeight(1)
                .height(42)
                .backgroundColor(CommonConstants.COLOR_INK)
                .fontColor(Color.White)
                .onClick(() => {
                  this.store.setServerUrl(this.editingUrl);
                  this.serverDialogOpen = false;
                  this.store.bootstrap();
                  this.store.showToast('已更新后端地址');
                })
            }
            .width('100%')
          }
          .width('86%')
          .padding(20)
          .backgroundColor('#FFFFFF')
          .borderRadius(26)
        }
        .width('100%')
        .height('100%')
        .backgroundColor('#66000000')
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(CommonConstants.COLOR_BG_PAGE)
  }
}
