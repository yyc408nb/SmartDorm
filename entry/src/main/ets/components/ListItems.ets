import { AutomationRule, Device, LogCategory, LogEntry, formatClock } from '../model/Types';
import { actionSummary, conditionSummary } from '../core/RuleEngine';
import { categoryLabel, priorityLabel } from '../model/Catalog';
import { AMBER, BORDER, DANGER, LIME, MINT, MUTED, SURFACE, TEXT } from '../common/Theme';
import { Pill } from './Common';

@Component
export struct RuleCard {
  @Require @Prop rule: AutomationRule;
  @Prop devices: Device[] = [];
  onToggle: (id: string, value: boolean) => void = () => {};
  onOpen: (id: string) => void = () => {};

  build() {
    Row() {
      Column()
        .width(3)
        .height('86%')
        .backgroundColor(this.rule.enabled ? (this.rule.priority >= 3 ? LIME : AMBER) : '#3B3F48')
        .borderRadius(2)

      Column({ space: 8 }) {
        Row() {
          Text(this.rule.name)
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.rule.enabled ? TEXT : '#8A8F99')
            .layoutWeight(1)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })

          Toggle({ type: ToggleType.Switch, isOn: this.rule.enabled })
            .selectedColor(LIME)
            .width(40)
            .height(23)
            .onChange((value: boolean) => {
              this.onToggle(this.rule.id, value);
            })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Text(conditionSummary(this.rule, this.devices))
          .fontSize(11)
          .fontColor(this.rule.enabled ? '#B9BEC8' : '#747983')
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')

        Row({ space: 6 }) {
          Pill({
            text: '优先级 ' + priorityLabel(this.rule.priority),
            color: this.rule.priority >= 3 ? LIME : AMBER,
            bg: this.rule.priority >= 3 ? '#252B19' : '#2A241B'
          })
          Pill({
            text: '冷却 ' + Math.round(this.rule.cooldownSec / 60) + ' 分钟',
            color: MUTED,
            bg: '#22252B'
          })
          Blank()
          Text('触发 ' + this.rule.runCount + ' 次')
            .fontSize(9)
            .fontColor('#6F747E')
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Text(actionSummary(this.rule, this.devices))
          .fontSize(10)
          .fontColor('#7D828C')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
      }
      .layoutWeight(1)
      .padding({ left: 12, top: 12, right: 12, bottom: 12 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .backgroundColor(SURFACE)
    .borderRadius(18)
    .border({ width: 1, color: BORDER })
    .opacity(this.rule.enabled ? 1 : 0.72)
    .onClick(() => {
      this.onOpen(this.rule.id);
    })
  }
}

@Component
export struct LogRow {
  @Require @Prop log: LogEntry;
  @Prop showDate: boolean = false;

  private dotColor(): string {
    if (!this.log.success) {
      return DANGER;
    }
    if (this.log.category === LogCategory.AUTO) {
      return MINT;
    }
    if (this.log.category === LogCategory.MANUAL) {
      return AMBER;
    }
    return '#8FB8FF';
  }

  build() {
    Row({ space: 12 }) {
      Column({ space: 5 }) {
        Text(formatClock(this.log.timestamp))
          .fontSize(11)
          .fontColor('#A7ACB6')
        Text(this.showDate ? (new Date(this.log.timestamp).getMonth() + 1) + '/' +
          new Date(this.log.timestamp).getDate() : '')
          .fontSize(8)
          .fontColor('#626772')
      }
      .width(36)
      .alignItems(HorizontalAlign.End)

      Column() {
        Circle()
          .width(7)
          .height(7)
          .fill(this.dotColor())
        Divider()
          .vertical(true)
          .strokeWidth(1)
          .color('#2A2E36')
          .height(38)
      }
      .width(8)
      .padding({ top: 4 })

      Column({ space: 4 }) {
        Row({ space: 6 }) {
          Text(this.log.title)
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.log.success ? '#E3E1DA' : '#F0A5A5')
            .layoutWeight(1)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Pill({
            text: categoryLabel(this.log.category),
            color: this.dotColor(),
            bg: '#1E2228'
          })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Text(this.log.detail)
          .fontSize(10)
          .fontColor('#7E838D')
          .maxLines(2)
          .lineHeight(15)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      .padding({ bottom: 14 })
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
  }
}
