import { common } from '@kit.AbilityKit';
import { router } from '@kit.ArkUI';
import { AppStore } from '../core/Store';
import { Device, DeviceType, formatDuration } from '../model/Types';
import { createPlaceholderDevice } from '../core/Defaults';
import { acModeLabel, deviceAccent, deviceGlyph, devicePrimaryValue, deviceTypeLabel } from '../model/Catalog';
import { findDevice, totalPower } from '../core/RuleEngine';
import { toast } from '../common/Feedback';
import { BG, BORDER, DANGER, LIME, MINT, MUTED, SURFACE, TEXT } from '../common/Theme';
import { Pill } from '../components/Common';

interface DevicePageParams {
  deviceId: string;
}

@Entry
@Component
struct DeviceDetail {
  @State device: Device = createPlaceholderDevice();
  @State exists: boolean = false;
  @State ready: boolean = false;
  @State tick: number = 0;
  @State nameDraft: string = '';
  private deviceId: string = '';

  async aboutToAppear(): Promise<void> {
    const store = AppStore.get();
    if (!store.initialized) {
      const context = getContext(this) as common.UIAbilityContext;
      await store.init(context);
    }
    const params = router.getParams() as DevicePageParams;
    if (params !== null && params !== undefined && params.deviceId !== undefined) {
      this.deviceId = params.deviceId;
    }
    this.reload();
    this.ready = true;
  }

  private reload(): void {
    const found = findDevice(AppStore.get().state.devices, this.deviceId);
    if (found !== null) {
      this.device = found;
      this.exists = true;
      this.nameDraft = found.name;
    } else {
      this.exists = false;
    }
    this.tick = this.tick + 1;
  }

  private togglePower(value: boolean): void {
    const result = AppStore.get().toggleDevice(this.deviceId, value);
    toast(result.message);
    this.reload();
  }

  private changeProperty(field: string, value: number): void {
    const result = AppStore.get().setDeviceProperty(this.deviceId, field, value);
    if (!result.success) {
      toast(result.message);
    }
    this.reload();
  }

  private setOnline(value: boolean): void {
    const result = AppStore.get().setOnline(this.deviceId, value);
    toast(result.message);
    this.reload();
  }

  private rename(): void {
    if (this.nameDraft.trim().length === 0) {
      toast('设备名称不能为空');
      return;
    }
    this.device.name = this.nameDraft.trim();
    AppStore.get().renameDevice(this.deviceId, this.nameDraft.trim());
    toast('设备名称已更新');
    this.reload();
  }

  @Builder
  private infoRow(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize(11)
        .fontColor('#858A94')
      Blank()
      Text(value)
        .fontSize(11)
        .fontColor('#D9D6CF')
    }
    .width('100%')
    .padding({ top: 11, bottom: 11 })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  private propertySlider(label: string, value: number, min: number, max: number, unit: string,
    field: string) {
    Column({ space: 6 }) {
      Row() {
        Text(label)
          .fontSize(11)
          .fontColor('#C9C6BF')
        Blank()
        Text(Math.round(value) + unit)
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(LIME)
      }
      .width('100%')
      Slider({ value: value, min: min, max: max, step: 1, style: SliderStyle.OutSet })
        .selectedColor(LIME)
        .trackColor('#2A2E36')
        .blockColor('#F4F1E9')
        .trackThickness(4)
        .width('100%')
        .enabled(this.device.online)
        .onChange((next: number) => {
          this.changeProperty(field, next);
        })
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      Row() {
        Text('‹')
          .fontSize(26)
          .fontColor('#D9D6CF')
          .width(36)
          .height(36)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            router.back();
          })
        Text(!this.exists ? '设备详情' : this.device.name)
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(TEXT)
          .layoutWeight(1)
        if (this.exists) {
          Pill({
            text: this.device.online ? '在线' : '离线',
            color: this.device.online ? MINT : DANGER,
            bg: this.device.online ? '#1D2B25' : '#332326'
          })
        }
      }
      .width('100%')
      .padding({ left: 12, right: 16, top: 8, bottom: 8 })
      .alignItems(VerticalAlign.Center)

      if (!this.ready) {
        Column() {
          LoadingProgress().width(26).height(26).color(LIME)
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else if (!this.exists) {
        Column({ space: 10 }) {
          Text('设备不存在')
            .fontSize(16)
            .fontColor('#D9D6CF')
          Text('它可能已被移除，请返回设备列表。')
            .fontSize(10)
            .fontColor('#777C86')
          Text('返回')
            .fontSize(11)
            .fontColor('#17190F')
            .padding({ left: 18, right: 18, top: 9, bottom: 9 })
            .backgroundColor(LIME)
            .borderRadius(14)
            .onClick(() => {
              router.back();
            })
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column({ space: 16 }) {
            Stack({ alignContent: Alignment.TopStart }) {
              Column()
                .width('100%')
                .height('100%')
                .linearGradient({
                  angle: 135,
                  colors: [['#23271F', 0.0], ['#17191E', 1.0]]
                })
              Circle()
                .width(160)
                .height(160)
                .fill('#10FFFFFF')
                .position({ x: '66%', y: -58 })

              Column({ space: 16 }) {
                Row() {
                  Stack() {
                    Circle()
                      .width(58)
                      .height(58)
                      .fill('#26FFFFFF')
                    Text(deviceGlyph(this.device.type))
                      .fontSize(23)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(deviceAccent(this.device.type))
                  }
                  .width(58)
                  .height(58)
                  Blank()
                  Toggle({ type: ToggleType.Switch, isOn: this.device.power })
                    .selectedColor(LIME)
                    .width(48)
                    .height(27)
                    .enabled(this.device.online)
                    .onChange((value: boolean) => {
                      this.togglePower(value);
                    })
                }
                .width('100%')
                .alignItems(VerticalAlign.Center)

                Column({ space: 5 }) {
                  Text(devicePrimaryValue(this.device))
                    .fontSize(25)
                    .fontWeight(FontWeight.Lighter)
                    .fontColor('#F6F3EC')
                  Text(deviceTypeLabel(this.device.type) + ' · ' + this.device.room + ' · ' +
                    this.device.powerDraw + ' W')
                    .fontSize(10)
                    .fontColor('#8D929C')
                }
                .alignItems(HorizontalAlign.Start)
                .width('100%')

                Row() {
                  Text(this.device.online ? '● 设备在线，指令可即时送达' : '○ 设备离线，指令会被拒绝')
                    .fontSize(9)
                    .fontColor(this.device.online ? '#8FB78D' : DANGER)
                  Blank()
                  Text('今日 ' + formatDuration(this.device.todayOnMinutes))
                    .fontSize(9)
                    .fontColor('#777C86')
                }
                .width('100%')
              }
              .padding(18)
              .width('100%')
            }
            .width('100%')
            .borderRadius(24)
            .clip(true)
            .border({ width: 1, color: '#2C3228' })

            Column({ space: 4 }) {
              Text('设备控制')
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor('#E7E4DD')
                .width('100%')
                .margin({ bottom: 2 })

              if (this.device.type === DeviceType.LIGHT) {
                this.propertySlider('亮度', this.device.brightness, 5, 100, '%', 'brightness')
              } else if (this.device.type === DeviceType.FAN) {
                this.propertySlider('风速', this.device.speed, 10, 100, '%', 'speed')
              } else if (this.device.type === DeviceType.AC) {
                this.propertySlider('目标温度', this.device.targetTemp, 16, 30, '°C', 'targetTemp')
                Row() {
                  Text('运行模式')
                    .fontSize(11)
                    .fontColor('#858A94')
                  Blank()
                  Text(acModeLabel(this.device.mode))
                    .fontSize(11)
                    .fontColor(MINT)
                }
                .width('100%')
                .padding({ top: 8, bottom: 4 })
              } else if (this.device.type === DeviceType.HUMIDIFIER) {
                this.propertySlider('目标湿度', this.device.brightness, 30, 80, '%', 'humidity')
              } else if (this.device.type === DeviceType.CURTAIN) {
                this.propertySlider('开合比例', this.device.position, 0, 100, '%', 'position')
              } else {
                Text('该设备仅支持通断控制，使用上方开关即可。')
                  .fontSize(10)
                  .fontColor('#737883')
                  .width('100%')
                  .padding({ top: 10, bottom: 8 })
              }

              if (!this.device.online) {
                Text('设备离线时，参数滑块不可用；可先在下方恢复在线状态再控制。')
                  .fontSize(9)
                  .fontColor('#A07A7E')
                  .width('100%')
                  .padding({ top: 8 })
              }
            }
            .width('100%')
            .padding(16)
            .backgroundColor('#17191E')
            .borderRadius(20)
            .border({ width: 1, color: BORDER })
            .alignItems(HorizontalAlign.Start)

            Column({ space: 4 }) {
              Text('设备信息')
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor('#E7E4DD')
                .width('100%')
                .margin({ bottom: 2 })
              this.infoRow('设备类型', deviceTypeLabel(this.device.type))
              Divider().color('#272B33')
              this.infoRow('所在区域', this.device.room)
              Divider().color('#272B33')
              this.infoRow('额定功率', this.device.powerDraw + ' W')
              Divider().color('#272B33')
              this.infoRow('今日在线时长', formatDuration(this.device.todayOnMinutes))
              Divider().color('#272B33')
              Row() {
                Text('设备名称')
                  .fontSize(11)
                  .fontColor('#858A94')
                Blank()
                TextInput({ text: this.nameDraft })
                  .fontSize(11)
                  .fontColor('#D9D6CF')
                  .textAlign(TextAlign.End)
                  .backgroundColor(Color.Transparent)
                  .width(150)
                  .padding(0)
                  .onChange((value: string) => {
                    this.nameDraft = value;
                  })
                Text('保存')
                  .fontSize(9)
                  .fontColor(LIME)
                  .margin({ left: 8 })
                  .onClick(() => {
                    this.rename();
                  })
              }
              .width('100%')
              .padding({ top: 8, bottom: 8 })
              .alignItems(VerticalAlign.Center)
            }
            .width('100%')
            .padding(16)
            .backgroundColor('#17191E')
            .borderRadius(20)
            .border({ width: 1, color: BORDER })
            .alignItems(HorizontalAlign.Start)

            Column({ space: 4 }) {
              Row() {
                Column({ space: 3 }) {
                  Text('在线状态模拟')
                    .fontSize(12)
                    .fontColor('#D9D6CF')
                  Text('用于验证离线异常处理，会写入一条系统日志')
                    .fontSize(9)
                    .fontColor('#70757F')
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                Toggle({ type: ToggleType.Switch, isOn: this.device.online })
                  .selectedColor(LIME)
                  .width(42)
                  .height(24)
                  .onChange((value: boolean) => {
                    this.setOnline(value);
                  })
              }
              .width('100%')
              .alignItems(VerticalAlign.Center)
            }
            .width('100%')
            .padding(16)
            .backgroundColor('#17191E')
            .borderRadius(20)
            .border({ width: 1, color: BORDER })

            Text('当前全屋功率 ' + totalPower(AppStore.get().state.devices) + ' W')
              .fontSize(9)
              .fontColor('#5F646E')
              .width('100%')
              .textAlign(TextAlign.Center)
              .padding({ top: 2, bottom: 20 })
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 6 })
        }
        .scrollBar(BarState.Off)
        .layoutWeight(1)
        .width('100%')
        .edgeEffect(EdgeEffect.Spring)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(BG)
  }
}

