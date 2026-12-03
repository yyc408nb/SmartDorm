import { common } from '@kit.AbilityKit';
import { router } from '@kit.ArkUI';
import { AppStore } from '../core/Store';
import { AppState } from '../model/Types';
import { createDefaultState } from '../core/Defaults';
import { DashboardView } from '../view/DashboardView';
import { DevicesView } from '../view/DevicesView';
import { RulesView } from '../view/RulesView';
import { LogsView } from '../view/LogsView';
import { ProfileView } from '../view/ProfileView';
import { SimulatorSheet } from '../view/SimulatorSheet';
import { toast } from '../common/Feedback';
import { BG, LIME } from '../common/Theme';

interface TabItem {
  label: string;
  glyph: string;
}

@Entry
@Component
struct Index {
  @State ready: boolean = false;
  @State data: AppState = createDefaultState();
  @State tick: number = 0;
  @State tab: number = 0;
  @State showSimulator: boolean = false;

  private tabs: TabItem[] = [
    { label: '首页', glyph: '⌂' },
    { label: '设备', glyph: '◫' },
    { label: '规则', glyph: '⌘' },
    { label: '日志', glyph: '≡' },
    { label: '我的', glyph: '◉' }
  ];

  async aboutToAppear(): Promise<void> {
    const context = getContext(this) as common.UIAbilityContext;
    await AppStore.get().init(context);
    this.sync();
    this.ready = true;
  }

  onPageShow(): void {
    if (this.ready) {
      this.sync();
    }
  }

  private sync(): void {
    this.data = AppStore.get().state;
    this.tick = this.tick + 1;
  }

  private openRuleEditor(ruleId: string): void {
    router.pushUrl({
      url: 'pages/RuleEditor',
      params: { ruleId: ruleId }
    }).catch(() => {
      toast('打开规则编辑器失败');
    });
  }

  private openDeviceDetail(deviceId: string): void {
    if (deviceId.length === 0) {
      this.tab = 1;
      return;
    }
    router.pushUrl({
      url: 'pages/DeviceDetail',
      params: { deviceId: deviceId }
    }).catch(() => {
      toast('打开设备详情失败');
    });
  }

  private applySimulation(temperature: number, humidity: number, lux: number, co2: number,
    presence: boolean): void {
    const result = AppStore.get().applySensors(temperature, humidity, lux, co2, presence);
    this.showSimulator = false;
    this.sync();
    toast(result.message);
  }

  build() {
    Stack() {
      Column() {
        if (!this.ready) {
          Column({ space: 16 }) {
            Text('栖')
              .fontSize(44)
              .fontWeight(FontWeight.Bold)
              .fontColor('#17190F')
              .width(86)
              .height(86)
              .textAlign(TextAlign.Center)
              .backgroundColor(LIME)
              .borderRadius(26)
            Text('栖光')
              .fontSize(22)
              .fontWeight(FontWeight.Bold)
              .fontColor('#F4F1E9')
            Text('正在恢复你的宿舍…')
              .fontSize(10)
              .fontColor('#777C86')
            LoadingProgress()
              .width(24)
              .height(24)
              .color('#D8F26A')
              .margin({ top: 8 })
          }
          .width('100%')
          .height('100%')
          .justifyContent(FlexAlign.Center)
        } else {
          Column() {
            Column() {
              if (this.tab === 0) {
                DashboardView({
                  state: this.data,
                  tick: this.tick,
                  onChanged: () => {
                    this.sync();
                  },
                  onSimulate: () => {
                    this.showSimulator = true;
                  },
                  onOpenDevice: (id: string) => {
                    this.openDeviceDetail(id);
                  },
                  onOpenRules: () => {
                    this.tab = 2;
                  },
                  onOpenLogs: () => {
                    this.tab = 3;
                  }
                })
              } else if (this.tab === 1) {
                DevicesView({
                  state: this.data,
                  tick: this.tick,
                  onChanged: () => {
                    this.sync();
                  },
                  onOpenDevice: (id: string) => {
                    this.openDeviceDetail(id);
                  }
                })
              } else if (this.tab === 2) {
                RulesView({
                  state: this.data,
                  tick: this.tick,
                  onChanged: () => {
                    this.sync();
                  },
                  onEdit: (id: string) => {
                    this.openRuleEditor(id);
                  },
                  onCreate: () => {
                    this.openRuleEditor('');
                  }
                })
              } else if (this.tab === 3) {
                LogsView({
                  state: this.data,
                  tick: this.tick,
                  onChanged: () => {
                    this.sync();
                  }
                })
              } else {
                ProfileView({
                  state: this.data,
                  tick: this.tick,
                  onChanged: () => {
                    this.sync();
                  }
                })
              }
            }
            .width('100%')
            .layoutWeight(1)

            this.bottomBar()
          }
          .width('100%')
          .height('100%')
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(BG)

      if (this.showSimulator) {
        SimulatorSheet({
          state: this.data,
          onClose: () => {
            this.showSimulator = false;
          },
          onApply: (temperature: number, humidity: number, lux: number, co2: number, presence: boolean) => {
            this.applySimulation(temperature, humidity, lux, co2, presence);
          }
        })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(BG)
  }

  @Builder
  private bottomBar() {
    Row() {
      ForEach(this.tabs, (item: TabItem, index: number) => {
        Column({ space: 5 }) {
          Text(item.glyph)
            .fontSize(17)
            .fontColor(this.tab === index ? '#17190F' : '#7D828C')
            .width(30)
            .height(24)
            .textAlign(TextAlign.Center)
            .backgroundColor(this.tab === index ? '#D8F26A' : Color.Transparent)
            .borderRadius(12)
          Text(item.label)
            .fontSize(9)
            .fontColor(this.tab === index ? '#D8F26A' : '#6C717B')
            .fontWeight(this.tab === index ? FontWeight.Medium : FontWeight.Normal)
        }
        .layoutWeight(1)
        .onClick(() => {
          this.tab = index;
        })
      }, (item: TabItem, index: number) => item.label)
    }
    .width('100%')
    .height(92)
    .padding({ left: 8, right: 8, top: 8, bottom: 28 })
    .backgroundColor('#111318')
    .border({ width: { top: 1 }, color: '#23262D' })
  }
}
