import {
  ActionOutcome,
  AppState,
  AutomationResult,
  AutomationRule,
  CompareOp,
  Condition,
  ConditionResult,
  ConditionSource,
  Device,
  DeviceType,
  LogCategory,
  LogEntry,
  MatchMode,
  RuleAction,
  RuleDraft,
  RuleEvaluation,
  Scene,
  SceneResult,
  ValidationResult,
  makeId
} from '../model/Types';
import { SOURCE_META, devicePrimaryValue, opLabel, priorityLabel, sourceLabel, sourceMeta } from '../model/Catalog';

export interface EvalContext {
  devices: Device[];
  sensors: {
    temperature: number;
    humidity: number;
    lux: number;
    co2: number;
    presence: boolean;
    updatedAt: number;
  };
  now: number;
}

export interface ManualResult {
  success: boolean;
  message: string;
  device: Device | null;
  log: LogEntry | null;
}

function clamp(value: number, min: number, max: number): number {
  if (value < min) {
    return min;
  }
  if (value > max) {
    return max;
  }
  return value;
}

export function findDevice(devices: Device[], deviceId: string): Device | null {
  for (let i = 0; i < devices.length; i++) {
    if (devices[i].id === deviceId) {
      return devices[i];
    }
  }
  return null;
}

export function buildContext(state: AppState, now: number = Date.now()): EvalContext {
  return {
    devices: state.devices,
    sensors: state.sensors,
    now: now
  };
}

export function actualValue(condition: Condition, ctx: EvalContext): number {
  if (condition.source === ConditionSource.PRESENCE) {
    return ctx.sensors.presence ? 1 : 0;
  }
  if (condition.source === ConditionSource.HOUR) {
    return new Date(ctx.now).getHours();
  }
  if (condition.source === ConditionSource.DEVICE_ON) {
    const device = findDevice(ctx.devices, condition.deviceId);
    if (device === null) {
      return -1;
    }
    return device.power ? 1 : 0;
  }
  if (condition.source === ConditionSource.TEMPERATURE) {
    return ctx.sensors.temperature;
  }
  if (condition.source === ConditionSource.HUMIDITY) {
    return ctx.sensors.humidity;
  }
  if (condition.source === ConditionSource.LUX) {
    return ctx.sensors.lux;
  }
  return ctx.sensors.co2;
}

export function compareValue(actual: number, op: CompareOp, expected: number): boolean {
  if (op === CompareOp.GT) {
    return actual > expected;
  }
  if (op === CompareOp.GTE) {
    return actual >= expected;
  }
  if (op === CompareOp.LT) {
    return actual < expected;
  }
  if (op === CompareOp.LTE) {
    return actual <= expected;
  }
  return Math.abs(actual - expected) < 0.001;
}

export function conditionText(condition: Condition, devices: Device[]): string {
  const meta = sourceMeta(condition.source);
  let left = meta.label;
  if (condition.source === ConditionSource.DEVICE_ON) {
    const device = findDevice(devices, condition.deviceId);
    left = device === null ? '未知设备' : device.name;
  }
  if (condition.source === ConditionSource.PRESENCE) {
    return '宿舍' + (condition.value === 1 ? '有人' : '无人');
  }
  const suffix = meta.unit.length > 0 ? meta.unit : '';
  return left + ' ' + opLabel(condition.op) + ' ' + formatThreshold(condition.value) + suffix;
}

export function formatThreshold(value: number): string {
  if (Math.abs(value - Math.round(value)) < 0.001) {
    return Math.round(value).toString();
  }
  return value.toFixed(1);
}

export function evaluateCondition(condition: Condition, ctx: EvalContext): ConditionResult {
  const actual = actualValue(condition, ctx);
  const matched = actual >= 0 && compareValue(actual, condition.op, condition.value);
  const meta = sourceMeta(condition.source);
  const unit = meta.unit;
  let actualText = formatThreshold(actual);
  if (condition.source === ConditionSource.PRESENCE) {
    actualText = actual === 1 ? '有人' : '无人';
  } else if (condition.source === ConditionSource.DEVICE_ON) {
    actualText = actual === 1 ? '开启' : '关闭';
  } else if (unit.length > 0) {
    actualText = actualText + unit;
  }
  const left = condition.source === ConditionSource.DEVICE_ON
    ? deviceName(ctx.devices, condition.deviceId) : meta.label;
  return {
    condition: condition,
    actual: actual,
    matched: matched,
    label: left + ' ' + actualText
  };
}

function deviceName(devices: Device[], deviceId: string): string {
  const device = findDevice(devices, deviceId);
  return device === null ? '未知设备' : device.name;
}

export function evaluateRule(rule: AutomationRule, ctx: EvalContext, bypassCooldown: boolean = false): RuleEvaluation {
  const results: ConditionResult[] = [];
  let matchedCount = 0;
  for (let i = 0; i < rule.conditions.length; i++) {
    const result = evaluateCondition(rule.conditions[i], ctx);
    results.push(result);
    if (result.matched) {
      matchedCount++;
    }
  }
  let matched = false;
  if (rule.conditions.length > 0) {
    matched = rule.matchMode === MatchMode.ALL ? matchedCount === rule.conditions.length : matchedCount > 0;
  }
  const blocked = !bypassCooldown && rule.lastTriggeredAt > 0 &&
    ctx.now - rule.lastTriggeredAt < rule.cooldownSec * 1000;
  let summary = '';
  for (let i = 0; i < results.length; i++) {
    if (i > 0) {
      summary = summary + (rule.matchMode === MatchMode.ALL ? ' 且 ' : ' 或 ');
    }
    summary = summary + results[i].label + (results[i].matched ? ' ✓' : ' ✕');
  }
  return {
    rule: rule,
    matched: matched,
    results: results,
    blockedByCooldown: blocked,
    summary: summary
  };
}

export function evaluateAll(rules: AutomationRule[], ctx: EvalContext, bypassCooldown: boolean = false):
  RuleEvaluation[] {
  const list: RuleEvaluation[] = [];
  for (let i = 0; i < rules.length; i++) {
    list.push(evaluateRule(rules[i], ctx, bypassCooldown));
  }
  return list;
}

export function actionText(action: RuleAction, devices: Device[]): string {
  const device = findDevice(devices, action.deviceId);
  if (device === null) {
    return '未知设备';
  }
  if (!action.power) {
    return device.name + ' → 关闭';
  }
  if (device.type === DeviceType.LIGHT) {
    return device.name + ' → 开 · 亮度 ' + Math.round(action.value) + '%';
  }
  if (device.type === DeviceType.FAN) {
    return device.name + ' → 开 · 风速 ' + Math.round(action.value) + '%';
  }
  if (device.type === DeviceType.AC) {
    const mode = action.mode.length > 0 ? ' · ' + modeLabel(action.mode) : '';
    return device.name + ' → 开 · ' + Math.round(action.value) + '°C' + mode;
  }
  if (device.type === DeviceType.HUMIDIFIER) {
    return device.name + ' → 开 · 目标湿度 ' + Math.round(action.value) + '%';
  }
  if (device.type === DeviceType.CURTAIN) {
    return device.name + ' → 开合 ' + Math.round(action.value) + '%';
  }
  return device.name + ' → 通电';
}

function modeLabel(mode: string): string {
  if (mode === 'dry') {
    return '除湿';
  }
  if (mode === 'cool') {
    return '制冷';
  }
  if (mode === 'heat') {
    return '制热';
  }
  return '自动';
}

export function applyAction(state: AppState, action: RuleAction, now: number): ActionOutcome {
  const device = findDevice(state.devices, action.deviceId);
  if (device === null) {
    return {
      action: action,
      applied: false,
      reason: '目标设备不存在',
      deviceName: '未知设备'
    };
  }
  if (!device.online) {
    return {
      action: action,
      applied: false,
      reason: device.name + ' 离线，动作被跳过',
      deviceName: device.name
    };
  }
  if (!action.power) {
    device.power = false;
    device.updatedAt = now;
    return {
      action: action,
      applied: true,
      reason: device.name + ' 已关闭',
      deviceName: device.name
    };
  }
  device.power = true;
  if (device.type === DeviceType.LIGHT) {
    device.brightness = clamp(Math.round(action.value), 5, 100);
  } else if (device.type === DeviceType.FAN) {
    device.speed = clamp(Math.round(action.value), 10, 100);
  } else if (device.type === DeviceType.AC) {
    device.targetTemp = clamp(Math.round(action.value), 16, 30);
    if (action.mode.length > 0) {
      device.mode = action.mode;
    }
  } else if (device.type === DeviceType.HUMIDIFIER) {
    device.brightness = clamp(Math.round(action.value), 30, 80);
  } else if (device.type === DeviceType.CURTAIN) {
    device.position = clamp(Math.round(action.value), 0, 100);
  }
  device.updatedAt = now;
  return {
    action: action,
    applied: true,
    reason: device.name + ' → ' + devicePrimaryValue(device),
    deviceName: device.name
  };
}

export function runAutomation(state: AppState, now: number = Date.now(), bypassCooldown: boolean = false):
  AutomationResult {
  const ctx = buildContext(state, now);
  const evaluations = evaluateAll(state.rules, ctx, bypassCooldown);
  const candidates: RuleEvaluation[] = [];
  let matchedCount = 0;
  for (let i = 0; i < evaluations.length; i++) {
    const evaluation = evaluations[i];
    if (evaluation.matched && evaluation.rule.enabled) {
      matchedCount++;
      if (!evaluation.blockedByCooldown) {
        candidates.push(evaluation);
      }
    }
  }
  candidates.sort((a: RuleEvaluation, b: RuleEvaluation) => {
    if (a.rule.priority !== b.rule.priority) {
      return b.rule.priority - a.rule.priority;
    }
    return a.rule.lastTriggeredAt - b.rule.lastTriggeredAt;
  });

  const claimed: Map<string, string> = new Map<string, string>();
  const executed: AutomationRule[] = [];
  const skipped: AutomationRule[] = [];
  const outcomes: ActionOutcome[] = [];
  const logs: LogEntry[] = [];

  for (let i = 0; i < candidates.length; i++) {
    const rule = candidates[i].rule;
    let appliedCount = 0;
    const details: string[] = [];
    for (let a = 0; a < rule.actions.length; a++) {
      const action = rule.actions[a];
      const owner = claimed.get(action.deviceId);
      if (owner !== undefined) {
        outcomes.push({
          action: action,
          applied: false,
          reason: '与更高优先级规则「' + owner + '」冲突，已让行',
          deviceName: deviceName(state.devices, action.deviceId)
        });
        details.push('冲突让行：' + deviceName(state.devices, action.deviceId));
        continue;
      }
      const outcome = applyAction(state, action, now);
      outcomes.push(outcome);
      if (outcome.applied) {
        claimed.set(action.deviceId, rule.name);
        appliedCount++;
        details.push(outcome.reason);
      } else {
        details.push(outcome.reason);
      }
    }
    if (appliedCount > 0) {
      rule.lastTriggeredAt = now;
      rule.runCount = rule.runCount + 1;
      state.automationToday = state.automationToday + 1;
      state.energyToday = Math.round((state.energyToday + 0.012) * 1000) / 1000;
      executed.push(rule);
      logs.push({
        id: makeId('log'),
        timestamp: now,
        category: LogCategory.AUTO,
        title: '规则「' + rule.name + '」已执行',
        detail: appliedCount + ' 个动作完成：' + details.join('；'),
        ruleId: rule.id,
        success: true
      });
    } else {
      skipped.push(rule);
      logs.push({
        id: makeId('log'),
        timestamp: now,
        category: LogCategory.SYSTEM,
        title: '规则「' + rule.name + '」未能执行',
        detail: details.join('；'),
        ruleId: rule.id,
        success: false
      });
    }
  }

  state.logs = logs.concat(state.logs);
  if (state.logs.length > 120) {
    state.logs = state.logs.slice(0, 120);
  }
  state.lastSavedAt = now;

  let message = '';
  if (executed.length > 0) {
    message = executed.length + ' 条规则执行，' + outcomes.filter((item: ActionOutcome) => item.applied).length +
      ' 个动作完成';
  } else if (matchedCount > 0) {
    message = '条件已满足，但处于冷却期或动作冲突，本次未执行';
  } else {
    message = '环境平稳，没有规则被触发';
  }
  return {
    executedRules: executed,
    skippedRules: skipped,
    outcomes: outcomes,
    logs: logs,
    matchedCount: matchedCount,
    message: message
  };
}

export function runScene(state: AppState, sceneId: string, now: number = Date.now()): SceneResult | null {
  let scene: Scene | null = null;
  for (let i = 0; i < state.scenes.length; i++) {
    if (state.scenes[i].id === sceneId) {
      scene = state.scenes[i];
    }
  }
  if (scene === null) {
    return null;
  }
  const outcomes: ActionOutcome[] = [];
  const details: string[] = [];
  let applied = 0;
  for (let i = 0; i < scene.actions.length; i++) {
    const outcome = applyAction(state, scene.actions[i], now);
    outcomes.push(outcome);
    details.push(outcome.reason);
    if (outcome.applied) {
      applied++;
    }
  }
  scene.lastRunAt = now;
  scene.runCount = scene.runCount + 1;
  state.energyToday = Math.round((state.energyToday + 0.008) * 1000) / 1000;
  const log: LogEntry = {
    id: makeId('log'),
    timestamp: now,
    category: LogCategory.MANUAL,
    title: '场景「' + scene.name + '」已执行',
    detail: applied + '/' + scene.actions.length + ' 个动作完成：' + details.join('；'),
    ruleId: scene.id,
    success: applied > 0
  };
  state.logs = [log].concat(state.logs);
  if (state.logs.length > 120) {
    state.logs = state.logs.slice(0, 120);
  }
  state.lastSavedAt = now;
  return {
    scene: scene,
    outcomes: outcomes,
    log: log,
    message: applied + '/' + scene.actions.length + ' 个设备响应'
  };
}

export function manualToggleDevice(state: AppState, deviceId: string, power: boolean, now: number = Date.now()):
  ManualResult {
  const device = findDevice(state.devices, deviceId);
  if (device === null) {
    return { success: false, message: '设备不存在', device: null, log: null };
  }
  if (!device.online) {
    const log: LogEntry = {
      id: makeId('log'),
      timestamp: now,
      category: LogCategory.SYSTEM,
      title: device.name + ' 指令失败',
      detail: '设备离线，指令未送达。请检查网络或网关。',
      ruleId: device.id,
      success: false
    };
    state.logs = [log].concat(state.logs);
    return { success: false, message: '设备离线，指令未送达', device: device, log: log };
  }
  device.power = power;
  if (power && device.type === DeviceType.CURTAIN && device.position === 0) {
    device.position = 60;
  }
  device.updatedAt = now;
  const log: LogEntry = {
    id: makeId('log'),
    timestamp: now,
    category: LogCategory.MANUAL,
    title: device.name + (power ? ' 已开启' : ' 已关闭'),
    detail: devicePrimaryValue(device),
    ruleId: device.id,
    success: true
  };
  state.logs = [log].concat(state.logs);
  state.energyToday = Math.round((state.energyToday + (power ? 0.006 : 0)) * 1000) / 1000;
  state.lastSavedAt = now;
  return { success: true, message: log.title, device: device, log: log };
}

export function updateDeviceProperty(state: AppState, deviceId: string, field: string, value: number,
  now: number = Date.now()): ManualResult {
  const device = findDevice(state.devices, deviceId);
  if (device === null) {
    return { success: false, message: '设备不存在', device: null, log: null };
  }
  if (!device.online) {
    return { success: false, message: '设备离线，参数未同步', device: device, log: null };
  }
  if (field === 'brightness') {
    device.brightness = clamp(Math.round(value), 5, 100);
  } else if (field === 'speed') {
    device.speed = clamp(Math.round(value), 10, 100);
  } else if (field === 'targetTemp') {
    device.targetTemp = clamp(Math.round(value), 16, 30);
  } else if (field === 'position') {
    device.position = clamp(Math.round(value), 0, 100);
  } else if (field === 'humidity') {
    device.brightness = clamp(Math.round(value), 30, 80);
  }
  device.updatedAt = now;
  state.lastSavedAt = now;
  return { success: true, message: devicePrimaryValue(device), device: device, log: null };
}

export function setDeviceOnline(state: AppState, deviceId: string, online: boolean, now: number = Date.now()):
  ManualResult {
  const device = findDevice(state.devices, deviceId);
  if (device === null) {
    return { success: false, message: '设备不存在', device: null, log: null };
  }
  device.online = online;
  device.updatedAt = now;
  const log: LogEntry = {
    id: makeId('log'),
    timestamp: now,
    category: LogCategory.SYSTEM,
    title: device.name + (online ? ' 已上线' : ' 已离线'),
    detail: online ? '设备心跳恢复，可接收自动化指令' : '已模拟断网，用于验证异常处理',
    ruleId: device.id,
    success: online
  };
  state.logs = [log].concat(state.logs);
  state.lastSavedAt = now;
  return { success: true, message: log.title, device: device, log: log };
}

export function validateDraft(draft: RuleDraft, devices: Device[]): ValidationResult {
  const errors: string[] = [];
  if (draft.name.trim().length === 0) {
    errors.push('请填写规则名称');
  } else if (draft.name.trim().length > 20) {
    errors.push('规则名称不能超过 20 个字');
  }
  if (draft.conditions.length === 0) {
    errors.push('至少添加 1 个触发条件');
  }
  if (draft.conditions.length > 5) {
    errors.push('触发条件最多 5 个');
  }
  if (draft.actions.length === 0) {
    errors.push('至少添加 1 个执行动作');
  }
  if (draft.actions.length > 5) {
    errors.push('执行动作最多 5 个');
  }
  if (draft.cooldownSec < 0 || draft.cooldownSec > 86400) {
    errors.push('冷却时间需在 0—86400 秒之间');
  }
  if (draft.priority < 1 || draft.priority > 3) {
    errors.push('优先级需为 1—3');
  }
  for (let i = 0; i < draft.conditions.length; i++) {
    const condition = draft.conditions[i];
    const meta = sourceMeta(condition.source);
    if (condition.value < meta.min || condition.value > meta.max) {
      errors.push(meta.label + '阈值需在 ' + meta.min + '—' + meta.max + meta.unit + ' 之间');
    }
    if (condition.source === ConditionSource.DEVICE_ON && findDevice(devices, condition.deviceId) === null) {
      errors.push('第 ' + (i + 1) + ' 个条件未选择有效设备');
    }
    for (let j = i + 1; j < draft.conditions.length; j++) {
      const other = draft.conditions[j];
      if (other.source === condition.source && other.op === condition.op &&
        Math.abs(other.value - condition.value) < 0.001) {
        errors.push('存在重复条件，请合并');
      }
    }
  }
  for (let i = 0; i < draft.actions.length; i++) {
    const target = findDevice(devices, draft.actions[i].deviceId);
    if (target === null) {
      errors.push('第 ' + (i + 1) + ' 个动作的目标设备不存在');
      continue;
    }
    if (draft.actions[i].power) {
      if (target.type === DeviceType.LIGHT && (draft.actions[i].value < 5 || draft.actions[i].value > 100)) {
        errors.push(target.name + ' 的亮度需在 5—100% 之间');
      } else if (target.type === DeviceType.FAN && (draft.actions[i].value < 10 || draft.actions[i].value > 100)) {
        errors.push(target.name + ' 的风速需在 10—100% 之间');
      } else if (target.type === DeviceType.AC && (draft.actions[i].value < 16 || draft.actions[i].value > 30)) {
        errors.push(target.name + ' 的目标温度需在 16—30°C 之间');
      } else if (target.type === DeviceType.HUMIDIFIER &&
        (draft.actions[i].value < 30 || draft.actions[i].value > 80)) {
        errors.push(target.name + ' 的目标湿度需在 30—80% 之间');
      } else if (target.type === DeviceType.CURTAIN &&
        (draft.actions[i].value < 0 || draft.actions[i].value > 100)) {
        errors.push(target.name + ' 的开合比例需在 0—100% 之间');
      }
    }
  }
  return { valid: errors.length === 0, errors: errors };
}

export function draftToRule(draft: RuleDraft, existing: AutomationRule | null, now: number = Date.now()):
  AutomationRule {
  if (existing !== null) {
    existing.name = draft.name.trim();
    existing.enabled = draft.enabled;
    existing.matchMode = draft.matchMode;
    existing.conditions = draft.conditions;
    existing.actions = draft.actions;
    existing.cooldownSec = draft.cooldownSec;
    existing.priority = draft.priority;
    return existing;
  }
  return {
    id: makeId('rule'),
    name: draft.name.trim(),
    enabled: draft.enabled,
    matchMode: draft.matchMode,
    conditions: draft.conditions,
    actions: draft.actions,
    cooldownSec: draft.cooldownSec,
    priority: draft.priority,
    lastTriggeredAt: 0,
    runCount: 0,
    createdAt: now
  };
}

export function ruleToDraft(rule: AutomationRule): RuleDraft {
  return {
    id: rule.id,
    name: rule.name,
    enabled: rule.enabled,
    matchMode: rule.matchMode,
    conditions: rule.conditions,
    actions: rule.actions,
    cooldownSec: rule.cooldownSec,
    priority: rule.priority
  };
}

export function emptyDraft(devices: Device[]): RuleDraft {
  const firstDevice = devices.length > 0 ? devices[0].id : '';
  let firstValue = 60;
  if (devices.length > 0) {
    if (devices[0].type === DeviceType.AC) {
      firstValue = 26;
    } else if (devices[0].type === DeviceType.HUMIDIFIER) {
      firstValue = 50;
    } else if (devices[0].type === DeviceType.CURTAIN) {
      firstValue = 60;
    }
  }
  return {
    id: '',
    name: '',
    enabled: true,
    matchMode: MatchMode.ALL,
    conditions: [{
      id: makeId('c'),
      source: ConditionSource.TEMPERATURE,
      op: CompareOp.GT,
      value: 27,
      deviceId: ''
    }],
    actions: [{
      id: makeId('a'),
      deviceId: firstDevice,
      power: true,
      value: firstValue,
      mode: ''
    }],
    cooldownSec: 300,
    priority: 2
  };
}

export function conditionSummary(rule: AutomationRule, devices: Device[]): string {
  if (rule.conditions.length === 0) {
    return '未设置条件';
  }
  const parts: string[] = [];
  for (let i = 0; i < rule.conditions.length; i++) {
    parts.push(conditionText(rule.conditions[i], devices));
  }
  return parts.join(rule.matchMode === MatchMode.ALL ? ' 且 ' : ' 或 ');
}

export function actionSummary(rule: AutomationRule, devices: Device[]): string {
  if (rule.actions.length === 0) {
    return '未设置动作';
  }
  const parts: string[] = [];
  for (let i = 0; i < rule.actions.length && i < 3; i++) {
    parts.push(actionText(rule.actions[i], devices));
  }
  if (rule.actions.length > 3) {
    parts.push('等 ' + rule.actions.length + ' 个动作');
  }
  return parts.join('；');
}

export function comfortScore(state: AppState): number {
  const sensors = state.sensors;
  let score = 100;
  if (sensors.temperature < 24) {
    score = score - Math.min(18, (24 - sensors.temperature) * 5);
  } else if (sensors.temperature > 27) {
    score = score - Math.min(20, (sensors.temperature - 27) * 6);
  }
  if (sensors.humidity < 40) {
    score = score - Math.min(15, (40 - sensors.humidity) * 0.8);
  } else if (sensors.humidity > 65) {
    score = score - Math.min(18, (sensors.humidity - 65) * 0.9);
  }
  if (sensors.co2 > 800) {
    score = score - Math.min(25, (sensors.co2 - 800) / 40);
  }
  if (sensors.lux < 150) {
    score = score - 6;
  } else if (sensors.lux > 700) {
    score = score - 4;
  }
  if (!sensors.presence) {
    score = score - 3;
  }
  return Math.max(35, Math.min(100, Math.round(score)));
}

export function comfortLabel(score: number): string {
  if (score >= 90) {
    return '舒适';
  }
  if (score >= 75) {
    return '良好';
  }
  if (score >= 60) {
    return '一般';
  }
  return '需改善';
}

export function totalPower(devices: Device[]): number {
  let total = 0;
  for (let i = 0; i < devices.length; i++) {
    if (devices[i].online && devices[i].power) {
      total = total + devices[i].powerDraw;
    }
  }
  return total;
}

export function onlineCount(devices: Device[]): number {
  let count = 0;
  for (let i = 0; i < devices.length; i++) {
    if (devices[i].online) {
      count++;
    }
  }
  return count;
}

export function activeRuleCount(rules: AutomationRule[]): number {
  let count = 0;
  for (let i = 0; i < rules.length; i++) {
    if (rules[i].enabled) {
      count++;
    }
  }
  return count;
}

export function weekTriggerBars(state: AppState, days: number = 7): number[] {
  const bars: number[] = [];
  const now = new Date();
  for (let d = days - 1; d >= 0; d--) {
    const day = new Date(now.getFullYear(), now.getMonth(), now.getDate() - d);
    let count = 0;
    for (let i = 0; i < state.logs.length; i++) {
      const logDate = new Date(state.logs[i].timestamp);
      if (logDate.getFullYear() === day.getFullYear() && logDate.getMonth() === day.getMonth() &&
        logDate.getDate() === day.getDate() && state.logs[i].category === LogCategory.AUTO) {
        count++;
      }
    }
    bars.push(count);
  }
  return bars;
}

export function energyPerHour(devices: Device[]): number {
  return Math.round(totalPower(devices) / 1000 * 100) / 100;
}
