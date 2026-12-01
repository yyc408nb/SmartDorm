import { AppStore } from '../core/Store';
import { AppState, Device } from '../model/Types';
import { DeviceCard } from '../components/Cards';
import { EmptyState } from '../components/Common';
import { onlineCount, totalPower } from '../core/RuleEngine';
import { toast } from '../common/Feedback';

@Component
export struct DevicesView {
  @Require @Prop state: AppState;
  @Prop tick: number = 0;
  onChanged: () => void = () => {};
  onOpenDevice: (id: string) => void = () => {};
  @State room: string = '全部';

  private rooms(): string[] {
    const list: string[] = ['全部'];
    for (let i = 0; i < this.state.devices.length; i++) {
      const room = this.state.devices[i].room;
      if (list.indexOf(room) < 0) {
        list.push(room);
      }
    }
    return list;
  }

  private filtered(): Device[] {
    if (this.room === '全部') {
      return this.state.devices;
    }
    return this.state.devices.filter((item: Device) => item.room === this.room);
  }

  private toggle(id: string, value: boolean): void {
    const result = AppStore.get().toggleDevice(id, value);
    toast(result.message);
    this.onChanged();
  }

  build() {
    Column() {
      Scroll() {
        Column({ space: 18 }) {
          Row() {
            Column({ space: 3 }) {
              Text('设备')
                .fontSize(28)
                .fontWeight(FontWeight.Bold)
                .fontColor('#F4F1E9')
              Text(onlineCount(this.state.devices) + ' 台在线 · 实时功率 ' + totalPower(this.state.devices) + ' W')
                .fontSize(11)
                .fontColor('#858A94')
            }
            .alignItems(HorizontalAlign.Start)

            Blank()

            Stack() {
              Circle()
                .width(38)
                .height(38)
                .fill('#20241B')
              Text('⌁')
                .fontSize(18)
                .fontColor('#D8F26A')
            }
            .width(38)
            .height(38)
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          Row({ space: 12 }) {
            Column({ space: 4 }) {
              Text('全屋状态')
                .fontSize(9)
                .fontColor('#777C86')
              Text(onlineCount(this.state.devices) === this.state.devices.length ? '全部在线' : '有设备离线')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(onlineCount(this.state.devices) === this.state.devices.length ? '#7FE0C0' : '#FF8585')
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Column({ space: 4 }) {
              Text('在线设备')
                .fontSize(9)
                .fontColor('#777C86')
              Text(onlineCount(this.state.devices) + ' / ' + this.state.devices.length)
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor('#E8E5DD')
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Column({ space: 4 }) {
              Text('今日用电')
                .fontSize(9)
                .fontColor('#777C86')
              Text(this.state.energyToday.toFixed(2) + ' kWh')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor('#F2B36D')
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
          }
          .width('100%')
          .padding(15)
          .backgroundColor('#17191E')
          .borderRadius(18)
          .border({ width: 1, color: '#262A32' })

          Scroll() {
            Row({ space: 8 }) {
              ForEach(this.rooms(), (room: string) => {
                Text(room)
                  .fontSize(11)
                  .fontColor(this.room === room ? '#17190F' : '#A1A6AF')
                  .fontWeight(this.room === room ? FontWeight.Medium : FontWeight.Normal)
                  .padding({ left: 14, right: 14, top: 8, bottom: 8 })
                  .backgroundColor(this.room === room ? '#D8F26A' : '#191B20')
                  .borderRadius(15)
                  .border({ width: 1, color: this.room === room ? '#D8F26A' : '#292D36' })
                  .onClick(() => {
                    this.room = room;
                  })
              }, (room: string) => room)
            }
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .width('100%')

          if (this.filtered().length === 0) {
            EmptyState({ glyph: '⌁', title: '这个房间还没有设备', detail: '切换房间筛选，或在需求文档中规划更多设备。' })
          } else {
            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
              ForEach(this.filtered(), (device: Device) => {
                Column() {
                  DeviceCard({
                    device: device,
                    onToggle: (id: string, value: boolean) => {
                      this.toggle(id, value);
                    },
                    onOpen: (id: string) => {
                      this.onOpenDevice(id);
                    }
                  })
                }
                .width('48.6%')
                .margin({ bottom: 11 })
              }, (device: Device) => device.id)
            }
            .width('100%')
          }

          if (this.state.devices.some((item: Device) => !item.online)) {
            Row({ space: 9 }) {
              Text('!')
                .fontSize(12)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FF8585')
                .width(22)
                .height(22)
                .textAlign(TextAlign.Center)
                .backgroundColor('#332326')
                .borderRadius(11)
              Text('离线设备仍会显示在列表中；对其下发的指令会被拒绝并记录到日志。')
                .fontSize(10)
                .fontColor('#8F8588')
                .layoutWeight(1)
                .lineHeight(15)
            }
            .width('100%')
            .padding(12)
            .backgroundColor('#1B1719')
            .borderRadius(14)
            .alignItems(VerticalAlign.Center)
          }
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 14, bottom: 18 })
      }
      .scrollBar(BarState.Off)
      .layoutWeight(1)
      .width('100%')
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
  }
}
