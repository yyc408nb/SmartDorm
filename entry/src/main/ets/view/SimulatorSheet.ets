import { AppState, AutomationRule, Device, SensorState } from '../model/Types';
import { evaluateRule, EvalContext } from '../core/RuleEngine';
import { createComfortSensors } from '../core/Defaults';
import { BORDER, DANGER, LIME, MINT, MUTED, SURFACE, TEXT } from '../common/Theme';

@Component
export struct SimulatorSheet {
  @Require @Prop state: AppState;
  onClose: () => void = () => {};
  onApply: (temperature: number, humidity: number, lux: number, co2: number, presence: boolean) => void =
    () => {};
  @State temperature: number = 26.4;
  @State humidity: number = 58;
  @State lux: number = 236;
  @State co2: number = 742;
  @State presence: boolean = true;

  aboutToAppear(): void {
    this.temperature = this.state.sensors.temperature;
    this.humidity = this.state.sensors.humidity;
    this.lux = this.state.sensors.lux;
    this.co2 = this.state.sensors.co2;
    this.presence = this.state.sensors.presence;
  }

  private matchedRules(): AutomationRule[] {
    const sensors: SensorState = {
      temperature: this.temperature,
      humidity: this.humidity,
      lux: this.lux,
      co2: this.co2,
      presence: this.presence,
      updatedAt: Date.now()
    };
    const ctx: EvalContext = {
      devices: this.state.devices,
      sensors: sensors,
      now: Date.now()
    };
    const matched: AutomationRule[] = [];
    for (let i = 0; i < this.state.rules.length; i++) {
      if (this.state.rules[i].enabled && evaluateRule(this.state.rules[i], ctx, true).matched) {
        matched.push(this.state.rules[i]);
      }
    }
    return matched;
  }

  private resetComfort(): void {
    const base = createComfortSensors();
    this.temperature = base.temperature;
    this.humidity = base.humidity;
    this.lux = base.lux;
    this.co2 = base.co2;
    this.presence = base.presence;
  }

  @Builder
  private sliderRow(label: string, value: string, min: number, max: number, step: number,
    current: number, accent: string, onChange: (value: number) => void) {
    Column({ space: 6 }) {
      Row() {
        Text(label)
          .fontSize(12)
          .fontColor('#C9C6BF')
        Blank()
        Text(value)
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(accent)
      }
      .width('100%')
      Slider({
        value: current,
        min: min,
        max: max,
        step: step,
        style: SliderStyle.OutSet
      })
        .selectedColor(accent)
        .trackColor('#2A2E36')
        .blockColor('#F4F1E9')
        .trackThickness(4)
        .width('100%')
        .onChange((value: number) => {
          onChange(value);
        })
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#B3000000')
        .onClick(() => {
          this.onClose();
        })

      Column() {
        Row() {
          Column({ space: 3 }) {
            Text('环境模拟器')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(TEXT)
            Text('拖动参数，观察规则如何实时判断')
              .fontSize(10)
              .fontColor(MUTED)
          }
          .alignItems(HorizontalAlign.Start)
          Blank()
          Text('✕')
            .fontSize(14)
            .fontColor('#9CA1AA')
            .width(30)
            .height(30)
            .textAlign(TextAlign.Center)
            .backgroundColor('#252830')
            .borderRadius(15)
            .onClick(() => {
              this.onClose();
            })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .padding({ top: 6, bottom: 8 })

        Scroll() {
          Column() {
            this.sliderRow('温度', this.temperature.toFixed(1) + ' °C', 16, 34, 0.5, this.temperature,
              '#F2B36D', (value: number) => {
                this.temperature = Math.round(value * 10) / 10;
              })
            this.sliderRow('相对湿度', Math.round(this.humidity) + ' %', 20, 90, 1, this.humidity,
              '#7FE0C0', (value: number) => {
                this.humidity = Math.round(value);
              })
            this.sliderRow('桌面照度', Math.round(this.lux) + ' lx', 0, 1000, 10, this.lux,
              '#D8F26A', (value: number) => {
                this.lux = Math.round(value);
              })
            this.sliderRow('CO₂ 浓度', Math.round(this.co2) + ' ppm', 400, 1600, 20, this.co2,
              '#8FB8FF', (value: number) => {
                this.co2 = Math.round(value);
              })

            Row() {
              Column({ space: 2 }) {
                Text('人体存在')
                  .fontSize(12)
                  .fontColor('#C9C6BF')
                Text(this.presence ? '传感器识别到有人' : '传感器判断为无人')
                  .fontSize(9)
                  .fontColor('#777C86')
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Toggle({ type: ToggleType.Switch, isOn: this.presence })
                .selectedColor(LIME)
                .width(42)
                .height(24)
                .onChange((value: boolean) => {
                  this.presence = value;
                })
            }
            .width('100%')
            .padding({ top: 10, bottom: 4 })
            .alignItems(VerticalAlign.Center)

            Column({ space: 8 }) {
              Row() {
                Text('实时预判')
                  .fontSize(10)
                  .fontColor('#92979F')
                Blank()
                Text(this.matchedRules().length + ' 条规则将匹配')
                  .fontSize(10)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.matchedRules().length > 0 ? LIME : '#777C86')
              }
              .width('100%')

              if (this.matchedRules().length === 0) {
                Text('当前环境平稳，没有已启用的规则被满足。')
                  .fontSize(9)
                  .fontColor('#6F747E')
                  .width('100%')
              } else {
                ForEach(this.matchedRules(), (rule: AutomationRule) => {
                  Row({ space: 7 }) {
                    Circle().width(5).height(5).fill(LIME)
                    Text(rule.name)
                      .fontSize(10)
                      .fontColor('#BFC6AC')
                  }
                  .width('100%')
                }, (rule: AutomationRule) => rule.id)
              }
            }
            .width('100%')
            .padding(12)
            .backgroundColor('#1D2118')
            .borderRadius(12)
            .margin({ top: 10 })
          }
          .width('100%')
        }
        .scrollBar(BarState.Off)
        .layoutWeight(1)
        .width('100%')

        Row({ space: 10 }) {
          Text('恢复基线')
            .fontSize(11)
            .fontColor('#C9C6BF')
            .textAlign(TextAlign.Center)
            .layoutWeight(1)
            .padding({ top: 12, bottom: 12 })
            .backgroundColor('#252830')
            .borderRadius(14)
            .onClick(() => {
              this.resetComfort();
            })
          Text('应用并评估')
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor('#17190F')
            .textAlign(TextAlign.Center)
            .layoutWeight(2)
            .padding({ top: 12, bottom: 12 })
            .backgroundColor(LIME)
            .borderRadius(14)
            .onClick(() => {
              this.onApply(this.temperature, this.humidity, this.lux, this.co2, this.presence);
            })
        }
        .width('100%')
        .padding({ top: 12, bottom: 8 })
      }
      .width('100%')
      .height('82%')
      .padding({ left: 20, right: 20, bottom: 18 })
      .backgroundColor('#17191E')
      .borderRadius({ topLeft: 28, topRight: 28 })
      .border({ width: { top: 1 }, color: '#2E323B' })
      .transition(TransitionEffect.move(TransitionEdge.BOTTOM).animation({ duration: 260, curve: Curve.EaseOut }))
    }
    .width('100%')
    .height('100%')
  }
}
