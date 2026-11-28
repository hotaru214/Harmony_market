import { CommonConstants } from '../common/CommonConstants';
import { HttpError } from '../common/HttpClient';
import { LoginNavParam } from '../model/MallModels';
import { MallStore } from '../viewmodel/MallStore';

@Component
export struct LoginPage {
  @State isRegister: boolean = false;
  @State username: string = 'demo';
  @State nickname: string = '鸿蒙体验官';
  @State password: string = '123456';
  @State isSubmitting: boolean = false;
  @State errorMsg: string = '';
  @State showServerEdit: boolean = false;
  @State serverInput: string = '';

  private store: MallStore = MallStore.getInstance();

  aboutToAppear(): void {
    this.serverInput = this.store.apiBaseUrl;
    const params = this.store.navPathStack.getParamByName('LoginPage') as LoginNavParam[];
    if (params && params.length > 0 && params[params.length - 1]) {
      this.isRegister = params[params.length - 1].isRegister;
      if (this.isRegister) {
        this.username = '';
        this.password = '';
      }
    }
  }

  private async handleSubmit(): Promise<void> {
    const u = this.username.trim();
    const p = this.password.trim();
    if (u.length < 2) {
      this.errorMsg = '用户名至少需要 2 个字符';
      return;
    }
    if (p.length < 6) {
      this.errorMsg = '密码长度至少为 6 位';
      return;
    }
    this.isSubmitting = true;
    this.errorMsg = '';
    try {
      if (this.isRegister) {
        await this.store.register(u, p, this.nickname.trim() || u);
      } else {
        await this.store.login(u, p);
      }
    } catch (err) {
      if (err instanceof HttpError) {
        this.errorMsg = err.message;
      } else {
        this.errorMsg = '登录请求失败，请检查后端服务是否已启动';
      }
    } finally {
      this.isSubmitting = false;
    }
  }

  private async handleQuickDemo(): Promise<void> {
    this.isRegister = false;
    this.username = 'demo';
    this.password = '123456';
    await this.handleSubmit();
  }

  build() {
    NavDestination() {
      Scroll() {
        Column({ space: 18 }) {
          Column({ space: 8 }) {
            Text('✨')
              .fontSize(38)
              .width(74)
              .height(74)
              .textAlign(TextAlign.Center)
              .borderRadius(24)
              .linearGradient({
                angle: 135,
                colors: [[CommonConstants.COLOR_PEACH, 0.0], [CommonConstants.COLOR_LILAC, 0.5], [CommonConstants.COLOR_LIME, 1.0]]
              })
            Text('欢迎来到星选商城')
              .fontSize(23)
              .fontWeight(FontWeight.Bold)
              .fontColor(CommonConstants.COLOR_INK)
            Text(this.isRegister ? '创建新账号，同步购物车与订单流转' : '登录后即可加购、收藏、结算与发表商品评价')
              .fontSize(13)
              .fontColor(CommonConstants.COLOR_INK2)
          }
          .margin({ top: 18 })

          Column({ space: 14 }) {
            // 登录 / 注册切换
            Row({ space: 6 }) {
              Text('账号登录')
                .layoutWeight(1)
                .height(36)
                .textAlign(TextAlign.Center)
                .fontSize(13.5)
                .fontWeight(!this.isRegister ? FontWeight.Bold : FontWeight.Normal)
                .fontColor(!this.isRegister ? CommonConstants.COLOR_INK : CommonConstants.COLOR_INK2)
                .backgroundColor(!this.isRegister ? '#FFFFFF' : Color.Transparent)
                .borderRadius(12)
                .onClick(() => {
                  this.isRegister = false;
                  this.errorMsg = '';
                })

              Text('注册新账号')
                .layoutWeight(1)
                .height(36)
                .textAlign(TextAlign.Center)
                .fontSize(13.5)
                .fontWeight(this.isRegister ? FontWeight.Bold : FontWeight.Normal)
                .fontColor(this.isRegister ? CommonConstants.COLOR_INK : CommonConstants.COLOR_INK2)
                .backgroundColor(this.isRegister ? '#FFFFFF' : Color.Transparent)
                .borderRadius(12)
                .onClick(() => {
                  this.isRegister = true;
                  this.errorMsg = '';
                  if (this.username === 'demo') {
                    this.username = '';
                    this.password = '';
                  }
                })
            }
            .width('100%')
            .padding(4)
            .backgroundColor('#0F141414')
            .borderRadius(16)

            Column({ space: 6 }) {
              Text('用户名')
                .fontSize(12)
                .fontColor(CommonConstants.COLOR_INK3)
              TextInput({ text: this.username, placeholder: '请输入用户名 (如 demo)' })
                .height(46)
                .backgroundColor('#F6F5F7')
                .borderRadius(14)
                .padding({ left: 14, right: 14 })
                .onChange((v: string) => {
                  this.username = v;
                })
            }
            .alignItems(HorizontalAlign.Start)
            .width('100%')

            if (this.isRegister) {
              Column({ space: 6 }) {
                Text('用户昵称')
                  .fontSize(12)
                  .fontColor(CommonConstants.COLOR_INK3)
                TextInput({ text: this.nickname, placeholder: '请输入显示昵称' })
                  .height(46)
                  .backgroundColor('#F6F5F7')
                  .borderRadius(14)
                  .padding({ left: 14, right: 14 })
                  .onChange((v: string) => {
                    this.nickname = v;
                  })
              }
              .alignItems(HorizontalAlign.Start)
              .width('100%')
            }

            Column({ space: 6 }) {
              Text('密码')
                .fontSize(12)
                .fontColor(CommonConstants.COLOR_INK3)
              TextInput({ text: this.password, placeholder: '请输入密码 (至少 6 位)' })
                .type(InputType.Password)
                .height(46)
                .backgroundColor('#F6F5F7')
                .borderRadius(14)
                .padding({ left: 14, right: 14 })
                .onChange((v: string) => {
                  this.password = v;
                })
            }
            .alignItems(HorizontalAlign.Start)
            .width('100%')

            if (this.errorMsg.length > 0) {
              Text(this.errorMsg)
                .fontSize(12.5)
                .fontColor('#D9483B')
                .width('100%')
            }

            Button(this.isSubmitting ? '提交中...' : (this.isRegister ? '注册并登录' : '立即登录'))
              .width('100%')
              .height(48)
              .backgroundColor(CommonConstants.COLOR_INK)
              .fontColor(Color.White)
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .borderRadius(24)
              .enabled(!this.isSubmitting)
              .onClick(() => {
                this.handleSubmit();
              })

            if (!this.isRegister) {
              Row() {
                Text('演示账号：demo / 123456')
                  .fontSize(12)
                  .fontColor('#3D470E')
                Blank()
                Text('一键登录')
                  .fontSize(12)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Color.White)
                  .backgroundColor(CommonConstants.COLOR_INK)
                  .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                  .borderRadius(12)
                  .onClick(() => {
                    this.handleQuickDemo();
                  })
              }
              .width('100%')
              .padding({ left: 14, right: 12, top: 10, bottom: 10 })
              .backgroundColor(CommonConstants.COLOR_LIME_LIGHT)
              .borderRadius(16)
            }
          }
          .width('92%')
          .padding(18)
          .backgroundColor('#FFFFFF')
          .borderRadius(26)

          // 联调服务地址快速配置
          Column({ space: 8 }) {
            Row() {
              Text(`当前后端：${this.store.apiBaseUrl}`)
                .fontSize(11.5)
                .fontColor(CommonConstants.COLOR_INK3)
              Blank()
              Text(this.showServerEdit ? '收起' : '修改地址')
                .fontSize(12)
                .fontColor(CommonConstants.COLOR_INK)
                .fontWeight(FontWeight.Bold)
                .onClick(() => {
                  this.showServerEdit = !this.showServerEdit;
                })
            }
            .width('100%')

            if (this.showServerEdit) {
              Row({ space: 8 }) {
                TextInput({ text: this.serverInput, placeholder: 'http://127.0.0.1:8000' })
                  .layoutWeight(1)
                  .height(38)
                  .backgroundColor('#FFFFFF')
                  .borderRadius(12)
                  .padding({ left: 10, right: 10 })
                  .onChange((val: string) => {
                    this.serverInput = val;
                  })
                Button('保存')
                  .height(38)
                  .backgroundColor(CommonConstants.COLOR_INK)
                  .fontColor(Color.White)
                  .fontSize(12.5)
                  .onClick(() => {
                    this.store.setServerUrl(this.serverInput);
                    this.showServerEdit = false;
                    this.store.showToast('后端地址已更新');
                  })
              }
              .width('100%')
            }
          }
          .width('90%')
        }
        .width('100%')
        .padding({ bottom: 32 })
      }
      .width('100%')
      .height('100%')
      .backgroundColor(CommonConstants.COLOR_BG_PAGE)
    }
    .title('账号登录')
    .backgroundColor(CommonConstants.COLOR_BG_PAGE)
  }
}
