import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import {
  AppState,
  AutomationResult,
  AutomationRule,
  LogCategory,
  LogEntry,
  RuleDraft,
  SceneResult,
  ValidationResult,
  makeId
} from '../model/Types';
import { createDefaultState } from './Defaults';
import {
  ManualResult,
  conditionSummary,
  draftToRule,
  manualToggleDevice,
  runAutomation,
  runScene,
  setDeviceOnline,
  updateDeviceProperty,
  validateDraft
} from './RuleEngine';

const STORE_NAME = 'qiguang_store';
const STATE_KEY = 'state_json';

export class AppStore {
  private static instance: AppStore = new AppStore();
  state: AppState = createDefaultState();
  revision: number = 0;
  initialized: boolean = false;
  private prefs: preferences.Preferences | null = null;
  private saveTimer: number = -1;
  private initPromise: Promise<void> | null = null;

  static get(): AppStore {
    return AppStore.instance;
  }

  async init(context: common.Context): Promise<void> {
    if (this.initialized) {
      return;
    }
    if (this.initPromise !== null) {
      await this.initPromise;
      return;
    }
    this.initPromise = this.doInit(context);
    await this.initPromise;
  }

  private async doInit(context: common.Context): Promise<void> {
    try {
      this.prefs = await preferences.getPreferences(context, { name: STORE_NAME });
      const raw = await this.prefs.get(STATE_KEY, '');
      const text = raw as string;
      if (text.length > 0) {
        const parsed = JSON.parse(text) as AppState;
        if (this.isValidState(parsed)) {
          this.state = parsed;
          this.state.lastSavedAt = Date.now();
          this.addSystemLog('数据已恢复', '已从本地存储恢复 ' + this.state.devices.length + ' 台设备、' +
            this.state.rules.length + ' 条规则与 ' + this.state.logs.length + ' 条日志。');
        } else {
          this.state = createDefaultState();
          this.addSystemLog('存储格式升级', '检测到旧版本数据，已载入默认场景并重新建立存储。');
        }
      } else {
        this.state = createDefaultState();
        this.addSystemLog('欢迎来到栖光', '演示数据已就绪。试着运行一个场景，或打开环境模拟观察规则联动。');
      }
    } catch (error) {
      this.state = createDefaultState();
      this.addSystemLog('本地存储不可用', '已使用内存数据继续运行，本次修改可能无法持久化。');
    }
    this.initialized = true;
    this.bump();
    await this.saveNow();
  }

  private isValidState(value: AppState): boolean {
    if (value === null || value === undefined) {
      return false;
    }
    if (value.schemaVersion !== 1) {
      return false;
    }
    if (value.devices === undefined || value.devices.length === 0) {
      return false;
    }
    if (value.rules === undefined || value.scenes === undefined || value.logs === undefined) {
      return false;
    }
    if (value.sensors === undefined || value.settings === undefined) {
      return false;
    }
    return true;
  }

  private addSystemLog(title: string, detail: string): void {
    const log: LogEntry = {
      id: makeId('log'),
      timestamp: Date.now(),
      category: LogCategory.SYSTEM,
      title: title,
      detail: detail,
      ruleId: '',
      success: true
    };
    this.state.logs = [log].concat(this.state.logs);
  }

  bump(): void {
    this.revision = this.revision + 1;
    AppStorage.setOrCreate('qgRevision', this.revision);
  }

  commit(): void {
    this.state.lastSavedAt = Date.now();
    this.bump();
    if (this.saveTimer >= 0) {
      clearTimeout(this.saveTimer);
    }
    this.saveTimer = setTimeout(() => {
      this.saveTimer = -1;
      this.saveNow();
    }, 250);
  }

  async saveNow(): Promise<void> {
    if (this.prefs === null) {
      return;
    }
    try {
      const text = JSON.stringify(this.state);
      await this.prefs.put(STATE_KEY, text);
      await this.prefs.flush();
    } catch (error) {
      // 持久化失败不应阻塞交互，下一次提交会再次尝试。
    }
  }

  toggleDevice(deviceId: string, power: boolean): ManualResult {
    const result = manualToggleDevice(this.state, deviceId, power);
    this.commit();
    return result;
  }

  setDeviceProperty(deviceId: string, field: string, value: number): ManualResult {
    const result = updateDeviceProperty(this.state, deviceId, field, value);
    this.commit();
    return result;
  }

  setOnline(deviceId: string, online: boolean): ManualResult {
    const result = setDeviceOnline(this.state, deviceId, online);
    this.commit();
    return result;
  }

  renameDevice(deviceId: string, name: string): boolean {
    const device = this.state.devices.find((item) => item.id === deviceId);
    if (device === undefined) {
      return false;
    }
    device.name = name;
    device.updatedAt = Date.now();
    this.commit();
    return true;
  }

  executeScene(sceneId: string): SceneResult | null {
    const result = runScene(this.state, sceneId);
    this.commit();
    return result;
  }

  executeAutomation(bypassCooldown: boolean = false): AutomationResult {
    const result = runAutomation(this.state, Date.now(), bypassCooldown);
    this.commit();
    return result;
  }

  applySensors(temperature: number, humidity: number, lux: number, co2: number, presence: boolean):
    AutomationResult {
    this.state.sensors.temperature = temperature;
    this.state.sensors.humidity = humidity;
    this.state.sensors.lux = lux;
    this.state.sensors.co2 = co2;
    this.state.sensors.presence = presence;
    this.state.sensors.updatedAt = Date.now();
    if (!this.state.settings.autoMode) {
      const log: LogEntry = {
        id: makeId('log'),
        timestamp: Date.now(),
        category: LogCategory.SYSTEM,
        title: '自动模式已暂停',
        detail: '环境数据已更新，但本次未执行规则评估。可在“我的”中重新开启。',
        ruleId: '',
        success: true
      };
      this.state.logs = [log].concat(this.state.logs);
      this.state.lastSavedAt = Date.now();
      this.commit();
      return {
        executedRules: [],
        skippedRules: [],
        outcomes: [],
        logs: [log],
        matchedCount: 0,
        message: '环境已更新；自动模式暂停，未执行规则'
      };
    }
    const result = runAutomation(this.state, Date.now(), true);
    this.commit();
    return result;
  }

  saveRule(draft: RuleDraft): ValidationResult {
    const validation = validateDraft(draft, this.state.devices);
    if (!validation.valid) {
      return validation;
    }
    let existing: AutomationRule | null = null;
    for (let i = 0; i < this.state.rules.length; i++) {
      if (this.state.rules[i].id === draft.id) {
        existing = this.state.rules[i];
      }
    }
    const rule = draftToRule(draft, existing);
    if (existing === null) {
      this.state.rules = [rule].concat(this.state.rules);
      this.addSystemLog('新规则已创建', '「' + rule.name + '」：' + conditionSummary(rule, this.state.devices));
    } else {
      this.addSystemLog('规则已更新', '「' + rule.name + '」的触发条件或动作已保存。');
    }
    this.commit();
    return { valid: true, errors: [] };
  }

  deleteRule(ruleId: string): void {
    const next = this.state.rules.filter((item) => item.id !== ruleId);
    this.state.rules = next;
    this.addSystemLog('规则已删除', '删除后不会再参与自动化执行。');
    this.commit();
  }

  toggleRule(ruleId: string, enabled: boolean): void {
    for (let i = 0; i < this.state.rules.length; i++) {
      if (this.state.rules[i].id === ruleId) {
        this.state.rules[i].enabled = enabled;
        this.addSystemLog('规则状态变更', '「' + this.state.rules[i].name + '」已' + (enabled ? '启用' : '暂停') + '。');
      }
    }
    this.commit();
  }

  clearLogs(): void {
    this.state.logs = [];
    this.addSystemLog('日志已清空', '历史运行记录已从本机移除。');
    this.commit();
  }

  updateSettings(userName: string, dormName: string, autoMode: boolean): void {
    this.state.settings.userName = userName;
    this.state.settings.dormName = dormName;
    this.state.settings.autoMode = autoMode;
    this.commit();
  }

  resetData(): void {
    this.state = createDefaultState();
    this.addSystemLog('演示数据已重置', '设备、规则、场景与统计已恢复到初始状态。');
    this.commit();
    this.saveNow();
  }

  exportJson(): string {
    return JSON.stringify(this.state, null, 2);
  }
}
