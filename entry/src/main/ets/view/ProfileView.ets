import { pasteboard } from '@kit.BasicServicesKit';
import { AppStore } from '../core/Store';
import { AppState } from '../model/Types';
import { formatClock } from '../model/Types';
import { toast } from '../common/Feedback';

@Component
export struct ProfileView {
  @Require @Prop state: AppState;
  @Prop tick: number = 0;
  onChanged: () => void = () => {};

  private setAutoMode(value: boolean): void {
    AppStore.get().updateSettings(this.state.settings.userName, this.state.settings.dormName, value);
    toast(value ? '自动化已开启' : '自动化已暂停');
    this.onChanged();
  }

  private copySnapshot(): void {
    const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, AppStore.get().exportJson());
    pasteboard.getSystemPasteboard().setData(data).then(() => {
      toast('数据快照已复制到剪贴板');
    }).catch(() => {
      toast('复制失败，请稍后重试');
    });
  }

  private reset(): void {
    AlertDialog.show({
      title: '重置演示数据？',
      message: '设备状态、规则、场景与日志将恢复到初始状态。此操作不可撤销。',
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: {
        value: '确认重置',
        fontColor: '#FF8585',
        action: () => {
          AppStore.get().resetData();
          toast('演示数据已重置');
          this.onChanged();
        }
      }
    });
  }

  @Builder
  private settingRow(title: string, detail: string, right: string) {
    Row() {
      Column({ space: 3 }) {
        Text(title)
          .fontSize(13)
          .fontColor('#E3E0D9')
        Text(detail)
          .fontSize(9)
          .fontColor('#737883')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Text(right)
        .fontSize(10)
        .fontColor('#7D828C')
    }
    .width('100%')
    .padding({ top: 12, bottom: 12 })
    .alignItems(VerticalAlign.Center)
  }

  build() {
    Scroll() {
      Column({ space: 18 }) {
        Row() {
          Text('我的')
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor('#F4F1E9')
          Blank()
          Text('v1.0.0')
            .fontSize(9)
            .fontColor('#777C86')
            .padding({ left: 9, right: 9, top: 5, bottom: 5 })
            .backgroundColor('#191B20')
            .borderRadius(10)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Stack({ alignContent: Alignment.TopStart }) {
          Column()
            .width('100%')
            .height('100%')
            .linearGradient({
              angle: 130,
              colors: [['#242B1C', 0.0], ['#17191E', 1.0]]
            })
          Circle()
            .width(140)
            .height(140)
            .fill('#10D8F26A')
            .position({ x: '70%', y: -52 })

          Column({ space: 16 }) {
            Row({ space: 12 }) {
              Text('尹')
                .fontSize(23)
                .fontWeight(FontWeight.Medium)
                .fontColor('#191B10')
                .width(54)
                .height(54)
                .textAlign(TextAlign.Center)
                .backgroundColor('#D8F26A')
                .borderRadius(27)
              Column({ space: 4 }) {
                Row({ space: 7 }) {
                  Text(this.state.settings.userName)
                    .fontSize(19)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#F5F2EA')
                  Text('独立开发')
                    .fontSize(8)
                    .fontColor('#D8F26A')
                    .padding({ left: 7, right: 7, top: 3, bottom: 3 })
                    .backgroundColor('#2A301E')
                    .borderRadius(8)
                }
                Text('20240313148 · 24 物联 1 班')
                  .fontSize(10)
                  .fontColor('#8B909A')
                Text('GitHub  @YYC408nb')
                  .fontSize(10)
                  .fontColor('#9BA57F')
              }
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')

            Row() {
              Column({ space: 3 }) {
                Text(this.state.devices.length.toString())
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#EDEAE2')
                Text('设备')
                  .fontSize(9)
                  .fontColor('#737883')
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              Column({ space: 3 }) {
                Text(this.state.rules.length.toString())
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#EDEAE2')
                Text('规则')
                  .fontSize(9)
                  .fontColor('#737883')
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              Column({ space: 3 }) {
                Text(this.state.scenes.length.toString())
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#EDEAE2')
                Text('场景')
                  .fontSize(9)
                  .fontColor('#737883')
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              Column({ space: 3 }) {
                Text(this.state.logs.length.toString())
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#EDEAE2')
                Text('日志')
                  .fontSize(9)
                  .fontColor('#737883')
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')
            .padding({ top: 13 })
            .border({ width: { top: 1 }, color: '#2B3026' })
          }
          .padding(18)
          .width('100%')
        }
        .width('100%')
        .height(196)
        .borderRadius(24)
        .clip(true)
        .border({ width: 1, color: '#2D3427' })

        Column() {
          Row() {
            Text('自动化偏好')
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor('#E7E4DD')
            Blank()
            Toggle({ type: ToggleType.Switch, isOn: this.state.settings.autoMode })
              .selectedColor('#D8F26A')
              .width(42)
              .height(24)
              .onChange((value: boolean) => {
                this.setAutoMode(value);
              })
          }
          .width('100%')
          .padding({ top: 12, bottom: 8 })
          .alignItems(VerticalAlign.Center)
          Text(this.state.settings.autoMode ? '传感器变化会触发规则评估；手动场景与开关不受影响。' : '规则暂停自动评估，仍可在规则页手动试运行。')
            .fontSize(9)
            .fontColor('#747983')
            .width('100%')
          Divider().color('#272B33').margin({ top: 8 })
          this.settingRow('数据存储', 'Preferences · JSON 序列化', '本地')
          Divider().color('#272B33')
          this.settingRow('日志上限', '自动清理最旧记录', '120 条')
          Divider().color('#272B33')
          this.settingRow('外观', '深色 · 跟随系统亮度', '暗色')
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 4, bottom: 10 })
        .backgroundColor('#17191E')
        .borderRadius(20)
        .border({ width: 1, color: '#262A32' })

        Column({ space: 12 }) {
          Row() {
            Text('数据与存储')
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor('#E7E4DD')
            Blank()
            Row({ space: 5 }) {
              Circle().width(6).height(6).fill('#7FE0C0')
              Text('已持久化')
                .fontSize(9)
                .fontColor('#7FE0C0')
            }
            .alignItems(VerticalAlign.Center)
          }
          .width('100%')

          Text('最近保存 ' + formatClock(this.state.lastSavedAt) + ' · 关闭应用后重新打开可恢复全部业务数据。')
            .fontSize(10)
            .fontColor('#7C818B')
            .lineHeight(15)
            .width('100%')

          Row({ space: 10 }) {
            Text('复制数据快照')
              .fontSize(11)
              .fontColor('#D8F26A')
              .textAlign(TextAlign.Center)
              .layoutWeight(1)
              .padding({ top: 10, bottom: 10 })
              .backgroundColor('#242A1B')
              .borderRadius(12)
              .onClick(() => {
                this.copySnapshot();
              })
            Text('重置演示数据')
              .fontSize(11)
              .fontColor('#FF9A9A')
              .textAlign(TextAlign.Center)
              .layoutWeight(1)
              .padding({ top: 10, bottom: 10 })
              .backgroundColor('#2B1D20')
              .borderRadius(12)
              .onClick(() => {
                this.reset();
              })
          }
          .width('100%')
        }
        .width('100%')
        .padding(16)
        .backgroundColor('#17191E')
        .borderRadius(20)
        .border({ width: 1, color: '#262A32' })

        Column({ space: 9 }) {
          Text('关于栖光')
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor('#D5D2CB')
            .width('100%')
          Text('《移动应用开发基础》期末大作业 · 主题三 智能场景规则编排与交互仿真')
            .fontSize(10)
            .fontColor('#7C818B')
            .lineHeight(16)
            .width('100%')
          Text('指导教师：王旗    开发环境：DevEco Studio 5.0.13 · HarmonyOS 5.0.5 (API 17)')
            .fontSize(9)
            .fontColor('#666B75')
            .lineHeight(15)
            .width('100%')
        }
        .width('100%')
        .padding(16)
        .backgroundColor('#14161A')
        .borderRadius(18)
        .border({ width: 1, color: '#23272F' })

        Text('栖光 · 让宿舍自己会呼吸')
          .fontSize(9)
          .fontColor('#4F545E')
          .width('100%')
          .textAlign(TextAlign.Center)
          .padding({ bottom: 16 })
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
