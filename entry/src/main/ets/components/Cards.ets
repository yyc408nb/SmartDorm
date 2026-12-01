import { Device, DeviceType } from '../model/Types';
import { deviceAccent, deviceGlyph, devicePrimaryValue, deviceTypeLabel } from '../model/Catalog';
import { BORDER, DANGER, LIME, MINT, MUTED, SURFACE, TEXT } from '../common/Theme';

@Component
export struct DeviceCard {
  @Require @Prop device: Device;
  onToggle: (id: string, value: boolean) => void = () => {};
  onOpen: (id: string) => void = () => {};

  build() {
    Column({ space: 12 }) {
      Row() {
        Stack() {
          Circle()
            .width(38)
            .height(38)
            .fill(this.device.online ? '#262A23' : '#24262B')
          Text(deviceGlyph(this.device.type))
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.device.online ? deviceAccent(this.device.type) : '#5D626B')
        }
        .width(38)
        .height(38)

        Blank()

        Toggle({ type: ToggleType.Switch, isOn: this.device.power })
          .selectedColor(LIME)
          .width(42)
          .height(24)
          .onChange((value: boolean) => {
            this.onToggle(this.device.id, value);
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Column({ space: 3 }) {
        Text(this.device.name)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(TEXT)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(deviceTypeLabel(this.device.type) + ' · ' + this.device.room)
          .fontSize(10)
          .fontColor(MUTED)
          .maxLines(1)
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')

      Row() {
        Text(devicePrimaryValue(this.device))
          .fontSize(11)
          .fontColor(this.device.online ? (this.device.power ? MINT : '#8B909A') : DANGER)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
        if (!this.device.online) {
          Text('离线')
            .fontSize(9)
            .fontColor(DANGER)
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .backgroundColor('#332326')
            .borderRadius(8)
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .padding(14)
    .width('100%')
    .backgroundColor(SURFACE)
    .borderRadius(18)
    .border({ width: 1, color: this.device.online ? BORDER : '#3A2A2D' })
    .opacity(this.device.online ? 1 : 0.76)
    .onClick(() => {
      this.onOpen(this.device.id);
    })
  }
}

@Component
export struct SceneCard {
  @Prop name: string = '';
  @Prop subtitle: string = '';
  @Prop icon: string = '';
  @Prop gradientStart: string = '#D98E5A';
  @Prop gradientEnd: string = '#6E4236';
  @Prop runCount: number = 0;
  @Prop compact: boolean = false;
  onRun: () => void = () => {};

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column()
        .width('100%')
        .height('100%')
        .linearGradient({
          angle: 135,
          colors: [[this.gradientStart, 0.0], [this.gradientEnd, 1.0]]
        })

      Circle()
        .width(110)
        .height(110)
        .fill('#22FFFFFF')
        .position({ x: '68%', y: -34 })

      Circle()
        .width(64)
        .height(64)
        .fill('#14FFFFFF')
        .position({ x: '82%', y: 64 })

      Column() {
        Row() {
          Text(this.icon)
            .fontSize(18)
            .fontColor('#FFF7E8')
          Blank()
          Text('▶')
            .fontSize(10)
            .fontColor('#FFF7E8')
            .width(26)
            .height(26)
            .textAlign(TextAlign.Center)
            .backgroundColor('#2EFFFFFF')
            .borderRadius(13)
        }
        .width('100%')

        Blank()

        Text(this.name)
          .fontSize(this.compact ? 15 : 17)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFF9F0')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.subtitle)
          .fontSize(10)
          .fontColor('#D9FFFFFF')
          .margin({ top: 4 })
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text('已执行 ' + this.runCount + ' 次')
          .fontSize(9)
          .fontColor('#B8FFFFFF')
          .margin({ top: 8 })
      }
      .padding(14)
      .width('100%')
      .height('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .width(this.compact ? 154 : 176)
    .height(this.compact ? 112 : 128)
    .borderRadius(20)
    .clip(true)
    .onClick(() => {
      this.onRun();
    })
  }
}
