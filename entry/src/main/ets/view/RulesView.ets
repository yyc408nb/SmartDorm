import { AppStore } from '../core/Store';
import { AppState, AutomationRule } from '../model/Types';
import { RuleCard } from '../components/ListItems';
import { EmptyState } from '../components/Common';
import { activeRuleCount } from '../core/RuleEngine';
import { toast } from '../common/Feedback';

@Component
export struct RulesView {
  @Require @Prop state: AppState;
  @Prop tick: number = 0;
  onChanged: () => void = () => {};
  onEdit: (id: string) => void = () => {};
  onCreate: () => void = () => {};
  @State filter: string = '全部';

  private filtered(): AutomationRule[] {
    if (this.filter === '启用') {
      return this.state.rules.filter((item: AutomationRule) => item.enabled);
    }
    if (this.filter === '暂停') {
      return this.state.rules.filter((item: AutomationRule) => !item.enabled);
    }
    return this.state.rules;
  }

  private toggle(id: string, value: boolean): void {
    AppStore.get().toggleRule(id, value);
    toast(value ? '规则已启用' : '规则已暂停');
    this.onChanged();
  }

  build() {
    Scroll() {
      Column({ space: 18 }) {
        Row() {
          Column({ space: 3 }) {
            Text('规则')
              .fontSize(28)
              .fontWeight(FontWeight.Bold)
              .fontColor('#F4F1E9')
            Text('把“如果……就……”变成宿舍的本能')
              .fontSize(11)
              .fontColor('#858A94')
          }
          .alignItems(HorizontalAlign.Start)

          Blank()

          Text('+ 新建')
            .fontSize(11)
            .fontWeight(FontWeight.Medium)
            .fontColor('#17190F')
            .padding({ left: 14, right: 14, top: 9, bottom: 9 })
            .backgroundColor('#D8F26A')
            .borderRadius(16)
            .onClick(() => {
              this.onCreate();
            })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Stack({ alignContent: Alignment.TopStart }) {
          Column()
            .width('100%')
            .height('100%')
            .linearGradient({
              angle: 120,
              colors: [['#20261B', 0.0], ['#17191E', 0.9]]
            })
          Circle()
            .width(130)
            .height(130)
            .fill('#10D8F26A')
            .position({ x: '72%', y: -50 })

          Column({ space: 12 }) {
            Row() {
              Text('自动化编排')
                .fontSize(12)
                .fontColor('#C9CEC1')
              Blank()
              Text(activeRuleCount(this.state.rules) + ' / ' + this.state.rules.length + ' 条启用')
                .fontSize(9)
                .fontColor('#9BA57F')
            }
            .width('100%')

            Row({ space: 2 }) {
              Column({ space: 5 }) {
                Text(this.state.automationToday.toString())
                  .fontSize(28)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#D8F26A')
                Text('今日触发')
                  .fontSize(9)
                  .fontColor('#7C818B')
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Column({ space: 5 }) {
                Text(this.state.rules.filter((item: AutomationRule) => item.enabled).length.toString())
                  .fontSize(28)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#F2B36D')
                Text('生效规则')
                  .fontSize(9)
                  .fontColor('#7C818B')
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Column({ space: 5 }) {
                Text(this.state.rules.filter((item: AutomationRule) => item.priority >= 3).length.toString())
                  .fontSize(28)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#7FE0C0')
                Text('高优先级')
                  .fontSize(9)
                  .fontColor('#7C818B')
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
            }
            .width('100%')

            Text('条件满足后自动执行；多个规则争用同一设备时，优先级高者先行，另外的规则会记录让行。')
              .fontSize(9)
              .fontColor('#747A83')
              .lineHeight(14)
              .width('100%')
          }
          .padding(16)
          .width('100%')
        }
        .width('100%')
        .height(160)
        .borderRadius(22)
        .clip(true)
        .border({ width: 1, color: '#2A3024' })

        Row({ space: 8 }) {
          ForEach(['全部', '启用', '暂停'], (item: string) => {
            Text(item)
              .fontSize(11)
              .fontColor(this.filter === item ? '#17190F' : '#9CA1AA')
              .padding({ left: 14, right: 14, top: 8, bottom: 8 })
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
          EmptyState({
            glyph: '⌘',
            title: this.filter === '全部' ? '还没有规则' : '这个分组是空的',
            detail: this.filter === '全部' ? '创建第一条自动化，让环境自己做出反应。' : '切换筛选查看其他规则。'
          })
        } else {
          Column({ space: 10 }) {
            ForEach(this.filtered(), (rule: AutomationRule) => {
              RuleCard({
                rule: rule,
                devices: this.state.devices,
                onToggle: (id: string, value: boolean) => {
                  this.toggle(id, value);
                },
                onOpen: (id: string) => {
                  this.onEdit(id);
                }
              })
            }, (rule: AutomationRule) => rule.id)
          }
          .width('100%')
        }

        Text('提示：点击规则卡片可编辑条件、动作、冷却时间与优先级。')
          .fontSize(9)
          .fontColor('#5F646E')
          .width('100%')
          .textAlign(TextAlign.Center)
          .padding({ top: 4, bottom: 12 })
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
