import { common } from '@kit.AbilityKit';
import { router } from '@kit.ArkUI';
import { AppStore } from '../core/Store';
import {
  AutomationRule,
  CompareOp,
  Condition,
  ConditionSource,
  Device,
  DeviceType,
  MatchMode,
  RuleAction,
  RuleDraft,
  makeId
} from '../model/Types';
import {
  SOURCE_META,
  SourceMeta,
  acModeLabel,
  compareOpOptions,
  deviceTypeLabel,
  opLabel,
  priorityLabel,
  sourceMeta
} from '../model/Catalog';
import { buildContext, evaluateRule, findDevice, ruleToDraft, emptyDraft, validateDraft, draftToRule } from '../core/RuleEngine';
import { toast } from '../common/Feedback';
import { BG, BORDER, DANGER, LIME, MUTED, SURFACE, TEXT } from '../common/Theme';
import { Pill } from '../components/Common';

interface RulePageParams {
  ruleId: string;
}

function cloneDraft(draft: RuleDraft): RuleDraft {
  return {
    id: draft.id,
    name: draft.name,
    enabled: draft.enabled,
    matchMode: draft.matchMode,
    conditions: draft.conditions.slice(),
    actions: draft.actions.slice(),
    cooldownSec: draft.cooldownSec,
    priority: draft.priority
  };
}

@Entry
@Component
struct RuleEditor {
  @State draft: RuleDraft = {
    id: '', name: '', enabled: true, matchMode: MatchMode.ALL, conditions: [], actions: [],
    cooldownSec: 300, priority: 2
  };
  @State devices: Device[] = [];
  @State errors: string[] = [];
  @State ready: boolean = false;
  @State isNew: boolean = true;
  @State testMessage: string = '';
  @State testMatched: boolean = false;
  @State testDone: boolean = false;

  async aboutToAppear(): Promise<void> {
    const store = AppStore.get();
    if (!store.initialized) {
      const context = getContext(this) as common.UIAbilityContext;
      await store.init(context);
    }
    const params = router.getParams() as RulePageParams;
    let ruleId = '';
    if (params !== null && params !== undefined && params.ruleId !== undefined) {
      ruleId = params.ruleId;
    }
    this.devices = store.state.devices;
    if (ruleId.length > 0) {
      for (let i = 0; i < store.state.rules.length; i++) {
        if (store.state.rules[i].id === ruleId) {
          this.draft = ruleToDraft(store.state.rules[i]);
          this.isNew = false;
        }
      }
    } else {
      this.draft = emptyDraft(this.devices);
    }
    this.ready = true;
  }

  private refreshDraft(): void {
    this.draft = cloneDraft(this.draft);
  }

  private setConditionSource(index: number, source: ConditionSource): void {
    const list = this.draft.conditions.slice();
    const old = list[index];
    const meta = sourceMeta(source);
    const next: Condition = {
      id: old.id,
      source: source,
      op: old.op,
      value: source === ConditionSource.PRESENCE ? 1 : meta.min,
      deviceId: old.deviceId
    };
    list[index] = next;
    this.draft.conditions = list;
    this.refreshDraft();
  }

  private setConditionOp(index: number, op: CompareOp): void {
    const list = this.draft.conditions.slice();
    const old = list[index];
    list[index] = { id: old.id, source: old.source, op: op, value: old.value, deviceId: old.deviceId };
    this.draft.conditions = list;
    this.refreshDraft();
  }

  private setConditionValue(index: number, value: number): void {
    const list = this.draft.conditions.slice();
    const old = list[index];
    list[index] = { id: old.id, source: old.source, op: old.op, value: value, deviceId: old.deviceId };
    this.draft.conditions = list;
    this.refreshDraft();
  }

  private setConditionDevice(index: number, deviceId: string): void {
    const list = this.draft.conditions.slice();
    const old = list[index];
    list[index] = { id: old.id, source: old.source, op: old.op, value: old.value, deviceId: deviceId };
    this.draft.conditions = list;
    this.refreshDraft();
  }

  private addCondition(): void {
    if (this.draft.conditions.length >= 5) {
      toast('最多添加 5 个条件');
      return;
    }
    const list = this.draft.conditions.slice();
    list.push({
      id: makeId('c'),
      source: ConditionSource.HUMIDITY,
      op: CompareOp.GT,
      value: 70,
      deviceId: ''
    });
    this.draft.conditions = list;
    this.refreshDraft();
  }

  private removeCondition(index: number): void {
    const list = this.draft.conditions.slice();
    list.splice(index, 1);
    this.draft.conditions = list;
    this.refreshDraft();
  }

  private addAction(): void {
    if (this.draft.actions.length >= 5) {
      toast('最多添加 5 个动作');
      return;
    }
    if (this.devices.length === 0) {
      toast('当前没有可用设备');
      return;
    }
    const list = this.draft.actions.slice();
    list.push({
      id: makeId('a'),
      deviceId: this.devices[0].id,
      power: true,
      value: 60,
      mode: ''
    });
    this.draft.actions = list;
    this.refreshDraft();
  }

  private removeAction(index: number): void {
    const list = this.draft.actions.slice();
    list.splice(index, 1);
    this.draft.actions = list;
    this.refreshDraft();
  }

  private setActionDevice(index: number, deviceId: string): void {
    const list = this.draft.actions.slice();
    const old = list[index];
    const device = findDevice(this.devices, deviceId);
    let value = old.value;
    if (device !== null) {
      if (device.type === DeviceType.AC) {
        value = 26;
      } else if (device.type === DeviceType.CURTAIN) {
        value = 60;
      } else if (device.type === DeviceType.HUMIDIFIER) {
        value = 50;
      } else {
        value = 60;
      }
    }
    list[index] = { id: old.id, deviceId: deviceId, power: old.power, value: value, mode: old.mode };
    this.draft.actions = list;
    this.refreshDraft();
  }

  private setActionPower(index: number, power: boolean): void {
    const list = this.draft.actions.slice();
    const old = list[index];
    list[index] = { id: old.id, deviceId: old.deviceId, power: power, value: old.value, mode: old.mode };
    this.draft.actions = list;
    this.refreshDraft();
  }

  private setActionValue(index: number, value: number): void {
    const list = this.draft.actions.slice();
    const old = list[index];
    list[index] = { id: old.id, deviceId: old.deviceId, power: old.power, value: value, mode: old.mode };
    this.draft.actions = list;
    this.refreshDraft();
  }

  private actionDevice(index: number): Device | null {
    if (index >= this.draft.actions.length) {
      return null;
    }
    return findDevice(this.devices, this.draft.actions[index].deviceId);
  }

  private actionValueLabel(device: Device | null): string {
    if (device === null) {
      return '';
    }
    if (device.type === DeviceType.LIGHT) {
      return '亮度';
    }
    if (device.type === DeviceType.FAN) {
      return '风速';
    }
    if (device.type === DeviceType.AC) {
      return '目标温度';
    }
    if (device.type === DeviceType.HUMIDIFIER) {
      return '目标湿度';
    }
    if (device.type === DeviceType.CURTAIN) {
      return '开合比例';
    }
    return '';
  }

  private actionValueMin(device: Device | null): number {
    if (device === null) {
      return 0;
    }
    if (device.type === DeviceType.LIGHT) {
      return 5;
    }
    if (device.type === DeviceType.FAN) {
      return 10;
    }
    if (device.type === DeviceType.AC) {
      return 16;
    }
    if (device.type === DeviceType.HUMIDIFIER) {
      return 30;
    }
    return 0;
  }

  private actionValueMax(device: Device | null): number {
    if (device === null) {
      return 100;
    }
    if (device.type === DeviceType.AC) {
      return 30;
    }
    if (device.type === DeviceType.HUMIDIFIER) {
      return 80;
    }
    return 100;
  }

  private actionValueUnit(device: Device | null): string {
    if (device === null) {
      return '';
    }
    if (device.type === DeviceType.AC) {
      return '°C';
    }
    if (device.type === DeviceType.HUMIDIFIER || device.type === DeviceType.LIGHT ||
      device.type === DeviceType.FAN || device.type === DeviceType.CURTAIN) {
      return '%';
    }
    return '';
  }

  private testRun(): void {
    const validation = validateDraft(this.draft, this.devices);
    this.errors = validation.errors;
    if (!validation.valid) {
      this.testDone = false;
      return;
    }
    const temp = draftToRule(this.draft, null);
    const evaluation = evaluateRule(temp, buildContext(AppStore.get().state), true);
    this.testMatched = evaluation.matched;
    this.testMessage = evaluation.summary;
    this.testDone = true;
  }

  private save(): void {
    const result = AppStore.get().saveRule(this.draft);
    if (!result.valid) {
      this.errors = result.errors;
      toast('请先修正规则配置');
      return;
    }
    toast(this.isNew ? '规则已创建' : '规则已保存');
    router.back();
  }

  private remove(): void {
    if (this.isNew) {
      router.back();
      return;
    }
    AlertDialog.show({
      title: '删除这条规则？',
      message: '删除后不会再参与自动化执行，历史日志仍会保留。',
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: {
        value: '删除',
        fontColor: '#FF8585',
        action: () => {
          AppStore.get().deleteRule(this.draft.id);
          toast('规则已删除');
          router.back();
        }
      }
    });
  }

  @Builder
  private chip(text: string, active: boolean, onTap: () => void) {
    Text(text)
      .fontSize(10)
      .fontColor(active ? '#17190F' : '#A4A9B2')
      .fontWeight(active ? FontWeight.Medium : FontWeight.Normal)
      .padding({ left: 11, right: 11, top: 6, bottom: 6 })
      .backgroundColor(active ? LIME : '#22252C')
      .borderRadius(13)
      .border({ width: 1, color: active ? LIME : '#2C3038' })
      .onClick(() => {
        onTap();
      })
  }

  @Builder
  private conditionCard(index: number) {
    Column({ space: 10 }) {
      Row() {
        Text('条件 ' + (index + 1))
          .fontSize(11)
          .fontWeight(FontWeight.Medium)
          .fontColor('#D9D6CF')
        Blank()
        Text('移除')
          .fontSize(9)
          .fontColor('#8E939D')
          .onClick(() => {
            this.removeCondition(index);
          })
      }
      .width('100%')

      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(SOURCE_META, (meta: SourceMeta) => {
          this.chip(meta.label, this.draft.conditions[index].source === meta.source, () => {
            this.setConditionSource(index, meta.source)
          })
          Blank().width(6).height(6)
        }, (meta: SourceMeta) => meta.source)
      }
      .width('100%')

      Row({ space: 7 }) {
        ForEach(compareOpOptions(), (op: CompareOp) => {
          this.chip(opLabel(op), this.draft.conditions[index].op === op, () => {
            this.setConditionOp(index, op)
          })
        }, (op: CompareOp) => op)
      }
      .width('100%')

      if (this.draft.conditions[index].source === ConditionSource.DEVICE_ON) {
        Scroll() {
          Row({ space: 7 }) {
            ForEach(this.devices, (device: Device) => {
              this.chip(device.name, this.draft.conditions[index].deviceId === device.id, () => {
                this.setConditionDevice(index, device.id)
              })
            }, (device: Device) => device.id)
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
      }

      if (this.draft.conditions[index].source === ConditionSource.PRESENCE ||
        this.draft.conditions[index].source === ConditionSource.DEVICE_ON) {
        Row() {
          Text(this.draft.conditions[index].value === 1 ? '判断为“是 / 开启”' : '判断为“否 / 关闭”')
            .fontSize(10)
            .fontColor('#9BA0A9')
            .layoutWeight(1)
          Toggle({ type: ToggleType.Switch, isOn: this.draft.conditions[index].value === 1 })
            .selectedColor(LIME)
            .width(40)
            .height(23)
            .onChange((value: boolean) => {
              this.setConditionValue(index, value ? 1 : 0);
            })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      } else {
        Row() {
          Text('阈值')
            .fontSize(10)
            .fontColor('#8B909A')
          Blank()
          Text(this.draft.conditions[index].value.toString() +
            sourceMeta(this.draft.conditions[index].source).unit)
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(LIME)
        }
        .width('100%')
        Slider({
          value: this.draft.conditions[index].value,
          min: sourceMeta(this.draft.conditions[index].source).min,
          max: sourceMeta(this.draft.conditions[index].source).max,
          step: sourceMeta(this.draft.conditions[index].source).step,
          style: SliderStyle.OutSet
        })
          .selectedColor(LIME)
          .trackColor('#2A2E36')
          .blockColor('#F4F1E9')
          .trackThickness(4)
          .width('100%')
          .onChange((value: number) => {
            this.setConditionValue(index, value);
          })
      }
    }
    .width('100%')
    .padding(14)
    .backgroundColor('#1B1E24')
    .borderRadius(16)
    .border({ width: 1, color: '#2B3038' })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  private actionCard(index: number) {
    Column({ space: 10 }) {
      Row() {
        Text('动作 ' + (index + 1))
          .fontSize(11)
          .fontWeight(FontWeight.Medium)
          .fontColor('#D9D6CF')
        Blank()
        Text('移除')
          .fontSize(9)
          .fontColor('#8E939D')
          .onClick(() => {
            this.removeAction(index);
          })
      }
      .width('100%')

      Select(this.deviceOptions())
        .selected(this.deviceIndex(this.draft.actions[index].deviceId))
        .value(findDevice(this.devices, this.draft.actions[index].deviceId)?.name ?? '选择设备')
        .fontColor('#DCD9D2')
        .selectedOptionFontColor(LIME)
        .backgroundColor('#22252C')
        .borderRadius(12)
        .width('100%')
        .onSelect((indexValue: number) => {
          if (indexValue >= 0 && indexValue < this.devices.length) {
            this.setActionDevice(index, this.devices[indexValue].id);
          }
        })

      Row() {
        Text('执行方式')
          .fontSize(10)
          .fontColor('#8B909A')
        Blank()
        this.chip('开启', this.draft.actions[index].power, () => {
          this.setActionPower(index, true)
        })
        Blank().width(6)
        this.chip('关闭', !this.draft.actions[index].power, () => {
          this.setActionPower(index, false)
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (this.draft.actions[index].power && this.actionValueLabel(this.actionDevice(index)).length > 0) {
        Row() {
          Text(this.actionValueLabel(this.actionDevice(index)))
            .fontSize(10)
            .fontColor('#8B909A')
          Blank()
          Text(Math.round(this.draft.actions[index].value) + this.actionValueUnit(this.actionDevice(index)))
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(LIME)
        }
        .width('100%')
        Slider({
          value: this.draft.actions[index].value,
          min: this.actionValueMin(this.actionDevice(index)),
          max: this.actionValueMax(this.actionDevice(index)),
          step: 1,
          style: SliderStyle.OutSet
        })
          .selectedColor(LIME)
          .trackColor('#2A2E36')
          .blockColor('#F4F1E9')
          .trackThickness(4)
          .width('100%')
          .onChange((value: number) => {
            this.setActionValue(index, value);
          })
      }

      if (this.actionDevice(index) !== null && this.actionDevice(index)?.type === DeviceType.AC &&
        this.draft.actions[index].power) {
        Text('空调模式：' + acModeLabel(this.draft.actions[index].mode.length > 0 ?
          this.draft.actions[index].mode : (this.actionDevice(index)?.mode ?? 'cool')))
          .fontSize(9)
          .fontColor('#737883')
          .width('100%')
      }
    }
    .width('100%')
    .padding(14)
    .backgroundColor('#1B1E24')
    .borderRadius(16)
    .border({ width: 1, color: '#2B3038' })
    .alignItems(HorizontalAlign.Start)
  }

  private deviceIndex(deviceId: string): number {
    for (let i = 0; i < this.devices.length; i++) {
      if (this.devices[i].id === deviceId) {
        return i;
      }
    }
    return 0;
  }

  private deviceOptions(): SelectOption[] {
    const options: SelectOption[] = [];
    for (let i = 0; i < this.devices.length; i++) {
      const option: SelectOption = { value: this.devices[i].name };
      options.push(option);
    }
    return options;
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
        Column({ space: 2 }) {
          Text(this.isNew ? '新建规则' : '编辑规则')
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(TEXT)
          Text(this.isNew ? '定义“如果……就……”' : '修改后立即生效')
            .fontSize(9)
            .fontColor(MUTED)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text('保存')
          .fontSize(11)
          .fontColor('#17190F')
          .padding({ left: 14, right: 14, top: 8, bottom: 8 })
          .backgroundColor(LIME)
          .borderRadius(14)
          .onClick(() => {
            this.save();
          })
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
      } else {
        Scroll() {
          Column({ space: 14 }) {
            Column({ space: 8 }) {
              Text('规则名称')
                .fontSize(10)
                .fontColor('#8B909A')
                .width('100%')
              TextInput({ text: this.draft.name, placeholder: '例如：高温自动降温' })
                .fontSize(14)
                .fontColor('#F1EEE7')
                .placeholderColor('#5F646E')
                .backgroundColor('#1B1E24')
                .borderRadius(14)
                .border({ width: 1, color: '#2B3038' })
                .padding({ left: 14, right: 14, top: 12, bottom: 12 })
                .onChange((value: string) => {
                  this.draft.name = value;
                })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)

            Column({ space: 9 }) {
              Row() {
                Text('匹配方式')
                  .fontSize(11)
                  .fontColor('#C9C6BF')
                Blank()
                Text(this.draft.matchMode === MatchMode.ALL ? '全部满足' : '任一满足')
                  .fontSize(10)
                  .fontColor(LIME)
              }
              .width('100%')
              Row({ space: 8 }) {
                this.chip('全部条件满足', this.draft.matchMode === MatchMode.ALL, () => {
                  this.draft.matchMode = MatchMode.ALL;
                  this.refreshDraft();
                })
                this.chip('任一条件满足', this.draft.matchMode === MatchMode.ANY, () => {
                  this.draft.matchMode = MatchMode.ANY;
                  this.refreshDraft();
                })
              }
              .width('100%')
            }
            .width('100%')
            .padding(14)
            .backgroundColor('#17191E')
            .borderRadius(16)
            .border({ width: 1, color: '#262A32' })
            .alignItems(HorizontalAlign.Start)

            Row() {
              Text('触发条件')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor('#EDEAE3')
              Text('  ' + this.draft.conditions.length + '/5')
                .fontSize(9)
                .fontColor('#6F747E')
              Blank()
              Text('+ 添加')
                .fontSize(10)
                .fontColor(LIME)
                .onClick(() => {
                  this.addCondition();
                })
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)

            ForEach(this.draft.conditions, (condition: Condition, index: number) => {
              this.conditionCard(index)
            }, (condition: Condition) => condition.id)

            Row() {
              Text('执行动作')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor('#EDEAE3')
              Text('  ' + this.draft.actions.length + '/5')
                .fontSize(9)
                .fontColor('#6F747E')
              Blank()
              Text('+ 添加')
                .fontSize(10)
                .fontColor(LIME)
                .onClick(() => {
                  this.addAction();
                })
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)
            .margin({ top: 4 })

            ForEach(this.draft.actions, (action: RuleAction, index: number) => {
              this.actionCard(index)
            }, (action: RuleAction) => action.id)

            Column({ space: 12 }) {
              Row() {
                Text('冷却时间')
                  .fontSize(11)
                  .fontColor('#C9C6BF')
                Blank()
                Text(Math.round(this.draft.cooldownSec / 60) + ' 分钟')
                  .fontSize(11)
                  .fontColor(LIME)
              }
              .width('100%')
              Slider({
                value: this.draft.cooldownSec,
                min: 0,
                max: 1800,
                step: 60,
                style: SliderStyle.OutSet
              })
                .selectedColor(LIME)
                .trackColor('#2A2E36')
                .blockColor('#F4F1E9')
                .trackThickness(4)
                .width('100%')
                .onChange((value: number) => {
                  this.draft.cooldownSec = Math.round(value);
                })
              Text('冷却期内即使条件满足也不会重复执行，避免设备频繁动作。')
                .fontSize(9)
                .fontColor('#6F747E')
                .width('100%')

              Divider().color('#272B33')

              Row() {
                Text('优先级')
                  .fontSize(11)
                  .fontColor('#C9C6BF')
                Blank()
                Text('高优先级规则先占用设备')
                  .fontSize(9)
                  .fontColor('#6F747E')
              }
              .width('100%')
              Row({ space: 8 }) {
                this.chip('低 · 1', this.draft.priority === 1, () => {
                  this.draft.priority = 1;
                  this.refreshDraft();
                })
                this.chip('中 · 2', this.draft.priority === 2, () => {
                  this.draft.priority = 2;
                  this.refreshDraft();
                })
                this.chip('高 · 3', this.draft.priority === 3, () => {
                  this.draft.priority = 3;
                  this.refreshDraft();
                })
              }
              .width('100%')
            }
            .width('100%')
            .padding(14)
            .backgroundColor('#17191E')
            .borderRadius(16)
            .border({ width: 1, color: '#262A32' })
            .alignItems(HorizontalAlign.Start)

            Row() {
              Column({ space: 2 }) {
                Text('启用规则')
                  .fontSize(12)
                  .fontColor('#D9D6CF')
                Text('关闭后保留配置，但不参与自动评估')
                  .fontSize(9)
                  .fontColor('#70757F')
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Toggle({ type: ToggleType.Switch, isOn: this.draft.enabled })
                .selectedColor(LIME)
                .width(42)
                .height(24)
                .onChange((value: boolean) => {
                  this.draft.enabled = value;
                })
            }
            .width('100%')
            .padding(14)
            .backgroundColor('#17191E')
            .borderRadius(16)
            .border({ width: 1, color: '#262A32' })
            .alignItems(VerticalAlign.Center)

            if (this.errors.length > 0) {
              Column({ space: 4 }) {
                ForEach(this.errors, (error: string) => {
                  Row({ space: 6 }) {
                    Text('!')
                      .fontSize(9)
                      .fontColor(DANGER)
                    Text(error)
                      .fontSize(10)
                      .fontColor('#E8A0A0')
                      .layoutWeight(1)
                  }
                  .width('100%')
                }, (error: string, index: number) => index.toString())
              }
              .width('100%')
              .padding(12)
              .backgroundColor('#2B1D20')
              .borderRadius(12)
              .border({ width: 1, color: '#492E33' })
            }

            if (this.testDone) {
              Column({ space: 6 }) {
                Row() {
                  Text('试运行结果')
                    .fontSize(11)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(this.testMatched ? LIME : '#C9C6BF')
                  Blank()
                  Text(this.testMatched ? '条件满足' : '条件未满足')
                    .fontSize(9)
                    .fontColor(this.testMatched ? LIME : '#8B909A')
                }
                .width('100%')
                Text(this.testMessage)
                  .fontSize(10)
                  .fontColor('#A7ACB5')
                  .lineHeight(16)
                  .width('100%')
                Text('试运行仅评估条件，不会实际改动设备。')
                  .fontSize(8)
                  .fontColor('#666B75')
              }
              .width('100%')
              .padding(12)
              .backgroundColor(this.testMatched ? '#20251A' : '#1B1E24')
              .borderRadius(12)
              .border({ width: 1, color: this.testMatched ? '#39412A' : '#2A2E36' })
            }

            Row({ space: 10 }) {
              if (!this.isNew) {
                Text('删除规则')
                  .fontSize(11)
                  .fontColor('#FF9A9A')
                  .textAlign(TextAlign.Center)
                  .layoutWeight(1)
                  .padding({ top: 12, bottom: 12 })
                  .backgroundColor('#2B1D20')
                  .borderRadius(14)
                  .onClick(() => {
                    this.remove();
                  })
              }
              Text('试运行')
                .fontSize(11)
                .fontColor('#D8D5CE')
                .textAlign(TextAlign.Center)
                .layoutWeight(1)
                .padding({ top: 12, bottom: 12 })
                .backgroundColor('#262A32')
                .borderRadius(14)
                .onClick(() => {
                  this.testRun();
                })
              Text('保存规则')
                .fontSize(11)
                .fontWeight(FontWeight.Medium)
                .fontColor('#17190F')
                .textAlign(TextAlign.Center)
                .layoutWeight(1.5)
                .padding({ top: 12, bottom: 12 })
                .backgroundColor(LIME)
                .borderRadius(14)
                .onClick(() => {
                  this.save();
                })
            }
            .width('100%')
            .padding({ top: 6, bottom: 22 })
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 8 })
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
