import { AppStore } from '../core/Store';
import { AppState, Device, LogEntry, Scene } from '../model/Types';
import { comfortLabel, comfortScore, onlineCount, totalPower } from '../core/RuleEngine';
import { DeviceCard, SceneCard } from '../components/Cards';
import { LogRow } from '../components/ListItems';
import { Pill, SectionHeader } from '../components/Common';
import { greeting, todayLabel } from '../common/Theme';
import { toast } from '../common/Feedback';

@Component
export struct DashboardView {
  @Require @Prop state: AppState;
  @Prop tick: number = 0;
  onChanged: () => void = () => {};
  onSimulate: () => void = () => {};
  onOpenDevice: (id: string) => void = () => {};
  onOpenRules: () => void = () => {};
  onOpenLogs: () => void = () => {};
  @State lastMessage: string = '';

  private runScene(id: string): void {
    const result = AppStore.get().executeScene(id);
    if (result !== null) {
      toast('「' + result.scene.name + '」' + result.message);
      this.lastMessage = result.message;
      this.onChanged();
    }
  }

  private runAutomation(): void {
    const result = AppStore.get().executeAutomation(true);
    toast(result.message);
    this.lastMessage = result.message;
    this.onChanged();
  }

  private toggleDevice(id: string, value: boolean): void {
    const result = AppStore.get().toggleDevice(id, value);
    toast(result.message);
    this.onChanged();
  }

  @Builder
  private statCell(value: string, label: string, accent: string) {
    Column({ space: 4 }) {
      Text(value)
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(accent)
      Text(label)
        .fontSize(10)
        .fontColor('#7F848E')
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
  }

  @Builder
  private envMetric(value: string, unit: string, label: string) {
    Column({ space: 3 }) {
      Row({ space: 2 }) {
        Text(value)
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .fontColor('#E8E6DF')
        Text(unit)
          .fontSize(9)
          .fontColor('#858A94')
          .margin({ top: 5 })
      }
      .alignItems(VerticalAlign.Top)
      Text(label)
        .fontSize(9)
        .fontColor('#777C86')
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
  }

  build() {
    Scroll() {
      Column({ space: 18 }) {
        Row() {
          Column({ space: 3 }) {
            Row({ space: 7 }) {
              Text('栖光')
                .fontSize(22)
                .fontWeight(FontWeight.Bold)
                .fontColor('#F4F1E9')
              Text('QIGUANG')
                .fontSize(8)
                .letterSpacing(1.4)
                .fontColor('#8E949E')
                .margin({ top: 4 })
            }
            Text(todayLabel())
              .fontSize(10)
              .fontColor('#777C86')
          }
          .alignItems(HorizontalAlign.Start)

          Blank()

          Stack({ alignContent: Alignment.TopEnd }) {
            Text('尹')
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor('#1A1C14')
              .width(40)
              .height(40)
              .textAlign(TextAlign.Center)
              .backgroundColor('#D8F26A')
              .borderRadius(20)
            Circle()
              .width(9)
              .height(9)
              .fill('#7FE0C0')
              .stroke('#17191E')
              .strokeWidth(2)
          }
          .width(42)
          .height(42)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Column({ space: 2 }) {
          Text(greeting() + '，' + this.state.settings.userName)
            .fontSize(25)
            .fontWeight(FontWeight.Bold)
            .fontColor('#F5F2EA')
          Text('宿舍正在自己照顾自己 · ' + this.state.settings.dormName)
            .fontSize(11)
            .fontColor('#858A94')
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)

        this.environmentCard()

        Row({ space: 10 }) {
          this.quickStat('设备在线', onlineCount(this.state.devices) + '/' + this.state.devices.length,
            '#7FE0C0', '●')
          this.quickStat('今日自动化', this.state.automationToday.toString(), '#D8F26A', '↗')
          this.quickStat('今日用电', this.state.energyToday.toFixed(2) + ' kWh', '#F2B36D', '≈')
        }
        .width('100%')

        SectionHeader({
          title: '一键场景',
          caption: '把复杂的设备操作，收进一个动作',
          action: '规则中心',
          onAction: () => {
            this.onOpenRules();
          }
        })

        List({ space: 12 }) {
          ForEach(this.state.scenes, (scene: Scene) => {
            ListItem() {
              SceneCard({
                name: scene.name,
                subtitle: scene.subtitle,
                icon: scene.icon,
                gradientStart: scene.gradientStart,
                gradientEnd: scene.gradientEnd,
                runCount: scene.runCount,
                onRun: () => {
                  this.runScene(scene.id);
                }
              })
            }
          }, (scene: Scene) => scene.id)
        }
        .listDirection(Axis.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
        .height(130)

        this.automationCard()

        SectionHeader({
          title: '设备速览',
          caption: '在线设备可远程控制',
          action: '全部设备',
          onAction: () => {
            this.onOpenDevice('');
          }
        })

        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
          ForEach(this.state.devices.slice(0, 4), (device: Device) => {
            Column() {
              DeviceCard({
                device: device,
                onToggle: (id: string, value: boolean) => {
                  this.toggleDevice(id, value);
                },
                onOpen: (id: string) => {
                  this.onOpenDevice(id);
                }
              })
            }
            .width('48.6%')
            .margin({ bottom: 10 })
          }, (device: Device) => device.id)
        }
        .width('100%')

        SectionHeader({
          title: '最近动态',
          caption: '每一条自动化都有据可查',
          action: '全部日志',
          onAction: () => {
            this.onOpenLogs();
          }
        })

        Column() {
          ForEach(this.state.logs.slice(0, 3), (log: LogEntry) => {
            LogRow({ log: log })
          }, (log: LogEntry) => log.id)
        }
        .width('100%')
        .padding({ left: 14, right: 14, top: 16 })
        .backgroundColor('#14161A')
        .borderRadius(20)
        .border({ width: 1, color: '#242830' })

        Column({ space: 4 }) {
          Text('“让技术退到生活背后。”')
            .fontSize(11)
            .fontColor('#5F646E')
          Text('栖光 v1.0 · HarmonyOS NEXT')
            .fontSize(9)
            .fontColor('#454A54')
        }
        .width('100%')
        .padding({ top: 4, bottom: 18 })
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 12, bottom: 16 })
    }
    .scrollBar(BarState.Off)
    .width('100%')
    .height('100%')
    .edgeEffect(EdgeEffect.Spring)
  }

  @Builder
  private quickStat(label: string, value: string, accent: string, glyph: string) {
    Column({ space: 7 }) {
      Row() {
        Text(glyph)
          .fontSize(11)
          .fontColor(accent)
        Blank()
        Text(label)
          .fontSize(9)
          .fontColor('#717680')
      }
      .width('100%')
      Text(value)
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor('#EDEAE3')
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .padding(12)
    .layoutWeight(1)
    .backgroundColor('#17191E')
    .borderRadius(16)
    .border({ width: 1, color: '#252932' })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  private environmentCard() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column()
        .width('100%')
        .height('100%')
        .linearGradient({
          angle: 135,
          colors: [['#22291B', 0.0], ['#171A1D', 0.56], ['#17191E', 1.0]]
        })
      Circle()
        .width(150)
        .height(150)
        .fill('#12D8F26A')
        .position({ x: '70%', y: -54 })

      Column({ space: 14 }) {
        Row() {
          Row({ space: 7 }) {
            Circle()
              .width(6)
              .height(6)
              .fill('#D8F26A')
            Text('宿舍环境')
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor('#D7DAD2')
            Pill({ text: '实时', color: '#9EB35A', bg: '#2A301E' })
          }
          Blank()
          Text('环境模拟')
            .fontSize(10)
            .fontColor('#D8F26A')
            .padding({ left: 10, right: 10, top: 6, bottom: 6 })
            .backgroundColor('#2A301E')
            .borderRadius(12)
            .onClick(() => {
              this.onSimulate();
            })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Row() {
          Row({ space: 2 }) {
            Text(this.state.sensors.temperature.toFixed(1))
              .fontSize(46)
              .fontWeight(FontWeight.Lighter)
              .fontColor('#F8F5EC')
            Text('°C')
              .fontSize(14)
              .fontColor('#9BA0A8')
              .margin({ top: 8 })
          }
          .alignItems(VerticalAlign.Top)

          Blank()

          Stack() {
            Progress({
              value: comfortScore(this.state),
              total: 100,
              type: ProgressType.Ring
            })
              .style({ strokeWidth: 5 })
              .color('#D8F26A')
              .backgroundColor('#30352A')
              .width(58)
              .height(58)
            Column({ space: 0 }) {
              Text(comfortScore(this.state).toString())
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor('#F1EEE6')
              Text(comfortLabel(comfortScore(this.state)))
                .fontSize(7)
                .fontColor('#8E949D')
            }
          }
          .width(58)
          .height(58)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Row() {
          this.envMetric(this.state.sensors.humidity.toString(), '%', '相对湿度')
          Divider().vertical(true).height(26).color('#2E332C')
          this.envMetric(this.state.sensors.lux.toString(), 'lx', '桌面照度')
          Divider().vertical(true).height(26).color('#2E332C')
          this.envMetric(this.state.sensors.co2.toString(), 'ppm', 'CO₂')
        }
        .width('100%')
        .padding({ top: 2 })

        Row() {
          Text(this.state.sensors.presence ? '● 已识别到有人' : '○ 当前无人')
            .fontSize(10)
            .fontColor(this.state.sensors.presence ? '#9DB87A' : '#787D86')
          Blank()
          Text('实时功率 ' + totalPower(this.state.devices) + ' W')
            .fontSize(10)
            .fontColor('#777C86')
        }
        .width('100%')
        .padding({ top: 10 })
        .border({ width: { top: 1 }, color: '#2A2E2A' })
      }
      .padding(18)
      .width('100%')
    }
    .width('100%')
    .height(250)
    .borderRadius(24)
    .clip(true)
    .border({ width: 1, color: '#2E3527' })
  }

  @Builder
  private automationCard() {
    Column({ space: 12 }) {
      Row({ space: 10 }) {
        Stack() {
          Circle()
            .width(32)
            .height(32)
            .fill('#252B19')
          Text('↗')
            .fontSize(15)
            .fontColor('#D8F26A')
        }
        .width(32)
        .height(32)

        Column({ space: 2 }) {
          Text('自动化引擎')
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor('#EDEAE2')
          Text(this.state.settings.autoMode ? '运行中 · 条件满足后自动执行' : '已暂停 · 仅保留手动控制')
            .fontSize(9)
            .fontColor('#7C818B')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text('立即评估')
          .fontSize(10)
          .fontColor('#15170F')
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .backgroundColor('#D8F26A')
          .borderRadius(14)
          .onClick(() => {
            this.runAutomation();
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (this.lastMessage.length > 0) {
        Text(this.lastMessage)
          .fontSize(10)
          .fontColor('#A7B37F')
          .width('100%')
          .padding({ left: 10, right: 10, top: 7, bottom: 7 })
          .backgroundColor('#20251A')
          .borderRadius(8)
      }
    }
    .width('100%')
    .padding(14)
    .backgroundColor('#17191E')
    .borderRadius(18)
    .border({ width: 1, color: '#272C24' })
  }
}
