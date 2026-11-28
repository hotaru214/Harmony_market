import { CommonConstants } from '../common/CommonConstants';
import { AddressBody, AddressModel, AddressNavParam } from '../model/MallModels';
import { MallStore } from '../viewmodel/MallStore';

@Component
export struct AddressPage {
  @StorageProp('mall_store_tick') @Watch('syncAddresses') storeTick: number = 0;

  @State addresses: AddressModel[] = [];
  @State selectMode: boolean = false;
  @State selectedId: number = 0;
  @State showAddDialog: boolean = false;
  @State formName: string = '林小桃';
  @State formPhone: string = '13800138000';
  @State formArea: string = '上海市长宁区';
  @State formDetail: string = '愚园路 1000 号 5F';
  @State formTag: string = '家';

  private store: MallStore = MallStore.getInstance();

  aboutToAppear(): void {
    const params = this.store.navPathStack.getParamByName('AddressPage') as AddressNavParam[];
    if (params && params.length > 0 && params[params.length - 1]) {
      this.selectMode = params[params.length - 1].selectMode;
    }
    this.store.loadAddresses();
    this.syncAddresses();
  }

  syncAddresses(): void {
    this.addresses = this.store.addresses.slice();
    this.selectedId = this.store.selectedAddressId;
  }

  private async handleSave(): Promise<void> {
    if (this.formName.trim().length === 0 || this.formDetail.trim().length === 0) {
      this.store.showToast('请填写完整收货人及详细地址');
      return;
    }
    const body: AddressBody = {
      name: this.formName.trim(),
      phone: this.formPhone.trim() || '13800138000',
      area: this.formArea.trim() || '上海市',
      detail: this.formDetail.trim(),
      tag: this.formTag,
      is_default: this.addresses.length === 0
    };
    await this.store.createAddress(body);
    this.showAddDialog = false;
    this.store.showToast('地址已保存');
  }

  build() {
    NavDestination() {
      Stack() {
        Column() {
          if (this.addresses.length === 0) {
            Column({ space: 12 }) {
              Text('📍').fontSize(48)
              Text('暂无收货地址')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
              Text('点击下方按钮新增你的首个收货地址')
                .fontSize(12.5)
                .fontColor(CommonConstants.COLOR_INK3)
            }
            .layoutWeight(1)
            .justifyContent(FlexAlign.Center)
          } else {
            List({ space: 10 }) {
              ForEach(this.addresses, (addr: AddressModel) => {
                ListItem() {
                  Row({ space: 12 }) {
                    if (this.selectMode) {
                      Radio({ value: `${addr.id}`, group: 'addrPick' })
                        .checked(this.selectedId === addr.id)
                        .onChange((checked: boolean) => {
                          if (checked) {
                            this.store.selectAddress(addr.id);
                            this.store.navPathStack.pop();
                          }
                        })
                    }

                    Column({ space: 4 }) {
                      Row({ space: 8 }) {
                        Text(addr.name)
                          .fontSize(15)
                          .fontWeight(FontWeight.Bold)
                        Text(addr.phone)
                          .fontSize(12.5)
                          .fontColor(CommonConstants.COLOR_INK2)
                      }
                      Row({ space: 6 }) {
                        Text(addr.tag)
                          .fontSize(10)
                          .fontColor('#54459A')
                          .backgroundColor(CommonConstants.COLOR_LILAC_LIGHT)
                          .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                          .borderRadius(6)
                        Text(`${addr.area}${addr.detail}`)
                          .fontSize(12.5)
                          .fontColor(CommonConstants.COLOR_INK2)
                          .layoutWeight(1)
                      }
                      .width('100%')
                    }
                    .alignItems(HorizontalAlign.Start)
                    .layoutWeight(1)

                    Text('删除')
                      .fontSize(12)
                      .fontColor(CommonConstants.COLOR_INK3)
                      .padding(6)
                      .onClick(() => {
                        this.store.deleteAddress(addr.id).then(() => {
                          this.store.showToast('地址已删除');
                        });
                      })
                  }
                  .width('100%')
                  .padding(16)
                  .backgroundColor('#FFFFFF')
                  .border({
                    width: 1.5,
                    color: (this.selectMode && this.selectedId === addr.id) ? CommonConstants.COLOR_INK : Color.Transparent
                  })
                  .borderRadius(20)
                  .onClick(() => {
                    this.store.selectAddress(addr.id);
                    if (this.selectMode) {
                      this.store.navPathStack.pop();
                    } else {
                      this.store.showToast('已设为当前配送地址');
                    }
                  })
                }
              }, (addr: AddressModel) => `${addr.id}_${this.selectedId}`)
            }
            .layoutWeight(1)
            .width('100%')
            .padding({ left: 12, right: 12, top: 10 })
          }

          Button('+ 新增收货地址')
            .width('92%')
            .height(50)
            .backgroundColor(CommonConstants.COLOR_INK)
            .fontColor(Color.White)
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .borderRadius(25)
            .margin({ top: 10, bottom: 16 })
            .onClick(() => {
              this.showAddDialog = true;
            })
        }
        .width('100%')
        .height('100%')

        // 新增地址弹窗
        if (this.showAddDialog) {
          Column() {
            Column({ space: 10 }) {
              Text('新增收货地址')
                .fontSize(17)
                .fontWeight(FontWeight.Bold)

              TextInput({ text: this.formName, placeholder: '收货人姓名' })
                .height(42)
                .backgroundColor('#F5F5F5')
                .borderRadius(12)
                .padding({ left: 12, right: 12 })
                .onChange((val: string) => {
                  this.formName = val;
                })

              TextInput({ text: this.formPhone, placeholder: '手机号' })
                .height(42)
                .backgroundColor('#F5F5F5')
                .borderRadius(12)
                .padding({ left: 12, right: 12 })
                .onChange((val: string) => {
                  this.formPhone = val;
                })

              TextInput({ text: this.formArea, placeholder: '省市区 (例如：上海市静安区)' })
                .height(42)
                .backgroundColor('#F5F5F5')
                .borderRadius(12)
                .padding({ left: 12, right: 12 })
                .onChange((val: string) => {
                  this.formArea = val;
                })

              TextInput({ text: this.formDetail, placeholder: '详细门牌地址' })
                .height(42)
                .backgroundColor('#F5F5F5')
                .borderRadius(12)
                .padding({ left: 12, right: 12 })
                .onChange((val: string) => {
                  this.formDetail = val;
                })

              Row({ space: 8 }) {
                ForEach(['家', '公司', '学校', '父母'], (tag: string) => {
                  Text(tag)
                    .fontSize(12.5)
                    .fontColor(this.formTag === tag ? Color.White : CommonConstants.COLOR_INK)
                    .backgroundColor(this.formTag === tag ? CommonConstants.COLOR_INK : '#EFEFEF')
                    .padding({ left: 14, right: 14, top: 6, bottom: 6 })
                    .borderRadius(14)
                    .onClick(() => {
                      this.formTag = tag;
                    })
                }, (tag: string) => tag)
              }
              .width('100%')

              Row({ space: 10 }) {
                Button('取消')
                  .layoutWeight(1)
                  .height(42)
                  .backgroundColor('#EFEFEF')
                  .fontColor(CommonConstants.COLOR_INK)
                  .onClick(() => {
                    this.showAddDialog = false;
                  })
                Button('保存')
                  .layoutWeight(1)
                  .height(42)
                  .backgroundColor(CommonConstants.COLOR_INK)
                  .fontColor(Color.White)
                  .onClick(() => {
                    this.handleSave();
                  })
              }
              .width('100%')
              .margin({ top: 4 })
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
    }
    .title(this.selectMode ? '选择收货地址' : '收货地址')
    .backgroundColor(CommonConstants.COLOR_BG_PAGE)
  }
}
