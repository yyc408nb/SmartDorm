import { AppStore } from '../core/Store';
import { AppState, LogCategory, LogEntry } from '../model/Types';
import { LogRow } from '../components/ListItems';
import { EmptyState } from '../components/Common';
import { weekTriggerBars } from '../core/RuleEngine';
import { toast } from '../common/Feedback';

@Component
export struct LogsView {
  @Require @Prop state: AppState;
  @Prop tick: number = 0;
  onChanged: () => void = () => {};
  @State filter: string = '全部';

  private filtered(): LogEntry[] {
    if (this.filter === '自动化') {
      return this.state.logs.filter((item: LogEntry) => item.category === LogCategory.AUTO);
    }
    if (this.filter === '手动') {
      return this.state.logs.filter((item: LogEntry) => item.category === LogCategory.MANUAL);
    }
    if (this.filter === '系统') {
      return this.state.logs.filter((item: LogEntry) => item.category === LogCategory.SYSTEM);
    }
    return this.state.logs;
  }

  private maxBar(): number {
    const bars = weekTriggerBars(this.state);
    let max = 1;
    for (let i = 0; i < bars.length; i++) {
      if (bars[i] > max) {
        max = bars[i];
      }
    }
    return max;
  }

  private weekdayLabels(): string[] {
    const labels: string[] = [];
    const now = new Date();
    const names = ['日', '一', '二', '三', '四', '五', '六'];
    for (let i = 6; i >= 0; i--) {
      const d = new Date(now.getFullYear(), now.getMonth(), now.getDate() - i);
      labels.push(names[d.getDay()]);
    }
    return labels;
  }

  private clearAll(): void {
    AlertDialog.show({
      title: '清空运行日志？',
      message: '设备与规则不会受到影响，但历史自动化记录将无法恢复。',
      primaryButton: {
        value: '取消',
        action: () => {}
      },
      secondaryButton: {
        value: '确认清空',
        fontColor: '#FF8585',
        action: () => {
          AppStore.get().clearLogs();
          toast('日志已清空');
          this.onChanged();
        }
      }
    });
  }

  build() {
    Scroll() {
      Column({ space: 18 }) {
        Row() {
          Column({ space: 3 }) {
            Text('日志')
              .fontSize(28)
              .fontWeight(FontWeight.Bold)
              .fontColor('#F4F1E9')
            Text('看见每一次判断与执行')
              .fontSize(11)
              .fontColor('#858A94')
          }
          .alignItems(HorizontalAlign.Start)

          Blank()

          Text('清空')
            .fontSize(10)
            .fontColor('#8D929C')
            .padding({ left: 12, right: 12, top: 8, bottom: 8 })
            .backgroundColor('#191B20')
            .borderRadius(14)
            .border({ width: 1, color: '#292D36' })
            .onClick(() => {
              this.clearAll();
            })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Column({ space: 14 }) {
          Row() {
            Column({ space: 3 }) {
              Text('近 7 天自动化')
                .fontSize(11)
                .fontColor('#B8BDC6')
              Text(this.state.automationToday + ' 次触发')
                .fontSize(19)
                .fontWeight(FontWeight.Bold)
                .fontColor('#D8F26A')
            }
            .alignItems(HorizontalAlign.Start)
            Blank()
            Text('每条规则都会留下证据')
              .fontSize(9)
              .fontColor('#666B75')
          }
          .width('100%')

          Row({ space: 6 }) {
            ForEach(weekTriggerBars(this.state), (value: number, index: number) => {
              Column({ space: 5 }) {
                Text(value.toString())
                  .fontSize(8)
                  .fontColor(value > 0 ? '#AEB98A' : '#4F545E')
                Column()
                  .width('100%')
                  .height(Math.max(5, Math.round(value / this.maxBar() * 54)))
                  .backgroundColor(value > 0 ? '#D8F26A' : '#2A2E36')
                  .borderRadius(5)
                Text(this.weekdayLabels()[index])
                  .fontSize(8)
                  .fontColor('#6B707A')
              }
              .layoutWeight(1)
              .justifyContent(FlexAlign.End)
            }, (value: number, index: number) => index.toString())
          }
          .width('100%')
          .height(90)
          .alignItems(VerticalAlign.Bottom)
        }
        .width('100%')
        .padding(16)
        .backgroundColor('#17191E')
        .borderRadius(20)
        .border({ width: 1, color: '#262A32' })

        Row({ space: 8 }) {
          ForEach(['全部', '自动化', '手动', '系统'], (item: string) => {
            Text(item)
              .fontSize(11)
              .fontColor(this.filter === item ? '#17190F' : '#9CA1AA')
              .padding({ left: 13, right: 13, top: 8, bottom: 8 })
              .backgroundColor(this.filter === item ? '#D8F26A' : '#191B20')
              .borderRadius(15)
              .border({ width: 1, color: this.filter === item ? '#D8F26A' : '#292D36' })
              .onClick(() => {
                this.filter = item;
              })
          }, (item: string) => item)
        }
        .width('100%')

        if (this.filtered().length === 0) {
          EmptyState({ glyph: '≡', title: '暂无相关记录', detail: '执行场景或让规则触发后，这里会出现完整日志。' })
        } else {
          Column() {
            ForEach(this.filtered(), (log: LogEntry) => {
              LogRow({ log: log, showDate: true })
            }, (log: LogEntry) => log.id)
          }
          .width('100%')
          .padding({ left: 12, right: 12, top: 16 })
          .backgroundColor('#14161A')
          .borderRadius(20)
          .border({ width: 1, color: '#242830' })
        }

        Text('日志本地保留最近 120 条，关闭应用后仍可恢复。')
          .fontSize(9)
          .fontColor('#5F646E')
          .width('100%')
          .textAlign(TextAlign.Center)
          .padding({ bottom: 14 })
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 14, bottom: 20 })
    }
    .scrollBar(BarState.Off)
    .width('100%')
    .height('100%')
    .edgeEffect(EdgeEffect.Spring)
  }
}
